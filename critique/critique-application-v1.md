# Sûreté de l'application, première version

24 décembre 2026. Branche `ingenieur`, commit `fba6d6a`, chemins depuis `application/`. Question unique : une photo peut-elle partir sans que la personne l'ait voulu, ou une photo gardée être perdue ?

**Réponse : je n'ai trouvé aucun chemin qui supprime une photo sans la confirmation du téléphone.** Mais l'application peut perdre la trace de ce qu'elle a mis à la corbeille, et remettre dans la liste une photo que la personne a voulu garder.

« Rejoué » : reproduit avec la vraie logique de tri et une fausse galerie. « Lu » : déduit du code, pas essayé sur un téléphone.

## Défauts, par gravité

| | Défaut | Où | Preuve | Correction proposée |
|---|---|---|---|---|
| **1** | **Fermeture pendant une suppression : l'application oublie les photos parties.** Rien n'est enregistré avant la fin de tous les lots. Avec 501 photos, fermée pendant la deuxième demande : 500 photos dans la corbeille du téléphone, **0 dans celle de l'application**. Le délai de la corbeille court sans qu'elle le dise. | `lib/tri.dart:363-383` | Rejoué | Enregistrer l'intention avant chaque demande, le résultat après chaque lot, et comparer à la galerie au démarrage |
| **2** | **Une photo restaurée hors de l'application redevient « à supprimer ».** Suite du défaut 1 : l'ancien choix est conservé, puis repris dès que la photo réapparaît. La relecture reste une protection. | `lib/tri.dart:233-239` | Rejoué | Une photo passée par la corbeille puis revenue doit être à trier, ou gardée |
| **3** | **Une seule lecture ratée vide la corbeille de l'application pour toujours.** Une photo invérifiable est traitée comme absente, puis la liste raccourcie est enregistrée. La carte SD retirée ou un accès réduit pourraient suffire (non essayé). Les choix, eux, sont protégés par `_ailleurs`. | `lib/tri.dart:276-279` et `454-459` | Rejoué | Distinguer « absente » et « impossible à vérifier », et garder la seconde |
| **4** | **Un enregistrement raté est silencieux.** Mémoire pleine, cas courant chez nos utilisateurs : une photo repassée à « garder » en relecture redevient « à supprimer » au lancement suivant. | `lib/tri.dart:513-515` | Rejoué | Prévenir, réessayer, et bloquer la suppression tant que l'écriture échoue |
| **5** | **Une photo retouchée peut passer pour intacte.** L'empreinte contient l'identifiant, la date de prise de vue et la taille en pixels, pas la date de modification. Une retouche sur place, aux mêmes dimensions, échappe à la règle 3 du README. | `lib/galerie.dart:61-62`, `165-172` | Lu | Ajouter la date de modification au contrôle fait juste avant la suppression |
| **6** | **On peut supprimer sans avoir vu l'image.** « Tout vu » dépend du défilement seul : une image pas encore chargée ou en « Aperçu impossible » compte comme vue. Vaut aussi avant la suppression **définitive**. | `lib/case_photo.dart:91-97`, `lib/image_photo.dart:48-50`, `lib/ecrans/corbeille.dart:116-127` | Lu | Écarter du lot les photos dont l'aperçu n'a pas été affiché |
| **7** | **Deux appuis rapides marquent aussi la photo suivante.** Rattrapable par Annuler ou la relecture. | `lib/ecrans/tri.dart:240-250` | Lu ; vu aussi dans la maquette | Ignorer un appui dans le premier quart de seconde d'une nouvelle photo |

**À essayer au doigt :** écarter deux doigts sur la photo pour zoomer pourrait être pris pour un swipe (`lib/carte.dart:74-87`, le zoom n'existe qu'en plein écran).

## Ce qui tient

- **Swipe et annulation :** une carte périmée est refusée, et l'annulation s'efface après une suppression.
- **Relecture :** la liste est figée à l'ouverture. Une photo ajoutée ensuite ne part pas, une photo gardée non plus.
- **Suppression définitive :** seulement des photos déjà dans la corbeille, revérifiées, avec confirmation du système. La bibliothèque 3.12.0 passe bien par cette demande sur Android 11 et plus.
- **Suggestions :** elles ordonnent et étiquettent, sans marquer aucune photo. Celles tirées au hasard n'en portent pas.

## Des données peuvent-elles sortir du téléphone ?

**Non dans la version finale, d'après le manifeste :** l'accès à Internet est retiré, et je n'ai vu aucun outil de statistiques. Trois réserves :

- La version de **développement** garde l'accès à Internet (`android/app/src/debug/AndroidManifest.xml:6`). Ne donner aux testeurs que la version finale, et vérifier son manifeste fusionné.
- `allowBackup="false"` (`android/app/src/main/AndroidManifest.xml:17`) n'empêche pas forcément la copie vers un nouveau téléphone depuis Android 12. Il s'agit des choix, pas des photos. Des `dataExtractionRules` fermeraient ce cas.
- **Google Photos :** l'effet d'une mise à la corbeille sur une photo sauvegardée reste inconnu, comme le dit le README. À essayer **avant toute vraie galerie** : la photo pourrait aussi disparaître du compte en ligne.

## Avis

Corriger 1 à 4 avant de confier une vraie galerie à l'application. Les défauts 5 à 7 peuvent suivre, avant la bêta. Script : `verifications/surete_application.dart`.
