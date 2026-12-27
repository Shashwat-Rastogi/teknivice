"""Les murs : des empilements de caissons, chacun un seul modèle."""
import random

import caissons as c
import chemins
import structures
from forme import Forme


def rangees(caisson, nombre, etages, large, haut, jeu=0.006, graine=1):
    """`nombre` caissons côte à côte sur `etages` étages, un poil décalés comme en vrai."""
    r = random.Random(graine)
    f = Forme()
    pas = large + jeu
    for e in range(etages):
        for i in range(nombre):
            # un caisson sur quatre a plus vécu que les autres
            f.ajoute(caisson, matieres={'noir': 'use'} if r.random() < 0.25 else None, dx=(i - (nombre - 1) / 2) * pas + r.uniform(-0.002, 0.002), dy=r.uniform(-0.018, 0.004), dz=e * haut)
    return f


def socle(f, large, prof):
    """Une assise noire qui descend sous le sol : le mur reste posé même en pente."""
    return f.boite('noir', -large / 2 + 0.03, large / 2 - 0.03, -prof + 0.03, -0.04, -1.0, 0.002, sauf='b')


def bache(f, large, z0, z1, y):
    """La bâche noire tendue derrière les têtes : plus de jour entre les caissons."""
    n = max(1, round(large / 1.3))
    for i in range(n):
        a, b = -large / 2 + large * i / n, -large / 2 + large * (i + 1) / n
        for vers in (1, -1):
            f.grille_plane('bache', a, b, z0, z1, y + 0.004 * vers, vers)
    return f


def sangles(f, large, prof, hauteurs, y=0.012):
    """Des sangles à cliquet qui font le tour du mur."""
    e, n = 0.025, max(1, round(large / 2.5))
    for z in hauteurs:
        for i in range(n):
            a, b = -large / 2 + large * i / n, -large / 2 + large * (i + 1) / n
            f.grille_plane('sangle', a, b, z - e, z + e, y)
        for s in (-1, 1):
            x = s * (large / 2 + 0.004)
            f.face('sangle', [(x, y, z - e), (x, -prof, z - e), (x, -prof, z + e), (x, y, z + e)], (s, 0, 0))
        f.boite('alu', large * 0.31, large * 0.31 + 0.13, y, y + 0.045, z - 0.035, z + 0.035)      # le cliquet
        f.tube('alu', (large * 0.31 + 0.01, y + 0.05, z - 0.045), (large * 0.31 + 0.01, y + 0.05, z + 0.045), 0.012, 6)
    return f


def cable(f, points, rayon=0.014):
    for a, b in zip(points, points[1:]):
        f.tube('charbon', a, b, rayon, 5)
    return f


def rack():
    """Un flight-case d'amplis ouvert devant : huit façades, leurs boutons, les ouïes, les coins en alu."""
    f, l, h, d = Forme(), 0.30, 1.16, 0.62
    f.boite('noir', -l, l, -d, 0, 0.10, h, sauf='a')
    f.fente('noir', -l, l, 0.10, h, 0, (-0.242, 0.242, 0.14, h - 0.04))
    for s in (-1, 1):
        f.boite('alu', min(s * l, s * (l - 0.02)), max(s * l, s * (l - 0.02)), -0.004, 0.006, 0.10, h, sauf='r')
        for y in (-0.08, -d + 0.08):
            f.tube('charbon', (s * 0.22 - 0.02, y, 0.05), (s * 0.22 + 0.02, y, 0.05), 0.05, 10)
    pas = (h - 0.18) / 8
    for k in range(8):
        z0, z1 = 0.142 + k * pas, 0.142 + (k + 1) * pas - 0.006
        f.boite('ardoise' if k % 3 else 'charbon', -0.241, 0.241, -0.05, -0.012, z0, z1, sauf='r')
        f.grille_plane('grille', -0.10, 0.10, z0 + 0.018, z1 - 0.018, -0.011)
        for x in (-0.165, 0.165):
            f.tube('alu', (x, -0.012, (z0 + z1) / 2), (x, 0.010, (z0 + z1) / 2), 0.017, 8).disque('alu', (x, 0.010, (z0 + z1) / 2), 0.017, (0, 1, 0), 8)
    return f


