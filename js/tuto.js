// Tutoriel : sept étapes à réussir pour de vrai. On ne peut pas y mourir, et chaque cible revient si on la rate.
// S.tuto : i = étape, bornes = piquets affichés, buts = cibles fléchées au bord de l'écran, cib = ennemis de l'étape
const devant = (d, l = 0) => { const c = S.cab; return { x: c.x + cos(c.a) * d - sin(c.a) * l, y: c.y + sin(c.a) * d + cos(c.a) * l }; };
const tactile = () => document.body.classList.contains('touch');
const fige = (id, x, y, que, o) => { const e = cree(id, x, y, { fige: 1, v: 0, que, a: rnd(TAU), ...o }); S.tuto.cib.push(e); return e; };
function videTuto() { const T = S.tuto; for (const e of T.cib) e.mort = 1; S.ens = S.ens.filter(e => !e.mort); T.cib = []; T.bornes = []; T.buts = []; T.portes = []; T.centre = null; T.obj = null; }

const ETAPES = [
  {
    nom: 'Conduire', n: 3,
    txt: () => tactile() ? 'Garde le doigt posé sur l’écran : le camion roule vers lui. Passe entre les piquets des trois portes.' : 'Le camion avance tout seul. Tourne avec <kbd>Q</kbd> <kbd>D</kbd>, les flèches ou la souris. Passe entre les piquets des trois portes.',
    pose(T) {
      const a = S.cab.a, P = [[430, 0], [840, 190], [1250, -90]].slice(T.fait).map(([d, l]) => devant(d - (T.fait ? 400 : 0), l));
      T.portes = P.map((p, i) => { const q = i ? P[i - 1] : S.cab, b = i ? atan2(p.y - q.y, p.x - q.x) : a; return { ...p, a: b, cote: 0 }; });
      T.bornes = T.portes.flatMap(p => [-1, 1].map(k => ({ x: p.x - sin(p.a) * 66 * k, y: p.y + cos(p.a) * 66 * k, a: p.a, p })));
    },
    joue(T) {
      const c = S.cab, p = T.portes[0]; if (!p) return true; T.buts = [p];
      const s = (c.x - p.x) * cos(p.a) + (c.y - p.y) * sin(p.a), l = abs(-(c.x - p.x) * sin(p.a) + (c.y - p.y) * cos(p.a)), k = s > 0 ? 1 : -1;
      if (p.cote && k !== p.cote && l < 66) { T.fait++; T.portes.shift(); T.bornes = T.bornes.filter(b => b.p !== p); S.ring.push({ x: p.x, y: p.y, r: 20, R: 110, t: 0, m: .5, c: '#7ff3ea' }); Son.joue('choix'); } else p.cote = k;
      return !T.portes.length;
    }
  },
  {
    nom: 'Percuter à la nitro', n: 1,
    txt: () => (tactile() ? 'Appuie sur le bouton Nitro' : 'Maintiens <kbd>Espace</kbd> ou le clic') + ' et fonce dans l’épave. La nitro fait deux fois plus mal et te protège du choc. Elle se recharge toute seule.',
    pose(T) { const p = devant(480, 60), o = { id: 'epave', x: p.x, y: p.y, a: rnd(TAU), r: 24, dur: 1 }; tuile(floor(p.x / TU_), floor(p.y / TU_)).o.push(o); T.obj = o; T.buts = [o]; T.casse = 0; S.nitro = 1; },
    joue(T) { if (T.casse === 2) { T.fait = 1; return true; } if (T.casse === 1) { T.casse = 0; T.aide = 'Trop doux ! Recommence avec la nitro allumée.'; this.pose(T); } }
  },
  {
    nom: 'Monter de niveau', n: 1,
    txt: () => 'Les ennemis détruits laissent de la ferraille : c’est ton expérience. Ramasse-la pour remplir la barre bleue en haut, puis choisis ta première remorque.',
    pose() { S.gems = S.gems.filter(g => g.k !== 'xp'); for (let i = 0; i < 14; i++) { const p = devant(300 + i * 55, sin(i * .55) * 90); S.gems.push({ x: p.x, y: p.y, k: 'xp', v: 1, t: 0 }); } },
    joue(T) { if (S.rem.length) { T.fait = 1; return true; } const g = S.gems.find(g => g.k === 'xp'); T.buts = g ? [g] : []; if (!g && !S.attente) this.pose(T); }
  },
  {
    nom: 'Laisser tirer ses armes', n: 1,
    txt: () => 'Tes armes visent et tirent toutes seules. Garde la jeep dans le cercle de portée de ta remorque, sans la percuter, jusqu’à ce qu’elle explose.',
    pose(T) { const p = devant(520, 120); T.cib = [cree('jeep', p.x, p.y, { hp: 85, max: 85, d: 3 })]; },
    joue(T) { const e = T.cib[0]; T.buts = [e]; T.portee = 1; if (!e.mort) return; if (e.der === 'ram') { T.aide = 'Bien joué, mais laisse tes armes faire le travail cette fois.'; this.pose(T); } else { T.fait = 1; return true; } }
  },
  {
    nom: 'Encercler', n: 3,
    txt: () => 'Ton arme secrète. Fais un tour complet autour des trois motos, en suivant les flèches, et recoupe ta propre trace. Tout ce qui est dans la boucle est broyé.',
    pose(T) { const p = devant(520, 0); T.centre = { ...p, a: S.cab.a }; for (let i = 0; i < 3; i++) fige('moto', p.x + cos(i * 2.1) * 20, p.y + sin(i * 2.1) * 20, ['las']); T.buts = [p]; },
    joue(T) { T.fait = T.cib.filter(e => e.mort).length; return T.fait === 3; }
  },
  {
    nom: 'Se réparer', n: 1,
    txt: () => 'Ta cabine est abîmée. Ramasse le bidon rouge pour récupérer 20 PV. Monter de niveau répare aussi un peu, et l’Atelier mobile répare en roulant.',
    pose(T) { const p = devant(470, -140); S.cab.hp = min(S.cab.hp, 48); T.soin = 0; S.gems = S.gems.filter(g => g.k !== 'bidon'); const g = { x: p.x, y: p.y, k: 'bidon', t: 0 }; S.gems.push(g); T.buts = [g]; },
    joue(T) { if (T.soin) { T.fait = 1; return true; } if (!S.gems.some(g => g.k === 'bidon')) this.pose(T); }
  },
  {
    nom: 'Combiner les éléments', n: 1,
    txt: () => 'On t’accroche un lance-flammes. Passe près de la flaque de pétrole pour y mettre le feu. D’autres éléments réagissent entre eux : à toi de les trouver sur la route.',
    pose(T) { if (!S.rem.some(r => r.id === 'fla')) ajoute('fla', 2); const p = devant(560, 60); T.feu = 0; S.nappes = []; for (const [x, y] of [[0, 0], [62, 24], [-54, 36], [10, -58]]) nappe(p.x + x, p.y + y, 62, 1e4); for (let i = 0; i < 5; i++) fige(i % 2 ? 'moto' : 'jeep', p.x + cos(i * 1.26) * 48, p.y + sin(i * 1.26) * 44, ['fla', 'com']); T.buts = [p]; },
    joue(T) { if (T.feu) T.finFeu = (T.finFeu || 0) + 1 / 60; if (T.feu && (T.finFeu > 4 || T.cib.every(e => e.mort))) { T.fait = 1; return true; } }
  }
];

