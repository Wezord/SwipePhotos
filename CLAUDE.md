# SwipePhotos : guide des agents

## Le projet

Application pour trier les photos de sa galerie : à gauche pour supprimer, à droite pour garder.
Elle apprend des swipes et suggère de plus en plus de photos à supprimer.
Rien n'est supprimé sans relecture ni confirmation du téléphone.

## Décisions prises

- But : libérer de la place sur le téléphone.
- Photos d'abord ; vidéos en option, incluses depuis la version 0.3.0. Android d'abord, iPhone ensuite.
- Flutter, sans serveur ni compte : les photos ne quittent pas le téléphone.
- Aucun achat intégré avant la bêta.

## Carte du dépôt

| Chemin | Contenu |
|---|---|
| `README.md` | Présentation et liens vers les documents |
| `application/` | **Prototype** Android en Flutter, version 0.3.15, photos et vidéos ; carte du code et règles de sûreté dans `application/README.md` |
| `securite/rapport-securite.md` | Défauts (1), risques supposés (2), points contrôlés (3), contrôle avant distribution (4), vidéos (5), version 0.3.2 (6), Google Play (7), mesures du lecteur vidéo (8), version 0.3.9 et IA (9), versions 0.3.11 (10) et 0.3.12 (11) |
| `securite/signature.md` | Sauvegarder, redéclarer ou changer la clé de publication, hors du dépôt |
| `securite/envoyer-sur-google-play.md` | Marche à suivre pour le porteur du projet : clé, compilation, envoi, avec `google-play.ps1` |
| `securite/verifier_apk.sh` | Contrôle d'un APK avant distribution : autorisations, réglages, signature |
| `ingenieur/architecture.md` | Contraintes des systèmes (2), technologie (3), structure (4), apprentissage (5), étapes (6) |
| `ingenieur/simulation/` | Simulations de l'apprentissage et des doublons sur données synthétiques, mesures du flou et de la ressemblance ; `mesure_gouts.dart` et `mesure_semblables.dart` mesurent le code de l'application |
| `design/fiche-design.md` | Parcours (2), calcul de la place (3), suggestions (4), identité visuelle (5), vidéos (5 bis), photos semblables (5 ter), rangement dans un dossier (5 quater), tutoriel (5 quinquies), règles de développement (6), à reprendre par l'ingénieur (9) |
| `design/maquette/` | Maquette `index.html`, images et leurs crédits ; icônes dans `design/icones/` |
| `design/google-play/` | Images de la fiche Google Play ; prêtes dans `pret/` |
| `marketing/etude-marketing.md` | Concurrents (3), positionnement (5), demandes au produit (6), prix (7), lancement (8), mesures (9) |
| `marketing/inspirations.md` | Idées reprises d'applications connues (2, 3), effets sur le produit (4), nom (8) |
| `marketing/fiche-store.md` | Ébauche de la fiche Google Play, nom provisoire |
| `marketing/fiche-store-en.md`, `politique-confidentialite-en.md` | **Brouillons** : fiche et politique en anglais, sans publicité ; à garder égales aux versions françaises |
| `marketing/beta-testeurs.md` | **Brouillon** : recrutement (1), questionnaire (2), seuils (3) ; `politique-confidentialite.md` : **brouillon** |
| `marketing/declarations-google-play.md` | **Brouillon** : sécurité des données (1), accès aux photos (2), à corriger avant le test (4) |
| `marketing/publier-test-google-play.md` | **Brouillon** : frais, étapes, ce que seul le porteur du projet peut faire (2) |
| `marketing/gagner-de-l-argent.md` | **Note de décision** : publicité, achat unique ou soutien (1, 2), effets (4), déclarations en France (6) |
| `critique/critique-application-v1.md` | Sûreté du prototype : défauts, corrections vérifiées, avis |
| `critique/critique-v3-marche.md` | Marketing face au marché (2, 3) ; `test-public-simule.md` : maquette v4, six profils simulés |
| `critique/critique-v2.md` | Points techniques à régler avant les suggestions (2) ; `critique-v1.md` : historique |
| `critique/verifications/` | Scripts qui contrôlent les simulations, les données des stores et la sûreté du prototype |
| `anti-ia/regles.md` | **À lire avant de changer un écran, un texte ou une image** : apparence (2), textes (3), contrôle (4), reste à faire (5) ; `fiche-store.md` : fiche réécrite, à valider |
| `candide/` | Regard neuf sur la maquette (`retour-candide.md`), la fiche de store (`retour-fiche-store.md`), les vidéos (`retour-videos.md`) et essais simulés (`retour-essais-maquette.md`) |

Les numéros renvoient aux sections `## N.` des documents. État : version 0.3.15, français et anglais, dans `main` : mélanger, choisir la période, bouton « Écarter », rappel sur la copie en ligne de Google Photos ; la 0.3.13 est chez les testeurs du test fermé ; nom provisoire Photolège, pas encore validée sur un vrai téléphone. Le développement continue sur la branche `ingenieur`.

## Économiser les tokens

- Partir de cette carte et n'ouvrir que les fichiers utiles à la tâche.
- Trouver la section avec `grep -n '^## '`, puis lire seulement ce passage.
- Limiter les longues sorties de commandes (`head`, `tail`, `--stat`, mode silencieux).
- Modifier le passage concerné au lieu de réécrire tout le fichier.
- Répondre brièvement, sans recopier les documents.
- Pas plus de 3 sous-agents à la fois.
- Mettre cette carte à jour quand un fichier ou un dossier important change.

## Règles de travail

- Une branche et un worktree par agent : `candide`, `ingenieur`, `marketing`, `design`, `critique`, `anti-ia`.
- Ne pas toucher aux worktrees des autres agents. Seul le manager fusionne dans `main`, sans `--force`.
- Le dépôt est public : aucun e-mail, nom réel, chemin personnel, secret ou photo privée, y compris dans les commits.
- **Clé de signature : aucun agent ne la crée, ni ne lit ou n'affiche `key.properties` ou un fichier `.jks`.** Seul le porteur du projet s'en occupe.
- Commits avec l'adresse `noreply` de GitHub. Contrôler le contenu avant chaque push.
