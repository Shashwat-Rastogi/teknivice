# Les caissons

![Les 15 caissons](images/caissons.png)

Dimensions en centimètres, largeur x hauteur x profondeur, **poignées et moteurs compris** : c'est la place que le modèle prend dans le jeu.

| Caisson | Quoi | Dimensions | D'où viennent les cotes | Fonction |
| :--- | :--- | :--- | :--- | :--- |
| Kick 12 | Kick, 30 cm | 74 x 50 x 70 | inventé | `ksam.kick12` |
| Basse 218 | Basse, 2 x 46 cm | 126 x 61 x 75 | inventée | `caissons.basse218` |
| Tête 3 voies | Tête, 2 x 25 cm et un pavillon | 58 x 68 x 60 | inventée | `caissons.tete3` |
| Rouge Tête | Tête, trois voies | 60 x 90 x 60 | inventée | `caissons.rouge_tete` |
| Rouge Basse | Basse, 53 cm | 141 x 68 x 135 | d'après la fiche d'une Clear Sound HL121 | `caissons.rouge_basse` |
| Néant Sub | Basse | 152 x 70 x 124 | d'après le guide d'une Void Incubus Sub | `caissons.neant_sub` |
| Néant Pli | Haut-grave | 78 x 74 x 123 | d'après le guide d'une Void Hyperfold | `caissons.neant_pli` |
| Néant Trompe | Tête | 94 x 123 x 83 | d'après le guide d'une Void Air Array | `caissons.neant_trompe` |
| Fonk Basse | Basse, 2 x 53 cm | 173 x 58 x 87 | d'après la fiche d'une Funktion-One F221 | `caissons.fonk_basse` |
| Fonk Tête | Tête | 48 x 98 x 51 | d'après la fiche d'une Funktion-One Resolution 5 | `caissons.fonk_tete` |
| Gamma 15 | Haut-grave, 38 cm | 70 x 38 x 87 | d'après la fiche d'une Lambda Labs MF-15A | `caissons.gamma_basse` |
| Gamma 3 | Tête, 38 cm | 44 x 74 x 49 | d'après la fiche d'une Lambda Labs TX-3A | `caissons.gamma_tete` |
| Turbine 4 | Tête | 56 x 113 x 60 | **mesurée sur la photo** d'une Turbosound TMS4 | `ksam.turbine4` |
| Double 12 | Tête, 2 x 30 cm | 44 x 71 x 44 | d'après la fiche d'une TW Audio T24N | `ksam.double12` |
| Arche | Tête, couchée | 76 x 36 x 45 | d'après la fiche d'une L-Acoustics ARCS Wide | `ksam.arche` |

**Les noms sont inventés**, comme les marques dans GTA. Aucun logo de fabricant n'est dessiné. La colonne « cotes » dit franchement de quoi chaque caisson s'inspire.

## Les autorisations

« Gratuit à télécharger » ne veut pas dire « libre » : ce dépôt est en GPL-3.0, donc tout ce qu'il contient peut être repris, même pour vendre. **Dans le doute, on demande à l'auteur, et on attend sa réponse.** Avoir acheté un plan donne le droit de construire le caisson, pas de le publier.

Trois caissons ont été remplacés par des modèles inventés pour cette raison :

