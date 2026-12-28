// Mode aventure : une carte fixe, des routes qui se séparent, un petit scénario à chaque étape, et une ville à atteindre.
// S.av : fait = étapes terminées ou fuies, cur = scénario en cours, der = dernière étape, porte = ville ouverte
const LIEUX = {
  puits: { nom: 'Dernier Puits', x: 0, y: 0, vers: ['bus', 'raff'] },
  bus: { nom: 'Le bus en panne', x: 5000, y: -1900, vers: ['village', 'peage'], info: 'Défendre des réfugiés', gain: 'Caisse' },
  raff: { nom: 'La raffinerie', x: 5000, y: 2100, vers: ['peage', 'course'], info: 'Tout faire sauter', gain: 'Caisse' },
  village: { nom: 'Le village mort', x: 10200, y: -3300, vers: ['marche'], info: 'Zombies', gain: 'Caisse et soin' },
  peage: { nom: 'Le péage', x: 10000, y: 100, vers: ['marche', 'taniere'], info: 'Payer ou se battre', gain: 'Selon ton choix' },
  course: { nom: 'Le col du vent', x: 10200, y: 3400, vers: ['taniere'], info: 'Course contre la tempête', gain: 'Caisse' },
  marche: { nom: 'Le marchand', x: 15200, y: -2100, vers: ['ville'], info: 'Repos', gain: 'Un service au choix' },
  taniere: { nom: 'La tanière', x: 15200, y: 2000, vers: ['ville'], info: 'Deux Porte-crânes', gain: 'Deux caisses' },
  ville: { nom: 'Port-Sel', x: 21000, y: 0, vers: [], info: 'Le Léviathan garde la porte' }
};
// --- routes : courbes fixes entre les lieux ---
const ROUTES = Object.entries(LIEUX).flatMap(([a, A]) => A.vers.map((b, k) => { const B = LIEUX[b], pts = [], L = hypot(B.x - A.x, B.y - A.y), n = Math.round(L / 70), s = (hash2(A.x, B.y) & 1 ? 1 : -1) * 170; for (let i = 0; i <= n; i++) { const f = i / n, u = f * f * (3 - 2 * f), w = sin(f * PI); pts.push({ x: lerp(A.x, B.x, f), y: lerp(A.y, B.y, u) + sin(f * TAU * 2) * s * w }); } return { a, b, pts, L }; }));
const BANDES = new Map(); for (const r of ROUTES) r.pts.forEach((p, i) => { const k = floor(p.x / 400); if (!BANDES.has(k)) BANDES.set(k, []); BANDES.get(k).push({ p, q: r.pts[i + 1] || p, r }); });
function distRoute(x, y, m = 4) { let d = 1e9, best = null; const k = floor(x / 400); for (let i = k - m; i <= k + m; i++) for (const s of BANDES.get(i) || []) { const q = hypot(s.p.x - x, s.p.y - y); if (q < d) { d = q; best = s; } } return [d, best]; }

