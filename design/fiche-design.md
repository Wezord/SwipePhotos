# Fiche design : proposition

26 décembre 2026. Version 8 : style sobre, clair et sombre (`anti-ia/regles.md`), photos semblables commentées, rangement dans un dossier. Versions 8.1 et 8.2 : tutoriel, avec l'essai du rangement. Elle suit aussi les critiques v1 et v2, le test de l'agent candide et dix essais simulés (quatre du candide, six du critique).

**But du projet :** libérer de la place sur le téléphone. Photos d'abord ; les vidéos sont proposées ensuite.

## 1. Le principe

Faire de la place, un geste par photo, et rien ne disparaît par surprise. À gauche, la photo va dans une liste « à supprimer ». À droite, elle reste. La vraie suppression se fait une seule fois, en lot, après relecture.

L'étude marketing place la peur de se tromper parmi les principales plaintes. L'architecture impose de toute façon une confirmation du téléphone. Les deux mènent au même parcours.

## 2. Le parcours

| Étape | Ce que voit la personne | Pourquoi |
|---|---|---|
| Accueil | Une photo qui tombe dans la corbeille, « On garde ou on jette ? », « Essayer le geste » ou « Montrer mes photos » | Le sujet se comprend avant de lire |
| Essai du geste, facultatif | Trois dessins : le flou à gauche, le net à droite, puis un à ranger dans un dossier. Détail en section 5 quinquies | Le geste s'apprend en le faisant, sans risque pour les vraies photos |
| Accès aux photos | La demande du téléphone, avec accès partiel ou refus | Les trois réponses mènent à un écran utile |
| Tri | Une photo entière, jamais recadrée | On ne juge pas une photo coupée |
| Photos semblables | Une par une, avec le même geste, et un commentaire sur chacune. « Voir les 3 ensemble » pour comparer. **Rien de choisi d'avance.** Détail en section 5 ter | Des avis sur Swipewipe regrettent de ne pas pouvoir comparer [1] |
| Suggestion | « Celle-ci aussi ? Vous avez écarté 3 captures d'écran sur 3. » | La raison est vérifiable |
| Question | « Vous signaler les captures d'écran à supprimer ? » | L'application demande avant de conclure |
| Suggestions réunies | « Celles-ci aussi ? » : un lien, jamais un écran imposé. **Rien de choisi d'avance** : chaque photo s'écarte par un toucher | Gagner du temps sans valider à l'aveugle |
| Relecture | Photos entières, petite corbeille sur celles qui partent, bouton écrit « Garder » sous chacune. Toucher la photo l'agrandit | Dernier filet avant la suppression. Le bouton « Supprimer » n'apparaît qu'après avoir tout fait défiler |
| Avertissement iCloud, iPhone seulement | « Ces photos partiront aussi de vos autres appareils », avant la première suppression | L'application écrit « si vous utilisez Photos iCloud ». Un rappel figure dès l'accueil et dans la relecture. L'étape revient tant qu'aucune suppression n'a abouti, et « Revoir la liste » ramène à la relecture |
| Avertissement sauvegarde, Android seulement | « Vos photos sont-elles sauvegardées ? », avant la première suppression, puis avant celle des vidéos | Texte repris de l'application 0.3.1. Il revient tant qu'aucune suppression n'a abouti |
| Bilan | « Étape 1 faite », puis « Étape 2 : libérer la place ». Un lien à part, « Retrouver une photo regrettée » | La place n'est pas libérée tant que la corbeille est pleine |
| Vidéos, Android | Proposées après une première suppression confirmée ou quand toutes les photos sont triées. Détail en section 5 bis | Les photos d'abord, puis ce qui pèse le plus |
| Vidéos, iPhone | Une ligne « Bientôt », sans bouton | Ne rien proposer qui n'existe pas |
| Vos photos | Les photos écartées en tête, puis la reprise du tri, le rangement, le tri par mois | Une galerie de 5 000 photos se trie par morceaux |
| Vos habitudes | Un décompte en cases, écartées et gardées, et un bouton « Ne plus me les signaler » | L'apprentissage est visible et réversible |
| Ranger dans un dossier, en option | À droite la photo ira dans le dossier choisi, à gauche elle reste où elle est. Détail en section 5 quater | Demande du porteur du projet |

