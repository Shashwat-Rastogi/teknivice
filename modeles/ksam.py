"""Le mur de Ksam Ostranyt, d'après une photo du vrai (décembre 2026) : 12 Punisher V4 (plan Soundagency), 2 têtes,
une ARCS Wide derrière la banderole, sur trois palettes, sous un pont. La déco du haut est dans deco.py, la régie dans regie.py.

Cotes. Sûres : palette EPAL (1200 x 800 x 144 mm), T24N (706 x 440 x 440, fiche TW Audio), ARCS Wide (760 x 360 x 450, loueur).
Mesurées sur la photo, à l'échelle des palettes, donc à quelques centimètres près : Punisher V4 et TMS4, profondeurs estimées.
Vu par le public, la gauche est du côté +x.
"""
import math

import deco
import murs
import structures
from caissons import PLI, coffre_trapeze, coque, pavillon, poignee
from forme import LETTRES, Forme

PUNISHER = (0.705, 0.500, 0.620)     # large, haut, profond : à remplacer par les cotes du plan
TMS4 = (0.515, 1.130, 0.600)
T24N = (0.440, 0.706, 0.440)
ARCS = (0.760, 0.360, 0.450)         # couchée
PALETTE = (1.200, 0.800, 0.144)
COLONNES, ETAGES, JEU = 4, 3, 0.006
MUR_L = COLONNES * (PUNISHER[0] + JEU)
SOMMET = PALETTE[2] + ETAGES * PUNISHER[1]      # le dessus des basses
PONT_Z, PONT_Y, PONT_L = 2.93, -0.38, 3.60
LYRES = [(x, PONT_Y, PONT_Z - 0.58) for x in (2.75, 1.68, -1.68, -2.75)]
LASERS = [(-0.62, 0.02, PONT_Z - 0.30), (0.62, 0.02, PONT_Z - 0.30)]      # sous le pont, entre la banderole et les têtes
# les PAR : (centre, direction). Quatre au sol qui remontent sur le mur, quatre au pont vers la piste.
PARS = [((x, 1.15, 0.16), (0, -1, 0.75)) for x in (-1.95, -0.65, 0.65, 1.95)] + \
       [((x, PONT_Y + 0.16, PONT_Z - 0.36), (0, 1, -0.55)) for x in (-3.15, -2.22, 2.22, 3.15)]


def punisher(cote=1, mat='noir', tranche='use'):
    """Punisher V4 : une bande pleine d'un côté (`cote` = 1 : à gauche pour le public), une bouche de pavillon,
    une cloison verticale et deux renforts en croissant."""
    w, h, d = PUNISHER
    f = coque(w, h, d, mat, tranche, 'noir', fond=0.52)
    a, z0, z1 = w / 2 - PLI, PLI, h - PLI
    bande = a - 0.115                                   # bord de la bande pleine
    f.grille_plane(mat, bande, a, z0, z1, -0.002)
    f.boite(tranche, bande - PLI, bande, -0.30, -0.001, z0, z1, sauf='rbh')
    # les deux joues du pavillon : raides devant, serrées au fond
    for depart, bouts in ((bande - PLI, ((0.03, -0.18), (0.10, -0.36), (0.20, -0.50))), (-a, ((-0.02, -0.14), (-0.07, -0.32), (-0.17, -0.50)))):
        x, y = depart, -0.02
        for dx, y2 in bouts:
            x2 = depart - dx
            f.face('charbon', [(x, y, z0), (x2, y2, z0), (x2, y2, z1), (x, y, z1)], (-1 if depart > 0 else 1, 0.4, 0))
            x, y = x2, y2
    milieu = (bande - PLI - a) / 2 + 0.03
    # la planche qu'on devine au fond, derrière la cloison
    f.boite('use', milieu - 0.13, milieu - 0.085, -0.49, -0.40, z0, z1, sauf='rbh')
    f.boite(mat, milieu - PLI / 2, milieu + PLI / 2, -0.40, -0.03, z0, z1, sauf='rabh')
    f.grille_plane(tranche, milieu - PLI / 2, milieu + PLI / 2, z0, z1, -0.03)
    n = 8
    for z in (h / 3, 2 * h / 3):                        # les croissants : ils reculent vers les bords
        pts = []
        for i in range(n + 1):
            t = 2 * i / n - 1
            pts.append((milieu + t * 0.235, -0.035 - 0.13 * t * t))
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            b, c = z - PLI / 2, z + PLI / 2
            f.face(tranche, [(xa, ya, b), (xb, yb, b), (xb, yb, c), (xa, ya, c)], (0, 1, 0))
            for zz, v in ((b, -1), (c, 1)):
                f.face(mat, [(xa, ya, zz), (xb, yb, zz), (xb, -0.34, zz), (xa, -0.34, zz)], (0, 0, v))
    for s in (-1, 1):
        poignee(f, s * w / 2, -0.33, h / 2, s)
    if cote < 0:
        f.transforme(lambda p: (-p[0], p[1], p[2]))
    return f


