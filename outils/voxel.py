"""Atelier voxel : on ne modélise que la moitié d'un objet, l'autre est sa copie miroir.
La symétrie gauche / droite est donc exacte au voxel près, par construction.

Axes de travail (ceux du jeu)      : x vers l'avant, y du centre vers le côté (toujours >= 0), z vers le haut.
Axes dans le fichier MagicaVoxel   : x = gauche/droite, y = profondeur (l'avant regarde l'écran), z = haut.
Le pivot est le centre de la boîte, au sol. Un voxel = une unité du jeu.
"""
import json
import struct
from pathlib import Path
import numpy as np

AX, AY, AZ = 128, 64, 128          # demi-longueur, demi-largeur, hauteur de l'atelier
_X = np.arange(-AX, AX) + .5
_Y = np.arange(AY) + .5
_Z = np.arange(AZ) + .5


ECART = 13          # distance RVB sous laquelle deux couleurs sont confondues


# ---------------- une seule palette pour tout le jeu ----------------
class Palette:
    """Toutes les couleurs du projet, partagées par tous les fichiers : on peut mélanger les modèles
    dans une même scène MagicaVoxel sans conflit. Elles sont rangées en haut (255, 254, ...)."""

    def __init__(self):
        self.cles, self.liste = {}, []
        # l'ordre des couleurs est figé (partagé avec l'atelier Godot) : les anciens fichiers restent valables
        f = Path(__file__).resolve().parent.parent / 'godot' / 'briques' / 'palette.json'
        for spec in json.loads(f.read_text())['couleurs'] if f.exists() else []:
            self.ajoute(spec)

    def ajoute(self, spec):
        """Range une couleur dans la première case libre, sans chercher de nuance voisine."""
        h, _, mat = spec.partition('+')
        self.liste.append((tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)), mat))
        self.cles[spec] = 256 - len(self.liste)
        return self.cles[spec]

    def __call__(self, spec):
        """'#rrggbb', suivi au besoin d'une matière : '+lum' (lumineux), '+met' (métal), '+ver' (verre)."""
        if spec in (0, None):
            return 0
        if spec not in self.cles:
            h, _, mat = spec.partition('+')
            rgb = tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
            for k, (q, m) in enumerate(self.liste):          # une nuance presque identique existe déjà : on la reprend
                if m == mat and sum((a - b) ** 2 for a, b in zip(q, rgb)) < ECART ** 2:
                    self.cles[spec] = 255 - k
                    return 255 - k
            assert len(self.liste) < 215, "palette pleine : il faut garder les 40 cases du bas"
            self.liste.append((rgb, mat))
            self.cles[spec] = 256 - len(self.liste)
        return self.cles[spec]


PAL = Palette()


def teinte(c, k):
    """Plus sombre (k < 1) ou plus clair (k > 1), en gardant la matière."""
    h, plus, mat = c.partition('+')
    v = [int(h[i:i + 2], 16) for i in (1, 3, 5)]
    v = [a * k if k < 1 else a + (255 - a) * (k - 1) for a in v]
    return '#%02x%02x%02x' % tuple(int(round(min(255, a))) for a in v) + plus + mat


