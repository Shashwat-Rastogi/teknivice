"""Les caissons, aux cotes des plans et des fiches constructeurs.

Chaque fonction rend une Forme : posée sur z=0, centrée en x, façade à y=0 (elle regarde +y),
profondeur vers -y. Sources des cotes : plans Marc.O (MHB-4818, MT-130), guide Void Incubus,
fiches Funktion-One F221 et Resolution 5, Lambda Labs MF-15A / TX-3A, Clear Sound HL121.
"""
import math

from forme import Forme, texte

PLI = 0.018  # contreplaqué de 18 mm


def coque(w, h, d, mat='noir', tranche='bois', dedans='charbon', fond=None):
    """Le coffre ouvert devant : dehors, tranche du bois, parois intérieures jusqu'à `fond` (profondeur)."""
    f = Forme()
    a, t = w / 2, PLI
    f.boite(mat, -a, a, -d, 0, 0, h, sauf='a')
    for x0, x1, z0, z1 in ((-a, a, 0, t), (-a, a, h - t, h), (-a, -a + t, t, h - t), (a - t, a, t, h - t)):
        f.grille_plane(tranche, x0, x1, z0, z1, 0)
    p = -(fond if fond is not None else d - t)
    i = a - t
    f.face(dedans, [(-i, 0, t), (i, 0, t), (i, p, t), (-i, p, t)], (0, 0, 1))
    f.face(dedans, [(-i, 0, h - t), (i, 0, h - t), (i, p, h - t), (-i, p, h - t)], (0, 0, -1))
    f.face(dedans, [(-i, 0, t), (-i, p, t), (-i, p, h - t), (-i, 0, h - t)], (1, 0, 0))
    f.face(dedans, [(i, 0, t), (i, p, t), (i, p, h - t), (i, 0, h - t)], (-1, 0, 0))
    f.grille_plane(dedans, -i, i, t, h - t, p)
    return f


def poignee(f, x, y, z, vers):
    """Une poignée encastrée sur un flanc."""
    e = 0.002 * vers
    f.face('ardoise', [(x + e, y - 0.09, z - 0.045), (x + e, y + 0.09, z - 0.045), (x + e, y + 0.09, z + 0.045),
                       (x + e, y - 0.09, z + 0.045)], (vers, 0, 0))
    return f.tube('alu', (x + 6 * e, y - 0.06, z), (x + 6 * e, y + 0.06, z), 0.009, 4)


def mhb4818(mat='noir', tranche='bois'):
    """Basse MHB-4818 de Marc.O : 122 x 61 x 76,2 cm, un 46 cm derrière la fente centrale."""
    w, h, d, t = 1.22, 0.61, 0.762, PLI
    f = coque(w, h, d, mat, tranche)
    c, fz0, fz1 = 0.127, t, h - t             # panneau central de 25,4 cm
    fente_l, fente_h = 0.040, 0.470 / 2
    zc = h / 2
    f.fente(mat, -c, c, fz0, fz1, -0.001, (-fente_l, fente_l, zc - fente_h, zc + fente_h))
    # la fente : ses joues, et le 46 cm qu'on devine au fond
    f.boite('noir', -fente_l, fente_l, -0.10, -0.001, zc - fente_h, zc + fente_h, sauf='arbh')
    for mur in (-1, 1):
        f.face('noir', [(mur * fente_l, -0.001, zc - fente_h), (mur * fente_l, -0.10, zc - fente_h),
                        (mur * fente_l, -0.10, zc + fente_h), (mur * fente_l, -0.001, zc + fente_h)], (-mur, 0, 0))
    f.grille_plane('ardoise', -fente_l, fente_l, zc - fente_h, zc + fente_h, -0.10)
    f.face('hp', [(x, -0.098, zc + z) for x, z in ((-fente_l, -fente_h), (fente_l, -fente_h), (fente_l, fente_h), (-fente_l, fente_h))], (0, 1, 0))
    y_fond, x_fond = -(d - 0.106), 0.948 / 2
    for s in (-1, 1):
        # panneau incliné, du bord du panneau central jusqu'au bafle arrière
        f.face(mat, [(s * c, 0, fz0), (s * x_fond, y_fond, fz0), (s * x_fond, y_fond, fz1), (s * c, 0, fz1)], (s, 0.6, 0))
        # déflecteurs de coin, au fond du pavillon
        xi, yi = w / 2 - t, -(d - t)
        f.face('charbon', [(s * xi, y_fond + 0.02, fz0), (s * (xi - 0.10), yi + 0.003, fz0),
                           (s * (xi - 0.10), yi + 0.003, fz1), (s * xi, y_fond + 0.02, fz1)], (-s, 1, 0))
        # renfort horizontal à mi-hauteur, en travers de la bouche
        r0, r1 = zc - t / 2, zc + t / 2
        q = [(s * (c + 0.012), -0.02), (s * xi, -0.02), (s * xi, y_fond), (s * (x_fond - 0.02), y_fond)]
        f.face(tranche, [(q[0][0], q[0][1], r0), (q[1][0], q[1][1], r0), (q[1][0], q[1][1], r1), (q[0][0], q[0][1], r1)], (0, 1, 0))
        f.face(mat, [(x, y, r1) for x, y in q], (0, 0, 1))
        f.face(mat, [(x, y, r0) for x, y in q], (0, 0, -1))
        poignee(f, s * w / 2, -0.38, zc, s)
        for z in (0.05, h - 0.05):       # les vis du panneau central
            for x in (0.055, 0.110):
                f.disque('alu', (s * x, 0.0, z), 0.007, (0, 1, 0), 6)
    return f


