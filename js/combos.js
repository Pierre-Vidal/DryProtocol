// Carnet des combos : chaque carte rejoue en boucle une vraie scène, avec la simulation et le rendu du jeu.
// Une scène est une partie à part (S.demo) : pas de vagues, pas de butin, pas de son, convoi intouchable.
// rem : remorques accrochées [id, niveau, début du tir, fin du tir]   volt : moment où la bobine alimente drones et mines   allure : vitesse du camion
//  ens : ennemis [id, avance, écart, PV] par rapport au camion
const COMBOS = [
  { nom: 'Mer de flammes', rec: ['bar', 'fla'], tx: 'Le lance-flammes touche le pétrole : toute la flaque prend feu.', allure: .8, rem: [['bar', 3, .1, 2.4], ['fla', 4, 1.7]], ens: [['jeep', -215, -50, 330], ['jeep', -235, 45, 360], ['moto', -290, 0, 230], ['moto', -300, -70, 230]] },
  { nom: 'Traînée de poudre', rec: ['gat', 'fla'], tx: 'Au niveau 4, les balles percent les réservoirs. Le feu remonte les traces d’huile laissées par les roues.', rem: [['gat', 4], ['fla', 4, 2.6]], ens: [['jeep', -210, -55, 620], ['brute', -250, 40, 760]] },
  { nom: 'Réaction en chaîne', rec: ['bar', 'fla'], tx: 'Un engin couvert de pétrole qui brûle finit par exploser, et il allume ses voisins.', rem: [['bar', 3], ['fla', 4, 1.6]], ens: [['jeep', -200, -45, 230], ['jeep', -205, 40, 230], ['jeep', -265, -5, 260], ['moto', -300, -65, 170], ['moto', -300, 60, 170]] },
  { nom: 'Flaque électrique', rec: ['bar', 'tes'], tx: 'L’éclair charge le pétrole. Les engins qui roulent dedans calent et grillent.', rem: [['bar', 3], ['tes', 4, 1.6]], ens: [['jeep', -205, -50, 420], ['jeep', -225, 45, 420], ['moto', -285, 0, 270], ['moto', -300, 70, 270]] },
  { nom: 'Court-circuit', rec: ['bar', 'tes', 'fla'], tx: 'Mets le feu à une flaque déjà chargée : elle explose au lieu de brûler.', allure: .6, rem: [['bar', 5, .1, .6], ['tes', 4, 1.3], ['fla', 4, 2.4]], ens: [['jeep', -265, -50, 520], ['jeep', -285, 45, 520], ['moto', -320, 0, 400], ['brute', -330, 60, 640]] },
  { nom: 'Patinoire', rec: ['bar', 'azo'], tx: 'L’azote gèle le pétrole. Les ennemis perdent le contrôle et se rentrent dedans.', rem: [['bar', 3], ['azo', 3, 1.1]], ens: [['jeep', -210, -50, 220], ['jeep', -235, 45, 220], ['moto', -300, -10, 150], ['moto', -320, 60, 150], ['moto', -330, -70, 150]] },
  { nom: 'Brise-glace', rec: ['azo', 'can'], tx: 'Un ennemi gelé éclate au premier choc : explosion, percussion ou harpon. Les éclats blessent les autres.', allure: .7, rem: [['azo', 4], ['can', 4, 1.7], ['can', 4, 2.1]], ens: [['jeep', -170, -55, 230], ['jeep', -185, 50, 230], ['moto', -230, 0, 170], ['jeep', -260, 70, 210]] },
  { nom: 'Coup de grisou', rec: ['gaz', 'fla'], tx: 'Le gaz toxique explose dès que le lance-flammes le touche.', rem: [['gaz', 4], ['fla', 4, 1.9]], ens: [['jeep', -205, -50, 330], ['jeep', -225, 45, 330], ['moto', -285, 0, 230], ['moto', -300, 70, 230]] },
  { nom: 'Nuage d’orage', rec: ['gaz', 'tes'], tx: 'L’électricité change le gaz en orage. La foudre tombe sur tout ce qui passe dessous.', rem: [['gaz', 5], ['tes', 4, 1.6]], ens: [['jeep', -195, -50, 420], ['jeep', -215, 45, 420], ['moto', -270, 0, 290], ['brute', -290, 65, 520]] },
  { nom: 'Blindage percé', rec: ['aci', 'gat'], tx: 'L’acide ronge le blindage : les balles traversent l’ennemi et touchent ceux de derrière.', rem: [['aci', 4], ['gat', 3, 1.3]], ens: [['brute', -185, 0, 760], ['jeep', -250, 12, 400], ['jeep', -305, -12, 400]] },
  { nom: 'Scies ardentes', rec: ['sci', 'fla'], tx: 'Les lames qui touchent du feu ou un ennemi en flammes s’embrasent : dégâts +50 %, et elles brûlent.', rem: [['fla', 3, 1.1], ['sci', 4]], ens: [['jeep', -120, -52, 780], ['jeep', -125, 52, 780], ['moto', -230, 20, 260]] },
  { nom: 'Bulle électrique', rec: ['bou', 'tes'], tx: 'Tant que le bouclier tient, ce qui percute le convoi prend une décharge qui saute aux voisins.', rem: [['bou', 5], ['tes', 1, 2.4]], ens: [['moto', -260, -70, 150], ['moto', -270, 60, 150], ['moto', -330, 0, 150], ['brute', -300, -20, 300]], libre: 1 },
  { nom: 'Clôture électrique', rec: ['dro', 'tes'], tx: 'Un arc relie chaque drone au suivant et grille tout ce qui le traverse.', rem: [['dro', 5], ['tes', 4, 1.4]], ens: [['jeep', -165, -60, 620], ['jeep', -185, 60, 620], ['moto', -235, 0, 440], ['moto', -245, -80, 440]], volt: 1.4 },
  { nom: 'Mine survoltée', rec: ['min', 'tes'], tx: 'Avec une bobine Tesla dans le convoi, les mines soufflent plus large et électrocutent les survivants.', rem: [['tes', 1, 9], ['min', 4, .3]], ens: [['jeep', -270, -30, 420], ['jeep', -290, 35, 420], ['moto', -345, 0, 270], ['moto', -335, 75, 270]] }
];