# ---------------- le modèle ----------------
class Modele:
    def __init__(self):
        self.g = np.zeros((AX * 2, AY, AZ), np.uint8)
        self.pieces = []            # briques déjà terminées : (nom, posée d'un seul côté, grille)
        self.nom = None

    def br(self, nom, cote=0):
        """Ce qui suit est une nouvelle brique, dessinée à part. cote=1 : pièce de côté, recopiée en miroir."""
        self._range()
        self.nom, self.cote, self.g = nom, cote, np.zeros_like(self.g)
        return self

    def _range(self):
        if self.nom:
            self.pieces.append((self.nom, self.cote, self.g))
        self.nom = None

    def entier(self):
        """La grille complète : les briques posées l'une après l'autre, la dernière gagne."""
        if not self.pieces and not self.nom:
            return self.g
        self._range()
        t = np.zeros_like(self.g)
        for _, _, g in self.pieces:
            t[g > 0] = g[g > 0]
        return t

    def _bornes(self, x0, x1, y0, y1, z0, z1):
        f = lambda v, d, m: int(np.clip(np.floor(v) + d, 0, m))
        c = lambda v, d, m: int(np.clip(np.ceil(v) + d, 0, m))
        return (slice(f(x0, AX, AX * 2), c(x1, AX, AX * 2)), slice(f(y0, 0, AY), c(y1, 0, AY)), slice(f(z0, 0, AZ), c(z1, 0, AZ)))

    def _pose(self, s, masque, c, sur):
        """c : couleur, 0 pour creuser, ou fonction (x, y, z) -> liste de (masque, couleur)."""
        v = self.g[s]
        masque = np.broadcast_to(masque, v.shape)
        if sur:
            masque = masque & (v > 0)
        v[masque] = PAL(c)
        return self

    # bornes entières, la fin est exclue ; y0=0 touche le plan de symétrie
    def b(self, x0, x1, y0, y1, z0, z1, c, sur=False):
        return self._pose(self._bornes(x0, x1, y0, y1, z0, z1), True, c, sur)

    def cz(self, x, y, r, z0, z1, c, r2=None, sur=False):
        """Cylindre debout ; r2 = rayon en haut."""
        r2 = r if r2 is None else r2
        R = max(r, r2)
        s = self._bornes(x - R, x + R, y - R, y + R, z0, z1)
        X, Y, Z = np.ix_(_X[s[0]], _Y[s[1]], _Z[s[2]])
        ray = r + (r2 - r) * (Z - z0) / max(z1 - z0, 1)
        d = np.minimum((Y - y) ** 2, (Y + y) ** 2) + (X - x) ** 2
        return self._pose(s, d <= ray ** 2, c, sur)

    def cx(self, x0, x1, y, z, r, c, r2=None, sur=False):
        """Cylindre couché dans la longueur (canons, réservoirs) ; r2 = rayon à l'avant."""
        r2 = r if r2 is None else r2
        R = max(r, r2)
        s = self._bornes(x0, x1, y - R, y + R, z - R, z + R)
        X, Y, Z = np.ix_(_X[s[0]], _Y[s[1]], _Z[s[2]])
        ray = r + (r2 - r) * (X - x0) / max(x1 - x0, 1)
        d = np.minimum((Y - y) ** 2, (Y + y) ** 2) + (Z - z) ** 2
        return self._pose(s, d <= ray ** 2, c, sur)

    def cy(self, x, z, r, y0, y1, c, sur=False):
        """Cylindre couché en travers (roues, tambours)."""
        s = self._bornes(x - r, x + r, y0, y1, z - r, z + r)
        X, Y, Z = np.ix_(_X[s[0]], _Y[s[1]], _Z[s[2]])
        return self._pose(s, (X - x) ** 2 + (Z - z) ** 2 <= r * r, c, sur)

    def el(self, x, y, z, rx, ry, rz, c, sur=False):
        """Boule ou ellipsoïde."""
        s = self._bornes(x - rx, x + rx, y - ry, y + ry, z - rz, z + rz)
        X, Y, Z = np.ix_(_X[s[0]], _Y[s[1]], _Z[s[2]])
        d = np.minimum((Y - y) ** 2, (Y + y) ** 2) / ry ** 2 + (X - x) ** 2 / rx ** 2 + (Z - z) ** 2 / rz ** 2
        return self._pose(s, d <= 1, c, sur)

    def po(self, pts, z0, z1, c, fin=1, sur=False):
        """Contour vu de dessus (x, y) monté en hauteur ; fin = échelle en haut."""
        P = np.array(pts, float)
        s = self._bornes(P[:, 0].min(), P[:, 0].max(), max(0, P[:, 1].min()), P[:, 1].max(), z0, z1)
        m = np.zeros(self.g[s].shape, bool)
        zs = _Z[s[2]]
        for k, z in enumerate(zs):
            e = 1 + (fin - 1) * (z - z0) / max(z1 - z0, 1)
            m[:, :, k] = _dedans(P * e, *np.ix_(_X[s[0]], _Y[s[1]]))
        return self._pose(s, m, c, sur)

    def pr(self, pts, y0, y1, c, sur=False):
        """Profil vu de côté (x, z) étiré en largeur : idéal pour les carrosseries."""
        P = np.array(pts, float)
        s = self._bornes(P[:, 0].min(), P[:, 0].max(), y0, y1, P[:, 1].min(), P[:, 1].max())
        m = _dedans(P, *np.ix_(_X[s[0]], _Z[s[2]]))
        return self._pose(s, m[:, None, :], c, sur)

    def raies(self, x0, x1, y0, y1, z0, z1, c, pas=3, sens=1):
        """Chevrons de danger peints sur l'existant (symétriques, puisque y est la distance au centre)."""
        s = self._bornes(x0, x1, y0, y1, z0, z1)
        X, Y, Z = np.ix_(_X[s[0]], _Y[s[1]], _Z[s[2]])
        return self._pose(s, np.floor((X * sens + Y + Z * 0 + 600) / pas) % 2 == 0, c, True)

    def grain(self, c, c2, taux=.2, graine=1):
        """Mouchette une couleur avec une autre ; le motif est symétrique lui aussi."""
        r = np.random.default_rng(graine).random(self.g.shape)
        self.g[(self.g == PAL(c)) & (r < taux)] = PAL(c2)
        return self

    def crane(self, x, z, c='#f3e2c2', n='#1d0f09', e=1):
        """Crâne peint à plat sur le voxel du dessus. x = centre, le front vers l'avant."""
        im = ["###..", "####.", "#####", "#nn##", "#nn##", "n###.", "####.", ".n#..", "#n#.."]
        for i, li in enumerate(im):
            for j, p in enumerate(li):
                if p != '.':
                    xx = x + (len(im) / 2 - i - 1) * e
                    self.b(xx, xx + e, j * e, j * e + e, z, z + 1, c if p == '#' else n, True)
        return self

    def symX(self):
        """Rend aussi l'avant identique à l'arrière (copie l'avant)."""
        self.g[:AX] = self.g[AX:][::-1]
        return self

    # ---------------- sortie ----------------
    def grille(self):
        """Grille complète dans les axes MagicaVoxel, centrée sur le pivot."""
        g = self.entier()
        assert g.any(), "modèle vide"
        x, y, z = np.nonzero(g)
        hx = max(AX - x.min(), x.max() + 1 - AX)
        hy, hz = y.max() + 1, z.max() + 1
        d = g[AX - hx:AX + hx, :hy, :hz]
        plein = np.concatenate([d[:, ::-1], d], axis=1)
        return plein.transpose(1, 0, 2)[:, ::-1]