def trapeze(devant, arriere, d):
    """Contour vu de dessus : façade à y=0, plus étroit derrière."""
    return [(-devant / 2, 0), (devant / 2, 0), (arriere / 2, -d), (-arriere / 2, -d)]


def coffre_trapeze(devant, arriere, h, d, mat, tranche):
    f = Forme()
    c = trapeze(devant, arriere, d)
    f.face(mat, [(x, y, 0) for x, y in c], (0, 0, -1)).face(mat, [(x, y, h) for x, y in c], (0, 0, 1))
    for (xa, ya), (xb, yb), vers in ((c[1], c[2], (1, 0, 0)), (c[2], c[3], (0, -1, 0)), (c[3], c[0], (-1, 0, 0))):
        f.face(mat, [(xa, ya, 0), (xb, yb, 0), (xb, yb, h), (xa, ya, h)], vers)
    a, t = devant / 2, PLI
    for x0, x1, z0, z1 in ((-a, a, 0, t), (-a, a, h - t, h), (-a, -a + t, t, h - t), (a - t, a, t, h - t)):
        f.grille_plane(tranche, x0, x1, z0, z1, 0)
    return f


def pavillon(f, mat, x0, x1, z0, z1, y, gx, gz, prof, gorge='noir'):
    """Un pavillon rectangulaire : bouche (x0..x1, z0..z1) à y, gorge gx x gz au fond."""
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    b = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    g = [(cx - gx / 2, cz - gz / 2), (cx + gx / 2, cz - gz / 2), (cx + gx / 2, cz + gz / 2), (cx - gx / 2, cz + gz / 2)]
    # deux pentes : évasé près de la bouche, étroit près de la gorge, comme une vraie courbe
    m = [(bx * 0.42 + gx_ * 0.58, bz * 0.42 + gz_ * 0.58) for (bx, bz), (gx_, gz_) in zip(b, g)]
    for i in range(4):
        j = (i + 1) % 4
        for p, q, ya, yb in ((b, m, y, y - prof * 0.34), (m, g, y - prof * 0.34, y - prof)):
            milieu = ((p[i][0] + p[j][0]) / 2, (p[i][1] + p[j][1]) / 2)
            vers = (cx - milieu[0], 0.3, cz - milieu[1])
            f.face(mat, [(p[i][0], ya, p[i][1]), (p[j][0], ya, p[j][1]), (q[j][0], yb, q[j][1]), (q[i][0], yb, q[i][1])], vers)
    f.grille_plane(gorge, g[0][0], g[1][0], g[0][1], g[2][1], y - prof)
    return f


