// Simulation : aucun dessin ici
const PAS = 5, ECART = 60, VENT = { x: 34, y: -8 };
const VUE = { W: 1280, H: 720, Z: 1, R: 760, Q: 1 }; // Q : qualité, baissée toute seule si l'ordinateur ne suit pas
const cam = { x: 0, y: 0, sh: 0 };
const IN = { g: 0, d: 0, f: 0, n: 0, souris: false, mx: 0, my: 0, clic: 0, btn: 0 };
let S = null, PHYS = false;

function nouvelle(mode) {
  const a = -.35;
  S = {
    mode, phys: PHYS && mode !== 'menu', av: null, evt: null, t: 0, rt: 0, cycle: 0, cyc0: 0, ev: 0, lent: 1, fin: false,
    cab: { x: 0, y: roadY(0), a, v: 170, hp: 120, max: 120, r: 21, fl: 0, cd: 0, ta: a, cab: 1, em: 0, lift: 0 },
    rem: [], path: [], ens: [], bal: [], eb: [], gems: [], part: [], deb: [], txt: [], trk: [], scor: [], ring: [], arcs: [], pools: [], mines: [], tele: [], polys: [], obj: [],
    lvl: 1, xp: 0, attente: 0, relances: 3, kills: 0, nitro: 1, surN: false, bcd: 0, spawn: 1.5, combo: 0, comboT: 0, dmgBy: {}, nappes: [], filets: [], nuages: [], lobs: [], cables: [], diff: [], connus: {}, elT: 0, ars: arsenal(), tuto: null, zomb: null, zb: null, demo: null, boss: null, tempete: 0, tempV: 0, sauve: 0, shake: 0, sh: 0, shMax: 0, shT: 0, pul: 15, pousT: 0, coffre: 0, bot: mode === 'menu', botA: a, regen: 0,
    m: { spd: 1, turn: 1, rate: 1, dmg: 1, range: 1, ram: 1, ramRes: 0, nitro: 1, crit: .05, loop: 1, loopL: 1, dust: 0, gun: 1, hpr: 1 }, eff: { mag: 0, xp: 1, heal: 0, fix: 1, vit: 1 }
  };
  for (let i = 420; i > 0; i--) S.path.push({ x: S.cab.x - cos(a) * i * PAS, y: S.cab.y - sin(a) * i * PAS });
  cam.x = S.cab.x; cam.y = S.cab.y; if (mode !== 'demo') monde.clear();
  if (mode === 'menu') for (const [i, r] of ['gat', 'fla', 'can', 'tes', 'roq', 'bou'].entries()) ajoute(r, [3, 5, 3, 4, 1, 3][i], true);
}
const roadY = x => 420 * sin(x / 1300) + 160 * sin(x / 470);
const longueur = () => (S.rem.length + 1) * ECART;

// --- monde infini par tuiles ---
const monde = new Map(), TU_ = 540;
function tuile(i, j) {
  if (S.demo) return TUILE_VIDE;
  const k = i + ',' + j; let c = monde.get(k); if (c) return c; if (S.tuto) { monde.set(k, c = { i, j, o: [] }); return c; }
  if (S.av) { monde.set(k, c = { i, j, o: [] }); c.o = tuileAv(i, j); return c; }
  const r = seeded(hash2(i, j) + 11), o = []; monde.set(k, c = { i, j, o });
  const n = floor(r() * 3.4) + 1;
  for (let q = 0; q < n; q++) {
    const x = (i + r()) * TU_, y = (j + r()) * TU_, route = abs(y - roadY(x)), loin = hypot(x, y - roadY(0)), u = r(), a = r() * TAU;
    if (loin < 330) continue;
    if (route < 95) { if (u < .3) o.push({ id: 'epave', x, y: roadY(x) + (r() < .5 ? -60 : 60), a, r: 22, dur: 1 }); continue; }
    if (u < .34) { const v = floor(r() * 9); o.push({ id: 'roc', v, x, y, a: 0, r: [22, 35, 55][v % 3], dur: 2 }); }
    else if (u < .5) { const m = 2 + floor(r() * 3); for (let b = 0; b < m; b++) o.push({ id: 'baril', x: x + r() * 44, y: y + r() * 44, a, r: 11, bar: 1, hp: 8 }); }
    else if (u < .66) o.push({ id: 'arbre', x, y, a, r: 0 });
    else if (u < .78) o.push({ id: 'os', x, y, a, r: 0 });
    else if (u < .9) o.push({ id: 'epave', x, y, a, r: 22, dur: 1 });
    else if (u < .94) o.push({ id: 'derrick', x, y, a: 0, r: 30, dur: 2 });
  }
  return c;
}
function* objets(x, y, r) { for (let i = floor((x - r) / TU_); i <= floor((x + r) / TU_); i++) for (let j = floor((y - r) / TU_); j <= floor((y + r) / TU_); j++) for (const o of tuile(i, j).o) if (!o.mort) yield o; }

// --- convoi ---
function pos(d) {
  const c = S.cab, p = S.path, L = p[p.length - 1], off = hypot(c.x - L.x, c.y - L.y);
  if (d <= off) { const t = off ? d / off : 0; return { x: lerp(c.x, L.x, t), y: lerp(c.y, L.y, t) }; }
  const k = clamp(p.length - 1 - (d - off) / PAS, 0, p.length - 1.001), i = floor(k), f = k - i;
  return { x: lerp(p[i].x, p[i + 1].x, f), y: lerp(p[i].y, p[i + 1].y, f) };
}
function ajoute(id, lv = 1, vite) {
  const h = 60 * S.m.hpr, n = S.rem.length;
  S.rem.push({ id, lv, hp: h, max: h, x: 0, y: 0, a: 0, r: 20, ta: S.cab.a, cd: rnd(.5), d: vite ? (n + 1) * ECART + 4 : (n + 1) * ECART + 320, fl: 0, ko: 0, em: rnd(20), rot: 0, tk: 0 });
  bilan();
}
function bilan() {
  const e = S.eff = { mag: 0, xp: 1, heal: 0, fix: 1, vit: 1, lent: 0, pul: 0, cage: 0, volt: 0 }; let sh = 0; S.onde = 0;
  for (const r of S.rem) {
    r.st = statsRem(r.id, r.lv); const s = r.st;
    if (r.ko > 0) continue;
    if (r.id === 'aim') { e.mag += s.m; e.xp += s.x; if (s.lent) e.lent = 1; if (s.pul) e.pul = 1; }
    if (r.id === 'rep') { e.heal += s.h; if (s.fix) e.fix = 2; if (s.sauve && S.sauve === 0) S.sauve = 1; }
    if (r.id === 'tes') { e.cage = 1; e.volt = max(e.volt, r.lv); }
    if (r.id === 'bou') { sh += s.s; if (s.vit) e.vit = 2; if (s.onde) S.onde = 1; }
  }
  if (sh > S.shMax) S.sh += sh - S.shMax; S.shMax = sh; S.sh = min(S.sh, sh);
}
const segments = () => [S.cab, ...S.rem];

