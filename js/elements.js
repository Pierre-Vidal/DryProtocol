// Éléments et combos : pétrole, feu, électricité, froid, acide, gaz. Rien ici ne touche le joueur.
// Règles communes à toutes les armes :
//   flammes des armes (jet du lance-flammes, feu qu'une arme laisse au sol, scies ardentes) : allument le pétrole, les traînées d'huile, les engins souillés et le gaz ; font fondre la glace
//   les explosions, les épaves et les engins en feu, les barils rouges et les flaques qui brûlent déjà n'allument PAS le pétrole ni le gaz
//   électricité (Tesla, drones reliés, mines, orage)      : charge le pétrole liquide et le gaz ; charge + flamme = explosion
//   froid (azote)                                          : gèle les ennemis, et change le pétrole en patinoire
//   choc (explosion, percussion, harpon)                   : brise ce qui est gelé
//   les flammes du boss n'allument rien non plus
// S.nappes : flaques au sol, k = 'p' (pétrole) ou 'a' (acide), el = secondes d'électricité restantes
// S.nuages : gaz, or = secondes d'orage restantes.  S.lobs : projectiles en cloche.  S.diff : effets retardés
const plusTard = (t, f) => S.diff.push({ t, f });
function decouvre(nom, x, y) {
  if (S.connus[nom] || S.demo && S.demo.c.nom !== nom) return; S.connus[nom] = 1; if (S.demo) S.demo.vu = max(.01, S.demo.t); else retient(nom);
  S.nomY = S.rt - (S.nomT || -9) < 1 ? S.nomY + 36 : 46; S.nomT = S.rt; S.txt.push({ x, y: y - S.nomY, s: nom + ' !', c: '#7ff3ea', t: 28, life: 1.7, max: 1.7 }); if (S.demo) S.demo.txt = S.txt[S.txt.length - 1]; Son.joue('choix');
}

function nappe(x, y, R, t, k = 'p') {
  for (const n of S.nappes) if (n.k === k && !(n.el > 0) && hypot(n.x - x, n.y - y) < n.R * .4) { n.t = max(n.t, t); n.R = max(n.R, min(R * 1.25, n.R * 1.05)); return n; }
  const n = { x, y, R, r: R * .6, t, k, el: 0, a: rnd(TAU), v: floor(rnd(3)) }; S.nappes.push(n); if (S.nappes.length > 110) S.nappes.shift(); return n;
}
function filet(o) { // deux filets d'huile laissés par les roues d'un engin souillé
  S.filets.push({ x: o.x, y: o.y, u: o.fx, w: o.fy, a: o.a, a0: o.fa ?? o.a, e: o.r * .5, t: 7, k: min(1, o.pet / 3) }); if (S.filets.length > 240) S.filets.shift();
}
function lob(s, x, y, o) { // tir en cloche depuis une remorque
  const d = hypot(x - s.x, y - s.y); S.lobs.push({ x0: s.x, y0: s.y, x: s.x, y: s.y, z: 20, x1: x, y1: y, t: 0, m: .3 + d / 1100, h: 40 + d * .22, rot: rnd(TAU), ...o });
}
function atterrit(b) {
  const { x1: x, y1: y } = b;
  if (b.k === 'bar') {
    for (let i = 0; i < 3; i++) nappe(x + cos(b.dir) * b.ray * .95 * i, y + sin(b.dir) * b.ray * .95 * i, b.ray * (1 - i * .12), b.tt); // le baril roule sur sa lancée
    zone(x, y, b.ray, b.d, 'bar'); for (const e of S.ens) if (hypot(e.x - x, e.y - y) < b.ray + e.r) { e.pet = 5; e.lent = max(e.lent || 0, 1.4); }
    debris(x, y, 5, ['#2a1d17', '#c98b2e', '#17100d']); for (let i = 0; i < 6; i++) { const a = rnd(TAU); puff('huile', x, y, rnd(5, 9), .45, { vx: cos(a) * rnd(60, 150), vy: sin(a) * rnd(60, 150), vz: 60, z: 8, a: .9, hi: 1 }); } Son.joue('plouf'); }
  else if (b.k === 'aci') {
    for (const e of S.ens) if (hypot(e.x - x, e.y - y) < b.ray + e.r) { ronge(e, b.ac); e.acD = b.d * .3; blesse(e, b.d, 'aci'); }
    for (let i = 0; i < 9; i++) { const a = rnd(TAU), v = rnd(b.ray * 2); puff('acide', x, y, rnd(6, 13), rnd(.35, .7), { vx: cos(a) * v, vy: sin(a) * v, vz: 40, gr: 14, a: .85, hi: 1 }); }
    if (b.sol) nappe(x, y, b.ray * .8, 4, 'a').ac = b.ac; Son.joue('plouf');
  } else { S.nuages.push({ x, y, R: b.ray, r: b.ray * .6, t: b.tt, d: b.d, suit: b.suit, or: 0, a: rnd(TAU), ec: 0, vx: cos(b.dir) * b.ve * .9, vy: sin(b.dir) * b.ve * .9 }); if (S.nuages.length > 14) S.nuages.shift(); Son.joue('gaz'); }
}

