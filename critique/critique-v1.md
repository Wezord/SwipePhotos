# Critique des propositions ingénieur, marketing et design

24 décembre 2026. Porte sur la version 1 de `ingenieur/architecture.md`, de `marketing/etude-marketing.md`, de `design/fiche-design.md` et sur la maquette.

**Comment lire.** « Vérifié » : j'ai ouvert la source ou exécuté le code. Le reste est un raisonnement à partir des documents. Je n'ai rien testé sur un téléphone.

## 1. Verdict

Les bases sont saines : corbeille interne, suppression par lot, traitement sur le téléphone, aucun abonnement hebdomadaire. Le design est le plus abouti des trois. **Mais les documents ne décrivent pas encore le même produit**, et aucun ne prévoit de test capable de montrer que l'apprentissage sert à quelque chose. C'est pourtant le cœur de la demande.

À régler avant de coder les suggestions (étape 2 de l'ingénieur) :

| N° | Problème | Pour qui |
|---|---|---|
| B1 | L'algorithme peut proposer de supprimer toutes les copies d'une même photo | Ingénieur |
| B2 | Les critères de réussite sont atteints même sans apprentissage | Ingénieur et marketing |
| B3 | L'apprentissage est présenté comme ce qui nous distingue, alors que Flic et EASY l'annoncent déjà | Ingénieur et marketing |
| B4 | L'offre gratuite est incompatible avec le fonctionnement de l'algorithme | Ingénieur et marketing |
| B5 | La cible a un téléphone plein, mais la version 1 ignore les vidéos et ne libère pas la place tout de suite | Ingénieur et marketing |
| B6 | La relecture, dernier filet avant suppression, montre des photos coupées et barrées, sans agrandissement | Design |

## 2. Problèmes bloquants

### B1. Doublons : risque de perdre toutes les copies
« Doublon ou rafale » est un signal porté par chaque photo, qui augmente son score de suppression (+1,8 dans le script). Rien dans l'architecture ne dit qu'une copie doit rester. Si une rafale compte trois photos, les trois montent ensemble et peuvent être suggérées l'une après l'autre. L'utilisateur qui accepte « presque identique à une autre » perd alors la scène entière.

Le design a déjà la bonne réponse : les photos presque identiques sont présentées ensemble. Mais l'architecture ne fournit pas ces groupes, et la maquette permet aussi « Supprimer les 3 ».

**Demande :** traiter un groupe de photos semblables comme une unité, choisir la photo à garder et ne jamais suggérer la dernière copie restante. Ajouter un test automatique pour cette règle.

### B2. Les critères ne mesurent pas l'apprentissage
- L'ingénieur valide l'étape 3 si les suggestions sont « nettement plus souvent acceptées que les photos au hasard ».
- Le marketing fixe 70 % de suggestions acceptées après 200 swipes.

**Vérifié :** j'ai rejoué sa simulation en désactivant l'apprentissage. Pour l'utilisateur typique, les règles seules obtiennent 75 % d'acceptation entre 100 et 200 swipes, puis 67 à 68 %, contre 42 à 43 % au hasard. Le critère de l'ingénieur est donc rempli **sans rien apprendre**, et celui du marketing l'est ou presque. Le marketing évoque bien la comparaison avec un tri simple, mais sans en faire un seuil.

Autres faiblesses de la mesure :
- L'essai prévoit 5 à 10 personnes et 200 swipes. Avec 20 photos au hasard par tranche de 100 swipes, la marge d'erreur est d'environ ±21 points par personne (à 95 %, pour un taux de 40 %).
- Une suggestion acceptée n'est pas forcément une bonne suggestion. L'utilisateur peut valider par habitude, et ces erreurs entraînent ensuite le modèle. La simulation suppose qu'il ne se trompe jamais.

**Demande :** comparer trois sources mélangées dans le même paquet, sans le dire à l'utilisateur : hasard, règles seules, règles + apprentissage. Le critère devient l'écart entre les deux dernières. Faire relire à froid un échantillon des photos écartées.

### B3. L'argument pour Apple contredit l'étude de marché
L'ingénieur compte sur l'apprentissage pour passer la règle 4.3(b). Le marketing constate que Flic et EASY Photo Cleaner annoncent déjà cette fonction. **Vérifié** sur leurs pages : « Every keep, delete and favorite teaches Flic your taste » et « learns from your swipes and suggests photos you'll likely remove ». Flic affiche aussi « No ads » et une analyse sur l'iPhone.

La règle vise les applications « indistinguishable from what's already widely available ». Les nettoyeurs de photos ne figurent pas parmi les catégories nommées : le risque existe, mais il relève du jugement d'Apple.

La confiance, proposée à la place par le marketing, se copie facilement et se voit mal dans une fiche.

**Demande :** le marketing teste Flic et EASY sur une vraie galerie **avant** que le positionnement soit figé, et non « avant le lancement ». Les deux rôles s'accordent ensuite sur une différence visible en une capture d'écran.

### B4. L'offre gratuite casse l'algorithme
- Ingénieur : les suggestions sont mélangées au paquet et leur part monte de 20 à 80 %.
- Marketing : la version gratuite donne « un lot de suggestions par jour », le reste est payant.

Une part croissante ne peut pas coexister avec un quota journalier sans règle supplémentaire. Si le quota bloque les suggestions, l'utilisateur gratuit ne voit pas l'application progresser, donc pas ce qu'on veut lui vendre. Ce plafond ressemble aussi à la limitation que le marketing reproche aux concurrents. L'architecture ne prévoit d'ailleurs ni achat intégré ni restauration d'achat.

**Demande :** choisir un seul modèle. Ma préférence : apprentissage et suggestions gratuits dans le paquet, paiement pour les outils de masse (tri par lots, groupes de semblables, albums).

### B5. Promettre de la place sans la libérer
- La cible marketing a « un téléphone presque plein », mais l'architecture repousse les vidéos. Or une vidéo pèse en général bien plus qu'une photo.
- Les photos supprimées restent 30 jours dans « Supprimés récemment » sur iPhone (**vérifié**), sauf si l'utilisateur vide l'album lui-même. L'ingénieur interdit donc d'écrire « libérés ». Le marketing demande un « compteur d'espace libéré, exact » et une carte « 6,2 Go libérés ».
- Avec un stockage iCloud optimisé, la taille de l'original n'est pas la place occupée sur le téléphone. Aucun des deux documents n'en parle.

**Demande :** soit les vidéos entrent en version 1, au moins triées par taille, soit la cible devient « retrouver ses bonnes photos ». Remplacer « libérés » par « mis à la corbeille » et guider l'utilisateur pour la vider.

### B6. La relecture ne permet pas de relire
**Vérifié** en jouant la maquette (393 × 800, captures dans `verifications/maquette-ecrans.png`). La fiche promet « une photo entière, jamais recadrée », car « on ne juge pas une photo coupée ». C'est vrai au tri, mais pas dans les trois écrans où l'on supprime **plusieurs photos à la fois** :

- Lot de suggestions et relecture : vignettes carrées recadrées. Une capture de 540 × 1110 y perd environ la moitié de sa surface.
- Une grande croix rouge couvre le centre de chaque photo. Sur le billet de train, elle passe sur le QR code.
- Toucher une photo la garde ; rien ne permet de l'agrandir. Au tri, un toucher agrandit : le même geste a donc deux effets.
- Lot : le bouton rouge « Supprimer ces 4 photos » est actif alors que deux des quatre photos sont en partie sous le pied de page.

**Demande :** photo entière, petite croix dans un coin, appui long ou icône pour agrandir. Bouton du lot actif après défilement complet.

## 3. Problèmes majeurs

### Ingénieur

**M1. La simulation est trop favorable.** Vérifié : les types de photos y sont presque parfaitement séparés dans l'empreinte (distance moyenne d'environ 6 fois le bruit). J'ai réduit cette séparation :

