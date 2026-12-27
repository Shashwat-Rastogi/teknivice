"""Les matières des murs, dessinées ici : une planche de 4 x 4 carreaux, en trois images.

    couleur   ce qu'on voit
    matiere   rouge = métal, vert = rugosité, bleu = 255
    relief    normales (rouge, vert), bleu = 255

`uv_face` donne à chaque face son morceau de carreau. `ecrire` fabrique les fichiers .dgtex que le jeu lit.
"""
import math
import os
import pathlib
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import chemins
import dgtex
import ttpf

T, N = 512, 4                    # un carreau, carreaux par ligne
COTE = T * N
MARGE = 8                        # pixels gardés libres au bord d'un carreau
METRES = 1.30                    # ce qu'un carreau couvre en vrai
PLI = 0.018
GRAIN = np.random.default_rng(4818)

ORDRE = ['noir', 'use', 'charbon', 'ardoise', 'alu', 'blanc', 'rouge', 'rouge_fonce', 'violet', 'bois', 'beton', 'grille',
         'hp', 'sangle', 'bache', 'deco']
ALIAS = {'gris': 'alu', 'sangle_bleue': 'sangle'}
AJUSTEES = {'hp', 'deco'}        # le carreau entier sur la face, sans le couper


# -- petits outils ----------------------------------------------------------
def bruit(*tailles, etire=(1, 1)):
    """Du bruit doux entre -1 et 1 : une couche par taille de tache (en pixels), de plus en plus légère."""
    out, total = np.zeros((T, T)), 0.0
    for i, t in enumerate(tailles):
        w, h = max(2, round(T / (t * etire[0]))), max(2, round(T / (t * etire[1])))
        im = Image.fromarray(GRAIN.normal(size=(h, w)).astype('float32')).resize((T, T), Image.BICUBIC)
        p = 0.6 ** i
        out += np.asarray(im) * p
        total += p
    return np.clip(out / total / 1.6, -1, 1)


def traits(nombre, long, epais=1, flou=0.6, graine=0, droits=False):
    """Un masque de rayures, entre 0 et 1."""
    r = random.Random(graine)
    im = Image.new('L', (T, T))
    d = ImageDraw.Draw(im)
    for _ in range(nombre):
        x, y, a = r.uniform(0, T), r.uniform(0, T), r.choice((0, math.pi / 2)) if droits else r.gauss(0.2, 0.7)
        n, courbe = r.uniform(0.2, 1) * long, r.gauss(0, 0.25)
        pts = [(x + n * k / 6 * math.cos(a + courbe * k / 6), y + n * k / 6 * math.sin(a + courbe * k / 6)) for k in range(7)]
        d.line(pts, fill=r.randint(70, 255), width=r.choice((1, 1, epais)))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(flou)), 'float32') / 255


def eclats(seuil, *tailles):
    """Des taches au bord net : peinture sautée."""
    return np.clip((bruit(*tailles) - seuil) * 12, 0, 1)


def plein(c):
    return np.ones((T, T, 3)) * np.array(c, float)


def mele(a, b, masque):
    return a * (1 - masque[..., None]) + b * masque[..., None]


def bords(large):
    """Vaut 1 au bord du carreau, 0 à `large` pixels du bord."""
    x = np.minimum(np.arange(T), np.arange(T)[::-1])
    return np.clip(1 - np.minimum(x[None, :], x[:, None]) / large, 0, 1)


# -- les matières : (couleur, métal, rugosité, hauteur) -----------------------
def peinture(couleur, rugueux, bois=0.42, poussiere=0.10, usure=26, graine=1, grain=1.0):
    """Peinture de caisson, au grain texturé, rayée, avec le bois clair sous les éclats."""
    c = plein(couleur) * (1 + 0.16 * bruit(180, 60) + 0.10 * bruit(3))[..., None]
    c = mele(c, plein((120, 112, 100)), np.clip(poussiere * (0.6 + bruit(140, 50)), 0, 1))
    raye = traits(usure, 190, 2, graine=graine)
    c = mele(c, plein([min(255, v * 1.9 + 24) for v in couleur]), raye * 0.55)
    saute = eclats(bois, 12, 5, 2)
    c = mele(c, plein((132, 96, 60)) * (1 + 0.2 * bruit(30, 8, etire=(6, 1)))[..., None], saute)
    h = grain * 1.0 * bruit(4, 2) - 1.2 * saute - 0.6 * raye
    return c, 0.0, np.clip(rugueux + 0.10 * bruit(90, 20) - 0.12 * raye + 0.2 * saute, 0.05, 1), h


