"""Petites briques 3D : faces planes, boîtes, tubes, poutres, lettres.

Repère : mètres, +x à droite (vu de derrière), +y l'avant, +z le haut.
Une Forme range ses triangles par matière ; chaque face a ses propres sommets
(arêtes vives, comme du contreplaqué).
"""
import math

import chemins  # noqa: F401  (rend le dossier vise importable)
from mesh import Mesh


def _moins(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _vect(u, v):
    return (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])


def _unite(u):
    n = math.sqrt(sum(c * c for c in u)) or 1.0
    return tuple(c / n for c in u)


def _scal(u, v):
    return sum(a * b for a, b in zip(u, v))


class Forme:
    def __init__(self):
        self.faces = []  # (matière, points, normale, couleurs ou None)

    # -- briques de base --------------------------------------------------
    def face(self, mat, points, vers=None, couleurs=None):
        """Un polygone plan convexe, tourné vers `vers` (une direction)."""
        n = (0.0, 0.0, 0.0)
        for i in range(1, len(points) - 1):
            c = _vect(_moins(points[i], points[0]), _moins(points[i + 1], points[0]))
            n = tuple(a + b for a, b in zip(n, c))
        if _scal(n, n) < 1e-16:
            return self
        n = _unite(n)
        if vers is not None and _scal(n, vers) < 0:
            points, n = list(reversed(points)), tuple(-c for c in n)
            couleurs = list(reversed(couleurs)) if couleurs else None
        self.faces.append((mat, [tuple(p) for p in points], n, couleurs))
        return self

    def deux_faces(self, mat, points, couleurs=None):
        self.face(mat, points, None, couleurs)
        self.face(mat, list(reversed(points)), None, list(reversed(couleurs)) if couleurs else None)
        return self

    def boite(self, mat, x0, x1, y0, y1, z0, z1, sauf=''):
        """Une boîte ; `sauf` retire des faces (lettres parmi g d r a b h : gauche, droite, arrière, avant, bas, haut)."""
        c = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
        cotes = {'g': ((0, 1, 3, 2), (-1, 0, 0)), 'd': ((4, 5, 7, 6), (1, 0, 0)), 'r': ((0, 1, 5, 4), (0, -1, 0)),
                 'a': ((2, 3, 7, 6), (0, 1, 0)), 'b': ((0, 2, 6, 4), (0, 0, -1)), 'h': ((1, 3, 7, 5), (0, 0, 1))}
        for nom, (idx, vers) in cotes.items():
            if nom not in sauf:
                self.face(mat, [c[i] for i in idx], vers)
        return self

    def prisme(self, mat, contour, z0, z1, bas=True, haut=True, dedans=False):
        """Un contour convexe (x, y) levé de z0 à z1. `dedans` : on le voit de l'intérieur."""
        cx = sum(p[0] for p in contour) / len(contour)
        cy = sum(p[1] for p in contour) / len(contour)
        s = -1 if dedans else 1
        for (xa, ya), (xb, yb) in zip(contour, contour[1:] + contour[:1]):
            n = (yb - ya, xa - xb, 0)
            if _scal(n, ((xa + xb) / 2 - cx, (ya + yb) / 2 - cy, 0)) < 0:
                n = (-n[0], -n[1], 0)
            self.face(mat, [(xa, ya, z0), (xb, yb, z0), (xb, yb, z1), (xa, ya, z1)], tuple(s * c for c in n))
        if bas:
            self.face(mat, [(x, y, z0) for x, y in contour], (0, 0, -s))
        if haut:
            self.face(mat, [(x, y, z1) for x, y in contour], (0, 0, s))
        return self

    def disque(self, mat, centre, rayon, vers, cotes=12):
        u, v = base(vers)
        pts = [tuple(centre[k] + rayon * (math.cos(a) * u[k] + math.sin(a) * v[k]) for k in range(3))
               for a in (2 * math.pi * i / cotes for i in range(cotes))]
        return self.face(mat, pts, vers)

    def cone(self, mat, centre, r0, r1, vers, long, cotes=12, dedans=False):
        """Tronc de cône ouvert : rayon r0 au départ, r1 au bout de `long` dans la direction `vers`."""
        vers = _unite(vers)
        u, v = base(vers)
        s = -1 if dedans else 1

        def pt(a, r, d):
            return tuple(centre[k] + r * (math.cos(a) * u[k] + math.sin(a) * v[k]) + d * vers[k] for k in range(3))
        for i in range(cotes):
            a, b = 2 * math.pi * i / cotes, 2 * math.pi * (i + 1) / cotes
            m = (a + b) / 2
            dehors = tuple(s * (math.cos(m) * u[k] + math.sin(m) * v[k]) for k in range(3))
            self.face(mat, [pt(a, r0, 0), pt(b, r0, 0), pt(b, r1, long), pt(a, r1, long)], dehors)
        return self

    def membrane(self, centre, rayon, vers, mat='hp', bord='charbon', creux=0.05):
        """Un haut-parleur vu de face, un peu enfoncé ; le cône est dans la texture."""
        vers = _unite(vers)
        fond = tuple(centre[k] - creux * vers[k] for k in range(3))
        self.cone(bord, centre, rayon, rayon, tuple(-c for c in vers), creux, 20, dedans=True)
        return self.disque(mat, fond, rayon, vers, 20)

    def trou_rond(self, mat, x0, x1, z0, z1, y, cx, cz, rayon, cotes=16):
        """Un panneau plein à y, percé d'un rond."""
        def bord(a):
            c, s = math.cos(a), math.sin(a)
            k = min((x1 - cx) / c if c > 1e-9 else (x0 - cx) / c if c < -1e-9 else 1e9,
                    (z1 - cz) / s if s > 1e-9 else (z0 - cz) / s if s < -1e-9 else 1e9)
            return (cx + k * c, y, cz + k * s)
        coins = [math.atan2(z - cz, x - cx) % (2 * math.pi) for x in (x0, x1) for z in (z0, z1)]
        angles = sorted(set([2 * math.pi * i / cotes for i in range(cotes)] + coins))
        for a, b in zip(angles, angles[1:] + [angles[0] + 2 * math.pi]):
            self.face(mat, [(cx + rayon * math.cos(a), y, cz + rayon * math.sin(a)), bord(a), bord(b),
                            (cx + rayon * math.cos(b), y, cz + rayon * math.sin(b))], (0, 1, 0))
        return self

    def tube(self, mat, a, b, rayon, cotes=4):
        d = _moins(b, a)
        long = math.sqrt(_scal(d, d))
        return self.cone(mat, a, rayon, rayon, d, long, cotes) if long > 1e-6 else self

    def grille_plane(self, mat, x0, x1, z0, z1, y, vers=1):
        return self.face(mat, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], (0, vers, 0))

    def fente(self, mat, x0, x1, z0, z1, y, trou):
        """Un panneau plein à y, percé d'un rectangle `trou` = (x0, x1, z0, z1)."""
        a, b, c, d = trou
        for r in ((x0, x1, z0, c), (x0, x1, d, z1), (x0, a, c, d), (b, x1, c, d)):
            if r[1] - r[0] > 1e-6 and r[3] - r[2] > 1e-6:
                self.grille_plane(mat, *r, y)
        return self

    # -- assemblage -------------------------------------------------------
    def ajoute(self, autre, dx=0.0, dy=0.0, dz=0.0, tourne=0.0, matieres=None):
        """Pose une copie : `tourne` en radians autour de z ; `matieres` change des couleurs."""
        c, s = math.cos(tourne), math.sin(tourne)
        for mat, pts, n, col in autre.faces:
            self.faces.append(((matieres or {}).get(mat, mat),
                               [(x * c - y * s + dx, x * s + y * c + dy, z + dz) for x, y, z in pts],
                               (n[0] * c - n[1] * s, n[0] * s + n[1] * c, n[2]), col))
        return self

    def transforme(self, f):
        """Applique f(point) partout, puis refait les normales du même côté."""
        for i, (mat, pts, n, col) in enumerate(self.faces):
            p0 = f(pts[0])
            bout = f(tuple(a + 0.01 * b for a, b in zip(pts[0], n)))
            g = Forme().face(mat, [f(p) for p in pts], _moins(bout, p0), col)
            if g.faces:
                self.faces[i] = g.faces[0]
        return self

    def boites(self):
        pts = [p for _, ps, _, _ in self.faces for p in ps]
        return (tuple(min(p[k] for p in pts) for k in range(3)), tuple(max(p[k] for p in pts) for k in range(3)))

    def triangles(self):
        return sum(len(p) - 2 for _, p, _, _ in self.faces)

    def mesh(self, uv, matieres=None):
        """Le Mesh de l'outil : uv(matière, points, normale) rend un (u, v) par point."""
        m = Mesh()
        m.col = []
        for mat, pts, n, col in self.faces:
            if matieres is not None and mat not in matieres:
                continue
            base_, places = len(m.pos), uv(mat, pts, n)
            for i, p in enumerate(pts):
                m.pos.append(p)
                m.nrm.append(n)
                m.uv.append(places[i])
                m.col.append(bytes(col[i]) if col else b'\xff\xff\x02\xff')
            for i in range(1, len(pts) - 1):
                m.tris.append((base_, base_ + i, base_ + i + 1))
        return m