| Séparation (distance / bruit) | Typique, 400 swipes | Atypique, 400 swipes | Part suggérée, atypique, 400 à 600 swipes |
|---|---|---|---|
| 6,4 (choix de l'ingénieur) | 79 % | 73 % | 66 % |
| 3,2 | 76 % | 63 % | non mesurée |
| 1,6 | 73 % | 52 % | 31 % |
| Règles seules, pour comparaison | 69 % | 32 % | 20 % |

Pour l'utilisateur typique, l'apprentissage n'apporte que 4 à 10 points de plus que les règles. Pour l'atypique, il aide toujours, mais avec une empreinte médiocre la promesse « de plus en plus de suggestions » s'arrête vers 30 %. J'ignore où se situe la vraie empreinte : mes chiffres sont aussi synthétiques. **Demande :** mesurer d'abord sur de vraies photos étiquetées, avant de construire l'étape 3.

**M2. Les signaux ne sont pas démontrés.** Flou, document, reçu et rafale sont listés sans dire comment ils sont détectés, alors que les règles de départ reposent dessus. La simulation suppose 85 % de détection et 4 % de fausses alertes, sans source. La réduction de l'empreinte à 32 valeurs n'est pas expliquée non plus. **Demande :** une ligne par signal, avec méthode, coût et taux d'erreur mesuré.

**M3. Les visages sont oubliés.** Le marketing exige une « prudence par défaut sur les visages ». L'architecture n'a aucun signal de visage. C'est pourtant l'erreur la plus grave pour l'utilisateur.

**M4. Les raisons affichées ne sont pas garanties.** « Vous supprimez 9 captures sur 10, en voici 40 autres » demande des statistiques et un lot par catégorie. Une régression sur 32 valeurs anonymes ne fournit que « ressemble à des photos que tu supprimes », sans pouvoir dire lesquelles. **Demande :** compter les décisions par catégorie lisible, et montrer les photos semblables déjà supprimées.

### Marketing

**M5. Mauvaise catégorie de référence pour les abonnements.** Le document cite 35 % (annuel) et 49 % (hebdomadaire), les taux des utilitaires. **Vérifié :** la même page RevenueCat a une catégorie « Photo & Video », à 23 % et 45 %. L'argument contre l'abonnement en sort renforcé, mais le chiffre est à corriger ou la catégorie à justifier.

**M6. Le modèle économique n'est pas chiffré.** Avec les seuils du document (2 % d'acheteurs à 9,99 €), 1 000 installations donnent 20 ventes. Avec une TVA de 20 % et une commission de 15 % (mes hypothèses), il reste environ 140 €. Ce n'est viable que si l'acquisition est presque gratuite, donc si une vidéo devient virale. **Demande :** dire clairement si le but est un projet personnel ou un revenu.

