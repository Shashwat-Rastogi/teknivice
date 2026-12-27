"""La régie façade, face au mur : la table du gars des lumières, le vidéoprojecteur du mapping et la rubalise autour.

Repère : +y vers le mur. Ceux qui tiennent la régie sont du côté -y. La table du DJ est un objet du jeu, posé à côté.
"""
import math

from forme import Forme

TABLE = (1.70, 0.74, 0.86)                  # large, profond, haut
OBJECTIF = (0.0, 0.27, 2.86)                # d'où part l'image, dans le repère du projecteur
COULEURS_TOUCHES = ('rouge', 'blanc', 'violet', 'sangle_bleue', 'blanc')


def _flight(f, x, y, w, d, h, z=0.0):
    """Une caisse de transport : panneaux noirs, arêtes et coins alu."""
    f.boite('charbon', x - w / 2, x + w / 2, y - d / 2, y + d / 2, z, z + h)
    e = 0.014
    for sx in (-1, 1):
        for sy in (-1, 1):
            f.boite('alu', x + sx * w / 2 - e, x + sx * w / 2 + e, y + sy * d / 2 - e, y + sy * d / 2 + e, z, z + h + e / 2)
        f.boite('alu', x + sx * w / 2 - e, x + sx * w / 2 + e, y - d / 2, y + d / 2, z + h - e, z + h + e / 2)
    for sy in (-1, 1):
        f.boite('alu', x - w / 2, x + w / 2, y + sy * d / 2 - e, y + sy * d / 2 + e, z + h - e, z + h + e / 2)
        f.boite('alu', x - w / 2, x + w / 2, y + sy * d / 2 - 0.004, y + sy * d / 2 + 0.004, z + h * 0.72, z + h * 0.72 + 0.03)
        f.boite('ardoise', x - 0.06, x + 0.06, y + sy * d / 2 - 0.012, y + sy * d / 2 + 0.012, z + h * 0.35, z + h * 0.50)
    return f


def _pupitre(x, y):
    """Un point du dessus incliné de la console : x en travers, y de -0.25 (vers l'opérateur) à 0.25."""
    return (x, y, TABLE[2] + 0.045 + (y + 0.25) * 0.16)


def _console(f, cx=-0.18, w=0.92):
    z = TABLE[2]
    a, b = cx - w / 2, cx + w / 2
    f.boite('ardoise', a, b, -0.25, 0.25, z, z + 0.045, sauf='h')
    for x, s in ((a, -1), (b, 1)):
        f.face('ardoise', [(x, -0.25, z + 0.045), (x, 0.25, z + 0.045), (x, 0.25, z + 0.125)], (s, 0, 0))
    f.face('ardoise', [(a, 0.25, z + 0.04), (b, 0.25, z + 0.04), (b, 0.25, z + 0.125), (a, 0.25, z + 0.125)], (0, 1, 0))
    f.face('charbon', [_pupitre(a, -0.25), _pupitre(b, -0.25), _pupitre(b, 0.25), _pupitre(a, 0.25)], (0, -0.2, 1))

    def pave(mat, x, y, dx, dy, h):
        p = _pupitre(x, y)
        f.boite(mat, x - dx, x + dx, y - dy, y + dy, p[2] - 0.004, p[2] + h)
    for i in range(15):                                 # les faders, chacun à sa hauteur
        x = a + 0.06 + i * 0.040
        pave('noir', x, -0.135, 0.003, 0.055, 0.001)
        pave('blanc' if i % 5 else 'rouge', x, -0.135 + 0.045 * math.sin(i * 1.7), 0.012, 0.007, 0.016)
        pave(COULEURS_TOUCHES[i % 5], x, -0.035, 0.010, 0.010, 0.006)
        pave(COULEURS_TOUCHES[(i + 2) % 5], x, 0.000, 0.010, 0.010, 0.006)
    for i in range(3):                                  # la partie de droite : boutons et molettes
        for k in range(4):
            pave(COULEURS_TOUCHES[(i + k) % 5], b - 0.05 - i * 0.05, -0.17 + k * 0.05, 0.014, 0.014, 0.006)
    return f


def _portable(f, x, y, tourne):
    g = Forme().boite('alu', -0.17, 0.17, -0.12, 0.12, 0, 0.018)
    g.boite('noir', -0.145, 0.145, -0.03, 0.10, 0.018, 0.021)
    ecran = [(-0.17, 0.12, 0.018), (0.17, 0.12, 0.018), (0.17, 0.20, 0.235), (-0.17, 0.20, 0.235)]
    g.face('noir', ecran, (0, -1, 0.3)).face('alu', [(px, py + 0.008, pz) for px, py, pz in ecran], (0, 1, -0.3))
    return f.ajoute(g, x, y, TABLE[2], tourne)


PORTABLE = (0.55, -0.06, -0.18)


