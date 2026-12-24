# Publier un test sur Google Play : étapes et frais

**Brouillon du 24 décembre 2026. Aucun compte créé, rien de publié.** Les faits numérotés viennent des pages de Google. Ce qui est « supposé » est signalé.

## 1. L'essentiel

- **Frais :** 25 $ US, une seule fois, par carte bancaire non prépayée. Ils ne sont pas remboursés si les informations d'identité sont invalides [1]. Je n'ai pas trouvé d'autres frais pour tester une application gratuite.
- **Nom réel public :** pour un compte personnel, Google affiche le **nom légal, le pays et l'e-mail de développeur**. Si l'application rapporte de l'argent, l'adresse complète aussi [2]. C'est le point à décider avant de payer.
- **Délai minimal avant une vraie publication :** 14 jours consécutifs avec au moins 12 testeurs inscrits, pour un compte personnel créé après le 13 novembre 2023 [3]. S'y ajoutent les vérifications de Google, dont je n'ai pas trouvé la durée.

## 2. Ce que seul le porteur du projet peut faire

| Ordre | Action | Détail |
|---|---|---|
| 1 | Décider s'il accepte que son nom soit public | Sinon, voir la section 5 |
| 2 | Choisir l'e-mail public | Une adresse réservée au projet, pas l'adresse personnelle |
| 3 | Créer le compte et payer | 18 ans minimum, compte Google, accord de distribution, 25 $ [1] |
| 4 | Prouver son identité | Google peut demander une pièce d'identité et une carte à son nom légal [1] |
| 5 | Vérifier un téléphone | Application Play Console, téléphone physique non rooté, Android 10 ou plus récent ; moins d'une minute [4] |
| 6 | Choisir le nom et l'identifiant de l'application | L'identifiant est **définitif** [5]. Aujourd'hui : `io.github.wezord.swipe_photos` |
| 7 | Créer et sauvegarder la clé | `securite/signature.md`. Ne jamais envoyer ni la clé ni le mot de passe |
| 8 | Publier la politique de confidentialité | Page web publique, pas un PDF [6] |
| 9 | Relire et envoyer les déclarations | C'est lui qui s'engage envers Google |
| 10 | Inviter les testeurs et lancer | Rien ne part sans lui |

## 3. Ce que l'équipe peut préparer

- L'application au format **Android App Bundle**, exigé pour une nouvelle application [7], visant Android 16 (API 36), obligatoire depuis le 31 août 2026 [8].
- Le contrôle de sécurité de la version distribuée.
- Les réponses : `declarations-google-play.md`.
- Le texte de la politique : `politique-confidentialite.md`, aussi affiché dans l'application.
- La fiche, l'icône et des captures avec des photos de démonstration.
- Le message et le questionnaire : `beta-testeurs.md`.

## 4. Les étapes

**A. Test interne, d'abord.** Jusqu'à 100 personnes invitées par e-mail. Il peut commencer avant la fin de la configuration, et une nouvelle version arrive en quelques minutes [9]. Le formulaire de sécurité des données n'est pas exigé à ce stade [10]. Avec 3 à 5 proches, vérifier l'installation, les suppressions et Google Photos.

**B. Test fermé, ensuite.** C'est lui qui compte pour les 14 jours.

1. Compléter les déclarations et la fiche.
2. Inviter par liste d'e-mails ou par groupe Google [9].
3. Envoyer la version et lancer. Le premier lien peut mettre plusieurs heures à fonctionner [9].
4. Garder au moins 12 inscrits **14 jours de suite**. Viser 20. Une personne qui part puis revient repart de zéro [3].
5. Recueillir les retours et noter les corrections.

**C. Demande de publication.** Google demande comment les testeurs ont été recrutés, ce qu'ils ont utilisé, leurs retours, ce qui a changé, le public visé et le nombre d'installations attendu [3].

**Mauvaise surprise possible :** la clé de signature. Par défaut, Google en crée une. Un testeur qui a déjà l'APK actuel devra le désinstaller, et perdra ses choix, si la signature change. Pour garder la même clé partout, il faut en remettre une copie à Google avant un test ouvert ou une publication [11]. **À décider avant d'inviter quelqu'un.** Avant de désinstaller, vérifier la corbeille : ses photos ne seront plus suivies par l'application.

## 5. Sans compte Play, ou sans nom public

| Solution | Pour | Contre |
|---|---|---|
| **Envoyer l'APK à 3 à 5 proches** | Immédiat, gratuit | Installation moins simple ; ne compte pas pour les 14 jours |
| **Compte Android « distribution limitée »** | Gratuit, sans pièce d'identité, 50 appareils au plus [12] | Hors Google Play ; ne compte pas pour les 14 jours |
| **Compte Play d'organisation** | Pas de test obligatoire de 14 jours d'après la page de Google, qui ne vise que les comptes personnels [3] | Demande une vraie structure ; conditions et informations affichées non vérifiées |

Google prévoit d'étendre à tous les pays, en 2027, la vérification des développeurs pour les installations hors de Play [13].

## 6. Recommandation

1. Contrôler l'APK de la version envoyée. La question ouverte de `declarations-google-play.md`, section 1, est à trancher avant un test fermé, pas avant l'envoi à des proches.
2. Créer la clé définitive, puis envoyer l'APK à 3 à 5 proches. Cela ne coûte rien et n'engage à rien.
3. Payer les 25 $ seulement si ce premier essai ne montre aucune photo perdue et si l'affichage du nom est accepté.

## Sources

Lues le 24 décembre 2026, parfois dans une copie enregistrée plus tôt en décembre. Vérifier de nouveau le jour de l'inscription.

1. [Créer un compte Play Console](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en)
2. [Informations demandées et affichées](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en-EN)
3. [Test exigé des nouveaux comptes personnels](https://support.google.com/googleplay/android-developer/answer/14151465)
4. [Vérification d'un appareil](https://support.google.com/googleplay/android-developer/answer/14316361?hl=en)
5. [Créer et configurer une application](https://support.google.com/googleplay/android-developer/answer/9859152)
6. [Politique de confidentialité](https://support.google.com/googleplay/android-developer/answer/10144311)
7. [Préparer une version](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en)
8. [Niveau d'API cible](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)
9. [Tests interne, fermé et ouvert](https://support.google.com/googleplay/android-developer/answer/9845334)
10. [Sécurité des données](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
11. [Signature d'application Play](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en)
12. [Vérification des développeurs, questions fréquentes](https://developer.android.com/developer-verification/guides/faq)
13. [Calendrier de la vérification](https://developer.android.com/blog/posts/android-developer-verification-rolling-out-to-all-developers-on-play-console-and-android-developer-console)
