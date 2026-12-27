#!/usr/bin/env python3
"""Pose ta teuf : une seule commande pour tout.

    python teuf.py              installe le mod en posant les questions une par une
    python teuf.py verifier     ce qui est réglé, ce qui manque
    python teuf.py musique      prépare ta musique (dossier musique/)
    python teuf.py donneurs     sort de ton jeu ce qu'il faut pour les modèles 3D (une seule fois)
    python teuf.py modeles      fabrique les murs, la déco, les lumières
    python teuf.py installer    copie le mod dans le jeu
    python teuf.py retirer      l'enlève
    python teuf.py tester       teste le mod sans le jeu
    python teuf.py apercu       dessine les caissons et les murs dans construit/apercus, sans le jeu
                                (apercu MT-130 : un seul, avec ses cotes)
"""
import argparse
import importlib.util
import shutil
import sys
from pathlib import Path

RACINE = Path(__file__).resolve().parent
sys.path[:0] = [str(RACINE / 'outils'), str(RACINE / 'modeles')]

import reglages  # noqa: E402


def verifier() -> None:
    lus = reglages.lire()

    def ligne(ok: bool, quoi: str, detail: str) -> None:
        print(f'[{"ok" if ok else "  "}] {quoi:24} {detail}')
    vise, jeu = lus['vise'], lus['jeu']
    ligne(bool(vise and (vise / 'scripts/lib').is_dir()), 'VISE', str(vise or reglages.CLES['vise']))
    ligne(bool(jeu and (jeu / 'levels.rpf').exists()), 'GTA VI', str(jeu or reglages.CLES['jeu']))
    ligne(bool(lus['openrage'] and lus['openrage'].exists()), 'openrage-cli', str(lus['openrage'] or 'pour fabriquer les modèles 3D'))
    ligne(bool(lus['banc'] and lus['banc'].exists()), 'banc d\'essai', str(lus['banc'] or 'facultatif, pour les développeurs'))
    ligne(bool(shutil.which('ffmpeg')), 'ffmpeg', 'pour préparer ta musique')
    for m in ('numpy', 'PIL'):
        ligne(importlib.util.find_spec(m) is not None, f'Python : {m}', 'pip install -r requirements.txt')
    modeles, sons = reglages.modeles() / 'addon', RACINE / 'mod' / 'teuf'
    ligne(modeles.is_dir(), 'modèles 3D fabriqués', str(modeles))
    ligne(any(sons.glob('*.wav')), 'morceaux préparés', f'{len(list(sons.glob("*.wav")))} ; sans morceaux, la radio du jeu')


def modeles() -> None:
    if not reglages.donneurs().is_dir():
        raise SystemExit('lance d\'abord « python teuf.py donneurs »')
    import fabriquer
    fabriquer.fabriquer(str(reglages.modeles()))
    shutil.copyfile(reglages.modeles() / 'teuf_modeles.luau', RACINE / 'mod' / 'lib' / 'teuf_modeles.luau')


def main() -> int:
    sys.stdout.reconfigure(encoding='utf-8')
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('commande', nargs='?', default='assistant', choices=['assistant', 'verifier', 'musique', 'donneurs', 'modeles', 'installer', 'retirer', 'tester', 'apercu'])
    a.add_argument('nom', nargs='?', help='avec apercu : le caisson ou le mur voulu')
    lu = a.parse_args()
    commande = lu.commande
    if commande == 'assistant':
        import assistant
        return assistant.lancer(modeles)
    if commande == 'verifier':
        verifier()
    elif commande == 'modeles':
        modeles()
    elif commande == 'apercu':
        import apercu
        apercu.tout(str(RACINE / 'construit' / 'apercus'), lu.nom)
    elif commande == 'musique':
        import musique
        musique.preparer()
    elif commande == 'donneurs':
        import donneurs
        donneurs.extraire()
    else:
        import installation
        return getattr(installation, commande)() or 0
    return 0


if __name__ == '__main__':
    sys.exit(main())
