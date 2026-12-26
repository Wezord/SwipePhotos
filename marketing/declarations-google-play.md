# Déclarations Google Play : réponses préparées

**Brouillon du 26 décembre 2026, version 0.3.12 (767da63).** D'après son code, `securite/rapport-securite.md` et les pages d'aide de Google. **À relire sur l'APK distribué.**

## 1. Sécurité des données

| Question | Réponse proposée | Pourquoi |
|---|---|---|
| L'application collecte-t-elle ou partage-t-elle des données ? | **Non** | Google appelle « collecte » l'envoi de données hors de l'appareil, bibliothèques comprises. Un traitement uniquement sur l'appareil n'est pas à déclarer [1] |
| Chiffrement pendant l'envoi | Sans objet | Aucun envoi |
| Demande de suppression | Sans objet | Nous ne détenons rien |

**Preuves :** l'autorisation Internet est retirée du manifeste ; un test automatique le vérifie ; `securite/verifier_apk.sh` le contrôle sur l'APK ; aucune bibliothèque de publicité ou de mesure dans `pubspec.yaml` ; l'application et son lecteur vidéo ne transmettent aucune mesure.

**Ce que l'application garde sur l'appareil ne change pas la réponse :** les choix, les habitudes, la présence d'un code sur une capture (oui ou non, jamais son contenu), les photos semblables triées ensemble, les vidéos impossibles à lire et la réponse sur l'ajout des vidéos ne sont jamais envoyés. Il en va de même des résumés d'images, de la présence d'un visage et des choix de rangement.

### Les mesures du lecteur vidéo, coupées

Par défaut, le lecteur Media3 remet à Android des mesures de lecture, que Google peut recueillir selon un réglage du téléphone [5]. L'application lui cache maintenant ce service (`SansMesures.kt`) : le lecteur n'ouvre plus de session de mesure.

- **À écrire :** « L'application et son lecteur ne transmettent aucune mesure. »
- **À ne pas écrire :** « Android n'enregistre rien. » Le système garde ses propres traces, par exemple l'usage du son par une application.

**Pourquoi « Non » reste juste :** Google vise les données envoyées hors de l'appareil **depuis l'application**, bibliothèques comprises [1]. Ni l'application ni son lecteur n'en envoient. Les traces qu'Android crée lui-même ne viennent pas d'eux. C'est ma lecture : la page de Google ne parle pas des traces du système.

**À chaque mise à jour de `video_player`**, refaire le contrôle décrit dans `application/README.md`. Si les mesures reviennent, cette réponse est à revoir.

**La réponse devient fausse** si l'on ajoute l'accès à Internet, une mesure d'usage, un rapport de plantage envoyé, une publicité ou un partage de données vers une autre application.

Le formulaire est exigé pour un test fermé, ouvert ou une publication. Une application présente seulement en test interne en est dispensée [1].

## 2. Accès à toutes les photos

**Règle actuelle :** `READ_MEDIA_IMAGES` et `READ_MEDIA_VIDEO` sont réservées aux applications dont la fonction centrale exige un accès large, quand le sélecteur de photos d'Android ne suffit pas. Google cite les galeries qui gèrent toutes les photos d'une personne [2][3]. **Il ne cite pas les applications de tri ou de nettoyage : un refus est possible.**

Je n'ai pas pu lire les questions exactes de la Play Console ni leurs limites de longueur.

### Réponse courte, photos

> L'application gère toute la galerie : elle présente chaque photo pour la garder ou la supprimer, déplace des photos dans un dossier, regroupe les photos semblables et suit la corbeille. Le sélecteur oblige à choisir les photos d'avance, ce que l'application sert justement à éviter.

> *English:* The app manages the user's entire gallery: it shows each photo to keep or delete, moves photos into folders, groups similar shots and tracks trashed items. The photo picker requires choosing photos in advance, which is the very task the app performs.

### Réponse courte, vidéos (la 0.3.0 demande `READ_MEDIA_VIDEO`)