// --- effets ---
function puff(s, x, y, r, life, o) { if (S.part.length > 1300 * VUE.Q && s === 'sab') return; S.part.push({ s, x, y, z: 0, vx: 0, vy: 0, vz: 0, r, gr: 0, life, max: life, a: .5, v: floor(rnd(4)), hi: 0, ...o }); }
function poussiere(x, y, a, f = 1, dessus = .3) {
  const r = rnd(8, 14) * (.7 + f * .4);
  puff('sab', x + rnd(-4, 4), y + rnd(-4, 4), r, rnd(1.4, 2.7) * (.7 + f * .4), { gr: rnd(16, 29) * f, vx: VENT.x * rnd(.5, 1.2) - cos(a) * 26, vy: VENT.y - sin(a) * 26 + rnd(-10, 10), vz: rnd(5, 14), a: min(.8, .5 + .14 * f), hi: Math.random() < dessus ? 1 : 0 });
}
function trace(o, ax, big) { // traces de pneus
  const w = big ? 12 : o.r * .55, c = -sin(o.a) * w, s = cos(o.a) * w;
  if (o.tx1 !== undefined && hypot(o.x - o.tx1, o.y - o.ty1) < 60) S.trk.push({ x: o.x, y: o.y, u: o.tx1, w: o.ty1, c, s, c0: o.tc, s0: o.ts, t: S.t });
  if (o.pet > 0 && o.fx !== undefined && hypot(o.x - o.fx, o.y - o.fy) < 60) filet(o); o.fx = o.x; o.fy = o.y; o.fa = o.a;
  o.tx1 = o.x; o.ty1 = o.y; o.tc = c; o.ts = s; if (S.trk.length > 1800) S.trk.splice(0, 300);
}
function boum(x, y, r, gros = 1) {
  const n = min(16, 5 + r / 9);
  S.ring.push({ x, y, r: r * .3, R: r * 1.15, t: 0, m: .32 });
  for (let i = 0; i < n; i++) { const a = rnd(TAU), v = rnd(r * 1.6); puff('feu', x + cos(a) * r * .2, y + sin(a) * r * .2, rnd(.2, .4) * r, rnd(.25, .55), { vx: cos(a) * v, vy: sin(a) * v, vz: rnd(20, 60), gr: r * .5, a: 1, hi: 1 }); }
  for (let i = 0; i < n * .7; i++) { const a = rnd(TAU), v = rnd(r * .8); puff('fum', x, y, rnd(.22, .4) * r, rnd(.8, 1.9), { vx: cos(a) * v + VENT.x, vy: sin(a) * v, vz: rnd(20, 45), gr: r * .3, a: .55, hi: 1 }); }
  for (let i = 0; i < n * .6; i++) { const a = rnd(TAU), v = rnd(r * 1.8, r * 2.6); puff('sab', x, y, rnd(.2, .3) * r, rnd(.6, 1.2), { vx: cos(a) * v, vy: sin(a) * v, gr: r * .4, a: .5 }); }
  S.scor.push({ x, y, r: r * .7, t: S.t, v: floor(rnd(4)) }); if (S.scor.length > 60) S.scor.shift();
  const d = hypot(x - cam.x, y - cam.y); secoue(clamp(r / 11, 2, 16) * clamp(1.3 - d / 900, 0, 1)); Son.joue('boum', clamp(r / 80, .35, 1.2) * clamp(1.2 - d / 1100, .15, 1));
}
function debris(x, y, n, cols, f = 1) { for (let i = 0; i < n && S.deb.length < 220; i++) { const a = rnd(TAU), v = rnd(60, 230) * f; S.deb.push({ x, y, z: 8, vx: cos(a) * v, vy: sin(a) * v, vz: rnd(80, 230), w: rnd(3, 9), h: rnd(2, 5), a: rnd(TAU), va: rnd(-12, 12), c: pickOf(cols), life: rnd(1.2, 2.6) }); } }
function etincelles(x, y, n = 4) { for (let i = 0; i < n; i++) { const a = rnd(TAU), v = rnd(60, 220); puff('eti', x, y, rnd(1.5, 3), rnd(.1, .28), { vx: cos(a) * v, vy: sin(a) * v, z: 12, a: 1, hi: 1 }); } }
function texte(x, y, s, c = '#fff3da', t = 15, life = .7) { if (S.txt.length < 45) S.txt.push({ x, y, s, c, t, life, max: life }); }
function secoue(v) { if (!calme) S.shake = min(20, max(S.shake, v)); }

// --- dégâts ---
function blesse(e, d, src, o = {}) {
  if (e.mort || e.que && !e.que.includes(src)) return; e.der = src;
  if (o.choc && e.glace > 0) { brise(e); if (e.mort) return; }
  let k = S.m.dmg, crit = false;
  if (!o.tic && Math.random() < S.m.crit) { k *= 2.5; crit = true; }
  d *= k; if (e.acide > 0) d *= 1 + e.acK; if (e.id === 'bosst' && S.boss.segs.some(s => !s.mort)) d *= .3;
  e.hp -= d; if (!o.tic) e.fl = .07; else if (o.tic === 1 && !e.lourd) e.fl = max(e.fl, .02); S.dmgBy[src] = (S.dmgBy[src] || 0) + d;
  if (!o.tic) { if (d >= 14) texte(e.x + rnd(-10, 10), e.y - 30, Math.round(d) + (crit ? ' !' : ''), crit ? '#ffd84a' : '#fff3da', crit ? 23 : 16); Son.joue('touche'); }
  if (o.kx && !e.lourd) { const p = S.phys && src === 'ram' ? .3 : 1; e.kx += o.kx * p / (e.masse || 1); e.ky += o.ky * p / (e.masse || 1); }
  if (o.feu) { e.feuD = e.feu > 0 ? max(o.feu, e.feuD) : o.feu; e.feu = 2.2; }
  if (e.hp <= 0) tue(e);
}
function zone(x, y, r, d, src, o = {}) {
  for (const e of S.ens) { const q = hypot(e.x - x, e.y - y); if (q < r + e.r) blesse(e, d * (q < r * .6 ? 1 : .65), src, { choc: 1, ...o, kx: (e.x - x) / (q || 1) * 190, ky: (e.y - y) / (q || 1) * 190 }); }
  for (const b of objets(x, y, r)) if (b.bar && hypot(b.x - x, b.y - y) < r + 10) baril(b, .12);
}
function baril(b, retard = 0) { if (b.meche !== undefined) return; b.meche = retard + rnd(.08); S.obj.push(b); }
function tue(e) {
  if (e.mort) return; e.mort = 1; S.kills++; S.combo++; S.comboT = 2.2; if (e.zo) { mortZ(e); if (S.combo % 50 === 0) texte(S.cab.x, S.cab.y - 60, 'Carnage ×' + S.combo, '#ffd84a', 26, 1.2); return; }
  const V = { cuve: 150, moto: 34, jeep: 52, kami: 74, brute: 80, mort: 60, elite: 130, bossw: 120, bosst: 220 }[e.id] || 50;
  boum(e.x, e.y, V); debris(e.x, e.y, V / 5, ['#3a2a22', '#7d3b21', '#8b8680', '#1d0f09', '#d6a322'], V > 70 ? 1.4 : 1);
  if (e.pet > 0 && e.feu > 0) saute(e);
  if (e.id === 'kami') zone(e.x, e.y, 78, 45, 'exp');
  if (S.tuto || S.demo) return;
  let xp = e.xp; while (xp > 0) { const v = xp >= 5 ? 5 : 1; xp -= v; gemme(e.x + rnd(-e.r, e.r), e.y + rnd(-e.r, e.r), v); }
  if (e.id === 'elite') { S.gems.push({ x: e.x, y: e.y, k: 'caisse', t: 0 }); secoue(16); }
  else if (Math.random() < .022) S.gems.push({ x: e.x, y: e.y, k: 'bidon', t: 0 });
  if (S.combo === 10 || S.combo % 25 === 0) texte(S.cab.x, S.cab.y - 60, 'Carnage ×' + S.combo, '#ffd84a', 26, 1.2);
  if (e.id === 'bossw') { banniere('Remorque détruite', S.boss.segs.some(s => !s.mort) ? '' : 'La cabine du Léviathan est à nu !'); S.boss.head.hurt = 1; }
  if (e.id === 'cuve') { S.pools.push({ x: e.x, y: e.y, r: 70, t: 5, d: 24, src: 'exp' }); plusTard(.05, () => zone(e.x, e.y, 150, 80, 'exp')); }
  if (e.id === 'bosst') victoire();
}
function gemme(x, y, v) { if (S.gems.length > 260) { const g = S.gems.find(g => g.k === 'xp'); if (g) { g.v += v; return; } } const a = rnd(TAU); S.gems.push({ x, y, k: 'xp', v, t: rnd(9), vx: cos(a) * 60, vy: sin(a) * 60, tire: S.av ? 1 : 0 }); }

function encaisse(s, d) {
  if (S.fin || S.bot && S.mode === 'menu') return;
  S.shT = 4 / S.eff.vit;
  if (S.sh > 0) {
    const p = min(S.sh, d); S.sh -= p; d -= p; S.ring.push({ x: s.x, y: s.y, r: 20, R: 44, t: 0, m: .25, c: '#7ff3ea' });
    if (S.sh <= 0 && S.onde) { zone(S.cab.x, S.cab.y, 230, 70, 'bou'); S.ring.push({ x: S.cab.x, y: S.cab.y, r: 30, R: 240, t: 0, m: .5, c: '#7ff3ea' }); }
    if (d <= 0) return;
  }
  if (s.ko > 0 || S.demo) return;
  s.hp -= d; s.fl = .1; if (S.tuto) s.hp = max(s.hp, 25); // on ne meurt pas pendant le tuto
  if (s.cab) {
    secoue(4 + d * .3); Son.joue('aie'); S.rouge = .35; texte(s.x, s.y - 44, '-' + Math.ceil(d), '#ff6a4a', 20);
    if (s.hp <= 0) {
      if (S.sauve === 1) { S.sauve = 2; s.hp = s.max * .5; zone(s.x, s.y, 260, 120, 'rep'); boum(s.x, s.y, 150); banniere('Sauvé par l’atelier', 'La cabine repart avec la moitié de ses PV'); return; }
      s.hp = 0; mort();
    }
  } else if (s.hp <= 0) { s.hp = 0; s.ko = 9; boum(s.x, s.y, 44); Son.joue('panne'); texte(s.x, s.y - 40, 'En panne !', '#ffb45e', 20, 1.2); bilan(); }
}