## 3. Compter la place honnêtement

La liste **à supprimer** est montrée avec ses photos et son poids. La place **dans la corbeille** s'affiche à part, seulement quand elle existe. Photos et vidéos sont séparées. Dessous, **un seul total libéré**, photos et vidéos ensemble, affiché seulement quand il existe. Après une suppression définitive, l'écran donne d'abord le gain de cette fois, puis ce total. La place n'est jamais annoncée comme libérée tant que les photos sont dans la corbeille.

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
4. **À partir de 4 photos à signaler**, un lien propose de les voir ensemble.
5. **Chaque photo écartée dans cette liste est un choix à part.** Aucun bouton n'accepte tout. Les choix faits dans cette liste ou dans un groupe de photos semblables ne comptent pas dans les habitudes. Règle de l'application 0.3.11 ; la maquette 8 compte encore ceux de la liste.

6. **Jamais suggérées :** les captures de moins de 30 jours (seuil à tester) et les images où un code QR est visible. L'application dit pourquoi elle s'abstient.
7. **Composition, règle de l'ingénieur :** sur 8 photos, 2 au hasard et 5 suggestions au plus, jamais plus de 3 d'affilée. Le reste va des plus récentes aux plus anciennes. La liste réunie, ouverte à la demande, échappe à cette règle. Une photo tirée au hasard ne porte jamais de suggestion et ne figure dans aucun lot.
8. **Tri d'un mois :** les 2 photos au hasard sur 8 sont tirées dans le mois en cours.
9. **« Les plus lourdes d'abord »** reste un choix de la personne, avec la même part de hasard.

**Maquette simplifiée :** une photo sur quatre est tirée au hasard et expliquée à l'écran, avec 3 suggestions d'affilée au plus. Le plafond de 5 sur 8 n'y est pas appliqué.

**Seuil :** la maquette pose la question après 3 choix, pour qu'on la voie vite, et le dit. Dans l'application, il en faut 8 du même type. Le comptage de la maquette n'est pas l'algorithme de l'ingénieur, et les types y sont étiquetés à la main.

## 5. Identité visuelle

**Le symbole : une photo tombe dans la corbeille.** Choix du porteur du projet, 26 décembre 2026. Le crayon et le jaune des versions 1 à 7 sont abandonnés. Règles complètes : `anti-ia/regles.md`, sections 1 à 3.

| Élément | Clair | Sombre |
|---|---|---|
| Fond | `#ffffff` | `#161719` |
| Texte / secondaire | `#17181a` / `#595d63` | `#f3f3f1` / `#a9adb3` |
| Bouton neutre, fond de vignette | `#edeeef` | `#2a2c30` |
| Action principale | bleu nuit `#24435c`, texte blanc | bleu ciel `#9cc3dc`, texte `#17181a` |
| Ce qui supprime vraiment | brique `#c2473d` | brique `#c2473d` |
| Tour d'une photo gardée | `#3e6e94` | `#6f9fc4`, plus clair pour rester visible |

**La brique ne sert que sur deux boutons :** « Supprimer 9 photos » et « Supprimer définitivement ». « Vérifier la liste » ne supprime rien, il reste bleu.

**Les mêmes signes partout :**

| Signe | Sens | Où |
|---|---|---|
| Photo assombrie, corbeille blanche | Écartée | Geste, bande et grille des photos semblables, suggestions |
| Photo claire, coche dans un disque blanc | Gardée | Geste, bande, grilles |
| Petite corbeille dans le coin, photo claire | Partira à la confirmation | Relecture, où il faut encore bien voir la photo |
| Dossier dans un disque blanc | Ira dans le dossier | Rangement |

**Icônes :** `icones/`, dessinées avec la corbeille : formes pleines aux coins arrondis, détails découpés, traits de 2,6 sur 24. « Vos photos » est une photo devant une autre, « Annuler » une flèche de retour. Le blanc des fichiers représente la couleur du fond.

