/* 🏗️ „Mein Haus bauen“ (v303): das 3D-Haus entsteht aus einem Bauplan statt aus einer festen Form.
 * Der Plan liegt in bhe_h3d.plan (nur auf dem Gerät und der eigenen Bridge). Diese Datei macht daraus
 * die Flächen für den Zeichner in app.js (h3Frame), die iPhone-App und das Apple TV – und die Bedienung
 * zum Zusammenstellen. Wird vor app.js geladen; app.js-Helfer werden erst beim Aufruf benutzt.
 * Maße in Metern: x nach rechts, z zur Straße, Hausfront bei z = 0, Hausmitte bei x = 0. */
const H3P_FLOOR = 2.75, H3P_BASE = 0.25, H3P_YARD = 7, H3P_OV = 0.45;
const H3P_MOD = [1.13, 1.76];
const H3P_WALL = { weiss: ['Weiß', [240, 240, 235]], creme: ['Creme', [240, 229, 203]], gelb: ['Gelb', [238, 214, 150]], grau: ['Grau', [190, 193, 197]],
  klinker: ['Klinker', [160, 90, 72]], holz: ['Holz', [170, 128, 88]] };
const H3P_TILE = { rot: ['Rot', [158, 76, 56]], braun: ['Braun', [98, 68, 54]], anthrazit: ['Anthrazit', [60, 62, 68]], schiefer: ['Schiefer', [78, 86, 98]] };
const H3P_TYPE = { efh: 'Freistehend', dhh: 'Doppelhaushälfte', rh: 'Reihenhaus (Mitte)' };
const H3P_ROOF = { sattel: 'Satteldach', walm: 'Walmdach', pult: 'Pultdach', flach: 'Flachdach' };
const H3P_SIDE = { f: 'vorne', b: 'hinten', l: 'linke Seite', r: 'rechte Seite' };
const H3P_DEF = { v: 1, type: 'efh', w: 10, d: 9, fl: 1, knee: 0.8, roof: 'sattel', ridge: 'x', low: 'b', pitch: 40, d1: 1, d2: 0, chim: 1,
  wall: 'weiss', tile: 'rot', dside: 'f', dpos: 'm', wf: [2, 2, 2], wb: [2, 2, 2], wl: [1, 1, 1], wr: [1, 1, 1], wg: 1, wa: 2,
  annex: 'none', aw: 4, al: 5, gar: 'garage', gside: 'r', gsize: 1, gback: 0, pv: { f: 12 }, hp: 'l', wbox: 1, car: 1, terr: 1, hedge: 1, trees: 1 };
const H3P_TPL = {
  efh: ['🏠', 'Einfamilienhaus', {}],
  villa: ['🏛️', 'Stadtvilla', { w: 10, d: 10, fl: 2, knee: 0, roof: 'walm', pitch: 25, d1: 0, tile: 'anthrazit', wf: [2, 3, 2], wb: [3, 3, 2], pv: { f: 8, l: 6 }, gsize: 2 }],
  bungalow: ['🛖', 'Bungalow', { w: 14, d: 9, fl: 1, knee: 0, roof: 'walm', pitch: 24, d1: 0, wf: [3, 2, 2], wb: [4, 2, 2], wl: [2, 1, 1], wr: [2, 1, 1], tile: 'braun', pv: { f: 16 } }],
  dhh: ['🏘️', 'Doppelhaushälfte', { type: 'dhh', w: 7.5, d: 10, fl: 2, knee: 0, pitch: 36, d1: 0, wf: [1, 2, 2], wb: [2, 2, 2], gside: 'r', pv: { f: 10 } }],
  rh: ['🧱', 'Reihenhaus', { type: 'rh', w: 6, d: 11, fl: 2, knee: 0, pitch: 36, d1: 0, wf: [1, 2, 2], wb: [1, 2, 2], dpos: 'l', wall: 'klinker', gar: 'none', hp: 'b', pv: { b: 8 } }],
  giebel: ['⛪', 'Giebel zur Straße', { w: 8.5, d: 12, ridge: 'z', pitch: 42, d1: 0, wl: [2, 1, 1], wr: [2, 1, 1], wg: 2, hp: 'b', pv: { r: 14 } }],
  modern: ['🟦', 'Modern mit Flachdach', { w: 11, d: 9, fl: 2, knee: 0, roof: 'flach', d1: 0, chim: 0, wf: [2, 3, 2], wb: [3, 3, 2], annex: 'l', aw: 4, al: 6, gar: 'carport', gsize: 2, tile: 'anthrazit', pv: { m: 16 } }],
};
const H3P_LIM = { w: [5, 20, 0.5], d: [6, 18, 0.5], fl: [1, 3, 1], knee: [0, 1.5, 0.1], pitch: [5, 55, 1], d1: [0, 3, 1], d2: [0, 3, 1], wg: [0, 3, 1], wa: [0, 5, 1],
  aw: [2, 8, 0.5], al: [2, 12, 0.5], gsize: [1, 2, 1], gback: [0, 10, 0.5] };

// a clean plan from anything stored: unknown values fall back, numbers stay within their limits
function h3pNorm(raw) {
  const r = raw && typeof raw === 'object' && !Array.isArray(raw) ? raw : {}, p = Object.assign({}, H3P_DEF);
  const pick = (k, ok) => { if (r[k] != null && (Array.isArray(ok) ? ok : Object.keys(ok)).includes(r[k])) p[k] = r[k]; };
  pick('type', H3P_TYPE); pick('roof', H3P_ROOF); pick('wall', H3P_WALL); pick('tile', H3P_TILE); pick('ridge', ['x', 'z']); pick('low', H3P_SIDE);
  pick('dside', ['f', 'l', 'r']); pick('dpos', ['l', 'm', 'r']); pick('annex', ['none', 'l', 'r', 'b']); pick('gar', ['none', 'garage', 'carport']);
  pick('gside', ['l', 'r']); pick('hp', ['none', 'f', 'b', 'l', 'r']);
  Object.entries(H3P_LIM).forEach(([k, [lo, hi]]) => { const n = Number(r[k]); if (r[k] != null && r[k] !== '' && isFinite(n)) p[k] = Math.max(lo, Math.min(hi, n)); });
  ['fl', 'd1', 'd2', 'wg', 'wa', 'gsize'].forEach(k => { p[k] = Math.round(p[k]); });
  ['wf', 'wb', 'wl', 'wr'].forEach(k => { const a = Array.isArray(r[k]) ? r[k] : []; p[k] = H3P_DEF[k].map((d, i) => { const n = Math.round(Number(a[i])); return a[i] != null && isFinite(n) ? Math.max(0, Math.min(6, n)) : d; }); });
  ['chim', 'wbox', 'car', 'terr', 'hedge', 'trees'].forEach(k => { if (r[k] != null) p[k] = r[k] ? 1 : 0; });
  const pv = r.pv && typeof r.pv === 'object' ? r.pv : H3P_DEF.pv; p.pv = {};
  ['f', 'b', 'l', 'r', 'm', 'a', 'g'].forEach(k => { const n = Math.round(Number(pv[k])); if (n > 0) p.pv[k] = Math.min(80, n); });
  // what belongs together: neighbours, roof shapes
  if (p.type === 'rh') { p.gar = 'none'; if (p.annex !== 'b') p.annex = 'none'; if (p.hp === 'l' || p.hp === 'r') p.hp = 'b'; p.dside = 'f'; }
  if (p.type === 'dhh') { const nb = p.gside === 'r' ? 'l' : 'r'; if (p.annex === nb) p.annex = 'none'; if (p.hp === nb) p.hp = 'f'; if (p.dside === nb) p.dside = 'f'; }
  if (p.roof === 'walm') p.ridge = p.type === 'efh' ? (p.w >= p.d ? 'x' : 'z') : 'x';
  if (p.type !== 'efh' && p.roof === 'pult' && (p.low === 'l' || p.low === 'r')) p.low = 'b';
  if (p.roof === 'pult') p.pitch = Math.min(p.pitch, 25);
  if (p.roof === 'walm') p.pitch = Math.min(p.pitch, 45);
  if (p.roof === 'sattel' || p.roof === 'walm') p.pitch = Math.max(p.pitch, 12);
  return p;
}
// first plan of a new installation: the template, without what the household does not have
function h3pFresh() {
  const h = typeof homeGet === 'function' ? homeGet() : null, p = Object.assign({}, H3P_DEF);
  if (h) { if (h.hp === 'no') p.hp = 'none'; if (h.pv === 'no') p.pv = {}; if (h.car === 'no') { p.car = 0; p.wbox = 0; } }
  return h3pNorm(p);
}
const h3pNbSides = p => p.type === 'rh' ? ['l', 'r'] : p.type === 'dhh' ? [p.gside === 'r' ? 'l' : 'r'] : [];

