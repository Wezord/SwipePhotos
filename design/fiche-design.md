# Fiche design : proposition

24 décembre 2026. Version 7 : corrections après les essais avec vidéos (trois personnes simulées). Elle suit aussi les critiques v1 et v2, le test de l'agent candide et dix essais simulés (quatre du candide, six du critique).

**But du projet :** libérer de la place sur le téléphone. Photos d'abord ; les vidéos sont proposées ensuite.

## 1. Le principe

Faire de la place, un geste par photo, et rien ne disparaît par surprise. À gauche, la photo va dans une liste « à supprimer ». À droite, elle reste. La vraie suppression se fait une seule fois, en lot, après relecture.

L'étude marketing place la peur de se tromper parmi les principales plaintes. L'architecture impose de toute façon une confirmation du téléphone. Les deux mènent au même parcours.

## 2. Le parcours

| Étape | Ce que voit la personne | Pourquoi |
|---|---|---|
| Accueil | Une photo barrée, une photo entourée, un bouton | Le geste se comprend avant de lire |
| Accès aux photos | La demande du téléphone, avec accès partiel ou refus | Les trois réponses mènent à un écran utile |
| Tri | Une photo entière, jamais recadrée | On ne juge pas une photo coupée |
| Photos presque identiques | Les 3 ensemble, « semble la plus nette » en conseil, **rien de coché** | Des avis sur Swipewipe regrettent de ne pas pouvoir comparer [1] |
| Suggestion | « Vous avez écarté 3 captures d'écran sur 3 » | La raison est vérifiable |
| Question | « Voulez-vous être averti quand une photo ressemble à celles-ci ? » | L'application demande avant de conclure |
| Lot de suggestions | Un lien « Les voir », jamais un écran imposé. Validation possible après avoir tout fait défiler | Gagner du temps sans valider à l'aveugle |
| Relecture | Photos entières, croix rouge sur celles qui partent, bouton écrit « Garder » sous chacune. Toucher la photo l'agrandit | Dernier filet avant la suppression. Le bouton « Supprimer » n'apparaît qu'après avoir tout fait défiler |
| Avertissement iCloud, iPhone seulement | « Ces photos partiront aussi de vos autres appareils », avant la première suppression | L'application écrit « si vous utilisez Photos iCloud ». Un rappel figure dès l'accueil et dans la relecture. L'étape revient tant qu'aucune suppression n'a abouti, et « Revoir la liste » ramène à la relecture |
| Avertissement sauvegarde, Android seulement | « Vos photos sont-elles sauvegardées ? », avant la première suppression, puis avant celle des vidéos | Texte repris de l'application 0.3.1. Il revient tant qu'aucune suppression n'a abouti |
| Bilan | « Étape 1 faite », puis « Étape 2 : libérer la place ». Un lien à part, « Retrouver une photo regrettée » | La place n'est pas libérée tant que la corbeille est pleine |
| Vidéos, Android | Proposées après une première suppression confirmée ou quand toutes les photos sont triées. Détail en section 5 bis | Les photos d'abord, puis ce qui pèse le plus |
| Vidéos, iPhone | Une ligne « Bientôt », sans bouton | Ne rien proposer qui n'existe pas |
| Vos photos | Compteur de place, rappel de la liste en attente, les plus lourdes d'abord, tri par mois | Une galerie de 5 000 photos se trie par morceaux |
| Vos habitudes | Ce que l'application a retenu, avec un interrupteur par type | L'apprentissage est visible et réversible |

## 3. Compter la place honnêtement

Le compteur a deux cases, **à vérifier** et **dans la corbeille**, séparées pour les photos et les vidéos. Dessous, **un seul total libéré**, photos et vidéos ensemble, affiché seulement quand il existe. Après une suppression définitive, l'écran donne d'abord le gain de cette fois, puis ce total. La place n'est jamais annoncée comme libérée tant que les photos sont dans la corbeille.

