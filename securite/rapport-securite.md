# Rapport de sécurité, version 0.1.2

Contrôle du 24 décembre 2026, sur la branche `ingenieur` (commit `dcadf41`) et l'APK 0.1.2.
Aucune faille critique trouvée. Rien n'a été essayé sur un téléphone pendant ce contrôle.

## 1. Défauts confirmés

| Gravité | Défaut | État |
|---|---|---|
| **Haute, avant toute distribution** | L'APK est signé avec la clé de test, dont le mot de passe est public. Qui obtient ce fichier de clé peut signer une fausse mise à jour. | Compilation prête à recevoir une vraie clé. **Clé à créer** : `signature.md` |
| **Moyenne** | L'aperçu d'une photo supprimée définitivement restait dans le cache privé de l'application, jusqu'à son remplacement. | Corrigé, testé avec une fausse galerie. À confirmer sur un téléphone |
| **Basse** | Les messages d'erreur, qui peuvent citer une photo, allaient dans le journal du téléphone, même en version finale. | Corrigé pour le code de l'application. `photo_manager` y écrit encore l'identifiant d'une photo dont l'aperçu échoue |
| **Basse** | Gradle était téléchargé sans vérifier son empreinte. | Corrigé, empreinte officielle ajoutée |
| **Basse** | Rien à la racine n'empêchait de publier une clé ou un APK par erreur. | Corrigé, `.gitignore` |
| **Basse** | Les choix sur des photos disparues sont gardés sans limite (identifiant, date, dimensions, jamais l'image). | Ouvert : prévoir une durée, et un bouton « Tout oublier » |

## 2. Risques supposés

- Un téléphone modifié (root) ou une sauvegarde de fabricant pourrait lire les choix enregistrés, qui ne sont pas chiffrés. Ils ne contiennent ni image ni nom de fichier. Chiffrer apporterait peu.
- La vignette des applications récentes peut montrer une photo. La masquer bloquerait aussi les captures d'écran : choix de produit, non corrigé.
- `photo_manager` peut copier un fichier dans un cache nommé d'après la photo. Un signalement public évoque un détournement de ce nom. L'application n'appelle pas cette fonction : ne pas utiliser `file` ni `originFile` sans revoir ce point.
- Google Play peut demander de justifier l'accès à toutes les photos : à vérifier avant la publication.

## 3. Points contrôlés et bons

- **Réseau** : l'APK 0.1.2 ne demande pas l'accès à Internet, il ne peut donc pas ouvrir de connexion. Exception hors de son contrôle : Google Photos peut répercuter une suppression.
- **Autorisations** : lecture des photos seulement. Ni vidéos, ni position, ni accès à tous les fichiers.
- **Autres applications** : seul l'écran d'accueil est ouvrable. L'autre composant exposé vient d'Android et exige une autorisation réservée au système.
- **Suppression** : mise à la corbeille et effacement passent par la confirmation d'Android.
- **Sauvegarde automatique** : coupée, y compris vers un nouveau téléphone.
- **Dépendances** : versions et empreintes figées. Les 59 paquets Dart, Glide 4.16.0 et exifinterface 1.4.2 n'ont aucune faille connue dans la base OSV. Les autres bibliothèques Android indirectes n'ont pas été contrôlées.
- **Dépôt public, tout l'historique** : aucun secret, e-mail personnel, chemin personnel ni fichier de clé repéré. Aucune métadonnée Exif ou XMP dans les images.

## 4. Contrôle avant chaque distribution

```
flutter pub get --enforce-lockfile
flutter test
flutter build apk --release --split-per-abi
ANDROID_HOME=... bash securite/verifier_apk.sh chemin/vers/le.apk
```

Le script refuse une autorisation en trop, une version de débogage, la sauvegarde automatique et la clé de test. Il refuse donc l'APK 0.1.2, pour sa seule signature.