def mt130(mat='noir', tranche='bois', horn='ardoise'):
    """Tête MT-130 de Marc.O : trapèze de 58,1 cm, médium à fente centrale et pavillon d'aigu RCF HF64."""
    dev, h, d, t = 0.581, 0.683, 0.717, PLI
    f = coffre_trapeze(dev, 0.34, h, d, mat, tranche)
    a = dev / 2 - t
    bas0, bas1 = t, t + 0.330
    haut0, haut1 = bas1 + t, h - t
    f.grille_plane(tranche, -a, a, bas1, haut0, 0)
    # en bas : pavillon de médium, deux panneaux à 28,8 degrés vers la fente
    fente, prof = 0.038, 0.40
    for s in (-1, 1):
        f.face(mat, [(s * a, 0, bas0), (s * fente, -prof, bas0), (s * fente, -prof, bas1), (s * a, 0, bas1)], (-s, 0.6, 0))
    for z, v in ((bas0, 1), (bas1, -1)):
        f.face('charbon', [(-a, 0, z), (a, 0, z), (fente, -prof, z), (-fente, -prof, z)], (0, 0, v))
    f.grille_plane('noir', -fente, fente, bas0, bas1, -prof)
    f.grille_plane('grille', -fente, fente, bas0, bas1, -prof + 0.002)
    # en haut : l'aigu, un pavillon carré d'environ 27 cm sur son bafle
    zc, r = (haut0 + haut1) / 2, 0.135
    f.fente(mat, -a, a, haut0, haut1, 0, (-r, r, zc - r, zc + r))
    pavillon(f, horn, -r, r, zc - r, zc + r, 0, 0.045, 0.045, 0.17)
    for s in (-1, 1):
        poignee(f, s * (dev / 2 - 0.058), -0.36, h * 0.52, s)
    return f


# -- Void Incubus ---------------------------------------------------------

def incubus_sub(rouge='rouge', noir='noir'):
    """Incubus Sub : 1479 x 703,5 x 1218 mm, deux bouches de pavillon et une colonne noire au centre."""
    w, h, d, t = 1.479, 0.7035, 1.218, 0.022
    f = coque(w, h, d, noir, noir, rouge, fond=0.95)
    c = 0.205
    # la colonne centrale, un peu en avant, avec sa grille
    f.boite(noir, -c, c, -0.30, 0.012, t, h - t, sauf='rbh')
    f.grille_plane('grille', -c + 0.03, c - 0.03, 0.05, h - 0.05, 0.013)
    for i in range(9):
        z = 0.06 + i * (h - 0.12) / 8
        f.boite('ardoise', -c + 0.03, c - 0.03, 0.012, 0.018, z - 0.012, z + 0.012, sauf='r')
    for s in (-1, 1):
        prev = (s * c, -0.05)
        for k in range(1, 5):   # la joue intérieure, courbe
            a = k / 4
            cur = (s * (c + 0.30 * a ** 1.7), -0.05 - 0.90 * a)
            f.face(rouge, [(prev[0], prev[1], t), (cur[0], cur[1], t), (cur[0], cur[1], h - t), (prev[0], prev[1], h - t)], (s, 0.4, 0))
            prev = cur
        xi = s * (w / 2 - t)
        prev = (xi, 0.0)
        for k in range(1, 5):   # la joue extérieure, qui s'ouvre
            a = k / 4
            cur = (s * (w / 2 - t - 0.13 * a ** 1.5), -0.95 * a)
            f.face(rouge, [(prev[0], prev[1], t), (cur[0], cur[1], t), (cur[0], cur[1], h - t), (prev[0], prev[1], h - t)], (-s, 0.3, 0))
            prev = cur
        f.boite(noir, min(s * c, s * (w / 2 - 0.06)), max(s * c, s * (w / 2 - 0.06)), -0.20, -0.17, h / 2 - 0.012, h / 2 + 0.012, sauf='gd')
        poignee(f, s * w / 2, -0.60, h / 2, s)
    f.ajoute(texte('blanc', 'VOID', 0.075, 0.020), dz=h - 0.14)
    return f


def hyperfold(rouge='rouge', noir='noir'):
    """Incubus Hyperfold : 738 x 738 x 1218 mm, façade grillagée."""
    w, h, d = 0.738, 0.738, 1.218
    f = Forme().boite(noir, -w / 2, w / 2, -d, 0, 0, h, sauf='a')
    f.fente(noir, -w / 2, w / 2, 0, h, 0, (-0.33, 0.33, 0.04, h - 0.04))
    f.grille_plane('grille', -0.33, 0.33, 0.04, h - 0.04, 0)
    for i in range(11):
        z = 0.075 + i * (h - 0.15) / 10
        f.grille_plane('ardoise', -0.32, 0.32, z - 0.011, z + 0.011, 0.004)
    f.boite(rouge, -0.04, 0.04, -0.012, 0.014, 0.04, h - 0.04, sauf='r')
    for s in (-1, 1):
        poignee(f, s * w / 2, -0.60, h / 2, s)
    return f


