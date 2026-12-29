#!/usr/bin/env node
/*
 * Ilovaning web build'ini Chrome'da sinash uchun lokal server (faqat Node.js, paketlar shart emas).
 *
 *   node tool/dev_server.js                       → namunaviy API (tool/mock_api/data.json)
 *   node tool/dev_server.js --api https://api.bees.uz   (yoki SSH tunnel: http://127.0.0.1:4600)
 *                                                 → haqiqiy API (SSH tunnel orqali), X-API-Key'ni server o'zi qo'shadi
 *
 * Sozlamalar: --port 8090 (default), --web build/web (default).
 * Haqiqiy API rejimida kalit: API_KEY_MOBILE muhit o'zgaruvchisi yoki ../bees_medical/api/.env.
 * Build: flutter build web --release --dart-define=API_URL=/api   (PowerShell'da!)
 *
 * Namunaviy rejimda kirish: +998 90 123 45 67 — bazada bor raqam, SMS kod — 111111.
 */
const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const args = process.argv.slice(2);
const arg = (name, def) => {
  const i = args.indexOf(`--${name}`);
  return i >= 0 && args[i + 1] ? args[i + 1] : def;
};
const ROOT = path.resolve(__dirname, '..');
const WEB = path.resolve(ROOT, arg('web', 'build/web'));
const PORT = Number(arg('port', process.env.PORT || 8090));
const API_TARGET = arg('api', process.env.API_TARGET || '');

if (!fs.existsSync(path.join(WEB, 'index.html'))) {
  console.error(`✗ ${WEB}\\index.html yo'q. Avval build qiling (PowerShell):\n  flutter build web --release --dart-define=API_URL=/api`);
  process.exit(1);
}

const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.jpg': 'image/jpeg', '.svg': 'image/svg+xml', '.ico': 'image/x-icon', '.otf': 'font/otf', '.ttf': 'font/ttf', '.woff2': 'font/woff2' };

function serveStatic(req, res) {
  const urlPath = decodeURIComponent(req.url.split('?')[0]);
  let file = path.join(WEB, urlPath);
  if (!file.startsWith(WEB)) return send(res, 403, { message: 'Forbidden' });
  if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) file = path.join(WEB, 'index.html');
  res.writeHead(200, { 'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-cache' });
  fs.createReadStream(file).pipe(res);
}

function send(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(body));
}

// ─── Haqiqiy API'ga proksi (nginx bilan bir xil vazifa) ─────────────