def tms4(mat='noir', tranche='use'):
    """Turbosound TMS4 : l'aigu en fente en haut, le médium et son ogive ronde, le grave en bas, coupé en quatre."""
    w, h, d = TMS4
    f = coque(w, h, d, mat, tranche, 'charbon', fond=0.45)
    a = w / 2 - PLI
    grave, medium, aigu = 0.615, (0.680, 0.920), (0.995, 1.105)
    f.fente(mat, -a, a, grave, h - PLI, -0.004, (-a + 0.035, a - 0.035, medium[0], aigu[1]))
    f.grille_plane(mat, -a + 0.035, a - 0.035, medium[1], aigu[0], -0.004)
    pavillon(f, 'charbon', -a + 0.035, a - 0.035, *aigu, -0.004, 0.14, 0.03, 0.20)
    pavillon(f, 'charbon', -a + 0.035, a - 0.035, *medium, -0.004, 0.24, 0.215, 0.22)
    zc = sum(medium) / 2
    f.cone('ardoise', (0, -0.215, zc), 0.105, 0.105, (0, 1, 0), 0.05, 20).cone('noir', (0, -0.165, zc), 0.105, 0.080, (0, 1, 0), 0.02, 20)
    f.cone('ardoise', (0, -0.21, zc), 0.055, 0.012, (0, 1, 0), 0.12, 14)
    # le grave : joues inclinées, cloison verticale, tablette à mi-hauteur
    for s in (-1, 1):
        f.face('charbon', [(s * a, -0.01, PLI), (s * (a - 0.11), -0.44, PLI), (s * (a - 0.11), -0.44, grave), (s * a, -0.01, grave)], (-s, 0.4, 0))
        f.membrane((s * 0.11, -0.40, 0.31), 0.10, (0, 1, 0))
        poignee(f, s * w / 2, -0.30, 0.62, s)
    f.boite(mat, -0.010, 0.010, -0.36, -0.008, PLI, grave, sauf='rbha').grille_plane(tranche, -0.010, 0.010, PLI, grave, -0.008)
    f.boite(mat, -a, a, -0.36, -0.012, 0.302, 0.320, sauf='rgda').grille_plane(tranche, -a, a, 0.302, 0.320, -0.012)
    return f


def t24n(mat='noir'):
    """T24N : 2 x 12 pouces et un aigu, derrière une grille pleine hauteur."""
    w, h, d = T24N
    f = coffre_trapeze(w, 0.30, h, d, mat, mat)
    a = w / 2 - PLI
    f.fente(mat, -a, a, PLI, h - PLI, 0, (-a + 0.012, a - 0.012, 0.035, h - 0.035))
    f.grille_plane('grille', -a + 0.012, a - 0.012, 0.035, h - 0.035, 0.003)
    for s in (-1, 1):
        poignee(f, s * (w / 2 - 0.045), -0.20, h / 2, s)
        for z in (0.05, h - 0.05):
            f.disque('alu', (s * (a - 0.02), 0.005, z), 0.006, (0, 1, 0), 6)
    return f


def arcs_wide(mat='charbon'):
    """L-Acoustics ARCS Wide couchée : façade grillagée."""
    w, h, d = ARCS
    f = Forme().boite(mat, -w / 2, w / 2, -d, 0, 0, h, sauf='a')
    f.fente(mat, -w / 2, w / 2, 0, h, 0, (-w / 2 + 0.03, w / 2 - 0.03, 0.025, h - 0.025))
    return f.grille_plane('grille', -w / 2 + 0.03, w / 2 - 0.03, 0.025, h - 0.025, 0.002)


