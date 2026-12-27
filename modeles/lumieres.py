"""Tout ce qui brille : faisceaux de lyres, nappes laser, LED de l'anneau, stroboscopes, enseigne.

Les faisceaux partent de l'origine et vont vers +y : le mod n'a plus qu'à les orienter.
"""
import math

from forme import Forme, texte
from structures import ANNEAU_R, ANNEAU_Y, ANNEAU_Z, PORTIQUE_H, PORTIQUE_Y0

# rouge, vert, bleu entre 0 et 1
TEINTES = {'rouge': (1.0, 0.03, 0.02), 'vert': (0.03, 1.0, 0.08), 'bleu': (0.05, 0.16, 1.0),
           'violet': (0.62, 0.05, 1.0), 'ambre': (1.0, 0.42, 0.04), 'blanc': (1.0, 0.97, 0.92)}
TEINTES_LASER = ('vert', 'rouge', 'bleu', 'violet')
TEINTES_FAISCEAU = ('rouge', 'vert', 'bleu', 'violet', 'ambre', 'blanc')
TEINTES_LED = ('rouge', 'bleu', 'violet', 'vert', 'blanc')
TEINTES_MAPPING = ('bleu', 'violet', 'vert')

FAISCEAU_LONG = 32.0
FORCES = {'faisceau': (3.0, 7.0, 14.0), 'laser': (120.0, 400.0)}      # du plus doux au plus fort, au choix dans le mod
LASER_LONG = 85.0


def _alpha(a):
    return bytes((255, 255, 255, max(0, min(255, round(a * 255)))))


def faisceau():
    """Un cône qui s'élargit et se perd dans la nuit : huit voiles l'un dans l'autre, sans bord net, et la lentille."""
    f = Forme()
    f.disque('faisceau', (0, 0.175, 0), 0.115, (0, 1, 0), 12)
    etapes = 10
    couches = 8
    for c in range(couches):
        part = 1 - c / couches                          # du halo (1) au cœur
        r0, r1, force, n = 0.105 * part, 1.15 * part, 0.035 + 0.075 * (1 - part), 14
        for k in range(etapes):
            a, b = (k / etapes) ** 1.7, ((k + 1) / etapes) ** 1.7
            ca, cb = _alpha(force * (1 - a) ** 2.4), _alpha(force * (1 - b) ** 2.4)
            ra, rb = r0 + (r1 - r0) * a, r0 + (r1 - r0) * b
            for i in range(n):
                t, u = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
                pts = [(ra * math.cos(t), a * FAISCEAU_LONG, ra * math.sin(t)), (ra * math.cos(u), a * FAISCEAU_LONG, ra * math.sin(u)),
                       (rb * math.cos(u), b * FAISCEAU_LONG, rb * math.sin(u)), (rb * math.cos(t), b * FAISCEAU_LONG, rb * math.sin(t))]
                f.face('faisceau', pts, (math.cos((t + u) / 2), 0, math.sin((t + u) / 2)), [ca, ca, cb, cb])
    return f


PROJECTION = (13.4, 3.55, 1.75)       # jusqu'où va l'image, sa demi-largeur et sa demi-hauteur là-bas


