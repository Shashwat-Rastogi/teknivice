# Teknivice

**Monte ton mur, règle le son, fais venir les gens.** Un mod solo et open source pour GTA VI, autour des free parties et des sound systems. Teknivice, c'est teknival + Vice City. Le but : un vrai mode histoire, où tu pars de rien et tu montes ton sound.

[English version](README.en.md) · [Installer](docs/installer.md) · [Mettre sa musique](docs/musique.md) · [Les caissons](docs/caissons.md) · [Le mode histoire](docs/histoire.md) · [Feuille de route](docs/feuille-de-route.md) · [Boîte à idées](docs/idees.md) · [Participer](CONTRIBUTING.md)

![Une teuf dans une clairière, la nuit : le mur, la déco mappée, la régie face au mur](docs/images/jeu_ouverture.jpg)

> **Inspiré par [Pose ton son](https://posetonson.com)**, le jeu de free party gratuit dans le navigateur. Sans lui, ce mod n'existerait pas : [va y jouer](#merci-à-pose-ton-son).

> **C'est un début.** Le mode libre et les murs tournent en jeu. Le premier chapitre de l'histoire et le mode partie sont codés et testés hors du jeu, pas encore joués. L'état exact est [plus bas](#où-on-en-est).

## Ce que fait le mod

- **Des vrais murs de son** : 15 modèles de caissons, inspirés du vrai matos ou inventés, empilés en 6 murs.
- **Une teuf qui se déroule** : calage, ouverture, ça monte, plein feu, petit matin. Lumières, fumée, volume, public et heure du jeu suivent.
- **Un DJ** qui choisit selon le moment, enchaîne au kick et ne repasse pas les mêmes morceaux.
- **Une régie façade** face au mur : le DJ, la personne aux lumières, le vidéoprojecteur.
- **Lumières et mapping calés sur les kicks** : lyres, lasers, PAR, stroboscopes, et la vidéo sur la déco en haut du mur.
- **Ta musique**, ou la radio du jeu si tu n'en mets pas.
- **Un premier chapitre d'histoire** : l'infoline appelle, tu trouves la teuf de Ksam Ostranyt, tu donnes quatre coups de main et tu repars avec deux vieux caissons.
- **Un mode partie** : la caisse du sound en dollars, le respect qu'on gagne en faisant les choses bien, des voisins, la police, et un mur qui grandit.

![Les 15 caissons du projet](docs/images/caissons.png)

## Démarrage rapide

Il te faut GTA VI, [VISE](https://github.com/letilav0/VISE) déjà installé, et Python 3.11 ou plus récent.

```sh
git clone https://github.com/mrfrenchbox/teknivice.git
cd teknivice
pip install -r requirements.txt
python teuf.py            # demande où sont le jeu et VISE, fabrique les murs, installe
```

Sans ligne de commande : télécharge le projet (bouton vert « Code », puis « Download ZIP »), décompresse-le et double-clique sur `installer.bat` sous Windows, ou lance `installer.sh` sous Linux.

Relance le jeu, va sur un terrain plat, appuie sur **F5**. Le pas à pas est dans [docs/installer.md](docs/installer.md).

## Les touches

| Clavier | Effet |
| :--- | :--- |
| **F5** | monte la teuf devant toi (refuse sur la route ou en pente ; le jour, la nuit tombe) |
| **Fin** | remballe tout, les gens repartent à pied |
| **Suppr** | le menu : l'histoire, une partie, le choix du mur, le son, les réglages |
| **Début** | écran noir, la teuf se monte sur un grand terrain et tu arrives à pied |

**À la manette : LB + croix droite** (L1 + croix droite) ouvre le même menu, et tout s'y trouve : poser, voyager, remballer, régler. Le reste passe par les boutons du jeu. Les messages affichent la bonne touche selon ce que tu as en main. La manette vibre quand il faut réagir, et donne le compte à rebours à la régie lumière ; ça se coupe dans les réglages.

À plus de 400 m, tout se range tout seul.

> **Attention, lumières clignotantes.** Le mod a des stroboscopes et des flashs rapides. Pour les couper : **Suppr**, « Réglages », « Flashs : non ». Plus rien ne clignote, ni les lyres, ni le mapping. Le réglage est gardé.

## Où on en est

| Quoi | État |
| :--- | :--- |
| Mode libre : mur de Ksam Ostranyt, teknival, DJ, régie, lumières, mapping, fumée | joué en jeu |
| Histoire, premier chapitre : la teuf de Ksam Ostranyt | codé et testé hors du jeu, à jouer |
| Mode partie : argent, public, police, soucis, achats | codé et testé hors du jeu, à jouer |
| Réglages : flashs, lumières, volume, monde, vibrations, neuf langues (français, anglais, italien, espagnol, allemand, néerlandais, portugais, polonais, tchèque ; sept traduites par une IA, à relire) | codés et testés hors du jeu |
| Manette | codée et testée hors du jeu, à essayer en jeu |
| Radio du jeu quand on n'a pas mis de musique | codée et testée hors du jeu, à écouter en jeu |
| Suite de l'histoire : camtar, transport, bar, équipe | [écrite sur le papier](docs/histoire.md), à coder |
| Windows | commandes prévues pour, **pas encore essayées** : développé sous Linux |

## Où on va

Tu reçois un message, tu trouves ta première teuf, chez Ksam Ostranyt, et tu en ressors avec une envie : poser la tienne. Ensuite, à toi de jouer.

- **Gagner ta vie** : dons, petits boulots, location de sono, livraisons, bar, réparations.
- **Poser partout** : clairière, hangar, plage, marais, camion-sono, défilé, soirée légale, et un jour le teknival.
- **Régler ta sono** à l'oreille, en trois boutons ou avec tout le rack.
- **Acheter ton camtar**, charger, livrer, tomber en panne au pire moment.
- **Monter une équipe** et te faire une place parmi les autres sounds.
- **Plus tard, peut-être, à plusieurs** : le mod est solo et local aujourd'hui, [le chemin est long mais il est écrit](docs/multi.md).

La première teuf est codée, le reste non. L'ordre des versions est dans la [feuille de route](docs/feuille-de-route.md), et tes idées sont attendues dans la [boîte à idées](docs/idees.md).

## Participer

Pas besoin de savoir coder. Les dimensions d'un caisson, des photos d'un mur, un morceau sous licence libre, une idée de galère de teuf, un retour après une soirée : tout sert. Voir [CONTRIBUTING.md](CONTRIBUTING.md).

Avec Python seul, sans le jeu, `python teuf.py apercu` dessine déjà tous les caissons et les murs.

## Ce que ce dépôt ne contient pas

- **Aucune musique.** Chacun met la sienne, elle reste sur sa machine.
- **Aucun fichier de GTA VI.** Les modèles 3D sont fabriqués chez toi, à partir de ton propre jeu. Ne partage pas les fichiers fabriqués : ils contiennent des morceaux du jeu.
- **Aucun moyen d'avoir le jeu**, et rien pour le jeu en ligne : c'est un mod solo.

## Merci à Pose ton son

L'idée vient de là. [**Pose ton son**](https://posetonson.com) est un jeu gratuit, dans le navigateur, sur ordi comme sur téléphone : tu choisis ton coin sur la vraie carte, tu achètes ton matos, tu charges le camion, tu montes et tu branches ton mur, puis le public arrive. Plus de 180 appareils de sono, des camions, la météo, les voisins, et une vraie documentation sur la free party.

C'est un énorme travail, fait par quelqu'un qui connaît le sujet, et c'est en y jouant qu'est venue l'envie de vivre la même chose dans GTA VI. **Si ce mod te plaît, commence par jouer à [Pose ton son](https://posetonson.com/jeu) et parles-en autour de toi.**

Les deux projets sont séparés : celui-ci n'est pas un produit officiel de Pose ton son, et n'en reprend ni le code, ni les modèles 3D, ni les images. La toute première version reprenait sa monnaie et quelques chiffres de sa documentation : ce n'est plus le cas, le mode partie a ses propres règles.

## Mentions

- **Ksam Ostranyt** est un vrai sound system : le premier mur du mod est le sien.
- **VISE** (letilav0) fait tourner le mod ; une partie de ses outils est copiée dans `modeles/vise/`, sous licence MIT.
- **OpenRAGE** lit les fichiers du jeu.
- Les noms de marques et de modèles d'enceintes servent à dire de quoi on s'est inspiré. Aucune de ces marques n'a participé au projet.
- Projet de fans, gratuit, sans lien avec Rockstar Games ni Take-Two Interactive.

Code sous licence [GPL-3.0](LICENSE) : tu peux t'en servir et le modifier, à condition de partager tes changements sous la même licence. Détail des licences : [docs/licences.md](docs/licences.md).