def _anneau_doux(rx, rz, n, carre):
    """Un ovale plus ou moins carré, n points."""
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        c, s = math.cos(a), math.sin(a)
        pts.append((math.copysign(abs(c) ** carre, c) * rx, math.copysign(abs(s) ** carre, s) * rz))
    return pts


def air_array(rouge='rouge', noir='noir'):
    """Incubus Air Array : 945 x 1234 x 816,5 mm, coque organique et quatre moteurs ronds derrière."""
    w, h, d, n = 0.945, 1.234, 0.8165, 28
    f = Forme()
    zc = h / 2

    def bande(mat, ca, cb, ya, yb, dedans):
        for i in range(n):
            j = (i + 1) % n
            pts = [(ca[i][0], ya, zc + ca[i][1]), (ca[j][0], ya, zc + ca[j][1]), (cb[j][0], yb, zc + cb[j][1]), (cb[i][0], yb, zc + cb[i][1])]
            m = ((ca[i][0] + ca[j][0]) / 2, 0.0, (ca[i][1] + ca[j][1]) / 2)
            f.face(mat, pts, tuple(-c for c in m) if dedans else m)
    # dehors : de la bouche vers l'arrière, en s'affinant
    dehors = [(0.0, 1.0, 1.0), (-0.05, 1.0, 1.0), (-0.25, 0.80, 0.90), (-0.50, 0.56, 0.72), (-d + 0.08, 0.42, 0.56), (-d, 0.30, 0.42)]
    for (ya, ax, az), (yb, bx, bz) in zip(dehors, dehors[1:]):
        bande(rouge, _anneau_doux(w / 2 * ax, h / 2 * az, n, 0.62), _anneau_doux(w / 2 * bx, h / 2 * bz, n, 0.62), ya, yb, False)
    f.face(noir, [(x, -d, zc + z) for x, z in _anneau_doux(w / 2 * 0.30, h / 2 * 0.42, n, 0.62)], (0, -1, 0))
    # dedans : le pavillon, de la lèvre à la gorge
    dedans = [(0.0, 1.0, 1.0), (0.012, 0.965, 0.975), (-0.06, 0.86, 0.90), (-0.20, 0.62, 0.76), (-0.36, 0.36, 0.62), (-0.48, 0.20, 0.52)]
    levre = _anneau_doux(w / 2, h / 2, n, 0.62), _anneau_doux(w / 2 * 0.965, h / 2 * 0.975, n, 0.62)
    for i in range(n):
        j = (i + 1) % n
        f.face(rouge, [(levre[0][i][0], 0, zc + levre[0][i][1]), (levre[0][j][0], 0, zc + levre[0][j][1]),
                       (levre[1][j][0], 0.012, zc + levre[1][j][1]), (levre[1][i][0], 0.012, zc + levre[1][i][1])], (0, 1, 0))
    for (ya, ax, az), (yb, bx, bz) in zip(dedans[1:], dedans[2:]):
        bande(rouge, _anneau_doux(w / 2 * ax, h / 2 * az, n, 0.62), _anneau_doux(w / 2 * bx, h / 2 * bz, n, 0.62), ya, yb, True)
    f.face(noir, [(x, -0.48, zc + z) for x, z in _anneau_doux(w / 2 * 0.20, h / 2 * 0.52, n, 0.62)], (0, 1, 0))
    # la colonne d'aigu, verticale, avec ses lamelles
    f.boite(noir, -0.055, 0.055, -0.44, -0.10, 0.17, h - 0.17, sauf='r')
    for i in range(14):
        z = 0.22 + i * (h - 0.44) / 13
        f.boite('ardoise', -0.075, 0.075, -0.115, -0.085, z - 0.009, z + 0.009, sauf='r')
    # quatre moteurs ronds à ailettes, sur les flancs arrière
    for s in (-1, 1):
        for z in (0.36, h - 0.36):
            axe = (s * 0.78, -0.62, 0)
            o = (s * 0.20, -0.40, z)
            f.cone(noir, o, 0.150, 0.150, axe, 0.17, 14)
            for k in range(3):
                p = tuple(o[i] + (0.17 + k * 0.026) * axe[i] for i in range(3))
                f.cone('charbon', p, 0.165 - 0.012 * k, 0.165 - 0.012 * k, axe, 0.013, 14)
                f.disque('charbon', tuple(p[i] + 0.013 * axe[i] for i in range(3)), 0.165 - 0.012 * k, axe, 14)
    f.boite(noir, -0.16, 0.16, -0.42, -0.10, 0, 0.05, sauf='h')
    return f