// --- états des ennemis ---
function ronge(e, k) { e.acK = e.acide > 0 ? max(k, e.acK) : k; e.acide = 4; }
function gele(e, g, nova) {
  if (e.mort || e.glace > 0) return; e.gel = (e.gel || 0) + g / (e.lourd ? 5 : e.masse > 3 ? 2.5 : 1) / (e.gelR || 1); e.lent = max(e.lent || 0, .25);
  if (e.gel < 1) return; e.gel = 0; e.gelR = (e.gelR || 1) * 1.25; e.glace = 2.4; e.ch = e.pre = 0; Son.joue('gel');
  for (let i = 0; i < 6; i++) puff('givre', e.x + rnd(-e.r, e.r), e.y + rnd(-e.r, e.r), rnd(6, 11), .6, { vz: 25, gr: 12, a: .8, hi: 1 });
  if (nova) { S.ring.push({ x: e.x, y: e.y, r: 10, R: 105, t: 0, m: .35, c: '#bff2ff' }); for (const o of S.ens) if (o !== e && !o.mort && hypot(o.x - e.x, o.y - e.y) < 105) gele(o, .5); }
}
function brise(e) { // gelé + choc : éclate, et les éclats blessent les autres
  e.glace = 0; decouvre('Brise-glace', e.x, e.y); Son.joue('brise');
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + rnd(.4); S.bal.push({ k: 'glacon', x: e.x + cos(a) * e.r, y: e.y + sin(a) * e.r, vx: cos(a) * 430, vy: sin(a) * 430, d: 17, p: 1, r: 7, life: .42, src: 'com', vus: new Set([e]) }); }
  for (let i = 0; i < 7; i++) puff('givre', e.x, e.y, rnd(6, 12), .5, { vx: rnd(-160, 160), vy: rnd(-160, 160), gr: 16, a: .8, hi: 1 });
  blesse(e, 35 + e.max * (e.lourd ? .03 : .3), 'com');
}
function etats(e, dt) { // renvoie vrai si l'ennemi en meurt
  if (e.acide > 0) { e.acide -= dt; if (e.acD) { blesse(e, e.acD * dt, 'aci', { tic: 2 }); if (e.mort) return true; } if (Math.random() < dt * 5) puff('acide', e.x + rnd(-e.r, e.r) * .6, e.y + rnd(-e.r, e.r) * .6, 4, .5, { z: 14, vz: 26, gr: 6, a: .7, hi: 1 }); }
  if (e.gel > 0) e.gel = max(0, e.gel - .25 * dt); if (e.glace > 0) e.glace -= dt; if (e.pet > 0) e.pet -= dt;
  if (e.fuit > 0) { e.fuit -= dt; e.pet = max(e.pet || 0, .6); e.fD = (e.fD || 0) + e.v * dt; if (e.fD > 32) { e.fD = 0; const q = e.r + 24; nappe(e.x - cos(e.a) * q, e.y - sin(e.a) * q, 21 * e.fuitK, 4.5); } }
  if (e.poi > 0) { e.poi -= dt; blesse(e, e.poiD * dt, 'gaz', { tic: 2 }); if (e.mort) return true; if (Math.random() < dt * 5) puff('gaz', e.x, e.y, 5, .6, { z: 16, vz: 30, gr: 8, a: .6, hi: 1 }); }
  if (e.feu > 0) {
    e.feu -= dt; blesse(e, e.feuD * dt * (e.pet > 0 ? 2 : 1), 'fla', { tic: 2 }); if (e.mort) return true; if (Math.random() < dt * 14) puff('feu', e.x + rnd(-8, 8), e.y + rnd(-8, 8), rnd(4, 8), .3, { vz: 40, z: 10, a: .9, hi: 1 });
    if (e.pet > 0 && !(e.sauteT > S.rt)) { e.chauf = (e.chauf || 0) + dt; if (e.chauf > .8) { e.chauf = 0; e.pet = 0; e.sauteT = S.rt + 3; saute(e); if (e.mort) return true; } }
  } else e.chauf = 0;
  return false;
}
function saute(e) { // couvert de pétrole et en feu : explose et enflamme les voisins, un peu plus tard pour que la chaîne se voie
  const { x, y } = e; decouvre('Réaction en chaîne', x, y);
  plusTard(e.mort ? .1 : 0, () => { boum(x, y, 70); zone(x, y, 104, 55, 'com', { feu: 6 }); S.pools.push({ x, y, r: 26, t: 1.6, d: 14, src: 'com' }); });
}

