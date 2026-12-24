# Bêta : recruter et interroger les testeurs

**Brouillon du 24 décembre 2026. Rien n'est publié.** Chaque envoi demande l'accord du porteur du projet. Les passages entre crochets sont à compléter.

## 1. Message de recrutement

### Version longue (forum, groupe)

> **Je cherche des testeurs Android pour une application qui trie les photos**
>
> Bonjour, je développe une application Android pour faire de la place dans sa galerie : à gauche on supprime, à droite on garde. Quand elle remarque que vous supprimez souvent vos captures d'écran, elle vous le dit et vous demande si elle peut vous en proposer d'autres.
>
> Vos photos restent sur votre téléphone : l'application ne demande pas l'accès à Internet. Pas de compte, pas de publicité, et c'est gratuit pour le test.
>
> **Il vous faut** Android 11 ou plus récent, un compte Google et une galerie qui déborde.
> **Je vous demande** de trier vos photos au moins deux fois, de rester inscrit 14 jours de suite (Google l'exige) et de répondre à un questionnaire de 5 minutes.
>
> **À savoir avant :** c'est une version d'essai. Rien ne part sans votre confirmation, et les photos passent par la corbeille du téléphone. Si vous utilisez Google Photos, une suppression peut aussi retirer la photo de votre compte Google. Ayez une copie de vos photos importantes et commencez par une dizaine de photos sans valeur.
>
> Intéressé ? [lien d'inscription]

### Si la version testée contient de la publicité

Le message ci-dessus vaut pour la version sans publicité. Pour l'autre, remplacer le paragraphe « Vos photos restent… » par :

> Vos photos ne sont pas envoyées. L'application affiche une publicité sur l'écran de fin : pour cela, elle utilise Internet et Google reçoit des données techniques, comme l'adresse IP. Votre accord est demandé avant toute publicité. Pas de compte, et c'est gratuit.

Ajouter : « Ne touchez pas la publicité pour m'aider : c'est interdit par la régie. »

### Version courte (proche)

> Tu as Android et trop de photos ? Je teste une application pour les trier d'un geste. Il me faut des testeurs pendant 14 jours : deux séances de tri et 5 minutes de questions. Commence par des photos sans importance, c'est une version d'essai. Ça te dit ?

### Règles

- Viser **20 inscrits** pour en garder 12 pendant 14 jours consécutifs.
- Lire les règles du forum et se présenter comme l'auteur.
- Ni avis en échange d'un cadeau, ni avis dictés.
- N'annoncer les vidéos que lorsque la version 0.3.0 est dans les mains des testeurs.
- Ne jamais demander de capture montrant une photo personnelle.

## 2. Questionnaire (5 minutes)

**En tête :** « Réponses anonymes, lues seulement pour améliorer l'application. N'indiquez ni nom ni e-mail et n'envoyez aucune photo. » À remplir **après la deuxième séance de tri**.

| N° | Thème | Question | Réponse |
|---|---|---|---|
| 1 | Contexte | Combien de photos avez-vous triées, environ ? | Moins de 50 / 50 à 200 / plus de 200 |
| 2 | Compréhension | Avec vos mots, que fait cette application ? | Libre |
| 3 | Compréhension | Après avoir confirmé une suppression, où sont vos photos ? | Effacées pour toujours / dans la corbeille du téléphone / je ne sais pas |
| 4 | Confiance | Avez-vous eu peur de perdre une photo ? | 1 (jamais) à 5 (souvent), puis « À quel moment ? » |
| 5 | Confiance | Une photo a-t-elle disparu sans que vous le vouliez ? | Non / oui, récupérée / **oui, perdue** |
| 6 | Suggestions | L'application vous a-t-elle proposé des photos à supprimer ? | Oui / non / je ne sais pas |
| 7 | Suggestions | Si oui, sur 10 propositions, combien étaient bonnes ? | 0 à 10 |
| 8 | Suggestions | Qu'a-t-elle retenu de vos habitudes ? Était-ce juste ? | Libre |
| 9 | Vidéos (dès la 0.3.0) | Avez-vous trié des vidéos ? Qu'est-ce qui vous a gêné ? | Libre |
| 10 | Prix | Que paieriez-vous, et pour quoi ? « Rien » est une bonne réponse. | Libre |
| 11 | Nom | L'application pourrait s'appeler Photolège, Pellitri ou Désencombro. Lequel retenez-vous le mieux ? | Choix, ou « aucun » |
| 12 | Bilan | Si elle disparaissait demain, seriez-vous… | Très déçu / un peu déçu / pas déçu, puis « Pourquoi ? » |

**À l'oral, avec cinq personnes :** leur dire chaque nom une fois, puis leur demander de l'épeler.

## 3. Lire les réponses

Seuils supposés, à fixer avant de lire les résultats.

| Résultat | Décision |
|---|---|
| Une seule réponse « oui, perdue » à la question 5 | **Arrêter les invitations** et chercher la cause |
| Moins de 8 personnes sur 10 répondent « corbeille » à la question 3 | Revoir les textes de suppression |
| Moins de 7 sur 10 en moyenne à la question 7 | Ne pas mettre les suggestions en avant |
| Personne ne cite l'apprentissage à la question 2 | Changer la première image de la fiche |
| Aucun achat précis cité à la question 10 | Ne pas développer d'achat |

Ce questionnaire donne des impressions. Il ne remplace pas l'essai qui compare l'apprentissage à des règles simples (`etude-marketing.md`, section 9).

**Garder une trace** du nombre d'invités, des retours et des changements faits : Google les demande avant la publication.