def principal():
    """50 basses et 60 têtes : 12,3 m de large, 5,1 m de haut."""
    basse, (bl, bh, _) = chemins.caisson('basse', c.basse218, c.BASSE)
    tete, (tl, th, _) = chemins.caisson('tete', c.tete3, c.TETE)
    pied = 5 * bh
    f = rangees(basse(), 10, 5, bl, bh, graine=4818)
    f.ajoute(rangees(tete(), 20, 3, tl, th, 0.030, 130), dz=pied, dy=-0.02)
    bache(f, 12.1, pied, pied + 3 * th, -0.59)
    sangles(f, 12.22, 0.80, (pied + th * 1.5, pied + th * 2.62))
    for i in range(6):           # les câbles qui descendent au bord et filent vers les amplis
        s = -1 if i % 2 else 1
        x = s * (6.125 + 0.012 * i)
        cable(f, [(x, -0.10 - 0.05 * i, 5.0 - 0.3 * i), (x + s * 0.03, -0.12 - 0.05 * i, 2.6), (x, -0.08 - 0.05 * i, 0.9),
                  (x + s * 0.10, 0.02, 0.03), (x + s * (0.3 + 0.08 * i), 0.18 + 0.05 * i, 0.02), (s * 6.95, 0.12, 0.05 + 0.02 * i), (s * 6.95, 0.015, 0.25 + 0.12 * i)])
    for s in (-1, 1):
        f.ajoute(rack(), s * 6.95, -0.05)
    return socle(f, 12.26, 0.762)


def neant():
    """4 piles : 12 Néant Sub, 8 Néant Pli, 4 Néant Trompe."""
    f = rangees(c.neant_sub(), 4, 3, 1.479, 0.7035, 0.03, 1)
    f.ajoute(rangees(c.neant_pli(), 8, 1, 0.738, 0.738, 0.0165, 2), dz=3 * 0.7035)
    f.ajoute(rangees(c.neant_trompe(), 4, 1, 0.945, 1.234, 0.564, 3), dz=3 * 0.7035 + 0.738)
    return socle(f, 6.0, 1.218), 6.0, 4.1


def fonk():
    """16 Fonk Basse et 24 Fonk Tête."""
    f = rangees(c.fonk_basse(), 4, 4, 1.686, 0.582, graine=5)
    f.ajoute(rangees(c.fonk_tete(), 12, 2, 0.484, 0.975, 0.075, 6), dz=4 * 0.582)
    bache(f, 6.6, 4 * 0.582, 4 * 0.582 + 1.95, -0.50)
    sangles(f, 6.70, 0.55, (4 * 0.582 + 0.97,))
    return socle(f, 6.75, 0.867), 6.75, 4.3


def gamma():
    """54 Gamma 15 et 24 Gamma 3."""
    f = rangees(c.gamma_basse(), 9, 6, 0.657, 0.377, graine=7)
    f.ajoute(rangees(c.gamma_tete(), 12, 2, 0.442, 0.741, 0.055, 8), dz=6 * 0.377)
    bache(f, 5.8, 6 * 0.377, 6 * 0.377 + 1.48, -0.48)
    sangles(f, 5.90, 0.52, (6 * 0.377 + 0.735,))
    return socle(f, 5.95, 0.872), 5.95, 3.8


def rouge():
    """20 Rouge Basse et 20 Rouge Tête."""
    f = rangees(c.rouge_basse(), 5, 4, 1.370, 0.678, graine=9)
    f.ajoute(rangees(c.rouge_tete(), 10, 2, 0.60, 0.90, 0.088, 10), dz=4 * 0.678)
    bache(f, 6.7, 4 * 0.678, 4 * 0.678 + 1.80, -0.59)
    sangles(f, 6.80, 0.64, (4 * 0.678 + 0.90,))
    return socle(f, 6.9, 1.35), 6.9, 4.55


def avec_pont(mur):
    f, large, haut = mur
    pont, places = structures.petit_pont(large, haut + 1.5)
    return f.ajoute(pont), places
