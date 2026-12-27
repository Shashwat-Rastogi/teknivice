"""Rend importables l'outil de VISE (copié ici, licence MIT) et les réglages de la machine, et trouve les caissons personnels."""
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
for dossier in (os.path.join(ICI, 'vise'), os.path.join(os.path.dirname(ICI), 'outils')):
    if dossier not in sys.path:
        sys.path.insert(0, dossier)

import reglages  # noqa: E402

DONNEURS = str(reglages.donneurs())


def caisson(role, fonction, taille):
    """Le caisson à poser dans un mur : celui du projet, ou le tien s'il est dans perso/caissons_perso.py.

    Ce fichier reste sur ta machine (git ignore perso/) : c'est la place d'un caisson dont le plan est privé.
    Il définit CAISSONS = {rôle: (fonction, (large, haut, profond))} ; rôles : « kick », « basse », « tete ».
    TEKNIVICE_PUBLIC=1 l'ignore, pour dessiner les images du dépôt.
    """
    perso = os.path.join(os.path.dirname(ICI), 'perso')
    if os.environ.get('TEKNIVICE_PUBLIC') or not os.path.exists(os.path.join(perso, 'caissons_perso.py')):
        return fonction, taille
    if perso not in sys.path:
        sys.path.append(perso)
    import caissons_perso
    return caissons_perso.CAISSONS.get(role, (fonction, taille))