| | Android | iPhone |
|---|---|---|
| Récupérer la place | « Supprimer définitivement », irréversible, jamais mis en avant. Les photos concernées sont montrées avant, chacune avec « Reprendre », qui la remet dans la galerie | Guide pour vider « Supprimés récemment » |
| Total libéré | Après une suppression définitive confirmée | N'existe pas : l'application ne peut pas le vérifier |

**Tailles :** toujours « environ », tant que le poids annoncé par l'iPhone n'est pas vérifié (critique v2, C3).

La maquette joue la version Android, ou iPhone si on l'ouvre sur un iPhone. Un bouton en bas de « Vos photos » permet de passer de l'une à l'autre. Règles tirées de l'architecture, version 2.

## 4. Rendre l'apprentissage visible

1. **Au début**, aucune suggestion.
2. **Quand un type est presque toujours supprimé**, l'application demande si elle peut le signaler. Un refus coupe ces suggestions.
3. **Après un oui**, chaque photo de ce type porte sa suggestion et sa raison. Une seule photo gardée n'arrête pas les suggestions.
4. **À partir de 4 photos semblables**, un lien propose de les voir ensemble.
5. **Accepter un lot ne compte pas** dans l'apprentissage, pour qu'il ne se confirme pas lui-même. **Garder une photo suggérée compte.**

6. **Jamais suggérées :** les captures de moins de 30 jours (seuil à tester) et les images où un code QR est visible. L'application dit pourquoi elle s'abstient.
7. **Composition, règle de l'ingénieur :** sur 8 photos, 2 au hasard et 5 suggestions au plus, jamais plus de 3 d'affilée. Le reste va des plus récentes aux plus anciennes. Le lot, ouvert à la demande, échappe à cette règle. Une photo tirée au hasard ne porte jamais de suggestion et ne figure dans aucun lot.
8. **Tri d'un mois :** les 2 photos au hasard sur 8 sont tirées dans le mois en cours.
9. **« Les plus lourdes d'abord »** reste un choix de la personne, avec la même part de hasard.

**Maquette simplifiée :** une photo sur quatre est tirée au hasard et expliquée à l'écran, avec 3 suggestions d'affilée au plus. Le plafond de 5 sur 8 n'y est pas appliqué.

**Seuil :** la maquette pose la question après 3 choix, pour qu'on la voie vite, et le dit. Dans l'application, il en faut 8 du même type. Le comptage de la maquette n'est pas l'algorithme de l'ingénieur, et les types y sont étiquetés à la main.

## 5. Identité visuelle

> **Remplacé le 26 décembre 2026.** Le porteur du projet refuse le crayon et les couleurs vives. Identité en vigueur : `anti-ia/regles.md`, sections 1 et 2. La suite est gardée pour l'historique.

**L'idée : le crayon bicolore rouge et bleu**, celui des corrections sur papier. Rouge on barre, bleu on entoure. Il sert de bouton double en bas de l'écran, et ses traits se dessinent sur la photo pendant le geste.

| Élément | Choix |
|---|---|
| Supprimer | Rouge `#cf2318`, une croix, toujours à gauche |
| Garder | Bleu `#1b48c4`, un cercle, toujours à droite |
| Fond | Blanc `#ffffff` ; sombre `#161719` selon le réglage du téléphone |
| Texte | `#17181a` ; secondaire `#595d63` |
| Police | Schibsted Grotesk (Google Fonts) |
| Titres / texte / petit texte | 32 / 16 / 14 px |
| Ton | Vouvoiement, phrases courtes, un verbe sur chaque bouton |

Le bleu remplace le vert habituel : le couple rouge et vert se distingue mal en cas de daltonisme. La forme (croix ou cercle) dit la même chose que la couleur.

## 5 bis. Les vidéos, sur Android

Mêmes gestes, mêmes écrans, mot « vidéo ». **La file, la liste à vérifier et la corbeille des vidéos sont séparées de celles des photos.** Seul le total libéré est commun. Aucune suggestion.