Police Schibsted Grotesk, titres de 34 px, texte de 16, petit texte de 14. Coins de 8 px pour les boutons, 2 pour les photos. Vouvoiement, un verbe sur chaque bouton.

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

## 5 ter. Les photos semblables

1. **Une par une d'abord**, avec le geste et les boutons du tri. Une bande montre tout le groupe : la photo en cours, celles écartées, celles gardées. Toucher une vignette y va directement.
2. **« Voir les 3 ensemble »** ouvre la grille. On touche celles que l'on garde. Dès la première, les autres s'assombrissent : on voit ce qui va partir avant de toucher « Garder 1, écarter 2 ». Un bouton dans le coin agrandit.
3. **Un commentaire par photo**, demandé par le porteur du projet. Mot court dans la grille, phrase avec la raison quand la photo est seule.

| Constat mesuré | Dans la grille | Photo seule |
|---|---|---|
| Première pour la netteté seulement | La plus nette | La plus nette des 3. |
| Première sur l'ensemble des mesures | La meilleure | La meilleure des 3 : nette et bien éclairée. |
| Netteté proche de la première | Nette aussi | Nette aussi, un peu moins que la première. |
| Nettement plus floue | Floue | La plus floue des 3. |
| Nettement plus sombre ou plus claire | Plus sombre, Trop claire | Plus sombre que les deux autres. |
| Visage aux yeux fermés, si l'application sait le voir | Yeux fermés | Une personne a les yeux fermés. |
| Aucun écart net | rien | Les 3 se valent. |

**« La meilleure » s'écrit toujours avec sa raison**, et une seule fois par groupe. Sans écart net, aucune photo n'est désignée. Le commentaire ne choisit rien et ne dit jamais de supprimer. Il décrit l'image, pas sa cause : « floue », pas « vous avez bougé ».

## 5 quater. Ranger dans un dossier, sur Android

En option, depuis « Vos photos ». Le tri garder ou supprimer reste le parcours principal.

| Étape | Ce que voit la personne |
|---|---|
| Choix du dossier | Les dossiers du téléphone avec leur dernière photo, et « Nouveau dossier » |
| Rangement | Le dossier en titre : « Vers « Vacances » ». À droite, « Déplacer ». À gauche, « Laisser ici ». Annulation sans limite |
| Vérification | Toutes les photos à déplacer. « Laisser ici » en retire une |
| Confirmation | Celle du téléphone, une seule fois pour toute la liste. Un refus laisse la liste intacte |
| Fin | « 4 photos dans « Vacances » », puis continuer ou choisir un autre dossier |

- **Aucune corbeille dans ce mode**, ni photo assombrie : à gauche, rien ne disparaît. C'est la différence à ne pas brouiller avec le tri.
- **Ranger ne libère pas de place**, et l'écran le dit.
- Une photo laissée n'est plus proposée pour ce dossier, mais elle l'est pour les autres. Ranger ne remplace pas le tri et ne compte pas dans les habitudes.
- Une photo écartée ou dans la corbeille n'est pas proposée.
- **iPhone :** non dessiné. À vérifier, car un album y range sans déplacer.

## 5 quinquies. Le tutoriel

Demande du porteur du projet : simple, rapide, et toutes les options. Trois morceaux, pour ne rien faire lire d'un bloc.

1. **L'essai du geste**, depuis l'accueil, avant la demande d'accès. Deux gestes sur la photo dessinée de l'icône, floue puis nette. **Puis le rangement :** on touche un dossier d'exemple et on y glisse un dessin de bateau. Un geste dans le mauvais sens ne compte pas et rappelle le bon côté. Puis un écran de quatre lignes : la liste, « Annuler », « Passer », et où trouver le rangement. « Passer » en haut permet de sortir à tout moment.
2. **Quatre conseils au bon moment**, une seule fois chacun, à la place de la barre du bas : première photo écartée, premier groupe de photos semblables, première suggestion, et « Des photos à ranger ? » après cinq photos gardées, avec un lien « Ranger ». Ils n'arrêtent rien et partent au choix suivant.
3. **« Comment trier »**, en bas de « Vos photos » : une phrase par option, et deux essais à refaire, « Trier » et « Ranger ». Le second finit sur « Ranger mes photos ».

