// Recopie les réglages d'équilibrage de js/donnees.js dans Godot :  node outils/donnees_vers_godot.js
const fs = require('fs'), path = require('path'), r = path.join(__dirname, '..');
const src = fs.readFileSync(path.join(r, 'js/donnees.js'), 'utf8') + ';({ REM, PAIRES, ENN, RARE, MAXREM, TBOSS })';
const d = eval(src), g = (n, v) => `const ${n} := ${JSON.stringify(v, null, 1).replace(/\n\s{2,}/g, ' ').replace(/ \}/g, '}').replace(/^ /gm, '\t')}\n`;
fs.writeFileSync(path.join(r, 'godot/jeu/reglages.gd'), `class_name Reglages
extends RefCounted
## Valeurs d'équilibrage, recopiées de js/donnees.js par outils/donnees_vers_godot.js.
## niv : chaque niveau ajoute ou remplace des valeurs du précédent. d = dégâts, cd = délai entre deux tirs, r = portée, n = nombre, z = zone.

` + Object.entries(d).map(([k, v]) => g(k, v)).join('\n'));
