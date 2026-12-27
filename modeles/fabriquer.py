"""Fabrique tous les modèles du mod et les écrit au format du jeu.

    python teuf.py modeles

Chaque modèle garde les matières d'un modèle du jeu (le donneur), sorti de son propre jeu par le joueur (teuf.py donneurs).
Écrit aussi modeles.luau : les noms, tailles et points d'accroche que le mod lit.
"""
import math
import os
import struct
import sys

import chemins
import drawable_write as dw
import map_types
import rsc8
import zdr
from rhash import mm3_64

import deco
import enseignes
import ksam
import lumieres
import murs
import regie
import structures
import textures

VERSION = 'f'            # à changer pour que le jeu en route prenne une nouvelle version (il garde un modèle déjà lu)
PREFIXE = 'teuf_'
PUISSANCE, TEINTE = 0x5EEBED48, 0x7AB0FD74          # réglages de la matière lumineuse
EMISSIVE_TEX, BUMP_TEX, TINT_TEX = 0x8E0D63EE, 0x1E77BF4C, 0x2C8D7182
MAX_SOMMETS = 65000

DONNEURS = {  # fichier, taille système, taille graphique, fiche, nom du modèle
    'mat': ('camera.dr', 0x5DAB, 0x11D71, 'electronics.typ', 0x000B0000, 'prop_am_camera_action_01a'),
    'plein': ('ufo.dr', 0xF5B, 0x14E31, 'lumieres.typ', 0x00070000, 'le_b_sphere_ufo_mid_light'),
    'voile': ('soleil.dr', 0x692B, 0x2C3E01, 'lumieres.typ', 0x00070000, 'le_b_ufo_abduction_sun_01')}


def lire(nom):
    with open(os.path.join(chemins.DONNEURS, nom), 'rb') as f:
        return f.read()


def ressource(zdr_octets):
    _, _, sys_flags, _ = struct.unpack_from('<4I', zdr_octets, 0)
    return zdr.Resource(zdr_octets[rsc8.HEADER_SIZE:], sys_flags & rsc8.SYSTEM_SIZE_MASK)


def pointer(r, shader, images):
    """Branche les textures `images` = {emplacement: (clé, empreinte)} sur une matière."""
    fiches = dw.texture_records(r, shader)
    for nom, (cle, empreinte) in images.items():
        ou = fiches.get(nom)
        if ou is None or zdr.u32(r.sys, ou - 16) != 6:
            raise SystemExit(f'emplacement de texture {nom:08X} introuvable')
        struct.pack_into('<Q', r.sys, ou + 8, cle)
        struct.pack_into('<I', r.sys, ou - 8, empreinte)


def habiller(octets, images):
    """Nos matières sur le corps du modèle ; la palette de teinte du donneur grisait tout, elle devient blanche."""
    r = ressource(octets)
    pointer(r, r.sp(r.sp(zdr.Drawable(r).group + 16)), {
        dw.DIFFUSE_TEX: images['couleur'], dw.SPECULAR_TEX: images['matiere'], BUMP_TEX: images['relief'], TINT_TEX: images['uni_blanc']})
    return bytes(octets[:rsc8.HEADER_SIZE]) + bytes(r.sys) + bytes(r.gfx)


def regler_lumiere(octets, puissance, teinte, images):
    """Couleur et puissance de la lumière ; en noir, la surface elle-même ne renvoie rien (sinon le faisceau est blanc le jour)."""
    r = ressource(octets)
    dr = zdr.Drawable(r)
    liste = r.sp(dr.group + 16)
    faits = 0
    for i in range(dr.shader_count):
        s = r.sp(liste + i * 8)
        info, valeurs = r.sp(s + 32), r.sp(r.sp(s + 8))
        for k in range(r.sys[info + 4]):
            nom, w = zdr.u32(r.sys, info + 8 + k * 8), zdr.u32(r.sys, info + 12 + k * 8)
            ou = valeurs + ((w >> 5) & 0xFFF) // 8
            if nom == PUISSANCE:
                struct.pack_into('<f', r.sys, ou, puissance)
                faits += 1
            elif nom == TEINTE:
                struct.pack_into('<3f', r.sys, ou, *teinte)
                faits += 1
        pointer(r, s, {dw.DIFFUSE_TEX: images['uni_noir'], EMISSIVE_TEX: images['uni_blanc']})
    if faits != 2 * dr.shader_count:
        raise SystemExit(f'réglages lumineux introuvables ({faits} sur {2 * dr.shader_count})')
    return bytes(octets[:rsc8.HEADER_SIZE]) + bytes(r.sys) + bytes(r.gfx)


