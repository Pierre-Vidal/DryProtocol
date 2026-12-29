"""Tous les modèles du jeu. Chaque fonction décrit seulement un côté : voxel.py fait le miroir.
Pour ajouter un modèle : une fonction + une ligne dans CATALOGUE."""
import math
import numpy as np
from voxel import Modele, teinte, AZ as AZ_

# --- couleurs du jeu ---
ACIER, ACIER_C, ACIER_S = '#8b8680+met', '#b9b2a6+met', '#4b4540'
PNEU, PNEU_C, JANTE = '#241a16', '#3a2c25', '#a59c90+met'
CHASSIS, NOIR, ROUILLE, BOIS, BOIS_S = '#3b2a21', '#1d1310', '#7d3b21', '#8a5f38', '#6e4526'
OS, OR, CUIVRE = '#f3e2c2', '#edbc36+met', '#b87333+met'
ROUGE, ROUGE_C, VITRE = '#b2371c', '#cf4a2a', '#1b3d48+ver'
DANGER, CREME = '#e2321b', '#f6e4c4'
L_ROUGE, L_AMBRE, L_PHARE, L_CYAN, L_VERT = '#ff3b20+lum', '#ffa62e+lum', '#fff0b8+lum', '#58f0e2+lum', '#c4f23c+lum'


# ---------------- pièces réutilisées ----------------
def roue(m, x, r, y0, y1, jante=JANTE):
    m.cy(x, r, r, y0, y1, PNEU).cy(x, r, r - 1.2, y1 - 1, y1, PNEU_C).cy(x, r, r * .55, y1 - 1, y1 + 1, jante).cy(x, r, 1.1, y1, y1 + 1, ROUILLE)


def pic_y(m, x, y, l, z, c=OS, e=2):
    for i in range(l):
        k = max(1, round(e * (1 - i / l)))
        m.b(x - k, x + k, y + i, y + i + 1, z - k, z + k, c)


def pic_x(m, x, y0, y1, l, z, c=OS, e=2):
    """Corne vers l'avant ; y0..y1 = largeur à la base."""
    for i in range(l):
        f = i / l
        k, d = max(1, round(e * (1 - f))), (y1 - y0) / 2 * f
        a, b = (0, max(1, round(y1 * (1 - f)))) if y0 == 0 else (round(y0 + d), max(round(y0 + d) + 1, round(y1 - d)))
        m.b(x + i, x + i + 1, a, b, z - k, z + k, c)


def tube(m, a, b, r0, r1, c):
    a, b = np.array(a, float), np.array(b, float)
    n = max(2, int(np.linalg.norm(b - a) * 1.5))
    for i in range(n + 1):
        f = i / n
        p, r = a + (b - a) * f, r0 + (r1 - r0) * f
        m.el(*p, r, r, r, c)


def cheminee(m, x, y, z0, z1, r=2, c=ACIER):
    m.cz(x, y, r, z0, z1, c).cz(x, y, r + .7, z0 + (z1 - z0) * .45, z0 + (z1 - z0) * .6, ACIER_S).cz(x, y, r + .5, z1 - 2, z1, NOIR)


def rivets(m, x0, x1, pas, y, z, c=ACIER_C):
    for x in range(x0, x1, pas):
        m.b(x, x + 1, y, y + 1, z, z + 1, c)


# ---------------- LE WAGON : une seule base pour les 16 remorques ----------------
def base(c, c2):
    """52 x 28 voxels, plateau à 13. Seules les deux couleurs changent d'une remorque à l'autre."""
    m = Modele().br('chassis/chassis_wagon')
    m.b(-25, 25, 0, 8, 6, 10, CHASSIS)
    for x in (-23, -1, 21):
        m.b(x, x + 2, 0, 12, 7, 9, ACIER_S)
    m.b(-26, 26, 0, 14, 10, 13, c)                                  # plateau
    m.b(-26, 26, 0, 14, 12, 13, teinte(c, 1.22), True).b(-25, 25, 0, 13, 12, 13, teinte(c, .86), True)
    for x in range(-20, 21, 8):
        m.b(x, x + 1, 0, 13, 12, 13, teinte(c, .66), True)
    m.b(-26, 26, 13, 14, 11, 12, c2, True).b(-26, -25, 0, 14, 11, 12, c2, True).b(25, 26, 0, 14, 11, 12, c2, True)
    for x in (-14, 14):                                              # garde-boue
        m.b(x - 8, x + 8, 10, 16, 11, 14, ACIER_S).b(x - 7, x + 7, 10, 16, 13, 14, ACIER, True)
        m.b(x - 7, x + 7, 9, 16, 0, 12, 0)
    m.b(-27, -26, 0, 13, 7, 10, ACIER_S).b(26, 27, 3, 13, 7, 10, ACIER_S)
    for x in (-26, 24):
        m.b(x, x + 2, 12, 14, 13, 15, ACIER)
    for x in (-14, 14):
        roue(m.br('roues/roue_wagon', 1), x, 6, 10, 15)
    m.br('caisses/coffre_lateral', 1).b(-5, 5, 10, 15, 5, 10, teinte(c, .72)).b(-5, 5, 14, 15, 9, 10, c2).b(-1, 1, 15, 16, 7, 9, ACIER_C)
    m.br('chassis/timon').b(26, 33, 0, 1, 7, 9, ACIER).b(32, 36, 0, 3, 6, 9, ACIER_S).b(33, 35, 0, 1, 6, 9, 0)
    m.br('chassis/crochet').b(-29, -26, 0, 3, 6, 9, ACIER_S).b(-29, -28, 0, 1, 9, 11, ACIER)
    m.br('lumieres/feu_rouge', 1).b(-27, -26, 10, 13, 10, 12, L_ROUGE)
    m.br('lumieres/feu_ambre', 1).b(26, 27, 10, 13, 10, 12, L_AMBRE)
    return m


def blinde(m, lv):
    """Niveaux 3 et 5 : le même blindage pour toutes les remorques."""
    if lv >= 3:
        for a, b in ((-23, -9), (-7, 7), (9, 23)):
            m.br('blindage/plaque' if lv < 5 else 'blindage/plaque_or', 1)
            m.b(a, b, 15, 17, 9, 18, '#6b625a').b(a, b, 15, 17, 17, 18, ACIER_C if lv < 5 else OR).b(a, b, 16, 17, 9, 10, '#544c45')
            for x in (a + 1, b - 2):
                m.b(x, x + 1, 17, 18, 11, 12, ACIER_C).b(x, x + 1, 17, 18, 15, 16, ACIER_C)
        m.br('blindage/rail', 1).b(-26, 26, 14, 15, 11, 12, ACIER_S)
    if lv >= 5:
        for x in (-19, -13, 0, 13, 19):
            pic_y(m.br('pics/pic_os', 1), x, 17, 6, 13)
        for x in (-26, 24):
            m.br('blindage/coin_or', 1).b(x, x + 2, 12, 14, 13, 17, OR)
    return m


def socle(m):
    """Couronne de tourelle, au même endroit partout : la tourelle se pose en x = 4, z = 17."""
    m.br('chassis/socle_tourelle').cz(4, 0, 10, 13, 15, ACIER_S).cz(4, 0, 8.5, 15, 17, '#5d544c').cz(4, 0, 6, 16, 17, ACIER)
    for x, y in ((-3, 6.2), (11, 6.2)):
        m.b(x - .5, x + .5, y - .5, y + .5, 15, 16, ACIER_C)


def r_gat(m):
    m.br('caisses/caisse_munitions').b(-24, -10, 0, 11, 13, 21, '#5d5a3a').b(-25, -9, 0, 12, 19, 20, ACIER_S).raies(-23, -11, 0, 10, 20, 21, '#e0b040', 3)
    m.br('munitions/bande_de_balles').b(-10, -5, 0, 3, 16, 18, OR)
    for x in range(-10, -5, 2):
        m.b(x, x + 1, 0, 3, 17, 18, '#8a5a1e')
    m.br('caisses/caisse_kaki', 1).b(16, 23, 3, 10, 13, 18, '#6b6842').b(16, 23, 3, 10, 17, 18, '#807c50').b(18, 21, 5, 8, 18, 19, ACIER_C)
    socle(m)


def r_can(m):
    m.br('caisses/caisse_bois').b(-25, -17, 0, 12, 13, 21, BOIS).b(-25, -17, 0, 12, 16, 17, BOIS_S).b(-25, -17, 5, 7, 13, 22, BOIS_S).b(-25, -17, 0, 12, 20, 21, teinte(BOIS, 1.2))
    for y in (4, 10):
        m.br('munitions/obus_debout', 1).cz(-12, y, 2.6, 13, 21, OR).cz(-12, y, 2.6, 21, 25, DANGER, .6)
    m.br('details/sacs_de_sable')
    for y in (3, 9):
        m.el(20, y, 15, 3.6, 3, 2.6, '#c2a06a')
    m.el(20, 6, 18, 3.4, 3, 2.2, '#a88850').el(20, 0, 18, 3.4, 2.4, 2.2, '#a88850')
    socle(m)


def r_fla(m):
    m.br('reservoirs/reservoir_essence', 1).cx(-25, -7, 6.5, 19, 5.6, '#c8541f').cx(-26, -25, 6.5, 19, 4, ACIER).cx(-7, -6, 6.5, 19, 4, ACIER)
    for x in (-22, -12):
        m.cx(x, x + 2, 6.5, 19, 6, ACIER_S)
    m.raies(-19, -13, 0, 13, 13, 26, '#edbc36', 2)
    m.br('details/cale_reservoir').b(-20, -10, 0, 2, 13, 17, ACIER_S)
    m.br('details/tuyau_cuivre', 1).b(-6, -4, 5, 7, 18, 20, CUIVRE).b(-5, -3, 5, 7, 14, 20, CUIVRE)
    m.br('lumieres/borne_ambre', 1).cz(20, 7, 3, 13, 20, '#a83a20').cz(20, 7, 1.2, 20, 22, L_AMBRE)
    socle(m)


def r_sci(m):
    m.br('moteurs/moteur_scies').b(-14, 14, 0, 9, 13, 20, '#9c9489+met').b(-12, 12, 0, 8, 20, 23, ACIER).b(-12, 12, 0, 2, 22, 23, DANGER)
    m.b(-14, 14, 8, 9, 15, 17, DANGER).b(-4, 4, 9, 14, 14, 18, ACIER_S).b(-2, 2, 14, 16, 14, 18, OR)
    m.cz(0, 0, 6, 23, 26, ACIER_S).cz(0, 0, 3, 26, 28, OR)
    for x in (-10, 10):
        m.b(x - 1, x + 1, 3, 7, 23, 24, NOIR)
    for x in (-20, 20):
        cheminee(m.br('moteurs/cheminee', 1), x, 8, 13, 24)
        m.br('caisses/coffre_gris').b(x - 2, x + 2, 0, 5, 13, 17, '#6e6a64')


def r_roq(m):
    m.br('armes/rack_a_missiles').b(-25, -23, 0, 12, 13, 25, '#3f4a30').b(-11, -9, 0, 12, 13, 25, '#3f4a30').b(-25, -9, 0, 12, 13, 14, '#3f4a30')
    for z in (16.5, 21.5):
        for y in (3, 8.5):
            m.br('munitions/missile', 1).cx(-26, -10, y, z, 2.2, CREME).cx(-10, -6, y, z, 2.2, DANGER, .6).cx(-26, -24, y, z, 2.6, ACIER_S)
    m.br('electronique/radio').b(17, 23, 0, 9, 13, 18, '#4d5a3a').b(23, 24, 1, 8, 14, 17, L_VERT)
    m.br('electronique/radar').b(19, 21, 0, 1, 18, 23, ACIER).cz(20, 0, 3.4, 23, 24, ACIER_C)
    socle(m)