**Le rangement se trouve aussi** dans « Vos photos », juste sous le tri, avec l'icône du dossier, et sur l'écran de fin du tri. Sur iPhone, où il n'existe pas, l'essai s'arrête après deux dessins.

| Option | Phrase |
|---|---|
| Annuler | En haut du tri. Le dernier choix est défait, puis celui d'avant. |
| Passer | Vous hésitez ? La photo reviendra à la fin. |
| Photos semblables | Un mot peut dire laquelle est la plus nette. Il ne tient pas compte des visages ni des yeux fermés. Vous gardez celles que vous voulez. |
| Celle-ci aussi ? | Quand vous écartez souvent le même genre de photo, les suivantes vous sont signalées. |
| Vidéos | À ajouter quand vous voulez. Les plus lourdes passent d'abord. |
| Ranger dans un dossier | Dans « Vos photos ». Vous choisissez un dossier, puis la photo y va à droite et reste ici à gauche. |
| Supprimer | Vous relisez la liste, puis vous confirmez. La place se libère quand la corbeille est vidée. |

## 5 sexies. L'ordre et la période

Sous la photo, à côté de « Passer », deux boutons de texte, pour les photos seulement :

- **« Mélanger »** fait passer les photos dans le désordre. Le même bouton dit ensuite « Par date » et revient à l'ordre, autour de la photo affichée. Des photos prises à moins de deux minutes d'écart se suivent encore.
- **« Période »** ouvre la liste des années, puis des mois, avec le nombre de photos à trier. Le bouton porte ensuite le nom de la période, « Août 2025 » : la personne voit toujours qu'elle ne trie pas toute sa galerie.

Une période finie ne dit jamais « Tout est trié » seul : elle annonce ce qui reste ailleurs. Sans rien choisir, chaque ouverture commence à un moment au hasard, puis remonte le temps. Ordre et période s'oublient à la fermeture : rien de nouveau n'est gardé sur le téléphone.

Les deux boutons disparaissent dès qu'une photo d'un groupe a été glissée, car ses choix ne sont pas encore enregistrés.

## 6. Règles pour le développement

- **Seuil du geste :** 95 px, ou un mouvement rapide d'au moins 36 px. En dessous, la photo revient. À régler sur de vrais téléphones.
- **Boutons équivalents au geste :** tout est faisable sans glisser. Zones de toucher d'au moins 44 px.
- **Annuler :** un toucher, sans limite dans la session. S'arrête à la suppression réelle.
- **Animations :** coupées si le téléphone demande de les réduire.
- **Retour Android :** un geste depuis le bord de l'écran déclenche le retour du système. La photo laisse 18 px de marge ; à tester avec de vraies personnes.
- **Question sur les suggestions :** elle s'ouvre avec la photo suivante, jamais pendant un geste. Ses deux boutons ont le même poids et attendent 0,7 seconde.
- **« Écarter » :** mettre dans la liste à supprimer. « Supprimé » ne s'écrit que si le téléphone a confirmé.
- **« Garder » :** seulement quand la photo reste dans la galerie. Jamais dans la corbeille, où l'on écrit « Reprendre » ou « Laisser dans la corbeille ».
- **Mots réservés :** « libérer » pour la place, « récupérer » ou « retrouver » pour une photo. La corbeille veut toujours dire supprimer.
- **Refus de la confirmation système :** retour à la relecture, liste intacte.

## 7. Pas encore dans la maquette

- **Durée de corbeille :** la maquette écrit « en général au bout de 30 jours » sur Android. La documentation Android parle d'un délai fixé par le système [2] ; Google Files annonce 30 jours [3]. Mieux : afficher la date donnée par le téléphone.
- **Vidéos sur iPhone :** pas dessinées, la ligne « Bientôt » y reste.
- **Vraies vidéos :** la lecture est simulée avec deux images fixes. Chargement, vidéo illisible et vidéo stockée en ligne ne sont pas dessinés.
- **Relecture de très longues listes :** les vignettes passent à trois colonnes dès 9 photos. Pour plusieurs centaines, prévoir une relecture par type.
- **Fin de session :** le rappel existe dans « Vos photos », pas encore de notification.
- **Favoris jamais suggérés, visages traités avec prudence** (demande du marketing).
- **Recherche de suggestions en cours** : la phrase de la branche `ia` (« 120 photos regardées sur 800 ») reste à placer sous le titre de « Celles-ci aussi ? ».
- **Mesures des photos semblables** : les commentaires de la maquette sont écrits à la main.
- **Rangement :** dossier plein, stockage sur carte SD, nom déjà pris par un fichier.
- **Une très grande galerie :** chargement, analyse en cours, découpage en paquets.
- Carte de partage, écran de paiement, publicité.
- **Nom :** « Photolège » est provisoire.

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