// --- décor fixe des lieux ---
const DECOR = []; {
  const pose = (l, id, dx, dy, o) => DECOR.push({ id, x: LIEUX[l].x + dx, y: LIEUX[l].y + dy, a: 0, r: 0, dur: 2, ...o }), r = seeded(5);
  pose('bus', 'bus', 0, 130, { a: .2, r: 34, dur: 2 }); for (const [x, y] of [[-90, 210], [70, 230], [10, 270]]) pose('bus', 'tente', x, y, { r: 20, a: r() * 6 });
  for (const [x, y] of [[-330, -260], [310, -300], [0, 420]]) pose('raff', 'derrick', x, y, { r: 30 }); for (let i = 0; i < 12; i++) pose('raff', 'baril', -260 + r() * 520, -230 + r() * 520, { r: 11, bar: 1, hp: 8 });
  for (const [x, y, a] of [[-360, -210, 0], [-150, -260, .1], [90, -240, -.1], [320, -220, 0], [-330, 230, .1], [-90, 270, 0], [150, 240, -.1], [380, 260, 0]]) pose('village', 'maison', x, y, { r: 42, a, v: r() < .5 ? 'a' : 'b' });
  for (const k of [-1, 1]) for (let i = 0; i < 5; i++) pose('peage', 'mur', 0, k * (150 + i * 62), { r: 30, a: PI / 2 });
  for (const [x, y] of [[-140, 170], [20, 210], [170, 170]]) pose('marche', 'tente', x, y, { r: 24, a: r() * 6 }); pose('marche', 'bus', 60, -190, { r: 34, a: 2.9 });
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + .3; pose('taniere', 'epave', cos(a) * 430, sin(a) * 430, { a: a + 1.5, r: 22, dur: 1 }); }
  for (let i = -17; i <= 17; i++) if (abs(i) > 1) pose('ville', abs(i) === 2 || i % 6 === 0 ? 'tour' : 'mur', 0, i * 60, { r: 31, a: PI / 2 });
  for (let i = 0; i < 30; i++) { const y = -880 + (i % 10) * 195 + r() * 40, x = 190 + floor(i / 10) * 210; if (abs(y) > 120) pose('ville', 'maison', x, y, { r: 42, a: (r() - .5) * .3, v: r() < .5 ? 'a' : 'b' }); }
}
function tuileAv(i, j) { // semis du désert, loin des routes et des lieux, plus le décor fixe
  const r = seeded(hash2(i, j) + 77), o = [], n = floor(r() * 3.4) + 1;
  for (let q = 0; q < n; q++) {
    const x = (i + r()) * TU_, y = (j + r()) * TU_, u = r(), a = r() * TAU, v = floor(r() * 9), m = 2 + floor(r() * 3), d = distRoute(x, y, 1)[0]; if (d < 150 || Object.values(LIEUX).some(l => hypot(l.x - x, l.y - y) < 640) || x > 20700) continue;
    if (u < .38) o.push({ id: 'roc', v, x, y, a: 0, r: [22, 35, 55][v % 3], dur: 2 }); else if (u < .52) for (let b = 0; b < m; b++) o.push({ id: 'baril', x: x + b * 24, y: y + (b % 2) * 24, a, r: 11, bar: 1, hp: 8 });
    else if (u < .68) o.push({ id: 'arbre', x, y, a, r: 0 }); else if (u < .8) o.push({ id: 'os', x, y, a, r: 0 }); else if (u < .93) o.push({ id: 'epave', x, y, a, r: 22, dur: 1 });
  }
  for (const d of DECOR) if (floor(d.x / TU_) === i && floor(d.y / TU_) === j) o.push(S.av.objets.get(d) || (S.av.objets.set(d, { ...d }), S.av.objets.get(d)));
  if (!S.av.porte) for (const k of [-1, 0, 1]) { const x = LIEUX.ville.x, y = k * 60; if (floor(x / TU_) === i && floor(y / TU_) === j) o.push({ id: 'porte', x, y, a: PI / 2, r: 31, dur: 2 }); }
  return o;
}