def palette():
    """Une EPAL, grand côté devant. Les dés descendent sous le sol, pour les terrains pas plats."""
    f, (w, d, h) = Forme(), PALETTE
    for k in range(5):
        y = -d + 0.07 + k * (d - 0.14) / 4
        f.boite('bois', -w / 2, w / 2, y - (0.07 if k % 2 == 0 else 0.05), y + (0.07 if k % 2 == 0 else 0.05), h - 0.022, h)
    for y in (-0.05, -d / 2, -d + 0.05):
        f.boite('bois', -w / 2, w / 2, y - 0.05, y + 0.05, 0, 0.022)
        for x, l in ((-w / 2 + 0.05, 0.05), (0, 0.0725), (w / 2 - 0.05, 0.05)):
            f.boite('bois', x - l, x + l, y - 0.05, y + 0.05, -0.25, 0.100, sauf='h')
    for x, l in ((-w / 2 + 0.0725, 0.0725), (0, 0.0725), (w / 2 - 0.0725, 0.0725)):
        f.boite('bois', x - l, x + l, -d, 0, 0.100, h - 0.022)
    return f


def _trait(f, mat, a, b, large, y):
    """Un trait plat à bouts droits, dans le plan y."""
    (xa, za), (xb, zb) = a, b
    n = math.hypot(xb - xa, zb - za)
    u, v = -(zb - za) / n * large / 2, (xb - xa) / n * large / 2
    return f.face(mat, [(xa - u, y, za - v), (xb - u, y, zb - v), (xb + u, y, zb + v), (xa + u, y, za + v)], (0, 1, 0))


def _lettres_en_arc(f, mot, centre, rayon, pas_deg, haut, y):
    """Le mot suit le bas du cercle, lisible par le public (de +x vers -x)."""
    c = haut / 7
    for i, lettre in enumerate(mot):
        if lettre == ' ':
            continue
        a = math.radians((i - (len(mot) - 1) / 2) * pas_deg)
        droite, dehors = (-math.cos(a), math.sin(a)), (-math.sin(a), -math.cos(a))    # en (x, z)
        for ligne, bits in enumerate(LETTRES[lettre].split()):
            for col, bit in enumerate(bits):
                if bit == '0':
                    continue
                pts = []
                for cc, ll in ((col, ligne), (col + 1.35, ligne), (col + 1.35, ligne + 1.35), (col, ligne + 1.35)):
                    u, v = (cc - 2.5) * c, rayon + ll * c
                    pts.append((centre[0] + u * droite[0] + v * dehors[0], y, centre[1] + u * droite[1] + v * dehors[1]))
                f.face('blanc', pts, (0, 1, 0))


def banderole(large=0.94, haut=0.98):
    """La bâche noire au K cerclé, « KSAM OSTRANYT » en arc dessous."""
    f, y = Forme(), 0.004
    n = 6
    for i in range(n):                                  # de légers plis
        a, b = -large / 2 + large * i / n, -large / 2 + large * (i + 1) / n
        ya, yb = (0.012 if i % 2 else -0.012), (-0.012 if i % 2 else 0.012)
        f.face('bache', [(a, ya - 0.014, 0), (b, yb - 0.014, 0), (b, yb - 0.014, haut), (a, ya - 0.014, haut)], (0, 1, 0))
    f.grille_plane('bache', -large / 2, large / 2, 0, haut, -0.030, -1)
    c, r, e, cotes = (0.0, 0.555), 0.335, 0.036, 40
    for i in range(cotes):
        a, b = 2 * math.pi * i / cotes, 2 * math.pi * (i + 1) / cotes
        f.face('blanc', [(c[0] + q * math.cos(t), y, c[1] + q * math.sin(t)) for t, q in ((a, r - e / 2), (b, r - e / 2), (b, r + e / 2), (a, r + e / 2))], (0, 1, 0))
    _trait(f, 'blanc', (0.050, 0.555 + 0.315), (0.050, 0.555 - 0.180), 0.042, y)     # la barre du K part du cercle
    _trait(f, 'blanc', (0.050, 0.555 - 0.010), (-0.125, 0.555 + 0.130), 0.042, y)
    _trait(f, 'blanc', (0.020, 0.555 + 0.012), (-0.205, 0.555 - 0.255), 0.042, y)    # la jambe rejoint le cercle
    _lettres_en_arc(f, 'KSAM OSTRANYT', c, r + 0.045, 10.6, 0.072, y)
    for x in (-1, 1):
        for z in (0.025, haut - 0.025):
            f.disque('alu', (x * (large / 2 - 0.025), y + 0.012, z), 0.012, (0, 1, 0), 8)
    return f