// --- ennemis ---
function cree(id, x, y, o) {
  const d = ENN[id], tc = S.t, k = 1 + tc / 210 + S.cycle * .7;
  const e = { id, x, y, a: atan2(S.cab.y - y, S.cab.x - x), v: d.v * .8, hp: d.hp * k, max: d.hp * k, r: d.r, d: d.d * (1 + tc / 600), xp: d.xp, turn: d.turn, vm: d.v * rnd(.93, 1.07), kx: 0, ky: 0, fl: 0, cd: 0, fuite: 0, tir: rnd(1, 2.4), ta: 0, cote: Math.random() < .5 ? 1 : -1, ph: rnd(TAU), masse: { moto: .7, brute: 4, elite: 8, mort: 1.5 }[id] || 1, em: rnd(20), tk: 0, ...o };
  S.ens.push(e); return e;
}
function bord(devant = .65) { const a = Math.random() < devant ? S.cab.a + rnd(-1.2, 1.2) : rnd(TAU), d = VUE.R + rnd(50, 130); return [S.cab.x + cos(a) * d, S.cab.y + sin(a) * d, a]; }
const EVTS = [
  { t: 2, f: () => banniere('Prends la route', 'Boucle ta trace autour d’eux pour les broyer') },
  { t: 60, f: () => { banniere('La meute', 'Des motards par tous les côtés'); for (let i = 0; i < 14; i++) { const a = i / 14 * TAU; cree('moto', S.cab.x + cos(a) * (VUE.R + 60), S.cab.y + sin(a) * (VUE.R + 60)); } } },
  { t: 115, f: () => { banniere('Porte-crânes', 'Abats-le : il transporte une caisse d’amélioration'); const [x, y] = bord(); cree('elite', x, y); Son.joue('klaxon'); } },
  { t: 155, f: () => { banniere('Tempête de sable', ''); S.tempete = 28; } },
  { t: 195, f: () => { banniere('Kamikazes', 'Fais-les sauter avant le contact'); for (let i = 0; i < 9; i++) { const [x, y] = bord(.8); cree('kami', x, y); } } },
  { t: 232, f: () => { banniere('Le sol tremble…', ''); secoue(9); Son.joue('klaxon'); } },
  { t: TBOSS, f: () => creeBoss() }
];
function vagues(dt) {
  if (S.demo) { scene(dt); return; }
  if (S.zomb) { vaguesZ(dt); return; } if (S.av) { aventure(dt); return; }
  if (S.fin || S.mode !== 'jeu' || S.tuto) return;
  const tc = S.t - S.cyc0; while (S.ev < EVTS.length && tc >= EVTS[S.ev].t) EVTS[S.ev++].f();
  S.spawn -= dt; const t = S.cycle ? max(tc, 130) : tc, nb = S.ens.length;
  const maxi = S.boss ? 13 : 6 + t * .17 + S.cycle * 8;
  if (S.spawn <= 0 && nb < maxi) {
    S.spawn = S.boss ? 1.5 : 1 / (.6 + t / 75);
    const w = [['moto', 10], ['jeep', t > 14 ? 5 + t / 40 : 0], ['kami', t > 48 ? 3 : 0], ['brute', t > 75 && !S.boss ? 2 : 0], ['mort', t > 95 ? 2.4 : 0]];
    let q = rnd(w.reduce((a, b) => a + b[1], 0)); const id = w.find(b => (q -= b[1]) <= 0)[0], [x, y] = bord();
    const n = id === 'moto' ? 1 + floor(rnd(2 + t / 90)) : 1; for (let i = 0; i < n; i++) cree(id, x + i * 34, y + rnd(-30, 30));
  }
}
function tireE(e, x, y, a, v, d, r = 5, life = 2.6) { S.eb.push({ x, y, vx: cos(a) * v, vy: sin(a) * v, d, r, life }); }
function mortier(x, y, r, d, dl = 1.2) { S.tele.push({ x, y, r, d, t: 0, m: dl }); }

