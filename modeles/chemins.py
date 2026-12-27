"""Rend importables l'outil de VISE (copié ici, licence MIT) et les réglages de la machine."""
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
for dossier in (os.path.join(ICI, 'vise'), os.path.join(os.path.dirname(ICI), 'outils')):
    if dossier not in sys.path:
        sys.path.insert(0, dossier)

import reglages  # noqa: E402

DONNEURS = str(reglages.donneurs())
