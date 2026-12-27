"""Ce qui ne doit jamais arriver en ligne : musique, fichiers du jeu, dossiers personnels."""
import re
import subprocess
from pathlib import Path

import pytest

RACINE = Path(__file__).resolve().parent.parent
SONS = {'.wav', '.mp3', '.flac', '.ogg', '.opus', '.m4a', '.aac', '.aif', '.aiff', '.wma'}
JEU = {'.rpf', '.zdr', '.ztyp', '.dgtex', '.ttpf', '.dr', '.typ', '.exe', '.dll', '.asi'}
PERSO = re.compile(r'/home/(?!\.)\w+|/Users/\w+|C:\\Users\\\w+|/mnt/\w+')
TROP_GROS = 2_000_000


@pytest.fixture(scope='module')
def suivis():
    r = subprocess.run(['git', 'ls-files', '-z'], cwd=RACINE, capture_output=True)
    if r.returncode != 0:
        pytest.skip('pas un dépôt git')
    return [RACINE / n for n in r.stdout.decode('utf-8').split('\0') if n and (RACINE / n).exists()]


def test_ni_musique_ni_fichier_du_jeu(suivis):
    assert [f.name for f in suivis if f.suffix.lower() in SONS | JEU] == []
    assert not any(f.name in ('teuf_morceaux.luau', 'reglages.json', 'liste.txt') for f in suivis)


def test_rien_de_trop_gros(suivis):
    assert [f.name for f in suivis if f.stat().st_size > TROP_GROS] == []


def test_aucun_dossier_personnel(suivis):
    textes = [f for f in suivis if f.suffix not in ('.png', '.jpg') and f != Path(__file__).resolve()]
    assert [(f.name, m.group()) for f in textes for m in [PERSO.search(f.read_text(encoding='utf-8'))] if m] == []


def test_les_caissons_personnels_restent_sur_la_machine(suivis):
    assert [str(f) for f in suivis if f.relative_to(RACINE).parts[0] == 'perso'] == []
    ignore = subprocess.run(['git', 'check-ignore', '-q', 'perso/caissons_perso.py'], cwd=RACINE)
    assert ignore.returncode == 0