def table():
    """La table lumière : deux flights, une planche, une jupe noire vers le mur, la console, l'ordi, une lampe."""
    f, (w, d, h) = Forme(), TABLE
    for s in (-1, 1):
        _flight(f, s * 0.54, 0, 0.56, 0.60, h - 0.03)
        f.boite('ardoise', s * 0.54 - 0.24, s * 0.54 + 0.24, -0.26, 0.26, -0.35, 0.0, sauf='h')     # cales, si le terrain penche
    f.boite('bois', -w / 2, w / 2, -d / 2, d / 2, h - 0.03, h)
    n = 14                                              # la jupe, en plis
    for i in range(n):
        a, b = -w / 2 + w * i / n, -w / 2 + w * (i + 1) / n
        ya, yb = d / 2 + (0.03 if i % 2 else 0.008), d / 2 + (0.008 if i % 2 else 0.03)
        f.deux_faces('bache', [(a, ya, -0.1), (b, yb, -0.1), (b, yb, h + 0.003), (a, ya, h + 0.003)])
    _console(f)
    _portable(f, *PORTABLE)
    coude = [(-0.72, 0.20, h), (-0.72, 0.20, h + 0.30), (-0.66, 0.12, h + 0.40), (-0.56, 0.02, h + 0.38)]
    for p, q in zip(coude, coude[1:]):
        f.tube('noir', p, q, 0.008, 5)
    f.cone('noir', coude[-1], 0.018, 0.034, (0.3, -0.3, -1), 0.05, 8)
    f.boite('noir', 0.30, 0.34, -0.20, -0.16, h, h + 0.12).disque('rouge', (0.32, -0.205, h + 0.09), 0.012, (0, -1, 0), 6)   # talkie
    f.cone('blanc', (0.74, 0.18, h), 0.030, 0.036, (0, 0, 1), 0.10, 10)                                                       # le gobelet
    _flight(f, 1.05, -1.25, 0.80, 0.50, 0.55)
    _flight(f, -1.25, -1.15, 0.50, 0.50, 0.48)
    return f


def lueurs():
    """Ce qui est allumé sur la table : l'écran de la console, celui de l'ordi, les rangées de boutons."""
    f, h = Forme(), TABLE[2]
    f.face('led', [(-0.50, 0.255, h + 0.13), (0.14, 0.255, h + 0.13), (0.14, 0.30, h + 0.30), (-0.50, 0.30, h + 0.30)], (0, -1, 0.25))
    x, y, t = PORTABLE
    g = Forme().face('led', [(-0.155, 0.1215, 0.030), (0.155, 0.1215, 0.030), (0.155, 0.195, 0.225), (-0.155, 0.195, 0.225)], (0, -1, 0.3))
    f.ajoute(g, x, y, h, t)
    for i in range(15):
        p = _pupitre(-0.58 + i * 0.040, 0.075)
        f.boite('led', p[0] - 0.008, p[0] + 0.008, p[1] - 0.006, p[1] + 0.006, p[2], p[2] + 0.004)
    return f


def projecteur():
    """Le vidéoprojecteur du mapping, sur un pied haut pour passer au-dessus des têtes. L'image sort vers +y."""
    f = Forme()
    z = OBJECTIF[2]
    f.tube('charbon', (0, 0, 0.35), (0, 0, z - 0.14), 0.028, 10).tube('alu', (0, 0, 1.5), (0, 0, z - 0.14), 0.020, 10)
    for i in range(3):
        a = 2 * math.pi * i / 3 + math.pi / 2
        c, s = math.cos(a), math.sin(a)
        f.tube('charbon', (0, 0, 1.15), (0.75 * c, 0.75 * s, 0), 0.018, 6).tube('charbon', (0, 0, 0.42), (0.44 * c, 0.44 * s, 0.48), 0.012, 5)
        f.tube('charbon', (0.75 * c, 0.75 * s, 0), (0.80 * c, 0.80 * s, -0.25), 0.018, 6)
    f.boite('bois', -0.27, 0.27, -0.24, 0.24, z - 0.14, z - 0.12)
    f.boite('ardoise', -0.24, 0.24, -0.21, 0.21, z - 0.11, z + 0.09)
    f.boite('noir', -0.242, 0.242, -0.18, 0.10, z - 0.06, z + 0.02)
    f.cone('charbon', (OBJECTIF[0], 0.20, z), 0.062, 0.055, (0, 1, 0), 0.06, 14).disque('noir', (OBJECTIF[0], 0.262, z), 0.052, (0, 1, 0), 14)
    f.grille_plane('grille', 0.09, 0.22, z - 0.08, z + 0.06, 0.2115)
    points = [(0.10, -0.21, z - 0.03), (0.06, -0.26, z - 0.5), (0.05, -0.06, 1.2), (0.10, -0.05, 0.05), (0.5, -0.8, 0.02)]
    for p, q in zip(points, points[1:]):
        f.tube('noir', p, q, 0.007, 4)
    f.deux_faces('sangle_bleue', [(-0.20, 0.215, z - 0.115), (-0.16, 0.215, z - 0.115), (-0.16, 0.215, z + 0.093), (-0.20, 0.215, z + 0.093)])
    return f


def enclos(large=5.6, profond=3.4):
    """Six piquets et la rubalise, ouverte derrière pour entrer."""
    f = Forme()
    coins = [(-large / 2, -profond / 2), (-large / 2, profond / 2), (0, profond / 2 + 0.05), (large / 2, profond / 2), (large / 2, -profond / 2)]
    for x, y in coins:
        for k in range(8):
            f.tube('rouge' if k % 2 else 'blanc', (x, y, k * 0.14 - (0.5 if k == 0 else 0)), (x, y, (k + 1) * 0.14), 0.022, 8)
    for a, b in zip(coins, coins[1:]):
        n = 22
        for z, mou in ((1.04, 0.10), (0.58, 0.08)):
            for i in range(n):
                p, q = i / n, (i + 1) / n
                (xa, ya, za), (xb, yb, zb) = ((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z - mou * 4 * t * (1 - t)) for t in (p, q))
                f.deux_faces('blanc' if i % 2 else 'rouge', [(xa, ya, za - 0.035), (xb, yb, zb - 0.035), (xb, yb, zb + 0.035), (xa, ya, za + 0.035)])
    return f