def projection():
    """La lumière du vidéoprojecteur : une pyramide à peine visible, de l'objectif (l'origine) vers +y."""
    f = Forme()
    f.disque('faisceau', (0, 0.03, 0), 0.045, (0, 1, 0), 12)
    long, w, h = PROJECTION
    etapes, couches = 8, 5
    for c in range(couches):
        part = 1 - c / couches
        for k in range(etapes):
            a, b = (k / etapes) ** 1.5, ((k + 1) / etapes) ** 1.5
            ca, cb = (_alpha(0.16 * (1 - t) ** 1.6 + 0.008) for t in (a, b))
            coins = [[((0.03 + w * t) * part * sx, 0.03 + long * t, (0.02 + h * t) * part * sz) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                     for t in (a, b)]
            for i, vers in enumerate(((0, 0, -1), (1, 0, 0), (0, 0, 1), (-1, 0, 0))):
                j = (i + 1) % 4
                f.face('faisceau', [coins[0][i], coins[0][j], coins[1][j], coins[1][i]], vers, [ca, ca, cb, cb])
    return f


def _trait(f, direction, long=LASER_LONG, e=0.016):
    """Un trait laser : deux lames croisées, visibles des deux côtés."""
    n = math.sqrt(sum(c * c for c in direction))
    d = tuple(c / n for c in direction)
    if abs(d[2]) < 0.9:
        u = (d[1], -d[0], 0.0)
    else:
        u = (1.0, 0.0, 0.0)
    m = math.sqrt(sum(c * c for c in u))
    u = tuple(c / m for c in u)
    v = (u[1] * d[2] - u[2] * d[1], u[2] * d[0] - u[0] * d[2], u[0] * d[1] - u[1] * d[0])
    pas = ((0.0, 1.0), (0.25, 0.80), (0.60, 0.35), (1.0, 0.0))
    for (a, fa), (b, fb) in zip(pas, pas[1:]):
        ea, eb = e * (1 + a), e * (1 + 1.5 * b)
        for w in (u, v):
            f.deux_faces('laser', [tuple(d[k] * a * long + w[k] * ea for k in range(3)), tuple(d[k] * a * long - w[k] * ea for k in range(3)),
                                   tuple(d[k] * b * long - w[k] * eb for k in range(3)), tuple(d[k] * b * long + w[k] * eb for k in range(3))],
                         [_alpha(fa), _alpha(fa), _alpha(fb), _alpha(fb)])


def eventail(traits=11, ouverture=70):
    """Une nappe : des traits en éventail à plat."""
    f = Forme()
    for i in range(traits):
        a = math.radians(-ouverture / 2 + ouverture * i / (traits - 1))
        _trait(f, (math.sin(a), math.cos(a), 0))
    return f


def tunnel(traits=18, demi=13):
    """Un tunnel : des traits sur un cône."""
    f = Forme()
    for i in range(traits):
        a = 2 * math.pi * i / traits
        r = math.tan(math.radians(demi))
        _trait(f, (r * math.cos(a), 1.0, r * math.sin(a)))
    return f


def anneau():
    """Le tube LED du grand anneau et ses rayons."""
    f = Forme()
    y = ANNEAU_Y + 0.19
    n = 48
    for r, ep in ((ANNEAU_R + 0.10, 0.035), (ANNEAU_R - 0.10, 0.020)):
        for i in range(n):
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            f.tube('led', (r * math.cos(a), y, ANNEAU_Z + r * math.sin(a)), (r * math.cos(b), y, ANNEAU_Z + r * math.sin(b)), ep, 5)
    return f


def rayons():
    f = Forme()
    y = ANNEAU_Y + 0.19
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12
        f.tube('led', (0.55 * math.cos(a), y, ANNEAU_Z + 0.55 * math.sin(a)), (2.25 * math.cos(a), y, ANNEAU_Z + 2.25 * math.sin(a)), 0.03, 5)
    for i in range(24):
        a, b = 2 * math.pi * i / 24, 2 * math.pi * (i + 1) / 24
        f.tube('led', (0.5 * math.cos(a), y, ANNEAU_Z + 0.5 * math.sin(a)), (0.5 * math.cos(b), y, ANNEAU_Z + 0.5 * math.sin(b)), 0.03, 5)
    return f


def strobes():
    """Huit barres de stroboscope sur le pont avant du portique."""
    f = Forme()
    y = PORTIQUE_Y0 + 0.24
    for i in range(8):
        x = (-7.3 + 14.6 * i / 7)
        if abs(x) < ANNEAU_R:
            x = math.copysign(ANNEAU_R + 0.5, x)
        f.boite('led', x - 0.42, x + 0.42, y, y + 0.03, PORTIQUE_H - 0.08, PORTIQUE_H + 0.10)
    return f


def enseigne():
    """L'enseigne, au-dessus du mur, sous l'anneau."""
    return texte('led', 'POSE TA TEUF', 0.62, 0.25, 0.05)
