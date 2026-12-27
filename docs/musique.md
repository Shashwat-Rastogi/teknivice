# Mettre sa musique

Le dépôt ne contient aucun morceau, et n'en contiendra jamais qui ne soit pas sous licence libre. Tu as trois choix.

## 1. Ta musique

Pose tes fichiers dans `musique/tribe`, `musique/tekno`, `musique/acid` et `musique/melo`, puis :

```sh
python teuf.py musique
python teuf.py installer
```

Ce que fait la commande : elle convertit en WAV mono (le jeu ne lit pas le mp3), règle tous les morceaux au même volume, coupe à 250 secondes, puis cherche chaque kick. C'est ce qui cale les lumières et permet au DJ d'enchaîner. Compte une à deux minutes pour une soixantaine de morceaux.

Le titre affiché vient du nom du fichier.

**Ces fichiers restent chez toi.** `.gitignore` les écarte, et un test du projet échoue si un son arrive dans git. Ne partage pas ton dossier `mod/teuf` : partager un morceau, c'est le publier.

### Avec une liste

Pour prendre des morceaux dans une grosse collection sans les copier, règle `musique` dans `reglages.json` et écris `musique/liste.txt`, une ligne par morceau :

```
ambiance|début du nom de fichier|titre affiché
acid|Artiste - Morceau|Artiste - Morceau
```

## 2. La radio du jeu

Pas de musique ? Le mur passe une station de radio de GTA VI. On change de station dans le menu (**Suppr**). Les lumières suivent alors leur propre tempo : le mod ne peut pas analyser la musique du jeu.

*Codé et testé hors du jeu. Pas encore écouté en jeu.*

## 3. De la musique libre

On aimerait un pack prêt à écouter, avec des morceaux donnés par des artistes. Pour en proposer un, ouvre une *issue* « Morceau libre » avec :

- le lien vers la page de l'artiste où la licence est écrite ;
- la licence : CC0, CC BY ou CC BY-SA. Pas de « NC » ni de « ND » : le mod recoupe et mélange les morceaux ;
- comment l'artiste veut être cité.

« Free download » ne veut pas dire libre de droits : il faut une licence écrite, ou l'accord écrit de l'artiste.