// --- électricité ---
function electrise(x, y, r, nuagesAussi = true) {
  const file = []; for (const n of S.nappes) if (n.k === 'p' && !(n.el > 0) && !(n.gl > 0) && hypot(n.x - x, n.y - y) < n.r + r) { n.el = 4.5; file.push(n); }
  if (file.length) decouvre('Flaque électrique', x, y);
  for (const f of file) for (const n of S.nappes) if (n.k === 'p' && !(n.el > 0) && !(n.gl > 0) && hypot(n.x - f.x, n.y - f.y) < n.r + f.r) { n.el = 4.5; file.push(n); }
  for (const n of file) n.t = max(n.t, 4.6);
  if (nuagesAussi) for (const n of S.nuages) if (!(n.or > 0) && hypot(n.x - x, n.y - y) < n.r + r) { n.or = 5; n.t = max(n.t, 5); decouvre('Nuage d’orage', n.x, n.y); }
}
const filetsDrones = s => { const l = [], d = s.dr; if (!S.eff.volt || !d || d.length < 2 || s.ko > 0) return l; for (let i = 0; i < d.length; i++) { const a = d[i], b = d[(i + 1) % d.length]; if (d.length === 2 && i) break; if (hypot(a.x - b.x, a.y - b.y) < 360) l.push([a, b]); } return l; };
function clotures() { // Tesla + drones : un arc relie chaque drone au suivant et grille ce qui le traverse
  for (const s of S.rem) if (s.id === 'dro') for (const [a, b] of filetsDrones(s)) {
    const dx = b.x - a.x, dy = b.y - a.y, L2 = dx * dx + dy * dy || 1; electrise((a.x + b.x) / 2, (a.y + b.y) / 2, 14);
    for (const e of S.ens) if (!e.mort) { const t = clamp(((e.x - a.x) * dx + (e.y - a.y) * dy) / L2, 0, 1); if (hypot(a.x + dx * t - e.x, a.y + dy * t - e.y) > e.r + 9) continue; decouvre('Clôture électrique', e.x, e.y); blesse(e, 3 + 1.3 * S.eff.volt, 'com', { tic: 2 }); etincelles(e.x, e.y, 1); if (!e.lourd && !((e.grille || 0) > S.rt)) { e.grille = S.rt + .9; e.stun = max(e.stun || 0, .3); } }
  }
}
function mineVolt(n) { // Tesla + mines : souffle plus large, puis décharge sur les survivants
  decouvre('Mine survoltée', n.x, n.y); electrise(n.x, n.y, n.z); let k = 0;
  for (const e of S.ens) if (!e.mort && k < 6 && hypot(e.x - n.x, e.y - n.y) < n.z * 2.3) { k++; S.arcs.push({ pts: [{ x: n.x, y: n.y }, { x: e.x, y: e.y - 8 }], t: .2 }); if (!e.lourd) e.stun = max(e.stun || 0, 1); blesse(e, 16 + 5 * S.eff.volt, 'com'); } Son.joue('tesla');
}
function glisse(e, dt) { // sur la patinoire : plus de direction, l'engin part en toupie
  e.glis -= dt; e.x += (e.gx + e.kx) * dt; e.y += (e.gy + e.ky) * dt; e.kx *= 1 - min(1, 3 * dt); e.ky *= 1 - min(1, 3 * dt); e.a += e.gs * dt; e.v = hypot(e.gx, e.gy);
  for (const o of autour(e.x, e.y)) if (o !== e && !o.mort && !o.acc && !((e.carambole || 0) > S.rt) && hypot(o.x - e.x, o.y - e.y) < o.r + e.r + 2) { e.carambole = S.rt + .5; const v = clamp(e.v / 160, .4, 1.6); etincelles((o.x + e.x) / 2, (o.y + e.y) / 2, 4); blesse(o, 16 * v, 'com', { choc: 1, kx: e.gx * .6, ky: e.gy * .6 }); blesse(e, 12 * v, 'com', { choc: 1 }); break; }
  for (const o of objets(e.x, e.y, e.r)) if (o.r && hypot(o.x - e.x, o.y - e.y) < o.r + e.r * .8) { if (o.bar) { baril(o); continue; } const q = hypot(e.x - o.x, e.y - o.y) || 1; e.x += (e.x - o.x) / q * 5; e.y += (e.y - o.y) / q * 5; e.gx *= -.4; e.gy *= -.4; blesse(e, 14, 'com', { choc: 1 }); break; }
}
function conduit(e) { // Tesla sur un véhicule couvert de pétrole : la décharge saute aux autres véhicules souillés
  let n = 0; for (const o of S.ens) if (o !== e && !o.mort && o.pet > 0 && n < 5 && hypot(o.x - e.x, o.y - e.y) < 170) { n++; S.arcs.push({ pts: [{ x: e.x, y: e.y - 8 }, { x: o.x, y: o.y - 8 }], t: .14 }); if (!o.lourd) o.stun = max(o.stun || 0, .5); blesse(o, 16, 'com'); }
}
function cage(s, e) { // bouclier + Tesla : qui touche la bulle prend une décharge
  decouvre('Bulle électrique', e.x, e.y); const pts = [{ x: s.x, y: s.y - 14 }], vus = new Set(); let q = e;
  for (let i = 0; i < 3 && q; i++) { vus.add(q); pts.push({ x: q.x, y: q.y - 8 }); if (!q.lourd) q.stun = .9; blesse(q, 30, 'com'); q = cible(q.x, q.y, 150, o => !vus.has(o)); }
  S.arcs.push({ pts, t: .18 }); Son.joue('tesla');
}

