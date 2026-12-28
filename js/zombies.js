// Mode zombie : des vagues de plus en plus grosses, un boss toutes les cinq vagues, sans fin.
// S.zomb : n = vague, reste = zombies à faire venir, acc = nombre d'agrippés.  S.zb = boss affiché en haut
Object.assign(ENN, {
  marcheur: { nom: 'Marcheur', hp: 16, v: 82, r: 11, d: 2, xp: 1, turn: 3 },
  coureur: { nom: 'Coureur', hp: 11, v: 226, r: 10, d: 2, xp: 1, turn: 3.4 },
  gonfle: { nom: 'Gonflé', hp: 46, v: 74, r: 19, d: 7, xp: 2, turn: 2.2 },
  hurleur: { nom: 'Hurleur', hp: 60, v: 190, r: 13, d: 2, xp: 4, turn: 3 },
  colosse: { nom: 'Colosse', hp: 420, v: 128, r: 32, d: 10, xp: 12, turn: 1.8 },
  fossoyeur: { nom: 'Le Fossoyeur', hp: 4200, v: 138, r: 54, d: 13, xp: 60, turn: 1.7 }
});
const MASSEZ = { marcheur: .6, coureur: .5, gonfle: 1.4, hurleur: .8, colosse: 5, fossoyeur: 12 };
const forceZ = () => !S.zomb ? 1.25 : 1 + (S.zomb.n - 1) * .17 + (S.zomb.n - 1) ** 2 * .02, rageZ = () => !S.zomb ? 1.2 : 1 + (S.zomb.n - 1) * .11; // les zombies durcissent à chaque vague
function creeZ(id, x, y, o) { const hp = ENN[id].hp * forceZ(); return cree(id, x, y, { zo: 1, hp, max: hp, masse: MASSEZ[id], kd: pickOf(['a', 'b', 'c']), ph: rnd(TAU), d: ENN[id].d * rageZ(), ...o }); }

function vaguesZ(dt) {
  const Z = S.zomb, c = S.cab; if (S.fin || S.mode !== 'jeu') return;
  Z.acc = 0; for (const e of S.ens) if (e.acc && !e.har) Z.acc++;
  if (Z.acc >= 5 && !Z.dit) { Z.dit = 1; banniere('Ils s’agrippent !', 'Nitro ou virage serré pour les éjecter'); }
  if (Z.pause > 0) { if ((Z.pause -= dt) <= 0) nouvelleVague(); return; }
  const viv = S.ens.length; S.spawn -= dt;
  if (Z.reste > 0 && S.spawn <= 0 && viv < Z.maxi) {
    S.spawn = .36; const [x, y] = bord(.75), n = min(Z.reste, 6 + floor(rnd(6 + Z.n))), rapide = Z.n > 1 && Math.random() < min(.6, .16 + Z.n * .035); Z.reste -= n;
    for (let i = 0; i < n; i++) { const u = Math.random(), id = Z.n > 2 && u < .05 ? 'gonfle' : Z.n > 3 && u < .062 ? 'hurleur' : rapide ? 'coureur' : 'marcheur'; creeZ(id, x + rnd(-75, 75), y + rnd(-75, 75)); }
  }
  if (Z.gros > 0 && (Z.tg -= dt) <= 0) { Z.tg = 7; Z.gros--; const [x, y] = bord(.8); creeZ('colosse', x, y); }
  if (S.zb?.head.mort) S.zb = null;
  if (Z.reste <= 0 && !Z.gros && !S.zb && viv <= max(5, Z.total * .06)) {
    Z.pause = 4.5; c.hp = min(c.max, c.hp + c.max * .08); banniere(`Vague ${Z.n} repoussée`, 'Cabine réparée de 8 %'); Son.joue('niveau'); for (const g of S.gems) if (g.k === 'xp') g.tire = 1;
  }
}
function nouvelleVague() {
  const Z = S.zomb, n = ++Z.n, chef = n % 5 === 0; Z.total = Z.reste = Math.round((60 + n * 42) * (chef ? .7 : 1)); Z.maxi = min(340, 100 + n * 38); Z.gros = n >= 4 ? floor(n / 3) : 0; Z.tg = 5; S.spawn = 0;
  banniere('Vague ' + n, chef ? 'Le Fossoyeur mène la horde' : n === 1 ? 'Fonce dans le tas, ou encercle-les' : n === 2 ? 'Certains savent courir' : n === 3 ? 'Les gonflés éclatent en acide' : n === 4 ? 'Fais taire les hurleurs, ils appellent la horde' : ''); Son.joue('cri');
  if (chef) { const [x, y] = bord(1), e = creeZ('fossoyeur', x, y, { lourd: 1, act: 3 }); e.hp = e.max = ENN.fossoyeur.hp * (1 + (n / 5 - 1) * 1.3); S.zb = { head: e, segs: [] }; }
}