def _dedans(P, X, Y):
    r = np.zeros(np.broadcast(X, Y).shape, bool)
    j = len(P) - 1
    for i in range(len(P)):
        (xi, yi), (xj, yj) = P[i], P[j]
        if yi != yj:
            r ^= ((yi > Y) != (yj > Y)) & (X < (xj - xi) * (Y - yi) / (yj - yi) + xi)
        j = i
    return r


# ---------------- fichiers .vox ----------------
def _bloc(cid, contenu=b"", enfants=b""):
    return cid + struct.pack("<ii", len(contenu), len(enfants)) + contenu + enfants


def _dico(d):
    out = struct.pack("<i", len(d))
    for paire in d.items():
        for s in paire:
            s = str(s).encode()
            out += struct.pack("<i", len(s)) + s
    return out


def _palette_defaut():
    lv = (255, 204, 153, 102, 51, 0)
    pal = [(r, g, b, 255) for r in lv for g in lv for b in lv][:215]
    rampe = (238, 221, 187, 170, 136, 119, 85, 68, 34, 17)
    for k in range(4):
        pal += [tuple(v if k in (i, 3) else 0 for i in range(3)) + (255,) for v in rampe]
    return pal + [(0, 0, 0, 0)]


MATIERES = {
    'lum': {"_type": "_emit", "_weight": .8, "_emit": .8, "_flux": 2, "_ldr": 0},
    'met': {"_type": "_metal", "_weight": .55, "_metal": .55, "_rough": .35, "_spec": .5, "_ior": .3},
    'ver': {"_type": "_metal", "_weight": .8, "_metal": .8, "_rough": .08, "_spec": .5, "_ior": .3},
}