def m_noir():
    return peinture((25, 25, 27), 0.66, bois=0.86, graine=1)


def m_use():
    c, m, r, h = peinture((30, 29, 29), 0.72, bois=0.68, poussiere=0.26, usure=70, graine=2)
    coulure = np.clip(bruit(26, 9, etire=(1, 9)) - 0.25, 0, 1)
    return mele(c, plein((74, 66, 56)), coulure * 0.5), m, r, h


def m_charbon():
    c = plein((15, 15, 16)) * (1 + 0.25 * bruit(120, 40))[..., None]
    return c, 0.0, 0.86 + 0.06 * bruit(60), 0.5 * bruit(5, 2)


def m_ardoise():
    c = plein((38, 40, 43)) * (1 + 0.12 * bruit(100, 30) + 0.05 * bruit(2))[..., None]
    raye = traits(14, 120, graine=4)
    return mele(c, plein((95, 97, 100)), raye * 0.5), 0.0, 0.46 + 0.10 * bruit(70, 20), 0.35 * bruit(3) - 0.3 * raye


def m_alu():
    file = bruit(3, 1, etire=(60, 1))
    c = plein((172, 174, 178)) * (1 + 0.07 * file + 0.09 * bruit(150, 40))[..., None]
    sale = np.clip(bruit(70, 18) - 0.15, 0, 1)
    c = mele(c, plein((84, 82, 78)), sale * 0.6)
    return c, 1.0 - 0.6 * sale, np.clip(0.34 + 0.09 * file + 0.30 * sale, 0, 1), 0.35 * file


def m_blanc():
    return peinture((206, 204, 198), 0.55, bois=0.9, poussiere=0.16, usure=20, graine=5)


def m_rouge():
    return peinture((150, 10, 9), 0.33, bois=0.92, poussiere=0.05, usure=22, graine=6, grain=0.45)


def m_rouge_fonce():
    return peinture((84, 9, 11), 0.42, bois=0.86, poussiere=0.07, usure=26, graine=7, grain=0.6)


def m_violet():
    return peinture((58, 30, 78), 0.58, bois=0.88, poussiere=0.07, usure=24, graine=8)


def m_bois():
    """La tranche du contreplaqué : treize plis, la colle entre deux, et des restes de peinture."""
    y = np.arange(T) / T * 13
    pli, dedans = np.floor(y).astype(int), y - np.floor(y)
    ton = np.array([1.0 if k % 2 else 0.74 for k in pli])
    colle = np.clip(1 - np.minimum(dedans, 1 - dedans) * 9, 0, 1)
    c = plein((176, 132, 84)) * (ton[:, None] * (1 + 0.14 * bruit(60, 9, etire=(5, 1)) + 0.10 * bruit(4, 2)))[..., None]
    c = mele(c, plein((62, 40, 24)), np.repeat(colle[:, None], T, 1) * 0.8)
    peint = np.clip((bruit(90, 30, 9, etire=(2.5, 1)) + 0.02) * 9, 0, 1)
    c = mele(c, plein((30, 29, 29)), peint * 0.93)
    return c, 0.0, 0.80 - 0.10 * peint, 0.5 * ton[:, None] * np.ones((T, T)) - 0.7 * colle[:, None] + 0.6 * peint


def m_beton():
    trous = np.clip((bruit(7, 3) - 0.42) * 8, 0, 1)
    c = plein((118, 113, 104)) * (1 + 0.22 * bruit(130, 40) + 0.12 * bruit(3))[..., None]
    c = mele(c, plein((54, 50, 44)), np.clip(trous * 0.8 + np.clip(bruit(90, 30) - 0.2, 0, 1), 0, 1))
    return c, 0.0, 0.93 + 0.04 * bruit(40), 1.2 * bruit(6, 2) - 1.8 * trous


