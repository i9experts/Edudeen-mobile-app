// LOCAL ONLY. Data for final_gaps_flows_test. Needs the base seed accounts. Safe to re-run.
//   API_DIR=../edudeen_api node integration_test/tools/final_gaps_seed.mjs <ids-output.json>
import { createRequire } from 'node:module';
import { readFileSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
const API = resolve(process.env.API_DIR ?? '../edudeen_api');
const mongoose = createRequire(API + '/package.json')('mongoose');
const env = {};
for (const l of readFileSync(API + '/.env.local', 'utf8').split('\n')) { const m = l.match(/^([A-Z0-9_]+)=(.*)$/); if (m) env[m[1]] = m[2]; }
if (env.NODE_ENV === 'production' || !['127.0.0.1', 'localhost'].includes(new URL(env.MONGO_URI).hostname)) throw new Error('REFUSING: local Mongo only');
await mongoose.connect(env.MONGO_URI);
const db = mongoose.connection.db;
const { ObjectId } = mongoose.Types;
const buyer = await db.collection('users').findOne({ email: 'buyer@edudeen.test' });
const store = await db.collection('stores').findOne({ slug: 'edudeen-demo-store' });
const bid = String(buyer._id), sid = String(store._id);
const bySlug = async (slug) => await db.collection('products').findOne({ storeId: sid, slug });
const ui = await bySlug('step-by-step-salah-guide-posters');        // practice added by the seller in the app
const owned = await bySlug('arabic-alphabet-tracing-worksheets-pdf'); // practice seeded, buyer has bought it
const old = await bySlug('local-preview-pack');                     // broken file reported 5 days ago
const fresh = await bySlug('local-preview-poster');                 // broken file reported in the app
const all = [ui, owned, old, fresh];
if (all.some((p) => !p)) throw new Error('base products missing');
const pids = all.map((p) => String(p._id));

await db.collection('orders').deleteMany({ userId: bid, 'sellerOrders.items.productId': { $in: pids } });
await db.collection('refundrequests').deleteMany({ requestedBy: bid });
await db.collection('reports').deleteMany({ reporterId: bid });
await db.collection('practiceattempts').deleteMany({ userId: bid });
await db.collection('users').updateOne({ _id: buyer._id }, { $unset: { institute: '' } });
await db.collection('products').updateMany({ _id: { $in: all.map((p) => p._id) } }, { $unset: { practice: '' } });
// The publish rules need these on an active digital product before it can be saved again.
await db.collection('products').updateOne({ _id: ui._id }, { $set: { coverStyle: 'flat', classFrom: 'class-1', classTo: 'class-5', 'digital.sampleFile': { url: 'demo/sample', name: 'sample.pdf', size: 10, mimeType: 'application/pdf' } } });
await db.collection('products').updateOne({ _id: owned._id }, { $set: { practice: { previewCount: 3, questions: [
  { _id: new ObjectId(), type: 'mcq', prompt: 'Which letter comes first?', choices: ['Alif', 'Ba'], answerIndex: 0, explanation: 'Alif is the first letter.' },
  { _id: new ObjectId(), type: 'short', prompt: 'Name the second letter.', acceptedAnswers: ['Ba'], explanation: 'Ba follows Alif.' },
  { _id: new ObjectId(), type: 'match', prompt: 'Match the letter to its name.', pairs: [{ left: 'First', right: 'Alif' }, { left: 'Second', right: 'Ba' }], explanation: 'Order of the alphabet.' },
  { _id: new ObjectId(), type: 'order', prompt: 'Put the letters in order.', items: ['Alif', 'Ba', 'Ta'], explanation: 'Alif, Ba, Ta.' },
] } } });

const day = 86_400_000;
const makeOrder = async (p, n, daysAgo) => {
  const at = new Date(Date.now() - daysAgo * day);
  const v = await db.collection('productvariants').findOne({ productId: String(p._id) });
  const _id = new ObjectId(), itemId = new ObjectId(), soId = new ObjectId();
  const orderNumber = `ORD-FG-${n}`;
  await db.collection('orders').insertOne({
    _id, orderNumber, userId: bid, checkoutId: String(new ObjectId()), currency: 'PKR', fxSnapshots: [],
    sellerOrders: [{ _id: soId, sellerId: store.sellerId, storeId: sid, fulfillmentType: 'digital', fulfillmentMode: null, shippingFee: 0, settlementShippingFee: 0,
      items: [{ _id: itemId, productId: String(p._id), variantId: String(v._id), type: 'digital', productType: 'digital', name: p.name, image: null, sku: v.sku ?? null, options: [], licenseType: 'personal', quantity: 1, price: 300, totalPrice: 300, status: 'pending', refundedAmount: 0, downloadCount: 1, returnStatus: 'none' }],
      subtotal: 300, settlementCurrency: 'PKR', settlementAmount: 300, status: 'pending', returnStatus: 'none' }],
    shippingAddress: null, subtotal: 300, shippingFee: 0, taxAmount: 0, totalAmount: 300, paymentType: 'stripe', paymentStatus: 'paid', isPaid: true, paidAt: at, orderStatus: 'pending', isDelete: false, createdAt: at, updatedAt: at,
  });
  return { orderId: String(_id), itemId: String(itemId), orderNumber };
};
const oOwned = await makeOrder(owned, 'OWNED', 12);
const oOld = await makeOrder(old, 'OLD', 10);
const oFresh = await makeOrder(fresh, 'FRESH', 9);
const reportedAt = new Date(Date.now() - 5 * day);
await db.collection('reports').insertOne({ reporterId: bid, targetType: 'listing', targetId: String(old._id), reason: 'file_wont_open', details: 'The file does not open on my phone.', status: 'pending', createdAt: reportedAt, updatedAt: reportedAt });
writeFileSync(process.argv[2], JSON.stringify({ sid, ui: String(ui._id), owned: String(owned._id), old: String(old._id), fresh: String(fresh._id), oOwned, oOld, oFresh }));
await mongoose.disconnect();