def r_tes(m):
    m.br('energie/bobine_tesla').cz(0, 0, 11, 13, 16, ACIER_S).cz(0, 0, 8.5, 16, 19, '#2f4246').cz(0, 0, 3.6, 19, 36, CUIVRE)
    for z in (21, 26, 31):
        m.cz(0, 0, 7, z, z + 2, CUIVRE).cz(0, 0, 5.2, z + 2, z + 3, '#8f5524+met')
    m.el(0, 0, 40, 7, 7, 5.5, L_CYAN).cz(0, 0, 7.6, 39, 41, ACIER_C)
    for x in (-19, 19):
        m.br('energie/batterie').b(x - 5, x + 5, 0, 5, 13, 19, '#2f4246').b(x - 4, x + 4, 0, 4, 19, 20, ACIER).b(x - 3, x + 3, 0, 1, 19, 20, L_CYAN, True)
        m.br('energie/isolateur', 1).cz(x, 9, 2.6, 13, 16, '#e9e2d2').cz(x, 9, 1.6, 16, 18, ACIER_S).cz(x, 9, 2.6, 18, 21, '#e9e2d2').cz(x, 9, 1.4, 21, 24, L_CYAN)


def r_min(m):
    m.br('chassis/plateau_bois').b(-23, 23, 0, 12, 13, 16, '#4b3623').b(-22, 22, 0, 11, 15, 16, '#5f462e', True).b(-23, 23, 11, 12, 16, 18, ACIER_S)
    for x in (-15, 0, 15):
        m.br('munitions/mine_rangee', 1).cz(x, 5.5, 4.9, 15, 18, NOIR).cz(x, 5.5, 4.9, 16, 17, '#4a3a33').cz(x, 5.5, 1.5, 18, 20, L_ROUGE)
        for a, b in ((-4, 0), (4, 0), (0, 4), (0, -4)):
            m.b(x + a - .5, x + a + .5, 5 + b, 6 + b, 18, 19, ACIER_C)
    m.br('chassis/rampe').pr([(-33, 5), (-31, 5), (-26, 13), (-23, 15), (-23, 17), (-27, 16)], 0, 9, ACIER).pr([(-33, 5), (-31, 5), (-26, 13), (-23, 15), (-23, 18), (-27, 17)], 9, 10, ACIER_S)
    m.raies(-33, -26, 0, 9, 5, 18, '#e0b040', 2)


def r_rep(m):
    m.br('caisses/cabine_de_soins').b(-22, 11, 0, 12, 13, 27, '#d6c39c').b(-23, 12, 0, 13, 26, 28, '#ece0c0').b(-22, 11, 11, 12, 13, 16, '#a48f6c')
    m.b(-12, 2, 0, 2, 27, 28, DANGER, True).b(-7, -3, 0, 7, 27, 28, DANGER, True)       # croix du toit
    m.b(-10, 0, 11, 12, 20, 22, DANGER, True).b(-6, -4, 11, 12, 17, 25, DANGER, True)    # croix des flancs
    m.b(-23, -22, 0, 8, 13, 24, ACIER)
    for z in range(14, 24, 2):
        m.b(-23, -22, 0, 8, z, z + 1, ACIER_S)
    m.b(11, 12, 3, 9, 18, 24, VITRE)
    for x in (-20, 7):
        m.br('lumieres/gyrophare', 1).b(x, x + 2, 10, 12, 28, 30, L_ROUGE)
    m.br('grues/petite_grue').b(15, 20, 0, 3, 13, 34, '#c98b2e').b(14, 21, 0, 4, 13, 16, ACIER_S).b(14, 25, 0, 2, 34, 37, '#c98b2e').b(23, 24, 0, 1, 25, 34, NOIR).b(22, 25, 0, 2, 22, 25, ACIER_C)
    m.br('caisses/caisse_a_outils', 1).b(16, 22, 6, 11, 13, 17, DANGER).b(16, 22, 6, 11, 16, 17, teinte(DANGER, 1.25)).b(18, 20, 8, 9, 17, 18, ACIER_C)


def r_bou(m):
    m.br('energie/generateur_bouclier').cz(0, 0, 13, 13, 16, '#2b3f42').cz(0, 0, 11.5, 16, 19, ACIER).el(0, 0, 19, 10, 10, 12, L_CYAN)
    for z in (23, 28):
        m.cz(0, 0, 11.2 * math.sqrt(max(0, 1 - ((z - 18.5) / 12.5) ** 2)), z, z + 1, ACIER_S)
    m.cz(0, 0, 3, 30, 33, OR)
    for x in (-19, 19):
        m.br('energie/pylone', 1).cz(x, 8, 3.4, 13, 16, ACIER_S).cz(x, 8, 2.4, 16, 26, CUIVRE).cz(x, 8, 3, 18, 19, ACIER_S).cz(x, 8, 3, 22, 23, ACIER_S).el(x, 8, 28, 2.6, 2.6, 2.6, L_CYAN)
        m.br('energie/cellule').b(x - 3, x + 3, 0, 4, 13, 17, '#2f6e6c').b(x - 1, x + 1, 0, 3, 17, 18, L_CYAN)


def r_aim(m):
    m.br('caisses/bac_a_ferraille').b(-25, -11, 0, 11, 13, 20, '#6e4526').b(-25, -11, 0, 11, 19, 20, '#8a5a34').raies(-24, -12, 0, 10, 19, 20, '#e0b040', 3)
    m.br('grues/bobine_de_cable').cy(-18, 24, 4, 0, 6, '#c2a06a').cy(-18, 24, 5, 6, 7, ACIER)
    m.br('grues/pied_aimant').cz(2, 0, 9, 13, 16, ACIER_S).cz(2, 0, 6, 16, 19, ACIER)
    pts = [(-8, 0), (-8, 6), (-4, 11), (0, 13), (21, 13), (21, 5), (3, 5), (1, 3), (0, 0)]
    m.br('grues/aimant').po(pts, 19, 26, '#c22c18').po(pts, 25, 26, '#dd4a30', sur=True).b(15, 21, 5, 13, 19, 26, '#e9e2d2').b(20, 21, 5, 13, 20, 25, L_CYAN)


def r_bar(m):
    for x, z in ((-20, 13), (-9, 13)):
        m.br('munitions/baril', 1).cz(x, 6, 5.1, z, z + 14, '#2b211b').cz(x, 6, 5.5, z + 3, z + 5, '#c98b2e').cz(x, 6, 5.5, z + 9, z + 11, '#c98b2e').cz(x, 6, 4, z + 13, z + 14, '#4a3a2e').cz(x, 6, 1.2, z + 14, z + 15, ACIER_C)
    m.br('chassis/planche_large').b(-26, -14, 0, 12, 13, 14, BOIS)
    m.br('chassis/planche', 1).b(15, 23, 2, 11, 13, 14, BOIS)
    m.br('munitions/baril_couche', 1).cx(15, 23, 6.5, 17, 3.6, '#2b211b').cx(17, 18, 6.5, 17, 4, '#c98b2e').cx(20, 21, 6.5, 17, 4, '#c98b2e')
    socle(m)