def _bande(f, a, b, large, morceaux=1, mats=('sangle_bleue',)):
    """Un ruban entre deux points, visible des deux côtés ; `mats` alternent."""
    for i in range(morceaux):
        p, q = (tuple(a[k] + (b[k] - a[k]) * t / morceaux for k in range(3)) for t in (i, i + 1))
        plat = abs(b[2] - a[2]) < math.hypot(b[0] - a[0], b[1] - a[1])
        dx, dz = (0, large / 2) if plat else (large / 2, 0)
        f.deux_faces(mats[i % len(mats)], [(p[0] - dx, p[1], p[2] - dz), (q[0] - dx, q[1], q[2] - dz), (q[0] + dx, q[1], q[2] + dz), (p[0] + dx, p[1], p[2] + dz)])
    return f


def _au_bout(centre, vers, long):
    n = math.sqrt(sum(c * c for c in vers))
    return tuple(c + long * v / n for c, v in zip(centre, vers))


def par(f, centre, vers):
    """Un PAR à LED : le corps rond, son étrier."""
    f.cone('charbon', _au_bout(centre, vers, -0.10), 0.085, 0.105, vers, 0.17, 12)
    f.disque('ardoise', _au_bout(centre, vers, -0.10), 0.085, tuple(-c for c in vers), 12)
    f.disque('noir', _au_bout(centre, vers, 0.055), 0.100, vers, 12)
    sol = centre[2] < 1
    for s in (-1, 1):
        x = centre[0] + s * 0.125
        f.boite('alu', x - 0.006, x + 0.006, centre[1] - 0.018, centre[1] + 0.018, *((0, centre[2] + 0.02) if sol else (centre[2] - 0.02, centre[2] + 0.18)))
    z = 0.0 if sol else centre[2] + 0.17
    return f.boite('alu', centre[0] - 0.13, centre[0] + 0.13, centre[1] - 0.05, centre[1] + 0.05, z, z + 0.012)


def pars_allumes():
    """La face des PAR, allumée."""
    f = Forme()
    for centre, vers in PARS:
        f.disque('led', _au_bout(centre, vers, 0.062), 0.090, vers, 12)
    return f


def pont():
    """Le pont qui passe au-dessus du mur, ses deux pieds lestés, quatre lyres, les PAR et les deux lasers."""
    f = Forme()
    f.ajoute(structures.poutre((-PONT_L, PONT_Y, PONT_Z), (PONT_L, PONT_Y, PONT_Z), 0.29, 0.40))
    for s in (-1, 1):
        f.ajoute(structures.poutre((s * (PONT_L - 0.15), PONT_Y, -1.0), (s * (PONT_L - 0.15), PONT_Y, PONT_Z - 0.15), 0.29, 0.50))
        f.ajoute(structures.lest(0.80), s * (PONT_L - 0.15), PONT_Y)
    for x, y, z in LYRES:
        f.ajoute(structures.lyre(), x, y, z)
        f.boite('ardoise', x - 0.05, x + 0.05, y - 0.05, y + 0.05, z + 0.40, PONT_Z - 0.12)       # le crochet
    for centre, vers in PARS:
        par(f, centre, vers)
    for x, y, z in LASERS:
        f.boite('charbon', x - 0.09, x + 0.09, y - 0.27, y - 0.02, z - 0.06, z + 0.06)
        f.boite('ardoise', x - 0.02, x + 0.02, y - 0.20, y - 0.10, z + 0.06, PONT_Z - 0.14)
    return f


def tetes(genre):
    f = Forme()
    tete, (w, h, _) = (tms4(), TMS4) if genre == 'tms4' else (t24n(), T24N)
    x = MUR_L / 2 - 0.13 - w / 2
    for s in (-1, 1):
        f.ajoute(tete, s * x, -0.03, SOMMET)
        dedans = s * (x - w / 2 - 0.05)
        _bande(f, (dedans, 0.012, SOMMET + 0.01), (s * (x - w / 2 + 0.02), -0.02, SOMMET + h + 0.004), 0.040)
        _bande(f, (s * (x - w / 2 + 0.02), -0.30, SOMMET + h + 0.004), (s * (MUR_L / 2 + 0.01), -0.30, SOMMET + h + 0.004), 0.040)
        _bande(f, (s * (x + w / 2 + 0.012), -0.30, SOMMET + h), (s * (MUR_L / 2 + 0.03), -0.30, SOMMET - 0.70), 0.050)
        f.boite('alu', *sorted((s * (MUR_L / 2 + 0.01), s * (MUR_L / 2 + 0.06))), -0.34, -0.26, SOMMET - 0.35, SOMMET - 0.18)
    return f


