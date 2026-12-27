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

## Le plus simple

1. **Copie une sauvegarde de ta partie.** Le mod n'y touche pas, mais c'est une bonne habitude avec n'importe quel mod.
2. Télécharge le projet : bouton vert « Code », puis « Download ZIP ». Décompresse-le là où il restera.
3. Ferme le jeu. Double-clique sur `installer.bat` sous Windows ; sous Linux, lance `./installer.sh`.
4. Réponds aux questions : le dossier de VISE, celui du jeu, et openrage-cli. Tu peux glisser les dossiers dans la fenêtre.

Il prépare Python à côté du projet, fabrique les modèles 3D et copie le mod. Relance-le quand tu veux, par exemple après une mise à jour : il ne redemande que ce qui manque.

La suite de cette page fait la même chose étape par étape.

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

`python teuf.py` sans rien derrière pose les questions et enchaîne les étapes 3, 5, 6 et 8.

**Les modèles 3D ne se chargent qu'au lancement du jeu.** Sans eux, F5 pose quand même un petit mur fait avec les enceintes de GTA.

## Enlever le mod

`python teuf.py retirer`. Le jeu n'ayant pas été modifié, il ne reste rien.

## Dans le jeu

**Suppr**, ou **LB + croix droite** à la manette, ouvre le menu. Commence par « Histoire : ta première teuf », ou pose directement un mur. Dans « Réglages » : les flashs, la force des lumières, le volume, le nombre de personnes, les vibrations et la langue.

## Si ça coince

| Ce que tu vois | Ce qu'il faut regarder |
| :--- | :--- |
| F5 ne fait rien | le journal `vise.log` doit dire `teuf: prêt` |
| Le menu ne s'ouvre pas à la manette | tiens LB, puis appuie sur la croix à droite. Un autre mod peut avoir pris ce raccourci : il se change en haut de `mod/lib/teuf_touches.luau` |
| « Trop en pente » ou « la route » | cherche plus plat, ou plus loin de la route ; **Début** t'emmène sur un terrain qui marche |
| Un petit mur au lieu du grand | les modèles ne sont pas chargés : relance le jeu |
| Les lumières sont en avance ou en retard | `SOUND.lead`, en haut de `mod/teuf.luau`, en millisecondes |
| Le jeu rame | menu, « Réglages », « Monde : peu » ; et commence par le mur Ksam, le teknival est bien plus lourd |

Pour une *issue*, joins les lignes du journal qui contiennent `teuf`. Relis-les avant : elles peuvent contenir le nom de tes dossiers.