**M7. Les seuils ne sont pas mesurables avec nos promesses.** Retour au 7e jour, 50 photos le premier jour, suggestions annulées : ces mesures demandent une remontée d'usage, que « Data Not Collected » interdit en grande partie. Le document renvoie l'arbitrage à l'ingénieur, qui ne le traite pas. De plus, je ne vois pas comment l'application saurait de façon fiable qu'une photo a été restaurée depuis « Supprimés récemment ». **Demande :** mesurer pendant la bêta avec accord explicite, puis se limiter aux chiffres fournis par les stores.

**M8. Sources commerciales sur les chiffres centraux.** Le « 1 056 applications » vient d'un concurrent (signalé dans les sources, pas dans la section 1). C'est un tri automatique sur mots-clés ; seules 34 fiches ont été contrôlées une à une, dont 20 avec un prix hebdomadaire. Écrire « environ 1 000 selon un éditeur concurrent ».

**M9. La menace de Google est décrite de façon trop vague.** **Vérifié :** en novembre 2025, le tri par swipe de Google One arrivait sur Android **et iPhone**, mais pour les gros fichiers de Drive et Photos. Ce n'est donc pas une simple menace Android, ni encore un tri complet de la galerie.

### Design

**M10. La règle de suggestion se déclenche sur trop peu de choix.** Trois suppressions sur trois suffisent. **Vérifié** par calcul : une personne qui supprime ses captures une fois sur deux, au hasard, a 19 % de chances de voir la suggestion se déclencher au moins une fois en 20 choix ; à 60 %, c'est 37 %. La phrase « Noté : vous supprimez les captures d'écran » serait alors fausse. **Demande :** attendre au moins 8 à 10 choix du même type, ou formuler comme une question.

**M11. L'apprentissage se confirme lui-même.** **Vérifié :** dans la maquette, le lot fait passer les captures de 5 à 7 supprimées et les photos floues de 3 à 5. Les photos présélectionnées comptent autant que des choix spontanés. **Demande :** donner moins de poids aux validations en lot et garder un tirage au hasard.

