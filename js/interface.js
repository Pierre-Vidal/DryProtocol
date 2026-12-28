// Écrans, choix d'améliorations, entrées et boucle principale
const $ = i => document.getElementById(i), voir = (i, v) => { $(i).hidden = !v; };
let record = null; try { record = JSON.parse(localStorage.getItem('convoi-furie')); } catch { }
let banT = 0;
function banniere(t, s) { const b = $('banner'); b.textContent = t; if (s) { const q = document.createElement('small'); q.textContent = s; b.append(q); } b.classList.remove('on'); void b.offsetWidth; b.classList.add('on'); }
function ecran(e) { for (const i of ['menu', 'pick', 'paus', 'end', 'tfin', 'cart', 'codex']) voir(i, i === e); voir('hud', S.mode !== 'menu'); if (e) $('banner').classList.remove('on'); }

try { PHYS = !!localStorage.getItem('convoi-furie-physique'); } catch { }
const ditPhys = () => { $('bphys').textContent = 'Physique : ' + (PHYS ? 'oui' : 'non'); $('bphys').classList.toggle('on', PHYS); }; ditPhys();
let recZ = null; try { recZ = JSON.parse(localStorage.getItem('convoi-furie-zombie')); } catch { }
function menu() { nouvelle('menu'); ecran('menu'); $('best').textContent = [record && `Record : ${fmtTime(record.t)}, ${record.k} épaves${record.b ? ', Léviathan abattu' : ''}`, recA && `Aventure : Port-Sel en ${fmtTime(recA.t)}`, recZ && `Zombies : vague ${recZ.v}, ${recZ.k} abattus`].filter(Boolean).join('. '); }
// --- tutoriel : proposé d'office à la première partie ---
let vuTuto = false; try { vuTuto = !!localStorage.getItem('convoi-furie-tuto'); } catch { }
function tutoVu() { vuTuto = true; try { localStorage.setItem('convoi-furie-tuto', '1'); } catch { } }
function lanceTuto() {
  Son.init(); nouvelle('jeu'); hudConvoi = ''; tutoT = ''; IN.clic = 0; S.tuto = { i: 0, cib: [], bornes: [], buts: [], portes: [] }; S.m.loopL = 1.35; monde.clear();
  document.activeElement?.blur(); ecran(null); etapeTuto(0);
}
function lance(versBoss) {
  Son.init(); nouvelle('jeu'); hudConvoi = ''; voir('tuto', false);
  if (versBoss) { S.t = TBOSS - 6; S.ev = EVTS.length - 1; S.lvl = 12; S.attente = 11; S.m.dmg = 1.15; S.cab.hp = S.cab.max = 160; S.direct = 1; }
  S.depart = true; IN.clic = 0; ouvreChoix();
}
let modeZ = false; // sert à « Repartir »
function lanceZ() { lance(false); modeZ = true; modeA = false; S.zomb = { n: 0, reste: 0, total: 0, maxi: 0, gros: 0, tg: 0, pause: 1.5, acc: 0 }; }
let recA = null, modeA = false; try { recA = JSON.parse(localStorage.getItem('convoi-furie-aventure')); } catch { }
function lanceA() { lance(false); modeA = true; modeZ = false; S.av = { fait: { puits: 'ok' }, der: 'puits', cur: null, zk: 0, acc: 0, porte: 0, objets: new Map() }; monde.clear(); S.cab.a = 0; S.cab.y = 0; S.path = []; for (let i = 420; i > 0; i--) S.path.push({ x: -i * PAS, y: 0 }); montreCarte(); }
function montreCarte() { if (!S.av || S.fin || S.mode === 'fin') return; S.mode = 'carte'; ecran('cart'); $('cgo').textContent = S.depart ? 'Choisir ma première remorque' : 'Reprendre la route'; dessineCarte($('gcarte'), 1); document.fonts?.load('900 25px "Saira Condensed"').then(() => S.mode === 'carte' && dessineCarte($('gcarte'), 1)).catch(() => { }); }
function fermeCarte() { if (S.mode !== 'carte') return; if (S.depart) { ouvreChoix(); return; } S.mode = 'jeu'; IN.clic = IN.n = 0; document.activeElement?.blur(); ecran(null); }
function lanceN() { modeA = false;  modeZ = false; lance(false); }