function etapeTuto(i) {
  const T = S.tuto; videTuto(); T.i = i; T.fait = 0; T.aide = ''; T.portee = 0; T.ok = 0;
  if (i >= ETAPES.length) { finTuto(); return; } ETAPES[i].pose(T);
}
function tuto(dt) {
  const T = S.tuto, E = ETAPES[T.i], c = S.cab; if (!E) return;
  if (T.ok > 0) { if ((T.ok -= dt) <= 0) etapeTuto(T.i + 1); return; }
  if (E.joue(T)) { T.ok = 1.9; T.buts = []; banniere(['Bien conduit', 'Pulvérisé', 'Première remorque', 'Cible détruite', 'Encerclés', 'Réparé', 'Tout flambe'][T.i], ''); Son.joue('niveau'); return; }
  // cible trop loin : on la ramène devant le camion
  const q = T.buts[0]; if (q && T.i !== 3 && hypot(q.x - c.x, q.y - c.y) > 1500) { const f = T.fait; videTuto(); T.fait = f; if (T.i === 0 || !f) E.pose(T); }
}
function finTuto() { tutoVu(); S.mode = 'fin'; ecran('tfin'); }

// repères dessinés au sol pendant le tuto
function reperes({ trait, cercle, disque, imA }) {
  const T = S.tuto, vert = RVB('#7ff3ea'), or_ = RVB('#ffd84a'), p = T.portes[0], bat = .5 + .3 * sin(S.rt * 6);
  if (p) { const x = -sin(p.a) * 66, y = cos(p.a) * 66; trait(p.x - x, p.y - y, p.x + x, p.y + y, 7, vert, bat); }
  if (T.obj && !T.obj.mort) cercle(T.obj.x, T.obj.y, 46 + 5 * sin(S.rt * 6), or_, .9);
  if (T.portee) for (const r of S.rem) if (r.st?.r) cercle(r.x, r.y, r.st.r * S.m.range, or_, .45);
  if (T.centre && !T.ok) { const o = T.centre, R = 88; cercle(o.x, o.y, R, or_, .55); for (let i = 0; i < 10; i++) { const a = S.rt * .9 + i / 10 * TAU; imA(reg.fleche, o.x + cos(a) * R, o.y + sin(a) * R, 26, 26, a + PI / 2, or_, .95); } }
}