# -- Funktion-One ---------------------------------------------------------

def f221(mat='violet', noir='noir'):
    """F221 : 1686 x 582 x 867 mm, deux 53 cm, quatre baies, trois trous ronds de chaque côté de la gorge."""
    w, h, d, t = 1.686, 0.582, 0.867, 0.021
    f = coque(w, h, d, mat, mat, 'charbon', fond=0.62)
    f.boite(mat, -0.03, 0.03, -0.62, 0, t, h - t, sauf='rbh')
    f.boite(mat, -w / 2 + t, w / 2 - t, -0.60, -0.015, h / 2 - 0.011, h / 2 + 0.011, sauf='rgd')
    for s in (-1, 1):
        xi = w / 2 - t
        f.face(mat, [(s * xi, 0, t), (s * (xi - 0.27), -0.62, t), (s * (xi - 0.27), -0.62, h - t), (s * xi, 0, h - t)], (-s, 0.5, 0))
        f.face(mat, [(s * 0.03, -0.02, t), (s * 0.17, -0.62, t), (s * 0.17, -0.62, h - t), (s * 0.03, -0.02, h - t)], (s, 0.4, 0))
        for k in range(3):       # les trous ronds du bafle
            z = h * (0.2 + 0.3 * k)
            f.disque(noir, (s * 0.37, -0.615, z), 0.062, (0, 1, 0), 12)
        f.membrane((s * 0.22, -0.55, h * 0.25), 0.11, (0, 1, 0))
        poignee(f, s * w / 2, -0.43, h / 2, s)
    return f


def res5(mat='violet', noir='noir'):
    """Resolution 5 : 484 x 975 x 510 mm, grand pavillon de médium, quatre petits aigus, grave en bas."""
    dev, h, d, t = 0.484, 0.975, 0.510, PLI
    f = coffre_trapeze(dev, 0.333, h, d, mat, mat)
    a = dev / 2 - t
    zm0, zm1 = 0.47, h - t
    f.grille_plane(mat, -a, a, zm0 - 0.02, zm0, 0)
    pavillon(f, 'charbon', -a, a, zm0, zm1, 0, 0.10, 0.10, 0.27)
    for s in (-1, 1):            # les quatre aigus, aux coins du pavillon
        for z in (zm0 + 0.075, zm1 - 0.075):
            f.cone(mat, (s * 0.135, -0.03, z), 0.045, 0.045, (0, 1, 0), 0.02, 10)
            f.disque(noir, (s * 0.135, -0.012, z), 0.040, (0, 1, 0), 10)
            f.disque('gris', (s * 0.135, -0.010, z), 0.014, (0, 1, 0), 8)
    # le grave : un pavillon coupé en deux
    pavillon(f, 'charbon', -a, a, t, zm0 - 0.02, 0, 0.12, 0.36, 0.26)
    f.boite(mat, -a, a, -0.20, -0.004, 0.225, 0.243, sauf='rgd')
    return f


# -- Lambda Labs ----------------------------------------------------------

def mf15a(mat='noir'):
    """MF-15A : 657 x 377 x 872 mm, un 38 cm en pavillon."""
    w, h, d, t = 0.657, 0.377, 0.872, 0.015
    f = coque(w, h, d, mat, 'charbon', 'charbon', fond=0.52)
    pavillon(f, 'charbon', -w / 2 + t, w / 2 - t, t, h - t, -0.004, 0.20, h - 0.10, 0.50)
    f.boite(mat, -0.011, 0.011, -0.40, -0.006, t, h - t, sauf='rbh')
    logo = texte('blanc', 'λ', 0.20)
    for s in (-1, 1):
        f.ajoute(logo, dx=s * (w / 2 + 0.002), dy=-d / 2, dz=0.09, tourne=-s * math.pi / 2)
    return f


