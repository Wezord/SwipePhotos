# Prototype Android

Photos seulement. Glisser à gauche met la photo dans une liste ; rien ne bouge dans la galerie avant la confirmation du téléphone, qui porte sur toute la liste. Les photos vont alors dans la corbeille du système.

**État : code écrit, pas encore compilé ni testé.** Flutter et le SDK Android n'étaient pas installés au moment de l'écriture.

| Fichier | Rôle |
|---|---|
| `lib/tri.dart` | Tout l'état : file, liste d'attente, annulation, suppression |
| `lib/galerie.dart` | Seul accès à la galerie du téléphone |
| `lib/memoire.dart` | Choix gardés entre deux ouvertures |
| `lib/carte.dart` | Le geste et les marques au crayon |
| `lib/ecrans/` | Accueil, tri, relecture, bilan |
| `test/tri_test.dart` | Les règles de sécurité et le parcours, avec une fausse galerie |

## Première mise en route

Outils : Flutter 3.50 ou plus récent, SDK Android 36, Java 17 ou 21. Depuis ce dossier :

```
flutter create --platforms=android --project-name swipe_photos --org io.github.wezord .
flutter test
flutter run
```

`flutter create` ajoute les fichiers Android manquants. Il faut ensuite mettre `minSdk = 30` dans `android/app/build.gradle.kts` : la corbeille du système n'existe qu'à partir d'Android 11.

## Pas encore là

Suggestions et apprentissage, groupes de photos semblables, vidéos, tri par mois, écran « Récupérer la place », iPhone.

## À vérifier sur un vrai téléphone

- Suppression de 1, 50 et 500 photos, refus de la confirmation, accès partiel.
- L'autorisation « photos » seule suffit-elle ? Le code de `photo_manager` 3.12.0 le laisse penser, contrairement à sa documentation.
- Effet sur Google Photos quand la sauvegarde est active.
