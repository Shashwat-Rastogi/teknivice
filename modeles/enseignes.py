"""L'enseigne au-dessus du grand mur : plusieurs versions, une seule posée (CHOIX).

Vue par le public, la lecture va de +x vers -x. Tout est centré en x et posé sur z = 0.
"""
import math
import random

from forme import LETTRES, Forme, texte

MOT = 'TEKNIVICE'
CHOIX = 'gaffer'
Y, RELIEF = 0.25, 0.05

# Des lettres en traits droits, dans un carré de 1 sur 1 : (x, z) du départ et de l'arrivée, x vers la droite du lecteur.
TRAITS = {
    'T': [((0, 1), (1, 1)), ((.5, 1), (.5, 0))],
    'E': [((0, 0), (0, 1)), ((0, 1), (1, 1)), ((0, .52), (.8, .52)), ((0, 0), (1, 0))],
    'K': [((0, 0), (0, 1)), ((0, .40), (.95, 1)), ((.30, .58), (1, 0))],
    'N': [((0, 0), (0, 1)), ((0, 1), (1, 0)), ((1, 0), (1, 1))],
    'I': [((.5, 0), (.5, 1))],
    'V': [((0, 1), (.5, 0)), ((.5, 0), (1, 1))],
    'C': [((1, 1), (0, 1)), ((0, 1), (0, 0)), ((0, 0), (1, 0))]}
LARGES = {'I': 0.30}


def tordu(mot=MOT, large=0.72, ecart=0.30, penche=7, saute=0.08, depasse=0.09, graine=6):
    """Les traits du mot, posés de travers comme à la main : [((x, z), (x, z))], la hauteur d'une lettre vaut 1."""
    r = random.Random(graine)
    out, x = [], 0.0
    for lettre in mot:
        l = LARGES.get(lettre, large)
        angle, dz = math.radians(r.uniform(-penche, penche)), r.uniform(-saute, saute)
        for a, b in TRAITS[lettre]:
            bouts = []
            for (u, v), (u2, v2) in ((a, b), (b, a)):
                n = math.hypot((u - u2) * l, v - v2) or 1
                plus = r.uniform(0.2, 1) * depasse
                px, pz = (u - .5) * l + (u - u2) * l / n * plus, v - .5 + (v - v2) / n * plus
                bouts.append((x + l / 2 + px * math.cos(angle) - pz * math.sin(angle), .5 + dz + px * math.sin(angle) + pz * math.cos(angle)))
            out.append(tuple(bouts))
        x += l + ecart
    return [tuple((px - (x - ecart) / 2, pz) for px, pz in trait) for trait in out]


def barre(f, a, b, large, y=Y, relief=RELIEF):
    """Une barre plate entre deux points (x du lecteur, z)."""
    (xa, za), (xb, zb) = (-a[0], a[1]), (-b[0], b[1])
    n = math.hypot(xb - xa, zb - za)
    u, v = -(zb - za) / n * large / 2, (xb - xa) / n * large / 2
    coins = [(xa - u, za - v), (xb - u, zb - v), (xb + u, zb + v), (xa + u, za + v)]
    f.face('led', [(x, y + relief, z) for x, z in coins], (0, 1, 0))
    f.face('led', [(x, y, z) for x, z in coins], (0, -1, 0))
    for (x0, z0), (x1, z1) in zip(coins, coins[1:] + coins[:1]):
        f.face('led', [(x0, y, z0), (x1, y, z1), (x1, y + relief, z1), (x0, y + relief, z0)], ((x0 + x1) / 2 - (xa + xb) / 2, 0, (z0 + z1) / 2 - (za + zb) / 2))
    return f


def pixels(haut=0.72):
    """Des carrés, comme sur un vieil afficheur."""
    return texte('led', MOT, haut, Y, RELIEF)


def gaffer(haut=0.80):
    """Des barres de LED scotchées à la va-vite : ça dépasse et ça penche."""
    f = Forme()
    for a, b in tordu():
        barre(f, tuple(c * haut for c in a), tuple(c * haut for c in b), 0.105 * haut)
    return f.transforme(lambda p: (p[0], p[1], p[2] + 0.12))


def neon(haut=0.78):
    """Un tube double, presque droit."""
    f = Forme()
    for i, (a, b) in enumerate(tordu(penche=1.5, saute=0.01, depasse=0.0, large=0.66, ecart=0.34)):
        a, b = (tuple(c * haut for c in p) for p in (a, b))
        n = math.hypot(b[0] - a[0], b[1] - a[1])
        ux, uz = -(b[1] - a[1]) / n * 0.034, (b[0] - a[0]) / n * 0.034
        for s in (-1, 1):
            barre(f, (a[0] + s * ux, a[1] + s * uz), (b[0] + s * ux, b[1] + s * uz), 0.022, relief=0.03)
    return f.transforme(lambda p: (p[0], p[1], p[2] + 0.06))


def caissons(haut=0.86):
    """Chaque point des lettres est un petit caisson, avec son haut-parleur."""
    f, pas, e = Forme(), haut / 7, 0.012
    large = (len(MOT) * 6 - 1) * pas
    for i, lettre in enumerate(MOT):
        for ligne, bits in enumerate(LETTRES[lettre].split()):
            for col, bit in enumerate(bits):
                if bit == '0':
                    continue
                x, z, r = large / 2 - (i * 6 + col + .5) * pas, haut - (ligne + .5) * pas, pas * 0.46
                f.fente('led', x - r, x + r, z - r, z + r, Y + RELIEF, (x - r + e, x + r - e, z - r + e, z + r - e))
                f.disque('led', (x, Y + RELIEF, z), r * 0.52, (0, 1, 0), 8)
    return f


def fleche(haut=0.52):
    """Le panneau de bord de route : le mot dans une grosse flèche."""
    f = Forme()
    traits = tordu(penche=4, saute=0.04, depasse=0.05, graine=11)
    for a, b in traits:
        barre(f, (a[0] * haut - 0.12, a[1] * haut + 0.22), (b[0] * haut - 0.12, b[1] * haut + 0.22), 0.11 * haut)
    l, h, p = max(abs(x) for t in traits for x, _ in t) * haut + 0.20, haut + 0.44, 0.62
    contour = [(-l - 0.10, 0.02), (l - 0.10, 0.0), (l - 0.14, -0.13), (l + p, h / 2), (l - 0.10, h + 0.15), (l - 0.08, h), (-l - 0.10, h - 0.03), (-l + 0.06, h / 2)]
    for a, b in zip(contour, contour[1:] + contour[:1]):
        barre(f, a, b, 0.045)
    return f.transforme(lambda q: (q[0] + p / 2, q[1], q[2] + 0.17))


ENSEIGNES = {'gaffer': gaffer, 'fleche': fleche, 'caissons': caissons, 'neon': neon, 'pixels': pixels}


def enseigne():
    return ENSEIGNES[CHOIX]()
