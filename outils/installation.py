"""Copie le mod dans VISE, ou l'enlève. Le script est rechargé en direct ; les modèles 3D demandent de relancer le jeu."""
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

import reglages

MOD = reglages.RACINE / 'mod'


def tester(options: list[str] = ()) -> int:
    """Lance les tests du mod sur une copie (sans la musique, trop lourde). Rend le code de sortie."""
    banc = reglages.exiger('banc')
    with tempfile.TemporaryDirectory() as tmp:
        copie = Path(tmp) / 'mod'
        shutil.copytree(MOD, copie, ignore=shutil.ignore_patterns('*.wav'))
        return subprocess.run([str(banc), '--seconds', '300', str(copie), *options]).returncode


def _lieux() -> tuple[Path, Path, Path]:
    vise = reglages.exiger('vise', 'scripts/lib')
    return vise / 'scripts', vise / 'mods' / 'stream' / 'addon' / 'teuf', vise / 'mods' / 'textures' / 'teuf'


def _vider(dossier: Path, motif: str) -> None:
    for f in dossier.glob(motif) if dossier.is_dir() else []:
        f.unlink()


def _copier_script(source: Path, sortie: Path) -> None:
    """D'un coup : VISE recharge dès que le fichier change, il ne doit pas en lire une moitié."""
    tmp = sortie.with_suffix('.tmp')
    shutil.copyfile(source, tmp)
    os.replace(tmp, sortie)


def retirer() -> None:
    scripts, poses, textures = _lieux()
    (scripts / 'teuf.luau').unlink(missing_ok=True)
    _vider(scripts / 'lib', 'teuf_*.luau')
    for d in (scripts / 'teuf', poses, textures):
        shutil.rmtree(d, ignore_errors=True)
    print('mod retiré')


def installer() -> None:
    scripts, poses, textures = _lieux()
    if reglages.lire()['banc']:
        if tester() != 0:
            raise SystemExit('des tests échouent, rien n\'est installé')
    else:
        print('tests sautés : pas de banc d\'essai réglé')
    sons = scripts / 'teuf'
    sons.mkdir(parents=True, exist_ok=True)
    voulus = {f.name: f for f in (MOD / 'teuf').glob('*.wav')}
    for f in sons.glob('*.wav'):
        if f.name not in voulus:
            f.unlink()
    for nom, f in voulus.items():
        la = sons / nom
        if not la.exists() or la.stat().st_size != f.stat().st_size or la.stat().st_mtime < f.stat().st_mtime:
            shutil.copy2(f, la)
    fabriques = reglages.modeles()
    for depuis, vers in ((fabriques / 'addon', poses), (fabriques / 'textures', textures)):
        if not depuis.is_dir():
            continue
        vers.mkdir(parents=True, exist_ok=True)
        _vider(vers, 'teuf_*')
        for f in depuis.glob('teuf_*'):
            shutil.copyfile(f, vers / f.name)
    libs = sorted((MOD / 'lib').glob('teuf_*.luau'))
    for f in (scripts / 'lib').glob('teuf_*.luau'):
        if f.name not in {x.name for x in libs}:
            f.unlink()
    for f in libs:
        _copier_script(f, scripts / 'lib' / f.name)
    _copier_script(MOD / 'teuf.luau', scripts / 'teuf.luau')      # en dernier : c'est lui qui recharge tout
    n = len(list(poses.glob('*.zdr'))) if poses.is_dir() else 0
    print(f'mod installé dans {scripts.parent} : {n} modèles 3D, {len(voulus)} morceaux')
    if not n:
        print('sans les modèles 3D, F5 pose le petit mur fait avec les enceintes du jeu')
    if not voulus:
        print('sans morceaux à toi, le mur passe la radio du jeu')
