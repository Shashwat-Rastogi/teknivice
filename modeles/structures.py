"""Poutres en treillis alu, portique, griffes, et les corps des lyres accrochées dessus."""
import math

from forme import Forme, _unite, _vect


def treillis(stations, tube=0.024, diag=0.012, mat='alu'):
    """Une poutre carrée. `stations` : (centre, u, v, demi-largeur) le long de la poutre."""
    f = Forme()

    def coins(st):
        c, u, v, r = st
        return [tuple(c[k] + r * (a * u[k] + b * v[k]) for k in range(3)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    rangs = [coins(s) for s in stations]
    for n, (ra, rb) in enumerate(zip(rangs, rangs[1:])):
        for i in range(4):
            j = (i + 1) % 4
            f.tube(mat, ra[i], rb[i], tube, 4)
            f.tube(mat, ra[i] if n % 2 else ra[j], rb[j] if n % 2 else rb[i], diag, 3)
    for r in (rangs[0], rangs[-1]):
        for i in range(4):
            f.tube(mat, r[i], r[(i + 1) % 4], diag * 1.4, 3)
    return f


def poutre(a, b, largeur=0.40, travee=0.60, **k):
    d = tuple(q - p for p, q in zip(a, b))
    long = math.sqrt(sum(c * c for c in d))
    v = _unite(d)
    aide = (0, 0, 1) if abs(v[2]) < 0.9 else (0, 1, 0)
    u = _unite(_vect(aide, v))
    w = _vect(v, u)
    n = max(1, round(long / travee))
    return treillis([(tuple(a[k2] + d[k2] * i / n for k2 in range(3)), u, w, largeur / 2) for i in range(n + 1)], **k)


def lest(cote):
    """Le pied d'une tour : une platine d'acier au sol et quatre plots de béton posés dessus."""
    f, a, p = Forme(), cote / 2, 0.17
    f.boite('ardoise', -a, a, -a, a, -1.0, 0.025, sauf='b')
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - p - 0.02), sy * (a - p - 0.02)
            haut = trapeze_plot(p, 0.8)
            for (xa, ya), (xb, yb), (ha, ka), (hb, kb) in zip(trapeze_plot(p, 1), trapeze_plot(p, 1)[1:] + trapeze_plot(p, 1)[:1], haut, haut[1:] + haut[:1]):
                f.face('beton', [(x + xa, y + ya, 0.025), (x + xb, y + yb, 0.025), (x + hb, y + kb, 0.30), (x + ha, y + ka, 0.30)],
                       (xa + xb, ya + yb, 0.1))
            f.face('beton', [(x + u, y + v, 0.30) for u, v in haut], (0, 0, 1))
            f.tube('ardoise', (x - 0.05, y, 0.33), (x + 0.05, y, 0.33), 0.009, 4)
    return f


def trapeze_plot(p, k):
    return [(-p * k, -p * k), (p * k, -p * k), (p * k, p * k), (-p * k, p * k)]


def lyre(pendue=True):
    """Le corps d'une lyre : socle, fourche, tête ronde. Origine au centre de la tête (d'où part le faisceau)."""
    f, s = Forme(), 1 if pendue else -1
    z = 0.30 * s
    f.boite('noir', -0.15, 0.15, -0.15, 0.15, min(z, z + 0.11 * s), max(z, z + 0.11 * s))
    for c in (-1, 1):
        f.boite('charbon', min(c * 0.15, c * 0.20), max(c * 0.15, c * 0.20), -0.06, 0.06, min(-0.06 * s, z), max(-0.06 * s, z))
    n = 8
    prof = [(0.05, -0.17), (0.12, -0.12), (0.145, 0.0), (0.12, 0.12), (0.05, 0.17)]
    for (ra, ya), (rb, yb) in zip(prof, prof[1:]):
        for i in range(n):
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            m = (a + b) / 2
            f.face('noir', [(ra * math.cos(a), ya, ra * math.sin(a)), (ra * math.cos(b), ya, ra * math.sin(b)),
                            (rb * math.cos(b), yb, rb * math.sin(b)), (rb * math.cos(a), yb, rb * math.sin(a))],
                   (math.cos(m), 0, math.sin(m)))
    return f


# Le portique du mur principal : 16 m de large, 9 m de haut
PORTIQUE_L, PORTIQUE_H, PORTIQUE_Y0, PORTIQUE_Y1 = 8.0, 9.0, 1.2, -2.8
ANNEAU_R, ANNEAU_Z, ANNEAU_Y = 2.6, 8.75, 1.65
LYRES_PORTIQUE = [(-6.9 + 13.8 * i / 9, PORTIQUE_Y0 + 0.05, PORTIQUE_H - 0.75) for i in range(10)]
LYRES_PORTIQUE = [p for p in LYRES_PORTIQUE if abs(p[0]) > ANNEAU_R]


def portique():
    f = Forme()
    L, H, y0, y1 = PORTIQUE_L, PORTIQUE_H, PORTIQUE_Y0, PORTIQUE_Y1
    for x in (-L, L):
        for y in (y0, y1):
            f.ajoute(poutre((x, y, -1.0), (x, y, H + 0.6), 0.40))
            f.ajoute(lest(0.95), x, y)
        f.ajoute(poutre((x, y0, H), (x, y1, H), 0.36))
        f.ajoute(poutre((x, y0, H * 0.5), (x, y1, H * 0.5), 0.30))
    for y in (y0, y1):
        f.ajoute(poutre((-L, y, H), (L, y, H), 0.40))
    for x in (-L / 2, 0, L / 2):
        f.ajoute(poutre((x, y0, H), (x, y1, H), 0.30))
    # le grand anneau devant
    n = 32
    st = []
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        r = (math.cos(a), 0, math.sin(a))
        st.append(((ANNEAU_R * r[0], ANNEAU_Y, ANNEAU_Z + ANNEAU_R * r[2]), r, (0, 1, 0), 0.15))
    f.ajoute(treillis(st, 0.020, 0.010))
    # ailes inclinées au-dessus des tours
    for s in (-1, 1):
        f.ajoute(poutre((s * L, y0, H), (s * (L + 2.6), y0 + 1.6, H + 2.8), 0.30))
        f.ajoute(poutre((s * L, y0, H * 0.55), (s * (L + 3.2), y0 + 2.0, H * 0.55 + 1.6), 0.30))
        # une tenture fluo sous chaque aile, tendue aux quatre coins
        u = _unite((s * 2.6, 1.6, 0))
        c = (s * (L + 1.62), y0 + 0.95, 7.55)
        coins = [tuple(c[k] + 1.38 * (p * u[k] + q * (0, 0, 1)[k]) for k in range(3)) for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        dos = tuple(0.01 * v for v in (u[1] * s, -u[0] * s, 0))
        f.face('deco', coins, (0, 1, 0)).face('bache', [tuple(a + b for a, b in zip(p, dos)) for p in coins], (0, -1, 0))
        for (p, q), coin in zip(((-1, -1), (1, -1), (1, 1), (-1, 1)), coins):
            f.tube('charbon', coin, tuple(coin[k] + 0.45 * (p * u[k] + q * (0, 0, 1)[k]) for k in range(3)), 0.006, 3)
    for p in LYRES_PORTIQUE:
        f.ajoute(lyre(), *p)
    return f


GRIFFE_PAS = 16


def _griffe(t):
    """La courbe d'une griffe : part du sol, monte, puis se penche au-dessus de la piste (+y)."""
    a = t * math.radians(118)
    return (0.0, 7.2 * (1 - math.cos(a)) * 0.78, 8.6 * math.sin(min(a, math.pi / 2)) - (1.5 * (1 - math.sin(a)) if a > math.pi / 2 else 0))


GRIFFE_BOUT = tuple(a + b for a, b in zip(_griffe(1.0), (0, 0.05, -0.45)))
GRIFFE_MILIEU = tuple(a + b for a, b in zip(_griffe(0.55), (0, 0.10, -0.62)))


def griffe():
    st = []
    for i in range(GRIFFE_PAS + 1):
        t = i / GRIFFE_PAS
        p, q = _griffe(max(0, t - 0.01)), _griffe(min(1, t + 0.01))
        d = _unite(tuple(b - a for a, b in zip(p, q)))
        st.append((_griffe(t), (1, 0, 0), _vect((1, 0, 0), d), 0.34 - 0.20 * t))
    f = treillis(st, 0.028, 0.013)
    f.ajoute(lest(1.5), dy=-0.1)
    f.ajoute(lyre(), *GRIFFE_BOUT).ajoute(lyre(), *GRIFFE_MILIEU)
    return f


def petit_pont(large, haut, y=0.5, lyres=4):
    """Le pont au-dessus d'un mur secondaire : deux pieds, une poutre, des lyres. Rend (forme, places des lyres)."""
    f = Forme()
    a = large / 2 + 0.45
    for s in (-1, 1):
        f.ajoute(poutre((s * a, y, -1.0), (s * a, y, haut + 0.3), 0.30))
        f.ajoute(lest(0.75), s * a, y)
    f.ajoute(poutre((-a, y, haut), (a, y, haut), 0.30))
    places = [(-a + 2 * a * (i + 0.5) / lyres, y, haut - 0.62) for i in range(lyres)]
    for p in places:
        f.ajoute(lyre(), *p)
    return f, places