def rubalise():
    """Les piquets rouge et blanc et la rubalise qui ferme les côtés."""
    f = Forme()
    for s in (-1, 1):
        x, y = s * (MUR_L / 2 + 0.22), 0.10
        for k in range(8):
            f.tube('rouge' if k % 2 else 'blanc', (x, y, k * 0.14 - (0.4 if k == 0 else 0)), (x, y, (k + 1) * 0.14), 0.022, 8)
        _bande(f, (x, y, 1.06), (s * (PONT_L - 0.32), PONT_Y + 0.17, 1.00), 0.07, 14, ('rouge', 'blanc'))
        _bande(f, (x, y, 0.62), (s * (PONT_L - 0.32), PONT_Y + 0.17, 0.55), 0.07, 14, ('rouge', 'blanc'))
    return f


def mur(genre='tms4'):
    """Tout le mur. `genre` : « tms4 » (la photo) ou « t24n » (les têtes d'aujourd'hui)."""
    f = Forme()
    for i in (-1, 0, 1):
        f.ajoute(palette(), i * (PALETTE[0] + 0.02), 0.08, 0)
    gauche, droite = punisher(1), punisher(-1)
    for e in range(ETAGES):
        for i in range(COLONNES):                       # de +x (gauche du public) vers -x : bande dehors, puis au centre
            x = ((COLONNES - 1) / 2 - i) * (PUNISHER[0] + JEU)
            f.ajoute(gauche if i % 2 == 0 else droite, x, (e * 7 + i * 5) % 4 * -0.004, PALETTE[2] + e * PUNISHER[1],
                     matieres={'noir': 'use'} if (e * 3 + i) % 5 == 1 else None)
    f.ajoute(tetes(genre))
    bas = PONT_Z - 0.15 - ARCS[1]
    f.ajoute(arcs_wide(), 0, PONT_Y + 0.25, bas)
    for s in (-1, 1):                                   # les deux élingues bleues autour du pont
        _bande(f, (s * 0.30, PONT_Y + 0.262, bas), (s * 0.34, PONT_Y + 0.17, PONT_Z + 0.16), 0.060)
        _bande(f, (s * 0.34, PONT_Y + 0.17, PONT_Z + 0.165), (s * 0.34, PONT_Y - 0.20, PONT_Z + 0.165), 0.060)
    b = banderole()
    f.ajoute(b, 0, 0.025, SOMMET + 0.012)
    for s in (-1, 1):                                   # les ficelles de la banderole
        f.tube('alu', (s * 0.445, 0.03, SOMMET + 0.967), (s * 0.60, PONT_Y + 0.15, PONT_Z - 0.10), 0.003, 3)
        f.tube('alu', (s * 0.445, 0.03, SOMMET + 0.037), (s * 0.72, 0.0, SOMMET + 0.02), 0.003, 3)
    f.ajoute(pont()).ajoute(deco.deco()).ajoute(rubalise())
    for i, s in enumerate((1, 1, 1, -1)):               # les câbles jusqu'aux amplis
        x = s * (MUR_L / 2 + 0.02 + 0.015 * i)
        murs.cable(f, [(x, -0.45 - 0.04 * i, 1.3 - 0.3 * i), (x + s * 0.03, -0.45, 0.5), (x + s * 0.15, -0.50, 0.03), (2.45, -0.95 - 0.04 * i, 0.03), (2.45, -0.62, 0.35 + 0.15 * i)])
    return f.ajoute(murs.rack(), 2.45, -0.60)


TAILLE = (MUR_L, SOMMET + TMS4[1])


def strobes():
    f = Forme()
    for x in (-2.2, -1.05, 1.05, 2.2):
        f.boite('led', x - 0.24, x + 0.24, PONT_Y + 0.16, PONT_Y + 0.19, PONT_Z - 0.06, PONT_Z + 0.06)
    return f


CATALOGUE = {'Punisher V4': punisher, 'TMS4': tms4, 'T24N': t24n, 'ARCS Wide': arcs_wide}
