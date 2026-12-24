# Ouvrir le compte publicitaire AdMob

**Brouillon du 24 décembre 2026. Aucun compte créé.** AdMob est la régie de Google pour les applications. Seul le porteur du projet peut faire ces étapes : elles demandent son identité, son adresse et son compte bancaire. **Ne jamais mettre ces informations dans le dépôt ni dans un message aux agents.**

## 1. À savoir avant

- **Pas de vraie publicité avant la publication.** AdMob n'approuve qu'une application publiée, visible par tous sur Google Play et reliée au compte [1]. Pendant les tests, on n'affiche que des annonces d'essai, qui ne rapportent rien.
- **Rien ne presse.** Le compte peut attendre la fin du test fermé. L'ingénieur peut travailler avec les annonces d'essai de Google, sans compte [2].
- **Adresse publique.** Dès que l'application rapporte de l'argent, Google Play affiche l'adresse complète du développeur (`publier-test-google-play.md`).
- **Premier versement à 70 €** [3]. D'après nos estimations, il peut ne jamais arriver avec peu d'utilisateurs (`gagner-de-l-argent.md`, section 2).

## 2. Les étapes

| Ordre | Quand | Action |
|---|---|---|
| 1 | Avant le compte | Confirmer avec le service des impôts et l'Urssaf comment déclarer ces revenus (`gagner-de-l-argent.md`, section 6) |
| 2 | Avant le compte | Préparer un site public avec la politique de confidentialité. Il servira aussi à l'étape 7 |
| 3 | Après un test réussi | Créer le compte sur [admob.google.com](https://admob.google.com), de préférence avec le compte Google réservé au projet. 18 ans minimum [4]. Google l'examine, en général en moins de 24 heures [5] |
| 4 | Aussitôt | Donner l'identité, l'adresse et le téléphone demandés [5]. L'adresse doit être exacte : Google y envoie un code par courrier [6] |
| 5 | Aussitôt | Ajouter l'application, créer un bloc d'annonce, et transmettre à l'ingénieur **seulement** l'identifiant de l'application et celui du bloc. Ils seront lisibles dans l'application : ce ne sont pas des mots de passe |
| 6 | Avant de publier cette version | Créer la fenêtre d'accord, « Confidentialité et messages », avec les réglages de la section 3 |
| 7 | Après la publication | Mettre le fichier `app-ads.txt` à la racine du site, et indiquer ce site sur la fiche Google Play [7]. Sans cela, la diffusion est limitée [5] |
| 8 | Après la publication | Relier l'application à sa fiche Google Play et attendre l'examen, en général 2 à 3 jours [1] |
| 9 | Quand Google le demande | Vérifier l'identité, saisir le code reçu par courrier, puis donner le compte bancaire [6] |

**Le site :** `app-ads.txt` doit être à la racine, par exemple `exemple.fr/app-ads.txt`, pas dans un sous-dossier [7]. Une page GitHub gratuite convient si elle est à la racine de l'adresse `wezord.github.io` (à essayer).

**Règle à respecter toujours :** ne jamais toucher ses propres annonces, ni le demander à des proches ou aux testeurs. Google peut y voir une fraude [2].

## 3. Réglages proposés

| Réglage | Proposition | Pourquoi |
|---|---|---|
| Format | Une annonce fixe, signalée « Publicité », sur l'écran de fin | Choix du projet |
| Publicité personnalisée | **Non** | Moins de données, plus simple à expliquer. Rapporte sans doute moins |
| Identifiant publicitaire | Retiré de l'application | Même raison |
| Fenêtre d'accord | « Ne pas accepter » visible dès le premier écran [8] | La CNIL demande que refuser soit aussi simple qu'accepter [9] |
| Après un refus | Aucune annonce, tri inchangé | Le plus sûr. Google prévoit un mode « limité » sans accord, mais des données partent quand même |
| Partenaires publicitaires | Liste la plus courte possible | Il faut citer chacun d'eux [10] |
| Catégories sensibles | Bloquées : jeux d'argent, rencontres, régimes, politique | L'annonce arrive juste après des photos personnelles |
| Autres régies | Aucune | Chaque régie ajoute des données à déclarer |

Ces choix protègent la confiance plus que le revenu. **Le porteur du projet peut les changer** ; la politique et les déclarations devront alors suivre.

## 4. En attente de l'ingénieur

1. Version exacte du kit AdMob et liste finale des autorisations.
2. Preuve que ni photo ni choix ne part (`declarations-google-play.md`, section 1).
3. Faut-il contacter Google à chaque ouverture pour la fenêtre d'accord ? C'est ce que demande sa documentation [11].
4. Comportement après un refus, sans connexion, et quand aucune annonce n'est disponible : l'écran de fin doit rester propre.
5. Place de l'annonce sur l'écran de fin, et ligne « Choix de publicité ».

Ensuite, je retire les mentions « [À CONFIRMER] » de la politique.

## Sources

Lues le 24 décembre 2026, parfois dans une copie enregistrée plus tôt.

1. [Examen de l'application](https://support.google.com/admob/answer/10564477?hl=en)
2. [Tester les annonces](https://support.google.com/admob/answer/9388275?hl=en)
3. [Seuils de paiement](https://support.google.com/admob/answer/2772208?hl=en)
4. [Âge minimum](https://support.google.com/admob/answer/2785008?hl=en)
5. [Bien démarrer](https://support.google.com/admob/answer/15948559?hl=en-AU)
6. [Étapes jusqu'au paiement](https://support.google.com/admob/checklist/2998383?hl=en)
7. [Fichier app-ads.txt](https://support.google.com/admob/answer/9363762?hl=en)
8. [Créer la fenêtre d'accord](https://support.google.com/admob/answer/10113207?hl=en)
9. [CNIL, applications mobiles](https://www.cnil.fr/fr/recommandations-applications-mobiles)
10. [Règles de Google sur l'accord des utilisateurs](https://www.google.com/about/company/user-consent-policy/)
11. [Demander l'accord avec Flutter](https://developers.google.com/admob/flutter/eu-consent)