/* the house as polygons, sprites and the fixed points the drawing needs (same form as the old model) */
function h3PlanScene(cfg) {
  const p = h3pNorm(cfg.plan), K = h3Kit(true), { P, S, add, box, win } = K, illu = cfg.style !== 'real';
  const wall = H3P_WALL[p.wall][1], tile = H3P_TILE[p.tile][1], dark = H3C.dark, slate = H3C.slate;
  // like the kit's grid, but the strips show no joints: only the outer edges are drawn
  const grid = (a, b, c, d, nu, nv, col, o) => {
    const n0 = P.length; K.grid(a, b, c, d, nu, nv, col, o);
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const q = P[n0 + i * nv + j], v = q.v, e = []; if (!j) e.push([v[0], v[1]]); if (j === nv - 1) e.push([v[3], v[2]]); if (!i) e.push([v[0], v[3]]); if (i === nu - 1) e.push([v[1], v[2]]); q.el = e; }
  };
  const hw = p.w / 2, x0 = -hw, x1 = hw, zF = 0, zB = -p.d, nbs = h3pNbSides(p), EH = H3P_BASE + p.fl * H3P_FLOOR + (p.roof === 'flach' ? 0 : Math.max(0.35, p.knee));
  const faceAz = (Number(cfg.face) || 0), wins = [], pvf = [], hi = [], shadows = [], flows = {}, cards = {};
  const blk = (a, b, y, c, d) => [[a, 0, c], [b, 0, c], [b, 0, d], [a, 0, d], [a, y, c], [b, y, c], [b, y, d], [a, y, d]];
  // a side of a box: o = its left end seen from outside, u = to the right, n = outwards, L = length
  const frame = (s, a, b, c, d) => s === 'f' ? { o: [a, 0, d], u: [1, 0, 0], n: [0, 0, 1], L: b - a } : s === 'b' ? { o: [b, 0, c], u: [-1, 0, 0], n: [0, 0, -1], L: b - a }
    : s === 'r' ? { o: [b, 0, d], u: [0, 0, -1], n: [1, 0, 0], L: d - c } : { o: [a, 0, c], u: [0, 0, 1], n: [-1, 0, 0], L: d - c };
  const at = (f, a, y, q) => vadd(vadd(vadd(f.o, vmul(f.u, a)), [0, y, 0]), vmul(f.n, q || 0));
  const LEFT = { f: 'l', b: 'r', r: 'f', l: 'b' }, RIGHT = { f: 'r', b: 'l', r: 'b', l: 'f' };
  const brickLines = (a, b, y0, y1, f) => { const l = []; for (let y = y0 + 0.3; y < y1; y += 0.3) l.push([at(f, a, y, 0.005), at(f, b, y, 0.005)]); return l; };
  const wallOf = (f, a, b, y0, y1, col, o) => {
    const nu = Math.max(1, Math.ceil((b - a) / 2.5)), nv = Math.max(1, Math.round((y1 - y0) / H3P_FLOOR));
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) {
      const u0 = a + (b - a) * i / nu, u1 = a + (b - a) * (i + 1) / nu, w0 = y0 + (y1 - y0) * j / nv, w1 = y0 + (y1 - y0) * (j + 1) / nv;
      const ln = p.wall === 'klinker' && !(o && o.plain) ? brickLines(u0, u1, w0, w1, f) : null;
      const A = at(f, u0, w0), B = at(f, u1, w0), C = at(f, u1, w1), D = at(f, u0, w1), el = []; if (!j) el.push([A, B]); if (j === nv - 1) el.push([D, C]); if (!i) el.push([A, D]); if (i === nu - 1) el.push([B, C]);
      add([A, B, C, D], col, Object.assign({ out: f.n, el }, o, ln ? { lines: ln, lc: 'rgba(70,40,34,.35)', lw: 0.6 } : {}));
    }
  };
  const gables = {};                                 // triangles above the eaves, for the gable windows
  /* body with roof over a rectangle; nb = the neighbour's part (plain). Returns the slopes (for PV and dormers) */
  const house = (a, b, own) => {
    const nb = own ? {} : { nb: true }, col = own ? wall : p.wall === 'weiss' ? H3C.wall2 : wall.map(x => x * 0.93 + 8), rc = own ? tile : tile.map(x => x * 0.9 + 14);
    const party = s => own ? nbs.includes(s) : a < x0 ? s === 'r' : s === 'l';              // no wall and no overhang there
    const open = s => !party(s), fr = s => frame(s, a, b, zB, zF), slopes = [], tan = Math.tan(p.pitch * Math.PI / 180);
    ['f', 'b', 'l', 'r'].forEach(s => { if (open(s)) { const f = fr(s); wallOf(f, 0, f.L, 0, EH, col, Object.assign({ bias: 0.5 }, nb));
      const nu = Math.max(1, Math.ceil(f.L / 2.5)); for (let i = 0; i < nu; i++) { const q0 = f.L * i / nu + 0.001, q1 = f.L * (i + 1) / nu - 0.001; add([at(f, q0, 0), at(f, q1, 0), at(f, q1, 0.3), at(f, q0, 0.3)], H3C.plinth, Object.assign({ out: f.n, decal: 0.5, el: [] }, nb)); } } });
    if (p.roof === 'flach') {
      box(a - (open('l') ? 0.12 : 0), b + (open('r') ? 0.12 : 0), EH, EH + 0.3, zB - 0.12, zF + 0.12, dark, Object.assign({ top: H3C.flat, bias: -0.2 }, nb));
      if (own) shadows.push({ p: blk(a, b, EH + 0.3, zB, zF), b: 0 });
      return { slopes, top: EH + 0.3 };
    }
    const slopeFace = (s, run, yLow, rise, tl, tr, ends) => {
      const f = fr(s), ol = open(LEFT[s]) ? (ends[0] === 'hip' ? H3P_OV : 0.3) : 0, or = open(RIGHT[s]) ? (ends[1] === 'hip' ? H3P_OV : 0.3) : 0;
      const A = at(f, -ol, yLow, H3P_OV), L = f.L + ol + or, up = vadd(vmul(f.n, -run), [0, rise, 0]), H = Math.hypot(run, rise), sv = vmul(up, 1 / H);
      let n = vcross(f.u, sv); if (n[1] < 0) n = vmul(n, -1);
      const B = vadd(A, vmul(f.u, L)), C = vadd(vadd(B, up), vmul(f.u, -tr)), D = vadd(vadd(A, up), vmul(f.u, tl));
      grid(A, B, C, D, Math.max(2, Math.ceil(L / 3)), 4, rc, Object.assign({ out: n, kind: 'roof', bias: -0.5, hl: 2, lc: 'rgba(20,16,16,.3)', lw: 0.7 }, nb));
      add([vadd(A, [0, -0.18, 0]), vadd(B, [0, -0.18, 0]), B, A].map(v => vadd(v, vmul(f.n, 0.02))), [176, 180, 184], Object.assign({ out: f.n, bias: -0.5 }, nb));
      // verge boards at open gable ends
      [[A, D, LEFT[s], ends[0]], [B, C, RIGHT[s], ends[1]]].forEach(([q, t, e, kind]) => { if (kind === 'gable' && open(e))
        add([vadd(q, [0, -0.22, 0]), q, t, vadd(t, [0, -0.22, 0])], dark, Object.assign({ out: fr(e).n, bias: -0.5 }, nb)); });
      const sl = { s, A, u: f.u, sv, n, L, H, tl, tr, ol, obs: [], f, run, yLow };
      slopes.push(sl); return sl;
    };
    if (p.roof === 'pult') {
      const s = p.low, back = { f: 'b', b: 'f', l: 'r', r: 'l' }[s], dep = (s === 'f' || s === 'b') ? p.d : b - a, top = EH + tan * dep;
      slopeFace(s, dep + 2 * H3P_OV, EH - tan * H3P_OV, tan * (dep + 2 * H3P_OV), 0, 0, ['gable', 'gable']);
      const fb = fr(back); if (open(back)) wallOf(fb, 0, fb.L, EH, top, col, nb);
      [LEFT[s], RIGHT[s]].forEach(e => { if (!open(e)) return; const f = fr(e), leftHigh = LEFT[e] === back;
        add(leftHigh ? [at(f, 0, EH), at(f, f.L, EH), at(f, 0, top)] : [at(f, 0, EH), at(f, f.L, EH), at(f, f.L, top)], col, Object.assign({ out: f.n }, nb)); });
      if (own) shadows.push({ p: blk(a, b, EH, zB, zF).concat([at(fb, 0, top), at(fb, fb.L, top)]), b: 0 });
      return { slopes, top };
    }
    const X = p.ridge === 'x', half = (X ? p.d : b - a) / 2, RH = EH + tan * half, run = half + H3P_OV, rise = tan * run, S1 = X ? ['f', 'b'] : ['r', 'l'], S2 = X ? ['l', 'r'] : ['f', 'b'];
    const len = X ? b - a : p.d, hip = s => p.roof === 'walm' && open(s), hips = S2.filter(hip).length;
    const inset = hips ? Math.min(run, (len + hips * H3P_OV) / (hips === 2 ? 2 : 1) - 0.02) : 0;
    S1.forEach(s => slopeFace(s, run, EH - tan * H3P_OV, rise, hip(LEFT[s]) ? inset : 0, hip(RIGHT[s]) ? inset : 0, [hip(LEFT[s]) ? 'hip' : 'gable', hip(RIGHT[s]) ? 'hip' : 'gable']));
    S2.forEach(s => {
      if (!open(s)) return; const f = fr(s);
      if (hip(s)) { slopeFace(s, inset, EH - tan * H3P_OV, rise, run, run, ['hip', 'hip']); return; }
      const ln = []; for (let y = EH + 0.3; y < RH - 0.2; y += 0.3) { const q = (RH - y) / tan; ln.push([at(f, f.L / 2 - q, y, 0.005), at(f, f.L / 2 + q, y, 0.005)]); }
      add([at(f, 0, EH), at(f, f.L, EH), at(f, f.L / 2, RH)], col, Object.assign({ out: f.n }, nb, p.wall === 'klinker' ? { lines: ln, lc: 'rgba(70,40,34,.35)', lw: 0.6 } : {}));
      if (own) gables[s] = { f, h: RH - EH, tan };
    });
    if (own) shadows.push({ p: blk(a, b, EH, zB, zF).concat(X ? [[a + (hip('l') ? inset : 0), RH, -p.d / 2], [b - (hip('r') ? inset : 0), RH, -p.d / 2]] : [[0, RH, zF - (hip('f') ? inset : 0)], [0, RH, zB + (hip('b') ? inset : 0)]]), b: 0 });
    return { slopes, top: RH };
  };
  const nbWin = a => ['f', 'b'].forEach(s => { const f = frame(s, a, a + p.w, zB, zF);
    for (let i = 0; i < p.fl; i++) { const n = Math.min(Math.max(1, p['w' + s][i]), Math.floor(f.L / 1.6)), sl = f.L / n; for (let j = 0; j < n; j++) { const w = Math.min(1.35, sl * 0.62); win(null, at(f, sl * (j + 0.5) - w / 2, H3P_BASE + i * H3P_FLOOR + 0.9), f.u, [0, 1, 0], f.n, w, 1.25); } } });
  const main = house(x0, x1, true);
  if (cfg.neighbor) nbs.forEach(s => { const a = s === 'l' ? x0 - p.w : x1; house(a, a + p.w, false); nbWin(a); shadows.push({ p: blk(a, a + p.w, EH, zB, zF), b: 0 }); });
  else nbs.forEach(s => {                            // party wall without the neighbour: closed up to the ridge
    const f = frame(s, x0, x1, zB, zF), top = [];
    if (p.roof === 'sattel' && p.ridge === 'x' || p.roof === 'walm') top.push(at(f, f.L / 2, main.top));
    else if (p.roof === 'pult') top.push(s === 'r' ? (p.low === 'f' ? at(f, f.L, main.top) : at(f, 0, main.top)) : (p.low === 'f' ? at(f, 0, main.top) : at(f, f.L, main.top)));
    wallOf(f, 0, f.L, 0, EH, H3C.wall2, { plain: true });
    if (top.length) add([at(f, 0, EH), at(f, f.L, EH)].concat(top), H3C.wall2, { out: f.n });
  });

  /* annex (one floor, flat roof) and garage / carport; cover = pieces of the ground floor walls they hide */
  const cover = { f: [], b: [], l: [], r: [] }, AH = 3.1, flats = [];
  let ax = null, gx = null;
  const flatTop = (id, a, b, c, d, y) => flats.push({ id, a, b, c, d, y });
  const cube = (a, b, c, d, y, col) => { ['f', 'b', 'l', 'r'].forEach(s => { const f = frame(s, a, b, c, d); wallOf(f, 0, f.L, 0, y, col, { bias: 0.2 }); }); };
  if (p.annex !== 'none') {
    const long = Math.min(p.al, p.annex === 'b' ? p.w : p.d);
    const [a, b, c, d] = p.annex === 'b' ? [x0, x0 + long, zB - p.aw, zB] : p.annex === 'l' ? [x0 - p.aw, x0, zB, zB + long] : [x1, x1 + p.aw, zB, zB + long];
    ax = { a, b, c, d, s: p.annex }; cube(a, b, c, d, AH, wall);
    box(a - 0.1, b + 0.1, AH, AH + 0.22, c - 0.1, d + 0.1, dark, { top: H3C.flat, bias: -0.1 });
    flatTop('a', a, b, c, d, AH + 0.22); shadows.push({ p: blk(a, b, AH + 0.2, c, d), b: 0 });
    if (p.annex === 'b') cover.b.push([p.w - long, p.w]); else if (p.annex === 'l') cover.l.push([0, long]); else cover.r.push([p.d - long, p.d]);
  }
  const gs = p.gside === 'r' ? 1 : -1;
  if (p.gar !== 'none') {
    const gw = p.gsize === 2 ? 6 : 3.3, zg = zF - p.gback, off = ax && ax.s === p.gside && ax.d > zg - 6.2 ? p.aw : 0, near = gs * (hw + off + 0.02), far = near + gs * gw;
    const a = Math.min(near, far), b = Math.max(near, far); gx = { a, b, c: zg - 6.2, d: zg };
    if (!off) { const k = [Math.max(0, p.gback), Math.min(p.d, p.gback + 6.2)]; if (k[1] > k[0]) (p.gside === 'r' ? cover.r.push(k) : cover.l.push([p.d - k[1], p.d - k[0]])); }
    if (p.gar === 'garage') {
      cube(a, b, gx.c, gx.d, 2.7, wall);
      box(a - 0.08, b + 0.08, 2.7, 2.9, gx.c - 0.08, gx.d + 0.08, [246, 246, 242], { top: [96, 98, 102], bias: -0.1 });
      flatTop('g', a, b, gx.c, gx.d, 2.9);
      const gl = []; for (let y = 0.35; y < 2.2; y += 0.33) gl.push([[a + 0.4, y, gx.d + 0.025], [b - 0.4, y, gx.d + 0.025]]);
      add([[a + 0.4, 0, gx.d + 0.02], [b - 0.4, 0, gx.d + 0.02], [b - 0.4, 2.25, gx.d + 0.02], [a + 0.4, 2.25, gx.d + 0.02]], [110, 114, 120], { out: [0, 0, 1], lines: gl, lc: 'rgba(70,72,76,.8)', lw: 0.8, decal: 1, kind: 'gdoor', gid: 'g1' });
    } else {
      const post = [110, 92, 74];
      [[a + 0.12, gx.c + 0.12], [b - 0.12, gx.c + 0.12], [a + 0.12, gx.d - 0.12], [b - 0.12, gx.d - 0.12]].forEach(([x, z]) => box(x - 0.07, x + 0.07, 0, 2.5, z - 0.07, z + 0.07, post));
      box(a - 0.1, b + 0.1, 2.5, 2.7, gx.c - 0.1, gx.d + 0.1, post, { top: [96, 98, 102] });
      flatTop('g', a, b, gx.c, gx.d, 2.7);
    }
    shadows.push({ p: blk(a, b, 2.8, gx.c, gx.d), b: 0 });
  }
  if (p.roof === 'flach') flatTop('m', x0, x1, zB, zF, EH + 0.3);

  /* windows: evenly over the free part of each wall, the front door takes one place in its row */
  const freeOf = (s, L) => { let a = 0, best = [0, 0]; cover[s].slice().sort((p1, p2) => p1[0] - p2[0]).concat([[L, L]]).forEach(([c, d]) => { if (c - a > best[1] - best[0]) best = [a, c]; a = Math.max(a, d); }); return best; };
  const posName = (i, n) => n < 2 ? '' : n === 2 ? [' links', ' rechts'][i] : n === 3 ? [' links', ' Mitte', ' rechts'][i] : ` ${i + 1} von ${n}`;
  const addWin = (id, name, guess, f, a, y, w, h, opt, high) => { win(id, at(f, a - w / 2, y), f.u, [0, 1, 0], f.n, w, h, opt); wins.push([id, name, guess || '', '']); if (high) hi.push(id); };
  const upper = p.roof === 'sattel' && p.pitch >= 30, flName = i => i === 0 ? 'Erdgeschoss' : p.fl === 2 ? 'Obergeschoss' : i + '. Obergeschoss';
  const cnt = {}, guessOf = (s, i, k) => { const key = s + (i ? 1 : 0), n = (cnt[key] = (cnt[key] || 0) + 1);
    if (!i) { if (s === 'f') return n === 1 ? 'Küche' : n === 2 ? (p.fl === 1 && !upper ? 'Schlafzimmer' : 'Gäste-WC') : n === 3 ? 'Kinderzimmer 1' : 'Büro'; if (s === 'b') return n < 3 ? 'Wohnzimmer' : n === 3 ? 'Esszimmer' : 'Kinderzimmer 2'; return s === 'l' ? 'Esszimmer' : 'Büro'; }
    return s === 'f' ? (n % 2 ? 'Kinderzimmer 1' : 'Kinderzimmer 2') : s === 'b' ? (n === 2 ? 'Bad' : 'Schlafzimmer') : s === 'l' ? 'Schlafzimmer' : 'Bad'; };
  let door = null, terrA = null;
  ['f', 'b', 'l', 'r'].forEach(s => {
    if (nbs.includes(s)) return;
    const f = frame(s, x0, x1, zB, zF), cl = p['w' + s];
    for (let i = 0; i < p.fl; i++) {
      const [a, b] = i ? [0, f.L] : freeOf(s, f.L), hasDoor = !i && p.dside === s && b - a > 1.6, slotMax = Math.max(0, Math.floor((b - a) / 1.15));
      const n = Math.min(cl[i], Math.max(0, slotMax - (hasDoor ? 1 : 0))), m = n + (hasDoor ? 1 : 0); if (!m) continue;
      const sl = (b - a) / m, di = hasDoor ? (p.dpos === 'l' ? 0 : p.dpos === 'r' ? m - 1 : Math.floor(m / 2)) : -1;
      const td = s === 'b' && !i && p.terr ? n - 1 : -1;       // the last one at the back is the terrace door
      let k = 0;
      for (let j = 0; j < m; j++) {
        const c = a + sl * (j + 0.5), y0 = H3P_BASE + i * H3P_FLOOR;
        if (j === di) { door = { f, c }; continue; }
        const nm = `${flName(i)} ${H3P_SIDE[s]}`;
        if (k === td) { const w = Math.min(2.4, sl * 0.8); addWin(s + i + k, `Terrassentür${n > 1 ? ' (' + nm + posName(k, n) + ')' : ''}`, 'Wohnzimmer', f, c, 0.1, w, 2.2, { bars: [w > 1.5 ? 1 : 0, 0] }); terrA = [Math.max(a, c - 2.4), Math.min(b, c + 2.4)]; }
        else addWin(s + i + k, nm + posName(k, n), guessOf(s, i, k), f, c, y0 + 0.9, Math.min(1.35, sl * 0.62), 1.25, null, i > 0);
        k++;
      }
    }
    if (gables[s] && p.wg && gables[s].h > 2) {                      // in the gable, under the roof
      const g = gables[s], y = EH + Math.max(0.15, 0.9 - p.knee), top = y + 1.15, q = f.L / 2 - (top - EH) / g.tan - 0.35, n = q > 1.3 ? Math.min(p.wg, Math.max(1, Math.floor(2 * q / 1.2))) : q > 0.35 ? 1 : 0;
      for (let j = 0; j < n; j++) addWin('g' + s + j, `Giebel ${H3P_SIDE[s]}${posName(j, n)}`, p.fl === 1 ? (s === 'l' || s === 'f' ? 'Schlafzimmer' : 'Bad') : '', f, f.L / 2 + (j - (n - 1) / 2) * (2 * q / n), y, Math.min(0.95, 2 * q / n * 0.7), 1.1, { box: false }, true);
    }
  });
  if (ax && p.wa) {
    const sd = ax.s, f = frame(sd, ax.a, ax.b, ax.c, ax.d), n = Math.min(p.wa, Math.floor(f.L / 1.15)), sl = f.L / Math.max(1, n);
    for (let j = 0; j < n; j++) addWin('a' + j, 'Anbau' + posName(j, n), 'Büro', f, sl * (j + 0.5), H3P_BASE + 0.75, Math.min(1.5, sl * 0.66), 1.4, null);
  }
  // dormers on the two long slopes
  let dormOk = false;
  if (p.roof === 'sattel') [[0, p.d1], [1, p.d2]].forEach(([si, cntD]) => {
    const sl = main.slopes[si], f = sl.f, tan = Math.tan(p.pitch * Math.PI / 180), q0 = Math.min(1.1, (sl.run - H3P_OV) * 0.3), yb = EH + q0 * tan, h = Math.min(1.35, main.top - yb - 0.75);
    if (h < 0.85) return; dormOk = true;
    const n = Math.min(cntD, Math.floor(f.L / 2.2));
    for (let j = 0; j < n; j++) {
      const c = f.L * (j + 0.5) / n, w = 0.75, yt = yb + h, yr = yt + 0.4, q1 = (yt - EH) / tan, q2 = (yr - EH) / tan, V = (a, y, q) => at(f, a, y, -q), nL = vmul(f.u, -1);
      add([V(c - w, yb, q0), V(c + w, yb, q0), V(c + w, yt, q0), V(c - w, yt, q0)], slate, { bias: -1, out: f.n });
      add([V(c - w - 0.04, yt, q0 - 0.02), V(c + w + 0.04, yt, q0 - 0.02), V(c, yr, q0 - 0.02)], slate, { bias: -1, out: f.n });
      add([V(c - w, yb, q0), V(c - w, yt, q0), V(c - w, yt, q1)], slate, { bias: -1, out: nL });
      add([V(c + w, yb, q0), V(c + w, yt, q0), V(c + w, yt, q1)], slate, { bias: -1, out: f.u });
      add([V(c - w - 0.12, yt - 0.05, q0 - 0.18), V(c, yr, q0 - 0.18), V(c, yr, q2), V(c - w - 0.12, yt - 0.05, q1)], tile, { bias: -1.1, out: vadd(nL, [0, 1.5, 0]), kind: 'roof' });
      add([V(c + w + 0.12, yt - 0.05, q0 - 0.18), V(c, yr, q0 - 0.18), V(c, yr, q2), V(c + w + 0.12, yt - 0.05, q1)], tile, { bias: -1.1, out: vadd(f.u, [0, 1.5, 0]), kind: 'roof' });
      addWin('d' + sl.s + j, `Gaube ${H3P_SIDE[sl.s]}${posName(j, n)}`, j ? 'Kinderzimmer 2' : 'Kinderzimmer 1', { o: at(f, 0, 0, -q0), u: f.u, n: f.n }, c, yb + 0.22, 1.0, h - 0.42, { box: false }, true);
      const cosP = Math.cos(p.pitch * Math.PI / 180); sl.obs.push([c - w - 0.2 + sl.ol, c + w + 0.2 + sl.ol, (q0 + H3P_OV - 0.2) / cosP, (q2 + H3P_OV + 0.05) / cosP]);
    }
  });
  if (p.chim) {
    if (p.roof === 'flach') box(x1 - 2.6, x1 - 2.1, EH + 0.3, EH + 1.3, zB + 1.2, zB + 1.7, slate, { top: [40, 42, 46] });
    else {
      const sl = main.slopes[main.slopes.length > 1 ? 1 : 0], m = vadd(vadd(sl.A, vmul(sl.u, sl.L * 0.32)), vmul(sl.sv, Math.max(0.5, sl.H - 0.9)));
      box(m[0] - 0.28, m[0] + 0.28, m[1] - 0.35, main.top + 0.75, m[2] - 0.28, m[2] + 0.28, slate, { top: [40, 42, 46], bias: -1.2 });
      box(m[0] - 0.35, m[0] + 0.35, main.top + 0.75, main.top + 0.86, m[2] - 0.35, m[2] + 0.35, [70, 72, 76], { bias: -1.3 });
      sl.obs.push([sl.L * 0.32 - 0.5, sl.L * 0.32 + 0.5, sl.H - 1.4, sl.H]);
    }
  }

  /* PV: modules lie in rows on the slopes, tilted 12° towards the south on flat roofs */
  const areas = [], pvAt = {}, FN = { f: 'Dach vorne', b: 'Dach hinten', l: 'Dach links', r: 'Dach rechts', m: 'Flachdach', a: 'Anbau', g: p.gar === 'carport' ? 'Carport' : 'Garage' };
  const azOf = n => ((faceAz - Math.atan2(n[0], n[2]) * 180 / Math.PI) % 360 + 360) % 360;
  const used = (id, n, az, tilt) => { if (n) pvf.push({ id, name: FN[id], mods: n, str: 0, az: Math.round(az) % 360, tilt: Math.round(tilt) }); };
  main.slopes.forEach(sl => {
    const [mw, mh] = H3P_MOD, gw = mw + 0.03, gh = mh + 0.03, rows = Math.max(0, Math.floor((sl.H - 0.45) / gh)), cells = [];
    for (let r = 0; r < rows; r++) {
      const s0 = 0.28 + r * gh, s1 = s0 + mh, a = sl.tl * s1 / sl.H + 0.3, b = sl.L - sl.tr * s1 / sl.H - 0.3, mid = (sl.L + sl.tl - sl.tr) / 2, row = [];
      const hit = x => sl.obs.some(o => x < o[1] && x + mw > o[0] && s0 < o[3] && s1 > o[2]);
      const fitN = Math.max(0, Math.floor((b - a + 0.03) / gw)), start = (a + b) / 2 - (fitN * gw - 0.03) / 2;
      for (let i = 0; i < fitN; i++) { const x = start + i * gw; if (!hit(x)) row.push(x); }
      row.sort((x, y) => Math.abs(x + mw / 2 - mid) - Math.abs(y + mw / 2 - mid)); cells.push({ s0, row, clear: !sl.obs.some(o => s0 < o[3] && s1 > o[2]), a, b, mid });
    }
    const cap = cells.reduce((t, c) => t + c.row.length, 0), want = Math.min(p.pv[sl.s] || 0, cap); areas.push({ id: sl.s, name: FN[sl.s], max: cap, az: Math.round(azOf(sl.n)) % 360, tilt: p.pitch }); if (!want) return;
    // as few rows as needed, but a block instead of one long line; in the middle of the slope where it is a rectangle
    let R = 1, best = null;
    for (R = 1; R <= cells.length; R++) {
      const maxOff = cells.length - R, off0 = sl.tl || sl.tr ? 0 : Math.floor(maxOff / 2);
      const offs = Array.from({ length: maxOff + 1 }, (_, i) => i).sort((u, v) => Math.abs(u - off0) - Math.abs(v - off0));
      const o = offs.find(q => cells.slice(q, q + R).reduce((t, c) => t + c.row.length, 0) >= want);
      if (o != null) { best = [o, R]; if (R > 1 || want < 7) break; }
    }
    if (!best) best = [0, cells.length];
    let left = want; const list = cells.slice(best[0], best[0] + best[1]), V = [];
    const room2 = list.map((_, i) => list.slice(i + 1).reduce((t, c) => t + c.row.length, 0));
    list.forEach((c, i) => {
      const n = Math.min(c.row.length, Math.max(Math.ceil(left / (list.length - i)), left - room2[i])); left -= n;
      const xs = c.clear ? Array.from({ length: n }, (_, k) => Math.max(c.a, Math.min(c.b - n * gw + 0.03, c.mid - (n * gw - 0.03) / 2)) + k * gw) : c.row.slice(0, n);
      xs.forEach(x => {
        const Q = (q, s) => vadd(vadd(vadd(sl.A, vmul(sl.u, q)), vmul(sl.sv, s)), vmul(sl.n, 0.08)), ln = [];
        for (let k = 1; k < 6; k++) ln.push([Q(x, c.s0 + mh * k / 6), Q(x + mw, c.s0 + mh * k / 6)]);
        ln.push([Q(x + mw / 2, c.s0), Q(x + mw / 2, c.s0 + mh)]);
        const v = [Q(x, c.s0), Q(x + mw, c.s0), Q(x + mw, c.s0 + mh), Q(x, c.s0 + mh)]; V.push(...v);
        add(v, H3C.pv, { out: sl.n, kind: 'pv', field: sl.s, lines: ln, lc: 'rgba(120,130,150,.35)', lw: 0.6, decal: 1 });
      });
    });
    used(sl.s, want, azOf(sl.n), Math.acos(Math.min(1, sl.n[1])) * 180 / Math.PI);
    const c = vmul(V.reduce((t, v) => vadd(t, v), [0, 0, 0]), 1 / V.length), e = vadd(vadd(c, vmul(sl.sv, -vdot(vsub(c, sl.A), sl.sv))), vmul(sl.n, 0.1));
    pvAt[sl.s] = [vadd(c, vmul(sl.n, 0.15)), e]; cards[sl.s] = vadd(c, [0, 0.9, 0]);
  });
  flats.forEach(r => {
    const dirs = [[0, 0, 1], [1, 0, 0], [0, 0, -1], [-1, 0, 0]], south = n => Math.abs(((azOf(n) - 180) + 540) % 360 - 180), n = dirs.slice().sort((a, b) => south(a) - south(b))[0];
    const alongX = n[2] !== 0, W = (alongX ? r.b - r.a : r.d - r.c) - 0.5, D = (alongX ? r.d - r.c : r.b - r.a) - 0.5, lw = 1.76, dp = 1.1, pitch = 1.45, tilt = 12 * Math.PI / 180;
    const per = Math.max(0, Math.floor((W + 0.04) / (lw + 0.04))), rows = Math.max(0, Math.floor((D + pitch - dp) / pitch)), cap = per * rows, want = Math.min(p.pv[r.id] || 0, cap);
    areas.push({ id: r.id, name: FN[r.id], max: cap, az: Math.round(azOf(n)) % 360, tilt: 12, flat: 1 }); if (!want) return;
    const cx = (r.a + r.b) / 2, cz = (r.c + r.d) / 2, used_ = Math.min(rows, Math.ceil(want / per) < 2 && want > 5 && rows > 1 ? 2 : Math.ceil(want / per)), u = alongX ? [1, 0, 0] : [0, 0, 1], V = [];
    let left = want; const kMax = Math.min(per, Math.ceil(want / used_));
    for (let i = 0; i < used_; i++) {
      const k = Math.min(per, Math.ceil(left / (used_ - i))); left -= k;
      const q = (i - (used_ - 1) / 2) * pitch;
      for (let j = 0; j < k; j++) {
        const a = (j - (kMax - 1) / 2) * (lw + 0.04), c = [cx + u[0] * a + n[0] * q, r.y, cz + u[2] * a + n[2] * q], lo = 0.06, hy = lo + Math.sin(tilt) * dp, hd = Math.cos(tilt) * dp / 2;
        const Q = (s, t) => vadd(c, vadd(vadd(vmul(u, s * lw / 2), vmul(n, -t * hd)), [0, lo + (hy - lo) * (t + 1) / 2, 0])), ln = [];      // t: −1 low front … +1 high back
        for (let m = 1; m < 6; m++) ln.push([vadd(Q(-1 + m / 3, -1), [0, 0.01, 0]), vadd(Q(-1 + m / 3, 1), [0, 0.01, 0])]);
        const v = [Q(-1, -1), Q(1, -1), Q(1, 1), Q(-1, 1)]; V.push(...v);
        add(v, H3C.pv, { out: vadd(vmul(n, 0.2), [0, 1, 0]), kind: 'pv', field: r.id, lines: ln, lc: 'rgba(120,130,150,.35)', lw: 0.6 });
        add([vadd(Q(-1, 1), [0, -hy, 0]), vadd(Q(1, 1), [0, -hy, 0]), Q(1, 1), Q(-1, 1)], [70, 74, 80], { out: vmul(n, -1) });
      }
    }
    used(r.id, want, azOf(n), 12);
    const c = vmul(V.reduce((t, v) => vadd(t, v), [0, 0, 0]), 1 / V.length);
    pvAt[r.id] = [vadd(c, [0, 0.3, 0]), [c[0], r.y + 0.3, r.d]]; cards[r.id] = vadd(c, [0, 0.8, 0]);
  });

  /* where the car, the door, the heat pump and the technics are */
  const doorP = door ? at(door.f, door.c, 0) : null;
  const carX = gx ? (p.gsize === 2 ? (gx.a + gx.b) / 2 + gs * 1.4 : (gx.a + gx.b) / 2) : p.type === 'rh' ? (doorP && doorP[0] > 0 ? x0 + 1.5 : x1 - 1.5) : gs * (hw + (ax && ax.s === p.gside ? p.aw : 0) + 2);
  const carZ = gx ? (p.gar === 'carport' ? gx.d - 2.9 : Math.min(3.5, gx.d + 3.2)) : p.type === 'rh' ? 3.3 : 1.2;
  if (door) {
    const f = door.f, c = door.c, ln = [0.5, 0.85, 1.2, 1.55].map(y => [at(f, c - 0.28, y, 0.03), at(f, c + 0.1, y, 0.03)]), dn = f.n;
    add([at(f, c - 0.5, 0.05, 0.02), at(f, c + 0.5, 0.05, 0.02), at(f, c + 0.5, 2.15, 0.02), at(f, c - 0.5, 2.15, 0.02)], [58, 62, 68], { out: dn, lines: ln, lc: 'rgba(225,225,220,.9)', lw: 1.2, decal: 1 });
    win('tuer', at(f, c + 0.2, 0.9), f.u, [0, 1, 0], dn, 0.16, 0.9, { box: false }); wins.push(['tuer', 'Haustür (Glas)', 'Flur', '']);
    const r0 = at(f, c - 0.95, 2.35, 0), r1 = at(f, c + 0.95, 2.35, 1.05);
    box(Math.min(r0[0], r1[0]), Math.max(r0[0], r1[0]), 2.35, 2.47, Math.min(r0[2], r1[2]), Math.max(r0[2], r1[2]), slate, { top: [70, 72, 76] });
    const s0 = at(f, c - 0.7, 0, 0), s1 = at(f, c + 0.7, 0, 0.9);
    box(Math.min(s0[0], s1[0]), Math.max(s0[0], s1[0]), 0, 0.06, Math.min(s0[2], s1[2]), Math.max(s0[2], s1[2]), [180, 178, 172]);
    const l0 = at(f, c - 0.72, 0, 0), l1 = at(f, c - 0.6, 0, 0.12);
    box(Math.min(l0[0], l1[0]), Math.max(l0[0], l1[0]), 1.9, 2.15, Math.min(l0[2], l1[2]), Math.max(l0[2], l1[2]), dark, { kind: 'entrylamp' });
    S.push({ kind: 'entryglow', p: at(f, c - 0.66, 2.0, 0.5), r: 1.1 });
  }
  let hp = null;
  if (p.hp !== 'none') {                              // outdoor unit in front of a free piece of wall, blowing away from it
    const s = p.hp, f = s === 'b' && ax && ax.s === 'b' && ax.b - ax.a > p.w - 1.8 ? frame('b', ax.a, ax.b, ax.c, ax.d) : frame(s, x0, x1, zB, zF), [a, b] = s === 'b' && f.o[2] !== zB ? [0, f.L] : freeOf(s, f.L);
    const doorNear = door && door.f.n[0] === f.n[0] && door.f.n[2] === f.n[2] ? door.c : null, carNear = s === 'f' && p.type === 'rh' ? carX - x0 : null;
    const terr = s === 'b' && terrA ? (terrA[0] + terrA[1]) / 2 : null, avoid = [doorNear, carNear, terr].filter(v => v != null);
    const c = [a + 1.0, b - 1.0].sort((u, v) => Math.min(...avoid.map(q => Math.abs(q - v)), 99) - Math.min(...avoid.map(q => Math.abs(q - u)), 99))[0], q0 = 0.35, q1 = 0.85;
    const bx = (u0, u1, y0, y1, w0, w1, col, o) => { const A = at(f, u0, 0, w0), B = at(f, u1, 0, w1); box(Math.min(A[0], B[0]), Math.max(A[0], B[0]), y0, y1, Math.min(A[2], B[2]), Math.max(A[2], B[2]), col, o); };
    bx(c - 0.56, c + 0.56, 0.12, 1.42, q0, q1, H3C.hp, { top: H3C.hpTop, kind: 'hp' }); bx(c - 0.54, c + 0.54, 0, 0.12, q0 + 0.02, q1 - 0.02, dark);
    const ring = [], R = (r, k) => at(f, c + Math.cos(k / 28 * Math.PI * 2) * r, 0.78 + Math.sin(k / 28 * Math.PI * 2) * r, q1 + 0.006);
    for (let k = 0; k < 28; k++) { ring.push([R(0.42, k), R(0.42, k + 1)]); ring.push([R(0.3, k), R(0.3, k + 1)]); }
    add([at(f, c - 0.52, 0.3, q1 + 0.004), at(f, c + 0.52, 0.3, q1 + 0.004), at(f, c + 0.52, 1.26, q1 + 0.004), at(f, c - 0.52, 1.26, q1 + 0.004)], [224, 226, 229], { out: f.n, lines: ring, lc: 'rgba(60,64,70,.8)', lw: 1, kind: 'hpface', decal: 1 });
    hp = { c: at(f, c, 0.78, q1 + 0.012), u: f.u, n: f.n, m: at(f, c, 0.85, (q0 + q1) / 2) };
    cards.hp = at(f, c, 1.6, 0.6);
  }
  // wallbox: on the garage's front next to the door, otherwise on a stand beside the car
  let wb = null;
  if (p.car && p.wbox) {
    const bxw = p.gar === 'garage' ? gx.a + 0.2 : carX - 1.45, bz = p.gar === 'garage' ? gx.d + 0.09 : carZ - 1.3;
    if (p.gar !== 'garage') { box(bxw - 0.05, bxw + 0.05, 0, 1.05, bz - 0.05, bz + 0.05, [150, 154, 160]); box(bxw - 0.13, bxw + 0.13, 0, 0.04, bz - 0.13, bz + 0.13, [150, 154, 160]); }
    box(bxw - 0.14, bxw + 0.14, 0.95, 1.6, bz - 0.08, bz + 0.08, H3C.wb, { top: [70, 74, 80] });
    add([[bxw - 0.1, 1.45, bz + 0.085], [bxw + 0.1, 1.45, bz + 0.085], [bxw + 0.1, 1.5, bz + 0.085], [bxw - 0.1, 1.5, bz + 0.085]], [90, 220, 140], { out: [0, 0, 1], kind: 'wbled', decal: 2 });
    wb = [bxw + (p.gar === 'garage' ? 0 : 0.14), 1.0, bz + 0.1];
  }

  /* ground: plot, street, driveway, path, terrace, hedge, trees */
  const objs = [x0, x1, carX - 1.6, carX + 1.6].concat(ax ? [ax.a, ax.b] : [], gx ? [gx.a, gx.b] : [], nbs.includes('l') ? [x0 - p.w] : [], nbs.includes('r') ? [x1 + p.w] : []);
  const XL = Math.min(...objs) - (nbs.includes('l') ? 0.6 : 3.2), XR = Math.max(...objs) + (nbs.includes('r') ? 0.6 : 3.2), back = Math.min(zB, ax ? ax.c : 0, gx ? gx.c : 0) - 9;
  const X0 = illu ? XL : XL - 14, X1 = illu ? XR : XR + 14, Z0 = illu ? back : back - 14, ZS = H3P_YARD, Z1 = ZS + (illu ? 5.6 : 16);
  const gg = (a, b, c, d, nu, nv, col, o, y) => grid([a, y || 0, d], [b, y || 0, d], [b, y || 0, c], [a, y || 0, c], nu, nv, col, Object.assign({ layer: 0, out: [0, 1, 0] }, o));
  gg(X0, X1, Z0, ZS, 8, 8, H3C.lawn, { kind: 'lawn' });
  gg(X0, X1, ZS, ZS + 1.2, 6, 1, H3C.walk, { kind: 'paved' }, 0.01);
  gg(X0, X1, ZS + 1.2, Z1, 8, 2, H3C.street, { kind: 'street' }, 0.005);
  for (let x = X0 + 1; x < X1 - 2; x += 4) gg(x, x + 2, ZS + 3.4, ZS + 3.55, 1, 1, [210, 210, 200], {}, 0.012);
  const dr = gx ? [gx.a + 0.15, gx.b - 0.15, p.gar === 'carport' ? gx.c + 0.1 : gx.d] : p.type === 'rh' ? [carX - 1.35, carX + 1.35, 0.5] : [carX - 1.6, carX + 1.6, carZ - 3];
  if (p.car || gx) gg(dr[0], dr[1], dr[2], ZS, 2, 4, H3C.asphalt, { kind: 'paved' }, 0.015);
  const path = (a, b, c, d) => gg(a, b, c, d, Math.max(1, Math.round((b - a) / 2)), Math.max(1, Math.round((d - c) / 2)), [186, 180, 170], { kind: 'paved' }, 0.017);
  if (doorP) {
    if (p.dside === 'f') path(doorP[0] - 0.65, doorP[0] + 0.65, 0, ZS);
    else { const q = doorP[0] + door.f.n[0] * 1.5; path(Math.min(doorP[0], q), Math.max(doorP[0], q), doorP[2] - 0.65, doorP[2] + 0.65); path(Math.min(q, doorP[0] + door.f.n[0] * 0.3), Math.max(q, doorP[0] + door.f.n[0] * 0.3), doorP[2], ZS); }
  }
  const garden = [], pathL = [];
  if (p.terr) {
    const f = frame('b', x0, x1, zB, zF), t = terrA || freeOf('b', f.L), A = at(f, t[0], 0), B = at(f, t[1], 0, 3.4), a = Math.min(A[0], B[0]), b = Math.max(A[0], B[0]);
    if (b - a > 1.2) {
      gg(a, b, zB - 3.4, zB, 2, 2, [212, 200, 184], { kind: 'paved' }, 0.02);
      const px = (a + b) / 2, pz = zB - 2.1, pr = 1.35, oc = [];
      box(px - 0.04, px + 0.04, 0, 2.4, pz - 0.04, pz + 0.04, [150, 154, 160]);
      for (let k = 0; k < 12; k++) { const w = k / 12 * Math.PI * 2; oc.push([px + Math.cos(w) * pr, 2.0, pz + Math.sin(w) * pr]); }
      for (let k = 0; k < 12; k++) { const q = oc[k], r = oc[(k + 1) % 12]; add([q, r, [px, 2.45, pz]], H3C.tent, { out: [(q[0] + r[0]) / 2 - px, 3.2, (q[2] + r[2]) / 2 - pz], two: true }); }
      S.push({ kind: 'gardenbulb', p: [a + 0.25, 0.8, zB - 3.2], r: 0.14 }); box(a + 0.22, a + 0.28, 0, 0.72, zB - 3.23, zB - 3.17, dark); garden.push([[a + 0.25, 0, zB - 3.1], 3.2, 0.4]);
    }
  }
  if (!garden.length) { S.push({ kind: 'gardenbulb', p: [0, 0.8, zB - 2.2], r: 0.14 }); box(-0.03, 0.03, 0, 0.72, zB - 2.23, zB - 2.17, dark); garden.push([[0, 0, zB - 2.2], 3.2, 0.4]); }
  { const lx = Math.max(X0 + 0.6, Math.min(X1 - 0.6, (p.car || gx ? (gs > 0 ? dr[0] : dr[1]) : hw) + (gs > 0 ? -0.45 : 0.45)));        // bollards along the driveway
    [2.6, 5.4].forEach(z => { box(lx - 0.06, lx + 0.06, 0, 0.4, z - 0.06, z + 0.06, dark); S.push({ kind: 'pathbulb', p: [lx, 0.42, z], r: 0.08 }); pathL.push([[lx, 0, z], 1.6, 0.4]); }); }
  const hx0 = nbs.includes('l') ? x0 : XL + 0.5, hx1 = nbs.includes('r') ? x1 : XR - 0.5, hz = back + 0.5, hc = { top: [70, 110, 64] };
  if (p.hedge) {
    for (let x = hx0; x < hx1 - 0.01; x += 3) box(x, Math.min(hx1, x + 3), 0, 1.3, hz - 0.3, hz + 0.3, H3C.hedge, hc);
    [hx0, hx1].forEach((x, i) => { const z1 = nbs.includes(i ? 'r' : 'l') ? zB - 0.4 : zF - 1; for (let z = hz + 0.3; z < z1 - 0.01; z += 3) box(x - 0.3, x + 0.3, 0, 1.3, z, Math.min(z1, z + 3), H3C.hedge, hc); });
  }
  if (p.trees) {
    [[hx0 + 2, hz + 2.2, 1.7, 3.6], [hx1 - 2.2, hz + 2.6, 1.4, 3.1]].forEach(([x, z, r, h]) => { if (z > zB - 5.2 && x > x0 - 1 && x < x1 + 1) z = hz + 1.7; box(x - 0.13, x + 0.13, 0, h - r * 0.6, z - 0.13, z + 0.13, [96, 72, 52]); S.push({ kind: 'tree', p: [x, h, z], r, ph: x + z }); });
    const fb = frame('f', x0, x1, zB, zF), hpx = hp && p.hp === 'f' ? vdot(vsub(hp.c, fb.o), fb.u) : null, dx = doorP && p.dside === 'f' ? door.c : null, rx = p.type === 'rh' ? carX - x0 : null;
    for (let c = 0.7; c < p.w - 0.4; c += 1.15) if ((hpx == null || Math.abs(c - hpx) > 1.2) && (dx == null || Math.abs(c - dx) > 1.3) && (rx == null || Math.abs(c - rx) > 1.7)) { const r = 0.34 + ((c * 7.3) % 1) * 0.14; S.push({ kind: 'bush', p: [x0 + c, r * 0.9, 0.75], r, ph: c * 3 }); }
  }
  if (!illu) for (let x = X0 + 2; x <= X1 - 2; x += 3.6) { const r = 2 + ((x * 7.3) % 1.2 + 1.2) % 1.2; S.push({ kind: 'tree', p: [x, 4 + r * 0.5, Z0 + 3], r, ph: x, far: true }); }
  const lampX = carX > 0 ? XL + 1.2 : XR - 1.2;
  box(lampX - 0.05, lampX + 0.05, 0, 4.6, ZS + 0.5, ZS + 0.6, [90, 94, 100]); box(lampX - 0.05, lampX + 0.05, 4.5, 4.64, ZS + 0.55, ZS + 1.3, [90, 94, 100]);
  S.push({ kind: 'streetlamp', p: [lampX, 4.45, ZS + 1.2], r: 0.15 });
  const gridX = gs > 0 ? XL + 2.6 : XR - 2.6;
  box(gridX - 0.3, gridX + 0.3, 0, 1.0, ZS - 0.65, ZS - 0.2, [196, 200, 206], { top: [176, 180, 186] });
  if (illu) [[X0, Z1, X1, Z1, [0, 0, 1]], [X1, Z1, X1, Z0, [1, 0, 0]], [X1, Z0, X0, Z0, [0, 0, -1]], [X0, Z0, X0, Z1, [-1, 0, 0]]].forEach(([a, c, b, d, n]) => add([[a, 0, c], [b, 0, d], [b, -0.7, d], [a, -0.7, c]], [46, 58, 52], { out: n, layer: 0 }));

  /* energy flows: from the modules down to the technics at the front wall, then to house, grid, heat pump, car */
  const tx = gs > 0 ? x0 + 0.35 : x1 - 0.35, T = [tx, 0.35, 0.08], T0 = [tx, 0.08, 0.4], mid = tx * 0.35;
  Object.entries(pvAt).forEach(([k, [c, e]]) => { flows[k] = [c, e, [tx, Math.min(e[1], EH) - 0.1, 0.5], [tx, 2.7, 0.08], T]; });
  flows.house = [T, T0, [mid, 0.08, 0.4], [mid, 0.6, 0.08]];
  flows.grid = [T0, [tx, 0.06, ZS - 1.1], [gridX, 0.06, ZS - 1.1], [gridX, 0.9, ZS - 0.65]];
  if (wb) flows.car = [T0, [tx, 0.06, 1.3], [wb[0], 0.06, 1.3], [wb[0], 0.06, wb[2]], [wb[0], 1.1, wb[2]]];
  if (hp) { const q = hp.c; flows.hp = [T0, [q[0] + hp.n[0] * 0.5, 0.06, p.hp === 'f' ? 1.4 : p.hp === 'b' ? zB - 1.4 : q[2]], [q[0] + hp.n[0] * 0.3, 0.5, q[2] + hp.n[2] * 0.3]];
    if (p.hp !== 'f') { const sx = p.hp === 'r' || (p.hp === 'b' && q[0] > 0) ? x1 + 0.5 : x0 - 0.5; flows.hp = [T0, [sx, 0.06, 0.4], [sx, 0.06, p.hp === 'b' ? zB - 0.5 : q[2]], [q[0] + hp.n[0] * 0.3, 0.5, q[2] + hp.n[2] * 0.3]]; } }
  Object.assign(cards, { house: [mid, 2.9, 0.1], batt: [tx, 0.4, 0.1], grid: [gridX, 1.1, ZS - 0.4], temp: [lampX, 0.3, ZS - 0.8] });
  h3Decals(K);
  return { P: K.out, S, wins, pv: pvf, areas, dormers: dormOk, at: { target: [(XL + XR) / 2, 1.6, (back + ZS + 4) / 2], k: Math.max(0.5, Math.hypot(XR - XL, Z1 - back) / 55), mid: [0, 1.8, zB / 2 + 1.5], car: p.car ? [carX, carZ] : null,
    zs: ZS + 3.4, a3: Math.max(3, carX - 3.2 - XL - 2.6), wb, hp, flows, cards, shadows, street: [lampX, 0, ZS + 1.2], path: pathL, garden, entry: doorP ? at(door.f, door.c, 0, 1.4) : null, hi, lo: [], batt: '🔋 Akku', ty: 0, train: 0, gate: p.gar === 'garage' ? 1 : 0,
    cloud: [XL - 3, XR + 3, back, Z1 + 2] } };
}