// --- choix d'améliorations ---
let cartes = [], picT = 0;
function tireRarete(mini) { const u = Math.random() - S.lvl * .008; return max(mini, u < .1 ? 2 : u < .36 ? 1 : 0); }
function propose() {
  if (S.evt) return S.evt.cartes;
  if (S.tuto) return ['gat', 'can', 'roq'].map(carteRem);
  const out = [], vu = new Set(), mini = S.coffre && !S.attente ? 1 : 0, n = S.rem.length;
  if (S.depart) { const l = S.ars.filter(i => REM[i].arme && i !== 'min' && i !== 'bar'); while (out.length < 3) { const id = l.splice(floor(rnd(l.length)), 1)[0]; out.push(carteRem(id)); } return out; }
  // une remorque déjà avancée revient plus souvent, pour qu'on puisse la finir
  const tire = () => { const l = S.rem.map((r, i) => [i, r.lv >= 5 || vu.has('u' + i) ? 0 : [0, 1, 1.7, 2.6, 3.8][r.lv]]), t = l.reduce((a, b) => a + b[1], 0); if (!t) return -1; let q = rnd(t); return (l.find(b => b[1] && (q -= b[1]) <= 0) || l.find(b => b[1]))[0]; };
  const ameliore = i => { vu.add('u' + i); const r = S.rem[i], d = REM[r.id].niv[r.lv]; out.push({ rar: r.lv === 4 ? 2 : r.lv >= 2 ? 1 : 0, mod: r.id, lv: r.lv + 1, tag: `Améliorer la remorque ${i + 1}, niveau ${r.lv} → ${r.lv + 1}`, nom: REM[r.id].nom, tx: d.t, f: () => { r.lv++; r.ko = 0; r.hp = r.max; bilan(); S.ring.push({ x: r.x, y: r.y, r: 10, R: 80, t: 0, m: .6, c: '#7ff3ea' }); } }); };
  const sur = tire(); if (sur >= 0) ameliore(sur); // toujours au moins une amélioration de remorque
  if (n < 5) { const l = S.ars.filter(i => !S.rem.some(r => r.id === i)), id = pickOf(l); vu.add('n' + id); out.push(carteRem(id)); } // et une nouvelle tant que le convoi est court
  let garde = 0;
  while (out.length < 3 && garde++ < 200) {
    const w = [['new', n < MAXREM ? (n < 4 ? 11 : 7) : 0], ['up', S.rem.some(r => r.lv < 5) ? 3 + n * 1.2 : 0], ['glo', 5]]; let q = rnd(w[0][1] + w[1][1] + w[2][1]); const k = w.find(e => (q -= e[1]) <= 0)[0];
    if (k === 'new') { const id = pickOf(S.ars); if (vu.has('n' + id) || S.rem.some(r => r.id === id) && Math.random() < .55 || (!REM[id].arme && S.rem.filter(r => r.id === id).length >= 2)) continue; vu.add('n' + id); out.push(carteRem(id)); }
    else if (k === 'up') { const i = tire(); if (i >= 0) ameliore(i); }
    else if (S.cab.hp < S.cab.max * .5 && !vu.has('rep') && Math.random() < .5) { vu.add('rep'); out.push({ rar: 0, mod: 'i_rep', tag: 'Réparation', nom: 'Rafistolage', tx: 'Rend 50 % des PV de la cabine, tout de suite.', f: () => { S.cab.hp = min(S.cab.max, S.cab.hp + S.cab.max * .5); } }); }
    else { const g = pickOf(GLO); if (vu.has(g.id)) continue; vu.add(g.id); const r = tireRarete(mini), K = RARE[r].k; out.push({ rar: r, mod: 'i_' + g.id, tag: `Tout le convoi, ${RARE[r].n.toLowerCase()}`, nom: g.nom, tx: g.t(K), f: () => g.f(S.m, K) }); }
  }
  for (let i = 2; i > 0; i--) { const j = floor(rnd(i + 1)); [out[i], out[j]] = [out[j], out[i]]; }
  return out;
}
const carteRem = id => ({ rar: 0, mod: id, lv: 1, tag: REM[id].arme ? 'Nouvelle remorque, arme' : 'Nouvelle remorque, soutien', nom: REM[id].nom, tx: REM[id].niv[0].t, f: () => ajoute(id) });
function ouvreChoix() {
  S.mode = 'choix'; S.surN = false; IN.clic = 0; cartes = propose();
  $('ptitle').textContent = S.evt ? S.evt.titre : S.depart ? 'Accroche ta première remorque' : S.attente ? (S.direct ? 'Équipe ton convoi' : 'Niveau ' + (S.lvl - S.attente + 1)) : 'Caisse de butin';
  $('psub').textContent = S.evt ? S.evt.sous : S.depart ? 'Arsenal de cette route : ' + S.ars.map(i => REM[i].nom).join(', ') + '.' : S.tuto ? 'Choisis ta première remorque. Elle suivra exactement la trace de ton camion.' : S.attente > 1 ? `Encore ${S.attente} choix à faire.` : S.attente ? 'Choisis une amélioration.' : 'Une amélioration en plus.';
  const box = $('cards'); box.replaceChildren(...cartes.map((c, i) => { const b = document.createElement('button'); b.className = 'r' + c.rar; b.innerHTML = `<div class="pic"><canvas width="420" height="300"></canvas><kbd class="key">${i + 1}</kbd></div><span class="tag">${c.tag}</span><strong>${c.nom}</strong><span class="tx">${c.tx}</span>`; b.onclick = () => choisit(i); return b; }));
  $('reroll').textContent = `Relancer (${S.relances})`; voir('reroll', !S.evt && !S.depart && !S.tuto && S.relances > 0); ecran('pick'); picT = performance.now(); if (!S.depart) Son.joue('niveau');
}
function choisit(i) {
  const c = cartes[i]; if (!c || S.mode !== 'choix' || performance.now() - picT < 220) return; // évite le clic accidentel
  const evt = S.evt; c.f(); Son.joue('choix'); if (evt) S.evt = null; else if (S.depart) S.depart = false; else if (S.attente) S.attente--; else S.coffre--;
  if (S.attente || S.coffre) { ouvreChoix(); return; } S.direct = 0; S.mode = 'jeu'; IN.clic = IN.n = 0; document.activeElement?.blur(); ecran(null);
}
$('reroll').onclick = () => { if (S.relances > 0) { S.relances--; ouvreChoix(); } };

