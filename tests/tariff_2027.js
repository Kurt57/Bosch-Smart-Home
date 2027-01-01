// Tax cut 2027 in the electricity tariff: must be taken off once only (docs/STROMTARIF-2027.md).
// node tests/tariff_2027.js URL   (URL = a bridge started with "serve --demo"; needs Playwright)
// Every case has its own browser context and clock; the settings sync is stubbed so that cases do not mix.
const { chromium } = require('playwright'); const URL = process.argv[2];
const B = '2026-12-31T12:00:00', A = '2027-01-01T12:00:00';
(async () => { const br = await chromium.launch(); let bad = 0;
  const near = (a, b) => a == null || b == null ? a == b : Math.abs(a - b) < 6e-5;
  async function open(when, ls) {
    const cx = await br.newContext({ viewport: { width: 390, height: 844 }, serviceWorkers: 'block' });
    const p = await cx.newPage(); p.errs = []; p.on('pageerror', e => p.errs.push(e.message));
    await p.route('**/api/settings', r => r.fulfill({ json: { settings: {} } }));
    await p.route('**/api/boot*', r => r.fulfill({ status: 404, body: '' }));
    await p.clock.install({ time: new Date(when) });
    await p.addInitScript(l => { if (!localStorage.getItem('_t')) { localStorage.setItem('_t', '1'); for (const k in l) localStorage.setItem(k, l[k]); } }, ls);
    await p.goto(URL); await p.waitForFunction(() => { const d = document.getElementById('pnext-det'); return d && d.dataset.init; }); return p; }
  const at = async (p, when) => { await p.clock.setSystemTime(new Date(when)); };
  const load = async p => { await p.reload(); await p.waitForFunction(() => { const d = document.getElementById('pnext-det'); return d && d.dataset.init; }); };
  const click = (p, n = 1) => p.evaluate(k => { for (let i = 0; i < k; i++) document.getElementById('pnext-st').click(); }, n);
  const type = (p, id, v) => p.evaluate(([i, x]) => { const e = document.getElementById(i); e.dispatchEvent(new Event('focus')); e.value = x; e.dispatchEvent(new Event('input', { bubbles: true })); e.dispatchEvent(new Event('change', { bubbles: true })); }, [id, v]);
  const st = async p => { await p.waitForFunction(() => { renderP27(); return !document.getElementById('p27-body').innerText.startsWith('Noch keine'); }, null, { timeout: 20000, polling: 200 }); return p.evaluate(() => { const j = k => JSON.parse(localStorage.getItem(k) || 'null'), q = j('bhe_price_prev'); return { hh: STATE.price, ls: +localStorage.getItem('bhe_price'), wp: tariffData().wp ? tariffData().wpPrice : null, field: +document.getElementById('price').value, wpField: +document.getElementById('tar-wpct').value, prev: q && q.price, prevWp: q && q.wp, next: j('bhe_price_next'), note: document.getElementById('pnext-note').innerText, p27: (renderP27(), document.getElementById('p27-body').innerText.slice(0, 260)) }; }); };
  const ok = (n, s, hh, wp, prev, prevWp, extra = true) => { const c = near(s.hh, hh) && near(s.ls, hh) && near(s.field, hh) && near(s.wp, wp) && (wp == null || near(s.wpField, wp)) && near(s.prev, prev) && (prevWp === undefined || near(s.prevWp, prevWp)) && extra; if (!c) bad++; console.log((c ? 'ok   ' : 'FAIL ') + n + (c ? '' : ' ' + JSON.stringify(s))); };
  const H = { bhe_price: '0.35' }, W = { bhe_price: '0.35', bhe_tar_wp: '1', bhe_tar_wpct: '0.25' };
  const cases = [
    ['before: 3 clicks plan once, applied on the day, 3 more clicks, reload', async () => { const p = await open(B, W); await click(p, 3); let s = await st(p); ok('planned', s, .35, .25, null, undefined, near(s.next.price, .3268) && near(s.next.wp, .2268)); await at(p, A); await load(p); ok('applied', await st(p), .3268, .2268, .35, .25); await click(p, 3); s = await st(p); ok('clicks after', s, .3268, .2268, .35, .25, /schon/.test(s.note)); await load(p); ok('reload', await st(p), .3268, .2268, .35, .25); await click(p); ok('click after reload', await st(p), .3268, .2268, .35, .25); return p; }],
    ['page open over midnight', async () => { const p = await open(B, W); await click(p); await at(p, A); await click(p, 2); ok('midnight', await st(p), .3268, .2268, .35, .25); return p; }],
    ['first click after the day', async () => { const p = await open(A, W); await click(p, 3); const s = await st(p); ok('after x3 (both)', s, .3268, .2268, .35, .25, s.p27.includes('35,00 ct → 32,68 ct')); await load(p); await click(p); ok('after reload', await st(p), .3268, .2268, .35, .25); return p; }],
    ['household only', async () => { const p = await open(A, H); await click(p, 3); ok('household only', await st(p), .3268, null, .35); return p; }],
    ['provider price by hand in 2027', async () => { const p = await open(A, W); await type(p, 'price', '0.331'); await type(p, 'tar-wpct', '0.231'); await click(p, 2); const s = await st(p); ok('hand', s, .331, .231, .35, .25, s.p27.includes('35,00 ct → 33,10 ct')); await load(p); await click(p); ok('hand reload', await st(p), .331, .231, .35, .25); return p; }],
    ['hand after the cut keeps the first price', async () => { const p = await open(A, W); await click(p); await type(p, 'pnext-price', '0.331'); let s = await st(p); ok('form', s, .331, .2268, .35, .25); await click(p); ok('form+click', await st(p), .331, .2268, .35, .25); await type(p, 'price', '0.329'); await click(p); ok('field+click', await st(p), .329, .2268, .35, .25); return p; }],
    ['hand plan before the day is not overwritten', async () => { const p = await open(B, W); await type(p, 'pnext-price', '0.331'); await type(p, 'pnext-wp', '0.231'); await click(p, 2); let s = await st(p); ok('kept plan', s, .35, .25, null, undefined, s.next.price === .331 && s.next.wp === .231); await at(p, A); await load(p); await click(p); ok('applied plan', await st(p), .331, .231, .35, .25); return p; }],
    ['only one of the two by hand', async () => { const p = await open(A, W); await type(p, 'tar-wpct', '0.231'); await click(p, 2); ok('wp by hand, household cut', await st(p), .3268, .231, .35, .25); return p; }],
    ['household by hand, heat pump cut', async () => { const p = await open(A, W); await type(p, 'price', '0.331'); await click(p, 2); ok('hh by hand, wp cut', await st(p), .331, .2268, .35, .25); return p; }],
    ['new user types a 2027 price', async () => { const p = await open(A, {}); await type(p, 'price', '0.3268'); await click(p); const s = await st(p); ok('new user', s, .3268, null, .35, undefined, !s.p27.includes('30,36')); return p; }],
    ['state left by v290.4', async () => { const p = await open(A, { bhe_price: '0.3268', bhe_tar_wp: '1', bhe_tar_wpct: '0.2268', bhe_price_prev: '{"from":"2027-01-01","price":0.35,"wp":0.25,"st":true}' }); await click(p, 2); ok('v290.4 applied', await st(p), .3268, .2268, .35, .25); return p; }],
    ['repair a price lost by the old double click', async () => { const p = await open(A, { bhe_price: '0.3036', bhe_price_prev: '{"from":"2027-01-01","price":0.3268,"wp":null,"st":false}' }); await type(p, 'price', '0.3268'); await type(p, 'pnext-old', '0.35'); await click(p); const s = await st(p); ok('repaired', s, .3268, null, .35, undefined, s.p27.includes('35,00 ct → 32,68 ct')); return p; }],
  ];
  const run = async ([n, f]) => { try { const p = await f(); if (p.errs.length) { bad++; console.log('FAIL js errors in ' + n, p.errs); } await p.context().close(); } catch (e) { bad++; console.log('FAIL ' + n + ' ' + e.message.split('\n')[0]); } };
  const q = cases.slice(); await Promise.all([0, 1, 2].map(async () => { while (q.length) await run(q.shift()); }));
  console.log(bad ? bad + ' FAILED' : 'ALL OK'); await br.close(); process.exit(bad ? 1 : 0); })();
