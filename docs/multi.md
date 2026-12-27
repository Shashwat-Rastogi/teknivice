# Poser à plusieurs, plus tard

**Aujourd'hui, le mod est solo et tourne seulement sur ta machine.** Jouer entre potes est une envie forte, pas une promesse : personne n'a encore prouvé que ça marche. Cette page dit comment on s'y prendrait.

L'histoire passe d'abord. Un multi vide n'amuse personne.

## Ce qui nous attend

- Les scripts de VISE n'ont pas accès au réseau, et VISE [exclut le multijoueur de son projet](https://github.com/letilav0/VISE/blob/main/ROADMAP.md#non-goals). Il faudrait donc **notre propre greffon**, à part et sous notre seule responsabilité.
- Il faudrait aussi un petit serveur, que chaque groupe d'amis ferait tourner chez lui.
- Montrer un autre joueur qui marche, danse et conduit dans son jeu est le plus dur. Beaucoup de projets s'arrêtent là.

## Ce qui est déjà prêt

Les règles ont été écrites pour ça dès le départ, dans `teuf_partie.luau` et `teuf_deroule.luau` :

- elles n'appellent aucune fonction du jeu ;
- elles n'ont pas de hasard caché : même départ, mêmes actions, même soirée ;
- une partie est un simple tableau, facile à envoyer ;
- chaque action dit déjà quel joueur l'a faite.

Une seule machine fait tourner la soirée, les autres envoient leurs actions et reçoivent le résultat.

## Les étapes

Chaque étape est utile même si la suivante n'arrive jamais.

| Étape | Ce qu'on gagne | Réseau ? |
| :--- | :--- | :--- |
| **1. Échanger** | un code pour partager son mur, son terrain, son défi de la semaine | non |
| **2. La même nuit** | chacun chez soi, mais la même teuf : même moment, mêmes lumières, mêmes soucis | un peu |
| **3. Se voir** | deux joueurs sur la même piste | oui |
| **4. Les rôles** | jusqu'à huit : DJ, lumières, bar, camion, accueil | oui |
| **5. Le teknival** | chacun amène son mur, autour d'une même piste | oui |
| **6. Le roleplay** | des personnages qui durent, un sound à faire vivre ensemble | oui |

## Nos limites

- **Jamais sur les serveurs de Rockstar**, ni avec un compte connecté au jeu en ligne.
- **Entre gens qui se connaissent** : on entre avec une invitation. Pas de liste publique de serveurs au début.
- **La musique ne voyage pas.** Envoyer un morceau à un autre joueur, c'est le distribuer. Chacun a ses fichiers, ou tout le monde écoute le pack libre.
- **Le moins de données possible** : un pseudo, rien d'autre.
- **Gratuit**, sans avantage à acheter.
- On relit les règles de Rockstar sur les mods avant chaque étape. Si elles l'interdisent, on s'arrête là.

## Tu veux t'y frotter ?

L'étape 1 est faisable dès maintenant, sans réseau. Pour la suite, on cherche des gens à l'aise en C ou C++ qui ont déjà touché à la synchronisation dans un jeu. Ouvre une *issue* « Idée » et choisis « Multi ».
