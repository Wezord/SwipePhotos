# Essais de la maquette par quatre personnes simulées

*24 décembre 2026. Essais simulés : quatre IA ont joué chacune une personne qui ouvre l'application sans explication. Ce ne sont pas de vrais utilisateurs. Ces retours signalent des problèmes à vérifier et ne mesurent rien : « 4 sur 4 » ne veut pas dire « 100 % des clients ».*

**Méthode.** Maquette `design/maquette/index.html` de `main` (commit `a172d34`), dans un navigateur au format téléphone (390 x 844), pilotée par des gestes et des captures. Les testeurs avaient pour consigne de ne regarder que l'écran, sans lire le code ni les documents. J'ai revu moi-même six captures, sur les points 1 à 4 ; le reste vient de leurs récits.

- **A**, 28 ans, pressée, stockage plein.
- **B**, 67 ans, peu à l'aise, peur de perdre ses photos. Je lui avais demandé de se tromper une fois de côté.
- **C**, 41 ans, méfiante, veut garder la main.
- **D**, 35 ans, parent, beaucoup de photos en rafale, souvent interrompu.

## En bref

Le tri se comprend tout de suite, et personne n'a supprimé définitivement une photo par erreur. Les ennuis commencent **après** le tri : la croix rouge change de sens, et récupérer la place demande une seconde étape que A et B ont mal comprise. Le désaccord avec une suggestion ne semble pas compté, alors que c'est la promesse de l'application.

## À corriger, par ordre d'importance

1. **La croix rouge dit deux choses contraires (4 sur 4).** Pendant le tri, elle veut dire supprimer. Dans les suggestions et la relecture, « la croix pour la garder ». B n'a pas osé y toucher ; C et D ont compris après coup, en voyant le rond bleu.
   *Piste : un bouton « Garder » écrit, comme en grand format, que B a trouvé clair.*
2. **Garder une suggestion n'est pas compté (C).** C a gardé les 2 photos floues proposées, et « Vos habitudes » affiche toujours « 3 supprimées, 0 gardée ». L'écran prévient que les photos ajoutées en groupe ne comptent pas, mais pas celles que l'on garde. C'est ce qui a le plus fâché C.
   *Piste : compter ce refus, ou dire clairement qu'il ne compte pas.*
3. **« Récupérer la place » est ambigu (A, B).**
   - B a cru que ce bouton lui rendrait ses photos, car la phrase au-dessus dit « 3 photos que vous pouvez encore récupérer ».
   - A a ensuite touché le gros bouton noir sans lire : c'était « Tout laisser dans la corbeille ». Retour à l'accueil, 0 Mo libéré, tout à refaire.
   - A et D croyaient avoir fini après la première suppression.

   *Piste : ne pas utiliser « récupérer » pour deux choses, et annoncer dès la relecture qu'il y a deux étapes. Garder le choix prudent en évidence : il a rassuré B.*
4. **Les vidéos déçoivent (A).** « Ajouter mes vidéos au tri » donne envie, puis l'écran répond que cela arrivera après la première version.
   *Piste : dire « bientôt » sur le bouton lui-même.*
5. **La flèche d'annulation n'a pas de nom (B).** B a rattrapé son erreur par un autre chemin, et n'a essayé la flèche qu'ensuite. D l'a utilisée sans difficulté, sauf quand la question sur les suggestions est apparue et l'a bloquée.
   *Piste : écrire « Annuler » sous la flèche.*
6. **« Au hasard » n'est pas compris (A, B, D).** L'explication n'est que sur l'accueil. C, qui l'a lue, a compris.
7. **Tout faire défiler deux fois lasse (A).** Avec 200 photos, A abandonnerait. C, au contraire, est rassurée par cette relecture. À trancher par l'équipe.

## Plus petits points

- Les boutons Supprimer et Garder bougent un peu quand le texte du bas passe sur deux lignes (4 sur 4).
- « Les voir une par une » mène au tri ordinaire, pas aux photos suggérées (C).
- « Oublier mes habitudes » efface sans confirmation ni message (C).
- Toucher « Dans la corbeille » sur l'accueil ne fait rien, et B ne sait pas comment en ressortir une photo.
- « Les plus lourdes d'abord » plaît à A, qui l'a trouvé en fouillant. D voudrait commencer par les rafales.
- Une capture d'écran de jeu, avec son bouton « Rejouer », a été prise pour un vrai jeu (B).

## Ce qui marche, à garder

- Le geste gauche ou droite, compris sans explication.
- « Garder 1, supprimer 2 » et « Semble la plus nette » : le meilleur moment pour D, clair aussi pour A.
- « Rien n'est supprimé tant que vous n'avez pas confirmé ». B regrette que la phrase disparaisse dès la première suppression.
- « Un code QR est visible, donc pas de suggestion » : C et D l'ont remarqué, C en fait la meilleure phrase de l'application.
- Le travail est gardé quand on passe par « Photos » puis que l'on revient (D).

## Reviendraient-ils ? Paieraient-ils ?

D reviendrait, surtout pour les rafales. C aussi, sans doute avec les suggestions coupées. B oui, mais sans toucher à « Récupérer la place ». A peut-être, pas en urgence de stockage. A, C et D ne paieraient pas aujourd'hui ; un petit achat unique leur paraît possible plus tard. Aucun d'eux n'a vu de prix dans la maquette.

## Ce que ces essais ne disent pas

- Le bouton retour du téléphone n'a pas pu être testé : dans mon montage, il quittait la page. À vérifier sur un vrai Android.
- La fermeture complète de l'application pendant un tri n'a pas été testée.
- 38 photos d'exemple ne disent rien d'une galerie de plusieurs milliers.
- Seuls de vrais utilisateurs diront si ces problèmes gênent vraiment.