- le Punisher V4, dont le plan est vendu par [Sound Agency](https://soundagency.fr/docs/punisher-v4-lupdate-dont-il-avait-besoin/) ;
- les MHB-4818 et MT-130 de Marc.O, gratuits mais [interdits d'usage commercial sans son accord](http://hornplans.free.fr/conditions.html).

Ils reviendront si leurs auteurs disent oui.

### Tes propres caissons, sur ta machine

Tu veux ton vrai mur dans ton jeu, sans le publier ? Crée `perso/caissons_perso.py` : git ignore ce dossier. Le fichier définit :

```python
CAISSONS = {'kick': (mon_kick, (0.70, 0.50, 0.70))}   # rôle : (fonction, (large, haut, profond))
```

Les rôles sont `kick` (le mur de Ksam), `basse` et `tete` (le grand mur). `TEKNIVICE_PUBLIC=1` ignore ce fichier, pour dessiner les images du dépôt.

## Les murs

![Cinq murs et la table de la régie](images/murs.png)

| Mur | Composition | Où |
| :--- | :--- | :--- |
| Ksam Ostranyt | 12 Kick 12, 2 Turbine 4 ou 2 Double 12, 1 Arche derrière la banderole, pont, déco | `ksam.py` |
| Le grand mur | 50 Basse 218 et 60 Tête 3 voies | `murs.principal` |
| Néant | Néant Sub, Pli et Trompe | `murs.neant` |
| Fonk | Fonk Basse et Fonk Tête | `murs.fonk` |
| Gamma | Gamma 15 et Gamma 3 | `murs.gamma` |
| Rouge | Rouge Basse et Rouge Tête | `murs.rouge` |

L'enseigne du grand mur est dans `modeles/enseignes.py` : cinq versions, `CHOIX` dit laquelle est posée.

## Ajouter un caisson

Il ne faut que Python : ni le jeu, ni VISE.

1. **Écris la fonction** dans `modeles/caissons.py`. Elle rend une `Forme`, en mètres : posée sur `z = 0`, centrée en `x`, façade à `y = 0`, profondeur vers les `y` négatifs.

   ```python
   def mon_sub(mat='noir', tranche='bois'):
       """Basse Mon Sub : 60 x 80 x 70 cm, un 46 cm en façade. Cotes : d'où elles viennent."""
       large, haut, profond = 0.60, 0.80, 0.70
       f = coque(large, haut, profond, mat, tranche, fond=0.05)          # le coffre, ouvert devant
       f.membrane((0, 0.0, 0.45), 0.22, (0, 1, 0), creux=0.03)           # un haut-parleur de 46 cm
       for vers in (-1, 1):
           poignee(f, vers * large / 2, -0.35, 0.50, vers)
       return f
   ```

   Les briques utiles : `coque`, `coffre_trapeze`, `pavillon` et `poignee` dans `caissons.py` ; `boite`, `membrane`, `fente`, `tube`, `texte` dans `forme.py`. Regarde un caisson qui ressemble au tien et pars de là.

2. **Ajoute-le au `CATALOGUE`**, en bas du fichier.

3. **Regarde-le** :

   ```sh
   python teuf.py apercu "Mon Sub"
   ```

   L'image est dans `construit/apercus/caisson.png`, et la commande donne les cotes finales : compare-les au plan.

4. **Lance les tests** : `python -m pytest`. Ils vérifient que le caisson est posé au sol, orienté du bon côté, et pas trop lourd (1 500 triangles au plus).

5. **Propose-le**, avec l'image et la source des cotes.

Les matières possibles : `noir`, `use`, `charbon`, `ardoise`, `alu`, `blanc`, `rouge`, `rouge_fonce`, `violet`, `bois`, `beton`, `grille`, `hp`, `sangle`, `bache`, `deco`.

## Ajouter un mur

Dans `modeles/murs.py`, `rangees(caisson, nombre, étages, largeur, hauteur)` empile avec les petits décalages d'un vrai montage. `gamma()` est un bon exemple. Il faut ensuite :

1. l'ajouter à `catalogue()` dans `modeles/fabriquer.py` ;
2. lui donner une place dans `mod/lib/teuf_site.luau` ;
3. lancer `python teuf.py modeles`, qui réécrit `mod/lib/teuf_modeles.luau`, puis essayer dans le jeu.

Tu n'as pas le jeu ? Arrête-toi au dessin et dis-le dans ta proposition : quelqu'un fera la suite.

## Ce qu'on accepte

- Des dimensions extérieures et une allure générale. **Aucune cote tirée d'un plan payant ou privé**, même si tu l'as acheté.
- Un caisson dessiné d'après un plan, seulement si sa licence permet de le republier en GPL-3.0, ou avec l'accord écrit de son auteur. Mets le lien ou l'accord dans ta proposition.
- Des photos à toi, ou avec l'accord de la personne qui les a prises. Personne de reconnaissable dessus.
