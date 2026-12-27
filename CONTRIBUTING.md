# Participer à Teknivice

Bienvenue. Tu peux aider sans coder, sans le jeu, et sans être un pro du son. Français ou anglais, comme tu veux.

## Par où commencer

| Tu as... | Tu peux... |
| :--- | :--- |
| un caisson et un mètre | ouvrir une *issue* « Caisson », ou [l'ajouter toi-même](docs/caissons.md#ajouter-un-caisson) (Python seul) |
| des soirées au compteur | raconter une galère ou une bonne idée dans une *issue* « Idée » |
| des morceaux à toi | en proposer sous licence libre, *issue* « Morceau libre » |
| le jeu | essayer, puis dire ce qui cloche, *issue* « Bug » |
| envie de coder le mode histoire | lire [le plan](docs/histoire.md) et la [feuille de route](docs/feuille-de-route.md), et dire quel morceau tu prends |

Pour un gros changement, ouvre d'abord une *issue*. Ça évite de travailler à deux sur la même chose.

## Ce que devient une idée

1. Tu la racontes dans une *issue* « Idée ». Deux phrases suffisent.
2. On en parle. Les 👍 comptent, l'envie de quelqu'un de la coder aussi.
3. Si elle est retenue, elle entre dans la [feuille de route](docs/feuille-de-route.md), et devient une ou plusieurs tâches « help wanted ».
4. Sinon, elle reste dans la [boîte à idées](docs/idees.md). Une idée refusée aujourd'hui peut revenir.

On choisit d'abord ce qui rend la prochaine version jouable. Pas besoin d'attendre pour proposer.

## Proposer un changement

1. *Fork* le dépôt et crée une branche.
2. Fais **une seule chose** par proposition.
3. Lance les tests :

   ```sh
   pip install -r requirements-dev.txt
   python -m pytest          # sans le jeu : formes, musique, réglages
   python teuf.py tester     # si tu as vise-mod-test : les scripts du mod
   ```

4. Ouvre une *pull request*. Dis ce qui change, et ce que tu as **vraiment** essayé : en jeu, sur l'aperçu, ou seulement avec les tests. Ajoute une image si ça se voit.

GitHub relance les tests Python tout seul. Les tests des scripts Luau demandent un outil de VISE : ils se lancent à la main.

## Traduire

Les phrases sont écrites en français dans le code, et chaque langue a son fichier : `mod/lib/teuf_langue_en.luau` pour l'anglais.

1. Copie ce fichier en `teuf_langue_xx.luau` et traduis la partie droite de chaque ligne. Garde les `%d`, `%s` et `%.1f`, dans le même ordre.
2. Ajoute ta langue dans `teuf_textes.luau` (la liste `LANGUES`) et dans `teuf_reglages.luau` (le choix `langue`).
3. `python -m pytest` te dit s'il manque une phrase.

Une phrase nouvelle ou corrigée dans le code doit l'être aussi dans chaque langue : le même test le rappelle.

## Le style

- Le code, les commentaires et les textes du jeu sont en français simple. Si tu n'écris pas en français, écris en anglais, on traduira.
- Une fonction fait une chose. Une règle du jeu va dans un module qui n'appelle pas le jeu (`teuf_partie`, `teuf_deroule`), avec son test.
- Les chiffres à régler sont des constantes en haut du fichier.
- Commits : `feat: ...`, `fix: ...`, `docs: ...`.

## Ce qui ne rentre jamais

- **De la musique sans licence libre écrite**, même un extrait, même « free download ».
- **Des fichiers de GTA VI**, ou des modèles fabriqués avec `teuf.py modeles` : ils contiennent des morceaux du jeu.
- **Des plans de caissons sans l'accord de leur auteur.** Même gratuits, même achetés : voir [les autorisations](docs/caissons.md#les-autorisations).
- **Un vrai sound system sans son accord**, de vrais lieux de teuf, ou des photos où on reconnaît des gens.
- Quoi que ce soit pour les serveurs en ligne de Rockstar.

`tests/test_depot.py` bloque les sons et les fichiers du jeu, mais relis quand même ton `git status`.

## Entre nous

On est là pour la teuf : respect, pas de haine, pas de harcèlement. Une critique porte sur le travail, pas sur la personne. Les messages qui dépassent sont retirés.

En participant, tu acceptes que ta contribution soit sous [GPL-3.0](LICENSE), comme le reste.
