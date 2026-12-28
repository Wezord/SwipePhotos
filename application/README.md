# Prototype Android

Photos, puis vidéos si la personne les ajoute. Glisser à gauche met la photo dans une liste ; rien ne bouge dans la galerie avant la confirmation du téléphone, qui porte sur toute la liste. Les photos vont alors dans la corbeille du système.

## Carte du code

| Fichier | Rôle |
|---|---|
| `lib/tri.dart` | Tout l'état : paquet en cours, liste d'attente, annulation, suppression |
| `lib/apprentissage.dart` | Suggestions : comptages, question, ordre du paquet. Dart pur, ne supprime rien |
| `lib/gouts.dart` | Ressemblance avec les photos écartées : apprend à chaque choix, ne se prononce qu'après avoir fait ses preuves. Dart pur |
| `lib/essai_ia.dart` | Si l'application s'est fermée pendant le chargement des modèles, elle s'ouvre sans eux |
| `lib/vision.dart` | Modèles d'image, sur un autre fil : résumé de 64 nombres et présence d'un visage |
| `assets/ia/` | Les modèles, livrés avec l'application ; origine et licences dans `assets/CREDITS.md` |
| `lib/codes.dart` | Repère codes QR et codes-barres sur une image. Dans le doute, répond oui |
| `lib/semblables.dart` | Photos semblables : comparaison, groupe, avis (la plus nette, la meilleure), règle de la dernière copie |
| `lib/galerie.dart` | Seul accès à la galerie du téléphone (`photo_manager`) |
| `android/…/MainActivity.kt` | Deux lectures directes (poids des vidéos, date d'effacement de la corbeille), et le déplacement vers un dossier : une demande d'Android pour toute la liste, puis 20 photos à la fois hors du fil de l'écran |
| `android/…/res/drawable/icone_*.xml` | Icône de lancement, en couleur et monochrome, d'après `design/google-play/icone.svg` |
| `android/…/SansMesures.kt` | Cache au lecteur de vidéos le service de mesures d'Android |
| `lib/ecrans/periode.dart` | Ne trier qu'une année ou un mois. L'ordre et la période sont dans `lib/tri.dart`, et ne sont pas gardés à la fermeture |
| `lib/videos.dart` | Ajout des vidéos : quand le proposer, réponse retenue, second `Tri` à part |
| `lib/rangement.dart` | Ranger dans un dossier, à côté du tri : choix par dossier, déplacement après la confirmation d'Android |
| `lib/conseils.dart` | Quatre phrases montrées une seule fois pendant le tri, à la place de la barre du bas |
| `lib/lecteur.dart` | Lecteur de vidéo plein écran, son coupé au départ |
| `lib/memoire.dart` | Choix et habitudes gardés entre deux ouvertures |
| `lib/carte.dart` | Le geste, la carte qui part, les marques du geste |
| `lib/symbole.dart` | La photo dans la corbeille, la coche et la croix |
| `lib/image_photo.dart` | Image d'une photo et plein écran |
| `lib/case_photo.dart` | Case d'une grille, et « a-t-on tout vu ? » |
| `lib/ecrans/` | Accueil, tri, suggestions de toute la galerie, rangement (`ranger.dart`), essai du geste et « Comment trier » (`comment_trier.dart`), relecture et bilan, corbeille, vos photos ou vidéos, habitudes, groupe, ajout des vidéos, confidentialité, licences, langue |
| `lib/langue.dart` | Langue choisie, gardée sur le téléphone ; sans choix, celle du téléphone |
| `lib/langues/` | Tous les textes, une classe par langue. **Ajouter une langue** : copier `anglais.dart`, la traduire, la nommer dans `langues` (`textes.dart`). Aucune phrase dans les écrans ; les textes sur la suppression gardent exactement le même sens |
| `test/tri_test.dart` | Sûreté de la suppression et parcours, avec une fausse galerie |
| `test/ordre_test.dart` | Départ au hasard, ordre mélangé, période |
| `test/videos_test.dart` | Ordre, ajout, refus et protections des vidéos |
| `test/lecteur_test.dart` | Lecteur : vidéo abîmée, attente de 20 secondes, choix, application quittée |
| `test/apprentissage_test.dart` | Règles des suggestions |
| `test/gouts_test.dart`, `test/vision_test.dart` | Apprentissage par l'image, et les vrais modèles sur les photos de la maquette |
| `test/confidentialite_test.dart` | Autorisations, Internet et sauvegarde dans le manifeste |

## Règles de sûreté

1. Un choix est enregistré quand le doigt se lève, avant l'animation.
2. Seules les photos montrées dans la relecture peuvent partir.
3. Juste avant la demande, chaque photo est relue : absente, illisible ou modifiée depuis, elle est laissée de côté.
4. Une photo est annoncée « à la corbeille » si le système l'a acceptée **et** si elle a quitté la galerie.
5. Le bouton « Supprimer » n'apparaît qu'après avoir fait défiler toute la liste, et une photo sans aperçu affiché ne part pas.
6. « Supprimer définitivement » ne touche que des photos déjà à la corbeille, et lui seul compte comme place libérée.
7. Chaque demande est notée avant d'être faite. Après une fermeture brutale, le démarrage compare avec le téléphone.
8. Une photo revenue de la corbeille est gardée. Une photo introuvable reste suivie 60 jours.
9. Si l'enregistrement échoue (téléphone plein), l'application prévient, ne supprime rien et garde les choix en cours : la mémoire n'est lue qu'à l'ouverture.
10. Une photo n'est suggérée qu'après une analyse sans code QR ni code-barres. Analyse en attente ou ratée : pas de suggestion. Un billet sans code n'est pas reconnu.
11. Deux photos ne sont réunies que si leurs détails se retrouvent au même endroit (`memeVue`) ; dans le doute, non. Une photo semblable à une autre, même de loin (`ressembleA`), n'est jamais suggérée seule : elle se juge avec son groupe, où rien n'est coché. Les photos s'y trient une par une comme les autres ; rien n'est enregistré avant le dernier choix. Dès qu'une photo du groupe a été glissée, celles sans choix restent gardées. Deux doigts posés, même sur deux photos, ne choisissent jamais.
12. Si la photo gardée d'un groupe a disparu avant la suppression, une autre est épargnée. Seul un geste sur la photo elle-même, ou « Supprimer les N », peut vider un groupe. La suppression définitive suit la même règle, sauf confirmation à part. Avec plus de 60 photos au même moment, pas de suggestion.
13. Chaque lot de 500 est relu juste avant sa demande.
14. Les aperçus gardés par l'application sont effacés à l'ouverture et après une suppression définitive.
15. 90 jours après la disparition d'une photo, ses choix perdent son identité. Les comptages restent, ainsi que l'heure des suppressions à deux minutes près, pour ne jamais suggérer une dernière copie. « Tout oublier » suit la même règle.
16. Photos et vidéos ont chacune leur liste, leur corbeille et leur mémoire : une demande ne mélange jamais les deux. Aucune vidéo n'est lue avant « Ajouter mes vidéos », car Android accorde les vidéos sans rien demander à qui a déjà accepté les photos. Aucune suggestion sur les vidéos.
17. Une vidéo que le lecteur n'a pas pu lire est signalée dans la relecture et dans la corbeille.
18. « Écarté » se dit d'une photo mise dans la liste ; « supprimé », seulement quand le téléphone l'a confirmé.
19. Avant la première suppression réussie de photos, puis de vidéos, l'application prévient qu'un service comme Google Photos peut garder sa copie ou la supprimer aussi. Le bilan et la corbeille vide le rappellent.
20. Hors captures, une photo n'est suggérée que si l'apprentissage a fait ses preuves sur les choix passés, si la personne a dit oui, et si au moins 5 des 8 photos triées les plus ressemblantes ont été écartées. Jamais un favori, ni une photo où l'un des deux modèles voit un visage. Photo pas encore regardée, ou modèle en panne : pas de suggestion.
21. L'écran « Celles-ci aussi ? » (`suggestions.dart`) ne coche rien. Ses choix vont dans la liste à vérifier et n'apprennent rien.
22. « Ranger » ne supprime rien et ne compte pas dans les habitudes. Rien ne change de dossier avant la confirmation d'Android ; ensuite, seules les photos relues dans le bon dossier sont dites déplacées. Android n'accepte des images que sous `DCIM` et `Pictures`.
23. L'essai du geste n'utilise que des dessins : ni galerie, ni habitudes, ni compteurs. « Comment trier » ne cite que des options qui existent.
24. L'ordre et la période ne changent que ce qui passe à l'écran, pour les photos seulement. La liste à vérifier, la corbeille et « Ranger » portent toujours sur toute la galerie. Un groupe semblable reste entier, même mélangé ou à cheval sur deux mois.

## Lancer

Outils : Flutter 3.50 ou plus récent, SDK Android 36, Java 17 ou 21. Android 11 au minimum, à cause de la corbeille du système.

```
flutter pub get
flutter test
flutter run
```

Fichier pour Google Play : `../securite/envoyer-sur-google-play.md`. Augmenter le nombre après `+` dans `pubspec.yaml` à chaque version distribuée ; l'APK et Google Play partagent ce numéro.

## Après une mise à jour de `video_player`

`SansMesures.kt` compte sur le fait que le lecteur (Media3 1.9.2 aujourd'hui) accepte l'absence du service de mesures. Installer l'application, lire une vidéo, puis vérifier avec `adb logcat -d | grep MediaMetrics` que le message « MediaMetricsService unavailable » apparaît à chaque lecture. S'il manque, les mesures sont peut-être revenues : ne pas publier avant d'avoir compris.

## Pas encore là

iPhone. Les captures d'écran restent suggérées par comptage : une capture avec un visage peut donc l'être.

## Essayé sur un émulateur Android 16

Avec des images d'exemple : swipe, question puis suggestion, fermeture forcée sans perte, refus de la confirmation, mise à la corbeille, reprise d'une photo, suppression définitive. Un lot de 636 images part en deux demandes (500 puis 136). L'autorisation « photos » seule suffit pour les photos.

Vidéos : accord accordé en silence si les photos le sont déjà, accès partiel avec le choix du téléphone, lecture (aussi depuis la corbeille), fichier abîmé, mise à la corbeille, reprise, suppression définitive, accès retiré, galeries de 1 100 et 3 000 petites vidéos. La date d'effacement affichée est celle du système.

## À vérifier sur un vrai téléphone

- Temps d'ouverture avec beaucoup de vidéos lourdes : au plus deux secondes d'attente pour les poids manquants, après leur lecture d'un coup.
- Lecture de vraies vidéos : 4K, HDR, longues, avec le son.
- **Modèles d'image : compilés pour Android, mais jamais essayés sur un téléphone.** Vérifier qu'ils s'ouvrent (sinon « Vos habitudes » dit que l'analyse ne fonctionne pas), le temps par photo, la batterie et le poids de l'APK.
- Android 11 à 15, accès partiel, grande galerie réelle.
- Noms des dossiers de captures selon les marques.
- Effet sur Google Photos quand la sauvegarde est active : l'émulateur n'a pas de compte Google.
