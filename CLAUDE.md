# SwipePhotos : guide des agents

## Le projet

Application pour trier les photos de sa galerie : à gauche pour supprimer, à droite pour garder.
Elle apprend des swipes et suggère de plus en plus de photos à supprimer.
Rien n'est supprimé sans relecture ni confirmation du téléphone.

## Décisions prises

- But : libérer de la place sur le téléphone.
- Photos seulement d'abord, vidéos ensuite. Android d'abord, iPhone ensuite.
- Flutter, sans serveur ni compte : les photos ne quittent pas le téléphone.
- Aucun achat intégré avant la bêta.

## Carte du dépôt

| Chemin | Contenu |
|---|---|
| `README.md` | Présentation et liens vers les documents |
| `ingenieur/architecture.md` | Contraintes des systèmes (2), technologie (3), structure (4), apprentissage (5), étapes (6) |
| `ingenieur/simulation/` | Simulations de l'apprentissage et des doublons, sur données synthétiques |
| `design/fiche-design.md` | Parcours (2), calcul de la place (3), suggestions (4), identité visuelle (5), règles de développement (6) |
| `design/maquette/` | Maquette `index.html`, images et leurs crédits |
| `marketing/etude-marketing.md` | Concurrents (3), positionnement (5), demandes au produit (6), prix (7), lancement (8), mesures (9) |
| `critique/critique-v2.md` | Critique à jour ; points à régler avant les suggestions (2) |
| `critique/critique-v1.md` | Première critique, historique |
| `critique/verifications/` | Scripts qui contrôlent les simulations |
| `candide/retour-candide.md` | Retour d'un regard neuf sur la maquette |

Les numéros renvoient aux sections `## N.` des documents. Le prototype est en cours sur la branche `ingenieur`.

## Économiser les tokens

- Partir de cette carte et n'ouvrir que les fichiers utiles à la tâche.
- Trouver la section avec `grep -n '^## '`, puis lire seulement ce passage.
- Limiter les longues sorties de commandes (`head`, `tail`, `--stat`, mode silencieux).
- Modifier le passage concerné au lieu de réécrire tout le fichier.
- Répondre brièvement, sans recopier les documents.
- Pas plus de 3 sous-agents à la fois.
- Mettre cette carte à jour quand un fichier ou un dossier important change.

## Règles de travail

- Une branche et un worktree par agent : `candide`, `ingenieur`, `marketing`, `design`, `critique`.
- Ne pas toucher aux worktrees des autres agents. Seul le manager fusionne dans `main`, sans `--force`.
- Le dépôt est public : aucun e-mail, nom réel, chemin personnel, secret ou photo privée, y compris dans les commits.
- Commits avec l'adresse `noreply` de GitHub. Contrôler le contenu avant chaque push.
