"""Dessine une Forme dans un PNG, pour vérifier à l'œil avant d'aller dans le jeu."""
import math
import unicodedata

import numpy as np
from PIL import Image, ImageChops

import textures

LUMINEUX = {'led': (120, 255, 240), 'led2': (255, 90, 220)}
_planche = None


def planche_couleur():
    global _planche
    if _planche is None:
        _planche = np.asarray(textures.planche()[0]).astype(float)
    return _planche


def rendre(forme, chemin, angle=30, haut=12, large=900, hauteur=700, zoom=1.0, fond=(150, 160, 172), vise=None, dist=None):
    a, e = math.radians(angle), math.radians(haut)
    lo, hi = forme.boites()
    c = np.array(vise if vise else [(p + q) / 2 for p, q in zip(lo, hi)])
    r = max(math.dist(lo, hi) / 2, 0.01)
    d = dist or r * 3.2 / zoom
    oeil = c + d * np.array([-math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)])
    av = (c - oeil) / np.linalg.norm(c - oeil)
    dr = np.cross(av, [0, 0, 1]); dr /= np.linalg.norm(dr)
    ha = np.cross(dr, av)
    f = min(large, hauteur) * (d / r) * 0.47 if dist is None else large * 0.9
    img = np.zeros((hauteur, large, 3)) + np.array(fond)
    zb = np.full((hauteur, large), np.inf)
    lum = np.array([-0.35, 0.75, 0.56]); lum /= np.linalg.norm(lum)
    for mat, pts, n, _ in forme.faces:
        P = np.array(pts) - oeil
        if np.dot(P[0], n) >= 0:
            continue
        z = P @ av
        if z.min() < 0.05:
            continue
        X = large / 2 + f * (P @ dr) / z
        Y = hauteur / 2 - f * (P @ ha) / z
        prof = min(1.0, 0.45 + 0.55 * (1 if pts[0][1] > -0.02 else max(0, 1 + pts[-1][1] * 0.9)))
        clair = (0.45 + 0.75 * max(0, float(np.dot(n, lum)))) * (prof if r < 1.5 else 1) * 1.35
        uv = None if mat in LUMINEUX else np.array(textures.uv_face(mat, pts, n)) * textures.COTE
        for i in range(1, len(pts) - 1):
            x, y, w = X[[0, i, i + 1]], Y[[0, i, i + 1]], 1 / z[[0, i, i + 1]]
            x0, x1 = max(0, int(x.min())), min(large - 1, int(x.max()) + 1)
            y0, y1 = max(0, int(y.min())), min(hauteur - 1, int(y.max()) + 1)
            aire = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
            if x1 < x0 or y1 < y0 or abs(aire) < 1e-9:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
            b1 = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / aire
            b2 = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / aire
            b0 = 1 - b1 - b2
            zz = 1 / np.maximum(b0 * w[0] + b1 * w[1] + b2 * w[2], 1e-9)
            ok = (b0 >= -1e-4) & (b1 >= -1e-4) & (b2 >= -1e-4) & (zz < zb[y0:y1 + 1, x0:x1 + 1])
            zb[y0:y1 + 1, x0:x1 + 1][ok] = zz[ok]
            if uv is None:
                coul = np.array(LUMINEUX[mat])
            else:
                q = uv[[0, i, i + 1]]
                tu, tv = ((b0 * w[0] * q[0, k] + b1 * w[1] * q[1, k] + b2 * w[2] * q[2, k]) * zz for k in (0, 1))
                coul = planche_couleur()[np.clip(tv[ok], 0, textures.COTE - 1).astype(int), np.clip(tu[ok], 0, textures.COTE - 1).astype(int)] * clair
            img[y0:y1 + 1, x0:x1 + 1][ok] = coul
    Image.fromarray(np.clip(img, 0, 255).astype('uint8')).save(chemin)


def sans_accents(mot):
    """La police fournie avec Pillow n'a pas les accents."""
    return unicodedata.normalize('NFD', mot).encode('ascii', 'ignore').decode()


