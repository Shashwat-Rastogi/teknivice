"""La déco blanche en haut du pont de Ksam, et le mapping calé dessus : jamais sur les caissons, les gens les cachent.

Un demi-soleil de lames pliées au-dessus du pont, des dents sur les pieds, et l'anneau autour du K de la banderole.
Dessin inventé en attendant une photo : pour le changer, il suffit de toucher à LAMES et DENTS, le mapping suit.
"""
import math

from forme import Forme

CENTRE = (0.0, 3.12)                 # le cœur du soleil, juste au-dessus du pont (x, z)
Y, PLI = -0.20, 0.11                 # le plan des lames, et de combien l'arête avance
DEPART = 0.36
LAMES = ((10.0, 2.75, 0.42), (36.7, 1.85, 0.40), (63.3, 2.25, 0.44), (90.0, 2.05, 0.46),
         (116.7, 2.25, 0.44), (143.3, 1.85, 0.40), (170.0, 2.75, 0.42))      # angle, longueur, largeur
DENTS = ((3.62, 1.80, 0.62), (3.62, 2.46, 0.80))                             # x, bas, longueur
LOGO_Z, LOGO_R = 2.211, (0.42, 0.47)
PAR_PAIRES = ('contours', 'gigogne', 'gauche', 'droite', 'paires', 'impaires', 'logo', 'aretes')
PLEINS = ('gauche', 'droite', 'paires', 'impaires')
PUISSANCES = {m: 35.0 if m in PLEINS else 200.0 for m in PAR_PAIRES}


def _lame(pied, bout, large, epaule=0.36):
    """Une lame pliée en deux : (pied, bout, épaule gauche, épaule droite, arête) ; x et z en entrée, points 3D en sortie."""
    dx, dz = bout[0] - pied[0], bout[1] - pied[1]
    n = math.hypot(dx, dz)
    u, v = -dz / n * large / 2, dx / n * large / 2
    m = (pied[0] + dx * epaule, pied[1] + dz * epaule)
    return {'pied': (pied[0], Y, pied[1]), 'bout': (bout[0], Y, bout[1]), 'g': (m[0] + u, Y, m[1] + v),
            'd': (m[0] - u, Y, m[1] - v), 'arete': (m[0], Y + PLI, m[1])}


def lames():
    out = []
    for angle, long, large in LAMES:
        c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        out.append(_lame((CENTRE[0] + DEPART * c, CENTRE[1] + DEPART * s), (CENTRE[0] + (DEPART + long) * c, CENTRE[1] + (DEPART + long) * s), large))
    for x, bas, long in DENTS:
        for s in (-1, 1):
            out.append(_lame((s * x, bas), (s * (x + 0.42 * long), bas + long), 0.30, 0.40))
    return out


def _facettes(lame, cote):
    return ([lame['pied'], lame[cote], lame['arete']], [lame[cote], lame['bout'], lame['arete']])


def _rosace():
    """Le cœur : un demi-disque plié en éventail."""
    out, n = [], 8
    for i in range(n):
        a, b = math.pi * i / n, math.pi * (i + 1) / n
        r = (0.30, 0.24) if i % 2 else (0.24, 0.30)
        out.append([(CENTRE[0], Y + PLI, CENTRE[1]), (CENTRE[0] + r[0] * math.cos(a), Y, CENTRE[1] + r[0] * math.sin(a)),
                    (CENTRE[0] + r[1] * math.cos(b), Y, CENTRE[1] + r[1] * math.sin(b))])
    return out


def deco():
    """Les panneaux blancs et ce qui les tient."""
    f = Forme()
    for i, lame in enumerate(lames()):
        for cote in 'gd':
            for tri in _facettes(lame, cote):
                f.face('blanc', tri, (0, 1, 0)).face('ardoise', [(x, y - 0.012, z) for x, y, z in tri], (0, -1, 0))
        p, a, b = lame['pied'], lame['arete'], lame['bout']
        if i < len(LAMES):                                  # un tasseau derrière, du pont jusqu'aux deux tiers
            t = 0.66
            f.tube('bois', (p[0], Y - 0.05, max(3.0, p[2] - 0.25)), (p[0] + (b[0] - p[0]) * t, Y - 0.03, p[2] + (b[2] - p[2]) * t), 0.018, 4)
        else:
            f.tube('alu', (a[0], Y - 0.02, a[2]), (math.copysign(3.45, a[0]), Y - 0.12, a[2]), 0.015, 4)
    for tri in _rosace():
        f.face('blanc', tri, (0, 1, 0)).face('ardoise', [(x, y - 0.012, z) for x, y, z in tri], (0, -1, 0))
    return f


def _devant(p, d=0.014):
    return (p[0], p[1] + d, p[2])


def _ligne(f, a, b, e=0.010):
    return f.tube('led', _devant(a, 0.02), _devant(b, 0.02), e, 3)


def _tour(f, tri, taille, e=0.007):
    c = tuple(sum(p[k] for p in tri) / 3 for k in range(3))
    pts = [tuple(c[k] + (p[k] - c[k]) * taille for k in range(3)) for p in tri]
    for a, b in zip(pts, pts[1:] + pts[:1]):
        _ligne(f, a, b, e)
    return f


def _anneaux(f, rayons=LOGO_R):
    n = 40
    for r in rayons:
        for i in range(n):
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            f.tube('led', (r * math.cos(a), 0.05, LOGO_Z + r * math.sin(a)), (r * math.cos(b), 0.05, LOGO_Z + r * math.sin(b)), 0.009, 3)
    return f


def mapping(motif):
    """Un motif projeté. Dans le mod, ceux d'une même paire (deux par deux) se répondent d'un temps à l'autre."""
    f, toutes = Forme(), lames()

    def remplir(lame, cotes):
        for cote in cotes:
            for tri in _facettes(lame, cote):
                f.face('led', [_devant(p) for p in tri], (0, 1, 0))
    if motif == 'contours':
        for lame in toutes:
            for cote in 'gd':
                _ligne(f, lame['pied'], lame[cote])
                _ligne(f, lame[cote], lame['bout'])
        _anneaux(f, LOGO_R[:1])
    elif motif == 'gigogne':
        for lame in toutes:
            for cote in 'gd':
                for tri in _facettes(lame, cote):
                    _tour(_tour(f, tri, 0.80), tri, 0.42)
        _anneaux(f, LOGO_R[1:])
    elif motif in ('gauche', 'droite'):
        for lame in toutes:
            remplir(lame, motif[0])
        for tri in _rosace()[motif == 'droite'::2]:
            f.face('led', [_devant(p) for p in tri], (0, 1, 0))
    elif motif in ('paires', 'impaires'):
        reste = 0 if motif == 'paires' else 1
        for i, lame in enumerate(toutes):
            if (i if i < len(LAMES) else (i - len(LAMES)) // 2) % 2 == reste:
                remplir(lame, 'gd')
    elif motif == 'logo':
        _anneaux(f)
        for tri in _rosace():
            _tour(f, tri, 0.92)
        for lame in toutes[:len(LAMES)]:
            _ligne(f, lame['pied'], lame['g'], 0.013)
            _ligne(f, lame['pied'], lame['d'], 0.013)
    elif motif == 'aretes':
        _anneaux(f, LOGO_R[1:])
        for lame in toutes:
            _ligne(f, lame['pied'], lame['arete'], 0.013)
            _ligne(f, lame['arete'], lame['bout'], 0.013)
    else:
        raise ValueError(f'motif inconnu : {motif}')
    return f
