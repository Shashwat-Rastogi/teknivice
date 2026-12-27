# Le mode histoire

> L'histoire n'est pas encore codée, mais son premier décor existe : **la teuf de Ksam Ostranyt, déjà jouable en mode libre, devient le tutoriel**. On garde tout, le mur, la régie façade, la déco mappée, le DJ. Le reste est le plan de départ, à discuter dans les *issues* « Idée ». Ce qui est déjà jouable est dans le [README](../README.md#où-on-en-est).

**L'idée en une phrase :** tu vas à ta première teuf, chez Ksam Ostranyt, tu en ressors avec une envie, poser la tienne.

Le fil : tu commences sans rien, tu apprends en donnant un coup de main, puis tu montes ton propre sound, un caisson après l'autre.

## Les chapitres

### 0. L'infoline (le tutoriel)

Un message sur ton téléphone, un numéro à appeler, un point sur la carte au dernier moment. Tu roules de nuit, tu te gares, tu finis à pied, au son.

La teuf de Ksam Ostranyt tourne déjà : c'est celle que F5 monte aujourd'hui, avec sa régie façade et sa déco. Tu te balades, puis l'équipe a besoin d'un coup de main, et chaque coup de main t'apprend une chose du jeu :

| On te demande | Tu apprends |
| :--- | :--- |
| de relancer le groupe qui a calé | les soucis et leur délai |
| de baisser un peu le son, les voisins ont appelé | le volume, les plaintes, la police |
| de tenir la régie lumière pendant un morceau | les moments de la soirée |
| d'aider à remballer et à ramasser au lever du jour | la fin d'une teuf, le terrain laissé propre |

**Fin du chapitre :** on te laisse deux vieux caissons et un numéro. À toi.

### 1. Ton premier mur

Deux caissons, un ampli fatigué, un groupe emprunté. Tu donnes un nom à ton sound, tu cherches un terrain, tu poses. Peu de monde, mais ce sont les tiens.

**Débloque :** la notoriété, les premiers dons, l'achat de matos.

### 2. Le camtar

Ton matos ne rentre plus dans une voiture. Tu achètes un vieux camion.

- Il a une place limitée : ce que tu charges, c'est ce que tu poses.
- Il faut l'amener au terrain, le décharger, puis repartir avec avant que ça tourne mal.
- Il tombe en panne, il s'embourbe, il se remarque. On peut l'améliorer et le peindre.

**Débloque :** les vrais murs, les terrains loin de tout.

### 3. Le bar

Un comptoir, une tireuse, un prix libre. Tu fais les courses avant, tu tiens le stock pendant.

- Trop peu : les gens partent. Trop : tu rentres avec.
- L'eau est gratuite, toujours. Un coin calme et de la prévention font baisser les malaises.

**Débloque :** de quoi payer l'essence, puis le reste.

### 4. L'équipe

Tu ne peux plus tout faire. Tu recrutes des gens croisés à tes teufs : DJ, lumières, montage, bar, parking, secours. Chacun a son caractère, son style et ses mauvais jours.

**Débloque :** déléguer les soucis, le mapping, la déco.

### 5. Le teknival

Tu invites les autres sounds : plusieurs murs autour d'une même piste, plusieurs nuits. Ksam Ostranyt revient, cette fois c'est chez toi.

**Ensuite :** le jeu continue sans fin. Nouveaux terrains, nouveaux caissons, saisons, rencontres.

## Avec quoi le coder

| Besoin | Ce qui existe déjà |
| :--- | :--- |
| argent, notoriété, police, bilan, sauvegarde | `mod/lib/teuf_partie.luau` |
| moments de la soirée et soucis | `mod/lib/teuf_deroule.luau` |
| arriver à pied à une teuf déjà montée | `mod/lib/teuf_trip.luau` |
| missions, messages, appels, boutique, véhicules, personnages | les briques de VISE : `mission_flow`, `phone_comms`, `phone_app`, `shop`, `vehicle_helpers`, `npc_director` |

L'ordre proposé : le chapitre 0 en entier d'abord, jouable du début à la fin, avant de toucher au suivant.

## Les règles qu'on se donne

- On montre la fête, l'entraide et la débrouille. Pas de vente de drogue comme mécanique de jeu.
- On ne donne pas de vrais lieux de teuf, ni de vrais numéros, ni de vrais noms de gens sans leur accord.
- Un autre vrai sound system n'entre dans le jeu que s'il a dit oui.
- Le générique remercie [Pose ton son](https://posetonson.com), qui a donné l'idée.
- On doit pouvoir jouer sans lire : une galère se voit et s'entend avant de s'écrire.

## Questions ouvertes

- Le mode partie actuel commence avec le mur Ksam. Dans l'histoire, ce mur reste celui de Ksam : par quel petit mur commence le joueur ?
- Le camtar roule vraiment jusqu'au terrain à chaque teuf, ou seulement la première fois ?
- Le personnage du jeu garde son nom, ou on incarne quelqu'un du sound ?
- Que se passe-t-il quand la police saisit le camion ?
