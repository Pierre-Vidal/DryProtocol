"""Fabrique la première version des briques (godot/briques/*.vox) et des assemblages (godot/assemblages/*.json) à partir de modeles.py.

    python outils/briques.py            crée ce qui manque, ne touche jamais à une brique ou un assemblage qui existe déjà
    python outils/briques.py --force    repart de zéro (efface tes retouches)

Une brique dessinée avec les couleurs repères (violet, vert, rose) prend la couleur, le liseré et la finition du modèle qui l'utilise.
"""
import json, sys
from pathlib import Path
import numpy as np
import modeles as M
import voxel as V

GODOT = Path(__file__).resolve().parent.parent / 'godot'
P1, P2, FIN = M.P1, M.P2, M.FIN
NUANCES = (1, 1.22, .86, .72, .66)

briques = {}


def brique(nom, cote, g):
    """Range une brique, recadrée au plus juste. Rend son nom et sa position [côté, profondeur, hauteur], axes du .vox."""
    x, y, z = np.nonzero(g)
    x0, x1, y1, z0, z1 = x.min(), x.max() + 1, y.max() + 1, z.min(), z.max() + 1
    d = g[x0:x1, :y1, z0:z1]
    if cote:
        s0 = y.min()
        a = d[:, s0:]
    else:
        a, s0 = np.concatenate([d[:, ::-1], d], axis=1), -y1
    a = a.transpose(1, 0, 2)[:, ::-1]              # axes du fichier : côté, profondeur (avant devant), hauteur
    v0 = -(x1 - V.AX)
    assert nom not in briques or np.array_equal(briques[nom], a), f'deux formes différentes pour {nom}'
    briques[nom] = a
    return nom, [int(s0 + a.shape[0] // 2), int(v0 + a.shape[1] // 2), int(z0)]


def taille(n, k):
    """Même règle que l'atelier : une largeur paire reste paire, le milieu ne bouge pas."""
    return [max(1, int(k + .5)) if v == 1 else max(2, 2 * int(v * k / 2 + .5)) if v % 2 == 0 else max(1, 2 * int((v * k - 1) / 2 + .5) + 1) for v in n]


def couleur(c):
    """Le nom exact de cette couleur dans la palette (deux nuances voisines y sont confondues)."""
    rgb, mat = V.PAL.liste[255 - V.PAL(c)]
    return '#%02x%02x%02x' % rgb + ('+' + mat if mat else '')


def pieces(m):
    m._range()
    out = []
    for p in m.pieces:
        if isinstance(p, tuple):
            n, pos = brique(*p)
            out.append({'brique': n, 'pos': pos})
            continue
        t = briques[p['brique']].shape
        axes = p['axes'] or [1, 2, 3]
        t = taille([t[abs(a) - 1] for a in axes], p['taille'])
        c = p['bord'] + t[0] / 2 if p['bord'] is not None else p['y']
        coin = lambda milieu, n: int(np.floor(milieu - n / 2 + .5))
        pos = [coin(c, t[0]) + t[0] // 2, coin(-p['x'], t[1]) + t[1] // 2, int(p['z'])]
        if p['bord'] is None and p['y'] == 0:
            pos[0] = 0
        q = {'brique': p['brique'], 'pos': pos}
        if p['axes']:
            q['axes'] = axes
        if p['taille'] != 1:
            q['taille'] = round(p['taille'], 3)
        if p['couleurs']:
            q['couleurs'] = {couleur(a): b for a, b in p['couleurs'].items()}
        out.append(q)
    return out


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    force = '--force' in sys.argv
    for s in [M.teinte(P1, k) for k in NUANCES] + [P2, FIN]:
        if s not in V.PAL.cles:
            V.PAL.ajoute(s)
    A, toutes, num = {}, {}, [0]                   # assemblages, pièces complètes de chacun

    def pose(nom, l, *parents, **autres):
        """Avec des parents, on n'écrit que ce qui change."""
        herite = [p for q in parents for p in toutes[q]]
        r = {'parents': list(parents)} if parents else {}
        r.update(autres)
        if nom in M.PEINTURES:
            r['peinture'] = (M.PEINTURES[nom] + [None] * 3)[:3]
        reste, sans = list(l), []
        for p in herite:
            q = {k: v for k, v in p.items() if k != 'id'}
            if q in reste:
                reste.remove(q)
            else:
                sans.append(p['id'])
        if sans:
            r['sans'] = sans
        neuves = []
        for p in reste:
            num[0] += 1
            neuves.append({'id': num[0], **p})
        r['pieces'] = neuves
        A[nom] = r
        toutes[nom] = [p for p in herite if p['id'] not in sans] + neuves

    for m in M.communes():
        pieces(m)
    pose('wagons/base', pieces(M.base(P1, P2)), peinture=['#8c6a2f', '#e0b040', None])
    n3 = pieces(M.blinde(V.Modele(), 3))
    pose('wagons/_niveau3', n3, sur='wagons/base')
    pose('wagons/_niveau5', n3 + pieces(M.blinde(V.Modele(), 5)), 'wagons/_niveau3', sur='wagons/base', peinture=[None, None, M.OR])
    for i, (c, c2, _) in M.REMORQUES.items():
        pose(f'wagons/{i}1', pieces(M.remorque(i)), 'wagons/base', peinture=[c, c2, None])
        for n in (3, 5):                            # le blindage est commun : changé une fois, changé sur les 16 wagons
            pose(f'wagons/{i}{n}', [{k: v for k, v in p.items() if k != 'id'} for q in (f'wagons/{i}1', f'wagons/_niveau{n}') for p in toutes[q]], f'wagons/{i}1', f'wagons/_niveau{n}')
    for i, f in M.TOURELLES.items():
        pose(f'tourelles/{i}1', pieces(f(1)))
        pose(f'tourelles/{i}3', pieces(f(3)), f'tourelles/{i}1')
        pose(f'tourelles/{i}5', pieces(f(5)), f'tourelles/{i}3', peinture=[None, None, M.OR])
    commun = [p for p in pieces(M.bossw('g')) if p['brique'].split('/')[-1] in ('base_wagon', 'roue_leviathan', 'feu_rouge', 'grand_pic')]
    pose('boss/_base', commun)                     # le _ : sert seulement de point de départ, aucun modèle fabriqué
    for k in 'gmfn':
        pose(f'boss/bossw{k}', pieces(M.bossw(k)), 'boss/_base')
    for cat, l in M.CATALOGUE.items():
        for n, f in l.items():
            nom = f'{cat}/{n}'
            pose(nom, pieces(f()), *([M.PARENTS[nom]] if nom in M.PARENTS else []))
    # la maison b : mêmes pièces que la a, fenêtres éteintes et auvent bleu
    r = A['aventure/maisonb']
    for p in [p for p in toutes['aventure/maisona'] if p['brique'].endswith(('/fenetre', '/auvent'))]:
        num[0] += 1
        r.setdefault('sans', []).append(p['id'])
        r['pieces'].append({**p, 'id': num[0], 'couleurs': {couleur(M.L_AMBRE): M.NOIR} if p['brique'].endswith('fenetre') else {couleur('#b2371c'): '#2f6e6c'}})

    # pièces détachées en plus, prêtes à poser
    def seule(nom, f, cote=0):
        m = V.Modele().br(nom, cote)
        f(m)
        pieces(m)
    seule('pieces/lumieres/lampe_cyan', lambda m: m.cz(0, 0, 3, 0, 2, M.ACIER_S).el(0, 0, 3, 2.4, 2.4, 3, M.L_CYAN))
    seule('pieces/lumieres/lampe_verte', lambda m: m.cz(0, 0, 3, 0, 2, M.ACIER_S).el(0, 0, 3, 2.4, 2.4, 3, M.L_VERT))
    seule('pieces/lumieres/rampe_de_phares', lambda m: [m.b(0, 2, 0, 11, 0, 2, M.ACIER_S)] + [m.b(0, 3, y, y + 3, 2, 5, M.L_PHARE) for y in (0, 4, 8)])
    seule('pieces/details/drapeau', lambda m: m.b(0, 1, 0, 1, 0, 22, M.BOIS_S).b(-9, 0, 0, 1, 14, 22, M.DANGER).b(-6, -3, 0, 1, 17, 19, M.OS))
    seule('pieces/details/chaine', lambda m: [m.b(x, x + 3, 0, 1, 0, 1, M.ACIER if x % 6 else M.ACIER_S) for x in range(-9, 9, 3)])
    seule('pieces/roues/roue_de_secours', lambda m: m.cz(0, 0, 6, 0, 4, M.PNEU).cz(0, 0, 3, 3, 4, M.JANTE).cz(0, 0, 1, 3, 5, M.ROUILLE))
    seule('pieces/pics/pic_debout', lambda m: [m.cz(0, 0, 2.4 * (1 - z / 9) + .3, z, z + 1, M.OS) for z in range(9)])
    seule('pieces/pics/rangee_de_pics', lambda m: [m.b(-12, 12, 0, 1, 0, 2, M.ACIER_S)] + [m.cz(x, 0, 1.9 * (1 - z / 7) + .3, z + 1, z + 2, M.ACIER_C) for x in range(-9, 12, 6) for z in range(7)])
    seule('pieces/blindage/grille', lambda m: [m.b(-10, 10, 0, 1, 0, 12, M.ACIER_S)] + [m.b(x, x + 2, 0, 1, 1, 11, 0) for x in range(-9, 9, 3)], 1)
    for n, l, p, h in (('bloc_2', 2, 1, 2), ('bloc_4', 4, 2, 4), ('bloc_8', 8, 4, 8), ('barre_16', 16, 1, 2), ('plaque_16', 16, 8, 1)):
        seule('blocs/' + n, lambda m: m.b(-l // 2, l // 2, 0, p, 0, h, P1))

    f = GODOT / 'briques' / 'palette.json'
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(json.dumps({'fond': ['#%02x%02x%02x' % c[:3] for c in V._palette_defaut()],
                             'couleurs': ['#%02x%02x%02x' % rgb + ('+' + m if m else '') for rgb, m in V.PAL.liste]}, indent=0) + '\n', newline='\n')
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
        corps = ',\n'.join('\t\t' + json.dumps(p, ensure_ascii=False) for p in r.pop('pieces'))
        f.write_text('{\n' + ''.join(f'\t{json.dumps(k)}: {json.dumps(v, ensure_ascii=False)},\n' for k, v in r.items()) + '\t"pieces": [\n' + corps + '\n\t]\n}\n', encoding='utf8', newline='\n')
        faits += 1
    (GODOT / 'briques' / '.gdignore').touch()
    (GODOT / 'assemblages' / '.gdignore').touch()
    print(len(briques), 'briques,', len(A), 'assemblages :', faits, 'écrits,', gardes, 'déjà là (non touchés),', len(V.PAL.liste), 'couleurs')


main()