// --- comportement : renvoie la destination et la vitesse voulue ---
function iaZombie(e, dt) {
  const c = S.cab; if ((e.choix = (e.choix || 0) - dt) <= 0) { e.choix = rnd(.4, .8); let m = 1e9; for (const s of segments()) { const q = hypot(s.x - e.x, s.y - e.y); if (q < m) { m = q; e.but = s; } } }
  const s = e.but || c, D = dist(e, c); let tx = s.x + cos(s.a) * 30, ty = s.y + sin(s.a) * 30, vm = e.vm;
  if (e.id === 'marcheur') { const w = sin(e.ph * 1.3) * 30; tx += w; ty -= w; }
  else if (e.id === 'coureur') { const T = clamp(D / 420, 0, .8); tx += cos(c.a) * c.v * T; ty += sin(c.a) * c.v * T; }
  else if (e.id === 'hurleur') {
    const a = atan2(e.y - c.y, e.x - c.x) + .25; tx = c.x + cos(c.a) * 160 + cos(a) * 330; ty = c.y + sin(c.a) * 160 + sin(a) * 330;
    if (e.crie > 0) { vm = 0; if ((e.crie -= dt) <= 0) { for (let i = 0; i < 7 && S.ens.length < 340; i++) { const [x, y] = bord(.5); creeZ('coureur', x, y); } } }
    else if ((e.act = (e.act ?? 2.5) - dt) <= 0 && D < VUE.R) { e.act = 7.5; e.crie = .9; Son.joue('cri'); for (let i = 0; i < 3; i++) S.ring.push({ x: e.x, y: e.y, r: 10 + i * 18, R: 150 + i * 45, t: 0, m: .8, c: '#c9f28a' }); texte(e.x, e.y - 40, 'Il appelle la horde !', '#c9f28a', 20, 1.2); }
  } else if (e.id === 'fossoyeur') return iaBossZ(e, dt, D);
  return [tx, ty, vm];
}
function iaBossZ(e, dt, D) {
  const c = S.cab, rage = e.hp < e.max * .45;
  if (e.saut) { // bond : la zone rouge au sol montre où il retombe
    const j = e.saut; j.t += dt; const f = min(1, j.t / j.m); e.x = lerp(j.x0, j.x1, f); e.y = lerp(j.y0, j.y1, f); e.h = 4 * f * (1 - f) * 130; e.v = 0; if (f >= 1) { e.saut = null; e.h = 0; e.cd = .3; } return [c.x, c.y, 0];
  }
  if ((e.act -= dt) <= 0) {
    e.act = rage ? 2.4 : 3.6; e.tour = (e.tour || 0) + 1;
    if (e.tour % 3 === 0) { Son.joue('cri'); for (let i = 0; i < 12 && S.ens.length < 340; i++) { const a = i / 12 * TAU; creeZ('coureur', e.x + cos(a) * 80, e.y + sin(a) * 80, { stun: .6 }); } S.ring.push({ x: e.x, y: e.y, r: 30, R: 190, t: 0, m: .6, c: '#c9f28a' }); }
    else if (D < 620 && e.tour % 3 === 1) { const T = 1.15, p = devance(c, T * .8); e.saut = { t: 0, m: T, x0: e.x, y0: e.y, x1: p.x, y1: p.y }; mortier(p.x, p.y, 112, 15, T); Son.joue('lance'); }
    else { const a = atan2(c.y - e.y, c.x - e.x), n = rage ? 15 : 10; for (let i = 0; i < n; i++) tireE(e, e.x + cos(a) * 40, e.y + sin(a) * 40, a + (i / (n - 1) - .5) * 1.5, rnd(200, 260), 5, 7, 3); Son.joue('plouf'); }
  }
  return [c.x, c.y, D > 520 ? 260 : e.vm * (rage ? 1.35 : 1)];
}