def tx3a(mat='noir'):
    """TX-3A : 442 x 741 x 490 mm, un 38 cm coaxial au-dessus, façade grillagée."""
    dev, h, d, t = 0.442, 0.741, 0.490, 0.015
    f = coffre_trapeze(dev, 0.30, h, d, mat, mat)
    a = dev / 2 - t
    f.grille_plane(mat, -a, a, t, 0.30, 0)
    f.trou_rond(mat, -a, a, 0.30, h - t, 0, 0, 0.52, 0.182)
    f.membrane((0, 0, 0.52), 0.182, (0, 1, 0))
    pavillon(f, 'ardoise', -0.075, 0.075, 0.445, 0.595, 0.0, 0.03, 0.03, 0.09)
    f.boite('charbon', -0.17, 0.17, -0.10, 0.003, 0.07, 0.10, sauf='r')
    f.ajoute(texte('blanc', 'λ', 0.09, 0.001), dz=0.155)
    return f


# -- Clear Sound ----------------------------------------------------------

def hl121(rouge='rouge_fonce', noir='noir'):
    """HL121 : 1370 x 678 x 1350 mm, un 53 cm dans la colonne noire à droite, pavillon rouge replié à gauche."""
    w, h, d, t = 1.370, 0.678, 1.350, 0.021
    f = coque(w, h, d, noir, noir, rouge, fond=0.90)
    i, z0, z1 = w / 2 - t, t, h - t
    # vu de face, la droite est du côté -x
    f.boite(noir, -0.30, 0.02, -0.55, -0.02, z0, z1, sauf='rbh')
    for k in range(6):
        z = 0.09 + k * (h - 0.18) / 5
        f.boite('ardoise', -0.26, -0.02, -0.02, -0.012, z - 0.022, z + 0.022, sauf='r')
    # la joue lisse, avec le logo
    prev = (-i, 0.0)
    for k in range(1, 5):
        a = k / 4
        cur = (-i + 0.26 * a ** 1.6, -0.55 * a)
        f.face(rouge, [(prev[0], prev[1], z0), (cur[0], cur[1], z0), (cur[0], cur[1], z1), (prev[0], prev[1], z1)], (1, 0.4, 0))
        prev = cur
    # les cloisons courbes du pavillon
    for x0, dx in ((0.22, 0.10), (0.43, 0.15)):
        prev = (x0, -0.03)
        for k in range(1, 6):
            a = k / 5
            cur = (x0 + dx * a ** 1.8, -0.03 - 0.85 * a)
            for v in (-1, 1):
                e = v * 0.009
                f.face(rouge, [(prev[0] + e, prev[1], z0), (cur[0] + e, cur[1], z0), (cur[0] + e, cur[1], z1), (prev[0] + e, prev[1], z1)], (v, 0, 0))
            prev = cur
        f.grille_plane(noir, x0 - 0.009, x0 + 0.009, z0, z1, -0.03)
    f.boite(rouge, 0.02, i, -0.88, -0.04, h / 2 - 0.010, h / 2 + 0.010, sauf='rgd')
    for s in (-1, 1):
        poignee(f, s * w / 2, -0.67, h / 2, s)
    return f


def clear_top(rouge='rouge_fonce', noir='noir'):
    """Tête trois voies pour le mur Clear Sound : 60 x 90 x 60 cm (silhouette de tête de teuf bulgare, cotes libres)."""
    dev, h, d, t = 0.60, 0.90, 0.60, PLI
    f = coffre_trapeze(dev, 0.38, h, d, noir, noir)
    a = dev / 2 - t
    f.grille_plane(noir, -a, a, 0.44, 0.46, 0)
    pavillon(f, rouge, -a, a, t, 0.44, 0, 0.09, 0.30, 0.38)
    f.boite(noir, -0.012, 0.012, -0.30, -0.01, t, 0.44, sauf='rbh')
    pavillon(f, rouge, -a, a, 0.46, h - t, 0, 0.05, 0.05, 0.30)
    f.cone(noir, (0, -0.24, 0.67), 0.035, 0.012, (0, 1, 0), 0.12, 10)
    return f


CATALOGUE = {
    'MHB-4818': mhb4818, 'MT-130': mt130, 'Incubus Sub': incubus_sub, 'Incubus Hyperfold': hyperfold,
    'Incubus Air Array': air_array, 'F221': f221, 'Resolution 5': res5, 'MF-15A': mf15a, 'TX-3A': tx3a,
    'HL121': hl121, 'Clear Sound Top': clear_top}
