# Gagner de l'argent avec l'application

**Note de décision du 24 décembre 2026.** Rien n'est changé dans l'application, la fiche ou la politique. La première version de test reste sans publicité.

## Décision du porteur du projet, 24 décembre 2026

**La publicité est retenue**, dans une version à part, avec une seule annonce sur l'écran de fin. La première version de test reste sans publicité. Étapes du compte : `ouvrir-compte-admob.md`. La recommandation ci-dessous date d'avant ce choix.

## 1. Recommandation avant la décision

1. **Tester d'abord, sans publicité ni achat.** Sans utilisateurs, aucun modèle ne rapporte.
2. **Ensuite, un achat unique d'environ 4,99 €** pour des fonctions en plus. Le tri de base reste gratuit. Cela peut rapporter autant qu'une publicité plein écran, sans envoyer de données à une régie. Le prix est à tester : Sponge, un concurrent, demande 3,49 $ sur Android.
3. **Garder la publicité en dernier recours**, si l'application trouve un large public qui n'achète pas. Une seule annonce, sur l'écran de fin.

Dans tous les cas, compter sur **un petit complément, pas un salaire**. Oust, une application française proche, affiche « 50+ » installations sur Google Play (`inspirations.md`, section 9).

## 2. Ce que cela peut rapporter

Estimations avant cotisations et impôts, **pour la durée de vie des installations, pas par mois**. Dollars et euros sont comptés à égalité.

| Modèle | 1 000 installations | 10 000 installations | Hypothèses |
|---|---|---|---|
| Publicité discrète, une annonce par séance | 1 à 8 € | 10 à 75 € | 3 séances par personne ; 0,41 à 2,50 $ pour 1 000 affichages |
| Publicité plein écran à chaque séance | 18 à 60 € | 180 à 600 € | 3 à 10 séances ; 5,94 $ pour 1 000 affichages |
| **Achat unique à 4,99 €** | **18 à 70 €** | **180 à 700 €** | 0,5 à 2 % d'acheteurs ; environ 3,53 € par vente après TVA et commission |
| Soutien facultatif à 2,99 € | 2 à 11 € | 20 à 110 € | 0,1 à 0,5 % de personnes ; environ 2,12 € par don |

**Fiabilité : faible.** Le nombre de séances et les parts d'acheteurs ou de donateurs sont mes suppositions. Les prix de publicité viennent de sites de calcul, pas de Google : 0,41 $ (bannière) et 5,94 $ (plein écran) sur Android en France, surtout pour des jeux, en 2024 [1] ; 2,50 $ pour une annonce intégrée, présenté par son auteur comme une simple hypothèse [2]. Un refus du consentement peut encore les baisser.

**Pourquoi la publicité rapporte peu ici :** on trie sa galerie, puis on revient rarement. La publicité paie les applications ouvertes tous les jours.

**À savoir :** AdMob, la régie de Google, ne verse l'argent qu'à partir de 70 € [3]. Google Play prend 10 % sur les achats des petits éditeurs en Europe, plus des frais de paiement de 5 % là où ils s'appliquent [4]. Le calcul compte 15 %.

## 3. Effet sur les utilisateurs

| Modèle | Effet |
|---|---|
| Publicité | Des avis la jugent « almost unbearable » chez Swipewipe ; Picnic perd des étoiles après son ajout (`etude-marketing.md`, section 4). Nous perdons « pas de publicité » et « aucune donnée collectée » |
| Achat unique | Bien accepté s'il ajoute quelque chose. Mal vécu s'il reprend ce qui était gratuit |
| Soutien | Aucun rejet attendu (supposé), mais presque rien à espérer |

## 4. Ce que la publicité obligerait à changer

| Sujet | Aujourd'hui | Avec AdMob |
|---|---|---|
| Autorisations | Pas d'Internet | Internet obligatoire, et en général l'identifiant publicitaire. Nos contrôles automatiques sont à revoir |
| Sécurité des données | « Aucune collecte » | Déclarer adresse IP, position approximative, interactions, diagnostics et identifiants, collectés **et partagés** [5] |
| Consentement en Europe | Aucun | Une fenêtre de consentement ; un outil certifié par Google est exigé pour la publicité personnalisée [6]. Refuser doit être aussi simple qu'accepter [7] |
| Politique et écran « Confidentialité » | « N'envoie rien » | À réécrire : données, régie, durée, droits, retrait du consentement |
| Fiche | « Pas de publicité », « Tout reste sur votre téléphone » | À retirer ou à réécrire. Google Play affiche « Contient des annonces » |
| Déclaration Google Play | Publicité : non | Publicité : oui |

Même non personnalisée, la publicité utilise un identifiant pour limiter les répétitions, et demande un accord [8]. Un mode « limité » s'en passe, mais il envoie quand même des données et devrait rapporter moins (supposé).

Les photos elles-mêmes ne partiraient pas. Mais **« l'application n'a pas Internet » est une preuve ; « faites-nous confiance » n'en est pas une.**

**Un achat ou un soutien** garderait l'essentiel des promesses. À vérifier par l'ingénieur : la bibliothèque de paiement de Google peut ajouter des autorisations réseau et une déclaration. Le soutien passerait aussi par le paiement de Google, avec sa commission.