| Étape | Ce que voit la personne |
|---|---|
| Proposition | Un encadré « Et vos vidéos ? » sur le bilan, sous l'étape en cours, ou à la fin du tri des photos. « Libérer la place » reste le bouton principal |
| Écran « Trier aussi vos vidéos ? » | « Ajouter mes vidéos » ou « Pas maintenant ». Après « Pas maintenant », aucune relance : une simple ligne reste dans « Vos photos », juste sous « Continuer le tri » |
| Accès | La demande du téléphone, si elle s'affiche. Tout, une partie ou rien |
| Refus | « Continuer avec les photos » d'abord, « Ouvrir les réglages » ensuite. Rien ne change pour les photos |
| Accès partiel | Seules les vidéos choisies sont triées. « Choisir d'autres vidéos » reste dans « Vos vidéos » |
| Tri | Poids et durée en titre, les plus lourdes d'abord. Image fixe avec un bouton de lecture |
| Lecteur | Plein écran au toucher. Pause, position, son coupé au départ, « Supprimer » et « Garder » sur place |
| Relecture et corbeille | Durée et poids sur chaque vignette, toujours deux colonnes, lecture au toucher |
| Vos vidéos | Compteur, liste en attente, reprise du tri, vidéos gardées que l'on peut changer |

## 6. Règles pour le développement

- **Seuil du geste :** 95 px, ou un mouvement rapide d'au moins 36 px. En dessous, la photo revient. À régler sur de vrais téléphones.
- **Boutons équivalents au geste :** tout est faisable sans glisser. Zones de toucher d'au moins 44 px.
- **Annuler :** un toucher, sans limite dans la session. S'arrête à la suppression réelle.
- **Animations :** coupées si le téléphone demande de les réduire.
- **Retour Android :** un geste depuis le bord de l'écran déclenche le retour du système. La photo laisse 18 px de marge ; à tester avec de vraies personnes.
- **Question sur les suggestions :** elle s'ouvre avec la photo suivante, jamais pendant un geste. Ses deux boutons ont le même poids et attendent 0,7 seconde.
- **« Écarter » :** mettre dans la liste à supprimer. « Supprimé » ne s'écrit que si le téléphone a confirmé.
- **« Garder » :** seulement quand la photo reste dans la galerie. Jamais dans la corbeille, où l'on écrit « Reprendre » ou « Laisser dans la corbeille ».
- **Mots réservés :** « libérer » pour la place, « récupérer » ou « retrouver » pour une photo. La croix rouge veut toujours dire supprimer.
- **Refus de la confirmation système :** retour à la relecture, liste intacte.

## 7. Pas encore dans la maquette

- **Durée de corbeille :** la maquette écrit « en général au bout de 30 jours » sur Android. La documentation Android parle d'un délai fixé par le système [2] ; Google Files annonce 30 jours [3]. Mieux : afficher la date donnée par le téléphone.
- **Vidéos sur iPhone :** pas dessinées, la ligne « Bientôt » y reste.
- **Vraies vidéos :** la lecture est simulée avec deux images fixes. Chargement, vidéo illisible et vidéo stockée en ligne ne sont pas dessinés.
- **Relecture de très longues listes :** les vignettes passent à trois colonnes dès 9 photos. Pour plusieurs centaines, prévoir une relecture par type.
- **Fin de session :** le rappel existe dans « Vos photos », pas encore de notification.
- **Favoris jamais suggérés, visages traités avec prudence** (demande du marketing).
- **Suggestions par ressemblance visuelle** et part de photos au hasard (architecture, section 5). L'écran « Vos habitudes » devra les expliquer sans jargon.
- **Une très grande galerie :** chargement, analyse en cours, découpage en paquets.
- Albums, carte de partage, écran de paiement, icône.
- **Nom :** « Swipe Photo » est provisoire. Le marketing conseille d'éviter « Swipe ».

## 8. Réponses à la critique v1