function loadKey() {
  if (process.env.API_KEY_MOBILE) return process.env.API_KEY_MOBILE.trim();
  const envFile = path.resolve(ROOT, '..', 'bees_medical', 'api', '.env');
  try {
    const line = fs.readFileSync(envFile, 'utf8').split(/\r?\n/).find((l) => /^\s*API_KEY_MOBILE\s*=/.test(l));
    if (line) return line.replace(/^\s*API_KEY_MOBILE\s*=\s*/, '').trim().replace(/^(['"])(.*)\1$/, '$2');
  } catch {}
  return '';
}

function proxy(req, res, key) {
  const target = new URL(req.url, API_TARGET);
  const headers = { ...req.headers, host: target.host };
  delete headers.origin;
  delete headers.referer;
  if (key) headers['x-api-key'] = key;
  const up = (target.protocol === 'https:' ? https : http).request(target, { method: req.method, headers }, (r) => {
    res.writeHead(r.statusCode, r.headers);
    r.pipe(res);
    if (r.statusCode >= 400) console.log(`  ${req.method} ${req.url} → ${r.statusCode}`);
  });
  up.on('error', (e) => {
    console.log(`  ✗ ${req.method} ${req.url}: ${e.code || e.message} — SSH tunnel ochiqmi?`);
    // Texnik sabab faqat terminalda; ilova o'zi "Internetga ulanib bo'lmadi" deb ko'rsatadi.
    send(res, 502, { message: "Internetga ulanib bo'lmadi" });
  });
  req.pipe(up);
}

// ─── Namunaviy API ──────────────────────────────────────────────────

function tashkentDay(offset = 0) {
  const d = new Date(Date.now() + 5 * 3600e3 + offset * 86400e3);
  return d.toISOString().slice(0, 10);
}

function loadData() {
  const raw = fs.readFileSync(path.join(__dirname, 'mock_api', 'data.json'), 'utf8')
    .replace(/\{\{today\}\}/g, tashkentDay(0))
    .replace(/\{\{tomorrow\}\}/g, tashkentDay(1))
    .replace(/\{\{d-(\d+)\}\}/g, (_, n) => `${tashkentDay(-Number(n))}T09:00:00.000Z`);
  return JSON.parse(raw);
}

const db = loadData();
const byId = (list, id) => list.find((x) => x.id === id) || null;
const spec = (id) => {
  const s = byId(db.specialties, id);
  return s ? { id: s.id, nameUz: s.nameUz, nameRu: s.nameRu } : null;
};
const clinicShort = (id) => {
  const c = byId(db.clinics, id);
  return c ? { id: c.id, nameUz: c.nameUz, nameRu: c.nameRu, address: c.address, phone: c.phone, regionId: c.regionId } : null;
};
const doctorPublic = (d) => ({ ...d, clinic: clinicShort(d.clinicId), specialty: spec(d.specialtyId) });
// Jonli navbat simulyatsiyasi: ikki shifokor qabulda, har 20 soniyada keyingi raqam chaqiriladi.
const queue = new Map([['d-1', { current: 6, total: 18 }], ['d-2', { current: 3, total: 11 }], ['d-3', { current: 0, total: 6 }]]);
setInterval(() => {
  for (const [id, q] of queue) if (q.current > 0 && q.current < q.total) q.current++;
}, 20000).unref();
const queueState = (id) => {
  const d = byId(db.doctors, id);
  const q = queue.get(id);
  if (!d || !q) return null;
  const { firstName, lastName, photo, room, experienceYears, avgServiceMin } = d;
  return {
    doctor: { id, firstName, lastName, photo, room, experienceYears, avgServiceMin, specialty: spec(d.specialtyId), clinic: clinicShort(d.clinicId) },
    date: tashkentDay(0), active: q.current > 0, current: q.current, next: q.current + 1, waiting: Math.max(0, q.total - q.current), total: q.total, max: 100,
  };
};
const homeVisits = [];
const reviews = [
  { id: 'r-1', userId: 'other', doctorId: 'd-1', rating: 5, comment: 'Juda e’tiborli shifokor, hammasini tushuntirib berdi.', author: 'Dilnoza A.', createdAt: new Date(Date.now() - 2 * 864e5).toISOString() },
  { id: 'r-2', userId: 'other', doctorId: 'd-1', rating: 4, comment: 'Navbat tez o‘tdi.', author: 'Javlon T.', createdAt: new Date(Date.now() - 9 * 864e5).toISOString() },
  { id: 'r-3', userId: 'other', doctorId: 'd-2', rating: 5, comment: null, author: 'Malika R.', createdAt: new Date(Date.now() - 20 * 864e5).toISOString() },
];
const reviewSummary = (doctorId) => {
  const list = reviews.filter((r) => r.doctorId === doctorId).sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  const distribution = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0 };
  for (const r of list) distribution[r.rating]++;
  const average = list.length ? Number((list.reduce((x, r) => x + r.rating, 0) / list.length).toFixed(1)) : 0;
  return { average, count: list.length, distribution, items: list.map(({ userId, doctorId: _d, ...r }) => r) };
};
const doctorSubs = new Map();
const challenges = new Map();
const regTokens = new Map();
const tokens = new Set();

function slotsFor(doctorId, date) {
  const taken = new Set(db.appointments.filter((a) => a.doctorId === doctorId && a.date.startsWith(date) && a.status !== 'CANCELLED').map((a) => a.startTime));
  const now = new Date(Date.now() + 5 * 3600e3);
  const nowMin = date === tashkentDay(0) ? now.getUTCHours() * 60 + now.getUTCMinutes() : -1;
  const out = [];
  for (let m = 9 * 60; m < 18 * 60; m += 30) {
    if (m >= 13 * 60 && m < 14 * 60) continue; // tushlik
    const hh = (x) => `${String(Math.floor(x / 60)).padStart(2, '0')}:${String(x % 60).padStart(2, '0')}`;
    const startTime = hh(m);
    const busy = taken.has(startTime) || m <= nowMin || (m / 30) % 5 === 1; // bir qismi band
    out.push({ startTime, endTime: hh(m + 30), available: !busy });
  }
  return out;
}

function readBody(req) {
  return new Promise((resolve) => {
    let raw = '';
    req.on('data', (c) => (raw += c));
    req.on('end', () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch {
        resolve({});
      }
    });
  });
}

async function mock(req, res) {
  const url = new URL(req.url, 'http://x');
  const p = url.pathname.replace(/^\/api/, '');
  const m = (re) => p.match(re);
  const authed = tokens.has(String(req.headers.authorization || '').replace(/^Bearer /, ''));
  const body = ['POST', 'PUT', 'PATCH'].includes(req.method) ? await readBody(req) : {};
  // 401 yuborilgan bo'lsa true qaytaradi: chaqiruvchi `if (userOnly()) return;` bilan to'xtaydi.
  const userOnly = () => {
    if (authed) return false;
    send(res, 401, { statusCode: 401, message: 'Avval tizimga kiring' });
    return true;
  };
  let r;

  // Kirish
  if (req.method === 'POST' && p === '/users/auth/phone/start') {
    const exists = body.phone === db.user.phone;
    if (body.mode === 'register' && exists) return send(res, 409, { statusCode: 409, code: 'PHONE_EXISTS', redirect: 'login', message: 'Bu raqam allaqachon ro‘yxatdan o‘tgan. Iltimos, tizimga kiring' });
    if (body.mode === 'login' && !exists) return send(res, 404, { statusCode: 404, code: 'PHONE_NOT_REGISTERED', redirect: 'register', message: 'Bu raqam ro‘yxatdan o‘tmagan' });
    const challengeId = crypto.randomUUID();
    challenges.set(challengeId, body.phone);
    console.log(`  [namuna] SMS kod ${body.phone}: 111111`);
    return send(res, 201, { challengeId, expiresIn: 300, resendIn: 60, mode: body.mode });
  }
  if (req.method === 'POST' && p === '/users/auth/phone/verify') {
    const phone = challenges.get(body.challengeId);
    if (!phone) return send(res, 401, { statusCode: 401, message: 'Kodning amal qilish muddati tugagan yoki u ishlatilgan' });
    if (body.code !== '111111') return send(res, 401, { statusCode: 401, message: 'Kod noto‘g‘ri' });
    challenges.delete(body.challengeId);
    if (phone === db.user.phone) {
      const accessToken = crypto.randomUUID();
      tokens.add(accessToken);
      return send(res, 201, { needsProfile: false, ...db.user, accessToken, tokenType: 'Bearer', expiresIn: 2592000 });
    }
    const registrationToken = crypto.randomUUID();
    regTokens.set(registrationToken, phone);
    return send(res, 201, { needsProfile: true, registrationToken, phone, expiresIn: 900 });
  }
  if (req.method === 'POST' && p === '/users/auth/phone/register') {
    const phone = regTokens.get(body.registrationToken);
    if (!phone) return send(res, 401, { statusCode: 401, message: 'Ro‘yxatdan o‘tish muddati tugagan' });
    Object.assign(db.user, { phone, firstName: body.firstName, lastName: body.lastName || '' });
    const accessToken = crypto.randomUUID();
    tokens.add(accessToken);
    return send(res, 201, { ...db.user, accessToken, tokenType: 'Bearer', expiresIn: 2592000 });
  }

  // Ochiq ma'lumotlar
  if (req.method === 'GET' && p === '/doctors') return send(res, 200, db.doctors.map(doctorPublic));
  if ((r = m(/^\/doctors\/([^/]+)\/slots$/))) return send(res, 200, slotsFor(r[1], url.searchParams.get('date') || tashkentDay(0)));
  if (req.method === 'GET' && p === '/clinics/regions/public') return send(res, 200, db.regions);
  if ((r = m(/^\/clinics\/by-region\/([^/]+)$/))) return send(res, 200, db.clinics.filter((c) => c.regionId === r[1]).map((c) => ({ ...c, region: byId(db.regions, c.regionId) })));
  // Reyting va izohlar
  if ((r = m(/^\/doctors\/([^/]+)\/reviews$/))) return send(res, 200, reviewSummary(r[1]));
  if ((r = m(/^\/users\/[^/]+\/reviews\/([^/]+)$/)) && req.method === 'GET') {
    if (userOnly()) return;
    const canReview = db.appointments.some((a) => a.doctorId === r[1] && a.status === 'COMPLETED');
    const mine = reviews.find((x) => x.userId === db.user.id && x.doctorId === r[1]) || null;
    return send(res, 200, { canReview, review: mine });
  }
  if (m(/^\/users\/[^/]+\/reviews$/) && req.method === 'POST') {
    if (userOnly()) return;
    if (!db.appointments.some((a) => a.doctorId === body.doctorId && a.status === 'COMPLETED')) return send(res, 400, { statusCode: 400, message: 'Fikr faqat shifokor qabulida bo‘lgandan keyin qoldiriladi' });
    const rating = Math.round(Number(body.rating));
    if (!(rating >= 1 && rating <= 5)) return send(res, 400, { statusCode: 400, message: 'Baho 1 dan 5 gacha bo‘lishi kerak' });
    let mine = reviews.find((x) => x.userId === db.user.id && x.doctorId === body.doctorId);
    if (!mine) reviews.push((mine = { id: crypto.randomUUID(), userId: db.user.id, doctorId: body.doctorId, author: `${db.user.firstName} ${(db.user.lastName || '').charAt(0)}.`, createdAt: new Date().toISOString() }));
    Object.assign(mine, { rating, comment: (body.comment || '').trim() || null });
    return send(res, 201, mine);
  }
  // Jonli navbat (ochiq)
  if (req.method === 'GET' && p === '/queue/live') return send(res, 200, [...queue.keys()].map(queueState).filter(Boolean).sort((a, b) => b.active - a.active));
  if ((r = m(/^\/queue\/doctors\/([^/]+)$/))) {
    const st = queueState(r[1]);
    return st ? send(res, 200, st) : send(res, 404, { statusCode: 404, message: 'Shifokor topilmadi' });
  }
  // Tibbiy xizmatlar katalogi va uyga hamshira
  if (req.method === 'GET' && p === '/clinics/webapp/catalog') {
    const names = [['Umumiy qon tahlili', 'Natija 1 kunda', 60000], ['EKG', 'Elektrokardiogramma va xulosa', 90000], ['UZI (qorin bo‘shlig‘i)', null, 150000], ['Massaj', '10 seans', 400000], ['Fizioterapiya', null, 0]];
    const services = db.clinics.flatMap((c, ci) => names.slice(ci % 2, ci % 2 + 4).map(([name, description, price], i) => ({ id: `${c.id}-s${i}`, clinicId: c.id, name, description, price, clinic: clinicShort(c.id) })));
    return send(res, 200, { services, nurseClinics: db.clinics.map((c) => clinicShort(c.id)) });
  }
  if ((r = m(/^\/users\/[^/]+\/home-nurse$/))) {
    if (userOnly()) return;
    if (req.method === 'GET') return send(res, 200, homeVisits);
    if (!body.clinicId || !body.service || !body.address) return send(res, 400, { statusCode: 400, message: 'Manzil va xizmatni kiriting' });
    const v = { id: crypto.randomUUID(), ...body, status: 'NEW', createdAt: new Date().toISOString(), clinics: clinicShort(body.clinicId) };
    homeVisits.unshift(v);
    return send(res, 201, v);
  }
  // Shaxsiy shifokor obunasi
  if ((r = m(/^\/doctor-subscriptions\/offerings\/[^/]+$/))) {
    if (userOnly()) return;
    return send(res, 200, db.doctors.slice(0, 3).map((d) => ({ ...doctorPublic(d), subscriptionPrice: 250000, effectiveSubscriptionPrice: 250000, personalSubscriptionEnabled: true, hasActiveSubscription: doctorSubs.get(d.id)?.isActive === true, subscriptionId: doctorSubs.get(d.id)?.id ?? null, nextPaymentDate: null })));
  }
  if ((r = m(/^\/doctor-subscriptions\/subscribe\/([^/]+)$/)) && req.method === 'POST') {
    if (userOnly()) return;
    const sub = doctorSubs.get(r[1]) || { id: crypto.randomUUID(), doctorId: r[1], status: 'PAUSED', isActive: false };
    doctorSubs.set(r[1], sub);
    return send(res, 201, sub);
  }
  if ((r = m(/^\/doctor-subscriptions\/([^/]+)\/pay-becoin$/)) && req.method === 'POST') {
    if (userOnly()) return;
    const sub = [...doctorSubs.values()].find((x) => x.id === r[1]);
    if (!sub) return send(res, 404, { statusCode: 404, message: 'Obuna topilmadi' });
    Object.assign(sub, { status: 'ACTIVE', isActive: true });
    return send(res, 200, sub);
  }
  if (req.method === 'POST' && p === '/click/doctor-subscription-payment') {
    if (userOnly()) return;
    return send(res, 400, { statusCode: 400, message: 'Mock serverda Click to‘lovi yo‘q' });
  }
  if ((r = m(/^\/clinics\/([^/]+)$/))) {
    const c = byId(db.clinics, r[1]);
    if (!c) return send(res, 404, { statusCode: 404, message: 'Clinic not found' });
    return send(res, 200, { ...c, region: byId(db.regions, c.regionId), doctors: db.doctors.filter((d) => d.clinicId === c.id).map((d) => ({ ...d, specialty: spec(d.specialtyId) })) });
  }

  // ─── Klinikalar ro'yxati, profil, farzandlar, yordam ───
  if (req.method === 'GET' && p === '/clinics/public/list') {
    return send(res, 200, db.clinics.filter((c) => c.isActive !== false).map((c) => {
      const docs = db.doctors.filter((d) => d.clinicId === c.id);
      const specs = [...new Map(docs.map((d) => [d.specialtyId, spec(d.specialtyId)])).values()].filter(Boolean);
      return { ...c, region: byId(db.regions, c.regionId), doctorCount: docs.length, specialties: specs };
    }));
  }
  if ((r = m(/^\/users\/([^/]+)$/)) && req.method === 'GET') {
    if (userOnly()) return;
    return send(res, 200, db.user);
  }
  if ((r = m(/^\/users\/([^/]+)\/profile$/)) && req.method === 'PATCH') {
    if (userOnly()) return;
    const name = /^[\p{L}][\p{L}'‘’ʻʼ`\- ]{1,59}$/u;
    if ((body.firstName !== undefined && !name.test(body.firstName)) || (body.lastName !== undefined && !name.test(body.lastName))) return send(res, 400, { statusCode: 400, message: 'Ism noto‘g‘ri' });
    Object.assign(db.user, body);
    return send(res, 200, db.user);
  }
  db.children = db.children || [{ id: 'ch-1', firstName: 'Madina', lastName: 'Xaydarova', fatherName: 'Saydullo', birthDate: '2019-05-14T00:00:00.000Z', pnfl: null }];
  db.support = db.support || [];
  if ((r = m(/^\/users\/([^/]+)\/children-medical$/)) && req.method === 'GET') {
    if (userOnly()) return;
    return send(res, 200, { items: db.children });
  }
  if ((r = m(/^\/users\/([^/]+)\/children$/)) && req.method === 'POST') {
    if (userOnly()) return;
    const kid = { id: crypto.randomUUID(), fatherName: null, pnfl: null, ...body, birthDate: body.birthDate ? `${body.birthDate}T00:00:00.000Z` : null };
    db.children.push(kid);
    return send(res, 201, kid);
  }
  if ((r = m(/^\/users\/[^/]+\/children\/([^/]+)$/))) {
    if (userOnly()) return;
    const i = db.children.findIndex((k) => k.id === r[1]);
    if (i < 0) return send(res, 404, { statusCode: 404, message: 'Farzand topilmadi' });
    if (req.method === 'DELETE') { db.children.splice(i, 1); return send(res, 200, { ok: true }); }
    if (req.method === 'PATCH') {
      const patch = { ...body };
      if (patch.birthDate !== undefined) patch.birthDate = patch.birthDate ? `${patch.birthDate}T00:00:00.000Z` : null;
      if (patch.pnfl === '') patch.pnfl = null;
      db.children[i] = { ...db.children[i], ...patch };
      return send(res, 200, db.children[i]);
    }
  }
  if ((r = m(/^\/users\/[^/]+\/support$/))) {
    if (userOnly()) return;
    if (req.method === 'GET') return send(res, 200, db.support);
    if (req.method === 'POST') {
      if (String(body.subject || '').trim().length < 3) return send(res, 400, { statusCode: 400, message: 'Mavzu va xabarni kiriting' });
      const now = new Date().toISOString();
      const t = { id: crypto.randomUUID(), number: 1000 + db.support.length + 1, subject: body.subject, status: 'OPEN', priority: 'MEDIUM', createdAt: now, updatedAt: now,
        messages: [{ id: crypto.randomUUID(), sender: 'USER', message: body.message, createdAt: now }] };
      db.support.unshift(t);
      // Mock: support 3 soniyadan keyin javob beradi.
      setTimeout(() => { t.status = 'IN_PROGRESS'; t.messages.push({ id: crypto.randomUUID(), sender: 'ADMIN', message: 'Assalomu alaykum! Murojaatingizni ko‘rib chiqyapmiz.', createdAt: new Date().toISOString() }); }, 3000);
      return send(res, 201, t);
    }
  }
  if ((r = m(/^\/users\/[^/]+\/support\/([^/]+)\/messages$/)) && req.method === 'POST') {
    if (userOnly()) return;
    const t = byId(db.support, r[1]);
    if (!t) return send(res, 404, { statusCode: 404, message: 'Murojaat topilmadi' });
    t.messages.push({ id: crypto.randomUUID(), sender: 'USER', message: body.message, createdAt: new Date().toISOString() });
    return send(res, 200, t);
  }

  // Foydalanuvchi ma'lumotlari (token kerak)
  if ((r = m(/^\/users\/([^/]+)\/(appointments|prescriptions|medical-documents|diagnoses|notifications|bees-plus\/status|becoin)$/)) && req.method === 'GET') {
    if (userOnly()) return;
    const doc = (id) => {
      const d = byId(db.doctors, id);
      return d ? { ...d, clinic: byId(db.clinics, d.clinicId), specialty: spec(d.specialtyId) } : null;
    };
    switch (r[2]) {
      case 'appointments':
        return send(res, 200, [...db.appointments].sort((a, b) => b.date.localeCompare(a.date)).map((a) => ({ ...a, doctor: doc(a.doctorId) })));
      case 'prescriptions':
        return send(res, 200, db.prescriptions.map((x) => ({ ...x, doctor: doc(x.doctorId), clinic: clinicShort(x.clinicId) })));
      case 'medical-documents':
        return send(res, 200, db.documents.map((x) => ({ ...x, clinic: clinicShort(x.clinicId) })));
      case 'diagnoses':
        return send(res, 200, db.appointments.filter((a) => a.diagnosis).map((a) => ({ ...a.diagnosis, doctor: doc(a.doctorId), appointment: a })));
      case 'notifications':
        return send(res, 200, db.notifications);
      case 'bees-plus/status':
        return send(res, 200, db.plus);
      case 'becoin':
        return send(res, 200, db.wallet);
    }
  }
  if (p === '/bees-plus/pricing' && req.method === 'GET') {
    const tiers = plusTiers().map((t) => ({ ...t, perMonth: Math.round(t.price / t.months) }));
    return send(res, 200, { available: true, planId: 'plan-1', pricePerPerson: db.plusPrice || 350000, tiers, durationMonths: 1, minPersons: 1, maxPersons: 10 });
  }
  // ─── Bee's Plus arizasi: naqd / Click karta / BeCoin. Muddatlar: 1/3/6/12 oy ───
  function plusTiers() {
    const m = db.plusPrice || 350000;
    return [{ months: 1, price: m }, { months: 3, price: Math.round(m * 3 * 0.943) }, { months: 6, price: Math.round(m * 6 * 0.9) }, { months: 12, price: Math.round(m * 12 * 0.833) }];
  }
  if ((r = m(/^\/clinic-insurance\/plans\/([^/]+)\/purchase$/)) && req.method === 'POST') {
    if (userOnly()) return;
    const members = Array.isArray(body.members) ? body.members : [];
    if (!members.length || members.some((x) => !/^\d{14}$/.test(String(x.pnfl || '')))) return send(res, 400, { statusCode: 400, message: 'JSHSHIR 14 ta raqam bo‘lishi kerak' });
    if (!/^\d{14}$/.test(String(body.holderPnfl || ''))) return send(res, 400, { statusCode: 400, message: 'JSHSHIR 14 ta raqam bo‘lishi kerak' });
    const months = Number(body.durationMonths || 1);
    const tier = plusTiers().find((t) => t.months === months);
    if (!tier) return send(res, 400, { statusCode: 400, message: 'Bu muddat hozir sotuvda emas. Boshqa muddatni tanlang' });
    const price = tier.price;
    const id = crypto.randomUUID();
    const pay = { id: crypto.randomUUID(), status: 'PENDING', amount: price * members.length, periodIndex: 1, paymentMethod: null };
    const purchase = { id, planId: r[1], status: 'PAYMENT_PENDING', durationMonths: months, numberOfPersons: members.length, pricePerPerson: price, totalPrice: pay.amount, members, payments: [pay], clinic: { id: 'c-1', nameUz: 'Bee’s Medical klinikasi' } };
    db.plusPurchases = db.plusPurchases || [];
    db.plusPurchases.push(purchase);
    return send(res, 201, purchase);
  }
  const plusPurchase = (id) => (db.plusPurchases || []).find((x) => x.id === id);
  const activatePlus = (purchase, method) => {
    Object.assign(purchase.payments[0], { status: 'PAID', paymentMethod: method });
    purchase.status = 'ACTIVE';
    const now = new Date();
    purchase.startDate = now.toISOString();
    purchase.endDate = new Date(now.getFullYear(), now.getMonth() + (purchase.durationMonths || 1), now.getDate()).toISOString();
    db.plus = { active: true, purchase: { id: purchase.id, status: 'ACTIVE', endDate: null, numberOfPersons: purchase.numberOfPersons } };
  };
  if (m(/^\/clinic-insurance\/purchases\/my\/[^/]+$/) && req.method === 'GET') {
    if (userOnly()) return;
    return send(res, 200, [...(db.plusPurchases || [])].reverse());
  }
  if ((r = m(/^\/clinic-insurance\/purchases\/([^/]+)\/(pay-becoin|pay-cash)$/)) && req.method === 'POST') {
    if (userOnly()) return;
    const purchase = plusPurchase(r[1]);
    if (!purchase) return send(res, 404, { statusCode: 404, message: 'Ariza topilmadi' });
    if (purchase.status === 'ACTIVE') return send(res, 400, { statusCode: 400, message: 'Bu oy allaqachon to‘langan' });
    if (r[2] === 'pay-cash') {
      Object.assign(purchase, { status: 'PENDING' });
      purchase.payments[0].paymentMethod = 'CASH';
      return send(res, 200, purchase);
    }
    const amount = purchase.totalPrice;
    if (db.wallet.balance < amount) return send(res, 400, { statusCode: 400, message: 'BeCoin balansi yetarli emas' });
    db.wallet.balance -= amount;
    db.wallet.spent += amount;
    activatePlus(purchase, 'BECOIN');
    return send(res, 200, purchase);
  }
  if ((r = m(/^\/appointments\/policy\/([^/]+)$/))) {
    if (userOnly()) return;
    return send(res, 200, db.policy);
  }
  if (req.method === 'POST' && p === '/appointments') {
    if (userOnly()) return;
    const free = slotsFor(body.doctorId, body.date).find((s) => s.startTime === body.startTime && s.available);
    if (!free) return send(res, 409, { statusCode: 409, message: 'Bu vaqt band. Boshqa vaqtni tanlang' });
    if (![tashkentDay(0), tashkentDay(1)].includes(body.date)) return send(res, 400, { statusCode: 400, message: 'Navbatni faqat bugun yoki ertaga uchun olish mumkin' });
    if (!body.patientName || String(body.patientName).trim().split(/\s+/).length < 2) return send(res, 400, { statusCode: 400, message: 'Bemorning ism-familiyasini kiriting' });
    const doctor = byId(db.doctors, body.doctorId);
    const price = doctor ? doctor.firstVisitPrice || doctor.price || 0 : 0;
    if (body.paymentMethod === 'CLICK' && !db.policy.clickCardEnabled) return send(res, 400, { statusCode: 400, message: 'Click to‘lovi hali ulanmagan' });
    if (body.paymentMethod === 'BECOIN') {
      if (db.wallet.balance < price) return send(res, 400, { statusCode: 400, message: 'BeCoin balansi yetarli emas' });
      db.wallet.balance -= price;
      db.wallet.spent += price;
    }
    const click = body.paymentMethod === 'CLICK';
    const a = { id: crypto.randomUUID(), userId: db.user.id, ...body, date: `${body.date}T00:00:00.000Z`, status: click ? 'PAYMENT_PENDING' : 'PENDING',
      basePrice: price, finalPrice: price, paymentStatus: body.paymentMethod === 'BECOIN' ? 'PAID' : 'UNPAID', createdAt: new Date().toISOString(), diagnosis: null };
    db.appointments.push(a);
    return send(res, 201, a);
  }
  // ─── Click: ilova ichida karta bilan to'lov (Merchant API taqlidi). SMS kod: 111111 ───
  if (p === '/click/card/status') {
    if (userOnly()) return;
    return send(res, 200, { enabled: !!db.policy.clickCardEnabled });
  }
  if (req.method === 'POST' && p === '/click/card/request') {
    if (userOnly()) return;
    const card = String(body.cardNumber || '').replace(/\D/g, '');
    if (card.length !== 16) return send(res, 400, { statusCode: 400, message: 'Karta raqami 16 ta raqamdan iborat bo‘lishi kerak' });
    if (!/^(0[1-9]|1[0-2])\d{2}$/.test(String(body.expireDate || ''))) return send(res, 400, { statusCode: 400, message: 'Amal qilish muddati MMYY ko‘rinishida bo‘lishi kerak' });
    if (!/^(8600|5614|9860)/.test(card)) return send(res, 400, { statusCode: 400, message: 'Click: karta topilmadi' });
    const cardToken = crypto.randomUUID().toUpperCase();
    db.cardTokens = db.cardTokens || {};
    db.cardTokens[cardToken] = { masked: `${card.slice(0, 4)} ${card.slice(4, 6)}** **** ${card.slice(12)}`, verified: false };
    return send(res, 200, { cardToken, phoneNumber: '+998*******67' });
  }
  if (req.method === 'POST' && p === '/click/card/verify') {
    if (userOnly()) return;
    const t = (db.cardTokens || {})[body.cardToken];
    if (!t) return send(res, 400, { statusCode: 400, message: 'Karta tasdiqlash muddati tugagan. Kartani qayta kiriting' });
    if (String(body.smsCode) !== '111111') return send(res, 400, { statusCode: 400, message: 'Click: SMS kod noto‘g‘ri' });
    t.verified = true;
    return send(res, 200, { cardNumber: t.masked });
  }
  if (req.method === 'POST' && p === '/click/card/pay') {
    if (userOnly()) return;
    const t = (db.cardTokens || {})[body.cardToken];
    if (!t || !t.verified) return send(res, 400, { statusCode: 400, message: 'Avval SMS kodni tasdiqlang' });
    delete db.cardTokens[body.cardToken];
    let amount = 0;
    if (body.target === 'appointment') {
      const a = byId(db.appointments, body.id);
      if (!a || a.paymentStatus === 'PAID') return send(res, 400, { statusCode: 400, message: 'Bu navbatni to‘lab bo‘lmaydi' });
      amount = a.finalPrice || 0;
      a.paymentStatus = 'PAID';
      a.paymentMethod = 'CLICK';
      if (a.status === 'PAYMENT_PENDING') a.status = 'PENDING';
    } else if (body.target === 'insurance') {
      const purchase = (db.plusPurchases || []).find((x) => x.id === body.id || x.payments[0].id === body.id);
      if (!purchase || purchase.status === 'ACTIVE') return send(res, 400, { statusCode: 400, message: 'Bu oy allaqachon to‘langan' });
      amount = purchase.totalPrice;
      activatePlus(purchase, 'CLICK');
    } else if (body.target === 'topup') {
      amount = Number(body.amount) || 0;
      db.wallet.balance += amount;
      db.wallet.earned += amount;
    }
    return send(res, 200, { data: { paymentId: Date.now(), paymentStatus: 1, amount } });
  }
  if ((r = m(/^\/users\/[^/]+\/appointments\/([^/]+)\/cancel$/)) && req.method === 'PUT') {
    if (userOnly()) return;
    const a = byId(db.appointments, r[1]);
    if (!a) return send(res, 404, { statusCode: 404, message: 'Appointment not found' });
    a.status = 'CANCELLED';
    return send(res, 200, a);
  }
  if ((r = m(/^\/users\/[^/]+\/notifications\/([^/]+)\/read$/)) && req.method === 'PATCH') {
    if (userOnly()) return;
    const n = byId(db.notifications, r[1]);
    if (n && !n.readAt) n.readAt = new Date().toISOString();
    return send(res, 200, { ok: true, updated: n ? 1 : 0 });
  }
  if (p.startsWith('/media/')) return send(res, 404, { statusCode: 404, message: 'Namunaviy rejimda fayl yo‘q' });
  return send(res, 404, { statusCode: 404, message: `Cannot ${req.method} /api${p}` });
}

// ─── Server ─────────────────────────────────────────────────────────

const key = API_TARGET ? loadKey() : '';
http
  .createServer((req, res) => {
    if (req.url.startsWith('/api/')) return API_TARGET ? proxy(req, res, key) : mock(req, res).catch((e) => (res.headersSent ? res.end() : send(res, 500, { message: String(e) })));
    serveStatic(req, res);
  })
  .listen(PORT, '127.0.0.1', () => {
    console.log(`\n  Bee's ilova:  http://localhost:${PORT}`);
    if (API_TARGET) {
      console.log(`  API:          ${API_TARGET} (haqiqiy) · X-API-Key: ${key ? `bor (${key.length} belgi, fp ${crypto.createHash('sha256').update(key).digest('hex').slice(0, 12)})` : "YO'Q — 401 bo'ladi"}`);
    } else {
      console.log('  API:          namunaviy ma’lumot · kirish: 90 123 45 67, kod 111111');
    }
    console.log('  To‘xtatish:   Ctrl+C\n');
  });
