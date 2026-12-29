"""Génère les .vox qui ne sont pas faits de briques (ennemis, zombies, décor, icônes), puis relit tout pour vérifier la symétrie.
Les modèles faits de briques (camion, wagons, tourelles, boss) appartiennent à l'atelier : godot/assemblages.

    py outils/generer.py                  tout
    py outils/generer.py cab gat bosst    seulement certains modèles
    options : --copie DOSSIER   copie aussi les fichiers dans MagicaVoxel (n'écrase jamais un fichier que tu as retouché)
              --force           réécrit aussi les modèles retouchés à la main dans godot/modeles
"""
import hashlib, json, shutil, sys
from pathlib import Path
import numpy as np
import modeles as M
import voxel as V

RACINE = Path(__file__).resolve().parent.parent
SORTIE = RACINE / 'godot' / 'modeles'
JOURNAL = Path(__file__).with_name('empreintes.json')     # empreinte de chaque fichier généré : sert à repérer tes retouches

empreinte = lambda p: hashlib.sha1(Path(p).read_bytes()).hexdigest()


def scenes(g):
    """Scènes MagicaVoxel assemblées : le convoi complet, et le boss."""
    def convoi(lv):
        objs, y = [('camion', g['cab'], (0, 0, 0)), ('mitrailleuse', g['tgun'], (0, 9, 34))], 0
        for i in M.REMORQUES:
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
    args = sys.argv[1:]
    force = '--force' in args
    copie = Path(args[args.index('--copie') + 1]) if '--copie' in args else None
    choix = [a for a in args if not a.startswith('--') and (not copie or Path(a) != copie)]
    atelier = {(cat, n) for cat, l in M.CATALOGUE.items() for n in l if (RACINE / 'godot' / 'assemblages' / cat / f'{n}.json').exists()}
    g = {n: V.lit_commun(SORTIE / cat / f'{n}.vox') if (cat, n) in atelier else f().grille() for cat, l in M.CATALOGUE.items() for n, f in l.items()}
    anciennes = json.loads(JOURNAL.read_text()) if JOURNAL.exists() else {}
    faits, gardes = [], []

    def pose(chemin, ecriture):
        cle = chemin.relative_to(SORTIE).as_posix()
        if chemin.exists() and not force and empreinte(chemin) != anciennes.get(cle):
            gardes.append(cle)
            return
        chemin.parent.mkdir(parents=True, exist_ok=True)
        ecriture(chemin)
        anciennes[cle] = empreinte(chemin)
        faits.append(chemin)

    for cat, l in M.CATALOGUE.items():
        for n in l:
            if (cat, n) not in atelier and (not choix or n in choix):
                pose(SORTIE / cat / f'{n}.vox', lambda p, n=n: V.ecrit(p, g[n]))
    for n, o in scenes(g).items():
        if not choix or n in choix:
            pose(SORTIE / 'scenes' / f'{n}.vox', lambda p, o=o: V.ecrit_scene(p, o))
    JOURNAL.write_text(json.dumps(anciennes, indent=0, sort_keys=True))

    # --- vérification, sur les fichiers relus ---
    fautes, voulues = [], []
    for cat, l in M.CATALOGUE.items():
        for n in l:
            a = V.lit(SORTIE / cat / f'{n}.vox')
            if not np.array_equal(a, a[::-1]):
                (voulues if (cat, n) in atelier else fautes).append(n)
    total = sum(len(l) for l in M.CATALOGUE.values())
    print(f'{len(faits)} fichiers écrits, {total} modèles relus, {len(V.PAL.liste)} couleurs')
    print('symétrie gauche/droite :', 'parfaite sur tous les modèles' if not fautes else f'FAUTE sur {fautes}')
    if voulues:
        print("pas symétriques, choisi dans l'atelier :", ', '.join(voulues))
    if gardes:
        print('retouchés à la main, donc laissés tels quels :', ', '.join(gardes))
    if copie:
        n = 0
        for p in SORTIE.rglob('*.vox'):
            q = copie / p.relative_to(SORTIE)
            cle = p.relative_to(SORTIE).as_posix()
            if q.exists() and empreinte(q) not in (empreinte(p), anciennes.get('copie/' + cle)):
                print('  gardé (retouché dans MagicaVoxel) :', q.name)
                continue
            q.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, q)
            anciennes['copie/' + cle] = empreinte(q)
            n += 1
        JOURNAL.write_text(json.dumps(anciennes, indent=0, sort_keys=True))
        print(f'{n} fichiers copiés dans {copie}')
    return 1 if fautes else 0


if __name__ == '__main__':
    sys.exit(main())
