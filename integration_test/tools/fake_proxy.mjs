// DEV / TEST ONLY. Sits between the app and the LOCAL API (3098 -> 3099) and answers the few things the
// local API cannot do, with FAKE responses:
//   - search by photo          (no image-search provider locally)
//   - courier list / booking / PostEx drop-off + advice   (never a real courier)
//   - cash-on-delivery phone code send / verify           (no SMS / WhatsApp locally)
//   - a "risky buyer" cod block on create-checkout
// Everything else is forwarded untouched. Also exposes control endpoints under /__fake/ for the tests
// (mode switches, a TOTP calculator, planting a known new-device code, the device-code switch).
//
// Refuses to start unless the upstream and the databases it touches are on localhost.
//   node integration_test/tools/fake_proxy.mjs
import http from 'node:http';
import { createHash, createHmac } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';

const UP = { host: '127.0.0.1', port: Number(process.env.UPSTREAM_PORT ?? 3099) };
const PORT = Number(process.env.FAKE_PORT ?? 3098);
const API_ENV = process.env.API_ENV_FILE; // path to the API's .env.local (for JWT_SECRET, local mongo)
if (!API_ENV) { console.error('Set API_ENV_FILE to the local API .env.local'); process.exit(1); }
const env = {};
for (const l of readFileSync(API_ENV, 'utf8').split('\n')) { const m = l.match(/^([A-Z0-9_]+)=(.*)$/); if (m) env[m[1]] = m[2]; }
const local = (u) => ['127.0.0.1', 'localhost'].includes(new URL(u).hostname);
if (!local(env.MONGO_URI) || !local(env.REDIS_URL) || env.NODE_ENV === 'production') { console.error('REFUSING: local Mongo/Redis only'); process.exit(1); }
const mongoPort = new URL(env.MONGO_URI).port || '27017';
const mongoDb = new URL(env.MONGO_URI).pathname.slice(1);

const state = { photo: 'ok', cod: 'normal', booked: [] };
const json = (res, code, body) => { res.writeHead(code, { 'content-type': 'application/json' }); res.end(JSON.stringify(body)); };
const readBody = (req) => new Promise((r) => { const c = []; req.on('data', (d) => c.push(d)); req.on('end', () => r(Buffer.concat(c))); });
const forward = (req, res, bodyBuf, transform) => {
  const up = http.request({ ...UP, path: req.url, method: req.method, headers: { ...req.headers, host: `${UP.host}:${UP.port}` } }, (r) => {
    if (!transform) { res.writeHead(r.statusCode, r.headers); r.pipe(res); return; }
    const c = []; r.on('data', (d) => c.push(d)); r.on('end', () => {
      try { const out = transform(JSON.parse(Buffer.concat(c).toString())); const b = Buffer.from(JSON.stringify(out)); const h = { ...r.headers, 'content-length': b.length }; delete h['transfer-encoding']; res.writeHead(r.statusCode, h); res.end(b); }
      catch { res.writeHead(r.statusCode, r.headers); res.end(Buffer.concat(c)); }
    });
  });
  up.on('error', () => json(res, 502, { message: 'upstream down' }));
  up.end(bodyBuf);
};