// --- scénarios : pose() au début, joue() renvoie 'ok' quand c'est gagné, 'rate' quand c'est perdu ---
const autourDe = (l, d) => { const a = rnd(TAU); return [l.x + cos(a) * d, l.y + sin(a) * d]; };
const caisse = (n = 1) => { for (let i = 0; i < n; i++) S.gems.push({ x: S.cab.x + 60 + i * 30, y: S.cab.y, k: 'caisse', t: 0, tire: 1 }); };
const SCENES = {
  bus: {
    dit: 'Un bus de réfugiés est en panne. Tiens 30 secondes, le temps qu’ils réparent.',
    pose(C, l) { C.t = 30; C.prot = { x: l.x, y: l.y + 130, r: 40, hp: 480, max: 480 }; C.sp = 0; },
    but: C => `Protège le bus : ${Math.ceil(C.t)} s`,
    joue(C, dt, l) {
      C.t -= dt; if ((C.sp -= dt) <= 0 && S.ens.length < 26) { C.sp = 1.35; const [x, y] = autourDe(l, VUE.R + 80), id = pickOf(['moto', 'moto', 'jeep', 'kami']); for (let i = 0; i < (id === 'moto' ? 2 : 1); i++) cree(id, x + i * 34, y, { prot: Math.random() < .5 }); }
      if (C.prot.hp <= 0) { boum(C.prot.x, C.prot.y, 130); return 'rate'; } return C.t <= 0 && 'ok';
    },
    ok: 'Les réfugiés repartent. Ils t’ont laissé leur caisse.', rate: 'Le bus a brûlé. Il ne reste rien à prendre.', gain: () => caisse()
  },
  raff: {
    dit: 'Le clan pompe son pétrole ici. Détruis les trois cuves.',
    pose(C, l) { C.cuves = [[-190, -120], [210, -60], [20, 210]].map(([x, y]) => cree('cuve', l.x + x, l.y + y, { fige: 1, a: 0, masse: 6 })); for (const c of C.cuves) for (let i = 0; i < 4; i++) nappe(c.x + rnd(-110, 110), c.y + rnd(-110, 110), rnd(50, 75), 1e4); C.sp = 1; },
    but: C => `Cuves à détruire : ${C.cuves.filter(c => !c.mort).length}`,
    joue(C, dt, l) { if ((C.sp -= dt) <= 0 && S.ens.length < 17) { C.sp = 2; const [x, y] = autourDe(l, VUE.R + 60); cree(pickOf(['jeep', 'jeep', 'moto', 'mort']), x, y); } return C.cuves.every(c => c.mort) && 'ok'; },
    ok: 'La raffinerie part en fumée.', gain: () => caisse()
  },
  village: {
    dit: 'Plus personne ne répond ici. Enfin, plus personne de vivant.',
    pose(C) { C.reste = 95; C.zk0 = S.av.zk; C.sp = 0; },
    but: C => `Zombies : ${max(0, 80 - S.av.zk + C.zk0)}`,
    joue(C, dt, l) { if ((C.sp -= dt) <= 0 && C.reste > 0) { C.sp = .8; const [x, y] = autourDe(l, VUE.R + 40), n = min(C.reste, 8); C.reste -= n; for (let i = 0; i < n; i++) creeZ(Math.random() < .06 ? 'gonfle' : Math.random() < .2 ? 'coureur' : 'marcheur', x + rnd(-70, 70), y + rnd(-70, 70)); } return S.av.zk - C.zk0 >= 80 && 'ok'; },
    ok: 'Le village dort pour de bon.', gain: () => { caisse(); S.cab.hp = min(S.cab.max, S.cab.hp + 40); }
  },
  peage: {
    pose(C) {
      const paye = S.rem.length > 1, r = S.rem[S.rem.length - 1];
      S.evt = { titre: 'Le péage', sous: 'Un clan barre la route. Leur chef te toise : « Rien ne passe gratis. »', cartes: [
        paye ? { rar: 0, mod: r.id, lv: r.lv, tag: 'Payer', nom: 'Donner la dernière remorque', tx: `Tu perds ta remorque ${REM[r.id].nom} (niveau ${r.lv}), et ils te soignent entièrement.`, f: () => { S.rem.pop(); bilan(); S.cab.hp = S.cab.max; C.fin = 'paye'; } } : { rar: 0, mod: 'bidon', tag: 'Payer', nom: 'Vider le réservoir', tx: 'Tu perds 30 % de tes PV, mais tu passes sans te battre.', f: () => { S.cab.hp = max(10, S.cab.hp * .7); C.fin = 'paye'; } },
        { rar: 1, mod: 'elite', tag: 'Se battre', nom: 'Forcer le barrage', tx: 'Leur chef est un Porte-crânes, avec son escorte. Le vaincre donne une caisse.', f: () => { C.chef = cree('elite', C.l.x + 420, C.l.y); for (let i = 0; i < 5; i++) cree('jeep', C.l.x + 380, C.l.y - 160 + i * 80); Son.joue('klaxon'); } },
        { rar: 2, mod: 'kami', tag: 'Bluffer', nom: 'Foncer au milieu', tx: 'Une chance sur deux : ils s’écartent et tu gagnes une caisse, ou toute la meute te tombe dessus.', f: () => { if (Math.random() < .5) C.fin = 'bluff'; else { banniere('Ils ne t’ont pas cru', ''); C.meute = []; for (let i = 0; i < 16; i++) { const [x, y] = autourDe(S.cab, VUE.R + 50); C.meute.push(cree(i % 4 ? 'moto' : 'kami', x, y)); } } } }] };
    },
    but: C => C.chef ? 'Abats le chef du péage' : C.meute ? `Repousse la meute : ${C.meute.filter(e => !e.mort).length}` : 'Le péage',
    joue(C) { return (C.fin || C.chef?.mort || C.meute?.every(e => e.mort)) && 'ok'; },
    ok: 'La voie est libre.', gain: C => { if (C.chef || C.fin === 'bluff') caisse(); }
  },
  course: {
    dit: 'Une tempête te rattrape. Atteins la balise avant elle, garde ta nitro pour la fin.',
    pose(C) { const r = ROUTES.find(r => r.a === 'course'), p = r.pts[min(r.pts.length - 8, 66)], q = r.pts[min(r.pts.length - 7, 67)]; C.t = 29; C.balise = { x: p.x, y: p.y, a: atan2(q.y - p.y, q.x - p.x) }; C.libre = 1; S.tempete = 40; C.sp = 3; },
    but: C => `Balise : ${Math.round(hypot(C.balise.x - S.cab.x, C.balise.y - S.cab.y) / 10)} m, ${Math.ceil(C.t)} s`,
    joue(C, dt) { C.t -= dt; if ((C.sp -= dt) <= 0 && S.ens.length < 12) { C.sp = 2.4; const [x, y] = bord(.9); cree(pickOf(['moto', 'jeep', 'kami']), x, y); } if (hypot(C.balise.x - S.cab.x, C.balise.y - S.cab.y) < 150) return 'ok'; return C.t <= 0 && 'rate'; },
    ok: 'Tu as semé la tempête.', rate: 'La tempête te passe dessus.', gain: () => { S.tempete = 1; caisse(); }, perte: () => { S.tempete = 9; encaisse(S.cab, 35); }
  },
  marche: {
    pose(C) {
      const r = [...S.rem].sort((a, b) => b.lv - a.lv).find(r => r.lv < 5);
      S.evt = { titre: 'Le marchand', sous: 'Il a vu ton camion de loin. « Un seul service, et tu files. »', cartes: [
        { rar: 0, mod: 'i_rep', tag: 'Garage', nom: 'Remise à neuf', tx: 'Cabine et remorques entièrement réparées, et +25 PV maximum.', f: () => { S.cab.max += 25; S.cab.hp = S.cab.max; for (const r of S.rem) { r.hp = r.max; r.ko = 0; } bilan(); C.fin = 1; } },
        r ? { rar: 2, mod: r.id, lv: 5, tag: 'Atelier', nom: REM[r.id].nom + ' au maximum', tx: 'Ta remorque la plus avancée passe directement au niveau 5.', f: () => { r.lv = 5; bilan(); C.fin = 1; } } : { rar: 1, mod: 'caisse', tag: 'Atelier', nom: 'Une caisse', tx: 'Une amélioration au choix.', f: () => { S.coffre++; C.fin = 1; } },
        { rar: 1, mod: 'caisse', tag: 'Marché', nom: 'Deux caisses', tx: 'Deux améliorations à choisir tout de suite.', f: () => { S.coffre += 2; C.fin = 1; } }] };
    }, but: () => 'Le marchand', joue: C => C.fin && 'ok', ok: 'Bonne route, étranger.', gain: () => { }
  },
  taniere: {
    dit: 'Deux Porte-crânes vivent ici, et ils ne dorment jamais.',
    pose(C, l) { C.d = [-1, 1].map(k => cree('elite', l.x + 380, l.y + 240 * k)); Son.joue('klaxon'); C.sp = 3; },
    but: C => `Porte-crânes : ${C.d.filter(e => !e.mort).length}`,
    joue(C, dt, l) { if ((C.sp -= dt) <= 0 && S.ens.length < 12) { C.sp = 3; const [x, y] = autourDe(l, VUE.R + 60); cree('moto', x, y); cree('moto', x + 30, y); } return C.d.every(e => e.mort) && 'ok'; },
    ok: 'La tanière est vide.', gain: () => caisse()
  },
  ville: { dit: 'Il garde la seule porte. Abats-le pour entrer.', pose() { creeBoss(atan2(-S.cab.y, LIEUX.ville.x - S.cab.x - 300)); }, but: () => 'Abats le Léviathan', joue: () => S.av.porte && 'ok', ok: 'Les portes de Port-Sel s’ouvrent. Entre !', gain: () => { } }
};
const cardinal = (de, l) => { const d = l.y - de.y; return abs(d) < 700 ? 'tout droit' : d < 0 ? 'au nord' : 'au sud'; };
function indique(id) { const L = LIEUX[id], v = L.vers.map(k => { const s = cardinal(L, LIEUX[k]); return s[0].toUpperCase() + s.slice(1) + ' : ' + LIEUX[k].nom; }); return v.join('.  '); }

