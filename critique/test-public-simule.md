# Six profils simulés face à la maquette, version 4

24 décembre 2026. Maquette de la branche `design`, commit `8834f6c`. Six profils **joués par des IA** : Monique (71 ans), Léo (17), Karim (38), Sofia (29), Daniel (54) et Inès (24) ; trois en version Android, trois en version iPhone. Ce ne sont **pas de vrais avis**, ni une preuve de demande. Essai dans Firefox sans écran, au pointeur simulé, pas sur un téléphone.

« Confirmé » : j'ai retrouvé le défaut dans le code ou en le rejouant. « Ressenti » : réaction simulée, à vérifier avec de vraies personnes.

## Ce qui casse ou fait fuir, par gravité

| | Problème | Vu par | Statut | Demande |
|---|---|---|---|---|
| **1** | **Un geste est perdu quand la question sur les suggestions apparaît.** Elle s'ouvre environ une demi-seconde après le choix, pendant le geste suivant. La photo barrée revient, non comptée. | 2 | Confirmé : 28 photos à voir avant et après le geste | L'afficher entre deux photos, jamais pendant un geste |
| **2** | **iPhone : l'avertissement iCloud ne revient pas après un refus.** « J'ai compris », puis « Refuser » : rien n'est supprimé, mais l'essai suivant ne prévient plus. | 1 | Confirmé dans le code | Le considérer comme vu seulement après une suppression réussie. Garder ensuite un rappel court dans la liste |
| **3** | **iPhone : l'avertissement arrive trop tard.** Qui veut garder ses photos sur l'iPad l'apprend après tout son tri. | 1 | Ressenti, mais l'enjeu est la perte de photos | Une phrase avant de commencer le tri |
| **4** | **Photo regrettée après confirmation :** « vous pouvez encore récupérer », sans dire comment. Dessous, « Récupérer la place » mène à la suppression définitive. | 2 | Confirmé ; la confusion du mot « récupérer » revient chez 4 profils | Un lien « Retrouver une photo » avec les étapes. Remplacer par « Libérer la place » |
| **5** | **iPhone : « J'ai terminé » ne change rien.** L'accueil affiche toujours « encore occupés ». | 3 | Confirmé | « Vous avez indiqué avoir vidé l'album », sans annoncer de place libérée |
| **6** | **La croix rouge veut dire « supprimer », mais on la touche pour garder.** | 6 | Ressenti, chez tous | Un bouton avec le mot « Garder » |
| **7** | **Vidéos : l'application demande l'accès, puis ne propose rien.** | 1 | Confirmé | Ne pas demander d'accès avant que la fonction existe |

## « Voir la suite » : fausse alerte, vrai risque

Quatre profils sont restés bloqués à la vérification, et un cinquième a vu le bouton sans effet. **Je n'ai pas reproduit ce blocage** dans une page seule au premier plan : il vient très probablement de mon outil, qui faisait tourner six pages à la fois. À essayer quand même au doigt sur un vrai téléphone.

Le même essai montre un autre problème : il faut **8 appuis pour 38 photos**. À ce rythme, 500 photos en demanderaient une centaine (calcul). Prévoir des vignettes plus petites ou une vérification par type pour les grandes listes.

## Plus léger

- **Trier un mois** (Inès) : le compteur affiche le total général, pas ce qui reste dans le mois. Une photo passée y revient en premier, avec « Elle reviendra à la fin ». Annuler peut défaire sans le dire un choix d'un autre mois. Pas d'annulation sur l'écran « Juin est trié ».
- **« Au hasard »** n'est pas expliqué pendant le tri : 5 profils sur 6 hésitent.
- « Continuer le tri » annonce les plus récentes, même après « Les plus lourdes d'abord » (confirmé).
- « Tout est trié » montre des photos gardées au-dessus du bouton de suppression (confirmé).
- « Ces 1 photo occupent » (confirmé). Textes gris petits pour un presbyte (ressenti).
- Recharger efface tout. Sans importance ici, mais l'application devra enregistrer chaque choix.

## Les deux points demandés

- **Compteur de place : compris par les 6.** « La place n'est pas encore libérée » est clair, et les totaux sont cohérents. Seule réserve : pendant le tri, « Environ 82 Mo à récupérer » peut passer pour un gain (Léo).
- **Question sur les suggestions : comprise par 5 sur 6.** Léo ne la lit pas et prend le gros bouton « Oui ». Une suggestion refusée n'insiste pas, et les habitudes correspondent aux choix comptés à la main par Daniel.

## Ce qui marche

Le geste, les gros boutons, l'annulation, « Passer », les photos presque identiques et les couleurs pour un daltonien. Inès, qui a déjà une application gratuite, **ne changerait pas** : rien ne lui dit ce que celle-ci a de mieux. Cela rejoint la critique v3.

**Avant l'étape 1 de l'ingénieur :** les points 1 à 4.