**M12. Ce design ne peut pas afficher l'algorithme de l'ingénieur.** « Vos habitudes » a un interrupteur par type ; le modèle de l'ingénieur apprend aussi des ressemblances sans nom. La fiche le reconnaît, mais c'est le cœur du produit. **Demande :** l'écran du design devrait servir de base. Première version avec des comptages par type, ressemblance visuelle seulement si elle bat ces comptages dans l'essai de B2.

**M13. Des photos « à supprimer » peuvent rester là indéfiniment.** Les écarter ne supprime rien, et rien ne le rappelle si l'on quitte l'application avant « Vérifier ». La personne peut croire que c'est fait. **Demande :** proposer la relecture en fin de session et rappeler la liste au retour.

**M14. Le refus d'accès mène à une impasse.** « Autoriser l'accès » rouvre la demande du téléphone dans la maquette. Sur iPhone, après un refus, le système ne la réaffiche pas : il faut passer par les Réglages. Même problème sur Android après des refus répétés. **Demande :** un bouton « Ouvrir les réglages ».

## 4. Contradictions entre les documents

| Sujet | Ingénieur | Marketing | Design | Ma recommandation |
|---|---|---|---|---|
| Différence | L'apprentissage | La confiance, l'apprentissage étant déjà pris | Habitudes visibles et réversibles | Voir B3 |
| Suggestions | Mélangées, 20 à 80 % | Un lot par jour en gratuit | Lot dès 4 photos, sans limite | Voir B4 |
| Espace | « Seront libérés » | « Libérés », exact et partageable | Libéré plus tard | Formule de l'ingénieur et du design |
| Vidéos | Après la version 1 | Non mentionnées, mais cible à téléphone plein | Pas dans la maquette | Voir B5 |
| Visages | Absents | Prudence par défaut | Pas dans la maquette | Les ajouter |
| Mesure d'usage | À éviter | Cinq seuils qui en dépendent | Non traité | Bêta seulement |
| Achats, albums | Absents | Offre payante | Pas dans la maquette | Les ajouter au plan ou les retirer de l'offre |
| Message Google Photos | « À vérifier sur appareil » | « Indispensable au lancement » | Non traité | Le tester dès l'étape 0 |
| Première suggestion | Dès le premier lancement | Non précisé | Après 3 choix du même type | Commencer sans suggestion, sauf doublons groupés |
| Test Android | 12 testeurs, 14 jours | Bêta de 50 à 100 personnes | Aucun test avec une personne | Une seule bêta pour les deux besoins |

## 5. Réponses aux questions posées