/* ------------------------------------------------------------------ *
 * 🏗️ Die Bedienung: unten (Handy) bzw. rechts (breit) ein Blatt mit Reitern, das Haus baut sich
 * bei jeder Änderung sofort um. Gespeichert wird in bhe_h3d.plan; „Abbrechen“ stellt den Stand
 * vom Öffnen wieder her.                                               */
const H3B_TABS = { vorlage: '🏠 Vorlage', haus: '📐 Haus', dach: '🔺 Dach', fenster: '🪟 Fenster', anbau: '🚗 Anbau', pv: '☀️ Solar', technik: '♨️ Technik', garten: '🌳 Garten' };
const H3B_YAW = { f: 0.5, r: 1.35, b: Math.PI - 0.5, l: -1.35 };
const h3bOpen = () => !!H3.bld;
function h3BuildView(W, Hh) {                        // where the house sits while the sheet covers part of the picture
  if (!H3.bld) return { zoom: 1 };
  return W >= 760 ? { zoom: Math.max(1, Math.min(W, Hh * 1.2) / (W - 380) * 0.95), cx: (W - 380) / 2, cy: Hh * 0.5 } : { zoom: 1.12, cx: W / 2, cy: Hh * 0.29 };
}
function h3BuildStart() {
  const el = $('h3-build'); if (!el) return;
  if (typeof h3PickClose === 'function') h3PickClose(); const pn = $('h3-panel'); if (pn) pn.hidden = true;
  const c = h3Cfg();
  H3.bld = { tab: 'vorlage', side: 'f', before: JSON.stringify({ plan: c.plan, built: c.built || 0, alt: c.alt || 0, face: c.face }), auto: H3.auto, dist: H3.dist, pitch: H3.pitch };
  H3.auto = false; H3.yawTo = H3B_YAW.f; H3.pitch = 0.5; H3.dist = H3.w < 760 ? 40 : 50;
  $('house3d').classList.add('build'); el.hidden = false; h3RotBtn(); h3BuildRender();
}
function h3BuildEnd(keep) {
  const b = H3.bld; if (!b) return;
  const c = h3Cfg();
  if (!keep) { const o = JSON.parse(b.before); c.plan = o.plan; c.face = o.face; if (o.alt) c.alt = 1; else delete c.alt; if (o.built) c.built = 1; else delete c.built; h3Save(c); }
  else if (c.plan !== 'alt') { c.built = 1; h3Save(c); }
  H3.bld = null; H3.auto = b.auto; H3.dist = b.dist; H3.pitch = b.pitch; H3.yawTo = null;
  $('house3d').classList.remove('build'); $('h3-build').hidden = true; h3RotBtn(); h3Info();
}
function h3BuildSet(key, v) {
  const c = h3Cfg();
  if (key === 'face') { c.face = +v; if (c.plan !== 'alt') c.built = 1; h3Save(c); h3BuildRender(); return; }
  if (key === 'neighbor') { c.neighbor = !!v; h3Save(c); h3BuildRender(); return; }
  if (key === 'tpl') {
    if (v === 'alt') { c.plan = 'alt'; delete c.built; }
    else { if (c.plan === 'alt') c.alt = 1; c.plan = h3pNorm(Object.assign({}, H3P_DEF, { pv: H3P_DEF.pv }, H3P_TPL[v][2])); H3.yawTo = H3B_YAW.f; }
  } else {
    if (c.plan === 'alt') return;
    const p = Object.assign({}, h3pNorm(c.plan)), [k, i] = key.split('.');
    if (k === 'pv') { p.pv = Object.assign({}, p.pv); p.pv[i] = v; }
    else if (i != null) { p[k] = p[k].slice(); p[k][+i] = v; }
    else p[k] = v;
    if (k === 'type' && v === 'rh' && p.hp !== 'none') p.hp = 'b';
    if (k === 'roof' && v === 'pult' && p.pitch > 15) p.pitch = 12;
    if (k === 'roof' && (v === 'sattel' || v === 'walm') && p.pitch < 20) p.pitch = v === 'walm' ? 25 : 38;
    if (k === 'roof' || k === 'ridge' || k === 'low') p.pv = h3bMovePv(c, p);       // the modules move to the new roof
    c.plan = h3pNorm(p);
  }
  if (c.plan !== 'alt') c.built = 1;
  h3Save(c); h3BuildRender();
}
// another roof: as many modules as before, on the area that looks best to the south
function h3bMovePv(c, p) {
  const n = ['f', 'b', 'l', 'r', 'm'].reduce((t, k) => t + (p.pv[k] || 0), 0), pv = {};
  ['a', 'g'].forEach(k => { if (p.pv[k]) pv[k] = p.pv[k]; });
  if (!n) return pv;
  const A = h3Scene(Object.assign({}, c, { plan: Object.assign({}, p, { pv: {} }) })).areas.filter(a => 'fblrm'.includes(a.id)), off = a => a.flat ? 0 : Math.abs((a.az - 180 + 540) % 360 - 180);
  let left = n; A.sort((x, y) => off(x) - off(y)).forEach(a => { const k = Math.min(left, a.max); if (k > 0) { pv[a.id] = k; left -= k; } });
  return pv;
}
const h3bComp = az => ['N', 'NO', 'O', 'SO', 'S', 'SW', 'W', 'NW'][Math.round(az / 45) % 8];
function h3BuildRender() {
  const el = $('h3-build'), b = H3.bld; if (!el || !b || b.quiet) return;
  const c = h3Cfg(), alt = c.plan === 'alt', p = alt ? null : h3pNorm(c.plan), M = h3Model(c), old = el.querySelector('.h3b-body'), top = old ? old.scrollTop : 0, tx = (el.querySelector('.h3b-tabs') || {}).scrollLeft || 0;
  const num = v => String(Math.round(v * 10) / 10).replace('.', ',');
  const row = (l, inner, hint) => `<div class="h3b-r"><div class="h3b-l">${l}${hint ? `<small>${hint}</small>` : ''}</div>${inner}</div>`;
  const seg = (k, l, o, cur, hint) => row(l, `<div class="h3b-seg" role="group" aria-label="${esc(l)}">${Object.entries(o).map(([v, t]) => `<button data-hb="${k}" data-v="${v}" class="${String(cur) === v ? 'on' : ''}" aria-pressed="${String(cur) === v}">${t}</button>`).join('')}</div>`, hint);
  const step = (k, l, v, lo, hi, by, unit, hint) => row(l, `<div class="h3b-st"><button data-hbs="${k}" data-v="${Math.max(lo, Math.round((v - by) * 100) / 100)}" aria-label="${esc(l)} weniger"${v <= lo ? ' disabled' : ''}>−</button><b>${num(v)}${unit ? '\u00a0' + unit : ''}</b><button data-hbs="${k}" data-v="${Math.min(hi, Math.round((v + by) * 100) / 100)}" aria-label="${esc(l)} mehr"${v >= hi ? ' disabled' : ''}>+</button></div>`, hint);
  const rng = (k, l, v, lo, hi, by, unit, hint) => row(l, `<div class="h3b-rg"><input type="range" data-hbr="${k}" min="${lo}" max="${hi}" step="${by}" value="${v}" aria-label="${esc(l)}"><b data-u="${unit}">${num(v)}${unit === '°' ? '' : '\u00a0'}${unit}</b></div>`, hint);
  const tog = (k, l, v, hint) => row(l, `<button class="h3b-tg${v ? ' on' : ''}" data-hb="${k}" data-v="${v ? 0 : 1}" role="switch" aria-checked="${!!v}" aria-label="${esc(l)}"><i></i></button>`, hint);
  const sw = (k, l, o, cur) => row(l, `<div class="h3b-sw" role="group" aria-label="${esc(l)}">${Object.entries(o).map(([v, [n, rgb]]) => `<button data-hb="${k}" data-v="${v}" class="${cur === v ? 'on' : ''}" aria-pressed="${cur === v}" aria-label="${n}" title="${n}" style="--c:rgb(${rgb})"></button>`).join('')}</div>`);
  const L = k => H3P_LIM[k], T = b.tab; let h = '';
  if (T === 'vorlage' || alt) {
    h = `<p class="h3b-p">Such dir aus, was deinem Haus am nächsten kommt. Danach passt du Maße, Dach, Fenster und Solar an – das Haus baut sich sofort mit um.</p><div class="h3b-tpl">${
      (alt || c.alt ? `<button data-hb="tpl" data-v="alt" class="${alt ? 'on' : ''}"><span>📌</span>Bisheriges Haus</button>` : '')}${Object.entries(H3P_TPL).map(([k, [i, n]]) => `<button data-hb="tpl" data-v="${k}"><span>${i}</span>${n}</button>`).join('')}</div>
      <p class="h3b-s">${alt ? 'Dein bisheriges Haus bleibt gespeichert, auch wenn du ein neues baust.' : 'Eine Vorlage ersetzt den aktuellen Stand – „Abbrechen“ holt ihn zurück.'}</p>`;
  } else if (T === 'haus') {
    h = seg('type', 'Hausart', H3P_TYPE, p.type) + (p.type === 'dhh' ? seg('gside', 'Freie Seite', { l: 'links', r: 'rechts' }, p.gside, 'von der Straße aus') : '') + (p.type !== 'efh' ? tog('neighbor', 'Nachbarhaus zeigen', c.neighbor) : '') +
      rng('w', 'Breite zur Straße', p.w, ...L('w'), 'm') + rng('d', 'Tiefe', p.d, ...L('d'), 'm') + step('fl', 'Volle Geschosse', p.fl, ...L('fl'), '', 'ohne Dach und Keller') + sw('wall', 'Fassade', H3P_WALL, p.wall) +
      row('Straßenseite zeigt nach', `<select data-hbf="face">${H3_FACES.map(([l, v]) => `<option value="${v}"${v === +c.face ? ' selected' : ''}>${l}</option>`).join('')}</select>`, 'für Sonne und Solarflächen');
  } else if (T === 'dach') {
    h = seg('roof', 'Dachform', H3P_ROOF, p.roof) + (p.roof === 'sattel' ? seg('ridge', 'Zur Straße zeigt', { x: 'die Traufe', z: 'der Giebel' }, p.ridge) : '') +
      (p.roof === 'pult' ? seg('low', 'Dach fällt nach', p.type === 'efh' ? H3P_SIDE_S : { f: 'vorne', b: 'hinten' }, p.low) : '') +
      (p.roof !== 'flach' ? rng('pitch', 'Dachneigung', p.pitch, p.roof === 'pult' ? 5 : 12, p.roof === 'pult' ? 25 : p.roof === 'walm' ? 45 : 55, 1, '°') + sw('tile', 'Dachfarbe', H3P_TILE, p.tile) : '') +
      (p.roof === 'sattel' ? rng('knee', 'Kniestock', p.knee, ...L('knee'), 'm', 'Wand über der obersten Decke') + step('d1', 'Gauben ' + (p.ridge === 'x' ? 'vorne' : 'rechts'), p.d1, ...L('d1')) + step('d2', 'Gauben ' + (p.ridge === 'x' ? 'hinten' : 'links'), p.d2, ...L('d2')) +
        (!M.dormers && p.d1 + p.d2 ? '<p class="h3b-s">⚠️ Für Gauben ist dieses Dach zu flach oder zu schmal.</p>' : '') : '') + tog('chim', 'Schornstein', p.chim);
  } else if (T === 'fenster') {
    const S = Object.fromEntries(Object.entries(H3P_SIDE_S).filter(([k]) => !h3pNbSides(p).includes(k))), s = S[b.side] ? b.side : 'f', gab = p.roof === 'sattel' && (p.ridge === 'x' ? 'lr' : 'fb').includes(s);
    h = `<div class="h3b-seg h3b-wide" role="group" aria-label="Hausseite">${Object.entries(S).map(([k, n]) => `<button data-hbside="${k}" class="${k === s ? 'on' : ''}" aria-pressed="${k === s}">${n}</button>`).join('')}</div>` +
      Array.from({ length: p.fl }, (_, i) => { const have = M.wins.filter(w => w[0].length > 2 ? w[0].startsWith(s + i) : false).length, want = p['w' + s][i];
        return step(`w${s}.${i}`, i ? (p.fl === 2 ? 'Obergeschoss' : i + '. Obergeschoss') : 'Erdgeschoss', want, 0, 6, 1, '', have < want ? `${have} passen hin` : ''); }).join('') +
      (gab ? step('wg', 'Im Giebel', p.wg, ...L('wg'), '', 'auf jeder Giebelseite') : '') + (p.annex === s ? step('wa', 'Am Anbau', p.wa, ...L('wa')) : '') +
      (s === 'b' ? tog('terr', 'Terrasse mit Terrassentür', p.terr) : '') + seg('dside', 'Haustür', p.type === 'efh' ? { f: 'vorne', l: 'links', r: 'rechts' } : p.type === 'dhh' ? { f: 'vorne', [p.gside]: p.gside === 'l' ? 'links' : 'rechts' } : { f: 'vorne' }, p.dside) +
      seg('dpos', 'Platz der Tür', { l: 'links', m: 'Mitte', r: 'rechts' }, p.dpos, 'von außen gesehen') + '<p class="h3b-s">Die Fenster verteilen sich gleichmäßig. Welches Zimmer, welche Lampe und welcher Rollladen dahinter liegt, wählst du nach dem Fertigstellen: einfach das Fenster antippen.</p>';
  } else if (T === 'anbau') {
    const sides = { none: 'keiner', l: 'links', r: 'rechts', b: 'hinten' }; h3pNbSides(p).forEach(k => delete sides[k]);
    h = seg('annex', 'Anbau mit Flachdach', sides, p.annex) + (p.annex !== 'none' ? rng('aw', 'Anbau: Breite', p.aw, ...L('aw'), 'm', 'vom Haus weg') + rng('al', 'Anbau: Länge', p.al, ...L('al'), 'm', 'an der Hauswand') : '') +
      (p.type !== 'rh' ? seg('gar', 'Garage', { none: 'keine', garage: 'Garage', carport: 'Carport' }, p.gar) + (p.type === 'efh' ? seg('gside', p.gar === 'none' ? 'Stellplatz' : 'Seite', { l: 'links', r: 'rechts' }, p.gside) : '') +
        (p.gar !== 'none' ? seg('gsize', 'Größe', { 1: 'einfach', 2: 'doppelt' }, p.gsize) + rng('gback', 'Zurückgesetzt', p.gback, ...L('gback'), 'm', 'hinter der Hausfront') : '') : '<p class="h3b-s">Beim Reihenhaus steht das Auto auf dem Stellplatz vor dem Haus.</p>');
  } else if (T === 'pv') {
    const sum = M.pv.reduce((t, f) => t + f.mods, 0);
    h = `<p class="h3b-p"><b>${sum} Module</b>${sum ? ` – das sind rund ${num(sum * 0.44)} kWp, wenn jedes Modul 440 Watt hat.` : ' – stell bei einer Fläche ein, wie viele dort liegen.'}</p>` +
      M.areas.map(a => a.max ? rng('pv.' + a.id, a.name, Math.min(p.pv[a.id] || 0, a.max), 0, a.max, 1, 'Stück', `${a.flat ? 'aufgeständert nach ' : ''}${h3bComp(a.az)} · ${a.tilt}° · Platz für ${a.max}`) : row(a.name, '<small>zu klein für Module</small>')).join('') +
      '<p class="h3b-s">Die Richtung kommt aus „Haus → Straßenseite zeigt nach“. Mehrere Flächen an verschiedenen Strings ordnest du unter ⚙️ zu. Der Platz ist grob gerechnet und ersetzt keine Planung.</p>';
  } else if (T === 'technik') {
    const hp = { none: 'keine', f: 'vorne', b: 'hinten', l: 'links', r: 'rechts' }; h3pNbSides(p).forEach(k => delete hp[k]);
    h = seg('hp', 'Wärmepumpe (Außengerät)', hp, p.hp) + tog('car', 'E-Auto', p.car) + (p.car ? tog('wbox', 'Wallbox', p.wbox) + row('Autofarbe', `<select data-hbf="carc">${Object.entries(H3_CARS).map(([k, v]) => `<option value="${k}"${k === c.car ? ' selected' : ''}>${v[0]}</option>`).join('')}</select>`) : '');
  } else if (T === 'garten') h = tog('hedge', 'Hecke rundum', p.hedge) + tog('trees', 'Bäume und Büsche', p.trees) + tog('terr', 'Terrasse', p.terr);
  el.innerHTML = `<div class="h3b-h"><b>🏗️ Haus bauen</b><button data-hbx="0" class="h3b-c">Abbrechen</button><button data-hbx="1" class="h3b-ok">Fertig</button></div>
    <div class="h3b-tabs" role="tablist">${Object.entries(H3B_TABS).map(([k, n]) => `<button role="tab" data-hbt="${k}" aria-selected="${k === (alt ? 'vorlage' : T)}"${alt && k !== 'vorlage' ? ' disabled' : ''}>${n}</button>`).join('')}</div><div class="h3b-body">${h}</div>`;
  el.querySelector('.h3b-body').scrollTop = top; el.querySelector('.h3b-tabs').scrollLeft = tx;
}
const H3P_SIDE_S = { f: 'vorne', b: 'hinten', l: 'links', r: 'rechts' };
function h3bLook(s) { if (H3B_YAW[s] != null) H3.yawTo = H3B_YAW[s]; }
function initHausBau() {
  const el = $('h3-build'); if (!el) return;
  const numKey = k => !['type', 'roof', 'ridge', 'low', 'wall', 'tile', 'dside', 'dpos', 'annex', 'gar', 'gside', 'hp', 'tpl'].includes(k);
  el.addEventListener('click', e => {
    const t = e.target.closest('button'); if (!t || t.disabled) return; const d = t.dataset;
    if (d.hbx != null) { h3BuildEnd(d.hbx === '1'); return; }
    if (d.hbt) { H3.bld.tab = d.hbt; const B = el.querySelector('.h3b-body'); if (B) B.scrollTop = 0; h3BuildRender();
      const on = el.querySelector('[aria-selected=true]'), box = el.querySelector('.h3b-tabs'); if (on) box.scrollLeft = on.offsetLeft - 40;
      const pl = h3Cfg().plan; if (d.hbt === 'garten') h3bLook('b'); else if (d.hbt === 'fenster') h3bLook(H3.bld.side); else if (d.hbt === 'pv') { const big = h3Model().pv.slice().sort((a, b) => b.mods - a.mods)[0]; h3bLook(big && H3B_YAW[big.id] != null ? big.id : 'f'); } else if (d.hbt === 'technik' && pl.hp) h3bLook(pl.hp); else h3bLook('f'); return; }
    if (d.hbside) { H3.bld.side = d.hbside; h3bLook(d.hbside); h3BuildRender(); return; }
    const k = d.hb || d.hbs; if (!k) return;
    h3BuildSet(k, numKey(k) ? +d.v : d.v);
    if (k === 'hp' || k === 'dside') h3bLook(d.v); else if (k === 'annex') h3bLook(d.v === 'b' ? 'b' : 'f'); else if (k === 'terr') h3bLook('b'); else if (k === 'd1') h3bLook(h3Cfg().plan.ridge === 'x' ? 'f' : 'r'); else if (k === 'd2') h3bLook(h3Cfg().plan.ridge === 'x' ? 'b' : 'l');
  });
  // a slider keeps its place while it moves: only the number and the house change, the sheet is rebuilt at the end
  el.addEventListener('input', e => {
    const k = e.target.dataset.hbr; if (!k) return;
    const b = e.target.parentNode.querySelector('b'); b.textContent = String(e.target.value).replace('.', ',') + (b.dataset.u === '°' ? '' : '\u00a0') + b.dataset.u;
    H3.bld.quiet = true; h3BuildSet(k, +e.target.value); H3.bld.quiet = false; if (k.startsWith('pv.')) h3bLook(k.slice(3));
  });
  el.addEventListener('change', e => {
    const t = e.target;
    if (t.dataset.hbr) h3BuildSet(t.dataset.hbr, +t.value);
    else if (t.dataset.hbf === 'face') h3BuildSet('face', t.value);
    else if (t.dataset.hbf === 'carc') { const c = h3Cfg(); c.car = t.value; h3Save(c); }
  });
}