function ennemi(e, dt) {
  const c = S.cab, D = dist(e, c), lent = (e.lent > 0 ? .55 : 1) * (S.eff.lent && D < 260 ? .7 : 1);
  e.fl -= dt; e.cd -= dt; e.fuite -= dt; e.lent -= dt; e.tir -= dt; e.ph += dt;
  if (etats(e, dt)) return; if (e.fige) { if (e.id === 'cuve') { e.v = 0; contact(e); const q = hypot(c.x - e.x, c.y - e.y) || 1; if (q < e.r + 21) { c.x = e.x + (c.x - e.x) / q * (e.r + 21); c.y = e.y + (c.y - e.y) / q * (e.r + 21); } } return; } if (e.har) { if (e.acc) decroche(e); traine(e, dt); return; } if (e.acc) { agrippe(e, dt); return; }
  if (e.glis > 0 && !(e.glace > 0)) { glisse(e, dt); contact(e, dt); if (S.phys) heurte(e, dt); return; }
  if (e.glace > 0 && !e.lourd) e.v *= 1 - min(1, 7 * dt); else if (e.stun > 0) { e.stun -= dt; e.v *= 1 - 3 * dt; }
  else {
    let tx = c.x, ty = c.y, vm = e.vm;
    if (e.pl) { // scène du carnet : garde sa place autour du convoi
      const [u, w] = e.pl; tx = c.x + cos(c.a) * u - sin(c.a) * w; ty = c.y + sin(c.a) * u + cos(c.a) * w; const q = hypot(tx - e.x, ty - e.y); if (q < 120) { tx += cos(c.a) * 200; ty += sin(c.a) * 200; vm = lerp(c.v, e.vm, clamp(q / 120, 0, 1)); }
    } else if (e.zo) [tx, ty, vm] = iaZombie(e, dt);
    else if (e.id === 'jeep' || e.id === 'mort') {
      const L = e.id === 'jeep' ? 190 : 320, av = e.id === 'jeep' ? 70 : -60, w = L + sin(e.ph * .7) * 40;
      tx = c.x + cos(c.a) * av - sin(c.a) * w * e.cote; ty = c.y + sin(c.a) * av + cos(c.a) * w * e.cote;
      const q = hypot(tx - e.x, ty - e.y); if (q < 120) { tx += cos(c.a) * 200; ty += sin(c.a) * 200; vm = lerp(c.v, e.vm, clamp(q / 120, 0, 1)); }
      if (S.phys && e.id === 'jeep') { const p = assaut(e, dt); if (p) { [tx, ty] = p; vm = e.vm * 1.45; } }
      e.ta = turnTo(e.ta, atan2(c.y - e.y, c.x - e.x), 5 * dt);
      if (e.tir <= 0 && D < 430) {
        if (e.id === 'jeep') { e.raf = (e.raf || 0) + 1; const s = Math.random() < .6 ? c : pickOf(segments()), v = 300, T = dist(e, s) / v, a = atan2(s.y + sin(s.a) * c.v * T * .7 - e.y, s.x + cos(s.a) * c.v * T * .7 - e.x) + rnd(-.09, .09); e.ta = a; tireE(e, e.x + cos(a) * 16, e.y + sin(a) * 16, a, v, 4 * (1 + S.t / 500)); if (e.raf >= 3) { e.raf = 0; e.tir = rnd(1.8, 2.8); } else e.tir = .13; }
        else { e.tir = rnd(2.4, 3.4); mortier(c.x + cos(c.a) * c.v * .9 + rnd(-50, 50), c.y + sin(c.a) * c.v * .9 + rnd(-50, 50), 62, 10); puff('fum', e.x, e.y, 9, .7, { z: 26, vz: 60, gr: 20, hi: 1 }); }
      }
    } else if (e.id === 'brute' || e.id === 'elite') {
      if (e.ch > 0) { e.ch -= dt; vm = e.vm * 2; tx = e.x + cos(e.a) * 100; ty = e.y + sin(e.a) * 100; }
      else if (e.pre > 0) { e.pre -= dt; vm = 60; if (e.pre <= 0) { e.ch = .95; e.a = atan2(c.y + sin(c.a) * c.v * .4 - e.y, c.x + cos(c.a) * c.v * .4 - e.x); } }
      else if (e.tir <= 0 && D < 380) { e.pre = .65; e.tir = rnd(3.2, 4.6); }
      if (e.id === 'elite') { e.salve = (e.salve || 3) - dt; if (e.salve <= 0) { e.salve = 3.4; for (let i = 0; i < 12; i++) tireE(e, e.x, e.y, i / 12 * TAU + e.ph, 180, 5, 6); } }
    } else {
      const T = clamp(D / 500, 0, .7), w = e.id === 'moto' ? sin(e.ph * 2.2) * min(90, D * .3) : 0;
      tx = c.x + cos(c.a) * c.v * T - sin(c.a) * w; ty = c.y + sin(c.a) * c.v * T + cos(c.a) * w;
      if (e.id === 'moto' && e.cible && e.cible.ko <= 0) { tx = e.cible.x; ty = e.cible.y; }
      const P = e.prot && S.av?.cur?.prot; if (P) { tx = P.x; ty = P.y; if (hypot(P.x - e.x, P.y - e.y) < P.r + e.r + 6) { P.hp -= e.id === 'kami' ? 34 : 9; P.fl = .1; etincelles(e.x, e.y, 6); if (e.id === 'kami') { tue(e); return; } e.kx = (e.x - P.x) * 5; e.ky = (e.y - P.y) * 5; e.fuite = 1.2; } }
      if (e.fuite > 0) { tx = e.x * 2 - c.x + cos(c.a) * 200; ty = e.y * 2 - c.y + sin(c.a) * 200; }
    }
    if (!(e.pre > 0)) e.a = turnTo(e.a, atan2(ty - e.y, tx - e.x), e.turn * (e.ch > 0 ? .1 : 1) * dt); else e.a = turnTo(e.a, atan2(c.y - e.y, c.x - e.x), 4 * dt);
    if (D > VUE.R * .9) vm *= 1.25; e.v += (vm * lent - e.v) * min(1, 3.2 * dt);
  }
  e.x += (cos(e.a) * e.v + e.kx) * dt; e.y += (sin(e.a) * e.v + e.ky) * dt; e.kx *= 1 - min(1, 5 * dt); e.ky *= 1 - min(1, 5 * dt);
  for (const o of objets(e.x, e.y, e.r)) if (o.r && hypot(o.x - e.x, o.y - e.y) < o.r + e.r * .8) {
    if (o.bar) { baril(o); continue; } if (o.dur === 1 && e.masse > 3) { casse(o); continue; }
    const q = hypot(e.x - o.x, e.y - o.y) || 1, k = o.r + e.r * .8 - q; e.x += (e.x - o.x) / q * k; e.y += (e.y - o.y) / q * k; e.v *= 1 - 2 * dt;
  }
  if (D > VUE.R + (e.zo ? 190 : 420)) { const [x, y] = bord(.8); e.x = x; e.y = y; e.tx1 = undefined; }
  contact(e, dt); if (S.phys) heurte(e, dt);
}
function contact(e) {
  if (e.mort || e.cd > 0) return; if (e.zo && !e.lourd) { contactZ(e); return; } if (e.h > 10) return; const c = S.cab;
  for (const s of segments()) {
    const dx = e.x - s.x, dy = e.y - s.y, q = hypot(dx, dy) || 1; if (q > e.r + s.r) continue;
    const nx = dx / q, ny = dy / q; e.cd = .5;
    if (e.lourd) { // boss : c'est nous qui rebondissons
      e.cd = .7; if (S.sh > 0 && S.eff.cage) cage(s, e); encaisse(s, e.d * (1 - S.m.ramRes)); c.v *= .75; if (s === c) { c.x -= nx * 26; c.y -= ny * 26; c.a = turnTo(c.a, atan2(-ny, -nx), .5); blesse(e, (12 + c.v * .12) * S.m.ram * (S.surN ? 2 : 1), 'ram', { choc: 1 }); }
      etincelles(s.x + nx * 20, s.y + ny * 20, 9); secoue(9); return;
    }
    const choc = s === c ? (12 + c.v * .13) * S.m.ram * (S.surN ? 1.9 : 1) : 11 * S.m.ram;
    const net = e.id !== 'kami' && choc * S.m.dmg >= e.hp;
    const bulle = S.sh > 0 && S.eff.cage; encaisse(s, e.d * (1 - S.m.ramRes) * (e.glace > 0 ? .15 : 1) * (s === c && S.surN ? .25 : s === c ? .8 : 1) * (net ? .3 : 1));
    etincelles(e.x - nx * e.r, e.y - ny * e.r, 6); if (s === c) { secoue(5); if (e.masse > 2) c.v *= .7; }
    if (e.id === 'kami' && !(e.glace > 0)) { tue(e); return; }
    if (bulle) cage(s, e); blesse(e, choc, 'ram', { choc: 1, kx: nx * 330, ky: ny * 330 }); if (e.mort) return; e.fuite = 1.1; e.ch = 0; e.cible = Math.random() < .4 ? pickOf(S.rem) : null; return;
  }
}
function casse(o) { o.mort = 1; if (S.tuto) S.tuto.casse = S.surN ? 2 : 1; debris(o.x, o.y, 12, ['#6e3a22', '#844a2c', '#2a1712']); for (let i = 0; i < 6; i++) poussiere(o.x, o.y, rnd(TAU), 1.5); if (Math.random() < .5) gemme(o.x, o.y, 1); Son.joue('boum', .35); }

