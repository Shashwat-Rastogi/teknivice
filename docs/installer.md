# Installer

## Ce qu'il faut

| Quoi | Pour quoi faire |
| :--- | :--- |
| GTA VI, en solo | le jeu ; il n'est jamais modifié, seulement lu |
| [VISE](https://github.com/letilav0/VISE) 1.0.1 | fait tourner le mod dans le jeu |
| Python 3.11 ou plus récent | les commandes de ce projet |
| [openrage-cli](https://github.com/ragetools/openrage) 0.2.0 | pour fabriquer les modèles 3D |
| [ffmpeg](https://ffmpeg.org) | seulement si tu mets ta musique |

Installe et essaie d'abord VISE tout seul : sa touche Inser doit ouvrir son menu dans le jeu.

Essayé pour l'instant sur une seule machine, sous Linux (CachyOS), avec VISE 1.0.1. Si tu essaies ailleurs, surtout sous Windows, raconte comment ça s'est passé dans une *issue*.

## Pas à pas

1. **Copie une sauvegarde de ta partie.** Le mod n'y touche pas, mais c'est une bonne habitude avec n'importe quel mod.
2. Récupère le projet et ses deux bibliothèques :

   ```sh
   git clone https://github.com/mrfrenchbox/pose-ta-teuf.git
   cd pose-ta-teuf
   pip install -r requirements.txt
   ```

3. Copie `reglages.exemple.json` en `reglages.json` et écris dedans tes dossiers. Sous Windows, avec des `/`.

   | Réglage | Ce qu'on y met |
   | :--- | :--- |
   | `vise` | le dossier où VISE est installé : il contient `scripts/lib` |
   | `jeu` | le dossier `game` de GTA VI : il contient `levels.rpf` |
   | `openrage` | le programme `openrage-cli` |
   | `musique` | facultatif : un dossier de musique, pour `musique/liste.txt` |
   | `donnees` | facultatif : où ranger ce qui est fabriqué (sinon `construit/`) |
   | `banc` | facultatif : le programme `vise-mod-test`, pour développer |

4. `python teuf.py verifier` : une ligne par chose, `[ok]` si elle est là.
5. `python teuf.py donneurs`, une seule fois. Cinq petits fichiers sont lus dans ton jeu, nos modèles empruntent leur façon de réagir à la lumière.
6. `python teuf.py modeles` : quelques secondes, environ 80 Mo.
7. Si tu veux : `python teuf.py musique`, voir [musique.md](musique.md).
8. `python teuf.py installer`, puis lance le jeu.

**Les modèles 3D ne se chargent qu'au lancement du jeu.** Sans eux, F5 pose quand même un petit mur fait avec les enceintes de GTA.

## Enlever le mod

`python teuf.py retirer`. Le jeu n'ayant pas été modifié, il ne reste rien.

## Si ça coince

| Ce que tu vois | Ce qu'il faut regarder |
| :--- | :--- |
| F5 ne fait rien | le journal `vise.log` doit dire `teuf: prêt` |
| « Trop en pente » ou « la route » | cherche plus plat, ou plus loin de la route ; **Début** t'emmène sur un terrain qui marche |
| Un petit mur au lieu du grand | les modèles ne sont pas chargés : relance le jeu |
| Les lumières sont en avance ou en retard | `SOUND.lead`, en haut de `mod/teuf.luau`, en millisecondes |
| Le jeu rame | commence par le mur Ksam, le teknival est bien plus lourd |

Pour une *issue*, joins les lignes du journal qui contiennent `teuf`. Relis-les avant : elles peuvent contenir le nom de tes dossiers.