// --- évolution des flaques et des nuages ---
function elements(dt) {
  for (const d of S.diff) if ((d.t -= dt) <= 0) { d.ok = 1; d.f(); } S.diff = S.diff.filter(d => !d.ok);
  for (const b of S.lobs) { b.t += dt; const reste = b.m - b.t; if (b.e && !b.e.mort && reste > .08) { const p = devance(b.e, reste + b.av), k = min(1, 9 * dt); b.x1 += (p.x + b.ex - b.x1) * k; b.y1 += (p.y + b.ey - b.y1) * k; } const f = min(1, b.t / b.m); b.x = lerp(b.x0, b.x1, f); b.y = lerp(b.y0, b.y1, f); b.z = 20 * (1 - f) + 4 * f * (1 - f) * b.h; if (f >= 1) atterrit(b); } S.lobs = S.lobs.filter(b => b.t < b.m);
  for (const f of S.filets) { f.t -= dt; if (f.feu > 0) f.feu -= dt; } S.filets = S.filets.filter(f => f.t > 0);
  for (const n of S.nappes) { n.t -= dt; n.el -= dt; if (n.gl > 0 && (n.gl -= dt) <= 0) n.fr = 0; n.r += (n.R - n.r) * min(1, 7 * dt); }
  for (const n of S.nuages) {
    n.t -= dt; n.or -= dt; n.a += dt * .25; n.r += (n.R - n.r) * min(1, 3 * dt); n.x += (n.vx + VENT.x * .35) * dt; n.y += (n.vy + VENT.y * .35) * dt; n.vx *= 1 - .45 * dt; n.vy *= 1 - .45 * dt;
    if (n.suit) { const e = cible(n.x, n.y, 420); if (e) { const q = hypot(e.x - n.x, e.y - n.y) || 1; n.x += (e.x - n.x) / q * 95 * dt; n.y += (e.y - n.y) / q * 95 * dt; } }
    if (n.or > 0 && (n.ec -= dt) <= 0) {
      n.ec = rnd(.2, .42); const l = S.ens.filter(e => !e.mort && hypot(e.x - n.x, e.y - n.y) < n.r + 45), e = l.length ? pickOf(l) : null, X = e ? e.x : n.x + rnd(-n.r, n.r), Y = e ? e.y : n.y + rnd(-n.r, n.r) * .8;
      S.arcs.push({ pts: [{ x: n.x + rnd(-30, 30), y: n.y - 95 }, { x: X, y: Y - 6 }], t: .14 }); if (e) blesse(e, 24, 'com'); electrise(X, Y, 8, false); Son.joue('tesla');
    }
  }
  if ((S.elT -= dt) <= 0) {
    S.elT = .12; clotures();
    // flammes des armes en ce moment : rien d'autre n'allume le pétrole
    const feux = []; for (const b of S.bal) if (b.k === 'fla' || b.k === 'lame' && b.feu) feux.push({ x: b.x, y: b.y, r: 12 }); for (const p of S.pools) if (p.arme) feux.push(p); for (const s of S.rem) if (s.chaud > 0) feux.push({ x: s.x, y: s.y, r: s.st.r * .8 });
    const meche = [...feux, ...S.filets.filter(f => f.feu > 0).map(f => ({ x: f.x, y: f.y, r: 12 }))]; // une traînée allumée brûle de proche en proche
    const froids = S.bal.filter(b => b.k === 'azo');
    const touche = n => feux.some(f => hypot(f.x - n.x, f.y - n.y) < n.r * .85 + f.r);
    for (const f of S.filets) if (!(f.feu > 0) && meche.some(q => hypot(q.x - f.x, q.y - f.y) < q.r + 13)) { f.feu = .7; f.t = .7; decouvre('Traînée de poudre', f.x, f.y); for (const k of [-1, 1]) puff('feu', f.x - sin(f.a) * f.e * k, f.y + cos(f.a) * f.e * k, rnd(6, 10), .6, { vz: 34, gr: 5, a: .95 }); }
    for (const e of S.ens) if (e.pet > 0 && !(e.feu > 0) && !e.mort && feux.some(q => hypot(q.x - e.x, q.y - e.y) < q.r + e.r)) { e.feu = 2.2; e.feuD = 6; } // engin souillé : s'enflamme au moindre contact
    // flaques touchées par une flamme, plus celles qui se chevauchent avec elles : à l'écran, c'est une seule flaque
    const prises = feux.length ? S.nappes.filter(n => n.k === 'p' && !(n.gl > 0) && touche(n)) : []; for (const f of prises) f.pris = 1;
    for (const f of prises) for (const n of S.nappes) if (n.k === 'p' && !(n.gl > 0) && !n.pris && hypot(n.x - f.x, n.y - f.y) < (n.r + f.r) * .85) { n.pris = 1; prises.push(n); }
    for (const n of S.nappes) {
      if (n.k === 'p' && !(n.gl > 0) && froids.length && froids.some(b => hypot(b.x - n.x, b.y - n.y) < n.r + 10)) { n.fr = (n.fr || 0) + .17; if (n.fr >= 1) { n.gl = 9; n.t = max(n.t, 9.5); n.el = 0; decouvre('Patinoire', n.x, n.y); Son.joue('gel'); for (let i = 0; i < 7; i++) puff('givre', n.x + rnd(-n.r, n.r) * .7, n.y + rnd(-n.r, n.r) * .7, rnd(7, 13), .6, { vz: 20, gr: 12, a: .7 }); } }
      if (n.gl > 0) {
        if (touche(n)) { n.gl = 0; n.fr = -.5; for (let i = 0; i < 5; i++) puff('givre', n.x + rnd(-n.r, n.r) * .6, n.y + rnd(-n.r, n.r) * .6, 10, .8, { vz: 45, gr: 18, a: .5, hi: 1 }); continue; } // fondue : elle brûlera au prochain contact
        for (const e of S.ens) if (!e.mort && !e.lourd && !e.acc && !e.har && !e.fige && hypot(e.x - n.x, e.y - n.y) < n.r + e.r * .3) { if (!(e.glis > 0)) { const v = clamp(e.v, 90, 260) * 1.1, a = e.a + rnd(-.5, .5); e.gx = cos(a) * v; e.gy = sin(a) * v; e.gs = rnd(5, 9) * (Math.random() < .5 ? -1 : 1); e.ch = e.pre = 0; } e.glis = .55; }
        continue;
      }
      if (n.pris) {
        n.t = 0;
        if (n.el > 0) { decouvre('Court-circuit', n.x, n.y); boum(n.x, n.y, n.r * 1.4); zone(n.x, n.y, n.r * 1.6 + 14, 40 + n.r * .5, 'com', { feu: 6 }); S.pools.push({ x: n.x, y: n.y, r: n.r * .8, t: 1, d: 12, src: 'com' }); }
        else { S.pools.push({ x: n.x, y: n.y, r: n.r, t: 3.4, d: 36, src: 'com' }); decouvre('Mer de flammes', n.x, n.y); if (S.tuto) S.tuto.feu = 1; }
        continue;
      }
      for (const e of S.ens) if (!e.mort && hypot(e.x - n.x, e.y - n.y) < n.r + e.r * .4) {
        if (n.k === 'a') { ronge(e, n.ac || .3); blesse(e, 1.8, 'aci', { tic: 2 }); continue; }
        e.pet = max(e.pet || 0, 4); e.lent = max(e.lent || 0, 1.1);
        if (n.el > 0) { blesse(e, 6, 'com', { tic: 2 }); if (!e.lourd && !((e.coupe || 0) > S.rt)) { e.coupe = S.rt + rnd(.9, 1.3); e.stun = max(e.stun || 0, .65); e.v *= .3; etincelles(e.x, e.y, 4); } }
      }
    }
    for (const n of S.nuages) {
      if (n.t > 0 && touche(n)) {
        n.t = 0; decouvre('Coup de grisou', n.x, n.y); boum(n.x, n.y, n.r * 1.15); zone(n.x, n.y, n.r * 1.3, 48 + n.d * 1.5, 'com', { feu: 6 }); S.pools.push({ x: n.x, y: n.y, r: n.r * .6, t: .8, d: 12, src: 'com' }); continue;
      }
      for (const e of S.ens) if (!e.mort && hypot(e.x - n.x, e.y - n.y) < n.r + e.r * .4) { e.poiD = e.poi > 0 ? max(n.d, e.poiD) : n.d; e.poi = 4; }
    }
  }
  S.nappes = S.nappes.filter(n => n.t > 0); S.nuages = S.nuages.filter(n => n.t > 0);
}