function pause(v) { if (v && S.mode === 'jeu' && !S.fin) { S.mode = 'pause'; ecran('paus'); } else if (!v && S.mode === 'pause') { S.mode = 'jeu'; ecran(null); } }
function finPartie() {
  S.mode = 'fin'; const g = S.gagne, Z = S.zomb; if (Z) { if (!recZ || Z.n > recZ.v || Z.n === recZ.v && S.kills > recZ.k) { recZ = { v: Z.n, k: S.kills }; try { localStorage.setItem('convoi-furie-zombie', JSON.stringify(recZ)); } catch { } } }
  else if (S.av) { if (g && (!recA || S.t < recA.t)) { recA = { t: S.t, k: S.kills }; try { localStorage.setItem('convoi-furie-aventure', JSON.stringify(recA)); } catch { } } }
  else if (!record || S.t > record.t || g && !record.b) { record = { t: max(S.t, record?.t || 0), k: max(S.kills, record?.k || 0), b: g || record?.b }; try { localStorage.setItem('convoi-furie', JSON.stringify(record)); } catch { } }
  $('etitle').textContent = g && S.av ? 'Port-Sel atteint' : g ? 'Léviathan abattu' : Z ? 'La horde a gagné' : 'Convoi détruit'; $('esub').textContent = S.av ? (g ? `Traversée en ${fmtTime(S.t)}. Reprends la route par un autre chemin : ${Object.keys(LIEUX).filter(i => !S.av.fait[i] && i !== 'puits').map(i => LIEUX[i].nom).join(', ')}.` : `Il restait ${Math.max(1, Math.round((LIEUX.ville.x - S.cab.x) / 100) / 10).toLocaleString('fr')} km jusqu’à Port-Sel.`) : Z ? `Tu es tombé à la vague ${Z.n}. Ton record : vague ${recZ.v}.` : g ? 'Fin de la démo. Tu peux continuer : un Léviathan plus coriace arrive dans quatre minutes.' : S.boss ? 'Le Léviathan garde la route. Vise d’abord ses remorques.' : 'Le désert a repris ton camion.';
  $('stats').innerHTML = [[fmtTime(S.t), 'sur la route'], Z ? [Z.n, 'vague'] : null, [S.kills, Z ? 'zombies' : 'épaves'], [S.lvl, 'niveau'], [S.rem.length, 'remorques']].filter(Boolean).map(([a, b]) => `<div><b>${a}</b>${b}</div>`).join('');
  const N = { com: 'Combos', gun: 'Canon de toit', ram: 'Collisions', las: 'Encerclements', exp: 'Explosions', pou: 'Poussière acide' }, l = Object.entries(S.dmgBy).sort((a, b) => b[1] - a[1]).slice(0, 7), m = l[0]?.[1] || 1;
  $('dmg').innerHTML = l.map(([k, v]) => `<div><span>${N[k] || REM[k].nom}</span><i style="width:${v / m * 100}%"></i><span>${Math.round(v)}</span></div>`).join('');
  voir('cont', g && !S.av); ecran('end');
}
$('cont').onclick = () => { S.fin = false; S.cycle++; S.cyc0 = S.t; S.ev = 1; S.cab.hp = S.cab.max; S.mode = 'jeu'; ecran(null); banniere('Sans fin', 'Le désert se durcit'); };
$('play').onclick = () => vuTuto ? lanceN() : lanceTuto(); $('playz').onclick = lanceZ; $('again').onclick = () => modeA ? lanceA() : modeZ ? lanceZ() : lanceN(); $('playa').onclick = lanceA; $('cgo').onclick = fermeCarte; $('cquit').onclick = menu; $('mcarte').onclick = montreCarte; $('bphys').onclick = () => { PHYS = !PHYS; try { localStorage.setItem('convoi-furie-physique', PHYS ? '1' : ''); } catch { } ditPhys(); }; $('tgo').onclick = lanceN; $('btuto').onclick = $('tre').onclick = lanceTuto; $('tpasse').onclick = () => { tutoVu(); lanceN(); }; $('tmenu').onclick = menu; $('playboss').onclick = () => { modeZ = modeA = false; lance(true); }; $('tomenu').onclick = $('quit').onclick = menu; $('resume').onclick = () => pause(false); $('bpause').onclick = () => pause(true);
function son() { Son.couper(!Son.muet); $('bsnd').textContent = Son.muet ? 'Muet' : 'Son'; } $('bsnd').onclick = e => { son(); e.currentTarget.blur(); };