def m_grille():
    """Tôle percée en quinconce, mousse noire derrière."""
    p = 13.0
    y, x = np.mgrid[0:T, 0:T].astype(float)
    d = np.full((T, T), 9e9)
    for ox, oy in ((0, 0), (p / 2, p * 0.866)):
        dx, dy = (x - ox + p / 2) % p - p / 2, (y - oy + p * 0.866) % (p * 1.732) - p * 0.866
        d = np.minimum(d, np.hypot(dx, dy))
    trou = np.clip(4.6 - d, 0, 1)
    c = plein((44, 45, 47)) * (1 + 0.16 * bruit(130, 40))[..., None]
    return mele(c, plein((6, 6, 7)), trou), 0.55 * (1 - trou), 0.44 + 0.45 * trou, -2.2 * np.clip(5.6 - d, 0, 1.4)


def m_hp():
    """Un haut-parleur vu de face : saladier, suspension en accordéon, membrane, cache-noyau."""
    y, x = np.mgrid[0:T, 0:T].astype(float)
    r, a = np.hypot(x - T / 2, y - T / 2) / (T / 2 - MARGE), np.arctan2(y - T / 2, x - T / 2)
    c, h = plein((9, 9, 10)), np.zeros((T, T))
    sal, susp, cone, noyau = r > 0.93, (r > 0.80) & (r <= 0.93), (r > 0.27) & (r <= 0.80), r <= 0.27
    fibre = bruit(4, 2) + 0.5 * bruit(60, 20)
    c[sal] = (52, 53, 56)
    for k in range(8):
        vis = np.hypot(r - 0.965, (a - 2 * math.pi * k / 8 + math.pi) % (2 * math.pi) - math.pi) < 0.022
        c[vis] = (150, 150, 152)
    c[susp] = (17, 17, 18)
    onde = np.sin((r - 0.80) / 0.13 * 3 * 2 * math.pi)
    h = np.where(susp, 9 * onde / 6, h)
    c = np.where(cone[..., None], (plein((30, 29, 28)) * (1.25 - 0.75 * (0.80 - r) / 0.53)[..., None]) * (1 + 0.10 * fibre)[..., None], c)
    h = np.where(cone, 26 * (r - 0.27) + 0.5 * np.sin(r * 90), h)
    c = np.where(noyau[..., None], plein((24, 24, 26)) * (1 + 0.5 * (0.27 - r) / 0.27)[..., None], c)
    h = np.where(noyau, 26 * np.sqrt(np.clip(0.075 - r * r, 0, 1)), h)
    c = mele(c, plein((86, 80, 70)), np.clip(bruit(120, 30) - 0.35, 0, 1) * 0.5)
    return c, np.where(sal, 0.5, 0.0), np.where(noyau, 0.40, np.where(susp, 0.55, 0.82)), h


