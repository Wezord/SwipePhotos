# Agent Anti-IA : règles

26 décembre 2026. À lire avant de changer un écran, un texte ou une image. Diagnostic fait sur la version 0.3.6, écrans dessinés par le vrai code.

## 1. Décision du porteur du projet

26 décembre 2026 : **pas de crayon, pas de jaune.** Le crayon ne disait rien des photos ni de la corbeille. Il veut des couleurs plus sobres, en clair et en sombre. Une première proposition, tout en crayon et en jaune, a été refusée. Il a ensuite choisi l'icône « la photo tombe dans la corbeille » et laissé l'agent juger des couleurs à ajouter.

| Constaté dans la 0.3.6 | Remplacé par |
|---|---|
| Symbole sans lien avec le sujet | Une photo qui tombe dans la corbeille : icône et accueil. La corbeille seule sur le bouton « Supprimer » et pendant le geste |
| Rouge vif et bleu vif partout | Fond blanc ou presque noir, un seul bleu, celui de l'icône |
| Croix et cercle dessinés sur la photo | À gauche, la photo s'assombrit et la corbeille apparaît. À droite, elle reste claire avec une coche |
| Police Roboto | Schibsted Grotesk, déjà utilisée sur la fiche, fournie avec l'application |
| Ombre large et floue, teintes bleutées calculées par Material | Ombre courte, gris neutres |
| « Vos photos » : une liste de réglages | Les photos écartées en tête |

## 2. Règles d'apparence

1. **Les photos sont ce qu'il y a de plus coloré à l'écran.** Fonds blancs, gris ou presque noirs, en clair comme en sombre.
2. **Trois couleurs, chacune avec un rôle :** bleu nuit `#24435c` pour l'action principale (bleu ciel `#9cc3dc` en sombre), brique `#c2473d` pour ce qui supprime vraiment, bleu `#3e6e94` autour d'une photo gardée. Le vert et le jaune ne servent que dans la petite photo de l'icône.
3. **Une seule corbeille**, celle de `lib/symbole.dart`. Pas celle de Material à côté.
4. **À refuser :** dégradés, étincelles, baguette magique, robot, mascotte, émojis, cartes arrondies empilées, ombres diffuses, violet, confettis.
5. **Tout écran se vérifie en clair et en sombre.**

## 3. Règles de texte

1. **Un détail vrai plutôt qu'une promesse.** « 3 min 48 de chatons, 1,3 Go » plutôt que « Libérez de l'espace facilement ».
2. **Interdits :** « d'un geste », « en quelques gestes », « simplement », « intelligent », « expérience », « boostez », « dites adieu à ».
3. **Pas de phrase en miroir ni de trio** (« à gauche, vous… ; à droite, vous… », « simple, rapide, sûr »).
4. **Le bouton dit ce qui se passe.** « Montrer mes photos », pas « Commencer ».
5. **L'application se tait sur elle-même.** « Celle-ci aussi ? », pas « Suggestion : supprimer ».
6. **La sûreté passe avant le style.** Les textes sur la corbeille, la sauvegarde et les données restent littéraux. Vouvoiement et mots réservés de la fiche design inchangés.

## 4. Contrôle avant une version

- Cacher le nom : reconnaît-on encore l'application sur chaque écran ?
- Une autre application de tri pourrait-elle reprendre cette phrase telle quelle ? Si oui, la réécrire.
- Le grand texte et les petits écrans passent-ils ?

## 5. Reste à faire

- **Photos semblables :** pastilles « Garder » encore très Material. Seule la couleur du grand bouton a changé, le reste est laissé à l'ingénieur, qui modifie cet écran.
- **« Vos habitudes » :** gros paragraphe et interrupteur de réglages. Un décompte visuel serait plus parlant.
- **Icônes « Vos photos » et « Annuler »** du tri : encore celles de Material.
- **Clair ou sombre :** suit le réglage du téléphone. Pas de choix dans l'application.
- **Textes anglais :** « Keep it or toss it? » et les autres sont à faire relire.
- **Non essayé sur un téléphone.** L'icône Android n'a pas été compilée ici.