$('playc').onclick = $('pausc').onclick = ouvreCarnet; $('cxf').onclick = fermeCarnet; addEventListener('resize', tailleCarnet);
$('cxtout').onclick = () => { toutVoir = !toutVoir; for (const o of cases) o.vu = false; try { localStorage.setItem('convoi-furie-combos-tous', toutVoir ? '1' : ''); } catch { } majCarnet(); };

// --- ATH ---
let tutoT = '', hudConvoi = '', hudT = 0, txtc = {};
const ecrit = (i, v) => { if (txtc[i] !== v) { txtc[i] = v; $(i).textContent = v; } };
const larg = (q, v) => { const e = typeof q === 'string' ? document.querySelector(q) : q; e.style.width = clamp(v, 0, 1) * 100 + '%'; };
function ath(dt) {
  if ((hudT -= dt) > 0 || S.mode === 'menu') return; hudT = .08; const c = S.cab, tc = S.t - S.cyc0;
  if (S.tuto) {
    const T = S.tuto, E = ETAPES[T.i], cle = [T.i, T.fait, T.aide, T.ok > 0, tactile()].join(); voir('tuto', !!E);
    if (E && cle !== tutoT) { tutoT = cle; $('tuto').classList.toggle('ok', T.ok > 0); $('tnum').textContent = `Tutoriel, étape ${T.i + 1} sur ${ETAPES.length}`; $('tnom').textContent = E.nom + (E.n > 1 ? ` : ${T.fait} sur ${E.n}` : ''); $('ttxt').innerHTML = E.txt(); $('taide').textContent = T.ok > 0 ? 'Réussi !' : T.aide; }
  }
  larg('#xpbar i', S.xp / besoinXP(S.lvl)); ecrit('lvl', 'Niveau ' + S.lvl); ecrit('kills', S.kills + (S.zomb ? ' abattu' : ' épave') + (S.kills > 1 ? 's' : '')); ecrit('time', fmtTime(S.t)); voir('mcarte', !!S.av); if (S.av) dessineCarte($('mcarte'));
  ecrit('goal', S.av ? (S.av.porte ? 'Entre dans Port-Sel' : S.av.cur ? SCENES[S.av.cur.id].but(S.av.cur) : `Port-Sel à ${(max(0, LIEUX.ville.x - c.x) / 1000).toFixed(1).replace('.', ',')} km`) : S.tuto ? 'Tu ne peux pas mourir ici' : S.zomb ? (S.zomb.pause > 0 ? 'La horde se rassemble' : `Vague ${S.zomb.n}, encore ${S.zomb.reste + S.ens.length}`) : S.boss ? 'Abats le Léviathan' : S.gagne && S.fin ? '' : 'Boss dans ' + fmtTime(max(0, TBOSS - tc)));
  larg('.hp i', c.hp / c.max); larg('.hp em', S.shMax ? S.sh / S.shMax : 0); ecrit('hpt', Math.ceil(c.hp) + ' / ' + c.max); larg('.ni i', S.nitro);
  const B = S.boss || S.zb; voir('boss', !!B); if (B) { ecrit('bname', S.zb ? 'Le Fossoyeur' : 'Le Léviathan'); larg('#boss .bar i', B.head.hp / B.head.max); $('bseg').innerHTML = B.segs.map(s => `<s><i style="width:${s.mort ? 0 : max(0, s.hp / s.max * 100)}%"></i></s>`).join(''); }
  const cle = S.rem.map(r => r.id + r.lv).join(); if (cle !== hudConvoi) { hudConvoi = cle; $('convoy').replaceChildren(...S.rem.map(r => { const d = document.createElement('div'); d.innerHTML = '<canvas width="112" height="80"></canvas><span></span><u><i></i></u>'; d.title = REM[r.id].nom; d.querySelector('span').textContent = r.lv === 5 ? 'Max' : 'Niv. ' + r.lv; portrait(d.firstChild, r.id, r.lv, -.5, 1.35); return d; })); }
  [...$('convoy').children].forEach((d, i) => { const r = S.rem[i]; if (r) { d.className = r.ko > 0 ? 'ko' : ''; larg(d.querySelector('u i'), r.ko > 0 ? 1 - r.ko / 9 : r.hp / r.max); } });
}

