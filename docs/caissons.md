# Les caissons

![Les 15 caissons](images/caissons.png)

Dimensions en centimètres, largeur x hauteur x profondeur, **poignées et moteurs compris** : c'est la place que le modèle prend dans le jeu.

| Caisson | Quoi | Dimensions | D'où viennent les cotes | Fonction |
| :--- | :--- | :--- | :--- | :--- |
| MHB-4818 | Basse, 46 cm | 126 x 61 x 76 | plans de Marc.O | `caissons.mhb4818` |
| MT-130 | Tête | 58 x 68 x 72 | plans de Marc.O | `caissons.mt130` |
| Incubus Sub | Basse Void | 152 x 70 x 124 | guide constructeur | `caissons.incubus_sub` |
| Incubus Hyperfold | Haut-grave Void | 78 x 74 x 123 | guide constructeur | `caissons.hyperfold` |
| Incubus Air Array | Tête Void | 94 x 123 x 83 | guide constructeur | `caissons.air_array` |
| F221 | Basse Funktion-One, 2 x 53 cm | 173 x 58 x 87 | fiche constructeur | `caissons.f221` |
| Resolution 5 | Tête Funktion-One | 48 x 98 x 51 | fiche constructeur | `caissons.res5` |
| MF-15A | Haut-grave Lambda Labs, 38 cm | 66 x 38 x 87 | fiche constructeur | `caissons.mf15a` |
| TX-3A | Tête Lambda Labs, 38 cm | 44 x 74 x 49 | fiche constructeur | `caissons.tx3a` |
| HL121 | Basse Clear Sound, 53 cm | 141 x 68 x 135 | fiche constructeur | `caissons.hl121` |
| Clear Sound Top | Tête pour le mur Clear Sound | 60 x 90 x 60 | **inventée**, silhouette seulement | `caissons.clear_top` |
| Punisher V4 | Basse Soundagency | 75 x 50 x 62 | **mesurée sur photo**, profondeur estimée | `ksam.punisher` |
| TMS4 | Tête Turbosound | 56 x 113 x 60 | **mesurée sur photo**, profondeur estimée | `ksam.tms4` |
| T24N | Tête TW Audio, 2 x 30 cm | 44 x 71 x 44 | fiche constructeur | `ksam.t24n` |
| ARCS Wide | Tête L-Acoustics, couchée | 76 x 36 x 45 | fiche d'un loueur | `ksam.arcs_wide` |

Une cote en gras est à améliorer. Si tu as le caisson sous la main et un mètre, une *issue* « Caisson » suffit.

## Les murs

![Cinq murs et la table de la régie](images/murs.png)

| Mur | Composition | Où |
| :--- | :--- | :--- |
| Ksam Ostranyt | 12 Punisher V4, 2 TMS4 ou 2 T24N, 1 ARCS Wide derrière la banderole, pont, déco | `ksam.py` |
| Marc.O | 50 MHB-4818 et 60 MT-130 | `murs.principal` |
| Void | Incubus Sub, Hyperfold et Air Array | `murs.void` |
| Funktion-One | F221 et Resolution 5 | `murs.fonk` |
| Lambda Labs | MF-15A et TX-3A | `murs.lambda_labs` |
| Clear Sound | HL121 et leurs têtes | `murs.clear` |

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

Dans `modeles/murs.py`, `rangees(caisson, nombre, étages, largeur, hauteur)` empile avec les petits décalages d'un vrai montage. `lambda_labs()` est un bon exemple. Il faut ensuite :

1. l'ajouter à `catalogue()` dans `modeles/fabriquer.py` ;
2. lui donner une place dans `mod/lib/teuf_site.luau` ;
3. lancer `python teuf.py modeles`, qui réécrit `mod/lib/teuf_modeles.luau`, puis essayer dans le jeu.

Tu n'as pas le jeu ? Arrête-toi au dessin et dis-le dans ta proposition : quelqu'un fera la suite.

## Ce qu'on accepte

- Des dimensions et une allure générale. **Pas de plan de construction payant ou privé** recopié dans le dépôt.
- Des photos à toi, ou avec l'accord de la personne qui les a prises. Personne de reconnaissable dessus.