function aventure(dt) { // appelée à chaque pas à la place des vagues normales
  const A = S.av, c = S.cab; if (S.fin || S.mode !== 'jeu') return; A.acc = 0; for (const e of S.ens) if (e.acc && !e.har) A.acc++;
  if (!A.debut) { A.debut = 1; banniere('Cap sur Port-Sel', indique('puits')); }
  if (A.dire && (A.dire.t -= dt) <= 0) { banniere(A.dire.a, A.dire.b); A.dire = null; }
  let C = A.cur;
  if (!C) {
    for (const [id, l] of Object.entries(LIEUX)) if (!A.fait[id] && hypot(l.x - c.x, l.y - c.y) < (id === 'ville' ? 1050 : 430)) { C = A.cur = { id, l }; const s = SCENES[id]; if (s.dit) banniere(l.nom, s.dit); s.pose(C, l); break; }
  } else {
    const s = SCENES[C.id], r = s.joue(C, dt, C.l), loin = !C.libre && C.id !== 'ville' && hypot(C.l.x - c.x, C.l.y - c.y) > 1500;
    if (r || loin) {
      A.fait[C.id] = r || 'fui'; A.der = C.id; A.cur = null; for (const e of S.ens) e.prot = 0;
      if (r === 'ok') { banniere(C.id === 'marche' ? 'Bonne route' : 'Réussi', s.ok); s.gain(C); Son.joue('niveau'); } else if (loin) banniere('Tu as pris la fuite', ''); else { banniere('Raté', s.rate); s.perte?.(); }
      if (C.l.vers.length) A.dire = { t: 3.2, a: C.l.vers.length > 1 ? 'La route se sépare' : LIEUX[C.l.vers[0]].nom, b: C.l.vers.length > 1 ? indique(C.id) : 'Suis la route' };
    }
  }
  // la route elle-même n'est pas sûre
  const prog = clamp(c.x / LIEUX.ville.x, 0, 1); S.spawn -= dt;
  if (!A.cur && !A.porte && S.spawn <= 0 && S.ens.length < 7 + prog * 20) { S.spawn = 1.25 - prog * .6; const w = [['moto', 10], ['jeep', 3 + prog * 7], ['kami', prog > .2 ? 3 : 0], ['brute', prog > .35 ? 1.8 : 0], ['mort', prog > .45 ? 2 : 0]]; let q = rnd(w.reduce((a, b) => a + b[1], 0)); const id = w.find(b => (q -= b[1]) <= 0)[0], [x, y] = bord(.8), n = id === 'moto' ? 1 + floor(rnd(2 + prog * 3)) : 1; for (let i = 0; i < n; i++) cree(id, x + i * 34, y + rnd(-30, 30)); }
  // hors-piste : la tempête te ramène vers la route
  const [d] = distRoute(c.x, c.y, 6); A.hors = d > 1150 && c.x < 20800; if (A.hors) { S.tempete = max(S.tempete, .5); A.th = (A.th || 0) - dt; if (A.th <= 0) { A.th = 1; encaisse(c, 5); texte(c.x, c.y - 70, 'Rejoins la route !', '#ffd84a', 22, 1); } }
  if (A.porte && c.x > LIEUX.ville.x + 130 && abs(c.y) < 700) { S.fin = true; S.finT = 1.6; S.gagne = true; S.lent = .4; banniere('Port-Sel', 'Tu es arrivé'); for (const e of [...S.ens]) if (!e.mort) { e.xp = 0; tue(e); } }
}
function ouvrePorte() { S.av.porte = 1; for (const [, t] of monde) for (const o of t.o) if (o.id === 'porte') { o.mort = 1; debris(o.x, o.y, 14, ['#6e4526', '#8b8680']); boum(o.x, o.y, 60); } }