// --- entrées (e.code : marche en AZERTY et en QWERTY) ---
const TOUCHES = { KeyA: 'g', ArrowLeft: 'g', KeyD: 'd', ArrowRight: 'd', KeyS: 'f', ArrowDown: 'f', Space: 'n', ShiftLeft: 'n', KeyW: 'n', ArrowUp: 'n' };
addEventListener('keydown', e => {
  if (carnetOuvert) { if (e.code === 'Escape') fermeCarnet(); return; }
  if (e.code === 'Escape' || e.code === 'KeyP') { if (S.mode === 'pause') pause(false); else pause(true); return; }
  if (e.code === 'KeyC') { if (S.mode === 'carte') fermeCarte(); else if (S.mode === 'jeu') montreCarte(); return; }
  if (e.code === 'KeyF') { $('fps').hidden = !$('fps').hidden; return; }
  if (e.key === 'm' || e.key === 'M') { son(); return; }
  if (S.mode === 'choix') { const n = ['1', '2', '3'].indexOf(e.key), k = n >= 0 ? n : ['Digit1', 'Digit2', 'Digit3', 'Numpad1', 'Numpad2', 'Numpad3'].indexOf(e.code) % 3; if (k >= 0 && !e.repeat) choisit(k); return; }
  const t = TOUCHES[e.code]; if (t && S.mode === 'jeu') { IN[t] = 1; if (t === 'g' || t === 'd') IN.souris = false; e.preventDefault(); }
});
addEventListener('keyup', e => { const t = TOUCHES[e.code]; if (t) IN[t] = 0; });
const doigts = new Set();
cv.addEventListener('pointermove', e => { if (e.pointerType === 'mouse' && hypot(e.movementX, e.movementY) < 2 && !IN.souris) return; if (e.pointerType !== 'mouse' && e.pointerId !== [...doigts][0]) return; IN.souris = true; IN.mx = e.clientX; IN.my = e.clientY; });
cv.addEventListener('pointerdown', e => { Son.init(); if (e.pointerType === 'mouse') { IN.clic = 1; IN.souris = true; } else { document.body.classList.add('touch'); doigts.add(e.pointerId); IN.souris = true; if (doigts.size > 1) { IN.clic = 1; return; } } IN.mx = e.clientX; IN.my = e.clientY; });
for (const n of ['pointerup', 'pointercancel']) addEventListener(n, e => { doigts.delete(e.pointerId); if (e.pointerType === 'mouse' || doigts.size < 2) IN.clic = 0; });
cv.addEventListener('contextmenu', e => e.preventDefault());
$('bnitro').addEventListener('pointerdown', e => { e.preventDefault(); IN.btn = 1; }); for (const n of ['pointerup', 'pointerleave', 'pointercancel']) $('bnitro').addEventListener(n, () => IN.btn = 0);
if (matchMedia('(pointer: coarse)').matches) document.body.classList.add('touch');
addEventListener('blur', () => { for (const k of ['g', 'd', 'f', 'n', 'clic', 'btn']) IN[k] = 0; pause(true); });
document.addEventListener('visibilitychange', () => { if (document.hidden) pause(true); });

