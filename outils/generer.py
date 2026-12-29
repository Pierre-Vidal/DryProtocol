"""Assemble les trois scènes MagicaVoxel (convois complets et Léviathan) à partir des modèles du jeu, puis relit tous les modèles pour vérifier la symétrie.
Les modèles eux-mêmes appartiennent à l'atelier : godot/briques et godot/assemblages.

    python outils/generer.py            n'écrase jamais une scène que tu as retouchée
    python outils/generer.py --force    réécrit aussi celles-là
"""
import hashlib, json, sys
from pathlib import Path
import numpy as np
import voxel as V

RACINE = Path(__file__).resolve().parent.parent
SORTIE = RACINE / 'godot' / 'modeles'
WAGONS = 'gat can fla sci roq tes min rep bou aim bar azo aci gaz har dro'.split()       # l'ordre du convoi
JOURNAL = Path(__file__).with_name('empreintes.json')     # empreinte de chaque scène générée : sert à repérer tes retouches

empreinte = lambda p: hashlib.sha1(Path(p).read_bytes()).hexdigest()


def scenes(g):
    """Scènes MagicaVoxel assemblées : le convoi complet, et le boss."""
    def convoi(lv):
        objs, y = [('camion', g['cab'], (0, 0, 0)), ('mitrailleuse', g['tgun'], (0, 9, 34))], 0
        for i in WAGONS:
            y += 68
            objs.append((i, g[f'{i}{lv}'], (0, y, 0)))
            if f't{i}{lv}' in g:
                objs.append((f'tourelle {i}', g[f't{i}{lv}'], (0, y - 4, 17)))
        return [(n, a, (x, yy - y // 2, z)) for n, a, (x, yy, z) in objs]
    boss, y = [('tete', g['bosst'], (0, 0, 0))], 20
    for k in 'gmfng':
        y += 100
        boss.append((f'wagon {k}', g[f'bossw{k}'], (0, y, 0)))
        if k in 'gf':
            boss.append(('tourelle', g['tboss'], (0, y, 34 if k == 'g' else 40)))
    return {'_convoi_niveau1': convoi(1), '_convoi_niveau5': convoi(5), '_leviathan': boss}


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    force = '--force' in sys.argv
    g, bancals, pairs = {}, [], []
    for f in sorted(SORTIE.rglob('*.vox')):
        if f.parent.name == 'scenes':
            continue
        g[f.stem] = V.lit(f)
        a = g[f.stem][0]
        if a.shape[0] % 2 == 0:
            pairs.append(f.stem)
        if not np.array_equal(a, a[::-1]):
            bancals.append(f.relative_to(SORTIE).as_posix())
    anciennes = json.loads(JOURNAL.read_text()) if JOURNAL.exists() else {}
    faits, gardes = 0, []
    for n, o in scenes(g).items():
        f = SORTIE / 'scenes' / f'{n}.vox'
        if f.exists() and not force and empreinte(f) != anciennes.get(n):
            gardes.append(n)
            continue
        f.parent.mkdir(parents=True, exist_ok=True)
        V.ecrit_scene(f, o)
        anciennes[n] = empreinte(f)
        faits += 1
    JOURNAL.write_text(json.dumps(anciennes, indent=0, sort_keys=True) + '\n', newline='\n')
    print(f'{faits} scènes écrites, {len(g)} modèles relus')
    print('symétrie gauche/droite :', 'parfaite sur tous les modèles' if not bancals else 'pas symétriques : ' + ', '.join(bancals))
    print('largeur impaire :', 'partout' if not pairs else 'sauf ' + ', '.join(pairs))
    if gardes:
        print('scènes retouchées à la main, laissées telles quelles :', ', '.join(gardes))


if __name__ == '__main__':
    main()