// --- harpon : l'ennemi accroché est traîné au bout du câble ---
function lache(e) { const s = e.har; e.har = null; e.cd = .6; e.kx = e.hx || 0; e.ky = e.hy || 0; if (s?.st?.fin && !e.mort) { const { x, y } = e; plusTard(0, () => { boum(x, y, 72); zone(x, y, 88, s.st.fin, 'har'); }); } }
function traine(e, dt) {
  const s = e.har, L = s.st; e.hT -= dt; if (e.hT <= 0 || s.ko > 0 || S.cab.mort) { lache(e); return; }
  e.hl = max(84, e.hl - 480 * dt); e.x += e.hx * dt; e.y += e.hy * dt; e.hx *= 1 - .9 * dt; e.hy *= 1 - .9 * dt;
  const dx = e.x - s.x, dy = e.y - s.y, q = hypot(dx, dy) || 1;
  if (q > e.hl) { const k = (q - e.hl) / q, ox = dx * k, oy = dy * k; e.x -= ox; e.y -= oy; e.hx -= ox / max(dt, .004) * .55; e.hy -= oy / max(dt, .004) * .55; }
  const v = hypot(e.hx, e.hy); if (v > 620) { e.hx *= 620 / v; e.hy *= 620 / v; }
  e.a += (e.cote || 1) * v * .012 * dt; e.v = v; if (Math.random() < dt * 24) poussiere(e.x, e.y, atan2(e.hy, e.hx), 1.2);
  for (const o of S.ens) if (o !== e && !o.mort && !o.har && !((o.boulet || 0) > S.rt) && hypot(o.x - e.x, o.y - e.y) < o.r + e.r + 4) {
    o.boulet = S.rt + .45; const w = hypot(o.x - e.x, o.y - e.y) || 1; etincelles((o.x + e.x) / 2, (o.y + e.y) / 2, 6); secoue(3);
    blesse(o, L.choc * clamp(v / 190, .6, 1.8), 'har', { choc: 1, kx: (o.x - e.x) / w * 340, ky: (o.y - e.y) / w * 340 }); blesse(e, L.choc * .3, 'har', { choc: 1 }); if (e.mort) return;
  }
  for (const o of objets(e.x, e.y, e.r)) if (o.bar && hypot(o.x - e.x, o.y - e.y) < o.r + e.r) baril(o);
}