def fiche(genre, nom, lo, hi, portee):
    """Le fichier qui déclare le modèle : son encombrement et jusqu'où on le voit."""
    _, _, _, typ, drapeaux, donneur = DONNEURS[genre]
    m = map_types.Meta(map_types.make(lire(typ), donneur, nom))
    _, ptrs = map_types._archetypes(m)
    a = m.where(ptrs[0])

    def champ(n):
        return a + m.field('CBaseArchetypeDef', n)
    centre = [(p + q) / 2 for p, q in zip(lo, hi)]
    struct.pack_into('<f', m.s, champ('lodDist'), portee)
    struct.pack_into('<3f', m.s, champ('bbMin'), *lo)
    struct.pack_into('<3f', m.s, champ('bbMax'), *hi)
    struct.pack_into('<3f', m.s, champ('bsCentre'), *centre)
    struct.pack_into('<f', m.s, champ('bsRadius'), math.dist(lo, hi) / 2)
    struct.pack_into('<HH', m.s, champ('extensions') + 8, 0, 0)   # pas les effets du donneur
    return map_types.resource(bytes(m.s), drapeaux, 3)


def modele(genre, forme, images, puissance=None, teinte=None):
    f, s, g, *_ = DONNEURS[genre]
    donneur = lire(f)
    if genre == 'mat':
        inconnues = {m for m, *_ in forme.faces} - set(textures.ORDRE) - set(textures.ALIAS)
        if inconnues:
            raise SystemExit(f'matières sans couleur : {inconnues}')
        mesh = forme.mesh(textures.uv_face)
    else:
        mesh = forme.mesh(lambda _, pts, n: [(0.5, 0.5)] * len(pts))
    if len(mesh.pos) > MAX_SOMMETS:
        raise SystemExit(f'{len(mesh.pos)} sommets : trop pour un seul modèle')
    octets = dw.transplant(donneur, s, g, [mesh], 0, [60.0, 120.0, 240.0, 9998.0])
    if genre == 'mat':
        octets = habiller(octets, images)
    else:
        octets = regler_lumiere(octets, puissance, teinte, images)
    return octets, mesh


def catalogue():
    """(nom, donneur, forme, puissance, teinte, portée)"""
    t = lumieres.TEINTES
    out = [('mur_mt', 'mat', murs.principal(), None, None, 400), ('portique', 'mat', structures.portique(), None, None, 400),
           ('griffe', 'mat', structures.griffe(), None, None, 400)]
    accroches = {'portique': structures.LYRES_PORTIQUE, 'griffe': [structures.GRIFFE_BOUT, structures.GRIFFE_MILIEU]}
    tailles = {'mur_mt': (12.26, 5.1)}
    for nom, m in (('mur_neant', murs.neant()), ('mur_fonk', murs.fonk()), ('mur_gamma', murs.gamma()), ('mur_rouge', murs.rouge())):
        tailles[nom] = m[1:]
        f, places = murs.avec_pont(m)
        accroches[nom] = places
        out.append((nom, 'mat', f, None, None, 400))
    faisceau, nappe, tunnel = lumieres.faisceau(), lumieres.eventail(), lumieres.tunnel()
    for c in lumieres.TEINTES_FAISCEAU:
        for k, p in enumerate(lumieres.FORCES['faisceau'], 1):
            out.append((f'faisceau_{c}_{k}', 'voile', faisceau, p, t[c], 400))
    for c in lumieres.TEINTES_LASER:
        for k, p in enumerate(lumieres.FORCES['laser'], 1):
            out.append((f'nappe_{c}_{k}', 'voile', nappe, p, t[c], 500))
            out.append((f'tunnel_{c}_{k}', 'voile', tunnel, p, t[c], 500))
    anneau, rayons = lumieres.anneau(), lumieres.rayons()
    for c in lumieres.TEINTES_LED:
        out.append((f'anneau_{c}', 'plein', anneau, 400.0, t[c], 500))
        out.append((f'rayons_{c}', 'plein', rayons, 400.0, t[c], 500))
    for nom, genre in (('mur_ksam', 'turbine4'), ('mur_ksam_double12', 'double12')):
        out.append((nom, 'mat', ksam.mur(genre), None, None, 400))
        accroches[nom], tailles[nom] = ksam.LYRES, ksam.TAILLE
    for motif in deco.PAR_PAIRES:
        for c in lumieres.TEINTES_MAPPING:
            out.append((f'map_{motif}_{c}', 'plein', deco.mapping(motif), deco.PUISSANCES[motif], t[c], 300))
    for c in lumieres.TEINTES_MAPPING:
        out.append((f'projection_{c}', 'voile', lumieres.projection(), 1.6, t[c], 200))
    for c in lumieres.TEINTES_LED:
        out.append((f'pars_ksam_{c}', 'plein', ksam.pars_allumes(), 90.0, t[c], 300))
    out += [('regie', 'mat', regie.table(), None, None, 200), ('projecteur', 'mat', regie.projecteur(), None, None, 200),
            ('enclos', 'mat', regie.enclos(), None, None, 200), ('regie_lueurs', 'plein', regie.lueurs(), 1.6, (0.35, 0.62, 1.0), 200)]
    accroches['projecteur'], accroches['lasers_ksam'], accroches['pars_ksam'] = [regie.OBJECTIF], ksam.LASERS, [p for p, _ in ksam.PARS[:4]]
    out.append(('strobes_ksam', 'plein', ksam.strobes(), 3000.0, t['blanc'], 400))
    out.append(('strobes', 'plein', lumieres.strobes(), 3000.0, t['blanc'], 500))
    out.append(('enseigne', 'plein', enseignes.enseigne(), 300.0, (0.1, 1.0, 0.85), 500))
    return out, accroches, tailles