// RFC 6238 (SHA1, 6 digits, 30 s) for the seller authenticator test.
const b32 = (s) => { const a = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'; let bits = ''; for (const ch of s.replace(/=+$/, '').toUpperCase()) bits += a.indexOf(ch).toString(2).padStart(5, '0'); const out = []; for (let i = 0; i + 8 <= bits.length; i += 8) out.push(parseInt(bits.slice(i, i + 8), 2)); return Buffer.from(out); };
const totp = (secret, offset = 0) => { const c = Buffer.alloc(8); c.writeBigUInt64BE(BigInt(Math.floor(Date.now() / 30000) + offset)); const h = createHmac('sha1', b32(secret)).update(c).digest(); const o = h[19] & 15; return String((h.readUInt32BE(o) & 0x7fffffff) % 1e6).padStart(6, '0'); };

const products = async () => {
  const r = await fetch(`http://${UP.host}:${UP.port}/api/products/products-by-category?page=1&limit=12`);
  const j = await r.json(); const list = j?.data?.products ?? j?.data ?? [];
  return Array.isArray(list) ? list : [];
};

http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://x'); const p = url.pathname;
  try {
    if (p.startsWith('/__fake/')) {
      const q = Object.fromEntries(url.searchParams);
      if (p === '/__fake/mode') { if (q.photo) state.photo = q.photo; if (q.cod) state.cod = q.cod; return json(res, 200, state); }
      if (p === '/__fake/screenshot') { // real simulator screenshot (flutter drive only saves them when the whole run passes)
        const dir = process.env.SHOT_DIR ?? 'build/flow_shots';
        execFileSync('mkdir', ['-p', dir]);
        execFileSync('xcrun', ['simctl', 'io', 'booted', 'screenshot', '--type=png', `${dir}/${q.name.replace(/[^a-zA-Z0-9_-]/g, '_')}.png`]);
        return json(res, 200, { ok: true });
      }
      if (p === '/__fake/reset-advance') { // back to "requested" so a re-run starts clean
        execFileSync('mongosh', ['--quiet', '--port', mongoPort, mongoDb, '--eval', `db.trust_advances.updateMany({orderNumber:/-0-1098$/}, {$set:{status:'requested', proof:null, paidAt:null}}); db.orders.updateMany({orderNumber:/-0-1098$/}, {$set:{'codAdvance.status':'requested'}})`]);
        return json(res, 200, { ok: true });
      }
      if (p === '/__fake/booked') return json(res, 200, state.booked);
      if (p === '/__fake/totp') return json(res, 200, { code: totp(q.secret, Number(q.offset ?? 0)) });
      if (p === '/__fake/device-code-required') {
        const on = q.on === '1';
        execFileSync('mongosh', ['--quiet', '--port', mongoPort, mongoDb, '--eval', `db.staff_settings.updateOne({}, {$set:{deviceCodeRequired:${on}}}, {upsert:true})`]);
        return json(res, 200, { deviceCodeRequired: on });
      }
      if (p === '/__fake/plant-device-code') { // known code for a seller/user account so the new-device sheet can be completed
        const { role, accountId, code } = q;
        const h = createHash('sha256').update(`${env.JWT_SECRET ?? ''}:${role}:${accountId}:${code}`).digest('hex');
        execFileSync('redis-cli', ['-u', env.REDIS_URL, 'SET', `devcode:${role}:${accountId}`, JSON.stringify({ h, tries: 0, sentAt: Date.now() }), 'EX', '600']);
        return json(res, 200, { planted: true });
      }
      if (p === '/__fake/forget-devices') { // so the next sign-in from this install is a "new device"
        const { role, accountId } = q;
        execFileSync('redis-cli', ['-u', env.REDIS_URL, 'SET', `kd:${role}:${accountId}`, JSON.stringify([{ h: 'some-other-device', label: 'Other phone', ip: '', firstAt: Date.now(), lastAt: Date.now() }]), 'EX', '3600']);
        return json(res, 200, { ok: true });
      }
      return json(res, 404, { message: 'unknown control path' });
    }

    const body = await readBody(req);

    // ── search by photo (FAKE) ──
    if (req.method === 'POST' && p === '/api/search/by-image') {
      if (state.photo === 'off') return json(res, 200, { success: true, available: false, message: 'Search by photo is not available right now.', data: { products: [] } });
      if (state.photo === 'error') return json(res, 503, { success: false, message: 'FAKE: the image reader is down.' });
      if (state.photo === 'empty') return json(res, 200, { success: true, available: true, reading: { title: 'Unknown textbook', subject: '', classLevel: '', keywords: ['textbook'] }, data: { products: [] } });
      if (state.photo === 'slow') await new Promise((r) => setTimeout(r, 3000));
      const list = (await products()).slice(0, 4);
      return json(res, 200, { success: true, available: true, reading: { title: 'Noorani Qaida', subject: 'Islamic Studies', classLevel: 'Class 1', keywords: ['qaida', 'tajweed', 'arabic'] }, data: { products: list } });
    }

    // ── couriers (FAKE: never books a real parcel) ──
    if (p === '/api/couriers' && req.method === 'GET') return json(res, 200, { success: true, data: [{ id: 'postex', label: 'PostEx', configured: true }] });
    if (p === '/api/couriers/shipments' && req.method === 'POST') {
      let b = {}; try { b = JSON.parse(body.toString() || '{}'); } catch {}
      state.booked.push(b);
      return json(res, 201, { success: true, message: 'FAKE booking', data: { courier: b.courier ?? 'postex', trackingNumber: 'FAKE-PX-' + (state.booked.length) } });
    }
    if (p === '/api/couriers/postex/drop-off') return json(res, 200, { success: true, data: { address: 'FAKE Edudeen drop-off, Plot 12, Korangi, Karachi' } });
    if (p === '/api/couriers/postex/advice' && req.method === 'POST') return json(res, 200, { success: true, message: 'FAKE advice sent' });

    // ── cash-on-delivery phone code (FAKE; the right code is 123456) ──
    if (p === '/api/trust/cod-otp/send' && req.method === 'POST') return json(res, 200, { success: true, data: { sentTo: '+92 300 ••••• 01' } });
    if (p === '/api/trust/cod-otp/verify' && req.method === 'POST') {
      let b = {}; try { b = JSON.parse(body.toString() || '{}'); } catch {}
      return b.otp === '123456' ? json(res, 200, { success: true }) : json(res, 400, { success: false, message: 'That code is not right. Try again.' });
    }

    // ── create-checkout: pretend the buyer is risky when asked ──
    if (state.cod === 'risky' && req.method === 'POST' && p === '/api/checkout/create-checkout') {
      return forward(req, res, body, (j) => { if (j?.data) j.data.cod = { available: true, otpRequired: true, otpPhone: '+92 300 ••••• 01', advance: { amount: 960, currency: 'PKR', payWithinHours: 24 }, feeTotal: 0 }; return j; });
    }
    forward(req, res, body);
  } catch (e) { json(res, 500, { message: 'fake proxy: ' + e.message }); }
}).listen(PORT, '127.0.0.1', () => console.log(`[fake-proxy] ${PORT} -> ${UP.port}`));