// combos déjà déclenchés par le joueur, toutes parties confondues
const trouves = new Set(); let toutVoir = false;
try { for (const n of JSON.parse(localStorage.getItem('convoi-furie-combos')) || []) trouves.add(n); toutVoir = !!localStorage.getItem('convoi-furie-combos-tous'); } catch { }
function retient(nom) { if (trouves.has(nom)) return; trouves.add(nom); try { localStorage.setItem('convoi-furie-combos', JSON.stringify([...trouves])); } catch { } }

const TUILE_VIDE = { o: [] };
function creeScene(c) { // laisse S sur la nouvelle scène
  nouvelle('demo'); S.mode = 'jeu'; S.phys = false; S.bot = true; S.m.crit = 0; S.m.spd = c.allure || 1; S.cab.v = 176 * S.m.spd; S.cab.y += 1500; S.cab.a = 0; S.path = [];
  for (let i = 300; i > 0; i--) S.path.push({ x: S.cab.x - i * PAS, y: S.cab.y });
  S.demo = { c, t: -.7, vu: 0, cap: 0, txt: null, z: 1 }; for (const [id, lv] of c.rem) ajoute(id, lv, true); S.sh = S.shMax;
  for (const [id, u, w, hp] of c.ens) cree(id, S.cab.x + u, S.cab.y + w, { a: 0, v: 176, hp, max: hp, pl: c.libre ? null : [u, w] });
  cam.x = S.cab.x - 195; cam.y = S.cab.y; while (S.demo.t < 0) maj(1 / 30); // la poussière est déjà levée à la première image
}
function scene(dt) { // appelée à chaque pas à la place des vagues d'ennemis
  const D = S.demo; D.t += dt; D.cap = sin(D.t * .8) * .22; S.bcd = 9; S.shake *= .8;
  S.rem.forEach((r, i) => { const [, , de = .1, a = 99] = D.c.rem[i]; if (D.t < de || D.t > a) r.cd = max(r.cd, .05); }); if (D.t < D.c.volt) S.eff.volt = 0; else if (D.c.volt && !S.eff.volt) bilan();
  if (!D.fini && D.vu && !S.ens.length) D.fini = D.t + 1.3;
  if (D.txt) { D.txt.x = cam.x; D.txt.y = cam.y - VUE.H / VUE.Z * .3; }
}
const DUREE = D => min(D.fini || 99, D.vu ? D.vu + 3.6 : 9);

