# Déclarations Google Play : réponses préparées

**Brouillon du 24 décembre 2026 pour la version avec publicité, pas encore développée. Rien n'est envoyé.** Pour la version de test sans publicité, garder les réponses de la branche `main`. **À relire sur l'APK distribué**, avec la version exacte du kit AdMob.

## 1. Sécurité des données

| Question | Réponse proposée | Pourquoi |
|---|---|---|
| L'application collecte-t-elle ou partage-t-elle des données ? | **Oui, les deux** | Le kit AdMob en envoie à Google [1][6] |
| Chiffrement pendant l'envoi | Oui | Google l'indique pour son kit [6] |
| Demande de suppression | Non | Nous ne détenons pas ces données ; elles sont chez Google |
| Collecte facultative ? | **À confirmer** | « Facultative » seulement si rien n'est envoyé après un refus |

### Données à déclarer, collectées et partagées

But pour toutes : publicité, analyse et prévention de la fraude [6].

| Type dans le formulaire | Ce que c'est |
|---|---|
| Position approximative | Déduite de l'adresse IP |
| Interactions avec l'application | Ouvertures, appuis, vidéos publicitaires vues |
| Journaux de plantage | Plantages |
| Diagnostics | Temps d'ouverture, blocages, énergie |
| Identifiants de l'appareil ou autres | Identifiant de l'application, et identifiant publicitaire s'il n'est pas retiré |

**À ne pas déclarer, si le code le confirme :** photos, vidéos, fichiers, choix et habitudes. Ils restent traités sur l'appareil.

**Contrôles à faire par l'ingénieur et la sécurité**

1. Aucun appel à la régie ne reçoit une photo, un nom de fichier, un dossier ou un choix.
2. Capturer le trafic réseau pendant un tri complet : rien vers un autre service que Google et ses partenaires déclarés.
3. Liste des autorisations de l'APK : seulement celles attendues. `verifier_apk.sh` et `confidentialite_test.dart` interdisent Internet aujourd'hui ; les adapter sans supprimer le contrôle.
4. Aucune annonce demandée avant l'accord, ni après un refus.
5. Le lecteur vidéo ne transmet toujours pas ses mesures (`SansMesures.kt`) [5]. L'ajout d'Internet rend ce contrôle plus important.

Le formulaire est exigé pour un test fermé, ouvert ou une publication. Une application présente seulement en test interne en est dispensée [1].

## 2. Accès à toutes les photos

**Règle actuelle :** `READ_MEDIA_IMAGES` et `READ_MEDIA_VIDEO` sont réservées aux applications dont la fonction centrale exige un accès large, quand le sélecteur de photos d'Android ne suffit pas. Google cite les galeries qui gèrent toutes les photos d'une personne [2][3]. **Il ne cite pas les applications de tri ou de nettoyage : un refus est possible.**

Je n'ai pas pu lire les questions exactes de la Play Console ni leurs limites de longueur.

### Réponse courte, photos

> L'application gère toute la galerie : elle présente chaque photo pour la garder ou la supprimer, regroupe les photos semblables et suit la corbeille. Le sélecteur oblige à choisir les photos d'avance, ce que l'application sert justement à éviter.

> *English:* The app manages the user's entire gallery: it shows each photo to keep or delete, groups similar shots and tracks trashed items. The photo picker requires choosing photos in advance, which is the very task the app performs.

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
> **Protection.** Les photos et vidéos sont traitées sur l'appareil. Elles ne sont ni envoyées, ni utilisées pour la publicité. L'accès à Internet sert à afficher une annonce sur l'écran de fin. Toute suppression passe par la confirmation d'Android.

### Pour réduire le risque de refus

- **La publicité peut rendre l'examen plus délicat (supposé).** Google interdit de vendre les données personnelles et limite leur usage à ce que la personne attend [4]. Dire clairement que les photos ne servent pas à la publicité.
- Dans la fiche, parler d'abord de **gérer et trier sa galerie**. Éviter « nettoyeur ».
- Préparer une courte vidéo avec des photos de démonstration : demande d'accès, tri, photos semblables, relecture, corbeille. Google peut la demander (supposé).
- Demander la vidéo **seulement** quand le tri des vidéos est livré.
- Si Google refuse : ne pas insister avec le même texte. Étudier un tri limité aux photos choisies par la personne.

## 3. Autres déclarations

| Sujet | Réponse proposée |
|---|---|
| Politique de confidentialité | Adresse publique de `politique-confidentialite.md`, une fois complétée. **Obligatoire** [1] |
| Publicité | **Oui.** Google affiche « Contient des annonces ». Une fausse réponse peut faire suspendre l'application [7] |
| Identifiant publicitaire | **Non**, si l'autorisation `AD_ID` est retirée de l'APK. Le kit AdMob peut l'ajouter tout seul [8]. Sinon : oui, pour la publicité |
| Connexion requise | Non, tout est accessible sans compte |
| Public visé | 18 ans et plus, pour ne pas viser les enfants (choix proposé) |
| Classification du contenu | Répondre selon l'application : ni violence, ni sexe, ni jeu d'argent, ni échange entre utilisateurs. Elle affiche les photos personnelles de l'utilisateur |

La console peut afficher d'autres questions. Répondre d'après l'application, pas d'après ce brouillon.

## 4. À faire dans l'application avant de diffuser cette version

1. **Fenêtre d'accord de Google**, vérifiée à chaque ouverture, avec « Ne pas accepter » au premier écran [9].
2. **Une ligne « Choix de publicité »** pour changer d'avis, quand Google la demande [9].
3. **Écran « Confidentialité »** : reprendre `politique-confidentialite.md`.
4. **Écran d'accueil :** « Elles ne sont envoyées nulle part » reste vrai pour les photos, si les contrôles de la section 1 le confirment.
5. **Annonce signalée « Publicité »**, loin de « Continuer », de « Voir la corbeille » et de l'invitation à ajouter les vidéos.
6. **Contrôler l'APK distribué**, une fois signé avec la clé définitive.

Déjà présents dans le code : la politique dans l'application, exigée par Google [4], et l'avertissement sur Google Photos avant la première suppression.

## Sources

Pages de Google lues le 24 décembre 2026, parfois dans une copie enregistrée plus tôt en décembre.

1. [Sécurité des données](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
2. [Règle sur les autorisations photo et vidéo](https://support.google.com/googleplay/android-developer/answer/16935362?hl=en)
3. [Détails de cette règle](https://support.google.com/googleplay/android-developer/answer/14115180)
4. [Données utilisateur et politique de confidentialité](https://support.google.com/googleplay/android-developer/answer/10144311)
5. [Code de Media3, réglage `setUsePlatformDiagnostics`](https://github.com/androidx/media/blob/release/libraries/exoplayer/src/main/java/androidx/media3/exoplayer/ExoPlayer.java)
6. [AdMob, données à déclarer](https://developers.google.com/admob/android/privacy/play-data-disclosure)
7. [Google Play, déclaration des annonces](https://support.google.com/googleplay/android-developer/answer/9859455)
8. [Google Play, identifiant publicitaire](https://support.google.com/googleplay/android-developer/answer/6048248?hl=en)
9. [AdMob pour Flutter, demander l'accord](https://developers.google.com/admob/flutter/eu-consent)
