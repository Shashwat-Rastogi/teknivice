"""Les caissons, les murs et la déco se construisent, sont posés au sol et regardent du bon côté."""
import re
from pathlib import Path

import pytest

import apercu
import deco
import enseignes
import fabriquer
import structures
import textures

RACINE = Path(__file__).resolve().parent.parent
TETE = 1.70          # le mapping reste au-dessus des têtes
CAISSONS = apercu.catalogue()


@pytest.fixture(scope='module')
def tout():
    return fabriquer.catalogue()


@pytest.mark.parametrize('nom', CAISSONS)
def test_un_caisson_est_pose_au_sol_facade_vers_le_public(nom):
    lo, hi = CAISSONS[nom]().boites()
    assert abs(lo[2]) < 0.01, 'il doit être posé sur z = 0'
    assert abs(lo[0] + hi[0]) < 0.10, 'il doit être centré en x'
    assert hi[1] < 0.10, 'la façade est à y = 0, le reste part vers les y négatifs'
    assert all(0.2 < b - a < 2.5 for a, b in zip(lo, hi)), 'dimensions en mètres'


@pytest.mark.parametrize('nom', CAISSONS)
def test_un_caisson_reste_leger_et_ses_matieres_existent(nom):
    f = CAISSONS[nom]()
    assert f.triangles() <= 1500
    assert {m for m, *_ in f.faces} <= set(textures.ORDRE) | set(textures.ALIAS)


@pytest.mark.parametrize('motif', deco.PAR_PAIRES)
def test_le_mapping_reste_au_dessus_des_tetes(motif):
    assert deco.mapping(motif).boites()[0][2] > TETE


def test_tous_les_modeles_tiennent_dans_les_limites_du_jeu(tout):
    liste, _, _ = tout
    noms = [x[0] for x in liste]
    assert len(noms) == len(set(noms))
    for nom, _, forme, *_ in liste:
        assert sum(len(pts) for _, pts, _, _ in forme.faces) <= fabriquer.MAX_SOMMETS, nom


def test_la_liste_du_mod_suit_les_modeles(tout):
    liste, accroches, tailles = tout
    attendu = fabriquer.luau([x[0] for x in liste], accroches, tailles)
    actuel = (RACINE / 'mod' / 'lib' / 'teuf_modeles.luau').read_text(encoding='utf-8')
    assert actuel == attendu, 'lance « python teuf.py modeles », ou demande à quelqu\'un qui a le jeu'


def test_la_doc_cite_tous_les_caissons():
    doc = (RACINE / 'docs' / 'caissons.md').read_text(encoding='utf-8')
    cites = set(re.findall(r'^\| ([^|]+?) \|', doc, re.M))
    assert set(CAISSONS) <= cites


@pytest.mark.parametrize('nom', enseignes.ENSEIGNES)
def test_une_enseigne_tient_entre_le_mur_et_l_anneau(nom):
    lo, hi = enseignes.ENSEIGNES[nom]().boites()
    assert lo[2] > -0.05, 'elle est posée sur le mur'
    assert 5.14 + hi[2] < structures.ANNEAU_Z - structures.ANNEAU_R + 0.40, 'elle ne monte pas dans l\'anneau'
    assert abs(lo[0] + hi[0]) < 0.15 and hi[0] < 6, 'elle est centrée et moins large que le mur'