## 5. Si un jour il y a de la publicité

| Acceptable | À exclure |
|---|---|
| Écran de fin, une fois la suppression terminée, à distance des boutons | Écran de tri : on glisse sans arrêt, et une annonce ressemblerait à une photo |
| Page « Vos photos », tout en bas, signalée « Publicité » | Relecture, confirmation, corbeille et suppression définitive |
| | Groupes de photos semblables, écran « Confidentialité », avertissement Google Photos |
| | Plein écran à l'ouverture, à la fermeture ou entre deux photos |
| | « Regardez une publicité pour continuer à trier » |

Google déconseille déjà les bannières près des boutons et des images d'une galerie [9]. Il interdit le plein écran à l'ouverture, à la fermeture ou pendant une tâche [10]. Un clic accidentel peut aussi coûter le compte publicitaire (supposé).

Prévoir un achat unique qui retire la publicité.

## 6. Ce qu'un particulier doit déclarer en France

Information générale, pas un conseil fiscal. Je n'ai pas trouvé de page officielle qui parle précisément des applications avec publicité.

- **Déclarer l'activité.** Un revenu régulier est une activité professionnelle, même petite. Le plus simple est la micro-entreprise, gratuite à créer, possible en plus d'un emploi salarié [11]. Pour les créateurs de contenu, l'administration demande une déclaration dès le premier euro, au plus tard 15 jours après le début [12]. Je suppose la même règle ici.
- **Urssaf.** Déclarer les recettes chaque mois ou trimestre, **même à zéro** [11]. Cotisations affichées : 21,2 % pour un service commercial, 25,6 % pour une activité libérale [13].
- **Impôt.** Reporter les recettes sur le formulaire 2042-C-PRO. Une part est retirée d'office : 50 % (service commercial) ou 34 % (libéral) [14]. La catégorie exacte est à demander au service des impôts.
- **TVA.** Pas de TVA à facturer sous 37 500 € par an [15]. Mais vendre un service à une entreprise européenne, comme Google Ireland pour AdMob, demande un numéro de TVA [16].
- **Adresse publique.** Dès que l'application rapporte de l'argent, Google affiche l'adresse complète du développeur (`publier-test-google-play.md`). À partir du 1er mars 2027, un particulier considéré comme professionnel verra aussi son téléphone affiché [17]. **C'est le coût le plus sensible, avec la publicité comme avec un achat.**

À vérifier aussi : une clause d'exclusivité dans un contrat de travail, et l'effet sur d'éventuelles allocations.

## 7. Quand décider

Après le test fermé, avec la question 10 du questionnaire (« Que paieriez-vous, et pour quoi ? »).

| Constat | Suite |
|---|---|
| Plusieurs testeurs citent la même fonction à payer | Développer cet achat unique |
| Personne ne paierait, peu d'installations | Rester gratuit, chercher des utilisateurs |
| Personne ne paierait, plus de 10 000 installations et des retours fréquents | Rouvrir la question de la publicité |

## Sources

Lues le 24 décembre 2026, parfois dans une copie enregistrée plus tôt.

1. [Prix de la publicité en France, d'après Tenjin et CAS.AI](https://www.appadrevenue.com/france-ad-revenue-calculator)
2. [RevenueLab, hypothèses par format](https://www.revenuelab.fyi/blog/admob-ecpm-benchmarks-2026)
3. [AdMob, seuils de paiement](https://support.google.com/admob/answer/2772208?hl=en)
4. [Google Play, commissions réduites](https://support.google.com/googleplay/android-developer/answer/16954621?hl=en-en)
5. [AdMob, données à déclarer](https://developers.google.com/admob/android/privacy/play-data-disclosure)
6. [AdMob, consentement en Europe](https://support.google.com/admob/answer/13554116?hl=en)
7. [CNIL, applications mobiles](https://www.cnil.fr/fr/recommandations-applications-mobiles)
8. [AdMob, modes de diffusion](https://developers.google.com/admob/android/privacy/ad-serving-modes)
9. [AdMob, bannières déconseillées](https://support.google.com/admob/answer/6275345?hl=en)
10. [AdMob, plein écran interdit](https://support.google.com/admob/answer/6201362?hl=en)
11. [Urssaf, l'essentiel du statut](https://www.autoentrepreneur.urssaf.fr/portail/accueil/sinformer-sur-le-statut/lessentiel-du-statut.html)
12. [Ministère de l'Économie, démarches des créateurs](https://www.economie.gouv.fr/suis-je-influenceur-demarches)
13. [Service-Public, cotisations du micro-entrepreneur](https://entreprendre.service-public.gouv.fr/vosdroits/F36232?lang=en)
14. [Ministère de l'Économie, déclarer ses revenus](https://www.economie.gouv.fr/entreprises/gerer-sa-micro-entreprise/micro-entrepreneurs-comment-declarer-vos-revenus)
15. [Service-Public, franchise de TVA](https://entreprendre.service-public.gouv.fr/vosdroits/F21746?lang=en)
16. [Service-Public, numéro de TVA](https://entreprendre.service-public.gouv.fr/vosdroits/F23570?lang=en)
17. [Google Play, statut de professionnel](https://support.google.com/googleplay/android-developer/answer/17594752?hl=en)
