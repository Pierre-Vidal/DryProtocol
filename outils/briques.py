"""Découpe les modèles de modeles.py en briques (godot/briques/*.vox) et en assemblages (godot/assemblages/*.json).

    python outils/briques.py            crée ce qui manque, ne touche jamais à une brique ou un assemblage qui existe déjà
    python outils/briques.py --force    repart de zéro (efface tes retouches)

Une brique dessinée avec les deux couleurs repères (violet et vert) prend les couleurs du modèle qui l'utilise.
"""
import json, sys
from pathlib import Path
import numpy as np
import modeles as M
import voxel as V

GODOT = Path(__file__).resolve().parent.parent / 'godot'
P1, P2 = '#c86bd6', '#37e06e'                      # repères : couleur principale, couleur du liseré
NUANCES = (1, 1.22, .86, .72, .66)

briques, noms = {}, {}


def brique(nom, cote, g):
    """Range une brique, recadrée au plus juste. Rend son nom et sa position [côté, profondeur, hauteur], axes du .vox."""
    x, y, z = np.nonzero(g)
    x0, x1, y1, z0, z1 = x.min(), x.max() + 1, y.max() + 1, z.min(), z.max() + 1
    d = g[x0:x1, :y1, z0:z1]
    if cote:
        y0 = y.min()
        a, s0 = d[:, y0:], y0
    else:
        a, s0 = np.concatenate([d[:, ::-1], d], axis=1), -y1
    a = a.transpose(1, 0, 2)[:, ::-1]              # axes du fichier : côté, profondeur (avant devant), hauteur
    v0 = -(x1 - V.AX)
    cle = (a.shape, a.tobytes())
    base, k = nom, 1
    while nom in briques and noms[nom] != cle:     # même nom, forme différente : variante
        k += 1
        nom = f'{base}_{k}'
    briques[nom], noms[nom] = a, cle
    return nom, [int(s0 + a.shape[0] // 2), int(v0 + a.shape[1] // 2), int(z0)]


def pieces(m):
    m._range()
    out = []
    for nom, cote, g in m.pieces:
        n, pos = brique(nom, cote, g)
        out.append({'brique': n, 'pos': pos})
    return out


def recette(l, parent=(), parent_l=(), **autres):
    """Avec des parents, on n'écrit que ce qui change."""
    r = dict(autres)
    if parent:
        r['parents'] = list(parent)
        reste, sans = list(l), []
        for p in parent_l:
            q = {k: v for k, v in p.items() if k != 'id'}
            if q in reste:
                reste.remove(q)
            else:
                sans.append(p['id'])
        if sans:
            r['sans'] = sans
        l = reste
    return r, l


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    force = '--force' in sys.argv
    for s in [M.teinte(P1, k) for k in NUANCES] + [P2]:
        if s not in V.PAL.cles:
            V.PAL.ajoute(s)
    f = GODOT / 'briques' / 'palette.json'
    if not f.exists():
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(json.dumps({'fond': ['#%02x%02x%02x' % c[:3] for c in V._palette_defaut()],
                                 'couleurs': ['#%02x%02x%02x' % rgb + ('+' + m if m else '') for rgb, m in V.PAL.liste]}, indent=0), newline='\n')
    A, toutes, num = {}, {}, [0]                   # assemblages, pièces complètes de chacun

    def pose(nom, l, *parent, **autres):
        herite = [p for q in parent for p in toutes[q]]
        r, neuves = recette(l, parent, herite, **autres)
        neuves = [{'id': (num.__setitem__(0, num[0] + 1), num[0])[1], **p} for p in neuves]
        r['pieces'] = neuves
        A[nom] = r
        toutes[nom] = [p for p in herite if p['id'] not in r.get('sans', ())] + neuves

    b = pieces(M.base(P1, P2))
    pose('wagons/base', b, peinture=['#8c6a2f', '#e0b040'])
    for n in (3, 5):                                # le blindage est commun : changé une fois, changé sur les 16 wagons
        pose(f'wagons/_niveau{n}', pieces(M.blinde(V.Modele(), n)), sur='wagons/base')
    for i, (c, c2, _) in M.REMORQUES.items():
        M.REMORQUES[i] = (P1, P2, _)
        pose(f'wagons/{i}1', pieces(M.remorque(i, 1)), 'wagons/base', peinture=[c, c2])
        for n in (3, 5):
            pose(f'wagons/{i}{n}', pieces(M.remorque(i, n)), f'wagons/{i}1', f'wagons/_niveau{n}')
        M.REMORQUES[i] = (c, c2, _)
    for i, f in M.TOURELLES.items():
        pose(f'tourelles/{i}1', pieces(f(1)))
        for n in (3, 5):
            pose(f'tourelles/{i}{n}', pieces(f(n)), f'tourelles/{i}1')
    pose('camion/cab', pieces(M.cab()))
    pose('camion/tgun', pieces(M.tgun()))
    pose('ennemis/tjeep', pieces(M.tjeep()))
    pose('boss/tboss', pieces(M.tboss()))
    commun = [p for p in pieces(M.bossw('g')) if p['brique'].split('/')[-1] in ('base_leviathan', 'roue_leviathan', 'grand_pic')]
    pose('boss/_base', commun)                     # le _ : sert seulement de point de départ, aucun modèle fabriqué
    for k in 'gmfn':
        pose(f'boss/bossw{k}', pieces(M.bossw(k)), 'boss/_base')

    # pièces détachées en plus, prêtes à poser
    def seule(nom, f, cote=0):
        m = V.Modele().br(nom, cote)
        f(m)
        pieces(m)
    seule('lumieres/phare', lambda m: m.b(0, 2, 0, 3, 0, 4, M.ACIER_S).b(2, 4, 0, 3, 1, 4, M.L_PHARE))
    seule('lumieres/lampe_cyan', lambda m: m.cz(0, 0, 3, 0, 2, M.ACIER_S).el(0, 0, 3, 2.4, 2.4, 3, M.L_CYAN))
    seule('lumieres/lampe_verte', lambda m: m.cz(0, 0, 3, 0, 2, M.ACIER_S).el(0, 0, 3, 2.4, 2.4, 3, M.L_VERT))
    seule('lumieres/rampe_de_phares', lambda m: [m.b(0, 2, 0, 11, 0, 2, M.ACIER_S)] + [m.b(0, 3, y, y + 3, 2, 5, M.L_PHARE) for y in (0, 4, 8)])
    seule('details/crane', lambda m: m.b(-5, 5, 0, 5, 0, 1, M.NOIR).crane(0, 0))
    seule('details/drapeau', lambda m: m.b(0, 1, 0, 1, 0, 22, M.BOIS_S).b(-9, 0, 0, 1, 14, 22, M.DANGER).b(-6, -3, 0, 1, 17, 19, M.OS))
    seule('details/pneu_de_secours', lambda m: m.cz(0, 0, 6, 0, 4, M.PNEU).cz(0, 0, 3, 3, 4, M.JANTE).cz(0, 0, 1, 3, 5, M.ROUILLE))
    seule('details/chaine', lambda m: [m.b(x, x + 3, 0, 1, 0, 1, M.ACIER if x % 6 else M.ACIER_S) for x in range(-9, 9, 3)])
    seule('pics/pic_debout', lambda m: [m.cz(0, 0, 2.4 * (1 - z / 9) + .3, z, z + 1, M.OS) for z in range(9)])
    seule('pics/rangee_de_pics', lambda m: [m.b(-12, 12, 0, 1, 0, 2, M.ACIER_S)] + [m.cz(x, 0, 1.9 * (1 - z / 7) + .3, z + 1, z + 2, M.ACIER_C) for x in range(-9, 12, 6) for z in range(7)])
    seule('blindage/grille', lambda m: [m.b(-10, 10, 0, 1, 0, 12, M.ACIER_S)] + [m.b(x, x + 2, 0, 1, 1, 11, 0) for x in range(-9, 9, 3)], 1)
    for n, l, p, h in (('bloc_2', 2, 1, 2), ('bloc_4', 4, 2, 4), ('bloc_8', 8, 4, 8), ('barre_16', 16, 1, 2), ('plaque_16', 16, 8, 1)):
        seule('blocs/' + n, lambda m: m.b(-l // 2, l // 2, 0, p, 0, h, P1))

    faits = gardes = 0
    for n, a in briques.items():
        f = GODOT / 'briques' / f'{n}.vox'
        if f.exists() and not force:
            gardes += 1
            continue
        f.parent.mkdir(parents=True, exist_ok=True)
        V.ecrit(f, a)
        faits += 1
    for n, r in A.items():
        f = GODOT / 'assemblages' / f'{n}.json'
        if f.exists() and not force:
            gardes += 1
            continue
        f.parent.mkdir(parents=True, exist_ok=True)
        tete = {k: v for k, v in r.items() if k != 'pieces'}
        lignes = ',\n'.join('\t\t' + json.dumps(p, ensure_ascii=False) for p in r['pieces'])
        f.write_text('{\n' + ''.join(f'\t{json.dumps(k)}: {json.dumps(v, ensure_ascii=False)},\n' for k, v in tete.items()) + '\t"pieces": [\n' + lignes + '\n\t]\n}\n', encoding='utf8', newline='\n')
        faits += 1
    (GODOT / 'briques' / '.gdignore').touch()
    (GODOT / 'assemblages' / '.gdignore').touch()
    print(len(briques), 'briques,', len(A), 'assemblages :', faits, 'écrits,', gardes, 'déjà là (non touchés)')


main()