def base(vers):
    """Deux directions perpendiculaires à `vers`."""
    vers = _unite(vers)
    aide = (0, 0, 1) if abs(vers[2]) < 0.9 else (1, 0, 0)
    u = _unite(_vect(aide, vers))
    return u, _vect(vers, u)


LETTRES = {
    'A': '01110 10001 10001 11111 10001 10001 10001', 'B': '11110 10001 10001 11110 10001 10001 11110',
    'C': '01111 10000 10000 10000 10000 10000 01111', 'D': '11110 10001 10001 10001 10001 10001 11110',
    'E': '11111 10000 10000 11110 10000 10000 11111', 'F': '11111 10000 10000 11110 10000 10000 10000',
    'G': '01111 10000 10000 10011 10001 10001 01111', 'H': '10001 10001 10001 11111 10001 10001 10001',
    'I': '11111 00100 00100 00100 00100 00100 11111', 'K': '10001 10010 10100 11000 10100 10010 10001',
    'L': '10000 10000 10000 10000 10000 10000 11111', 'M': '10001 11011 10101 10101 10001 10001 10001',
    'N': '10001 11001 10101 10011 10001 10001 10001', 'O': '01110 10001 10001 10001 10001 10001 01110',
    'P': '11110 10001 10001 11110 10000 10000 10000', 'R': '11110 10001 10001 11110 10100 10010 10001',
    'S': '01111 10000 10000 01110 00001 00001 11110', 'T': '11111 00100 00100 00100 00100 00100 00100',
    'U': '10001 10001 10001 10001 10001 10001 01110', 'V': '10001 10001 10001 10001 10001 01010 00100',
    'X': '10001 01010 00100 00100 00100 01010 10001', 'Y': '10001 01010 00100 00100 00100 00100 00100',
    '-': '00000 00000 00000 11111 00000 00000 00000', '1': '00100 01100 00100 00100 00100 00100 01110',
    '2': '01110 10001 00001 00110 01000 10000 11111', '3': '11110 00001 00001 01110 00001 00001 11110',
    '6': '01110 10000 10000 11110 10001 10001 01110', 'λ': '01000 00100 00100 01010 01010 10001 10001',
    ' ': '00000 00000 00000 00000 00000 00000 00000'}


def texte(mat, mot, hauteur, y=0.0, relief=0.0):
    """Des lettres en petits rectangles, lisibles depuis +y, centrées sur x=0, posées sur z=0."""
    f = Forme()
    pas = hauteur / 7
    large = (len(mot) * 6 - 1) * pas
    for i, lettre in enumerate(mot):
        for ligne, bits in enumerate(LETTRES[lettre].split()):
            col = 0
            while col < 5:
                if bits[col] == '0':
                    col += 1
                    continue
                fin = col
                while fin < 5 and bits[fin] == '1':
                    fin += 1
                # vu de devant (+y vers le lecteur), la lecture va de +x vers -x
                xa = large / 2 - (i * 6 + col) * pas
                xb = large / 2 - (i * 6 + fin) * pas
                z1 = hauteur - ligne * pas
                if relief:
                    f.boite(mat, xb, xa, y, y + relief, z1 - pas, z1, sauf='r')
                else:
                    f.grille_plane(mat, xb, xa, z1 - pas, z1, y)
                col = fin
    return f
