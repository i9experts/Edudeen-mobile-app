// LOCAL ONLY. Data for dec29_flows_test. Needs the local API on 3099 and the base seed accounts. Safe to re-run.
//   API_DIR=../edudeen_api node integration_test/tools/dec29_seed.mjs <ids-output.json>
import { createRequire } from 'node:module';
import { readFileSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
const API = resolve(process.env.API_DIR ?? '../edudeen_api');
const mongoose = createRequire(API + '/package.json')('mongoose');
const env = {};
for (const l of readFileSync(API + '/.env.local', 'utf8').split('\n')) { const m = l.match(/^([A-Z0-9_]+)=(.*)$/); if (m) env[m[1]] = m[2]; }
if (env.NODE_ENV === 'production' || !['127.0.0.1', 'localhost'].includes(new URL(env.MONGO_URI).hostname)) throw new Error('REFUSING: local Mongo only');
const BASE = 'http://127.0.0.1:3099';
const call = async (method, path, token, body) => {
  const r = await fetch(BASE + path, { method, headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) }, body: body ? JSON.stringify(body) : undefined });
  let j = null; try { j = await r.json(); } catch {}
  if (r.status >= 300) console.log('ERR', method, path, r.status, String(j?.message).slice(0, 200));
  return j;
};
const login = async (email, password, role) => (await call('POST', '/api/auth/login', null, { email, password, role }))?.data?.token?.accessToken;
await mongoose.connect(env.MONGO_URI);
const db = mongoose.connection.db;
const buyer = await db.collection('users').findOne({ email: 'buyer@edudeen.test' });
const store = await db.collection('stores').findOne({ slug: 'edudeen-demo-store' });
const bid = String(buyer._id), sid = String(store._id);
const byName = (re) => db.collection('products').findOne({ storeId: sid, name: re });
const course = await byName(/^Ramadan Activity/), file = await byName(/^Daily Duas/), own = await byName(/^Juz Amma/), edit = await byName(/^Arabic Alphabet Tracing/);
const [C, F, O, E] = [course, file, own, edit].map((p) => String(p._id));

for (const c of ['courseannouncements', 'coursenotes', 'storefollowers', 'seller_kyc']) await db.collection(c).deleteMany({});
await db.collection('reports').deleteMany({ reporterId: bid });
await db.collection('productquestions').deleteMany({ productId: C });
await db.collection('products').updateOne({ _id: own._id }, { $set: { sellerId: bid } });
await db.collection('products').updateOne({ _id: edit._id }, { $unset: { resourceType: '', unit: '' }, $set: { coverStyle: 'flat', classFrom: 'class-1', classTo: 'class-5', 'digital.sampleFile': { url: 'demo/sample', name: 'sample.pdf', size: 10, mimeType: 'application/pdf' } } });
await db.collection('products').deleteMany({ storeId: sid, name: /^Dec29 / });

// 24 more stores so "Stores I follow" has a second page.
const extra = [];
for (let i = 1; i <= 24; i++) {
  const slug = `local-follow-${String(i).padStart(2, '0')}`;
  let s = await db.collection('stores').findOne({ slug });
  if (!s) { const { _id, ...rest } = store; s = { ...rest, _id: new mongoose.Types.ObjectId(), slug, name: `Follow Test Store ${i}`, sellerId: String(new mongoose.Types.ObjectId()) }; await db.collection('stores').insertOne(s); }
  extra.push(String(s._id));
}

const B = await login('buyer@edudeen.test', env.SEED_BUYER_PASSWORD, 'user');
const S = await login('demo.seller@edudeen.com', env.SEED_DEMO_SELLER_PASSWORD, 'seller');
if (!B || !S) throw new Error('login failed');

const lessons = [['Watch: moon sighting', 'video'], ['Read: daily plan', 'text'], ['Read: duas', 'text'], ['Read: charity', 'text'], ['Read: Eid', 'text']];
await call('PUT', `/api/courses/seller/${sid}/${C}`, S, { sections: [{ title: 'Basics', lessons: lessons.map(([title]) => ({ title, type: 'text', text: `${title} - local lesson text.`, durationMinutes: 3 })) }], certificateEnabled: false });
const doc = await db.collection('courses').findOne({ productId: C });
if (!doc) throw new Error('course not saved');
Object.assign(doc.sections[0].lessons[0], { type: 'video', text: '', file: { url: 'local-dev/lesson.mp4', name: 'lesson.mp4', size: 1400000, mimeType: 'video/mp4' } });
await db.collection('courses').updateOne({ _id: doc._id }, { $set: { sections: doc.sections } });

for (const id of [C, F]) {
  await db.collection('productvariants').updateMany({ productId: id }, { $set: { price: 0 } });
  if (await db.collection('orders').countDocuments({ userId: bid, isPaid: true, 'sellerOrders.items.productId': id })) continue;
  const v = await db.collection('productvariants').findOne({ productId: id });
  await call('POST', '/api/cart/clear-all', B, {});
  await call('POST', '/api/cart/add-to-cart', B, { productId: id, productVariantId: String(v._id), quantity: 1 });
  const co = await call('POST', '/api/checkout/create-checkout', B, { storeId: sid, currencyPreference: 'PKR' });
  await call('POST', '/api/payment/free-checkout', B, { checkoutId: co?.data?.checkout?._id });
}
const learn = await call('GET', `/api/courses/learn/${C}`, B);
const ls = (learn?.data?.sections ?? []).flatMap((x) => x.lessons);
// Lessons unlock in order: mark all done so every lesson can be opened.
await db.collection('courseprogresses').updateOne({ productId: C, userId: bid }, { $set: { completedLessonIds: ls.map((l) => l._id), lastLessonId: ls[0]._id } }, { upsert: true });
console.log('lessons', ls.length);
writeFileSync(process.argv[2], JSON.stringify({ sid, C, F, O, E, courseSlug: course.slug, lessonIds: ls.map((l) => l._id), followStores: [sid, ...extra] }));
await mongoose.disconnect();