// --- contact et agrippement ---
function mord(s, d) { // petite blessure continue, sans secousse ni son
  if (S.fin || s.ko > 0) return; S.shT = max(S.shT, 1.5); if (S.sh > 0) { S.sh = max(0, S.sh - d); return; }
  s.hp -= d; if (s.hp <= 0) { s.hp = .01; encaisse(s, 1); } else if (s.cab) S.rouge = max(S.rouge || 0, .12);
}
function contactZ(e) {
  const c = S.cab; if (e.h > 10) return;
  for (const s of segments()) {
    const dx = e.x - s.x, dy = e.y - s.y; if (abs(dx) > 60 || abs(dy) > 60) continue; const q = hypot(dx, dy) || 1; if (q > e.r + s.r) continue; const nx = dx / q, ny = dy / q;
    if (e.id === 'gonfle') { tue(e); return; }
    const avant = s === c && nx * cos(c.a) + ny * sin(c.a) > .15, choc = (s === c ? 12 + c.v * .13 : 11) * S.m.ram * (S.surN ? 1.9 : 1);
    if (e.masse > 3) { e.cd = .8; encaisse(s, e.d * (1 - S.m.ramRes) * (s === c && S.surN ? .3 : 1) * (e.glace > 0 ? .15 : 1)); if (S.sh > 0 && S.eff.cage) cage(s, e); blesse(e, choc, 'ram', { choc: 1, kx: nx * 300, ky: ny * 300 }); if (s === c) { c.v *= .72; secoue(6); } return; }
    if (avant || S.surN || e.glace > 0) { // écrasé par la calandre
      e.cd = .3; if (!S.surN) mord(c, .7 * rageZ() * (1 - S.m.ramRes)); if (s === c) c.v *= S.surN ? .995 : .985; blesse(e, choc, 'ram', { choc: 1, kx: nx * 260, ky: ny * 260 }); return;
    }
    if (S.sh > 0 && S.eff.cage) { cage(s, e); e.cd = .5; return; }
    if (s.ko > 0 || (s.nacc || 0) >= 4) { e.cd = .25; e.kx += nx * 120; e.ky += ny * 120; return; }
    // sur les flancs : il s'agrippe
    const lx = dx * cos(s.a) + dy * sin(s.a), ly = -dx * sin(s.a) + dy * cos(s.a); s.nacc = (s.nacc || 0) + 1; e.acc = s; e.ox = clamp(lx, -22, 22); e.oy = (ly > 0 ? 1 : -1) * 16; e.acT = 0; return;
  }
}
function decroche(e, fort) {
  const s = e.acc; s.nacc = max(0, (s.nacc || 1) - 1); e.acc = null; e.h = 0; e.cd = .8; if (!fort || e.mort) return;
  const k = e.oy > 0 ? 1 : -1; e.kx = -sin(s.a) * k * 420 - cos(s.a) * 120; e.ky = cos(s.a) * k * 420 - sin(s.a) * 120; e.stun = 1.1; blesse(e, 13 * S.m.ram, 'ram');
}
function agrippe(e, dt) {
  const s = e.acc; if (s.ko > 0 || S.cab.mort) { decroche(e, 1); return; }
  e.x = s.x + cos(s.a) * e.ox - sin(s.a) * e.oy; e.y = s.y + sin(s.a) * e.ox + cos(s.a) * e.oy; e.a = atan2(s.y - e.y, s.x - e.x); e.h = 9; e.v = 0;
  mord(s, (s.cab ? 1.1 : 1.8) * rageZ() * dt * (1 - S.m.ramRes));
  if (abs(s.va || 0) > 1.7) e.acT += dt; else e.acT = max(0, e.acT - dt); if (e.acT > .3 || S.surN) decroche(e, 1);
}

// --- mort : pas d'explosion, sinon une horde ferait feu d'artifice ---
function mortZ(e) {
  if (S.av) S.av.zk++;
  if (e.acc) { e.acc.nacc = max(0, e.acc.nacc - 1); e.acc = null; } const gros = e.masse > 3;
  if (e.pet > 0 && e.feu > 0) saute(e);
  const n = gros ? 16 : S.part.length > 900 ? 2 : 4; for (let i = 0; i < n; i++) puff('sang', e.x + rnd(-e.r, e.r) * .5, e.y + rnd(-e.r, e.r) * .5, rnd(4, 8) * (gros ? 2 : 1), rnd(.3, .6), { vx: rnd(-90, 90) + e.kx * .3, vy: rnd(-90, 90) + e.ky * .3, vz: 45, z: 8, gr: 9, a: .85, hi: 1 });
  S.scor.push({ x: e.x, y: e.y, r: e.r * 1.5, t: S.t, v: floor(rnd(4)), sang: 1 }); if (S.scor.length > 170) S.scor.shift();
  if (S.deb.length < 90) debris(e.x, e.y, gros ? 14 : 2, ['#93a866', '#4a5560', '#5c1a12'], .8); Son.joue(gros ? 'boum' : 'splat', .6);
  if (e.id === 'gonfle') {
    const { x, y } = e; S.ring.push({ x, y, r: 14, R: 96, t: 0, m: .35, c: '#c9f28a' }); for (let i = 0; i < 12; i++) { const a = rnd(TAU), v = rnd(170); puff('acide', x, y, rnd(9, 17), rnd(.4, .8), { vx: cos(a) * v, vy: sin(a) * v, vz: 40, gr: 18, a: .9, hi: 1 }); }
    for (const s of segments()) if (hypot(s.x - x, s.y - y) < 78) { encaisse(s, e.d * (1 - S.m.ramRes)); break; }
    plusTard(.09, () => { for (const o of S.ens) if (!o.mort && hypot(o.x - x, o.y - y) < 92 + o.r) { ronge(o, .4); blesse(o, 20, 'exp', { choc: 1 }); } }); // son acide ronge aussi la horde
  }
  const p = e.id === 'marcheur' ? .5 : .65; if (e.xp > 1 || Math.random() < p) { let xp = e.xp; while (xp > 0) { const v = xp >= 5 ? 5 : 1; xp -= v; gemme(e.x + rnd(-e.r, e.r), e.y + rnd(-e.r, e.r), v); } }
  if (e.id === 'fossoyeur') { S.gems.push({ x: e.x, y: e.y, k: 'caisse', t: 0 }, { x: e.x + 40, y: e.y, k: 'bidon', t: 0 }); boum(e.x, e.y, 190); banniere('Fossoyeur enterré', 'Il a laissé une caisse d’amélioration'); }
  else if (Math.random() < .005 || gros && Math.random() < .4) S.gems.push({ x: e.x, y: e.y, k: 'bidon', t: 0 });
}