def planche(formes, chemin, colonnes=4, taille=420, **k):
    import os
    import tempfile
    from PIL import ImageDraw, ImageFont
    lignes = math.ceil(len(formes) / colonnes)
    tout_ = Image.new('RGB', (colonnes * taille, lignes * taille), (150, 160, 172))
    with tempfile.TemporaryDirectory() as t:
        for i, (nom, f) in enumerate(formes):
            p = os.path.join(t, f'{i}.png')
            rendre(f, p, large=taille, hauteur=taille, **k)
            im = Image.open(p)
            ImageDraw.Draw(im).text((8, 6), sans_accents(nom), fill=(0, 0, 0), font=ImageFont.load_default(18))
            tout_.paste(im, (i % colonnes * taille, i // colonnes * taille))
    tout_.save(chemin)


def catalogue():
    """Tous les caissons du projet : {nom: fonction}."""
    import caissons
    import ksam
    return caissons.CATALOGUE | ksam.CATALOGUE


def murs_du_projet():
    """{nom du fichier: (forme, réglages de la vue)}"""
    import deco
    import ksam
    import murs
    import regie
    nuit = (13, 14, 22)
    vue = {'large': 2600, 'hauteur': 1800, 'fond': nuit}
    ksam_complet = ksam.mur().ajoute(deco.mapping('contours')).ajoute(deco.mapping('logo'))
    return {'mur_ksam': (ksam_complet, vue | {'angle': 12, 'haut': 4}),
            'mur_mt': (murs.principal(), vue | {'angle': 16, 'haut': 4}),
            'mur_neant': (murs.neant()[0], vue | {'angle': 16, 'haut': 4}),
            'mur_fonk': (murs.fonk()[0], vue | {'angle': 16, 'haut': 4}),
            'mur_gamma': (murs.gamma()[0], vue | {'angle': 16, 'haut': 4}),
            'mur_rouge': (murs.rouge()[0], vue | {'angle': 16, 'haut': 4}),
            'regie': (regie.table(), vue | {'angle': 200, 'haut': 22, 'fond': (150, 160, 172)})}


def rogner(chemin, fond, marge=40):
    """Enlève le vide autour du dessin."""
    im = Image.open(chemin)
    x0, y0, x1, y1 = ImageChops.difference(im, Image.new('RGB', im.size, fond)).getbbox() or (0, 0, *im.size)
    im.crop((max(0, x0 - marge), max(0, y0 - marge), min(im.width, x1 + marge), min(im.height, y1 + marge))).save(chemin)


def tout(dossier, seulement=None):
    """Écrit les images du projet dans `dossier`. `seulement` : le nom d'un caisson ou d'un mur."""
    import os
    os.makedirs(dossier, exist_ok=True)
    caissons_, murs_ = catalogue(), murs_du_projet()
    if seulement in caissons_:
        f = caissons_[seulement]()
        lo, hi = f.boites()
        chemin = os.path.join(dossier, 'caisson.png')
        rendre(f, chemin, angle=28)
        print(f'{seulement} : {hi[0] - lo[0]:.3f} x {hi[2] - lo[2]:.3f} x {hi[1] - lo[1]:.3f} m (large, haut, profond), {f.triangles()} triangles')
        print(chemin)
        return
    if seulement and seulement not in murs_:
        raise SystemExit(f'« {seulement} » inconnu. Caissons : {", ".join(caissons_)}. Murs : {", ".join(murs_)}.')
    if not seulement:
        chemin = os.path.join(dossier, 'caissons.png')
        planche([(n, c()) for n, c in caissons_.items()], chemin, colonnes=5, taille=360, angle=28)
        print(chemin)
    for nom, (forme, vue) in murs_.items():
        if seulement in (None, nom):
            chemin = os.path.join(dossier, nom + '.png')
            rendre(forme, chemin, **vue)
            rogner(chemin, vue['fond'])
            print(chemin)