// --- boss : un convoi ennemi ---
function creeBoss(a = S.cab.a) {
  const k = 1 + S.cycle * .9, x = S.cab.x + cos(a) * (VUE.R + 260), y = S.cab.y + sin(a) * (VUE.R + 260);
  const base = { a: a + PI, v: 200, kx: 0, ky: 0, fl: 0, cd: 0, lourd: 1, feu: 0, em: 0, tk: 0, ta: a + PI };
  const head = { ...base, id: 'bosst', x, y, hp: 2300 * k, max: 2300 * k, r: 46, d: 13, xp: 120 };
  const segs = ['g', 'm', 'f', 'n', 'g'].map((kd, i) => ({ ...base, id: 'bossw', kd, x: x + cos(a) * 92 * (i + 1), y: y + sin(a) * 92 * (i + 1), hp: 420 * k, max: 420 * k, r: 36, d: 5, xp: 20, dd: 100 + i * 90, tir: 1.5 + i * .5 }));
  const path = []; for (let i = 180; i >= 0; i--) path.push({ x: x + cos(a) * i * PAS, y: y + sin(a) * i * PAS });
  S.boss = { head, segs, path, et: 'orbite', t: 4, salve: 3, cote: 1 }; S.ens.push(head, ...segs);
  banniere('Le voilà', 'Détruis ses remorques pour exposer la cabine'); Son.joue('klaxon'); secoue(14);
}
function boss(dt) {
  const B = S.boss, h = B.head, c = S.cab, D = dist(h, c), viv = B.segs.filter(s => !s.mort), rage = !viv.length || h.hp < h.max * .5;
  for (const e of [h, ...viv]) { e.fl -= dt; e.cd -= dt; e.lent -= dt; etats(e, dt); if (h.mort) return; }
  B.t -= dt; let vm = rage ? 245 : 205, ta;
  if (B.et === 'orbite') {
    const L = 300, tx = c.x + cos(c.a) * 60 - sin(c.a) * L * B.cote, ty = c.y + sin(c.a) * 60 + cos(c.a) * L * B.cote; ta = atan2(ty - h.y, tx - h.x);
    if (D > 700) vm = 420; h.a = turnTo(h.a, ta, (rage ? 1.7 : 1.35) * dt);
    if ((B.salve -= dt) <= 0) { B.salve = rage ? 1.9 : 3; const n = rage ? 20 : 14, o = rnd(TAU); for (let i = 0; i < n; i++) tireE(h, h.x, h.y, o + i / n * TAU, 185, 5, 7, 4); Son.joue('canon'); }
    if (B.t <= 0 && D < 640) { B.et = 'vise'; B.t = rage ? .8 : 1.1; Son.joue('klaxon'); }
  } else if (B.et === 'vise') { vm = 70; h.a = turnTo(h.a, atan2(c.y + sin(c.a) * c.v * .5 - h.y, c.x + cos(c.a) * c.v * .5 - h.x), 3.6 * dt); if (B.t <= 0) { B.et = 'charge'; B.t = 1.45; secoue(8); } }
  else { vm = 530; h.a = turnTo(h.a, atan2(c.y - h.y, c.x - h.x), .35 * dt); B.feu = (B.feu || 0) - dt; if (B.feu <= 0) { B.feu = .09; S.pools.push({ x: h.x - cos(h.a) * 50, y: h.y - sin(h.a) * 50, r: 26, t: rage ? 4.5 : 2.4, d: 11, mal: 1 }); } if (B.t <= 0) { B.n = (B.n || 0) + 1; if (rage && B.n % 3) { B.et = 'vise'; B.t = .7; } else { B.et = 'orbite'; B.t = rage ? 3 : 5; B.cote *= -1; } } }
  if (h.lent > 0) vm *= .82; h.v += (vm - h.v) * min(1, (B.et === 'charge' ? 7 : 2.4) * dt); h.x += cos(h.a) * h.v * dt; h.y += sin(h.a) * h.v * dt;
  let L = B.path[B.path.length - 1], q; while ((q = hypot(h.x - L.x, h.y - L.y)) > PAS) { L = { x: L.x + (h.x - L.x) / q * PAS, y: L.y + (h.y - L.y) / q * PAS }; B.path.push(L); } if (B.path.length > 260) B.path.splice(0, B.path.length - 260);
  viv.forEach((s, i) => {
    s.dd += (100 + i * 90 - s.dd) * min(1, 2 * dt); const n = B.path.length - 1, p = B.path[max(0, n - floor(s.dd / PAS))], p2 = B.path[max(0, n - floor(s.dd / PAS) - 6)], p1 = B.path[min(n, n - floor(s.dd / PAS) + 6)];
    s.x = p.x; s.y = p.y; s.a = atan2(p1.y - p2.y, p1.x - p2.x); s.v = h.v; s.tir -= dt; const ds = dist(s, c); s.ta = turnTo(s.ta, atan2(c.y - s.y, c.x - s.x), 3 * dt);
    if (s.tir <= 0 && ds < 620) {
      if (s.kd === 'g') { s.n = (s.n || 0) + 1; tireE(s, s.x + cos(s.ta) * 34, s.y + sin(s.ta) * 34, s.ta + rnd(-.12, .12), 290, 4); s.tir = s.n % 6 ? .12 : 2.3; }
      else if (s.kd === 'm') { for (let i = 0; i < 3; i++) mortier(c.x + cos(c.a) * c.v * (.6 + i * .5) + rnd(-60, 60), c.y + sin(c.a) * c.v * (.6 + i * .5) + rnd(-60, 60), 66, 11, 1.15 + i * .22); s.tir = 3.6; }
      else if (s.kd === 'n') { for (const k of [-1, 1]) cree('moto', s.x - sin(s.a) * 44 * k, s.y + cos(s.a) * 44 * k); s.tir = 5; }
      else if (ds < 240) { s.n = (s.n || 0) + 1; const a = s.ta + rnd(-.16, .16); S.eb.push({ x: s.x + cos(a) * 30, y: s.y + sin(a) * 30, vx: cos(a) * 250, vy: sin(a) * 250, d: 3, r: 11, life: .8, feu: 1 }); s.tir = s.n % 24 ? .06 : 1.8; } else s.tir = .3;
    }
    contact(s); if (S.phys) heurte(s, dt);
  });
  contact(h); if (S.phys) heurte(h, dt);
  for (const o of objets(h.x, h.y, 60)) if (o.r && hypot(o.x - h.x, o.y - h.y) < o.r + 46) { if (o.bar) baril(o); else casse(o); }
}
function victoire() {
  const B = S.boss; for (const s of B.segs) if (!s.mort) { s.xp = 5; tue(s); }
  if (S.av) ouvrePorte(); else { S.fin = true; S.finT = 3.4; S.gagne = true; S.lent = .3; } S.boss = null; S.eb = []; S.tele = [];
  for (const e of [...S.ens]) if (!e.mort) { e.xp = 1; tue(e); }
  for (let i = 0; i < 5; i++) boum(B.head.x + rnd(-90, 90), B.head.y + rnd(-90, 90), rnd(90, 180)); if (!S.av) banniere('Léviathan abattu', 'La route est à toi'); secoue(20);
}
function mort() { S.fin = true; S.finT = 2.6; S.lent = .35; S.gagne = false; boum(S.cab.x, S.cab.y, 170); debris(S.cab.x, S.cab.y, 40, ['#b2371c', '#3a2a22', '#8b8680'], 1.5); S.cab.mort = 1; S.chaine = 0; secoue(20); banniere('Convoi détruit', ''); }

// --- armes ---
let armeC = 'gun'; // arme qui vise en ce moment
function cible(x, y, r, pred) { let b = null, m = r; for (const e of S.ens) { if (e.mort || e.que && !e.que.includes(armeC) || pred && !pred(e)) continue; const d = hypot(e.x - x, e.y - y) - e.r; if (d < m) { m = d; b = e; } } return b; }
const vise = (o, e, v) => { const T = hypot(e.x - o.x, e.y - o.y) / v; return atan2(e.y + sin(e.a) * e.v * T - o.y, e.x + cos(e.a) * e.v * T - o.x); };
function balle(o) { S.bal.push({ p: 0, r: 4, life: 1, k: 'b', src: 'gun', vus: null, ...o }); }
function arme(s, dt) {
  const L = s.st, R = (L.r || 0) * S.m.range, cad = dt * S.m.rate; s.cd -= cad; armeC = s.id;
  if (s.id === 'gat') {
    const e = cible(s.x, s.y, R); if (!e) return; const a = vise(s, e, 620); s.ta = turnTo(s.ta, a, 12 * dt);
    if (s.cd <= 0 && abs(angDiff(s.ta, a)) < .5) { s.cd = L.cd; for (let i = 0; i < L.n; i++) { const o = L.n > 1 ? (i ? 4 : -4) : 0, b = a + rnd(-.05, .05); balle({ x: s.x + cos(b) * 22 - sin(b) * o, y: s.y + sin(b) * 22 + cos(b) * o, vx: cos(b) * 620, vy: sin(b) * 620, d: L.d, p: L.p, fuit: L.fuit, life: R / 620 + .1, src: 'gat' }); } puff('eti', s.x + cos(a) * 26, s.y + sin(a) * 26, 6, .05, { z: 20, a: 1, hi: 1 }); Son.joue('tir', .8); }
  } else if (s.id === 'can') {
    const e = cible(s.x, s.y, R); if (!e) return; const a = vise(s, e, 420); s.ta = turnTo(s.ta, a, 6 * dt);
    if (s.cd <= 0 && abs(angDiff(s.ta, a)) < .2) { s.cd = L.cd; balle({ k: 'obus', x: s.x + cos(a) * 34, y: s.y + sin(a) * 34, vx: cos(a) * 420, vy: sin(a) * 420, d: L.d, z: L.z, cer: L.cer, r: 7, life: R / 420 + .15, src: 'can' }); for (let i = 0; i < 4; i++) puff('fum', s.x + cos(a) * 36, s.y + sin(a) * 36, rnd(5, 9), .5, { z: 18, vx: cos(a) * rnd(130), vy: sin(a) * rnd(130), gr: 22, hi: 1 }); Son.joue('canon'); secoue(3); }
  } else if (s.id === 'fla') {
    const e = cible(s.x, s.y, R); if (!e) return; const a = atan2(e.y - s.y, e.x - s.x); s.ta = turnTo(s.ta, a, 7 * dt);
    while (s.cd <= 0) { s.cd += L.cd; for (const o of L.dual ? [0, PI] : [0]) { const b = s.ta + o + rnd(-.16, .16), v = rnd(300, 370); balle({ k: 'fla', x: s.x + cos(b) * 24, y: s.y + sin(b) * 24, vx: cos(b) * v, vy: sin(b) * v, d: L.d, p: 99, r: 13, life: R / 340, max: R / 340, feu: 5, sol: L.sol && Math.random() < .16, src: 'fla', v: floor(rnd(4)) }); } if (S.bal.length > 500) break; }
  } else if (s.id === 'sci') {
    s.rot += 22 * dt; s.tic = (s.tic || 0) - dt; s.chaud -= dt; if (s.chaud > 0 && Math.random() < dt * 40) { const k = Math.random() < .5 ? -1 : 1, w = 17 * L.r / 44; puff('feu', s.x - sin(s.a) * w * k + rnd(-9, 9), s.y + cos(s.a) * w * k + rnd(-9, 9), rnd(5, 9), .28, { z: 8, vz: 40, a: .95, hi: 1 }); }
    if (s.tic <= 0) { s.tic = .12; if (S.pools.some(p => !p.mal && hypot(p.x - s.x, p.y - s.y) < p.r + L.r)) { s.chaud = 4; decouvre('Scies ardentes', s.x, s.y); }
      for (const e of S.ens) if (!e.mort && hypot(e.x - s.x, e.y - s.y) < L.r + e.r) { if (e.feu > 0 && !(s.chaud > 0)) { s.chaud = 4; decouvre('Scies ardentes', s.x, s.y); } const h = s.chaud > 0; blesse(e, L.d * .12 * S.m.rate * (h ? 1.5 : 1), 'sci', { tic: 1, feu: h ? 7 : 0 }); etincelles(lerp(s.x, e.x, .7), lerp(s.y, e.y, .7), 2); } }
    if (L.jet && s.cd <= 0) { const e = cible(s.x, s.y, 360 * S.m.range); if (e) { s.cd = 1.5; const a = vise(s, e, 380); for (const o of [-.22, .22]) balle({ k: 'lame', x: s.x, y: s.y, vx: cos(a + o) * 380, vy: sin(a + o) * 380, d: 45, p: 99, r: 14, life: 1.2, feu: s.chaud > 0 ? 7 : 0, src: 'sci' }); } }
  } else if (s.id === 'roq') {
    const e = cible(s.x, s.y, R); if (e) s.ta = turnTo(s.ta, atan2(e.y - s.y, e.x - s.x), 5 * dt);
    if (s.cd <= 0 && e && !s.sal) { s.sal = L.n; s.cd = L.cd; s.st2 = 0; }
    if (s.sal && (s.st2 -= dt) <= 0) { s.sal--; s.st2 = .09; const a = s.ta + rnd(-.7, .7); balle({ k: 'roq', x: s.x + cos(a) * 14, y: s.y + sin(a) * 14, vx: cos(a) * 200, vy: sin(a) * 200, d: L.d, z: L.z, r: 6, life: 2.6, src: 'roq' }); Son.joue('roquette'); }
  } else if (s.id === 'tes') {
    if (s.cd > 0) return; let de = { x: s.x, y: s.y - 30 }, vus = new Set(), pts = [de]; let e = cible(s.x, s.y, R); if (!e) return; s.cd = L.cd;
    for (let i = 0; i < L.n && e; i++) { vus.add(e); pts.push({ x: e.x, y: e.y - 8 }); blesse(e, L.d, 'tes'); if (L.stun && !e.lourd) e.stun = L.stun; etincelles(e.x, e.y, 3); electrise(e.x, e.y, e.r + (e.pet > 0 ? 45 : 0)); if (e.pet > 0) conduit(e); e = cible(e.x, e.y, 170 * S.m.range, q => !vus.has(q)); }
    S.arcs.push({ pts, t: .16 }); Son.joue('tesla');
  } else if (s.id === 'min') {
    if (s.cd > 0 || S.mines.length > 90) return; s.cd = L.cd; S.mines.push({ x: s.x - cos(s.a) * 26, y: s.y - sin(s.a) * 26, z: L.z, d: L.d, sol: L.sol, t: 0 });
  } else armeElement(s, L, R, dt);
}
function toit(dt) {
  const c = S.cab; armeC = 'gun'; c.cd -= dt * S.m.rate; const e = cible(c.x, c.y, 300 * S.m.range); if (!e) { c.ta = turnTo(c.ta, c.a, 4 * dt); return; }
  const a = vise(c, e, 600); c.ta = turnTo(c.ta, a, 12 * dt); if (c.cd <= 0) { c.cd = .27; const b = a + rnd(-.03, .03); balle({ x: c.x + cos(b) * 20, y: c.y + sin(b) * 20, vx: cos(b) * 600, vy: sin(b) * 600, d: 7 * S.m.gun, life: 300 * S.m.range / 600 + .1 }); Son.joue('tir', .5); }
}

