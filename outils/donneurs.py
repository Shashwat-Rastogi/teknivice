"""Sort de ton propre jeu les cinq fichiers dont nos modèles 3D empruntent les matières.

Le jeu est lu, jamais modifié. Ces fichiers appartiennent à Rockstar : ils restent sur ta machine, jamais dans git.
Il faut openrage-cli (https://github.com/openragee/openrage, licence MIT).
"""
import os
import subprocess
import tempfile
from pathlib import Path

import reglages

PROPS = 'levels/americas/props/'
EXE = 'game_scarlett_master.exe'
FICHIERS = {  # nom chez nous : (dossier dans levels.rpf, entrée ou None pour tout le dossier, taille en octets)
    'camera.dr': ('electronics/am_electronics', 'hash_450f449e3d93f610', 97040),
    'ufo.dr': ('lighting/am_lights_emitters', 'hash_fe44f8b7cb1257ec', 89472),
    'soleil.dr': ('lighting/am_lights_emitters', 'hash_89cdb03cf0dc44f5', 2926368),
    'electronics.typ': ('electronics/am_electronics_metadata', None, 720896),
    'lumieres.typ': ('lighting/am_lights_emitters_metadata', None, 458752),
}


def lancer(commande: list[str], jeu: Path) -> None:
    env = os.environ | {'OPENRAGE_GTA6_EXE': str(jeu / EXE)}
    r = subprocess.run(commande, capture_output=True, text=True, encoding='utf-8', errors='replace', env=env)
    if r.returncode != 0:
        raise SystemExit(f'openrage-cli a échoué :\n{(r.stderr or r.stdout).strip()[-1500:]}')


def extraire() -> None:
    outil = str(reglages.exiger('openrage'))
    jeu = reglages.exiger('jeu', 'levels.rpf')
    sortie = reglages.donneurs()
    sortie.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        cles = Path(tmp) / 'cles.bin'
        lancer([outil, 'keys', 'gta6', '--exe', str(jeu / EXE), '--out', str(cles)], jeu)
        for nom, (dossier, entree, taille) in FICHIERS.items():
            ici = Path(tmp) / nom
            ici.mkdir()
            lancer([outil, 'rpf9', 'extract', str(jeu / 'levels.rpf'), str(ici), PROPS + dossier]
                   + (['--entry', entree] if entree else []) + ['--keys', str(cles)], jeu)
            trouves = [p for p in ici.rglob('*') if p.is_file() and p.stat().st_size > 0]
            if len(trouves) != 1:
                raise SystemExit(f'{nom} : {len(trouves)} fichiers trouvés au lieu d\'un. Version du jeu différente ?')
            octets = trouves[0].read_bytes()
            if len(octets) != taille:
                print(f'attention, {nom} fait {len(octets)} octets au lieu de {taille} : version du jeu différente ?')
            (sortie / nom).write_bytes(octets)
            print(f'{nom:16} {len(octets) // 1024:5} Ko')
    print(f'donneurs rangés dans {sortie}')


if __name__ == '__main__':
    extraire()
