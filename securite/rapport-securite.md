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

## 5. Version 0.3.0 : vidéos

Contrôle du 24 décembre 2026 : commit `d8734a0`, différences depuis `0519d45`, et APK arm64 livré. **Aucun point bloquant pour un essai.** Les 140 tests passent. Rien n'a été essayé sur un téléphone pendant ce contrôle.

**Confirmé et bon**
- **Autorisations de l'APK** : lecture des photos et des vidéos seulement. Ni Internet, ni état du réseau, ni maintien en éveil. `verifier_apk.sh` n'accepte en plus que `READ_MEDIA_VIDEO` : modification correcte. Seule la signature de test échoue.
- **Composants** : le lecteur n'en ajoute aucun, exposé ou non.
- **Lecteur** : `video_player` 2.14.1, publié par `flutter.dev`, avec Media3 1.9.2 de Google. Aucune faille connue dans la base OSV pour les 66 paquets Dart et les modules Media3 vérifiés. La vidéo est lue sur place, sans copie.
- **Vidéos sans accord** : jamais lues, y compris si Android a déjà donné l'accès.
- **Texte de confidentialité** : celui de l'APK est celui du commit. Il correspond au code, sauf les points ci-dessous.

**Vidéo abîmée** : d'après le code, une erreur à l'ouverture ou en cours de lecture affiche « Lecture impossible », et l'attente à l'ouverture s'arrête après 20 secondes. L'ingénieur l'a essayé sur émulateur avec un fichier abîmé ; ce contrôle ne l'a pas refait. Depuis la 0.3.2, 11 tests automatiques couvrent le lecteur (section 6).

**Défauts de texte, gravité basse, corrigés depuis (section 6)**

| Défaut | Correction proposée |
|---|---|
| Media3 transmet à Android des mesures techniques de lecture. Google peut les recueillir si la personne partage ses données d'utilisation et de diagnostic. « N'envoie aucune donnée, ni à nous ni à d'autres » est donc trop absolu. Ni l'image ni le nom de la vidéo ne semblent concernés (supposé). | Le dire dans la politique et les déclarations Google Play. Coupé depuis : section 8. |
| « 90 jours » après la disparition est trop court pour une photo passée par la corbeille : l'application la suit 60 jours après sa mise à la corbeille, puis compte 90 jours. Le délai n'avance qu'à l'ouverture de l'application. | Écrire « environ cinq mois après la mise à la corbeille », ou compter depuis la disparition. |
| « Vous pouvez n'en partager que certaines » n'est vrai qu'à partir d'Android 14. | Préciser la version d'Android. |

## 6. Version 0.3.2

Contrôle du 24 décembre 2026 : commit `a66798d`, différences depuis `36efeea`, et APK arm64 livré. **Aucun point bloquant pour un essai.** Les 162 tests passent. Rien n'a été essayé sur un téléphone pendant ce contrôle.

- **Autorisations de l'APK** : inchangées depuis la 0.3.0, sans Internet. Aucun nouveau composant. Seule la signature de test échoue, comme attendu.
- **Nouveau code Android** (`MainActivity.kt`) : deux lectures de la base des médias, le poids des fichiers et la date d'effacement de la corbeille. Aucune écriture ni suppression. Le canal est interne à l'application, et les colonnes lues sont fixes. Une erreur ne renvoie aucun détail.
- **Étendue de la lecture** : la seconde renvoie l'identifiant et la date de toutes les photos, ou vidéos, de la corbeille visibles par l'application, pas seulement des siennes. Rien n'en est enregistré.
- **Lecteur** : 11 tests automatiques. Une vidéo prête après que l'on a quitté l'application ne se lance plus toute seule, et un lecteur impossible à créer n'attend plus sans fin. Ces tests utilisent un faux lecteur : la lecture réelle reste à essayer sur un téléphone.
- **Dépendances** : aucune nouvelle dans l'application. `fake_async` ne sert qu'aux tests.
- **Texte de confidentialité** : les trois défauts de la section 5 sont corrigés.