| Point | Réponse |
|---|---|
| B6, relecture | Corrigé : photos entières, croix dans le coin, agrandissement, validation du lot après défilement |
| B1, doublons | Rien n'est coché d'avance. « N'en garder aucune » reste possible, mais c'est un choix explicite |
| M10, seuil trop bas | Une question remplace l'affirmation, et 8 choix minimum dans l'application |
| M11, auto-confirmation | Les lots ne comptent plus |
| M12, habitudes | L'écran par type reste la base |
| M13, liste oubliée | Rappel en tête de « Vos photos » |
| M14, refus d'accès | Bouton « Ouvrir les réglages » |
| « Mettre de côté » pour le lot | **Non suivi :** l'expression peut se comprendre comme « garder ». Le bouton dit « Ajouter 4 photos à la liste » |

### Réponses à la critique v2

| Point | Réponse |
|---|---|
| C2, règles communes | Suivies : 8 choix puis la question, lot à la demande, choix en lot non comptés, 2 photos sur 8 au hasard, « Passer » |
| C3, poids peu fiable | « Environ » partout, tailles arrondies |
| C4, billet de train suggéré | Corrigé : captures récentes et codes QR exclus |
| Relecture finale sans défilement | Corrigé : même règle que pour le lot |
| Suppression définitive sans voir les photos | Corrigé : grille affichée, chaque photo peut rester dans la corbeille |
| « Ne sont envoyées nulle part » | Phrase gardée. À retirer si un outil de mesure est ajouté, même en bêta |

### Réponses aux essais simulés de la version 4

| Point | Réponse |
|---|---|
| Geste perdu quand la question s'ouvre | Corrigé. 23 gestes rapides simulés, aucun perdu |
| Avertissement iCloud absent après un refus, et trop tardif | Corrigé, avec un rappel dès l'accueil |
| Photo regrettée sans solution | Écran « Retrouver une photo », séparé de la suppression définitive |
| Croix rouge ambiguë | Corrigé partout |
| « J'ai terminé » sans effet sur iPhone | L'accueil écrit « Vous avez indiqué avoir vidé l'album », sans annoncer de place libérée |
| « Voir la suite » bloqué | Non reproduit. Le défilement est maintenant immédiat, et le bouton ne peut plus rester sans effet |
| Tri d'un mois | Compteur du mois, photo passée en fin de mois, annulation limitée au mois |

### Réponses au test de l'agent candide

| Remarque | Réponse |
|---|---|
| Impossible d'agrandir | Défaut réel : au doigt, l'agrandissement se refermait aussitôt. Corrigé, et ajouté dans toutes les grilles |
| Où vont mes photos ? | Dit sur l'accueil, avant la demande d'accès. **Vrai seulement si l'application n'a ni serveur ni outil de statistiques** |
| Suppression déjà cochée | Plus rien n'est coché |
| Photo gardée introuvable | Un mois déjà trié se rouvre, et chaque choix peut être changé |
| Phrases fausses dans « Vos habitudes » | Corrigées |
| Annonce invisible | Remplacée par une question, toujours affichée |
| Ordre qui paraît aléatoire | Les plus récentes d'abord, tirages au hasard signalés, avec le nombre restant |
| Un mois déborde sur un autre | Écran de pause à la fin du mois |
| Pas de « je ne sais pas » | Lien « Passer » : la photo revient à la fin et ne compte pas |

### Réponses aux essais simulés avec vidéos

| Remarque | Réponse |
|---|---|
| Rien sur Google Photos | Corrigé : avertissement de l'application 0.3.1 repris |
| « Garder » dans la corbeille ne garde pas | Corrigé autrement : « Reprendre » remet la photo dans la galerie, comme dans l'application. Un bouton « Laisser dans la corbeille » sous chaque photo n'aurait sauvé aucune photo ; il existe en bas, pour toute la liste |
| Vidéos trop basses | Corrigé : sous « Continuer le tri », sur une ligne discrète |
| « Supprimé » fait peur pendant le tri | Corrigé : « écarté » |
| Place libérée difficile à suivre | Corrigé : gain de cette fois, puis un seul total. Rien ne s'affiche à zéro |