> Les vidéos occupent beaucoup de place. L'application les présente toutes pour que la personne garde ou supprime chacune. Le sélecteur oblige à les choisir d'avance.

> *English:* Videos take up a lot of storage. The app presents all of them so the user can keep or delete each one. The photo picker requires choosing them in advance.

### Réponse détaillée

> **Fonction centrale.** Parcourir et gérer l'ensemble des photos du téléphone. Sans accès à la galerie, l'application n'a pas d'autre usage.
>
> **Pourquoi le sélecteur ne suffit pas.**
> 1. La personne ne sait pas d'avance quelles photos supprimer. Elle les découvre une par une.
> 2. Retrouver des photos semblables demande de les comparer entre elles.
> 3. L'application vérifie qu'une photo est toujours là et n'a pas changé juste avant de demander sa suppression.
> 4. Elle montre les photos à la corbeille pour permettre de les reprendre.
>
> **Vidéos.** L'application lit leurs informations, dont la durée, et les présente une par une. Elle n'analyse pas leurs images. Elle n'en lit aucune avant que la personne ait touché « Ajouter mes vidéos ». Si l'accès à toutes les photos est déjà accordé, Android accorde les vidéos sans rien afficher : c'est donc cet écran de l'application qui recueille l'accord.
>
> **Accès limité.** La personne peut ne partager que certaines photos ; le tri fonctionne alors sur celles-ci. En cas de refus, l'application explique pourquoi elle a besoin des photos et ouvre les réglages.
>
> **Protection.** Traitement sur l'appareil. L'application ne demande pas l'accès à Internet. Toute suppression et tout déplacement passent par la confirmation d'Android.

### Pour réduire le risque de refus

- Dans la fiche, parler d'abord de **gérer et trier sa galerie**. Éviter « nettoyeur ».
- Préparer une courte vidéo avec des photos de démonstration : demande d'accès, tri, photos semblables, relecture, corbeille. Google peut la demander (supposé).
- Demander la vidéo **seulement** quand le tri des vidéos est livré.
- Si Google refuse : ne pas insister avec le même texte. Étudier un tri limité aux photos choisies par la personne.

## 3. Autres déclarations

| Sujet | Réponse proposée |
|---|---|
| Politique de confidentialité | Adresse publique de `politique-confidentialite.md`, une fois complétée. **Obligatoire même sans collecte** [1] |
| Publicité | Non |
| Identifiant publicitaire | Non |
| Actualités, application gouvernementale | Non |
| Fonctionnalités financières, santé | Aucune |
| Connexion requise | Non, tout est accessible sans compte |
| Public visé | 18 ans et plus, pour ne pas viser les enfants (choix proposé) |
| Classification du contenu | Répondre selon l'application : ni violence, ni sexe, ni jeu d'argent, ni échange entre utilisateurs. Elle affiche les photos personnelles de l'utilisateur |

La console peut afficher d'autres questions. Répondre d'après l'application, pas d'après ce brouillon.

## 4. À corriger dans l'application avant un test fermé

1. **Contrôler l'APK distribué** avec `securite/verifier_apk.sh`, une fois signé avec la clé définitive.
2. **Vérifier que le lecteur ne transmet pas de mesures** dans cet APK (section 1).

Déjà présents dans le code : la politique dans l'application, exigée par Google [4], et l'avertissement sur Google Photos avant la première suppression.

## Sources

Pages de Google lues le 24 décembre 2026, parfois dans une copie enregistrée plus tôt en décembre.

1. [Sécurité des données](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
2. [Règle sur les autorisations photo et vidéo](https://support.google.com/googleplay/android-developer/answer/16935362?hl=en)
3. [Détails de cette règle](https://support.google.com/googleplay/android-developer/answer/14115180)
4. [Données utilisateur et politique de confidentialité](https://support.google.com/googleplay/android-developer/answer/10144311)
5. [Code de Media3, réglage `setUsePlatformDiagnostics`](https://github.com/androidx/media/blob/release/libraries/exoplayer/src/main/java/androidx/media3/exoplayer/ExoPlayer.java)
