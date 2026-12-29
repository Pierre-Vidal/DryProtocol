"""Lire des .vox et écrire des scènes MagicaVoxel. Les briques et les modèles, eux, sont faits par MagicaVoxel et l'atelier.

Axes d'un fichier : x = gauche/droite, y = profondeur (l'avant regarde l'écran), z = haut. Le pivot est au milieu de la case centrale, au sol.
"""
import json
import struct
from pathlib import Path
import numpy as np

RACINE = Path(__file__).resolve().parent.parent
MATIERES = {
    'lum': {"_type": "_emit", "_weight": .8, "_emit": .8, "_flux": 2, "_ldr": 0},
    'met': {"_type": "_metal", "_weight": .55, "_metal": .55, "_rough": .35, "_spec": .5, "_ior": .3},
    'ver': {"_type": "_metal", "_weight": .8, "_metal": .8, "_rough": .08, "_spec": .5, "_ior": .3},
}


def _dico(d):
    out = struct.pack("<i", len(d))
    for paire in d.items():
        for s in paire:
            s = str(s).encode()
            out += struct.pack("<i", len(s)) + s
    return out


def _lit_dico(b):
    p, d = 4, {}
    for _ in range(struct.unpack_from("<i", b)[0]):
        kv = []
        for _ in range(2):
            n = struct.unpack_from("<i", b, p)[0]
            kv.append(b[p + 4:p + 4 + n].decode())
            p += 4 + n
        d[kv[0]] = kv[1]
    return d


def lit(chemin):
    """Le premier modèle d'un .vox : (grille de numéros, {numéro: '#rrggbb' et sa matière})."""
    b = Path(chemin).read_bytes()
    assert b[:4] == b"VOX "
    p, taille, g, pal, mat = 20, None, None, None, {}
    while p < len(b):
        cid, n, m = b[p:p + 4], *struct.unpack_from("<ii", b, p + 4)
        d = b[p + 12:p + 12 + n]
        if cid == b"SIZE" and taille is None:
            taille = struct.unpack("<iii", d)
        elif cid == b"XYZI" and g is None:
            v = np.frombuffer(d[4:], np.uint8).reshape(-1, 4)
            g = np.zeros(taille, np.uint8)
            g[v[:, 0], v[:, 1], v[:, 2]] = v[:, 3]
        elif cid == b"RGBA":
            pal = d
        elif cid == b"MATL":
            q = _lit_dico(d[4:])
            if q.get("_type") == "_emit":
                mat[struct.unpack_from("<i", d)[0]] = "+lum"
            elif q.get("_type") == "_metal":
                mat[struct.unpack_from("<i", d)[0]] = "+ver" if abs(float(q.get("_metal", q.get("_weight", .5))) - .8) < .01 else "+met"
        p += 12 + n + m
    return g, {i: '#' + pal[(i - 1) * 4:(i - 1) * 4 + 3].hex() + mat.get(i, '') for i in map(int, np.unique(g[g > 0]))}


def _bloc(cid, contenu=b"", enfants=b""):
    return cid + struct.pack("<ii", len(contenu), len(enfants)) + contenu + enfants


def ecrit_scene(chemin, objets):
    """objets : liste de (nom, ce que rend lit, (x, y, z)) ; la position est celle du pivot, au sol."""
    p = json.loads((RACINE / 'godot' / 'briques' / 'palette.json').read_text())
    cases = {c: 255 - i for i, c in enumerate(p['couleurs']) if c}
    libres = [i for i in range(255, 0, -1) if i not in cases.values()]
    uniques, ids = [], {}
    for _, modele, _ in objets:
        if id(modele) in ids:
            continue
        ids[id(modele)] = len(uniques)
        g, noms = modele
        vers = np.zeros(256, np.uint8)
        for i, c in noms.items():
            if c not in cases:                       # couleur propre à un modèle : une case vide, sinon la plus proche
                rgb = lambda c: [int(c[k:k + 2], 16) for k in (1, 3, 5)]
                cases[c] = libres.pop(0) if libres else cases[min(cases, key=lambda q: sum((a - b) ** 2 for a, b in zip(rgb(q), rgb(c))) + (q[7:] != c[7:]) * 9999)]
            vers[i] = cases[c]
        g = vers[g]
        q = np.concatenate([np.argwhere(g), g[g > 0][:, None]], axis=1).astype(np.uint8)
        uniques.append(_bloc(b"SIZE", struct.pack("<iii", *g.shape)) + _bloc(b"XYZI", struct.pack("<i", len(q)) + q.tobytes()))
    noeuds, enfants = b"", []
    for k, (nom, m, (x, y, z)) in enumerate(objets):
        t, s = 2 + k * 2, 3 + k * 2
        enfants.append(t)
        noeuds += _bloc(b"nTRN", struct.pack("<i", t) + _dico({"_name": nom}) + struct.pack("<iiii", s, -1, 0, 1) + _dico({"_t": f"{x} {y} {z + m[0].shape[2] // 2}"}))
        noeuds += _bloc(b"nSHP", struct.pack("<i", s) + _dico({}) + struct.pack("<ii", 1, ids[id(m)]) + _dico({}))
    racine = _bloc(b"nTRN", struct.pack("<i", 0) + _dico({}) + struct.pack("<iiii", 1, -1, -1, 1) + _dico({}))
    racine += _bloc(b"nGRP", struct.pack("<i", 1) + _dico({}) + struct.pack("<i", len(enfants)) + struct.pack(f"<{len(enfants)}i", *enfants))
    pal, matl = [bytes.fromhex(p['vide'][1:]) + b'\xff'] * 256, b""
    for c, i in cases.items():
        pal[i - 1] = bytes.fromhex(c[1:7]) + b'\xff'
        if c[7:]:
            matl += _bloc(b"MATL", struct.pack("<i", i) + _dico(MATIERES[c[8:]]))
    Path(chemin).write_bytes(b"VOX " + struct.pack("<i", 150) + _bloc(b"MAIN", b"", b"".join(uniques) + racine + noeuds + _bloc(b"RGBA", b"".join(pal)) + matl))