**Toujours ouvert** : la vraie clé de signature, à créer avant toute distribution (`signature.md`).

## 7. Préparation pour Google Play

Contrôle du 24 décembre 2026 : commit `1e57149`, différences depuis `a66798d`. **Aucun point bloquant.** Les 163 tests passent. Essais faits avec une clé jetable, effacée depuis. La vraie clé n'a pas été créée.

**Confirmé**
- **Mot de passe** : saisi au clavier, masqué. Il n'apparaît ni dans la commande, ni à l'écran, ni dans les fichiers de compilation et journaux Gradle examinés. Il est écrit en clair dans `key.properties` seulement, ignoré par Git.
- **Clé existante** : refus si une clé est déjà déclarée ou si `publication.jks` existe. Fichier identique après l'essai. Refus aussi dans un dépôt Git.
- **Clé de test** : la compilation pour Google Play est refusée sans clé et avec la clé de test. Le contrôle final refuse aussi un fichier signé avec elle.
- **Envoi** : le script n'envoie ni la clé ni l'application. La compilation peut télécharger des outils.
- **Attente de 2 secondes avant une suppression** (`94e7602`) : elle ne porte que sur la lecture du poids. La vérification de chaque photo et la règle de la dernière copie restent attendues en entier.

**Corrigé pendant ce contrôle**
- Le contrôle ne voyait que les autorisations `android.permission.*` : celle d'une bibliothèque de publicité serait passée. Il compare maintenant la liste exacte, et refuse la sauvegarde automatique.
- Flutter pouvait envoyer à Google des statistiques sur son usage : coupé dans le script.
- Un dossier terminé par `\` donnait une erreur incompréhensible.
- Marche à suivre : commande à coller telle quelle, sauvegarde expliquée et vérifiée, cas du nouveau PC, et un seul chemin pour créer la clé.

**Limites**
- `key.properties` est lisible par tout programme du PC, agents compris. Une clé d'envoi volée se remplace si Google gère la signature.
- La saisie réelle au clavier et le dépôt dans la Play Console n'ont pas été essayés.

## 8. Mesures du lecteur vidéo coupées

Contrôle du 24 décembre 2026 : commit `cf5c195`, d'après le code compilé de Media3 1.9.2. **Fusion approuvée.** Les 165 tests passent. Rien n'a été relancé sur un téléphone pendant ce contrôle ; l'ingénieur l'a essayé sur Android 16.

- **Coupure complète côté application** : un seul endroit de Media3 utilise le service `media_metrics`. Il passe toujours par le contexte de l'application, celui que `SansMesures` modifie. Sans service, il n'ouvre aucune session et ne relie aucune mesure à une session. Aucune autre des 71 bibliothèques Android présentes dans le cache de compilation n'utilise ce service.
- **Android 11** : Media3 n'appelle pas ce service avant Android 12. **Android 12 et suivants** : même code, qui prévoit l'absence du service et écrit seulement un avertissement. Aucun plantage attendu, mais seul Android 16 a été essayé.
- **Effets de bord** : les autres services passent sans changement. `SansMesures` remplace la classe Android standard que Flutter utilisait.
- **Ce qui reste (hors de l'application)** : Android tient ses propres statistiques sur ses décodeurs vidéo et audio, pour toutes les applications. Son code public les transmet à son service interne de statistiques. Google peut probablement en recueillir si le partage de diagnostic est activé (supposé). Aucune application ne peut le couper.
- **Texte** : « L'application n'envoie rien, ni à nous ni à d'autres » est exact. Ne pas écrire que « Google ne reçoit aucune mesure ».
- **Limite du test automatique** : il vérifie le texte du code, pas la coupure réelle. Après chaque mise à jour de `video_player`, faire le contrôle décrit dans `application/README.md`.

## 9. Version 0.3.9 : analyse des photos par IA

Contrôle du 26 décembre 2026 : commit `19f1242` comparé à `5800d6d`, avec l'APK compilé par l'ingénieur. **Fusion approuvée avec la correction ci-dessous.** L'APK contrôlé ne la contient pas : il faut le recompiler. Aucun essai sur téléphone pendant ce contrôle.

**Défaut confirmé et corrigé (moyen)**
- Quand toutes les photos étaient triées, « Tout oublier » laissait les résumés d'images dans le téléphone. Ceux des photos disparues y restaient aussi, avec date, dimensions et présence d'un visage. La politique de confidentialité disait donc faux. Les fichiers sont maintenant réécrits dans ces deux cas. Deux tests échouaient avant la correction ; les 209 tests passent après.

**À faire avant de distribuer (confirmé, licences)**
- L'application n'affiche aucune licence. Celle de `flutter_litert` est dans l'APK, mais il y manque les avis des composants de LiteRT (`THIRD_PARTY_NOTICE.txt`, 2 Mo), la mention des modèles (`CREDITS.md`) et le texte lisible des licences. Ajouter un écran « Licences » qui les contient.

**Points contrôlés et bons**
- **Internet** : aucune autorisation d'accès, liste des autorisations inchangée. Aucun nouveau composant ouvert aux autres applications.
- **Modèles** : les trois fichiers sont identiques à ceux de Google (SHA-256), dans le dépôt et dans l'APK. Apache 2.0 est écrit dans les fiches des deux modèles de visage et dans le fichier du modèle d'image.
- **Usage permis** : les fiches des modèles de visage excluent la surveillance et la reconnaissance d'identité. L'application cherche seulement si un visage est présent, sans savoir de qui.
- **Bibliothèques** : `libLiteRt.so` (arm64) est identique à celle publiée par Google. Aucune faille connue dans la base OSV pour les 72 bibliothèques Dart, LiteRT 2.4.1 et Media3 1.9.2.
- **Stockage** : 64 nombres et la présence d'un visage par photo, dans le dossier privé de l'application, hors sauvegarde. Aucune image gardée.
- **Politique de confidentialité** : les textes français et anglais correspondent au code corrigé.

**Risques supposés (faibles)**
- La compilation télécharge LiteRT depuis Google sans vérifier son empreinte. Avant une distribution, comparer `libLiteRt.so` à celle du fichier officiel.
- Un résumé ne permet pas de revoir la photo, mais peut trahir son genre de sujet à qui accède aux données privées de l'application.
- Un choix de plus de 90 jours garde le résumé de l'image sans lien avec la photo. La politique le dit.

## 10. Version 0.3.11 : rangement, arrêt de l'IA, licences

Contrôle du 26 décembre 2026 : commit `a4bafbb` et l'APK livré. **Fusion approuvée. Envoi sur Google Play pas encore** : corriger d'abord les trois points ci-dessous, puis recompiler. Les 232 tests passent. Aucun essai sur téléphone ni émulateur pendant ce contrôle ; le comportement d'Android est lu dans son code (versions 11 et 14).

**Défauts confirmés dans le code, à corriger avant l'envoi**
1. **Traces des photos disparues (moyen)** : `rangement_v1.json` garde leur identifiant, leur date et leurs dimensions. Le tri ne se fait qu'en ouvrant « Ranger », et le fichier n'est réécrit qu'au choix suivant. La politique promet un effacement après 90 jours, à l'ouverture de l'application. Signalé par Marketing.
2. **Photos de WhatsApp (moyen, sans perte)** : « Ranger » les propose, mais Android interdit de sortir un fichier de `Android/media/<application>/`. Elles resteraient toujours dans la liste. Ne pas proposer les photos dont le dossier commence par `Android/`.
3. **Politique web en retard** : `marketing/politique-confidentialite.md` et sa version anglaise ne parlent ni du rangement, ni des conseils, ni du résultat de l'essai de l'IA. L'écran de l'application les cite. Les deux doivent être égaux avant publication.

**Risque supposé (moyen), à mesurer**
- Le module `photo_manager` déplace jusqu'à 500 photos d'un coup sur le fil principal. L'écran peut se figer et Android proposer de fermer l'application. Une coupure en route ne perdrait rien : chaque photo est soit à l'ancienne place, soit à la nouvelle. Essayer avec 500 photos.

**Points contrôlés et bons**
- **Déplacement** : rien ne bouge sans la fenêtre d'Android. Android renomme une photo si son nom existe déjà dans le dossier ; il n'écrase rien. Il refuse de changer de carte mémoire. L'application relit ensuite la place de chaque photo avant de la dire déplacée.
- **Nom de dossier** : `/`, `..` et les signes interdits sont refusés. On reste dans `Pictures/`.
- **Arrêt de l'IA** (`essai_ia.dart`) : après un arrêt, une ouverture sans les modèles ; après deux de suite, plus d'essai jusqu'à un changement de modèles. En cas de doute, pas de suggestion. Android peut aussi fermer l'application pendant l'essai : les suggestions par l'image seraient alors coupées à tort, sans autre effet.
- **Licences** : l'avis de LiteRT affiché est identique à celui de Google, et les modèles sont cités. Le manque relevé en section 9 est réglé.
- **APK** : autorisations inchangées, sans Internet, non débogable, sans sauvegarde automatique. Modèles identiques au dépôt, `libLiteRt.so` identique à celle de Google. Bibliothèques inchangées depuis la section 9. Seul échec de `verifier_apk.sh` : la clé de test, attendue.

## 11. Version 0.3.12 : déplacement réécrit

Contrôle du 26 décembre 2026 : `a4bafbb..767da63` et l'APK livré. **Fusion et code approuvés pour le test fermé.** Avant l'envoi : publier la politique web à jour et signer avec la clé du porteur du projet. Les 235 tests passent. Aucun essai sur téléphone ni émulateur pendant ce contrôle ; l'ingénieur annonce deux essais avec 500 photos sur l'émulateur, sans alerte d'Android.

**Déplacement (`MainActivity.kt`)**
- **Aucune perte ni écrasement possible d'après le code** : il change seulement le dossier de chaque photo. Android renomme alors le fichier d'un seul coup, avec un autre nom si le premier est pris (code d'Android 11 et 14, section 10). Aucune copie, aucune suppression, aucun contenu réécrit.
- **Coupure ou échec en route** : chaque photo est à l'ancienne place ou à la nouvelle. Un échec n'arrête pas les autres. L'application relit la galerie avant de dire lesquelles sont déplacées, même après une erreur ; un test le vérifie.
- **Seulement les photos acceptées** : la fenêtre d'Android et le déplacement reçoivent la même liste. L'application n'a aucun droit d'écriture sans cet accord. Un refus arrête tout.
- **Écran figé** : le travail se fait hors du fil de l'écran, 20 photos à la fois.

**Points de la section 10**
- Photos disparues : leurs choix de rangement sont effacés après 90 jours, à l'ouverture, sans passer par « Ranger ». Corrigé et testé.
- Dossiers `Android/` : plus proposés. Corrigé et testé.
- Politique web : pas encore à jour dans les branches lues pendant ce contrôle. Six paragraphes diffèrent de l'écran de l'application, dans chaque langue.

**Autres**
- « Réessayer » pour l'IA : si les modèles ferment encore l'application, la protection s'applique de nouveau à l'ouverture suivante. Pas de fermeture en boucle.
- APK : autorisations et bibliothèques identiques à la version 0.3.11, sans Internet. Seul échec de `verifier_apk.sh` : la clé de test, attendue.

**Risque faible** : si la galerie devient illisible juste après une panne, l'application peut dire qu'aucune photo n'a bougé alors que certaines sont déplacées. La lecture suivante corrige l'affichage.