def _fin_fichier():
    pal, matl = _palette_defaut(), b""
    for k, (rgb, mat) in enumerate(PAL.liste):
        i = 255 - k
        pal[i - 1] = (*rgb, 255)
        if mat:
            matl += _bloc(b"MATL", struct.pack("<i", i) + _dico(MATIERES[mat]))
    return _bloc(b"RGBA", b"".join(struct.pack("<BBBB", *c) for c in pal)) + matl


def _modele(g):
    p = np.argwhere(g).astype(np.uint8)
    q = np.concatenate([p, g[g > 0][:, None]], axis=1)
    return _bloc(b"SIZE", struct.pack("<iii", *g.shape)) + _bloc(b"XYZI", struct.pack("<i", len(q)) + q.astype(np.uint8).tobytes())


def ecrit(chemin, g):
    with open(chemin, "wb") as f:
        f.write(b"VOX " + struct.pack("<i", 150) + _bloc(b"MAIN", b"", _modele(g) + _fin_fichier()))


def ecrit_scene(chemin, objets):
    """objets : liste de (nom, grille, (x, y, z)) ; la position est celle du pivot, au sol."""
    uniques, ids = [], {}
    for _, g, _ in objets:
        if id(g) not in ids:
            ids[id(g)] = len(uniques)
            uniques.append(g)
    noeuds, enfants = b"", []
    for k, (nom, g, (x, y, z)) in enumerate(objets):
        t, s = 2 + k * 2, 3 + k * 2
        enfants.append(t)
        noeuds += _bloc(b"nTRN", struct.pack("<i", t) + _dico({"_name": nom}) + struct.pack("<iiii", s, -1, 0, 1) + _dico({"_t": f"{x} {y} {z + g.shape[2] // 2}"}))
        noeuds += _bloc(b"nSHP", struct.pack("<i", s) + _dico({}) + struct.pack("<ii", 1, ids[id(g)]) + _dico({}))
    racine = _bloc(b"nTRN", struct.pack("<i", 0) + _dico({}) + struct.pack("<iiii", 1, -1, -1, 1) + _dico({}))
    racine += _bloc(b"nGRP", struct.pack("<i", 1) + _dico({}) + struct.pack("<i", len(enfants)) + struct.pack(f"<{len(enfants)}i", *enfants))
    with open(chemin, "wb") as f:
        f.write(b"VOX " + struct.pack("<i", 150) + _bloc(b"MAIN", b"", b"".join(map(_modele, uniques)) + racine + noeuds + _fin_fichier()))


def lit_commun(chemin):
    """Comme lit, mais les couleurs ajoutées dans l'atelier sont ramenées à la palette commune."""
    g, b = lit(chemin), open(chemin, "rb").read()
    p = b.rindex(b"RGBA") + 12
    for i in map(int, np.unique(g[g > 0])):
        rgb = tuple(b[p + (i - 1) * 4:p + (i - 1) * 4 + 3])
        if i < 256 - len(PAL.liste) or PAL.liste[255 - i][0] != rgb:
            g = np.where(g == i, PAL('#%02x%02x%02x' % rgb), g).astype(np.uint8)
    return g


def lit(chemin):
    """Relit le premier modèle d'un .vox -> grille numpy (sert à la vérification)."""
    b = open(chemin, "rb").read()
    assert b[:4] == b"VOX "
    p, taille = 20, None
    while p < len(b):
        cid, n, m = b[p:p + 4], *struct.unpack("<ii", b[p + 4:p + 12])
        d = b[p + 12:p + 12 + n]
        if cid == b"SIZE" and taille is None:
            taille = struct.unpack("<iii", d)
        elif cid == b"XYZI":
            v = np.frombuffer(d[4:], np.uint8).reshape(-1, 4)
            g = np.zeros(taille, np.uint8)
            g[v[:, 0], v[:, 1], v[:, 2]] = v[:, 3]
            return g
        p += 12 + n + m