// --- encerclement ---
function dansPoly(p, x, y) { let r = false; for (let i = 0, j = p.length - 1; i < p.length; j = i++) if ((p[i].y > y) !== (p[j].y > y) && x < (p[j].x - p[i].x) * (y - p[i].y) / (p[j].y - p[i].y) + p[i].x) r = !r; return r; }
const portee = () => min(S.path.length - 2, (560 * S.m.loopL + longueur()) / PAS);
function boucle(dt) {
  S.bcd -= dt; if (S.bcd > 0 || S.mode === 'menu') return;
  const p = S.path, n = p.length, c = S.cab, lim = max(1, n - 1 - portee());
  for (let i = n - 50; i > lim; i--) if (abs(p[i].x - c.x) < 9 && abs(p[i].y - c.y) < 9) {
    const pts = []; for (let k = i; k < n; k += 3) pts.push(p[k]); let A = 0; for (let k = 0, j = pts.length - 1; k < pts.length; j = k++) A += pts[j].x * pts[k].y - pts[k].x * pts[j].y; if (abs(A / 2) < 9000) continue;
    const vis = S.ens.filter(e => !e.mort && dansPoly(pts, e.x, e.y)); if (!vis.length) { S.bcd = .5; return; }
    S.bcd = 2.5; S.polys.push({ pts, t: 0 }); Son.joue('boucle'); secoue(9); S.nitro = min(1, S.nitro + .3);
    for (const q of pts) if (Math.random() < .6) { poussiere(q.x, q.y, rnd(TAU), 2); if (Math.random() < .4) puff('feu', q.x, q.y, 14, .5, { vz: 50, gr: 20, a: .9, hi: 1 }); }
    for (const e of vis) blesse(e, (45 + S.lvl * 4) * S.m.loop * (e.lourd ? 1.6 : 1), 'las'); for (const g of S.gems) if (dansPoly(pts, g.x, g.y)) g.tire = 1;
    texte(c.x, c.y - 70, 'Encerclement ×' + vis.length, '#ffd84a', 30, 1.4); return;
  }
}

function pilote() { // convoi du menu : il suit la route
  const c = S.cab, x = c.x + 260; return atan2(roadY(x) + sin(S.rt * .5) * 130 - c.y, 260);
}

// --- grille de voisinage : avec des centaines d'ennemis, on ne compare que les proches ---
const CASE = 80, gTete = new Int16Array(4096), gSuiv = new Int16Array(4096), voisins = [], gCle = (i, j) => (Math.imul(i, 73856093) ^ Math.imul(j, 19349663)) & 4095;
function grille() { gTete.fill(-1); for (let k = min(S.ens.length, 4096) - 1; k >= 0; k--) { const e = S.ens[k], c = gCle(floor(e.x / CASE), floor(e.y / CASE)); gSuiv[k] = gTete[c]; gTete[c] = k; } }
function autour(x, y) { // ennemis des neuf cases voisines
  voisins.length = 0; const a = floor(x / CASE), b = floor(y / CASE);
  for (let i = a - 1; i <= a + 1; i++) for (let j = b - 1; j <= b + 1; j++) for (let k = gTete[gCle(i, j)]; k >= 0; k = gSuiv[k]) { const e = S.ens[k]; if (e && abs(e.x - x) < 170 && abs(e.y - y) < 170) voisins.push(e); }
  return voisins;
}
function separe() { // écarte ceux qui se chevauchent
  for (let k = 0; k < S.ens.length; k++) { const e = S.ens[k]; if (e.lourd || e.acc) continue; const a = floor(e.x / CASE), b = floor(e.y / CASE);
    for (let i = a - 1; i <= a + 1; i++) for (let j = b - 1; j <= b + 1; j++) for (let n = gTete[gCle(i, j)]; n >= 0; n = gSuiv[n]) {
      if (n <= k) continue; const o = S.ens[n]; if (o.lourd || o.acc) continue; const dx = o.x - e.x, dy = o.y - e.y, R = (e.r + o.r) * 1.05; if (abs(dx) >= R || abs(dy) >= R) continue;
      const q = sqrt(dx * dx + dy * dy) || 1; if (q < R) { const w = (R - q) * .5, t = o.masse / (o.masse + e.masse); e.x -= dx / q * w * t * 2; e.y -= dy / q * w * t * 2; o.x += dx / q * w * (1 - t) * 2; o.y += dy / q * w * (1 - t) * 2; }
    }
  }
}