// points à flécher au bord de l'écran : l'objectif, ou les prochaines étapes possibles
function ciblesAv() { const A = S.av, C = A.cur; if (A.porte) return [{ x: LIEUX.ville.x + 200, y: 0 }]; if (C) return C.balise ? [C.balise] : C.prot ? [C.prot] : C.cuves ? C.cuves.filter(e => !e.mort) : hypot(C.l.x - S.cab.x, C.l.y - S.cab.y) > 700 ? [C.l] : []; const v = LIEUX[A.der].vers.map(k => LIEUX[k]).filter(l => l.x > S.cab.x - 600); return v; }

// --- carte (petite dans le coin, grande avec la touche C) ---
function dessineCarte(cv, grand) {
  const petit = grand && innerWidth < 640; if (grand) { cv.width = petit ? 640 : 1300; cv.height = petit ? 560 : 640; }
  const g = cv.getContext('2d'), W = cv.width, H = cv.height, A = S.av, mx = petit ? 62 : grand ? 125 : 14, ech = (W - mx * 2) / 21000, X = x => mx + x * ech, Y = y => H * .5 + y * ech * (petit ? 2.6 : grand ? 1.45 : 1.15); g.clearRect(0, 0, W, H); g.lineCap = g.lineJoin = 'round';
  const faits = id => id === 'puits' || A.fait[id];
  for (const r of ROUTES) { const vif = r.a === A.der && !A.cur || A.cur?.id === r.b; g.beginPath(); r.pts.forEach((p, i) => i ? g.lineTo(X(p.x), Y(p.y)) : g.moveTo(X(p.x), Y(p.y))); g.strokeStyle = vif ? '#ffd84a' : faits(r.a) && faits(r.b) ? '#f6e4c4' : '#a0653a'; g.lineWidth = (grand ? 5 : 3) * (vif ? 1.3 : 1); g.stroke(); }
  for (const [id, l] of Object.entries(LIEUX)) {
    const x = X(l.x), y = Y(l.y), R = grand ? 13 : 6; g.beginPath(); g.arc(x, y, id === 'ville' ? R * 1.5 : R, 0, TAU); g.fillStyle = A.cur?.id === id ? '#e2321b' : faits(id) ? '#8a6a4c' : id === 'ville' ? '#ffd84a' : '#f6e4c4'; g.fill(); g.lineWidth = grand ? 4 : 2; g.strokeStyle = '#1d0f09'; g.stroke();
    if (grand) { g.textAlign = 'center'; g.fillStyle = '#f6e4c4'; g.font = '900 25px "Saira Condensed","Arial Narrow",sans-serif'; g.fillText(l.nom, x, y - 26); if (l.info && !petit) { g.font = '700 19px "Saira Condensed","Arial Narrow",sans-serif'; g.fillStyle = '#ffd84a'; g.fillText(l.info, x, y + 38); if (l.gain) { g.fillStyle = '#7ff3ea'; g.fillText(l.gain, x, y + 60); } } }
  }
  const x = X(S.cab.x), y = Y(S.cab.y); g.save(); g.translate(x, y); g.rotate(S.cab.a); g.scale(grand ? 1.7 : 1, grand ? 1.7 : 1); g.beginPath(); g.moveTo(11, 0); g.lineTo(-7, -7); g.lineTo(-3, 0); g.lineTo(-7, 7); g.closePath(); g.fillStyle = '#e2321b'; g.strokeStyle = '#fff3da'; g.lineWidth = 2; g.stroke(); g.fill(); g.restore();
}