**Ingénieur**
- *Poids des règles de départ :* le garder, mais le faire baisser vite quand les suggestions sont refusées. Une question au premier lancement (« Gardez-vous vos captures d'écran ? ») coûte moins cher que 200 swipes.
- *Plafond de 80 % :* acceptable, mais secondaire. Dans la simulation, la part réelle se stabilise à 66 %. Plus important : ne jamais enchaîner de longues séries de suggestions, qui poussent à valider sans regarder.
- *Android 10 et moins :* environ 11,7 % des appareils en octobre 2026, valeur que je déduis des chiffres d'[Android Authority](https://androidauthority.com/android-distribution-numbers-october-2026-3729798). Les écarter me paraît raisonnable, à condition de l'écrire.
- *`mediapipe_vision` 0.7 :* le paquet est publié par Google, mais il est très peu utilisé (environ 7 300 téléchargements au total) et sa page dit que le GPU n'a été testé que sur un seul iPhone. L'isoler derrière une interface est le bon choix. Prévoir une solution de repli **testée** dès l'étape 0.

**Marketing**
- *Paiement unique :* défendable pour un projet personnel, fragile comme activité. Voir M6.
- *Android si Google généralise :* il resterait l'explication des choix et le tri de photos non sauvegardées chez Google. C'est mince. Ne pas faire d'Android le pari principal.
- *Apprentissage perceptible ?* Pas en l'état. Pour l'utilisateur typique, le gain sur de simples règles est trop faible pour se remarquer. Il faut le montrer : un écran « ce que j'ai appris », que l'on peut corriger.

**Design**
- *« Supprimer ces 4 photos » :* trompeur. Le même mot désigne deux actions, mettre de côté puis supprimer. Écrire « Mettre ces 4 photos de côté » dans le lot et réserver « Supprimer » à la relecture.
- *Présélectionner « la plus nette » :* oui, cela pousse trop vite. Un seul toucher écarte deux photos. La plus nette n'est pas toujours la meilleure (yeux fermés, expression). La montrer comme conseil, sans rien cocher.
- *Le crayon :* à mon avis oui, grâce aux mots et aux symboles. Seul un test avec des personnes peut le confirmer.
- *Lot après une quinzaine de choix :* trop tôt. Je l'ai obtenu après 14 étapes, avec 5 captures et 3 photos floues comme seules preuves. Voir M10.

## 6. Points mineurs

- Marketing : « 45 % chez les 18-24 ans, le plus haut » cohabite avec « 49 % » au total. Un groupe maximal ne peut pas être sous la moyenne si la question est la même ; l'article ne l'explique pas. Retirer l'un des deux.
- Marketing : le site de Flic dit « no weekly plans », sa fiche App Store liste 9,99 $ par semaine. Signaler le conflit.
- Ingénieur : l'étude Ceroni [20] porte sur les photos à **garder** et ne compare pas petit et gros modèle. Elle soutient la personnalisation, pas le choix d'un petit modèle.
- Ingénieur : le brevet de Gen Digital (US 11449542) semble plus proche de notre fonction que ceux de Match : score de qualité et historique des choix de l'utilisateur. Sa revendication 1 semble viser les 5 % de photos les moins bonnes, ce qui la limite peut-être. À faire lire par un juriste avant une sortie aux États-Unis.
- Design : « 30 jours » est affiché partout, alors que la durée Android est fixée par le système. Déjà signalé dans la fiche, à corriger avant tout test sur Android.
- Tous : l'ingénieur tutoie dans ses exemples de raisons, le marketing et le design vouvoient. Garder le vouvoiement.

## 7. Ordre de travail proposé

1. Trancher la cible et l'offre (B4, B5, M6). C'est le choix du porteur du projet.
2. Tester Flic et EASY (B3). En parallèle, corriger la relecture (B6) et montrer la maquette à cinq personnes.
3. Étape 0 technique, en ajoutant Google Photos, iCloud et la solution de repli.
4. Mesurer les signaux et l'empreinte sur de vraies photos étiquetées (M1, M2).
5. Seulement ensuite, construire suggestions et apprentissage, avec B1 et la comparaison de B2.

## Vérifications

Maquette : parcours joué automatiquement dans Chrome, sans animation, en supprimant captures, photos floues et papiers. Règle de suggestion : `verifications/seuil_suggestion.py`.

Simulation : `verifications/verif_simulation.py` (30 tirages pour la séparation, 60 pour les règles seules). Il relance la simulation de l'ingénieur sans la modifier. Mes 79 % à la première ligne, contre 80 % chez lui, viennent du nombre de tirages.

Pages ouvertes : [règles Apple](https://developer.apple.com/app-store/review/guidelines/), [Apple, supprimer des photos](https://support.apple.com/104967), [Flic, site](https://www.getflic.com/), [Flic, App Store](https://apps.apple.com/us/app/flic-ai-photo-video-cleaner/id918263212), [EASY](https://apps.apple.com/us/app/easy-photo-cleaner-organizer/id1390326774), [RevenueCat](https://www.revenuecat.com/blog/growth/average-subscription-renewal-rates-by-app-category), [Pixtide](https://pixtide.com/guides/swipe-to-delete-photos-apps), [Popsa](https://www.digitalinformationworld.com/2026/07/study-finds-70-of-smartphone-photos-are.html), [Google One](https://www.androidpolice.com/google-one-new-swipe-storage-ui/), [mediapipe_vision](https://pub.dev/packages/mediapipe_vision), [brevet US 11449542](https://patents.google.com/patent/US11449542), [Ceroni et al.](https://dl.photoprism.app/pdf/publications/20150701-Ceroni_Selection_Models_for_Personal_Photo_Collections.pdf). Certaines étaient des copies enregistrées entre novembre et décembre 2026.