def luau(noms, accroches, tailles):
    lignes = ['-- Écrit par modeles/fabriquer.py : ne pas modifier à la main.', 'return {', f'\tversion = "{VERSION}",', '\tnames = {']
    lignes += [f'\t\t{n} = "{PREFIXE}{n}_{VERSION}",' for n in noms]
    lignes += ['\t},', '\t-- tailles (large, haut) et têtes de lyres, dans le repère du modèle (+y devant)', '\tsizes = {']
    lignes += [f'\t\t{n} = {{ {w:.2f}, {h:.2f} }},' for n, (w, h) in tailles.items()]
    lignes += ['\t},', '\theads = {']
    for n, ps in accroches.items():
        lignes.append(f'\t\t{n} = {{ ' + ', '.join('{ %.3f, %.3f, %.3f }' % p for p in ps) + ' },')
    lignes += ['\t},', f'\tring = {{ 0, {structures.ANNEAU_Y:.2f}, {structures.ANNEAU_Z:.2f} }},',
               '\tbeam_tints = { ' + ', '.join(f'"{c}"' for c in lumieres.TEINTES_FAISCEAU) + ' },',
               '\tlaser_tints = { ' + ', '.join(f'"{c}"' for c in lumieres.TEINTES_LASER) + ' },',
               '\tmap_motifs = { ' + ', '.join(f'"{m}"' for m in deco.PAR_PAIRES) + ' },',
               '\tlow = { ' + ', '.join(f'{m} = {deco.mapping(m).boites()[0][2]:.2f}' for m in deco.PAR_PAIRES) + ' }, -- le point le plus bas de chaque motif',
               '\tmap_tints = { ' + ', '.join(f'"{c}"' for c in lumieres.TEINTES_MAPPING) + ' },',
               '\tled_tints = { ' + ', '.join(f'"{c}"' for c in lumieres.TEINTES_LED) + ' },', '\trgb = {']
    lignes += ['\t\t%s = { %d, %d, %d },' % ((c,) + tuple(round(255 * x) for x in v)) for c, v in lumieres.TEINTES.items()]
    return '\n'.join(lignes + ['\t},', '}', ''])


def fabriquer(dossier):
    sortie = os.path.join(dossier, 'addon')
    os.makedirs(sortie, exist_ok=True)
    for vieux in os.listdir(sortie):
        if vieux.startswith(PREFIXE):
            os.remove(os.path.join(sortie, vieux))
    images = textures.ecrire(os.path.join(dossier, 'textures'), VERSION)
    liste, accroches, tailles = catalogue()
    total = 0
    for nom, genre, forme, puissance, teinte, portee in liste:
        entier = f'{PREFIXE}{nom}_{VERSION}'
        octets, mesh = modele(genre, forme, images, puissance, teinte)
        lo, hi = mesh.bounds()
        f = fiche(genre, entier, lo, hi, portee)
        for ext, contenu in (('.zdr', octets), ('.ztyp', f)):
            with open(os.path.join(sortie, entier + ext), 'wb') as h:
                h.write(contenu)
        total += len(octets) + len(f)
        print(f'{entier:28} {len(mesh.tris):6} triangles {len(octets) // 1024:6} Ko   0x{mm3_64(entier):016X}')
    with open(os.path.join(dossier, 'teuf_modeles.luau'), 'w', encoding='utf-8') as h:
        h.write(luau([x[0] for x in liste], accroches, tailles))
    print(f'{len(liste)} modèles, {total / 1e6:.0f} Mo')


if __name__ == '__main__':
    fabriquer(sys.argv[1])
