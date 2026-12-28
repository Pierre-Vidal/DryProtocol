// Toutes les valeurs d'équilibrage sont ici
const REM = {
  gat: { nom: 'Mitrailleuse', tour: 'tgat', arme: 1, niv: [
    { d: 7, cd: .16, r: 330, n: 1, p: 0, t: 'Arrose l’ennemi le plus proche de rafales rapides.' },
    { d: 10, t: 'Dégâts +40 %.' }, { n: 2, t: 'Double canon : deux balles par tir.' }, { p: 2, r: 390, fuit: 1, t: 'Balles perforantes : elles traversent deux ennemis et percent leur réservoir.' }, { cd: .11, fuit: 1.5, t: 'Maximum : cadence +45 %, et les réservoirs se vident plus vite.' }] },
  can: { nom: 'Obusier', tour: 'tcan', arme: 1, niv: [
    { d: 42, cd: 1.7, r: 440, z: 70, n: 1, t: 'Obus lent mais explosif, idéal contre les groupes.' },
    { d: 60, t: 'Dégâts +40 %.' }, { z: 105, t: 'Zone d’explosion +50 %.' }, { cd: 1.15, t: 'Cadence +45 %.' }, { cer: 9, t: 'Maximum : l’impact laisse un cercle de flammes au sol.' }] },
  fla: { nom: 'Lance-flammes', tour: 'tfla', arme: 1, niv: [
    { d: 5, cd: .055, r: 165, t: 'Jet de feu à courte portée qui traverse et enflamme.' },
    { d: 7.5, t: 'Dégâts +50 %.' }, { dual: 1, t: 'Deuxième buse, à l’opposé de la première.' }, { r: 220, t: 'Portée du jet +35 %.' }, { sol: 1, t: 'Maximum : le sable reste en feu.' }] },
  sci: { nom: 'Scies latérales', lames: 1, arme: 1, niv: [
    { d: 60, r: 44, t: 'Deux lames déchiquettent ce qui serre le convoi.' },
    { d: 90, t: 'Dégâts +50 %.' }, { r: 60, t: 'Lames plus larges.' }, { d: 140, t: 'Dégâts +55 %.' }, { jet: 1, t: 'Maximum : projette aussi des lames au loin.' }] },
  roq: { nom: 'Lance-roquettes', tour: 'troq', arme: 1, niv: [
    { d: 20, cd: 2.7, r: 480, n: 3, z: 48, t: 'Salve de trois roquettes à tête chercheuse.' },
    { n: 4, t: 'Une roquette de plus.' }, { d: 30, t: 'Dégâts +50 %.' }, { n: 6, t: 'Deux roquettes de plus.' }, { n: 9, cd: 2.2, t: 'Maximum : salves de neuf roquettes.' }] },
  tes: { nom: 'Bobine Tesla', arme: 1, niv: [
    { d: 17, cd: 1.1, r: 240, n: 3, t: 'Éclair qui saute d’un ennemi à l’autre.' },
    { n: 5, t: 'Deux rebonds de plus.' }, { d: 27, t: 'Dégâts +60 %.' }, { cd: .75, t: 'Cadence +45 %.' }, { n: 9, stun: .8, t: 'Maximum : neuf cibles, moteurs grillés.' }] },
  min: { nom: 'Poseur de mines', arme: 1, niv: [
    { d: 50, cd: 1.5, z: 78, t: 'Sème des mines derrière lui. Punit les poursuivants.' },
    { cd: 1.1, t: 'Cadence +35 %.' }, { d: 80, t: 'Dégâts +60 %.' }, { z: 112, t: 'Explosion +45 %.' }, { sol: 1, cd: .8, t: 'Maximum : mines au napalm.' }] },
  bar: { nom: 'Lance-barils', tour: 'tbar', arme: 1, niv: [
    { d: 30, cd: 2, r: 380, z: 70, n: 1, tt: 8, t: 'Catapulte des barils de pétrole. Les flaques ralentissent les ennemis.' },
    { z: 86, t: 'Flaques 30 % plus larges.' }, { n: 2, t: 'Deux barils à la fois.' }, { cd: 1.6, t: 'Cadence +50 %.' }, { n: 3, tt: 16, t: 'Maximum : trois barils, et le pétrole reste deux fois plus longtemps.' }] },
  azo: { nom: 'Canon à azote', tour: 'tazo', arme: 1, niv: [
    { d: 2, cd: .06, r: 195, gel: .085, t: 'Jet glacé qui ralentit les ennemis, puis les gèle sur place.' },
    { gel: .12, t: 'Gèle 40 % plus vite.' }, { r: 240, t: 'Portée du jet +30 %.' }, { d: 5, t: 'Dégâts ×2,5.' }, { nova: 1, t: 'Maximum : le gel se propage aux ennemis voisins.' }] },
  aci: { nom: 'Pulvérisateur d’acide', tour: 'taci', arme: 1, niv: [
    { d: 18, cd: 1.6, r: 380, z: 56, ac: .3, n: 1, t: 'Crache un acide qui ronge le blindage : dégâts subis +30 %.' },
    { z: 76, t: 'Éclaboussures 35 % plus larges.' }, { ac: .55, t: 'Blindage rongé : dégâts subis +55 %.' }, { cd: 1.1, t: 'Cadence +45 %.' }, { n: 2, sol: 1, t: 'Maximum : deux jets, et l’acide stagne au sol.' }] },
  gaz: { nom: 'Fumigène toxique', tour: 'tgaz', arme: 1, niv: [
    { d: 13, cd: 3.2, r: 400, z: 84, tt: 5, n: 1, t: 'Lance des nuages de gaz qui empoisonnent.' },
    { d: 20, t: 'Poison +55 %.' }, { z: 113, t: 'Nuages 35 % plus larges.' }, { cd: 2.2, t: 'Cadence +45 %.' }, { suit: 1, tt: 8, t: 'Maximum : les nuages durent plus longtemps et poursuivent les ennemis.' }] },
  har: { nom: 'Harpon', tour: 'thar', arme: 1, niv: [
    { d: 30, cd: 2.6, r: 320, n: 1, dur: 3, choc: 40, t: 'Accroche un ennemi et le traîne. Il percute tout ce qu’il croise.' },
    { choc: 64, t: 'Collisions +60 %.' }, { n: 2, t: 'Deux câbles.' }, { dur: 4.5, gros: 1, t: 'Câbles renforcés : accroche aussi les gros engins.' }, { fin: 60, t: 'Maximum : la prise explose quand le câble lâche.' }] },
  dro: { nom: 'Ruche à drones', arme: 1, niv: [
    { d: 7, cd: .5, r: 360, n: 2, t: 'Deux drones harcèlent les ennemis autour du convoi.' },
    { d: 11, t: 'Dégâts +60 %.' }, { n: 4, t: 'Deux drones de plus.' }, { cd: .33, t: 'Cadence +50 %.' }, { n: 6, rec: 1, t: 'Maximum : six drones, qui rapportent aussi la ferraille.' }] },
  rep: { nom: 'Atelier mobile', niv: [
    { h: .9, t: 'Répare la cabine et les remorques en roulant.' },
    { h: 1.5, t: 'Réparation +65 %.' }, { h: 1.5, fix: 1, t: 'Les remorques en panne repartent deux fois plus vite.' }, { h: 2.4, t: 'Réparation +60 %.' }, { h: 3.4, sauve: 1, t: 'Maximum : te relève une fois de la mort.' }] },
  bou: { nom: 'Générateur de bouclier', niv: [
    { s: 30, t: 'Bulle qui absorbe 30 dégâts, puis se recharge.' },
    { s: 50, t: 'Capacité portée à 50.' }, { s: 50, vit: 1, t: 'Recharge deux fois plus vite.' }, { s: 80, t: 'Capacité portée à 80.' }, { s: 110, onde: 1, t: 'Maximum : la bulle explose en se brisant.' }] },
  aim: { nom: 'Grue magnétique', niv: [
    { m: 90, x: .1, t: 'Attire la ferraille de loin, XP +10 %.' },
    { x: .2, t: 'XP +20 %.' }, { pul: 1, t: 'Aspire tout le butin visible toutes les 15 s.' }, { m: 160, x: .3, t: 'Portée accrue, XP +30 %.' }, { lent: 1, x: .4, t: 'Maximum : ralentit les engins proches, XP +40 %.' }] }
};
const statsRem = (id, lv) => Object.assign({}, ...REM[id].niv.slice(0, lv));
const MAXREM = 12;
// Chaque partie ne propose que 8 remorques. Deux de ces paires y sont toujours, pour qu'un combo reste à portée.
const PAIRES = [['bar', 'fla'], ['bar', 'tes'], ['gat', 'fla'], ['gat', 'tes'], ['bar', 'can'], ['sci', 'fla'], ['bou', 'tes'], ['azo', 'can'], ['azo', 'roq'], ['azo', 'har'], ['gaz', 'fla'], ['gaz', 'tes'], ['aci', 'gat'], ['aci', 'dro'], ['dro', 'tes'], ['min', 'tes'], ['bar', 'azo']];
function arsenal() {
  const a = new Set(), p = [...PAIRES], prend = l => l.splice(floor(rnd(l.length)), 1)[0]; for (let i = 0; i < 2; i++) for (const id of prend(p)) a.add(id);
  const aide = Object.keys(REM).filter(i => !REM[i].arme), arme = Object.keys(REM).filter(i => REM[i].arme && !a.has(i));
  if (!aide.some(i => a.has(i))) a.add(pickOf(aide)); if (Math.random() < .5) a.add(pickOf(aide));
  while (a.size < 8) a.add(prend(arme)); return [...a];
}
const RARE = [{ n: 'Commun', k: 1 }, { n: 'Rare', k: 1.6 }, { n: 'Épique', k: 2.4 }];
const pc = (v, k) => Math.round(v * k);
const GLO = [
  { id: 'v8', nom: 'Moteur V8', t: k => `Vitesse +${pc(7, k)} % et direction +${pc(8, k)} %.`, f: (m, k) => { m.spd += .07 * k; m.turn += .08 * k; } },
  { id: 'bli', nom: 'Tôles soudées', t: k => `Cabine +${pc(25, k)} PV, remorques +${pc(20, k)} % PV.`, f: (m, k) => { const g = pc(25, k); S.cab.max += g; S.cab.hp += g; m.hpr += .2 * k; for (const r of S.rem) { const o = r.max; r.max = 60 * m.hpr; r.hp += r.max - o; } } },
  { id: 'cad', nom: 'Huile de guerre', t: k => `Toutes les armes tirent ${pc(10, k)} % plus vite.`, f: (m, k) => m.rate += .1 * k },
  { id: 'deg', nom: 'Poudre noire', t: k => `Tous les dégâts +${pc(12, k)} %.`, f: (m, k) => m.dmg += .12 * k },
  { id: 'por', nom: 'Longue-vue', t: k => `Portée des armes +${pc(12, k)} %.`, f: (m, k) => m.range += .12 * k },
  { id: 'buf', nom: 'Pare-buffle', t: k => `Percuter fait +${pc(50, k)} % de dégâts, et te blesse moins.`, f: (m, k) => { m.ram += .5 * k; m.ramRes = min(.8, m.ramRes + .15 * k); } },
  { id: 'nit', nom: 'Bonbonnes de nitro', t: k => `Réserve et recharge de nitro +${pc(30, k)} %.`, f: (m, k) => m.nitro += .3 * k },
  { id: 'cri', nom: 'Œil de tireur', t: k => `Chance de coup critique +${pc(6, k)} % (dégâts ×2,5).`, f: (m, k) => m.crit += .06 * k },
  { id: 'las', nom: 'Lasso de poussière', t: k => `Encerclement : dégâts +${pc(40, k)} %, trace +${pc(20, k)} %.`, f: (m, k) => { m.loop += .4 * k; m.loopL += .2 * k; } },
  { id: 'pou', nom: 'Poussière acide', t: k => `Ta traînée ronge et ralentit (${pc(9, k)} dégâts/s).`, f: (m, k) => m.dust += 9 * k },
  { id: 'gun', nom: 'Canon de toit', t: k => `La mitrailleuse de cabine fait +${pc(55, k)} % de dégâts.`, f: (m, k) => m.gun += .55 * k }
];
const ENN = {
  moto: { nom: 'Motard', hp: 13, v: 262, r: 12, d: 4, xp: 1, turn: 3.3 },
  jeep: { nom: 'Jeep', hp: 36, v: 235, r: 18, d: 5, xp: 3, turn: 2.5, tour: 'tjeep', tz: 14, tx: -11 },
  kami: { nom: 'Kamikaze', hp: 22, v: 252, r: 16, d: 14, xp: 2, turn: 2.3 },
  brute: { nom: 'Bélier', hp: 150, v: 195, r: 27, d: 11, xp: 8, turn: 1.7 },
  mort: { nom: 'Mortier', hp: 58, v: 215, r: 21, d: 6, xp: 5, turn: 2.1 },
  cuve: { nom: 'Cuve', hp: 330, v: 0, r: 34, d: 4, xp: 8, turn: 0 },
  elite: { nom: 'Porte-crânes', hp: 480, v: 206, r: 36, d: 13, xp: 25, turn: 1.9 }
};
const TBOSS = 240;
const besoinXP = l => Math.round(5 + l * 3 + l * l * .4);