def r_azo(m):
    m.br('reservoirs/reservoir_azote', 1).cx(-24, -7, 7, 19, 6, '#e4f1f6').cx(-26, -24, 7, 19, 4.4, '#c3dbe6').cx(-7, -5, 7, 19, 4.4, '#c3dbe6')
    for x in (-21, -12):
        m.cx(x, x + 3, 7, 19, 6.3, '#2f6fb0')
    m.br('details/cale_azote').b(-20, -9, 0, 3, 13, 16, '#3b4a52')
    m.br('details/barre_azote').b(-17, -14, 0, 14, 25, 27, '#3b4a52')
    for x, h in ((-23, 5), (-15, 3), (-9, 4)):                       # stalactites de givre
        m.br('details/stalactite', 1).b(x, x + 1, 12, 13, 14 - h // 2, 15, '#bff2ff+lum')
    m.br('reservoirs/bouteille_azote', 1).cz(20, 6, 3.6, 13, 19, '#e4f1f6').cz(20, 6, 3.8, 15, 16, '#2f6fb0').cz(20, 6, 1.4, 19, 21, '#bff2ff+lum')
    socle(m)


def r_aci(m):
    m.br('reservoirs/cuve_acide').cz(-16, 0, 10, 13, 29, '#8fbf2a').cz(-16, 0, 8.6, 28, 29, L_VERT)
    for z in (13, 19, 26):
        m.cz(-16, 0, 10.6, z, z + 2, ACIER_S).cz(-16, 0, 9.2, z, z + 2, '#8fbf2a')
    m.cz(-16, 0, 9.6, 28, 30, ACIER).cz(-16, 0, 8.4, 28, 30, 0).cz(-16, 0, 8.4, 27, 29, L_VERT)
    m.b(-20, -12, 8, 11, 21, 25, L_VERT, True)
    m.br('details/robinet', 1).b(-7, -4, 4, 6, 14, 16, CUIVRE).b(-7, -6, 4, 6, 14, 20, CUIVRE)
    m.br('reservoirs/bidon_acide', 1).cz(20, 6.5, 3.6, 13, 21, '#4b5a24').cz(20, 6.5, 3.8, 16, 18, L_VERT).cz(20, 6.5, 2, 21, 22, ACIER_C)
    socle(m)


def r_gaz(m):
    for x in (-20, -10):
        m.br('reservoirs/bouteille_gaz', 1).cz(x, 6, 4.6, 13, 25, '#6fae58').el(x, 6, 25, 4.6, 4.6, 3, '#8cc974').cz(x, 6, 4.9, 16, 18, '#edbc36').cz(x, 6, 1.6, 27, 30, NOIR).b(x - 2, x + 2, 5, 7, 30, 31, DANGER)
    m.br('blindage/arceau', 1).b(-26, -24, 11, 13, 13, 24, ACIER_S).b(-6, -4, 11, 13, 13, 24, ACIER_S).b(-26, -4, 11, 13, 22, 24, ACIER_S)
    m.br('caisses/caisse_chimique', 1).b(16, 24, 2, 11, 13, 18, '#54405c').b(16, 24, 2, 11, 17, 18, '#7d6488').b(18, 22, 5, 8, 18, 20, '#a6df86+lum')
    socle(m)


def r_har(m):
    m.br('grues/treuil').cy(-16, 21, 7.5, 0, 8, '#c2a06a')
    for y in range(1, 8, 2):
        m.cy(-16, 21, 7.5, y, y + 1, '#a08050')
    m.cy(-16, 21, 9, 8, 10, ACIER).cy(-16, 21, 3, 9, 11, OR).b(-20, -12, 10, 12, 13, 24, ACIER_S)
    x = 15
    m.br('munitions/lot_de_harpons', 1).b(x, x + 10, 3, 11, 13, 15, BOIS_S)
    for y in (5, 9):
        m.b(x - 1, x + 9, y - .5, y + .5, 15, 16, ACIER_C).b(x + 8, x + 10, y - 1, y + 1, 15, 17, OS)
    socle(m)


def r_dro(m):
    m.br('caisses/hangar_a_drones').b(-22, 22, 0, 12, 13, 22, '#d6a322').b(-23, 23, 0, 13, 21, 23, '#edbc36').b(-22, 22, 11, 12, 13, 15, '#8a6a1e')
    for x in (-15, 0, 15):
        for y in (6,):
            hexa = [(x + 5.2 * math.cos(k * math.pi / 3), y + 5.2 * math.sin(k * math.pi / 3)) for k in range(6)]
            m.po(hexa, 22, 23, NOIR).cz(x, y, 2.6, 22, 23, L_CYAN).cz(x, y, 1.4, 22, 23, NOIR)
        m.b(x - 4, x + 4, 11, 12, 16, 20, NOIR, True).b(x - 2, x + 2, 11, 12, 17, 19, L_AMBRE, True)
    m.br('electronique/antenne').b(-23, -21, 0, 1, 23, 34, ACIER).b(-23, -21, 0, 1, 33, 35, L_ROUGE).b(-22, -21, 0, 5, 28, 29, ACIER)


# id : (couleur du plateau, couleur du liseré, module)
REMORQUES = {
    'gat': ('#8c6a2f', '#e0b040', r_gat), 'can': ('#6a5546', '#d98a3a', r_can), 'fla': ('#9a3218', '#ffb13a', r_fla), 'sci': ('#77726b', '#e2321b', r_sci),
    'roq': ('#55633f', '#c22c18', r_roq), 'tes': ('#456065', '#58d8cd', r_tes), 'min': ('#6f4e2f', '#e2321b', r_min), 'rep': ('#a48f6c', '#e2321b', r_rep),
    'bou': ('#2f6e6c', '#7ff3ea', r_bou), 'aim': ('#554a46', '#c22c18', r_aim), 'bar': ('#4a3e2c', '#c98b2e', r_bar), 'azo': ('#5f7f92', '#dceef5', r_azo),
    'aci': ('#536428', '#c4f23c', r_aci), 'gaz': ('#5c4666', '#a6df86', r_gaz), 'har': ('#64524b', '#f3e2c2', r_har), 'dro': ('#7c672f', '#edbc36', r_dro),
}


def remorque(i, lv):
    c, c2, module = REMORQUES[i]
    m = base(c, c2)
    module(m)
    return blinde(m, lv)


# ---------------- LE CAMION ----------------
def cab():
    m = Modele()
    m.br('camion/carrosserie').b(-34, 30, 0, 8, 6, 11, CHASSIS).b(-37, -34, 0, 3, 6, 9, ACIER_S)
    # plateau arrière et réservoirs
    m.b(-34, -15, 0, 12, 11, 15, '#53372a').b(-33, -16, 0, 11, 14, 15, '#6e4c3a', True).raies(-33, -16, 6, 11, 14, 15, '#c98b2e', 3)
    m.cz(-25, 0, 5, 15, 17, ACIER_S).cz(-25, 0, 3, 17, 18, ACIER)
    m.b(-35, -34, 0, 12, 9, 12, ACIER_S).b(-36, -34, 9, 12, 11, 14, L_ROUGE)
    m.cx(-6, 9, 13, 9, 4, ACIER).cx(-3, -2, 13, 9, 4.4, ACIER_S).cx(5, 6, 13, 9, 4.4, ACIER_S)
    # capot
    m.b(5, 31, 0, 11, 11, 20, ROUGE).b(5, 31, 0, 10, 20, 21, ROUGE_C).b(5, 31, 10, 11, 14, 16, '#e0a544')
    m.b(31, 32, 0, 8, 11, 20, ACIER)
    for y in (1, 3, 5, 7):
        m.b(31, 32, y, y + 1, 12, 19, NOIR)
    m.b(30, 33, 8, 11, 14, 18, ACIER_S).b(32, 34, 8, 11, 15, 18, L_PHARE)
    # cabine
    m.pr([(-15, 11), (7, 11), (7, 22), (3, 33), (-15, 33)], 0, 13, ROUGE).b(-15, 4, 0, 13, 32, 33, ROUGE_C, True)
    m.pr([(6, 22), (8, 22), (4, 31), (2, 31)], 0, 11, VITRE).pr([(6, 22), (8, 22), (4, 31), (2, 31)], 0, 1, ACIER_S)
    m.b(-6, 3, 12, 13, 22, 29, VITRE, True).b(-7, -6, 12, 13, 13, 30, teinte(ROUGE, .6), True).b(-4, -1, 13, 14, 18, 19, ACIER_C)
    m.b(-15, 7, 12, 13, 14, 16, '#e0a544', True)
    m.b(1, 7, 0, 13, 31, 33, ACIER_S).crane(-1, 32)
    m.b(5, 7, 13, 17, 23, 28, ACIER_S).b(4, 5, 14, 17, 24, 27, VITRE)      # rétroviseurs
    m.cz(-9, 0, 6, 33, 34, ACIER_S)
    # ailes et roues
    for x, r in ((20, 8), (-15, 7), (-29, 7)):
        m.b(x - r - 1, x + r + 1, 11, 17, r + 5, r * 2 + 1, teinte(ROUGE, .8)).b(x - r - 1, x + r + 1, 11, 17, r * 2, r * 2 + 1, ROUGE_C, True)
        m.cy(x, r, r + .6, 10, 17, 0)
    # moteur apparent
    m.br('camion/moteur_apparent').b(12, 26, 0, 5, 20, 24, ACIER).b(14, 24, 0, 3, 24, 28, ACIER_C).b(23, 25, 0, 3, 25, 28, NOIR).b(15, 22, 0, 1, 28, 29, OR)
    for x in (13, 17, 21):
        m.b(x, x + 2, 5, 8, 21, 23, CUIVRE)
    for y in (2, 6, 10):
        m.br('lumieres/feu_de_toit', 1).b(5, 7, y, y + 2, 33, 35, L_AMBRE)
    cheminee(m.br('camion/cheminee_camion', 1), -17, 13, 11, 41, 2.3)
    m.b(-21, -13, 9, 17, 10, 15, 0)                                  # elle sort de l'aile
    for x, r in ((20, 8), (-15, 7), (-29, 7)):
        roue(m.br('roues/grande_roue' if r == 8 else 'roues/roue_camion', 1), x, r, 11, 16)
    # pare-buffle
    pts = [(33, 0), (33, 13), (28, 17), (30, 20), (35, 18), (40, 10), (43, 0)]
    m.br('camion/pare_buffle').po(pts, 3, 12, '#6f665d').po(pts, 11, 12, ACIER_C, sur=True).po(pts, 3, 5, ACIER_S, sur=True)
    for y in (6, 14):
        m.b(30, 34, y, y + 2, 8, 11, ACIER_S)
    m.raies(30, 44, 0, 20, 7, 10, '#c98b2e', 4)
    pic_x(m.br('pics/corne'), 42, 0, 3, 8, 8)
    pic_x(m.br('pics/corne_de_cote', 1), 37, 11, 15, 8, 8)
    return m


# ---------------- TOURELLES (pivot au centre) ----------------
def bouche(m, x0, x1, y, z, r, lv):
    m.cx(x0, x1, y, z, r, OR if lv >= 5 else '#231c18')


def tgun():
    m = Modele()
    m.br('armes/mitrailleuse_de_toit').cz(0, 0, 5, 0, 3, '#5d544c').b(-4, 4, 0, 3, 3, 8, ACIER).cx(3, 16, 2, 5.5, 1.3, '#2a2522').b(3, 4, 0, 6, 2, 9, ACIER_S).b(-6, -3, 0, 2, 4, 7, OR)
    return m


def tgat(lv):
    m, o = Modele(), '_or' if lv >= 5 else ''
    m.br('armes/corps_mitrailleuse').cz(0, 0, 7, 0, 2, ACIER_S).b(-9, 6, 0, 6, 2, 9, '#7a6a3a').b(-9, 6, 0, 5, 9, 10, '#978452').b(-13, -9, 0, 5, 3, 8, '#5d5a3a').b(-13, -9, 0, 3, 8, 9, OR)
    m.br('blindage/bouclier_de_tir' + o).b(5, 7, 0, 9, 1, 13, ACIER).b(5, 7, 0, 9, 12, 13, OR if lv >= 5 else ACIER_C).raies(6, 7, 0, 9, 2, 5, '#e0b040', 2)
    y = 4 if lv >= 3 else 0
    m.br('canons/canon_mitrailleuse' + o, y > 0).cx(7, 23, y, 7, 3, '#2f2a27').cx(12, 14, y, 7, 3.5, ACIER_S).cx(20, 24, y, 7, 3.5, OR if lv >= 5 else ACIER_S).cx(23, 25, y, 7, 1.4, L_AMBRE if lv >= 5 else NOIR)
    return m


def tcan(lv):
    m = Modele()
    R = 5 if lv >= 3 else 4
    m.br('armes/tourelle_obusier').cz(-1, 0, 10, 0, 3, ACIER_S).cz(-1, 0, 10, 3, 8, '#75634f').cz(-1, 0, 10, 8, 11, '#8a7660', 7.5).crane(-3, 10)
    m.br('armes/affut').b(5, 11, 0, 6, 2, 11, '#5a4c40')
    m.br('canons/obusier' + ('_or' if lv >= 5 else '_gros' if lv >= 3 else ''))
    m.cx(8, 30, 0, 6.5, R, '#3a322d').cx(15, 17, 0, 6.5, R + .7, ACIER).cx(29, 36, 0, 6.5, R + 1.5, '#231c18').cx(30, 32, 0, 6.5, R + 1.6, OR if lv >= 5 else ACIER_S).cx(34, 37, 0, 6.5, R - 1.5, 0)
    return m


def tfla(lv):
    m, o = Modele(), '_or' if lv >= 5 else ''
    m.br('armes/tourelle_feu').cz(0, 0, 6.5, 0, 3, ACIER_S).cz(0, 0, 5.5, 3, 9, '#a83a20').cz(0, 0, 3, 9, 11, ACIER)
    m.br('canons/lance_flammes' + o).cx(4, 20, 0, 6, 2.6, ACIER).cx(18, 25, 0, 6, 3.6, '#2a1d17', 4.4).cx(24, 26, 0, 6, 2.4, L_AMBRE).cx(8, 10, 0, 6, 3.4, OR if lv >= 5 else CUIVRE)
    if lv >= 3:
        m.br('canons/lance_flammes_arriere' + o).cx(-20, -4, 0, 6, 2.6, ACIER).cx(-25, -18, 0, 6, 4.4, '#2a1d17', 3.6).cx(-26, -24, 0, 6, 2.4, L_AMBRE).cx(-10, -8, 0, 6, 3.4, OR if lv >= 5 else CUIVRE)
    m.br('details/boitier_feu', 1).b(-2, 2, 5, 8, 4, 8, '#c8541f')
    return m


def troq(lv):
    m = Modele()
    m.br('armes/lanceur' + ('_or' if lv >= 5 else '')).cz(-1, 0, 7, 0, 3, ACIER_S).b(-12, 12, 0, 11, 3, 15, '#55633f').b(-12, 12, 0, 10, 14, 15, '#6f8052').b(-13, -12, 0, 10, 4, 14, NOIR)
    m.b(12, 13, 0, 11, 3, 15, ACIER_S if lv < 5 else OR).raies(-10, 10, 8, 11, 14, 15, '#edbc36', 3)
    for y in ((1.5, 7.5) if lv < 3 else (0, 4, 8.5)):
        for z in (6.5, 11.5):
            m.br('munitions/nez_de_missile', y > 0).cx(12, 13, y, z, 2.1, NOIR).cx(10, 16, y, z, 1.6, DANGER, .7)
    m.br('blindage/flanc_lanceur', 1).b(-6, 6, 11, 13, 5, 9, '#4d5a3a')
    return m


def tbar(lv):
    m = Modele()
    R = 6 if lv >= 3 else 5
    m.br('armes/catapulte' + ('_or' if lv >= 5 else '')).cz(0, 0, 7, 0, 3, ACIER_S).b(-9, 6, 0, 7, 3, 6, BOIS_S).b(-8, 18, 5, 7, 6, 9, BOIS).b(-8, -5, 0, 7, 6, 13, BOIS_S).b(17, 19, 0, 8, 5, 9, ACIER)
    m.cy(-6, 13, 2, 0, 8, OR if lv >= 5 else ACIER)
    m.br('munitions/baril_charge' + ('_gros' if lv >= 3 else '')).cx(0, 15, 0, 11, R, '#2b211b').cx(3, 5, 0, 11, R + .5, '#c98b2e').cx(10, 12, 0, 11, R + .5, '#c98b2e').cx(14, 16, 0, 11, R - 1.5, '#c98b2e')
    return m


def tazo(lv):
    m = Modele()
    R = 5.4 if lv >= 3 else 4.4
    m.br('armes/tourelle_azote').cz(0, 0, 6.5, 0, 3, '#3b4a52').cz(0, 0, 5.6, 3, 9, '#9fc4d6').el(0, 0, 9, 4.4, 4.4, 3, '#e4f1f6')
    m.br('canons/canon_azote' + ('_or' if lv >= 5 else '_gros' if lv >= 3 else ''))
    m.cx(4, 21, 0, 6, 2.8, '#e4f1f6').cx(8, 10, 0, 6, 3.6, '#2f6fb0').cx(13, 15, 0, 6, 3.6, '#2f6fb0').cx(20, 26, 0, 6, R - 1.4, '#2f6fb0', R).cx(25, 27, 0, 6, R - 1.6, '#bff2ff+lum')
    if lv >= 5:
        m.cx(20, 21, 0, 6, R, OR)
    return m


def taci(lv):
    m = Modele()
    R = 4.2 if lv >= 3 else 3.2
    m.br('armes/tourelle_acide').cz(0, 0, 6.5, 0, 3, ACIER_S).cz(0, 0, 5.6, 3, 9, '#4b5a24').el(0, 0, 10, 4.6, 4.6, 4, L_VERT).cz(0, 0, 5, 9, 10, ACIER_S)
    m.br('canons/canon_acide' + ('_or' if lv >= 5 else '_gros' if lv >= 3 else ''))
    m.cx(4, 19, 0, 6, R, '#8fbf2a').cx(9, 11, 0, 6, R + .7, ACIER_S).cx(18, 23, 0, 6, R + 1.4, OR if lv >= 5 else ACIER_S).cx(22, 24, 0, 6, R - .6, L_VERT)
    return m


def tgaz(lv):
    m = Modele()
    m.br('armes/tourelle_gaz').cz(0, 0, 7, 0, 3, ACIER_S).b(-7, 5, 0, 7, 3, 11, '#54405c').b(-7, 5, 0, 6, 11, 12, '#7d6488').b(1, 4, 0, 9, 3, 12, ACIER_S)
    y = 5 if lv >= 3 else 0
    m.br('canons/canon_gaz' + ('_or' if lv >= 5 else ''), y > 0).cx(3, 22, y, 7.5, 3.9, '#6fae58').cx(11, 13, y, 7.5, 4.4, '#edbc36').cx(20, 23, y, 7.5, 4.5, OR if lv >= 5 else ACIER_S).cx(21, 24, y, 7.5, 2.8, NOIR)
    return m


def thar(lv):
    m = Modele()
    L = 14 if lv >= 3 else 11
    m.br('armes/pied_arbalete').cz(0, 0, 6.5, 0, 3, ACIER_S).b(-7, 6, 0, 4, 3, 8, '#5d544c').b(-5, 18, 0, 2, 6, 9, BOIS)
    m.br('armes/arc' + ('_or' if lv >= 5 else '_grand' if lv >= 3 else ''))
    for k in range(L):                                              # l'arc
        x = 13 - round((k / L) ** 2 * 7)
        m.b(x, x + 3, k, k + 1, 6, 9, BOIS_S if k < L - 2 else (OR if lv >= 5 else ACIER))
    for k in range(L - 2):                                          # la corde
        x = round(-4 + k / (L - 2) * 10)
        m.b(x, x + 1, k, k + 1, 8, 9, CREME)
    m.br('munitions/harpon').b(-4, 23, 0, 1, 9, 11, ACIER_C)
    pic_x(m, 23, 0, 4, 8, 10)
    return m


def tjeep():
    m = Modele().br('armes/mitrailleuse_de_jeep')
    m.cz(0, 0, 4, 0, 2, ACIER_S).b(-3, 3, 0, 2, 2, 7, '#5d544c').b(3, 4, 0, 6, 1, 9, ACIER).cx(4, 18, 0, 5, 1.6, '#231c18').cx(16, 19, 0, 5, 2.2, ACIER_S)
    return m


def tboss():
    m = Modele().br('armes/tourelle_leviathan')
    m.cz(0, 0, 12, 0, 3, ACIER_S).cz(0, 0, 11, 3, 9, '#5d544c').cz(0, 0, 11, 9, 13, '#6f665d', 7).crane(-1, 12, e=1).b(-13, -9, 0, 7, 3, 9, '#4a1a10')
    m.br('canons/canon_leviathan', 1).cx(9, 34, 5, 7, 3.4, '#1f1815').cx(16, 18, 5, 7, 4, ACIER).cx(31, 36, 5, 7, 4.2, ROUILLE).cx(34, 37, 5, 7, 2, L_ROUGE)
    return m


# ---------------- PETITS OBJETS DU CONVOI ----------------
def drone():
    m = Modele()
    m.b(-6, 6, 0, 4, 2, 7, '#d6a322').b(-5, 5, 0, 3, 7, 8, '#edbc36').b(6, 8, 0, 2, 3, 6, L_ROUGE).b(-3, 3, 0, 4, 4, 5, NOIR, True).b(-9, -6, 0, 1, 4, 6, NOIR)
    for x in (-7, 7):
        m.b(min(x, x * .4), max(x, x * .4), 3, 8, 5, 6, ACIER_S).cz(x, 8, 1.4, 4, 8, NOIR).cz(x, 8, 5, 8, 9, '#d8d2c6').cz(x, 8, 3.6, 8, 9, ACIER).cz(x, 8, 1.2, 8, 10, DANGER)
    return m


def fut():
    m = Modele()
    m.cz(0, 0, 7, 0, 17, '#2b211b').cz(0, 0, 7.5, 4, 6, '#c98b2e').cz(0, 0, 7.5, 11, 13, '#c98b2e').cz(0, 0, 6, 16, 17, '#4a3a2e').cz(0, 0, 2, 16, 18, ACIER)
    return m.symX()


def lame():
    m = Modele()
    pts = [((13 if k % 2 else 9.6) * math.cos(k * math.pi / 12), (13 if k % 2 else 9.6) * math.sin(k * math.pi / 12)) for k in range(24)]
    m.po(pts, 0, 2, '#d9d4ca+met').cz(0, 0, 8, 0, 2, ACIER).cz(0, 0, 4, 0, 3, ROUILLE).cz(0, 0, 1.6, 2, 4, OR)
    return m.symX()


def mine():
    m = Modele()
    m.cz(0, 0, 8, 0, 3, '#3a2c25').cz(0, 0, 7, 3, 5, '#4a3a33').cz(0, 0, 3, 5, 6, ACIER_S).cz(0, 0, 2, 6, 8, L_ROUGE)
    m.b(4, 6, 4, 6, 5, 7, ACIER_C).b(7, 9, 0, 1, 1, 3, ACIER).b(-1, 1, 7, 9, 1, 3, ACIER)
    return m.symX()


# ---------------- ENNEMIS ----------------
def moto():
    m = Modele()
    for x in (-10, 10):
        m.cy(x, 5, 5, 0, 2, PNEU).cy(x, 5, 2.4, 0, 2, JANTE).cy(x, 5, 1, 1, 3, ROUILLE)
    m.b(-9, 8, 0, 2, 5, 9, '#4a2f22').b(-1, 6, 0, 3, 8, 12, ROUGE).b(-10, -2, 0, 2, 9, 11, NOIR).b(-5, 2, 1, 4, 4, 8, ACIER).cx(-15, -3, 3, 5, 1.2, ACIER_C)
    tube(m, (10, 1, 5), (7, 1, 14), 1.1, 1.1, ACIER)
    m.b(6, 8, 0, 7, 13, 15, ACIER_S).b(9, 11, 0, 2, 11, 14, L_PHARE).b(6, 8, 6, 8, 13, 15, NOIR)
    m.b(-7, 0, 0, 4, 11, 19, '#6b5846').b(-7, 0, 4, 5, 15, 19, '#4a3a2e').b(-5, 4, 2, 4, 9, 12, '#3a2f2a')
    tube(m, (-2, 5, 17), (6, 6, 15), 1.2, 1, '#8a7058')
    m.el(-2, 0, 22.5, 4, 3.6, 4, OS).b(0, 3, 1, 3, 22, 24, NOIR).b(-6, 0, 0, 1, 26, 29, DANGER).b(-8, -5, 0, 1, 23, 28, DANGER)
    return m


def jeep():
    m = Modele()
    m.b(-22, 22, 0, 8, 5, 8, CHASSIS).b(-22, 23, 0, 10, 8, 13, '#686339').b(6, 23, 0, 9, 13, 16, '#77713f').raies(8, 22, 0, 9, 15, 16, '#2a1d17', 3)
    m.b(23, 24, 0, 7, 9, 15, ACIER)
    for y in (1, 3, 5):
        m.b(23, 24, y, y + 1, 10, 14, NOIR)
    m.b(23, 25, 7, 9, 11, 14, L_PHARE).b(24, 27, 0, 12, 6, 9, ACIER)
    m.b(-8, 5, 0, 8, 10, 13, NOIR).b(4, 6, 0, 9, 13, 21, VITRE).b(4, 6, 0, 9, 20, 22, ACIER_S).b(4, 6, 8, 9, 13, 22, ACIER_S)
    m.b(-4, 0, 2, 6, 12, 18, '#6b5846').el(-2, 4, 20, 2.8, 2.6, 2.8, OS).b(0, 1, 2, 6, 20, 21, NOIR)
    m.b(-9, -7, 7, 9, 12, 25, ACIER).b(-9, -7, 0, 9, 24, 26, ACIER).b(-20, -9, 0, 9, 12, 14, '#4e4a2c').cz(-11, 0, 5, 13, 14, ACIER_S)
    m.cy(-23, 11, 5, 0, 3, PNEU).b(-24, -22, 8, 10, 10, 12, L_ROUGE)
    for x in (-13, 14):
        m.b(x - 7, x + 7, 8, 13, 11, 14, '#544f2e').cy(x, 6, 6.5, 8, 13, 0)
        roue(m, x, 6, 8, 12)
    for x in (-4, 1, 5):
        pic_y(m, x, 10, 4, 10, e=1)
    return m


def kami():
    m = Modele()
    m.b(-19, 19, 0, 7, 5, 8, CHASSIS).b(-19, 19, 0, 9, 8, 12, '#d6a322').b(5, 19, 0, 8, 12, 14, '#edbc36').raies(5, 19, 0, 9, 8, 14, NOIR, 3).b(19, 21, 0, 8, 6, 11, ACIER_S)
    m.b(19, 20, 6, 8, 10, 12, L_PHARE)
    for x, y in ((-5, 5), (-14, 0)):
        m.cz(x, y, 4.6, 12, 24, '#c22c18').cz(x, y, 5, 15, 17, '#edbc36').cz(x, y, 3.6, 23, 24, '#dd4a30').cz(x, y, 1.1, 24, 27, NOIR).cz(x, y, 1.3, 27, 29, L_AMBRE)
    m.b(2, 6, 0, 3, 12, 17, '#6b5846').el(4, 0, 20, 3.4, 3.2, 3.4, OS).b(6, 8, 1, 2, 20, 22, NOIR)
    for x in (-12, 12):
        m.b(x - 6, x + 6, 8, 12, 10, 13, '#a87f1a').cy(x, 5.5, 6, 7, 12, 0)
        roue(m, x, 5.5, 7, 11)
    return m


def brute():
    m = Modele()
    m.b(-31, 30, 0, 12, 7, 11, CHASSIS).b(-31, 29, 0, 14, 11, 20, '#5a4238').b(-30, 28, 0, 13, 19, 20, '#6d5246').b(7, 28, 0, 12, 20, 23, '#5a4238')
    for x in (11, 16, 21):
        m.b(x, x + 3, 0, 9, 22, 23, NOIR)
    m.pr([(-19, 20), (7, 20), (4, 32), (-19, 32)], 0, 13, '#4a3830').b(-19, 5, 0, 13, 31, 32, '#5e483e', True).crane(-7, 31)
    m.pr([(6, 23), (8, 23), (6, 29), (4, 29)], 0, 11, L_AMBRE).b(5, 8, 3, 4, 22, 30, ACIER_S).b(5, 8, 8, 9, 22, 30, ACIER_S).b(-14, 0, 12, 13, 24, 28, NOIR, True)
    pts = [(29, 0), (28, 15), (26, 19), (31, 22), (37, 18), (42, 8), (42, 0)]
    m.po(pts, 3, 19, '#7d776f+met').po(pts, 18, 19, ACIER_C, sur=True).raies(30, 43, 0, 22, 8, 13, '#e08a2a', 4)
    pic_x(m, 39, 11, 16, 9, 12)
    pic_x(m, 42, 0, 4, 8, 12)
    cheminee(m, -26, 9, 20, 38, 2.6)
    for x in (-18, 20):
        m.b(x - 10, x + 10, 13, 21, 15, 19, '#4a342c').cy(x, 9, 9.6, 12, 21, 0)
        roue(m, x, 9, 13, 20)
    m.b(-32, -31, 9, 13, 14, 17, L_ROUGE)
    return m


def mort():
    m = Modele()
    m.b(-25, 25, 0, 9, 6, 9, CHASSIS).b(-25, 25, 0, 11, 9, 14, '#5b4568').b(15, 25, 0, 10, 14, 17, '#6d5479').b(25, 27, 0, 12, 7, 11, ACIER).b(25, 26, 7, 10, 12, 15, L_PHARE)
    m.pr([(1, 14), (17, 14), (13, 26), (1, 26)], 0, 10, '#5a4166').b(1, 14, 0, 10, 25, 26, '#7d6488', True).pr([(15, 17), (17, 17), (14, 24), (12, 24)], 0, 8, VITRE).b(4, 11, 9, 10, 18, 23, VITRE, True)
    m.b(-24, 0, 0, 10, 13, 15, NOIR).b(-24, 0, 10, 11, 13, 17, ACIER_S)
    m.cz(-12, 0, 8, 15, 18, ACIER_S).cz(-12, 0, 6.6, 18, 31, '#4a403a').cz(-12, 0, 7.4, 28, 32, ACIER).cz(-12, 0, 5, 26, 32, 0).cz(-12, 0, 5, 25, 27, L_ROUGE)
    m.cz(-21, 7.5, 2, 15, 21, OR).cz(-4, 7.5, 2, 15, 21, OR)
    for x in (-15, 16):
        m.b(x - 8, x + 8, 10, 16, 12, 15, '#46334f').cy(x, 7, 7.6, 9, 16, 0)
        roue(m, x, 7, 9, 15)
    m.b(-26, -25, 7, 10, 10, 12, L_ROUGE)
    return m


def elite():
    m = Modele()
    m.b(-38, 38, 0, 15, 8, 12, CHASSIS).b(-38, 38, 0, 17, 12, 23, '#7a1b0e').b(-37, 37, 0, 16, 22, 23, '#94281a').b(-38, 38, 16, 17, 16, 18, OR)
    m.b(10, 36, 0, 13, 23, 28, '#7a1b0e').b(10, 36, 0, 12, 27, 28, '#94281a')
    for x in (14, 20, 26):
        m.b(x, x + 3, 0, 8, 27, 29, ACIER)
    m.pr([(-23, 23), (10, 23), (6, 40), (-23, 40)], 0, 15, '#5c150b').b(-23, 7, 0, 15, 39, 40, '#73200f', True).crane(-9, 39, e=1.5)
    m.pr([(8, 27), (11, 27), (8, 35), (6, 35)], 0, 13, L_AMBRE).b(6, 11, 4, 5, 26, 36, NOIR).b(6, 11, 9, 10, 26, 36, NOIR)
    pts = [(38, 0), (36, 18), (33, 24), (38, 29), (45, 22), (51, 9), (51, 0)]
    m.po(pts, 3, 22, '#7d776f+met').po(pts, 21, 22, ACIER_C, sur=True).raies(33, 52, 0, 29, 9, 15, '#5c150b', 4)
    for y0, y1 in ((0, 4), (9, 14), (19, 24)):
        pic_x(m, 50 if y0 == 0 else (47 if y0 == 9 else 41), y0, y1, 11, 13, e=3)
    for x in (-32, -26):
        cheminee(m, x, 11, 23, 50 if x < -30 else 44, 2.6)
    m.b(-22, -20, 13, 15, 40, 56, BOIS_S).b(-28, -20, 14, 15, 47, 56, DANGER)
    m.el(-30, 0, 27, 6, 6, 6, OS).b(-25, -23, 1, 4, 26, 29, NOIR)
    for x in (-22, 24):
        m.b(x - 11, x + 11, 16, 25, 17, 21, '#5c150b').cy(x, 10, 10.6, 14, 25, 0)
        roue(m, x, 10, 15, 24)
    for x in (-9, -3, 3, 9):
        pic_y(m, x, 17, 9, 14)
    m.b(-39, -38, 11, 16, 16, 20, L_ROUGE)
    return m


# ---------------- LE LÉVIATHAN ----------------
def bosst():
    m = Modele()
    c, c2 = '#2e2320', '#443530'
    m.b(-56, 54, 0, 20, 10, 15, NOIR).b(-56, 56, 0, 22, 15, 25, c).b(-55, 55, 0, 21, 24, 25, c2, True).b(-56, 56, 21, 22, 18, 20, '#b2371c')
    m.b(12, 56, 0, 18, 25, 38, '#5a1f13').b(12, 56, 0, 17, 38, 39, '#73291a').b(56, 57, 0, 15, 20, 37, ACIER)
    for y in range(1, 15, 3):
        m.b(56, 58, y, y + 2, 21, 36, NOIR)
    m.b(56, 59, 15, 20, 27, 33, L_ROUGE)
    m.b(22, 50, 0, 9, 38, 46, ACIER).b(26, 46, 0, 6, 46, 50, ACIER_C).b(46, 48, 0, 6, 46, 50, NOIR)
    for x in (24, 30, 36, 42):
        m.b(x, x + 3, 9, 14, 40, 43, CUIVRE)
    m.pr([(-24, 25), (12, 25), (7, 60), (-24, 60)], 0, 23, '#3f1812').b(-24, 8, 0, 23, 59, 60, '#5e2419', True).crane(-8, 59, e=3)
    m.pr([(9, 41), (12, 41), (10, 52), (7, 52)], 0, 20, '#ff9a3a+lum')
    for y in (5, 12):
        m.b(5, 13, y, y + 2, 40, 53, NOIR)
    m.b(-18, 0, 22, 23, 42, 51, '#ff9a3a+lum', True).b(-10, -8, 22, 23, 42, 51, NOIR, True)
    m.b(-55, -26, 0, 20, 25, 35, c).b(-54, -27, 0, 19, 34, 35, c2, True).raies(-54, -27, 0, 19, 34, 35, '#b2371c', 5)
    for x, h in ((-30, 74), (-40, 68), (-50, 62)):
        cheminee(m, x, 21, 24, h, 3.6)
    pts = [(56, 0), (53, 24), (50, 30), (57, 37), (68, 28), (78, 12), (82, 0)]
    m.po(pts, 3, 26, '#7a7168+met').po(pts, 25, 26, ACIER_C, sur=True).po(pts, 3, 6, ACIER_S, sur=True).raies(50, 83, 0, 38, 10, 18, '#b2371c', 6)
    for x, y0, y1, l in ((80, 0, 5, 16), (74, 11, 17, 15), (64, 23, 29, 14)):
        pic_x(m, x, y0, y1, l, 14, e=4)
    for x in (-38, -10, 38):
        m.b(x - 13, x + 13, 22, 34, 21, 25, '#3f1812').cy(x, 12, 12.6, 20, 34, 0)
        roue(m, x, 12, 21, 32)
        m.cy(x, 12, 3, 32, 34, '#b2371c')
    for x in (6, 14, 22):
        pic_y(m, x, 22, 13, 18, e=3)
    m.b(-60, -56, 0, 5, 11, 16, ACIER)
    return m


def bossw(k):
    m = Modele().br('chassis/base_leviathan')
    c = '#33251f'
    m.b(-40, 40, 0, 18, 9, 13, NOIR).b(-40, 40, 0, 21, 13, 22, c).b(-40, 40, 0, 21, 21, 22, '#4b382f', True).b(-39, 39, 0, 20, 21, 22, '#3f2e26', True).b(-40, 40, 20, 21, 16, 18, '#b2371c')
    m.b(40, 52, 0, 3, 11, 15, ACIER_S).b(-44, -40, 0, 4, 11, 15, ACIER_S).b(-41, -40, 14, 19, 15, 19, L_ROUGE)
    for x in (-24, 24):
        m.b(x - 11, x + 11, 20, 30, 18, 22, '#4a1a10').cy(x, 10, 10.6, 18, 30, 0)
    for x in (-24, 24):
        roue(m.br('roues/roue_leviathan', 1), x, 10, 19, 28)
    if k == 'g':
        m.br('boss/caisson_de_tir').b(-30, 30, 0, 17, 22, 33, '#61241a').b(-29, 29, 0, 16, 33, 34, '#7a3022').raies(-29, 29, 8, 16, 33, 34, NOIR, 5).cz(0, 0, 13, 33, 34, ACIER_S)
        for x in (-22, 22):
            m.br('boss/plaque_doree', 1).b(x - 5, x + 5, 16, 18, 25, 30, OR)
    elif k == 'm':
        m.br('boss/caisson_mortier').b(-32, 32, 0, 17, 22, 31, '#4f3a5a').b(-31, 31, 0, 16, 31, 32, '#64496f')
        for x in (-18, 0, 18):
            m.br('canons/tube_de_mortier').cz(x, 0, 8.4, 32, 46, '#4a403a').cz(x, 0, 9, 42, 46, ACIER).cz(x, 0, 6, 38, 46, 0).cz(x, 0, 6, 37, 39, L_ROUGE)
        for x in (-27, -9, 9, 27):
            m.br('munitions/obus_leviathan', 1).cz(x, 12, 2.4, 32, 39, OR).cz(x, 12, 2.4, 39, 42, DANGER, .7)
    elif k == 'f':
        m.br('boss/citerne').b(-32, 32, 0, 15, 22, 25, ACIER_S).cx(-32, 32, 9, 33, 9, '#8f2d17').cx(-34, -32, 9, 33, 6, ACIER).cx(32, 34, 9, 33, 6, ACIER)
        for x in (-26, -9, 7, 24):
            m.cx(x, x + 3, 9, 33, 9.7, ACIER_S)
        m.raies(-20, 21, 0, 20, 23, 43, '#edbc36', 4).cz(0, 0, 12, 36, 40, ACIER_S)
    else:
        m.br('boss/hangar_a_motos').b(-34, 34, 0, 19, 22, 41, '#6b533b').b(-35, 35, 0, 20, 40, 42, '#826648').raies(-33, 33, 11, 19, 41, 42, c, 6)
        for x in (-34, 33):
            m.b(x, x + 1, 0, 14, 23, 38, NOIR)
        m.b(-24, 24, 18, 19, 25, 36, NOIR, True)
        for x in range(-24, 24, 6):
            m.b(x, x + 1, 18, 20, 24, 37, ACIER)
        m.b(-12, 12, 0, 7, 41, 42, NOIR, True).b(-10, 10, 0, 5, 41, 42, L_AMBRE, True)
    for x in (-8, 0, 8):
        pic_y(m.br('pics/grand_pic', 1), x, 21, 11, 16, e=3)
    return m


# ---------------- ZOMBIES ----------------
def humain(m, c, p, h=0, bras=9, jambe='#3a2f2a'):
    m.b(-2, 2, 1, 4, h, h + 7, jambe).b(-1, 3, 1, 4, h, h + 1, NOIR).b(-3, 3, 0, 6, h + 7, h + 15, c).b(-3, 3, 0, 6, h + 7, h + 8, teinte(c, .6))
    m.b(-1, bras, 5, 7, h + 11, h + 13, p).b(-1, 3, 5, 7, h + 11, h + 14, c).b(-3, 4, 0, 4, h + 15, h + 21, p).b(-3, 4, 0, 4, h + 20, h + 21, teinte(p, 1.25), True)
    m.b(3, 4, 1, 3, h + 18, h + 20, NOIR, True).b(4, 5, 0, 2, h + 16, h + 17, '#5c0716')


def marcheur(k):
    m = Modele()
    c = {'a': '#4a5560', 'b': '#6b3a2a', 'c': '#57486b'}[k]
    humain(m, c, '#93a866')
    m.b(-3, 3, 2, 4, 9, 11, '#5c1a12', True)
    if k == 'b':
        m.b(-4, 4, 0, 5, 20, 22, '#c98b2e')
    if k == 'c':
        m.b(-3, 1, 0, 4, 20, 22, '#2a1d17')
    return m


def coureur(k):
    m = Modele()
    c, p = {'a': '#a8321a', 'b': '#c98b2e', 'c': '#2f6e6c'}[k], '#b5c27c'
    m.b(-6, 0, 1, 3, 1, 4, '#3a2f2a').b(-1, 2, 1, 3, 2, 8, '#3a2f2a').b(-3, 6, 0, 4, 7, 13, c).b(-3, 6, 0, 1, 12, 13, CREME, True)
    m.b(4, 13, 4, 6, 10, 12, p).b(5, 11, 0, 4, 12, 17, p).b(5, 11, 0, 4, 16, 17, '#cdd893', True).b(10, 11, 1, 3, 14, 16, L_ROUGE, True)
    return m


def gonfle():
    m = Modele()
    m.b(-3, 3, 3, 8, 0, 7, '#3a2f2a').el(0, 0, 14, 14, 14, 10, '#a6c23a').cz(0, 0, 13, 7, 10, '#5a6a24', 14).el(-1, 0, 20, 8, 8, 6, '#c2dc50', True)
    for x, y, z in ((-9, 8, 17), (4, 10, 18), (-3, 5, 23), (9, 5, 15)):
        m.el(x, y, z, 2.8, 2.8, 2.8, '#e6ff8a+lum')
    m.b(5, 12, 0, 4, 20, 27, '#93a866').b(11, 12, 1, 3, 23, 25, NOIR).b(2, 9, 12, 15, 12, 15, '#93a866')
    return m


def hurleur():
    m = Modele()
    m.b(-2, 2, 1, 3, 0, 9, '#2a1d17').b(-3, 3, 0, 5, 9, 21, '#e9d5ae')
    for z in (12, 15, 18):
        m.b(2, 3, 1, 5, z, z + 1, '#b59a72', True)
    m.b(-1, 11, 6, 8, 17, 19, '#d9d0b8').b(-2, 2, 5, 8, 16, 20, '#d9d0b8').b(10, 13, 5, 9, 17, 19, OS)
    m.b(-4, 4, 0, 5, 21, 31, '#efe6d0').b(3, 5, 0, 3, 22, 27, '#5c0716').b(4, 5, 0, 1, 23, 25, L_ROUGE).b(3, 4, 1, 4, 28, 30, NOIR, True).b(-6, -2, 0, 5, 25, 32, '#3a2f2a')
    return m


def colosse():
    m = Modele()
    m.b(-6, 6, 5, 14, 0, 12, '#3a2f2a').b(-4, 9, 5, 14, 0, 3, NOIR).el(0, 0, 22, 14, 20, 12, '#6f8248').el(-1, 0, 27, 11, 17, 7, '#87994f')
    m.b(-8, 8, 6, 8, 31, 36, '#5c1a12', True).b(-12, 13, 0, 20, 10, 14, '#4a3830')
    m.cx(-2, 30, 20, 22, 5.6, '#7d9050').b(-4, 6, 14, 26, 24, 30, '#8b8680+met').b(27, 38, 15, 26, 15, 29, '#8b8680+met').b(27, 38, 15, 26, 28, 29, ACIER_C, True).b(30, 32, 14, 27, 18, 26, ROUILLE)
    m.b(7, 18, 0, 6, 27, 38, '#93a866').b(7, 18, 0, 6, 37, 38, '#a9bd7a', True).b(17, 18, 2, 5, 32, 34, L_ROUGE).b(17, 18, 0, 4, 29, 31, NOIR)
    return m


def fossoyeur():
    m = Modele()
    m.b(-10, 12, 12, 28, 0, 20, '#2a211d').b(-8, 17, 12, 28, 0, 5, NOIR).b(-12, 14, 11, 29, 14, 18, ACIER_S)
    m.el(0, 0, 37, 24, 34, 19, '#4f5f3a').el(-2, 0, 45, 20, 29, 11, '#64773f').b(-22, 23, 0, 32, 19, 25, '#3a2f2a', True).crane(-6, 55, e=2)
    m.cx(-2, 48, 35, 36, 9.4, '#5f7040').b(-10, 10, 25, 45, 40, 50, ACIER).b(-10, 10, 25, 45, 49, 50, ACIER_C, True).b(46, 66, 25, 46, 24, 48, '#7d776f+met').b(46, 66, 25, 46, 47, 48, ACIER_C, True).b(52, 56, 24, 47, 28, 44, ROUILLE)
    for x, y, h in ((-20, 0, 86), (-18, 18, 74)):
        m.b(x - 4, x + 4, max(0, y - 6), y + 6, 44, h, '#9c9489').b(x - 4, x + 4, max(0, y - 5), y + 5, h, h + 2, '#b7ae9f').b(x - 5, x - 4, max(0, y - 2), y + 2, h - 14, h - 4, '#6b625a')
    for x in (-12, -2, 8):
        pic_y(m, x, 30, 12, 36, e=3)
    m.b(16, 36, 0, 12, 46, 67, '#7d9050').b(16, 36, 0, 12, 66, 67, '#93a866', True).b(35, 37, 3, 8, 57, 61, L_ROUGE).b(35, 37, 0, 8, 49, 53, NOIR).b(36, 38, 5, 7, 48, 55, OS)
    return m


# ---------------- AVENTURE ----------------
def bus():
    m = Modele()
    c = '#d2962f'
    m.b(-45, 45, 0, 14, 7, 10, CHASSIS).b(-46, 46, 0, 17, 10, 21, c).b(-46, 46, 16, 17, 14, 16, NOIR).b(-44, 43, 0, 16, 21, 32, c).b(-44, 43, 0, 15, 32, 33, '#e6b45c')
    m.b(42, 43, 0, 14, 21, 30, VITRE).b(42, 43, 0, 1, 21, 30, NOIR).b(-44, -43, 0, 12, 22, 29, VITRE)
    for x in range(-40, 40, 12):
        m.b(x, x + 9, 15, 16, 22, 29, VITRE, True)
    m.b(46, 48, 0, 16, 8, 13, ACIER).b(46, 47, 10, 15, 14, 18, L_PHARE).b(46, 47, 0, 8, 14, 20, NOIR).b(-47, -46, 11, 16, 13, 17, L_ROUGE)
    m.b(-38, 34, 11, 13, 33, 35, ACIER_S)
    for x0, x1, h, q in ((-34, -18, 8, BOIS), (-14, 6, 6, '#7d3b21'), (12, 28, 9, '#4d6a6e')):
        m.b(x0, x1, 0, 10, 33, 33 + h, q).b(x0, x1, 0, 10, 32 + h, 33 + h, teinte(q, 1.25)).b((x0 + x1) // 2 - 1, (x0 + x1) // 2 + 1, 0, 11, 33, 34 + h, CREME)
    for x in (-28, 30):
        m.cy(x, 9, 10, 12, 18, 0)
        roue(m, x, 9, 12, 18)
    return m


def cuve():
    m = Modele()
    m.cz(0, 0, 33, 0, 4, '#4b3a30').cz(0, 0, 30, 4, 44, '#8b8680').cz(0, 0, 30, 44, 48, '#a59c90', 24)
    for z in (12, 33):
        m.cz(0, 0, 30.8, z, z + 4, ROUILLE)
    for z in range(6, 46, 3):
        m.b(29, 32, 0, 4, z, z + 1, ACIER_S)
    m.b(29, 32, 3, 4, 4, 48, ACIER_S)
    g = [(14, 0), (9, 3), (2, 8), (-5, 9), (-11, 6), (-13, 0)]
    m.po(g, 47, 48, DANGER, sur=True).cy(0, 10, 4, 28, 37, '#6b625a').cy(0, 10, 5, 35, 37, ACIER)
    m.cz(-16, 0, 4, 47, 51, ACIER_S)
    return m


def maison(k):
    m = Modele()
    c, t = ('#c9a06c', '#94653f') if k == 'a' else ('#b98a5a', '#7d5236')
    m.b(-28, 28, 0, 36, 0, 27, c).b(-28, 28, 0, 36, 0, 3, teinte(c, .7)).b(-30, 30, 0, 38, 26, 29, '#8a5f38').b(-27, 27, 0, 35, 28, 29, t, True).b(-30, 30, 0, 38, 29, 32, '#8a5f38').b(-28, 28, 0, 36, 29, 32, 0)
    m.b(27, 29, 0, 7, 0, 18, '#5a3a26').b(28, 29, 0, 6, 0, 17, '#3a2519').b(28, 30, 0, 9, 18, 21, BOIS).b(29, 30, 4, 5, 8, 10, OR)
    for x in (28, -29):
        m.b(x, x + 1, 15, 27, 10, 21, BOIS_S).b(x, x + 1, 16, 26, 11, 20, L_AMBRE if k == 'a' else NOIR).b(x, x + 1, 20, 22, 10, 21, BOIS_S).b(x, x + 1, 15, 27, 15, 16, BOIS_S)
    m.b(28, 40, 12, 32, 22, 23, '#b2371c' if k == 'a' else '#2f6e6c').b(38, 40, 13, 15, 0, 23, BOIS_S).b(38, 40, 29, 31, 0, 23, BOIS_S)
    for y in range(12, 32, 8):
        m.b(28, 40, y, y + 4, 22, 23, CREME)
    for x in (-12, 12):
        m.b(x - 1, x + 1, 34, 40, 23, 25, BOIS_S)
    m.cz(-14, 20, 7, 32, 42, '#7f6a55').cz(-14, 20, 7.6, 34, 35, ACIER_S).cz(-14, 20, 7.6, 39, 40, ACIER_S).cz(-14, 20, 5.5, 41, 42, '#2f6fb0+ver').b(-18, -10, 16, 24, 29, 32, BOIS_S)
    m.b(4, 14, 0, 6, 29, 31, ACIER_S)
    return m.grain(c, teinte(c, .92), .12, 3)


def mur():
    m = Modele()
    c = '#7a6654'
    m.b(-10, 10, 0, 31, 0, 40, c).b(-10, 10, 0, 31, 0, 4, teinte(c, .7)).b(-10, 10, 0, 31, 38, 40, '#947d67')
    for y in (3, 13, 23):
        m.b(-10, 10, y, y + 5, 40, 45, c).b(-10, 10, y, y + 5, 44, 45, '#947d67')
    for x in (9, -11):
        for y0, y1, q in ((0, 9, ROUILLE), (10, 20, '#8b8680'), (21, 30, ROUILLE)):
            m.b(x, x + 2, y0, y1, 7, 31, q)
            m.b(x, x + 2, y1 - 2, y1 - 1, 9, 10, ACIER_C).b(x, x + 2, y1 - 2, y1 - 1, 28, 29, ACIER_C)
    for y in (7, 22):
        pic_x(m, 11, y - 2, y + 2, 10, 34)
        for i in range(10):
            k = max(1, round(2 * (1 - i / 10)))
            m.b(-12 - i, -11 - i, y - k, y + k, 34 - k, 34 + k, OS)
    return m.grain(c, teinte(c, .88), .15, 4)


def tour():
    m = Modele()
    c = '#6b5746'
    m.b(-29, 29, 0, 29, 0, 62, c).b(-31, 31, 0, 31, 0, 6, teinte(c, .7)).b(-33, 33, 0, 33, 62, 68, '#8a5f38').b(-33, 33, 0, 33, 68, 73, BOIS_S).b(-30, 30, 0, 30, 68, 73, 0)
    for z in (20, 40):
        m.b(-30, 30, 0, 30, z, z + 3, ROUILLE)
    m.b(28, 30, 0, 9, 0, 22, '#3a2519').b(28, 31, 9, 11, 0, 24, BOIS).b(28, 31, 0, 11, 22, 24, BOIS)
    for x in (28, -30):
        m.b(x, x + 2, 0, 3, 46, 56, L_AMBRE).b(x, x + 2, 15, 18, 46, 56, L_AMBRE)
    for x in (-27, 24):
        m.b(x, x + 3, 24, 27, 68, 86, BOIS_S)
    m.b(-30, 30, 0, 30, 86, 90, '#7d3b21').b(-26, 26, 0, 26, 90, 93, '#94482a').b(-22, 22, 0, 22, 93, 95, '#a85a38').crane(0, 94, e=3)
    m.el(0, 0, 74, 6, 6, 6, L_PHARE).cz(0, 0, 4, 68, 71, ACIER_S)
    return m.grain(c, teinte(c, .88), .15, 5)


def porte():
    m = Modele()
    m.b(-6, 6, 0, 30, 0, 48, BOIS_S)
    for y in range(0, 30, 6):
        m.b(-6, 6, y, y + 1, 0, 48, '#4a2d19').b(-6, 6, y + 1, y + 6, 46, 48, BOIS)
    for z in (8, 32):
        m.b(-8, 8, 0, 28, z, z + 5, ACIER).b(-8, 8, 0, 28, z + 4, z + 5, ACIER_C)
        for y in range(3, 28, 8):
            m.b(-9, 9, y, y + 2, z + 1, z + 3, OR)
    m.b(6, 8, 0, 8, 17, 28, ACIER_S).b(8, 9, 0, 2, 20, 25, OR)
    for y in (4, 12, 20):
        pic_x(m, 8, y - 2, y + 2, 9, 41)
    return m


def tente():
    m = Modele()
    for z in range(0, 28):
        f = 1 - z / 30
        m.b(-23, 23, 0, 21 * f, z, z + 1, ROUGE if (z // 4) % 2 else '#cf4a2a')
    for z in range(0, 25):
        f = 1 - z / 27
        m.b(16, 24, 0, max(0, 18 * f - 1), z, z + 1, 0).b(-20, 17, 0, max(0, 18 * f - 1), z, z + 1, '#4a1a10')
    m.b(-25, 25, 0, 1, 27, 29, BOIS_S).b(22, 24, 0, 1, 0, 28, BOIS_S).b(-8, 8, 4, 10, 0, 3, '#c2a06a').b(9, 12, 0, 2, 6, 10, L_AMBRE)
    for x in (-20, 18):
        m.b(x, x + 2, 21, 25, 0, 2, BOIS_S)
    return m


def borne():
    m = Modele()
    m.cz(0, 0, 8, 0, 3, '#5a4638').cz(0, 0, 5, 3, 6, '#7a6250').b(-2, 2, 0, 2, 5, 48, BOIS)
    for z in range(12, 46, 10):
        m.b(-2, 2, 0, 2, z, z + 3, DANGER)
    m.b(-1, 1, 0, 11, 38, 50, '#2fb9b0').b(-1, 1, 3, 6, 40, 48, CREME).b(-2, 2, 0, 12, 50, 52, BOIS_S).el(0, 0, 55, 4, 4, 4, L_CYAN)
    return m.symX()


# ---------------- DÉCOR ----------------
def baril():
    m = Modele()
    m.cz(0, 0, 8, 0, 19, '#c22c18')
    for z in (4, 13):
        m.cz(0, 0, 8.5, z, z + 2, '#edbc36')
    m.cz(0, 0, 7, 18, 19, '#dd4a30').cz(0, 0, 4, 18, 19, '#edbc36').cz(0, 0, 1.6, 18, 20, NOIR)
    for s in (5, -9):
        m.b(s, s + 4, 0, 2, 7, 11, '#edbc36', True)
    return m.symX()


def caisse():
    m = Modele()
    c = '#2f8f88'
    m.b(-13, 13, 0, 11, 0, 17, c).b(-13, 13, 0, 11, 14, 17, '#3fb3aa').b(-13, 13, 0, 11, 13, 14, ACIER_S)
    for x in (-13, 11):
        m.b(x, x + 2, 0, 12, 0, 18, OR)
    m.b(-14, 14, 9, 12, 0, 2, OR).b(-14, 14, 9, 12, 16, 18, OR).b(-2, 2, 11, 13, 10, 15, OR).b(13, 15, 0, 3, 9, 15, OR).b(-15, -13, 0, 3, 9, 15, OR).b(-6, 6, 0, 1, 17, 18, L_CYAN).b(-1, 1, 0, 6, 17, 18, L_CYAN)
    return m


def bidon():
    m = Modele()
    m.b(-5, 5, 0, 8, 0, 15, DANGER).b(-5, 5, 0, 7, 15, 17, '#f0503a').b(-6, 6, 7, 8, 2, 13, '#b8240f')
    for x in (4, -6):
        m.b(x, x + 2, 0, 1, 3, 12, CREME).b(x, x + 2, 0, 5, 6, 9, CREME)
    m.b(-2, 2, 0, 5, 19, 21, NOIR).b(-2, 2, 4, 5, 17, 20, NOIR).cz(0, 0, 1.6, 17, 19, OR)
    return m


def epave():
    m = Modele()
    c, c2 = '#6e3a22', '#844a2c'
    m.b(-23, 22, 0, 9, 3, 6, NOIR).b(-23, 23, 0, 11, 5, 11, c).b(-22, 22, 0, 10, 10, 11, c2, True).b(9, 20, 0, 7, 10, 11, NOIR, True).b(11, 18, 0, 4, 9, 13, ACIER_S)
    m.pr([(-15, 11), (8, 11), (4, 20), (-12, 20)], 0, 10, '#5a2f1c').pr([(-13, 12), (6, 12), (3, 18), (-10, 18)], 0, 11, 0).pr([(-15, 11), (8, 11), (4, 20), (-12, 20)], 0, 1, 0).b(-12, 4, 0, 10, 19, 20, c2)
    m.b(-14, 7, 0, 9, 11, 12, NOIR).b(-6, -3, 2, 6, 12, 16, '#3a2a22').b(23, 25, 0, 11, 5, 8, ACIER_S).b(22, 24, 7, 10, 8, 11, NOIR)
    for x in (-14, 14):
        m.cy(x, 4, 5, 9, 12, 0).cy(x, 4, 4, 9, 11, '#3a2c25').cy(x, 4, 2, 10, 12, ROUILLE)
    return m.grain(c, '#7d4427', .25, 6).grain(c2, '#94552f', .25, 7)


def arbre():
    m = Modele()
    c, c2 = '#5d3a26', '#6b452e'
    m.cz(0, 0, 6, 0, 3, c, 4.4).cz(0, 0, 4.4, 3, 30, c, 3)
    for x, y in ((7, 3), (-7, 3), (0, 8)):
        tube(m, (0, 0, 3), (x, y, 0), 2.4, 1.2, c)
    tube(m, (0, 1, 18), (0, 13, 30), 2.4, 1.6, c2); tube(m, (0, 13, 30), (0, 17, 42), 1.6, .9, c2); tube(m, (0, 11, 28), (0, 21, 31), 1.4, .8, c2)
    tube(m, (0, 0, 26), (11, 3, 38), 2.2, 1.4, c2); tube(m, (11, 3, 38), (14, 6, 48), 1.4, .8, c2); tube(m, (0, 0, 29), (-10, 4, 41), 2.2, 1.4, c2); tube(m, (-10, 4, 41), (-12, 8, 50), 1.4, .8, c2)
    tube(m, (0, 0, 30), (0, 3, 50), 2.6, .9, c2)
    return m.grain(c, '#4d2f1f', .3, 8).grain(c2, '#7a5236', .25, 9)


def os():
    m = Modele()
    c, c2 = '#e9d5ae', '#cdb48a'
    for x in range(-28, 24, 4):
        m.b(x, x + 3, 0, 2, 2, 5, c).b(x, x + 3, 0, 1, 5, 7, c2)
    m.b(-28, 24, 0, 1, 2, 4, c2)
    for x, r in ((-18, 9), (-10, 12), (-2, 13), (6, 12), (14, 9)):
        for k in range(26):
            a = k / 25 * math.pi * .82
            m.b(x, x + 2, r * math.sin(a), r * math.sin(a) + 2, max(0, 3 + r * .55 * (1 - math.cos(a)) * 1.1), max(0, 3 + r * .55 * (1 - math.cos(a)) * 1.1) + 2, c)
    m.b(24, 38, 0, 7, 0, 9, c).b(25, 37, 0, 6, 9, 11, c).b(38, 48, 0, 4, 0, 6, c).b(33, 38, 3, 7, 5, 9, NOIR).b(46, 48, 1, 3, 3, 5, NOIR)
    for x in range(39, 47, 2):
        m.b(x, x + 1, 3, 4, 0, 2, CREME)
    tube(m, (27, 6, 9), (24, 16, 13), 2, 1.4, c2); tube(m, (24, 16, 13), (31, 20, 19), 1.4, .8, OS)
    return m


def derrick():
    m = Modele()
    c = BOIS_S
    m.b(-30, 30, 0, 17, 0, 4, '#4b3a30').b(-29, 29, 0, 16, 3, 4, '#5f4a3c', True).cz(0, 0, 5, 4, 10, ACIER_S).b(-1, 1, 0, 1, 4, 92, ACIER)
    for z in range(4, 92):
        s = 13.5 - (z - 4) * .1
        m.b(s - 3, s, s - 3, s, z, z + 1, c)
        if (z - 4) % 16 < 2:
            m.b(0, s, s - 2, s, z, z + 1, BOIS).b(s - 2, s, 0, s, z, z + 1, BOIS)
        f = ((z - 4) % 16) / 16
        k = s * abs(1 - 2 * f)
        m.b(max(0, k - 1), k + 1, s - 1, s, z, z + 1, '#5a3a26').b(s - 1, s, max(0, k - 1), k + 1, z, z + 1, '#5a3a26')
    m.b(0, 8, 0, 8, 90, 93, '#844a2c').cy(0, 97, 4, 0, 2, ACIER).b(0, 1, 2, 3, 92, 99, ACIER_S).b(20, 28, 4, 14, 4, 14, '#844a2c').b(20, 28, 4, 14, 13, 14, '#9a5a38')
    return m.symX()


def roc(k):
    """Mesa : des blocs serrés les uns contre les autres, à strates, symétriques dans les deux sens."""
    R = [26, 40, 62][k % 3]
    r = np.random.default_rng(k * 77 + 5)
    m = Modele()
    H = int(R * r.uniform(.72, .95))
    strates = [['#a9592f', '#bd6b3d', '#8f4527'], ['#9a4e29', '#b06038', '#7f3d20'], ['#b2643a', '#c87d4f', '#975030']][k % 3]
    X, Y, Z = np.arange(128) - 64 + .5, np.arange(64) + .5, np.arange(AZ_) + .5
    X, Y, Z = np.meshgrid(X, Y, Z, indexing='ij')
    blocs = [(0, 0, R * r.uniform(.5, .62), R * r.uniform(.5, .62), H)]                     # le bloc central, puis ceux qui l'entourent
    for i in range(5 + k % 3):
        a, d = (i + r.uniform(.1, .9)) / (5 + k % 3) * math.pi / 2, R * r.uniform(.42, .62)
        blocs.append((d * math.cos(a), d * math.sin(a), R * r.uniform(.24, .36), R * r.uniform(.24, .36), H * r.uniform(.3, .78)))
    blocs.append((0, 0, R * .86, R * .86, max(3, H * .12)))
    plein = np.zeros(X.shape, bool)
    for cx, cy, a, b, h in blocs:
        h = round(h)
        f = 1 - .13 * np.floor(Z / max(h, 1) * 3) / 3 + np.where((Z // 4) % 3 == 1, .035, 0)      # se resserre par paliers, corniches
        f = np.where(Z > h - 2, f - .07, f)
        dx = np.minimum(np.abs(X - cx), np.abs(X + cx)) / (a * np.maximum(f, .1))
        dy = np.minimum(np.abs(Y - cy), np.abs(Y + cy)) / (b * np.maximum(f, .1))
        plein |= (dx ** 3.4 + dy ** 3.4 < 1) & (Z < h) & (X ** 2 + Y ** 2 < (R + .5) ** 2)
    s = (slice(64, 192), slice(0, 64), slice(0, AZ_))
    for i, c in enumerate(strates):
        m._pose(s, plein & ((Z // 4 + k) % 3 == i), c, False)
    g = m.g
    haut = (g > 0) & ~np.concatenate([g[:, :, 1:] > 0, np.zeros_like(g[:, :, :1], bool)], axis=2)      # dessus ensablé
    m._pose((slice(None),) * 3, haut, teinte(strates[1], 1.2), True)
    m.grain(teinte(strates[1], 1.2), teinte(strates[1], 1.36), .12, 30)
    for i, c in enumerate(strates):
        m.grain(c, strates[(i + 1) % 3], .06, 20 + i)
    return m.symX()


def cactus():
    m = Modele()
    c, c2 = '#5f7a35', '#7a9845'
    m.cz(0, 0, 5, 0, 38, c).el(0, 0, 38, 5, 5, 4, c)
    tube(m, (0, 5, 16), (0, 13, 17), 3, 3, c); tube(m, (0, 13, 17), (0, 13, 29), 3, 3, c)
    for a in range(0, 8):
        x, y = 4.6 * math.cos(a * math.pi / 4), 4.6 * math.sin(a * math.pi / 4)
        if y >= -.1:
            m.b(x - .5, x + .5, max(0, y - .5), max(0, y - .5) + 1, 1, 38, c2, True)
    m.b(-1, 1, 0, 1, 41, 44, '#ff7aa8').b(-2, 2, 0, 2, 42, 43, '#ff7aa8').b(-1, 1, 12, 14, 31, 34, '#ff7aa8')
    return m.symX()


def panneau():
    m = Modele()
    m.b(-1, 1, 0, 2, 0, 30, BOIS_S).b(1, 3, 0, 15, 18, 32, BOIS).b(1, 3, 0, 15, 24, 25, '#6e4526').b(3, 4, 0, 13, 20, 22, NOIR)
    for y0, y1, z in ((0, 3, 29), (3, 6, 28), (6, 9, 26)):
        m.b(3, 4, y0, y1, z - 2, z, DANGER)
    return m


# ---------------- BUTIN ET PROJECTILES ----------------
def ecrou(c, c2, r):
    m = Modele()
    h = [(r * math.cos(k * math.pi / 3), r * math.sin(k * math.pi / 3)) for k in range(6)]
    m.po(h, 0, 4, c).po(h, 3, 4, c2, sur=True).cz(0, 0, r * .42, 0, 4, 0)
    return m.symX()


def balle():
    m = Modele()
    return m.b(-5, 4, 0, 1, 0, 2, '#ffd98a+lum').b(4, 6, 0, 1, 0, 2, '#fff6d8+lum')


def balle_e():
    m = Modele()
    return m.el(0, 0, 4, 4, 4, 4, '#ff2f55+lum').b(-1, 1, 0, 1, 7, 8, '#ffe3e6+lum').symX()


def obus():
    m = Modele()
    return m.cx(-6, 3, 0, 4, 3.6, '#2a2320').cx(3, 8, 0, 4, 3.6, '#c98b2e', .8).cx(-5, -3, 0, 4, 4, OR).cx(-7, -6, 0, 4, 2.4, L_AMBRE)


def roquette():
    m = Modele()
    return m.cx(-9, 5, 0, 4, 2.2, CREME).cx(5, 10, 0, 4, 2.2, DANGER, .6).b(-9, -5, 2, 4, 3, 5, DANGER).b(-9, -5, 0, 1, 6, 8, DANGER).cx(-11, -9, 0, 4, 1.6, L_AMBRE)


def glacon():
    m = Modele()
    pic_x(m, 0, 0, 3, 9, 3, '#bff2ff+lum', 3)
    return m.b(-5, 0, 0, 2, 1, 5, '#8fd8f0')


# ---------------- ICÔNES DES AMÉLIORATIONS ----------------
def i_v8():
    m = Modele()
    m.b(-17, 17, 0, 6, 0, 12, '#6b625a').b(-17, 17, 6, 11, 2, 12, ACIER_S)
    for x in (-12, -4, 4, 12):
        m.cz(x, 8, 3.5, 11, 17, '#c22c18').cz(x, 8, 2.4, 17, 19, OR).b(x - 1, x + 1, 11, 15, 5, 8, CUIVRE)
    return m.b(-9, 9, 0, 5, 12, 21, ACIER).b(-7, 7, 0, 3, 21, 25, ACIER_C).b(7, 9, 0, 4, 17, 21, NOIR).symX()


def i_bli():
    m = Modele()
    m.b(-3, 3, 0, 18, 0, 30, '#6b625a').b(3, 5, 0, 16, 3, 27, ACIER).b(3, 5, 0, 1, 3, 27, ACIER_S).b(4, 5, 0, 16, 14, 16, L_AMBRE)
    for y in (3, 13):
        for z in (5, 11, 19, 25):
            m.b(5, 6, y, y + 2, z, z + 2, ACIER_C)
    return m


def i_cad():
    m = Modele()
    return m.cz(0, 0, 12, 0, 22, '#2a1d17').cz(0, 0, 12.6, 6, 15, '#edbc36').cz(0, 0, 11, 21, 23, ACIER).cz(0, 0, 3, 23, 27, ACIER_S).el(0, 0, 30, 3, 3, 4, L_AMBRE).b(10, 13, 0, 3, 8, 13, DANGER, True)


def i_deg():
    m = Modele()
    for y in (0, 11):
        m.cz(0, y, 5, 0, 19, OR).cz(0, y, 5.5, 1, 3, '#8a5a1e').cz(0, y, 5, 19, 32, CUIVRE, .8)
    return m


def i_por():
    m = Modele()
    return m.cx(-18, 2, 0, 13, 5, '#5a4238').cx(-20, -17, 0, 13, 6, OR).cx(0, 3, 0, 13, 7, OR).cx(2, 18, 0, 13, 7, '#c98b2e', 8.5).cx(17, 20, 0, 13, 9, OR).cx(18, 21, 0, 13, 6.6, '#7fd0e6+ver').cz(0, 0, 3, 0, 7, ACIER).cz(0, 0, 8, 0, 2, ACIER_S)


def i_buf():
    m = Modele()
    pts = [(-6, 0), (-6, 14), (-10, 20), (-6, 25), (2, 20), (7, 10), (8, 0)]
    m.po(pts, 0, 15, ACIER).po(pts, 14, 15, ACIER_C, sur=True).raies(-10, 9, 0, 26, 5, 10, '#c98b2e', 4)
    pic_x(m, 7, 0, 4, 12, 8, e=3)
    pic_x(m, 2, 13, 18, 12, 8, e=3)
    return m


def i_nit():
    m = Modele()
    m.cx(-15, 13, 8, 9, 7, '#2f6fb0').cx(13, 16, 8, 9, 6, '#4a8fd0', 3).cx(16, 21, 8, 9, 2.6, ACIER).cx(-8, -5, 8, 9, 7.4, CREME).cx(4, 7, 8, 9, 7.4, CREME)
    return m.cx(-17, -15, 8, 9, 5, L_CYAN).b(-8, -5, 0, 4, 7, 11, ACIER_S)


def i_cri():
    m = Modele()
    for r, c in ((18, DANGER), (13, CREME), (8.5, DANGER), (4, CREME)):
        m.cz(0, 0, r, 0, 4, c)
    return m.b(-20, 20, 0, 1, 4, 6, NOIR).b(-1, 1, 0, 20, 4, 6, NOIR).cz(0, 0, 2, 4, 7, L_ROUGE).symX()


def i_las():
    m = Modele()
    for k in range(80):
        a = k / 80 * 2 * math.pi
        m.el(21 * math.cos(a), abs(15 * math.sin(a)), 4, 3.2, 3.2, 3.2, '#c98b2e' if k % 8 < 5 else '#8a5a1e')
    return m.b(17, 25, 0, 4, 1, 9, DANGER).b(-23, -19, 0, 4, 1, 9, ROUILLE)


def i_pou():
    m = Modele()
    for x, y, r in ((0, 0, 11), (-12, 7, 8), (12, 7, 8), (-6, 12, 6), (7, 13, 6), (0, 5, 10)):
        m.el(x, y, r * .8, r, r, r * .9, '#a8a23a')
    for x, y, r in ((0, 0, 7), (-12, 7, 5), (12, 7, 5)):
        m.el(x, y, r * 1.6, r, r, r * .8, '#d8d26a')
    return m.grain('#a8a23a', '#bcb64c', .2, 11).b(2, 4, 4, 6, 18, 20, L_VERT).symX()


def i_gun():
    m = Modele()
    return m.cz(0, 0, 13, 0, 6, ROUGE).cz(0, 0, 11, 5, 6, ROUGE_C).b(-8, 7, 0, 7, 6, 16, '#5d544c').b(-8, 7, 0, 6, 16, 17, ACIER).cx(7, 27, 4, 12, 2.8, '#2a1d17').cx(24, 28, 4, 12, 3.4, OR).b(6, 8, 0, 10, 6, 19, ACIER)


def i_rep():
    m = Modele()
    m.b(-12, 12, 0, 17, 0, 16, '#d6c39c').b(-12, 12, 0, 17, 13, 16, '#ece0c0').b(-12, 12, 0, 17, 12, 13, ACIER_S)
    m.b(-9, 9, 0, 3, 15, 16, DANGER).b(-3, 3, 0, 9, 15, 16, DANGER).b(-2, 2, 0, 7, 19, 21, NOIR).b(-2, 2, 6, 7, 16, 20, NOIR).b(12, 13, 0, 3, 9, 14, OR)
    return m


# ---------------- catalogue : dossier -> {nom: fonction} ----------------
NIV = (1, 3, 5)
TOURELLES = {'tgat': tgat, 'tcan': tcan, 'tfla': tfla, 'troq': troq, 'tbar': tbar, 'tazo': tazo, 'taci': taci, 'tgaz': tgaz, 'thar': thar}
CATALOGUE = {
    'camion': {'cab': cab, 'tgun': tgun},
    'wagons': {f'{i}{n}': (lambda i=i, n=n: remorque(i, n)) for i in REMORQUES for n in NIV} | {'base': lambda: base('#8c6a2f', '#e0b040')},
    'tourelles': {f'{i}{n}': (lambda f=f, n=n: f(n)) for i, f in TOURELLES.items() for n in NIV},
    'ennemis': {'moto': moto, 'jeep': jeep, 'tjeep': tjeep, 'kami': kami, 'brute': brute, 'mort': mort, 'elite': elite},
    'boss': {'bosst': bosst, 'tboss': tboss} | {f'bossw{k}': (lambda k=k: bossw(k)) for k in 'gmfn'},
    'zombies': {f'marcheur{k}': (lambda k=k: marcheur(k)) for k in 'abc'} | {f'coureur{k}': (lambda k=k: coureur(k)) for k in 'abc'} | {'gonfle': gonfle, 'hurleur': hurleur, 'colosse': colosse, 'fossoyeur': fossoyeur},
    'aventure': {'bus': bus, 'cuve': cuve, 'maisona': lambda: maison('a'), 'maisonb': lambda: maison('b'), 'mur': mur, 'tour': tour, 'porte': porte, 'tente': tente, 'borne': borne},
    'decor': {'baril': baril, 'epave': epave, 'arbre': arbre, 'os': os, 'derrick': derrick, 'cactus': cactus, 'panneau': panneau} | {f'roc{k}': (lambda k=k: roc(k)) for k in range(9)},
    'objets': {'drone': drone, 'fut': fut, 'lame': lame, 'mine': mine, 'caisse': caisse, 'bidon': bidon, 'xp1': lambda: ecrou('#2aa9a0', '#58f0e2+lum', 6), 'xp5': lambda: ecrou('#8fe8e0', '#d8fffb+lum', 9),
               'balle': balle, 'balle_e': balle_e, 'obus': obus, 'roquette': roquette, 'glacon': glacon},
    'icones': {'i_v8': i_v8, 'i_bli': i_bli, 'i_cad': i_cad, 'i_deg': i_deg, 'i_por': i_por, 'i_buf': i_buf, 'i_nit': i_nit, 'i_cri': i_cri, 'i_las': i_las, 'i_pou': i_pou, 'i_gun': i_gun, 'i_rep': i_rep},
}