### Version 8, à changer dans l'application

23. Photos semblables : section 5 ter. Remplacer les pastilles « Garder » par les signes de la section 5. Le groupe se referme seul après la dernière photo, et l'annulation y revient photo par photo.
24. Commentaires : seuils à régler sur de vraies photos. Dans le doute, ne rien écrire.
25. Icônes du tri et des retours : remplacer celles de Material par `icones/`.
26. « Vos habitudes » : deux grands nombres, puis une case par choix. Au-delà de 24 choix, 24 cases en proportion, avec au moins une case pour chaque côté qui n'est pas à zéro. Le bouton « Ne plus me les signaler » remplace l'interrupteur, et le long texte passe sous « Ce qui compte, ce qui ne compte pas ».
27. Écran `suggestions.dart` de la branche `ia` : titre « Celles-ci aussi ? », corbeille à la place de la croix rouge, bouton écrit « Écarter » puis « Écartée ». La photo écartée s'assombrit sans quitter sa place. Pour les captures, la raison passe une seule fois sous le titre du groupe. Pour les autres photos, la garder sous chacune.
28. Raison par ressemblance, plus courte : « Vous avez écarté 7 des 8 photos qui lui ressemblent le plus. »
29. « Vérifier la liste » en bleu : la brique attend la vraie suppression.
30. Rangement : section 5 quater. À vérifier sur un vrai téléphone : la demande groupée d'Android pour modifier des photos, le déplacement réel et les dossiers autorisés.
31. Tutoriel : section 5 quinquies. Enregistrer quels conseils ont été montrés. Rien ne se sert de l'essai vu : ne pas l'enregistrer. Les dessins et les dossiers d'exemple n'entrent ni dans la galerie, ni dans les habitudes, ni dans les compteurs. Une ligne n'apparaît dans « Comment trier » que si l'option existe dans la version installée.

## 10. Ce qui a été vérifié

Version 8 : tous les parcours de la version 7 rejoués, plus les photos semblables (une par une, ensemble, annulation), les suggestions réunies, « Vos habitudes » et le rangement (dossier existant, nouveau, nom refusé, annulation, refus du téléphone). Joués automatiquement dans Chrome à 360 px. Photos, suggestions, corbeille et rangement regardés en clair et en sombre ; pour les vidéos, seuls deux écrans l'ont été en sombre. Tutoriel : mauvais sens, sortie, conseils montrés une fois, retour depuis « Comment trier ». 24 gestes rapides, aucun perdu. **Pas encore testé sur un vrai téléphone ni par une personne.**

Version 7 : parcours photos rejoués sur Android et iPhone, et parcours vidéos sur Android (accès total, partiel, refus, réglages, « Pas maintenant », lecture, pause, position, annulation, relecture, corbeille, reprise, avertissement, totaux), joués automatiquement dans Chrome, écran de 360 px de large (393 px en version 2), au doigt simulé et par les boutons. **Pas encore testé sur un vrai téléphone ni par une personne.**

## Sources

1. [Avis sur Swipewipe, JustUseApp](https://justuseapp.com/en/app/1583884012/swipewipe/reviews)
2. [Accéder aux médias partagés, Android](https://developer.android.com/training/data-storage/shared/media)
3. [Corbeille de Google Files, aide Google](https://support.google.com/files/answer/10607740?hl=en)

Photos d'exemple : Flickr, licence CC BY 2.0, auteurs et liens dans `maquette/CREDITS.md`. Les captures, tickets et papiers sont fictifs.
