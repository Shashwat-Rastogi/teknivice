# Comment c'est rangé

```
installer.bat .sh     l'installation en un double-clic
teuf.py               la commande unique ; seule, elle pose les questions. Sinon : verifier, musique, donneurs, modeles, installer, retirer, tester, apercu
mod/
  teuf.luau           le script chargé par VISE : touches, montage, nettoyage
  lib/teuf_*.luau     un module par sujet (tableau plus bas)
  tests/              tests du mod, lancés sans le jeu
modeles/              les modèles 3D, écrits en Python
  forme.py            les briques : boîte, pavillon, haut-parleur, tube, texte
  caissons.py         un caisson = une fonction, plus le catalogue
  murs.py ksam.py     les empilements
  deco.py regie.py    la déco et son mapping, la régie façade
  structures.py lumieres.py   ponts, lyres, faisceaux, lasers
  textures.py         les matières, dessinées par le code
  fabriquer.py        assemble tout au format du jeu
  apercu.py           dessine sans le jeu
  vise/               outils copiés de VISE (MIT)
outils/               musique, kicks, installation, assistant, lecture du jeu, réglages
tests/                tests Python, lancés aussi sur GitHub
musique/              ta musique, jamais en ligne
```

## Les modules du mod

| Module | Rôle | Touche au jeu ? |
| :--- | :--- | :--- |
| `teuf_partie` | règles : argent, notoriété, public, police, bilan | non |
| `teuf_deroule` | les moments de la soirée et les soucis | non |
| `teuf_histoire` | le chapitre 0 : les étapes, une par une | oui |
| `teuf_regisseur` | tenir la régie lumière : quand envoyer, l'intensité | non |
| `teuf_objectif`, `teuf_telephone` | l'objectif affiché et le point sur la carte ; l'infoline | oui |
| `teuf_touches` | clavier ou manette : le raccourci du menu, la touche écrite dans les messages, les vibrations | par VISE |
| `teuf_reglages` | les réglages du menu, gardés entre deux parties | par VISE |
| `teuf_textes`, `teuf_langue_en` | la langue choisie, et une traduction par fichier | non |
| `teuf_jeu`, `teuf_gens` | les appels au jeu dont tout le monde se sert ; les danseurs et l'équipe | oui |
| `teuf_plan`, `teuf_site` | où va chaque objet | non |
| `teuf_show` | la conduite lumière, à partir des kicks | non |
| `teuf_ksam`, `teuf_tekni`, `teuf_regie` | les installations : quels objets, quelles lumières | non |
| `teuf_son` | le DJ | par VISE |
| `teuf_radio` | la radio du jeu, quand il n'y a pas de musique | oui |
| `teuf_sons` | charge les morceaux du joueur s'il y en a | non |
| `teuf_mode` | menu, sauvegarde, affichage | oui |
| `teuf_rig`, `teuf_fumee`, `teuf_sol`, `teuf_trip` | lumières, fumée, terrain, arrivée | oui |
| `teuf_modeles` | liste écrite par `teuf.py modeles`, à ne pas modifier à la main | non |

Les modules marqués « non » n'appellent aucune fonction du jeu : ils se testent partout, et une même suite d'actions donne toujours le même résultat.

Pendant l'histoire, `mode.scene` remplace la partie : c'est elle qui donne le moment, coupe le courant et éloigne le son. La partie en cours reste en pause, sans rien perdre.

## D'un caisson à l'écran

`caissons.py` décrit la forme → `murs.py` l'empile → `fabriquer.py` en fait un modèle, en empruntant à un objet de ton jeu sa façon de réagir à la lumière → `installer` le pose dans `mods/stream/addon/teuf` → le jeu le lit à son lancement.

Le jeu garde en mémoire un modèle déjà lu. Après un changement de forme, change `VERSION` en haut de `modeles/fabriquer.py`.

## Pièges connus

- Écrire dans `scripts/` recharge le mod tout de suite, et remballe la teuf en cours.
- VISE ne change pas le volume d'un son lancé : le DJ l'éloigne vers le haut pour le baisser.
- Le jeu ne lit pas le mp3, et refuse un son de plus de 32 Mo.
- Un modèle a 65 000 sommets au plus.
- `vise-mod-test` limite le travail par image : dans un test long, glisser des `T.wait`.
- Touches évitées, car d'autres mods s'en servent : F3, F6 à F9, F11, F12, Inser, Page haut. À la manette : View + Menu, LB + haut ou bas, RB + droite.
- Dans un message, écrire `{menu}` ou `{remballer}`, jamais « Suppr » : le mod met la touche du clavier ou de la manette.