// --- qualité automatique : si l'image traîne, on baisse la définition par paliers ---
let imN = 0, imT = 0, fps = 0;
function cadence(ms) {
  if (ms > 250 || document.hidden) { imN = imT = 0; return; } // retour d'onglet
  imN++; imT += ms; if (imT < 1500) return;
  fps = imN * 1000 / imT; imN = imT = 0; $('fps').textContent = Math.round(fps) + ' img/s, qualité ' + Math.round(VUE.Q * 100) + ' %';
  if (S.mode === 'jeu' && fps < 48 && VUE.Q > .55) { VUE.Q -= .15; taille(); }
}

// --- boucle ---
let avant = 0, manuel = false;
function image(t) {
  requestAnimationFrame(image); if (manuel) return;
  const dt = min(.033, (t - avant) / 1000 || .016); cadence(t - avant); avant = t; if (carnetOuvert) { carnet(dt); return; }
  if (S.mode === 'jeu' || S.mode === 'menu') maj(dt);
  dessine(dt); ath(dt); Son.tic(); if (S.mode !== 'jeu') chauffe();
  if (S.mode === 'choix') [...$('cards').children].forEach((b, i) => { const c = cartes[i]; if (c) portrait(b.querySelector('canvas'), c.mod, c.lv, calme ? -.5 : t / 1400 + i, c.mod[0] === 'i' ? 4 : 3, calme ? .1 : t / 500); });
}
menu(); requestAnimationFrame(image);
