# Critique v2 : versions révisées

24 décembre 2026. Porte sur la version 2 de l'ingénieur, du marketing et du design, maquette comprise. « Vérifié » : code exécuté, source lue ou maquette jouée. Rien n'a été testé sur un téléphone.

## 1. Verdict

**Aucun problème ne bloque le merge vers main, ni le début du prototype** (étapes 0 et 1 de l'ingénieur : essai technique, puis swipe).

| Rôle | Merge vers main | Prototype, étapes 0 et 1 | À régler avant les suggestions (étape 3) |
|---|---|---|---|
| Ingénieur | Oui | Oui | C1, C2, C3 |
| Marketing | Oui | Oui | C1, C2 |
| Design | Oui | Oui | C2, C4 |

Une condition pour l'étape 1 : pas de suppression réelle sur la galerie d'une vraie personne avant l'avertissement iCloud sur iPhone. L'architecture le prévoit, la maquette ne le montre pas encore.

Les six points bloquants de la v1 sont traités. La règle des doublons tient : j'ai rejoué ses 20 000 scénarios et testé les 512 états d'un groupe de trois photos, sans qu'une suggestion supprime la dernière copie.

## 2. À régler avant les suggestions

### C1. L'essai prévu ne peut presque pas réussir
L'ingénieur livre d'abord les **comptages**, mais ne donne les chances de succès que pour le modèle complet. **Vérifié** dans sa simulation, pour les comptages face aux règles seules :

| Calcul | Écart mesuré | Chance de conclure à 20 personnes | À 30 personnes |
|---|---|---|---|
| Méthode actuelle | +1,5 point | 11 % | 14 % |
| Classement part par part | +5,5 points | 69 % | 85 % |

Le gain simulé sur des photos nouvelles est de 5,5 points. La méthode actuelle le cache, car elle mélange dans un même classement les scores de cinq modèles différents.

Le marketing demande de son côté **au moins 10 points** d'écart. Avec un gain de 5 à 6 points, ce seuil serait manqué même si l'apprentissage fonctionne.

**Demande :** classer part par part, prévoir 30 personnes, et adopter un seul critère pour les deux documents. Je propose celui de l'ingénieur : une borne basse au-dessus de zéro. Ces chiffres viennent de données inventées ; ils servent à choisir la méthode, pas à prédire le résultat.

### C2. Les trois documents décrivent encore des suggestions différentes

| Sujet | Ingénieur | Marketing | Design | Ma recommandation |
|---|---|---|---|---|
| Première suggestion | 10 choix du même type | Non précisé | 8 choix, puis une question | 8 choix, puis la question |
| Lot de suggestions | Absent, « jamais plus de 3 d'affilée » | Gratuit pendant le tri | Dès 4 photos | Le garder, à la demande, hors de la règle des 3 |
| Choix validés en lot | Comptent, à trancher sur de vraies données | Non précisé | Ne comptent pas | Ne pas les compter au début |
| Ordre des photos | Un quart au moins au hasard | Les plus lourdes d'abord | Des plus récentes aux plus anciennes | Récentes par défaut, avec un quart au hasard |
| « Passer » | Absent de la base | Absent | Présent, ne compte pas | L'ajouter à la base |

L'ordre compte : sans photos tirées au hasard, on ne peut plus comparer les méthodes.

**Conséquence à connaître :** avec 20 % de captures dans la galerie, 10 choix sur ce type demandent environ 50 swipes. Pour des photos floues à 7 %, il en faut environ 140. L'apprentissage, notre différence, sera donc invisible pendant la première session de beaucoup de gens. Le seuil de 8 aide un peu.

### C3. Le poids des photos est peu fiable sur iPhone
Le but est de libérer de la place, donc ce chiffre est central. **Vérifié** dans le code de `photo_manager` 3.12.0 : sur iPhone, le poids et la présence de l'original sur le téléphone sont lus par des clés internes (`fileSize`, `locallyAvailable`), que je n'ai pas vues dans une documentation d'Apple. Un exemple de la bibliothèque avertit que le poids est **gonflé pour les captures d'écran PNG**. C'est justement le premier type que nous suggérons.

L'architecture affirme pourtant que « l'application sait si l'original est présent localement ».

**Demande :** à l'étape 0, comparer le poids annoncé et le poids réel sur 50 photos (captures, Live Photos, originaux iCloud). En attendant, écrire « environ ».

### C4. Une capture utile peut être proposée à la suppression
Dans la maquette, le lot contient un billet de train avec son QR code, parce que c'est une capture. Le type ne dit pas si la photo sert encore. C'est l'erreur qui ferait désinstaller l'application.

**Demande :** ne pas suggérer les captures récentes, par exemple de moins de 30 jours (seuil à tester), ni celles qui contiennent un QR code si la détection est simple.

## 3. Remarques par rôle

**Ingénieur**
- La part de 75 % n'est pas atteignable : avec 3 suggestions d'affilée au maximum, elle plafonne à environ 63 % (**vérifié** par calcul). Corriger le chiffre.
- Autorisation vidéo sur Android : la documentation de `photo_manager` demande bien les deux. Le marketing promet « aucun accès aux vidéos » en version 1. À trancher dès l'étape 0.
- Désaccord sur les photos déjà supprimées (M4) : l'argument est bon, je retire ma demande.
- Dans un groupe, la copie gardée peut être la moins bonne (version compressée d'une messagerie). Tenir compte de la définition et de la présence de l'original pour le conseil.

**Marketing**
- Désaccord sur l'offre (B4) : l'argument est bon. Laisser gratuits les lots et groupes rencontrés pendant le tri est plus cohérent que ma proposition.
- La différence proposée dépend du test de Flic et EASY, toujours pas fait. Le document le dit clairement.
- La publicité n'est « rentable » qu'en dessous de 0,14 € par installation : ce seuil dépend entièrement des 2 % d'acheteurs, qui restent une supposition.

**Design**
- B6 est corrigé : photos entières, croix dans le coin, agrandissement, rien de coché d'avance.
- La relecture finale garde un défaut : « Supprimer 20 photos » est actif sans défilement, alors que le lot, moins grave, l'exige. Appliquer la même règle aux deux.
- « Supprimer définitivement » ne montre pas les photos concernées. Leur nombre n'apparaît que dans la demande du téléphone. C'est la seule action irréversible : afficher la grille avant.
- « Vos photos ne sont envoyées nulle part » engage tout le projet. Un outil de mesure pendant la bêta rendrait cette phrase fausse ou à nuancer.

## 4. Décision qui reste au porteur du projet

Projet personnel ou source de revenu ? Avec un paiement unique, le marketing estime environ 140 € pour 1 000 installations. Cela n'empêche pas de commencer le prototype.

## Vérifications

`verifications/verif_essai_v2.py` recalcule le tableau de C1 à partir de `ingenieur/simulation/simulation_v2.py`. J'ai aussi relancé cette simulation : les résultats sont identiques à ceux de l'ingénieur. La maquette a été jouée de l'accueil à la suppression définitive dans Chrome (393 × 800), sans erreur.