// --- la page ---
let carnetOuvert = false, cases = [], tourC = 0;
const revele = o => toutVoir || trouves.has(o.c.nom) || o.vu;
function ouvreCarnet() {
  carnetOuvert = true; document.activeElement?.blur(); ecran('codex'); $('codex').scrollTop = 0;
  if (!cases.length) {
    const oeil = new IntersectionObserver(l => { for (const e of l) e.target.o.la = e.isIntersecting; }, { root: $('codex') });
    cases = COMBOS.map(c => {
      const b = document.createElement('article'), o = { c, b, S: null, la: false, vu: false, acc: 0, survol: false }; b.o = o;
      b.innerHTML = `<div class="film"><canvas></canvas><button class="voile"><b>Pas encore découvert</b><span>Voir quand même</span></button></div><h3></h3><div class="recette"></div><p></p>`;
      o.cv = b.querySelector('.film canvas'); o.g = o.cv.getContext('2d'); b.querySelector('.voile').onclick = () => { o.vu = true; majCarnet(); };
      b.onpointerenter = () => o.survol = true; b.onpointerleave = () => o.survol = false; oeil.observe(b); return o;
    });
    $('films').replaceChildren(...cases.map(o => o.b));
  }
  majCarnet(); tailleCarnet();
}
function majCarnet() {
  const n = COMBOS.filter(c => trouves.has(c.nom)).length; $('cxn').textContent = n ? `${n} sur ${COMBOS.length} déclenchés en jeu.` : 'Aucun déclenché en jeu pour l’instant.';
  $('cxtout').textContent = toutVoir ? 'Cacher les inconnus' : 'Tout montrer'; voir('cxtout', n < COMBOS.length);
  for (const o of cases) {
    const r = revele(o), q = o.b.querySelector('.recette'); if (o.r === r && o.f === trouves.has(o.c.nom)) continue; o.r = r; o.f = trouves.has(o.c.nom);
    o.b.className = r ? '' : 'cache'; o.b.querySelector('.voile').hidden = r; o.b.querySelector('h3').textContent = r ? o.c.nom : '? ? ?'; o.b.querySelector('p').textContent = r ? o.c.tx : '';
    q.replaceChildren(...(r ? o.c.rec.map(id => { const d = document.createElement('span'), k = document.createElement('canvas'); k.width = 112; k.height = 80; portrait(k, id, 3, -.5, 1.35); d.append(k, REM[id].nom); return d; }) : []));
    if (o.f) { const d = document.createElement('em'); d.textContent = 'Déjà trouvé'; q.append(d); }
  }
}
function fermeCarnet() { if (!carnetOuvert) return; carnetOuvert = false; for (const o of cases) { o.S = null; o.vu = false; } taille(); ecran(S.mode === 'pause' ? 'paus' : 'menu'); }
function tailleCarnet() { // le canvas du jeu prend la taille d'une vignette
  if (!carnetOuvert) return; const w = cases[0].cv.clientWidth || 400; VUE.W = w; VUE.H = w * 9 / 16; DPR = min(window.devicePixelRatio || 1, 1.5);
  cv.width = VUE.W * DPR | 0; cv.height = VUE.H * DPR | 0; for (const o of cases) if (o.cv.width !== cv.width || o.cv.height !== cv.height) { o.cv.width = cv.width; o.cv.height = cv.height; o.fait = false; }
}
function film(o, dt) { // avance une scène d'un pas et la recopie dans sa vignette
  const s0 = S, m = [cam.x, cam.y, VUE.Z, VUE.R], z = VUE.W / 660;
  try {
    VUE.Z = z; VUE.R = hypot(VUE.W, VUE.H) / 2 / z;
    if (!o.S || o.S.demo.t > DUREE(o.S.demo)) { creeScene(o.c); o.S = S; if (calme) while (S.demo.t < (S.demo.vu ? S.demo.vu + .35 : 9)) maj(1 / 30); } else { S = o.S; cam.x = S.demo.cx; cam.y = S.demo.cy; }
    const D = S.demo; D.z = z; if (dt) maj(dt); D.cx = cam.x; D.cy = cam.y; dessine(dt); o.g.drawImage(cv, 0, 0);
    const f = calme ? 0 : max(1 - D.t / .3, 1 - (DUREE(D) - D.t) / .3); if (f > 0) { o.g.globalAlpha = min(1, f); o.g.fillStyle = '#1d0f09'; o.g.fillRect(0, 0, o.cv.width, o.cv.height); o.g.globalAlpha = 1; }
    o.fait = true;
  } finally { S = s0; [cam.x, cam.y, VUE.Z, VUE.R] = m; }
}
function carnet(dt) { // une vignette visible sur deux à chaque image : chacune tourne à 30 images par seconde
  chauffe(); tourC++; let k = 0;
  for (const o of cases) if (o.la && revele(o)) { o.acc += dt; if ((k++ + tourC) % 2) continue; if (calme && !o.survol && o.fait) { o.acc = 0; continue; } film(o, min(.034, o.acc)); o.acc = 0; }
}