// --- tir des nouvelles remorques ---
const devance = (e, T) => ({ x: e.x + cos(e.a) * (e.v || 0) * T, y: e.y + sin(e.a) * (e.v || 0) * T });
function armeElement(s, L, R, dt) {
  if (s.id === 'bar' || s.id === 'aci' || s.id === 'gaz') {
    const e = cible(s.x, s.y, R); if (!e) return; s.ta = turnTo(s.ta, atan2(e.y - s.y, e.x - s.x), 7 * dt); if (s.cd > 0) return; s.cd = L.cd;
    for (let i = 0; i < L.n; i++) { const o = i ? cible(s.x, s.y, R, q => q !== e && Math.random() < .5) || e : e, av = .05, p = devance(o, .3 + dist(s, o) / 1100 + av), w = i ? 60 : 10, ex = rnd(-w, w), ey = rnd(-w, w); lob(s, p.x + ex, p.y + ey, { k: s.id, e: o, ex, ey, av, dir: o.a, ve: o.v || 0, d: L.d, ray: L.z, tt: L.tt, ac: L.ac, sol: L.sol, suit: L.suit }); }
    puff('fum', s.x + cos(s.ta) * 22, s.y + sin(s.ta) * 22, 6, .4, { z: 22, gr: 16, hi: 1 }); Son.joue('lance');
  } else if (s.id === 'azo') {
    const e = cible(s.x, s.y, R, q => !(q.glace > 0)) || cible(s.x, s.y, R); if (!e) return; s.ta = turnTo(s.ta, atan2(e.y - s.y, e.x - s.x), 7 * dt);
    while (s.cd <= 0) { s.cd += L.cd; if (S.bal.length > 500) continue; const b = s.ta + rnd(-.15, .15), v = rnd(310, 380); balle({ k: 'azo', x: s.x + cos(b) * 24, y: s.y + sin(b) * 24, vx: cos(b) * v, vy: sin(b) * v, d: L.d, p: 99, r: 13, life: R / 350, max: R / 350, gel: L.gel, nova: L.nova, src: 'azo', v: floor(rnd(4)) }); }
  } else if (s.id === 'har') {
    const libre = S.ens.filter(e => e.har === s).length < L.n, bon = e => !e.har && !e.lourd && (L.gros || e.masse < 3), e = cible(s.x, s.y, R, bon) || cible(s.x, s.y, R, q => !q.har); if (!e) return;
    s.ta = turnTo(s.ta, atan2(e.y - s.y, e.x - s.x), 8 * dt); if (s.cd > 0 || !libre) return; s.cd = L.cd; Son.joue('lance');
    if (!bon(e)) { S.cables.push({ s, e, t: .2 }); blesse(e, L.d * 2.5, 'har', { choc: 1 }); return; }
    blesse(e, L.d, 'har', { choc: 1 }); if (e.mort) return; e.har = s; e.hT = L.dur; e.hl = max(84, dist(s, e)); e.hx = cos(e.a) * e.v * .5; e.hy = sin(e.a) * e.v * .5; e.ch = e.pre = 0;
  } else if (s.id === 'dro') {
    s.dr ||= []; while (s.dr.length < L.n) s.dr.push({ x: s.x, y: s.y, a: 0, cd: rnd(.5), ph: rnd(TAU), i: s.dr.length });
    for (const d of s.dr) {
      const e = cible(d.x, d.y, 210 * S.m.range, q => hypot(q.x - s.x, q.y - s.y) < R) || cible(s.x, s.y, R); d.ph += 2.2 * dt; d.cd -= dt * S.m.rate; const o = e || s, w = e ? 72 + e.r : 46, a = d.ph + d.i * TAU / L.n;
      const tx = o.x + cos(a) * w, ty = o.y + sin(a) * w, q = hypot(tx - d.x, ty - d.y) || 1, v = min(q * 5, 520); d.x += (tx - d.x) / q * v * dt; d.y += (ty - d.y) / q * v * dt; d.a = turnTo(d.a, e ? atan2(e.y - d.y, e.x - d.x) : s.a, 9 * dt);
      if (e && d.cd <= 0 && dist(d, e) < 200) { d.cd = L.cd * rnd(.9, 1.1); const b = vise(d, e, 560) + rnd(-.05, .05); balle({ x: d.x + cos(b) * 8, y: d.y + sin(b) * 8, vx: cos(b) * 560, vy: sin(b) * 560, d: L.d, r: 7, life: .42, src: 'dro' }); Son.joue('tir', .35); }
      if (L.rec) for (const g of S.gems) if (g.k === 'xp' && !g.tire && hypot(g.x - d.x, g.y - d.y) < 75) g.tire = 1;
    }
  }
}
