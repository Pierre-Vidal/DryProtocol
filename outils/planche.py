"""Planche d'aperçu rapide, sans Blender ni Godot :  py outils/planche.py sortie.png zoom colonnes wagons/fla1 camion/cab ...  (! à la fin : vu de derrière)"""
import sys
import numpy as np
from PIL import Image, ImageDraw
from pathlib import Path
import voxel as V

MODELES = Path(__file__).resolve().parent.parent / 'godot' / 'modeles'


def rendu(modele, zoom=3, dos=False):
    """Vue isométrique 3/4 avant : trois faces par voxel, ombrées, avec une occlusion simple."""
    g, noms = modele
    if dos:
        g = g[:, ::-1]
    pal = np.zeros((256, 3))
    lum = np.zeros(256, bool)
    for k, c in noms.items():
        pal[k] = [int(c[i:i + 2], 16) for i in (1, 3, 5)]
        lum[k] = c.endswith('lum')
    p = np.pad(g, 1)
    x, y, z = np.nonzero(p)
    vis = (p[x, y, z + 1] == 0) | (p[x + 1, y, z] == 0) | (p[x, y - 1, z] == 0)
    x, y, z = x[vis], y[vis], z[vis]
    o = np.argsort(x - y + z, kind='stable')
    x, y, z = x[o], y[o], z[o]
    a, b, h = zoom, zoom * .5, zoom * 1.05
    sx, sy = (x + y) * a, (x - y) * b - z * h
    sx, sy = sx - sx.min() + 6, sy - sy.min() + 6 + h
    im = Image.new('RGB', (int(sx.max() + 3 * a + 6), int(sy.max() + 3 * b + h + 6)), (214, 150, 92))
    d = ImageDraw.Draw(im)
    plein = p > 0
    for X, Y, x, y, z in zip(sx, sy, x, y, z):
        c, l = pal[p[x, y, z]], lum[p[x, y, z]]
        f = lambda k: tuple(int(min(255, v * (1.05 if l else k))) for v in c)
        if not plein[x, y, z + 1]:
            n = plein[x - 1:x + 2, y - 1:y + 2, z + 1].sum() if z + 1 < p.shape[2] else 0
            d.polygon([(X, Y), (X + a, Y - b), (X + 2 * a, Y), (X + a, Y + b)], fill=f(1.12 - .06 * min(n, 6)))
        if not plein[x, y - 1, z]:
            n = plein[x - 1:x + 2, y - 1, z - 1:z + 2].sum()
            d.polygon([(X, Y), (X + a, Y + b), (X + a, Y + b + h), (X, Y + h)], fill=f(.84 - .05 * min(n, 6)))
        if not plein[x + 1, y, z]:
            n = plein[x + 1, y - 1:y + 2, z - 1:z + 2].sum()
            d.polygon([(X + a, Y + b), (X + 2 * a, Y), (X + 2 * a, Y + h), (X + a, Y + b + h)], fill=f(.6 - .04 * min(n, 6)))
    return im


def planche(noms, chemin, zoom=3, cols=4):
    ims = [(n, rendu(V.lit(MODELES / (n.rstrip('!') + '.vox')), zoom, n.endswith('!'))) for n in noms]
    w, h = max(i.width for _, i in ims) + 8, max(i.height for _, i in ims) + 22
    out = Image.new('RGB', (w * cols, h * -(-len(ims) // cols)), (214, 150, 92))
    d = ImageDraw.Draw(out)
    for k, (n, i) in enumerate(ims):
        X, Y = k % cols * w, k // cols * h
        out.paste(i, (X + (w - i.width) // 2, Y + h - i.height))
        d.text((X + 6, Y + 4), n, fill=(40, 16, 8))
    out.save(chemin)


if __name__ == '__main__':
    a = sys.argv[1:]
    planche(a[3:], a[0], float(a[1]), int(a[2]))