// --- pas de simulation ---
function maj(dt0) {
  S.rt += dt0; const dt = dt0 * S.lent, c = S.cab, m = S.m;
  if (S.fin) { S.finT -= dt0; if (S.finT <= 0) { S.lent = 1; finPartie(); return; } }
  if (S.mode === 'jeu') S.t += dt; else S.t += dt * .01; if (S.tuto) { S.cyc0 = S.t; tuto(dt); }
  S.comboT -= dt; if (S.comboT <= 0) S.combo = 0; S.rouge = max(0, (S.rouge || 0) - dt); S.shake *= 1 - min(1, 6 * dt0);
  // conduite
  if (!c.mort) {
    let turn = 2.75 * m.turn, dv = 0; const frein = IN.f && !S.bot;
    S.surN = !S.bot && (IN.n || IN.clic || IN.btn) && S.nitro > (S.surN ? 0 : .12) && !S.fin;
    if (S.surN) { S.nitro = max(0, S.nitro - dt / (1.7 * m.nitro)); if (S.nitro <= 0) S.surN = false; } else S.nitro = min(1, S.nitro + dt / 6 * m.nitro);
    const vm = 176 * m.spd * (S.surN ? 1.95 : frein ? .55 : 1) * (1 - min(.45, ((S.zomb || S.av)?.acc || 0) * .03)); c.v += (vm - c.v) * min(1, (S.surN ? 5 : 2.6) * dt); turn *= S.surN ? .85 : frein ? 1.25 : 1;
    if (S.bot) c.a = turnTo(c.a, S.demo ? S.demo.cap : pilote(dt), turn * dt);
    else if (IN.g || IN.d) c.vr = lerp(c.vr || 0, (IN.d - IN.g) * turn, min(1, 14 * dt));
    else if (IN.souris) { const wx = (IN.mx - VUE.W / 2) / VUE.Z + cam.x, wy = (IN.my - VUE.H / 2) / VUE.Z + cam.y, q = hypot(wx - c.x, wy - c.y); dv = q > 26 ? angDiff(c.a, atan2(wy - c.y, wx - c.x)) : 0; c.vr = clamp(dv * 9, -turn, turn); }
    else c.vr = lerp(c.vr || 0, 0, min(1, 14 * dt));
    if (!S.bot) c.a += c.vr * dt;
    c.x += cos(c.a) * c.v * dt; c.y += sin(c.a) * c.v * dt; if (S.phys) elan(c, dt);
    for (const o of objets(c.x, c.y, 60)) if (o.r && hypot(o.x - c.x, o.y - c.y) < o.r + 19) {
      if (o.bar) { baril(o); continue; } if (o.dur === 1) { casse(o); c.v *= .75; secoue(4); continue; }
      const q = hypot(c.x - o.x, c.y - o.y) || 1, nx = (c.x - o.x) / q, ny = (c.y - o.y) / q; c.x = o.x + nx * (o.r + 19.5); c.y = o.y + ny * (o.r + 19.5);
      const fr = -(cos(c.a) * nx + sin(c.a) * ny); if (fr > 0) { const tg = atan2(ny, nx), t1 = tg + PI / 2, t2 = tg - PI / 2; c.a = turnTo(c.a, abs(angDiff(c.a, t1)) < abs(angDiff(c.a, t2)) ? t1 : t2, 5 * dt); if ((o.choc || 0) < S.rt) { o.choc = S.rt + .8; if (fr > .5 && c.v > 120) { encaisse(c, 5); etincelles(c.x - nx * 18, c.y - ny * 18, 10); c.v *= .5; } } }
    }
    let L = S.path[S.path.length - 1], q; while ((q = hypot(c.x - L.x, c.y - L.y)) > PAS) { L = { x: L.x + (c.x - L.x) / q * PAS, y: L.y + (c.y - L.y) / q * PAS }; S.path.push(L); } if (S.path.length > 560) S.path.splice(0, S.path.length - 480);
    c.va = c.vr || 0; boucle(dt);
  }
  // remorques
  let leve = 0; S.rem.forEach((s, i) => {
    s.d += ((i + 1) * ECART + 4 - s.d) * min(1, 2.2 * dt); const p = pos(s.d), f = pos(max(0, s.d - 18)), b = pos(s.d + 18); s.x = p.x; s.y = p.y; { const a = atan2(f.y - b.y, f.x - b.x); if (S.phys) s.a -= s.oa || 0; s.va = lerp(s.va || 0, angDiff(s.a, a) / max(dt, .004), .25); s.a = a; } if (S.phys) elan(s, dt); s.fl -= dt; s.v = c.v;
    if (i > 1 && dist(s, c) < 46) leve = 1;
    if (s.ko > 0) { s.ko -= dt * S.eff.fix; if (Math.random() < dt * 9) puff('fum', s.x, s.y, 7, 1, { z: 14, vz: 34, vx: VENT.x, gr: 14, a: .55, hi: 1 }); if (s.ko <= 0) { s.ko = 0; s.hp = s.max * .6; bilan(); } }
    else if (S.mode === 'menu' ? false : !c.mort) { arme(s, dt); if (S.eff.heal) s.hp = min(s.max, s.hp + S.eff.heal * 1.6 * dt); }
    else if (S.mode === 'menu') { s.ta = s.a + sin(S.rt * .7 + i) * .8; s.rot += 9 * dt; }
    if (c.mort && s.ko >= 0) { S.chaine += dt0; if (S.chaine > (i + 1) * .5 && !s.boum) { s.boum = 1; s.ko = 99; boum(s.x, s.y, 70); debris(s.x, s.y, 10, ['#3a2a22', '#8b8680']); } }
  });
  c.lift += (leve * 20 - c.lift) * min(1, 9 * dt); c.fl -= dt;
  if (!c.mort && S.mode === 'jeu') { if (!S.demo) toit(dt); if (S.eff.heal) c.hp = min(c.max, c.hp + S.eff.heal * dt); if ((S.shT -= dt) <= 0) S.sh = min(S.shMax, S.sh + S.shMax * .3 * S.eff.vit * dt); if (S.eff.pul && (S.pul -= dt) <= 0) { S.pul = 15; for (const g of S.gems) if (g.k === 'xp') g.tire = 1; S.ring.push({ x: c.x, y: c.y, r: 500, R: 20, t: 0, m: .5, c: '#7ff3ea' }); } }
  // poussière + traces
  const vs = [c, ...S.rem];
  vs.forEach((o, i) => { if (o.boum || o.mort) return; o.em += c.v * dt; const st = i ? 26 : 11; if (o.em > st) { o.em = o.em % st; const f = (S.surN ? 1.5 : 1) * (i ? .85 : 1.05); for (const k of [-1, 1]) poussiere(o.x - cos(o.a) * 26 - sin(o.a) * 13 * k, o.y - sin(o.a) * 26 + cos(o.a) * 13 * k, o.a, f, .06); } if (i === 0 || i === vs.length - 1) { o.tk = (o.tk || 0) + c.v * dt; if (o.tk > 15) { o.tk = 0; trace(o, 0, 1); } } });
  if (S.surN) for (const k of [-1, 1]) puff('feu', c.x - cos(c.a) * 16 - sin(c.a) * 14 * k, c.y - sin(c.a) * 16 + cos(c.a) * 14 * k, 6, .22, { z: 38, vx: -cos(c.a) * 90, vy: -sin(c.a) * 90, vz: 30, gr: 12, a: 1, hi: 1 });
  // ennemis
  vagues(dt); const ne = S.ens.length;
  for (let i = 0; i < ne; i++) {
    const e = S.ens[i]; if (!e.mort && (!e.lourd || e.zo)) ennemi(e, dt); if (e.mort) continue;
    if (!e.zo) e.em += e.v * dt; const st = (e.lourd ? 15 : 21) + ne * .25; if (e.em > st) { e.em = 0; const f = e.lourd ? 2.1 : e.id === 'moto' ? .65 : e.masse > 2 ? 1.4 : .95; poussiere(e.x - cos(e.a) * e.r + rnd(-e.r, e.r) * .5, e.y - sin(e.a) * e.r + rnd(-e.r, e.r) * .5, e.a, f); }
    if (!e.zo) e.tk += e.v * dt; if (e.tk > 16) { e.tk = 0; trace(e); }
  }
  if (S.boss && !S.boss.head.mort) boss(dt);
  if (m.dust && (S.pousT -= dt) <= 0) { S.pousT = .2; const n = S.path.length, a = floor(longueur() / PAS); for (let k = 8; k < a + 70 && k < n; k += 7) { const p = S.path[n - 1 - k]; if (k % 3 === 0) puff('tox', p.x, p.y, 13, 1, { gr: 12, a: .3, vx: VENT.x * .5 }); for (const e of S.ens) if (!e.mort && e.pT !== S.rt && hypot(e.x - p.x, e.y - p.y) < 34 + e.r) { e.pT = S.rt; e.lent = .5; blesse(e, m.dust * .2, 'pou', { tic: 1 }); } } }
  S.ens = S.ens.filter(e => !e.mort); grille(); separe();
  // nos projectiles
  for (const b of S.bal) {
    b.life -= dt;
    if (b.k === 'roq') { if (!b.c || b.c.mort) b.c = cible(b.x, b.y, 420); let a = atan2(b.vy, b.vx), v = min(480, hypot(b.vx, b.vy) + 420 * dt); if (b.c) a = turnTo(a, atan2(b.c.y - b.y, b.c.x - b.x), 7 * dt); b.vx = cos(a) * v; b.vy = sin(a) * v; if (Math.random() < dt * 40) puff('fum', b.x, b.y, 3.5, .5, { z: 12, gr: 9, a: .4 }); }
    const jet = b.k === 'fla' || b.k === 'azo'; if (jet) { b.vx *= 1 - 1.3 * dt; b.vy *= 1 - 1.3 * dt; }
    b.x += b.vx * dt; b.y += b.vy * dt; let fini = b.life <= 0;
    const rr = jet ? 8 + 16 * (1 - b.life / b.max) : b.r;
    if (!fini) for (const e of autour(b.x, b.y)) {
      if (e.mort || abs(e.x - b.x) > e.r + rr || abs(e.y - b.y) > e.r + rr || hypot(e.x - b.x, e.y - b.y) > e.r + rr) continue;
      if (b.vus) { if (b.vus.has(e)) continue; } if (b.p) (b.vus ||= new Set()).add(e);
      if (b.z) { fini = true; break; }
      const v = hypot(b.vx, b.vy) || 1; blesse(e, b.d, b.src, { kx: b.vx / v * 26, ky: b.vy / v * 26, feu: b.feu, tic: jet }); if (b.k === 'b') etincelles(b.x, b.y, 2);
      if (b.gel) gele(e, b.gel, b.nova); if (b.fuit && !e.mort) { if (!(e.fuit > 0)) e.fD = 20; e.fuit = 4; e.fuitK = b.fuit; }
      if (e.acide > 0 && b.k === 'b') { (b.vus ||= new Set()).add(e); decouvre('Blindage percé', e.x, e.y); continue; } // le blindage rongé n'arrête plus les balles
      if (b.p-- <= 0) { fini = true; break; }
    }
    if (!fini && !jet) for (const o of objets(b.x, b.y, 4)) if (o.bar && hypot(o.x - b.x, o.y - b.y) < 13) { baril(o); if (b.k !== 'lame') fini = true; break; }
    if (fini) {
      b.fini = 1; if (b.z) { boum(b.x, b.y, b.z); zone(b.x, b.y, b.z, b.d, b.src); if (b.cer) for (let i = 0; i < b.cer; i++) { const a = i / b.cer * TAU; S.pools.push({ x: b.x + cos(a) * b.z * .8, y: b.y + sin(a) * b.z * .8, r: 28, t: 3.6, d: 20, src: 'can', arme: 1 }); } }
      if (b.sol) S.pools.push({ x: b.x, y: b.y, r: 28, t: 2.6, d: 16, arme: 1 });
    }
  }
  S.bal = S.bal.filter(b => !b.fini); elements(dt); for (const k of S.cables) k.t -= dt; S.cables = S.cables.filter(k => k.t > 0 && !k.e.mort);
  // projectiles ennemis
  for (const b of S.eb) { b.life -= dt; b.x += b.vx * dt; b.y += b.vy * dt; if (!c.mort) for (const s of vs) if (hypot(s.x - b.x, s.y - b.y) < s.r * .8 + b.r * .6) { encaisse(s, b.d); etincelles(b.x, b.y, 3); b.life = 0; break; } }
  S.eb = S.eb.filter(b => b.life > 0);
  for (const t of S.tele) { t.t += dt; if (t.t >= t.m) { boum(t.x, t.y, t.r); for (const s of vs) if (hypot(s.x - t.x, s.y - t.y) < t.r + 10) encaisse(s, t.d); } } S.tele = S.tele.filter(t => t.t < t.m);
  for (const n of S.mines) { n.t += dt; if (n.t > .5 && S.ens.some(e => hypot(e.x - n.x, e.y - n.y) < e.r + 24)) { n.f = 1; const volt = S.eff.volt; if (volt) { n.z *= 1.35; n.d *= 1.25 + .1 * volt; } boum(n.x, n.y, n.z); zone(n.x, n.y, n.z, n.d, 'min'); if (volt) mineVolt(n); if (n.sol) S.pools.push({ x: n.x, y: n.y, r: 46, t: 3, d: 18, arme: 1 }); } } S.mines = S.mines.filter(n => !n.f && n.t < 22);
  for (const p of S.pools) { p.t -= dt; p.tic = (p.tic || 0) - dt; if (Math.random() < dt * 9 * min(1, p.r / 30) * min(1, 45 / S.pools.length)) puff('feu', p.x + rnd(-p.r, p.r) * .7, p.y + rnd(-p.r, p.r) * .7, rnd(7, 13), .5, { vz: 32, gr: 6, a: .9 }); if (p.tic <= 0) { p.tic = .25; if (p.mal) { for (const s of vs) if (!c.mort && hypot(s.x - p.x, s.y - p.y) < p.r + 12) { encaisse(s, p.d * .25); break; } } else for (const e of S.ens) if (hypot(e.x - p.x, e.y - p.y) < p.r + e.r) blesse(e, p.d * .25, p.src || 'fla', { tic: 2, feu: 5 }); } } S.pools = S.pools.filter(p => p.t > 0); if (S.pools.length > 150) S.pools.splice(0, 20);
  for (const b of S.obj) if (!b.mort) { b.meche -= dt; if (b.meche <= 0) { b.mort = 1; boum(b.x, b.y, 82); debris(b.x, b.y, 6, ['#c22c18', '#edbc36']); zone(b.x, b.y, 88, 55, 'exp'); S.pools.push({ x: b.x, y: b.y, r: 34, t: .5, d: 8, src: 'exp' }); for (const s of vs) if (hypot(s.x - b.x, s.y - b.y) < 62) encaisse(s, 7); } } S.obj = S.obj.filter(b => !b.mort);
  // butin
  const mag = 105 + S.eff.mag; for (const g of S.gems) {
    g.t += dt; if (g.vx) { g.x += g.vx * dt; g.y += g.vy * dt; g.vx *= 1 - min(1, 5 * dt); g.vy *= 1 - min(1, 5 * dt); }
    let q = hypot(g.x - c.x, g.y - c.y), but = c; if (q > mag && !g.tire) for (const s of S.rem) { const w = hypot(g.x - s.x, g.y - s.y); if (w < 58) { but = s; q = w; g.tire = 1; break; } }
    if ((q < mag || g.tire) && !c.mort) { g.w = min(900, (g.w || 120) + 900 * dt); const a = atan2(c.y - g.y, c.x - g.x); q = hypot(g.x - c.x, g.y - c.y); g.x += cos(a) * min(q, g.w * dt); g.y += sin(a) * min(q, g.w * dt); if (q < 26) { g.pris = 1; if (g.k === 'xp') { S.xp += g.v * S.eff.xp; Son.joue('xp'); } else if (g.k === 'bidon') { c.hp = min(c.max, c.hp + 20); texte(c.x, c.y - 50, '+20 PV', '#9ff0a8', 22, 1); Son.joue('choix'); if (S.tuto) S.tuto.soin = 1; } else { S.coffre++; Son.joue('niveau'); } } }
  } S.gems = S.gems.filter(g => !g.pris && (g.k !== 'xp' || g.t < 70));
  while (S.xp >= besoinXP(S.lvl)) { S.xp -= besoinXP(S.lvl); S.lvl++; S.attente++; c.hp = min(c.max, c.hp + c.max * .16); }
  // particules
  for (const p of S.part) { p.life -= dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; p.r += p.gr * dt; const f = 1 - min(1, 1.8 * dt); p.vx = VENT.x * .6 + (p.vx - VENT.x * .6) * f; p.vy *= f; } S.part = S.part.filter(p => p.life > 0);
  for (const d of S.deb) { d.life -= dt; d.vz -= 520 * dt; d.z += d.vz * dt; if (d.z < 0) { d.z = 0; d.vz *= -.4; d.vx *= .6; d.vy *= .6; d.va *= .5; } d.x += d.vx * dt; d.y += d.vy * dt; d.a += d.va * dt; } S.deb = S.deb.filter(d => d.life > 0);
  for (const t of S.txt) { t.life -= dt; t.y -= 34 * dt; } S.txt = S.txt.filter(t => t.life > 0); for (const r of S.ring) r.t += dt; S.ring = S.ring.filter(r => r.t < r.m); for (const a of S.arcs) a.t -= dt; S.arcs = S.arcs.filter(a => a.t > 0); for (const p of S.polys) p.t += dt; S.polys = S.polys.filter(p => p.t < .7);
  S.tempete -= dt; S.tempV += ((S.tempete > 0 ? 1 : 0) - S.tempV) * min(1, .5 * dt);
  if (monde.size > 90 && !S.demo) for (const [k, t] of monde) if (hypot((t.i + .5) * TU_ - c.x, (t.j + .5) * TU_ - c.y) > 2600) monde.delete(k);
  // caméra
  const av = S.demo ? -195 : S.mode === 'menu' ? -130 : 95; const q = min(1, 3.2 * dt0); cam.x += (c.x + cos(c.a) * av - cam.x) * q; cam.y += (c.y + sin(c.a) * av - cam.y) * q;
  if (S.mode === 'jeu' && !S.fin && (S.attente || S.coffre || S.evt)) ouvreChoix();
}
