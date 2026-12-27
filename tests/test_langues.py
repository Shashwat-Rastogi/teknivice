"""Chaque phrase montrée au joueur a sa traduction, avec les mêmes %d, %s et {menu}, et aucune traduction ne traîne pour rien."""
import re
from pathlib import Path

import pytest

MOD = Path(__file__).resolve().parent.parent / 'mod'
CHAINE = r'"((?:[^"\\]|\\.)*)"'
LANGUES = sorted((MOD / 'lib').glob('teuf_langue_*.luau'))
# les champs qui portent un texte pour le joueur, dans les tableaux de données
CHAMPS = {
    'teuf_deroule.luau': 'nom|message|alerte|choix|regle|rate', 'teuf_partie.luau': 'nom',
    'teuf_reglages.luau': 'nom', 'teuf_histoire.luau': 'texte',
}
# ce qui ne se traduit pas : noms propres, et la ligne qui change de langue
TELS_QUELS = {'Ksam Ostranyt', 'Infoline', 'Teknivice', 'Langue : français', 'Language: English', 'Lingua: italiano', 'Idioma: español', 'Sprache: Deutsch', 'Taal: Nederlands', 'Língua: português', 'Język: polski', 'Jazyk: čeština', '%s, %.1f h'}


def _phrases() -> set[str]:
    out = set()
    for f in [MOD / 'teuf.luau', *(MOD / 'lib').glob('teuf_*.luau')]:
        if f in LANGUES or f.name in ('teuf_morceaux.luau', 'teuf_modeles.luau'):
            continue
        code = f.read_text(encoding='utf-8')
        out |= set(re.findall(r'\bT\(' + CHAINE, code))
        # tous les textes des lignes qui parlent au joueur, même derrière un « if »
        for ligne in code.splitlines():
            if re.search(r'\b(say|montrer|action|ecrire|fail|laisser|guard_player_death|dire)\(|^local (MANQUE|CADEAU|TITRES)|\breturn (if .* else )?"', ligne):
                out |= set(re.findall(CHAINE, ligne))
        for bloc in re.findall(r'local MESSAGES = \{(.*?)\n\}', code, re.S):
            out |= set(re.findall(CHAINE, bloc))
        if f.name in CHAMPS:
            out |= set(re.findall(r'\b(?:' + CHAMPS[f.name] + r') = ' + CHAINE, code))
    # une phrase a une majuscule ou une espace ; le reste, ce sont des noms de code
    return {p for p in out if re.search(r'[A-ZÀ-Ý%]|\s', p) and '::' not in p and '->' not in p and not p.startswith('teuf')} - TELS_QUELS


def _traductions(f: Path) -> dict[str, str]:
    return dict(re.findall(r'^\s*\[' + CHAINE + r'\] = ' + CHAINE + ',$', f.read_text(encoding='utf-8'), re.M))


@pytest.mark.parametrize('langue', LANGUES, ids=lambda f: f.stem)
def test_tout_est_traduit(langue):
    phrases, traduites = _phrases(), _traductions(langue)
    assert len(phrases) > 80
    assert sorted(phrases - set(traduites)) == []
    assert sorted(set(traduites) - phrases) == []


@pytest.mark.parametrize('langue', LANGUES, ids=lambda f: f.stem)
def test_memes_nombres_au_meme_endroit(langue):
    motif = re.compile(r'%[+\d.]*[dsf%]|\{\w+\}')
    faux = {fr: autre for fr, autre in _traductions(langue).items() if motif.findall(fr) != motif.findall(autre)}
    assert faux == {}