def m_sangle():
    """Sangle à cliquet, tissée : orange en haut du carreau, bleue en bas."""
    y, x = np.mgrid[0:T, 0:T].astype(float)
    tisse = np.sin(x * 0.9 + (y // 6 % 2) * math.pi) * np.sin(y * math.pi / 6)
    c = np.where((y < T / 2)[..., None], plein((170, 60, 10)), plein((70, 125, 185))) * (1 + 0.16 * tisse + 0.14 * bruit(90, 25))[..., None]
    c = mele(c, plein((40, 34, 30)), np.clip(bruit(60, 14) - 0.25, 0, 1) * 0.8)
    return c, 0.0, 0.82, 1.0 * tisse


def m_bache():
    pli = bruit(150, 60, etire=(0.5, 1.6)) * 14 + bruit(40, 18) * 2.5
    c = plein((20, 21, 24)) * (1 + 0.3 * bruit(160, 50))[..., None]
    return mele(c, plein((92, 84, 72)), np.clip(bruit(110, 30) - 0.3, 0, 1) * 0.35), 0.0, 0.36 + 0.12 * bruit(60), pli


def m_deco():
    """Une tenture fluo : une rosace tribale à douze pointes sur fond noir."""
    y, x = np.mgrid[0:T, 0:T].astype(float)
    r, a = np.hypot(x - T / 2, y - T / 2) / (T / 2), np.arctan2(y - T / 2, x - T / 2)
    c = plein((10, 8, 16)) * (1 + 0.2 * bruit(40))[..., None]
    s = np.abs(((a / (2 * math.pi) * 12) % 1) - 0.5) * 2                      # 0 au milieu d'une pointe, 1 entre deux
    couches = [(0.97, 0.80, (20, 240, 90)), (0.80, 0.62, (255, 30, 170)), (0.62, 0.47, (255, 120, 0)),
               (0.46, 0.32, (40, 190, 255)), (0.30, 0.20, (245, 240, 40))]
    for k, (haut, bas, coul) in enumerate(couches):
        bord = bas + (haut - bas) * (1 - (s if k % 2 == 0 else 1 - s)) ** 0.8
        trait = np.clip(1 - np.abs(r - bord) / 0.018, 0, 1) + np.clip(1 - np.abs(r - bord + 0.045) / 0.008, 0, 1)
        c = mele(c, plein(coul), np.clip(trait * 1.6, 0, 1))
    tour = np.clip(1 - np.abs(r - 0.13 - 0.03 * np.sin(a * 3 + r * 30)) / 0.022, 0, 1) + (r < 0.045)
    c = mele(c, plein((250, 40, 40)), np.clip(tour * 1.5, 0, 1))
    c = mele(c, plein((8, 7, 12)), (bords(14) > 0.35) * 1.0)
    return c, 0.0, 0.88, bruit(120, 50) * 9 + 0.6 * bruit(2)


# -- la planche ---------------------------------------------------------------
def planche():
    """(couleur, matiere, relief) en images."""
    couleur, matiere, relief = (np.zeros((COTE, COTE, 3), 'float32') for _ in range(3))
    for i, nom in enumerate(ORDRE):
        c, m, r, h = globals()['m_' + nom]()
        x, y = i % N * T, i // N * T
        ici = np.s_[y:y + T, x:x + T]
        gy, gx = np.gradient(np.broadcast_to(np.asarray(h, float), (T, T)))
        n = np.dstack([-gx * 0.5, gy * 0.5, np.ones((T, T))])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        couleur[ici] = c
        matiere[ici] = np.dstack([np.broadcast_to(np.asarray(m, float), (T, T)) * 255, np.broadcast_to(np.asarray(r, float), (T, T)) * 255,
                                  np.full((T, T), 255.0)])
        relief[ici] = np.dstack([128 + 127 * n[..., 0], 128 + 127 * n[..., 1], np.full((T, T), 255.0)])
    return tuple(Image.fromarray(np.clip(a, 0, 255).astype('uint8')) for a in (couleur, matiere, relief))


# -- où va chaque face ----------------------------------------------------------
def _sub(a, b):
    return tuple(p - q for p, q in zip(a, b))


def _dot(a, b):
    return sum(p * q for p, q in zip(a, b))


def uv_face(mat, pts, n):
    """Les coordonnées (u, v) des points d'une face : le grain suit la plus longue arête, tout tient dans le carreau."""
    bleue = mat == 'sangle_bleue'
    mat = ALIAS.get(mat, mat)
    i = ORDRE.index(mat)
    aretes = [_sub(q, p) for p, q in zip(pts, pts[1:] + pts[:1])]
    if mat in AJUSTEES:                  # droit, vu de face : u vers la droite de l'image
        t = (n[1], -n[0], 0.0)
        long = math.hypot(t[0], t[1])
        t = tuple(c / long for c in t) if long > 0.1 else (1.0, 0.0, 0.0)
    else:
        t = max(aretes, key=lambda e: _dot(e, e))
        long = math.sqrt(_dot(t, t)) or 1.0
        t = tuple(c / long for c in t)
    b = (n[1] * t[2] - n[2] * t[1], n[2] * t[0] - n[0] * t[2], n[0] * t[1] - n[1] * t[0])
    q = [(_dot(p, t), _dot(p, b)) for p in pts]
    u0, v0 = min(p[0] for p in q), min(p[1] for p in q)
    du, dv = max(p[0] for p in q) - u0, max(p[1] for p in q) - v0
    libre = T - 2 * MARGE
    if mat in AJUSTEES:
        ku = kv = libre / max(du, dv, 1e-6)
        ou, ov = (T - du * ku) / 2, (T - dv * kv) / 2
    else:
        ku = kv = min(T / METRES, libre / max(du, dv, 1e-6))
        if mat == 'bois' and dv < PLI * 1.6:
            kv = libre / max(dv, 1e-6)
        elif mat == 'sangle':
            ku = libre / max(du, 1e-6)
            kv = min((libre / 2 - MARGE) / max(dv, 1e-6), 3000)
        r = random.Random(repr([round(sum(p[k] for p in pts) / len(pts), 2) for k in range(3)]))
        ou, ov = MARGE + r.random() * (libre - du * ku), MARGE + r.random() * (libre - dv * kv)
        if mat == 'sangle':              # chaque couleur a sa moitié du carreau (v compte depuis le bas)
            demi = libre / 2 - MARGE
            ov = MARGE + r.random() * max(0, demi - dv * kv) + (0 if bleue else T / 2)
    x, y = i % N * T, i // N * T
    return [((x + ou + (p[0] - u0) * ku) / COTE, (y + T - ov - (p[1] - v0) * kv) / COTE) for p in q]


# -- les fichiers du jeu ----------------------------------------------------------
# Gabarits : des textures du jeu de la même taille et du même format, dans la réserve des accessoires.
RESERVE = 'data/ttdb/props/ttdb_props_1_3.ttpf'
GABARITS = {'couleur': 0x2B6AB4FAC09191D1, 'matiere': 0x2593A82C9DABC1F9, 'relief': 0x2593A82C9DABC1F9,
            'uni_blanc': 0x0E82858C2963769D, 'uni_noir': 0x0E82858C2963769D}


def ecrire(sortie, version):
    """Écrit les .dgtex et rend {nom: (clé, empreinte du nom)}, ce qu'un modèle garde pour retrouver sa texture."""
    chemin = chemins.reglages.exiger('jeu', RESERVE) / RESERVE
    reserve = ttpf.read_pool_directory(chemin)
    images = dict(zip(('couleur', 'matiere', 'relief'), planche()))
    images |= {'uni_blanc': Image.new('RGB', (4, 4), (255, 255, 255)), 'uni_noir': Image.new('RGB', (4, 4))}
    os.makedirs(sortie, exist_ok=True)
    for vieux in pathlib.Path(sortie).glob('teuf_*.dgtex'):
        vieux.unlink()
    out = {}
    for nom, im in images.items():
        fiche = reserve['records'][reserve['index_of'][GABARITS[nom]]]
        info = ttpf.descriptor_fields(fiche)
        assert (info['width'], info['height']) == im.size, (nom, info)
        carreau = ttpf.tile_for_mode(info['mode'])
        png = pathlib.Path(sortie, nom + '.png')
        im.save(png)
        *_, brut, plan = ttpf.encode_png(png, info['format'], info['mips'], carreau, size=im.size, normal_map=False)
        png.unlink()
        morceaux = ttpf.template_pieces(reserve, fiche, len(brut)) or ttpf.level_pieces(plan)
        entier, cle, empreinte = dgtex.allocate_add_name(f'teuf_{nom}_{version}', reserve, RESERVE)
        dgtex.write_dgtex(pathlib.Path(sortie, f'teuf_{nom}_{version}.dgtex'), action=dgtex.ADD, key=cle, record=fiche, align=carreau,
                          pool_rel=RESERVE, data=brut, pieces=morceaux)
        out[nom] = (cle, empreinte)
        print(f'{entier:28} {info["width"]:5} px {len(brut) // 1024:6} Ko   0x{cle:016X}')
    return out


if __name__ == '__main__':
    import sys
    os.makedirs(sys.argv[1], exist_ok=True)
    for nom, im in zip(('couleur', 'matiere', 'relief'), planche()):
        im.save(os.path.join(sys.argv[1], nom + '.png'))