## 9. À reprendre par l'ingénieur

1. Enregistrer chaque choix tout de suite. L'annulation remonte dans la session, et dans le mois si l'on trie un mois.
2. Ouvrir la question sur les suggestions entre deux photos, jamais pendant un geste.
3. Exclure des suggestions et des lots : photos au hasard, captures de moins de 30 jours, codes QR visibles.
4. Compter une suggestion gardée, pas un lot accepté.
5. iPhone : considérer l'avertissement iCloud comme vu seulement après une suppression réussie.
6. Séparer les états : à vérifier, dans la corbeille, libéré. « Libéré » n'existe que sur Android, après une suppression définitive confirmée.
7. Exiger d'avoir vu toute la liste avant « Supprimer » et « Supprimer définitivement ».

### Vidéos, Android

8. Demander l'accès aux vidéos seulement après « Ajouter mes vidéos ». Android peut l'accorder sans rien afficher : notre écran doit suffire à lui seul.
9. Un refus ne retire rien aux photos. L'écran de refus mène aux réglages.
10. Accès partiel : rouvrir le choix du téléphone depuis « Choisir d'autres vidéos ».
11. Séparer la file, l'historique d'annulation, la liste à vérifier et la corbeille. Une demande de suppression ne contient que des photos ou que des vidéos.
12. Trier par poids réel du fichier. Afficher en Go à partir de 1 000 Mo.
13. Exclure les vidéos de l'apprentissage, des suggestions, des lots et du tri par mois.
14. Lecteur : ouvert au toucher, son coupé, arrêté dès qu'un choix est fait ou que l'écran se ferme, puis mémoire libérée. La barre de position reste hors de la zone du geste.
15. Afficher la proposition seulement après une suppression confirmée, ou à la fin des photos. Enregistrer « Pas maintenant » pour ne plus relancer.
16. Remplacer « Bientôt » dans « Vos photos » par « Ajouter mes vidéos », puis par l'état du tri des vidéos.

### Version 7, à changer dans l'application 0.3.1

17. Écrire « écarté » à la place de « supprimé » dans la suggestion, la question et « Vos habitudes » : « Vous avez écarté 3 captures sur 3 », « Écartées : 3. Gardées : 1. »
18. Corbeille : remplacer « après un délai » par « en général au bout de 30 jours », ou par la date réelle. Ajouter le mot « Reprendre » à côté de la flèche, et « Laisser dans la corbeille » en bas.
19. « Vos photos » : placer la ligne des vidéos juste sous « Continuer le tri », ou en premier après les états si cette ligne n'existe pas.
20. Après une suppression définitive : « Environ 82 Mo libérés cette fois », puis « Environ 3 Go libérés en tout, photos et vidéos ensemble ».
21. Remplacer les deux lignes « Libéré » par ce total commun, masqué tant qu'il vaut zéro.
22. L'avertissement Google Photos est déjà en place. Rien à changer.

## 10. Ce qui a été vérifié

Version 7 : parcours photos rejoués sur Android et iPhone, et parcours vidéos sur Android (accès total, partiel, refus, réglages, « Pas maintenant », lecture, pause, position, annulation, relecture, corbeille, reprise, avertissement, totaux), joués automatiquement dans Chrome, écran de 360 px de large (393 px en version 2), au doigt simulé et par les boutons. **Pas encore testé sur un vrai téléphone ni par une personne.**

## Sources

1. [Avis sur Swipewipe, JustUseApp](https://justuseapp.com/en/app/1583884012/swipewipe/reviews)
2. [Accéder aux médias partagés, Android](https://developer.android.com/training/data-storage/shared/media)
3. [Corbeille de Google Files, aide Google](https://support.google.com/files/answer/10607740?hl=en)

Photos d'exemple : Flickr, licence CC BY 2.0, auteurs et liens dans `maquette/CREDITS.md`. Les captures, tickets et papiers sont fictifs.
