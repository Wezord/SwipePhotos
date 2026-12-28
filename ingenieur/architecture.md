# Architecture de l'application : proposition de l'ingénieur

24 décembre 2026. **Version 3**, corrigée après la deuxième critique.

**Choix du porteur du projet :** l'application sert à libérer de la place sur le téléphone. La première version traite les photos ; l'utilisateur pourra ajouter ses vidéos ensuite.

## 1. Recommandation

- **Technologie :** Flutter, un seul code pour Android et iPhone.
- **Suppression :** un swipe à gauche met la photo de côté dans l'application. La suppression se fait par lot, après relecture, avec une confirmation du système.
- **Place :** l'application distingue toujours « mis à la corbeille » et « place rendue », et guide l'utilisateur jusqu'au bout.
- **Apprentissage :** sur le téléphone, d'abord par comptage des choix par type de photo. La ressemblance visuelle n'est ajoutée que si elle fait mieux sur de vraies photos.
- **Doublons :** traités en groupe. L'application ne suggère jamais la dernière copie.
- **Serveur :** aucun. Ni compte, ni envoi de photo.
- **Versions minimales :** Android 11 et iOS 16. Android 11 est la première version où une application peut utiliser la corbeille du système. Les versions plus anciennes représentent environ 11,7 % des appareils Android, selon l'estimation du critique.

## 2. Ce que les systèmes imposent

| Sujet | iPhone | Android 11 et plus |
|---|---|---|
| Suppression | Une alerte système à chaque appel, qui peut couvrir tout un lot [1] | Une confirmation par demande, qui peut couvrir tout un lot [2] |
| Éviter l'alerte | Aucun moyen documenté trouvé | Accès spécial « gestion des médias » (Android 12+), activé dans les réglages [2] |
| Récupération | « Supprimés récemment » pendant 30 jours [3] | Corbeille du système, durée fixée par le système [2] |
| Portée | Avec Photos iCloud, la photo disparaît de **tous** les appareils du compte [3] | À vérifier avec la sauvegarde Google Photos |
| Accès partiel | Possible | Possible depuis Android 14 |

L'application doit rester utilisable avec un accès partiel [4][5]. Après un refus, elle propose « Ouvrir les réglages ».

### Quand la place est réellement rendue

| | iPhone | Android |
|---|---|---|
| Après la suppression normale | Pas tout de suite : la photo attend dans « Supprimés récemment » | Pas tout de suite : la photo attend dans la corbeille |
| Pour rendre la place maintenant | L'utilisateur vide lui-même l'album dans l'app Photos [3]. Je n'ai trouvé aucune fonction permettant de le faire à sa place. | L'application peut demander une suppression définitive [2]. **Irréversible.** |
| Sinon | Suppression définitive après 30 jours | Suppression définitive après le délai du système |

Ce que fait l'application :

1. **Corbeille par défaut**, sur les deux systèmes.
2. **Un écran « Récupérer la place »** après chaque lot. Sur iPhone, il explique comment vider l'album. Sur Android, il propose « Supprimer définitivement », jamais présélectionné.
3. **Deux compteurs séparés :** « 1,2 Go à la corbeille » et, sur Android seulement, « 1,2 Go rendus » après une suppression définitive confirmée. Sur iPhone, l'application ne peut pas savoir si l'album a été vidé et ne l'affirme pas.
4. **Prudence avec iCloud.** Si le stockage est optimisé, l'original n'est peut-être plus sur le téléphone. L'application ne compte que les originaux signalés comme présents, si cette information se révèle fiable (voir ci-dessous). Elle prévient avant la première suppression que la photo disparaîtra de tous les appareils.

5. **« Environ » devant chaque poids** tant qu'il n'est pas vérifié. Sur iPhone, `photo_manager` lit le poids et la présence de l'original par des clés internes d'iOS (`fileSize`, `locallyAvailable`), que je n'ai pas trouvées documentées par Apple. Un exemple de la bibliothèque avertit que le poids des captures PNG est gonflé. L'étape 0 mesure l'écart. S'il est trop grand, l'application affiche un nombre de photos sur iPhone, pas un poids.

**Condition de sûreté :** aucune suppression réelle sur la galerie d'une vraie personne avant que l'avertissement iCloud existe sur iPhone.

### Règles des stores

- **Google Play, accès à toute la galerie.** Il est réservé aux applications dont c'est la fonction centrale. L'exemple donné est la galerie qui gère toutes les photos de l'utilisateur [4]. Les nettoyeurs ne sont pas cités. Notre cas me paraît défendable, mais il faudra le justifier dans la Play Console. C'est un risque de refus.
- **Google Play, version cible.** Android 16 (API 36) est obligatoire depuis le 31 août 2026 [6].
- **Google Play, compte personnel récent.** Il faut un test fermé avec 12 testeurs pendant 14 jours consécutifs avant la publication [7]. À prévoir dans le calendrier.
- **App Store, applications trop semblables.** La règle 4.3(b), durcie en juin 2026, refuse les applications impossibles à distinguer de l'existant [5][8]. Les nettoyeurs n'y sont pas nommés : le risque dépend du jugement d'Apple. L'apprentissage seul ne suffit pas comme différence, car Flic et EASY l'annoncent déjà. Elle reste à définir avec le marketing.
- **App Store, outils.** Compilation avec Xcode 26 ou plus récent, donc un Mac ou un service de compilation sur Mac [9].
- **Vie privée.** Google ne considère pas comme « collectées » les données traitées uniquement sur l'appareil [10]. Ajouter un outil de statistiques ou de publicité changerait cette déclaration.

### Brevets : point à faire vérifier avant une sortie aux États-Unis

Match Group (Tinder) détient une famille de brevets américains sur une pile d'images à accepter ou rejeter par swipe, où les choix déterminent les images suivantes (US 9547369, 9720570, 12346534, et une demande encore en cours) [11][12]. C'est proche de notre geste. Gen Digital (Avast) a un brevet américain plus proche encore de nos suggestions : recommander des photos à supprimer selon leur qualité et l'historique de l'utilisateur (US 11449542) [13]. Sa revendication 1 vise les 5 % de photos les moins bonnes, ce qui la limite peut-être. Je ne suis pas juriste et je n'ai pas lu toutes les revendications, ni cherché d'équivalents européens. Cela ne bloque pas un prototype.

## 3. Choix de la technologie

| Option | Pour | Contre |
|---|---|---|
| **Flutter (retenu)** | `photo_manager` gère déjà suppression, corbeille Android, accès partiel, iCloud et miniatures [14]. Google publie `mediapipe_vision`, qui calcule la même empreinte d'image sur les deux systèmes [15]. | `mediapipe_vision` est en version 0.7 : son interface change encore. |
| React Native / Expo | Bonne bibliothèque galerie, interface récente [16]. | La doc ne dit pas si Android utilise la corbeille ou une suppression définitive. Analyse d'image à assembler soi-même. |
| Kotlin Multiplatform | Interface partagée stable sur iPhone depuis 2025 [17]. | Je n'ai pas cherché d'équivalent à `photo_manager` ; à défaut, la couche galerie serait à écrire deux fois. |
| Deux applications natives | Accès direct à toutes les API. | Deux codes à écrire et à maintenir, apprentissage compris. |

J'ai lu le code de `photo_manager` 3.12.0. Deux défauts à contourner :

- Sur iPhone, un refus de l'utilisateur et une erreur donnent la même réponse, une liste vide. Il faut vérifier après coup quelles photos existent encore.
- Un bug d'iOS empêche parfois l'alerte de suppression d'apparaître et la réponse d'arriver, notamment avec certaines photos RAW de 48 Mpx. Apple le connaît, sans correctif annoncé [18]. Il faut un délai maximal, puis isoler la photo en cause.

## 4. Structure de l'application

```
Interface      swipe, groupes, relecture, récupérer la place, ce que j'ai appris, réglages
Domaine        session, composition du paquet, groupes, mise de côté, annulation
Apprentissage  signaux, comptages, modèle personnel, mesure de fiabilité
Données        base locale SQLite (drift), accès galerie, analyse d'image
```

Chaque accès externe passe par une interface à nous. `mediapipe_vision` peut ainsi être remplacé ; une solution de repli (`flutter_litert`, même modèle) sera testée dès l'étape 0.

| Table | Contenu |
|---|---|
| `media` | identifiant système, **type (photo ou vidéo), durée**, date, poids, original présent ou non, signaux |
| `groupe` | photos semblables, photo conseillée à garder |
| `decision` | média, choix, date, source (hasard, règles, apprentissage), spontané ou validé en lot. Le choix peut être « garder », « supprimer » ou « passer » |
| `corbeille` | média, état : de côté, à la corbeille, supprimé définitivement, échec |
| `comptage` | par type de média et catégorie : gardés, supprimés |

- Une photo gardée ne revient pas, sauf demande de l'utilisateur.
- Après chaque lot, la base est comparée à la galerie réelle.
- La relecture est proposée en fin de session. Au retour, l'application rappelle ce qui reste de côté.

**Analyse en arrière-plan.** Sur des miniatures, par petits lots, les photos récentes d'abord. Le swipe est utilisable tout de suite. Aucun original iCloud n'est téléchargé pour l'analyse.

### Accueillir les vidéos plus tard

La base, la corbeille, la relecture et les comptages acceptent les deux types dès le départ. L'ajout des vidéos demande alors :

- un lecteur dans la carte de swipe ;
- un premier tri par poids, sans apprentissage : les plus lourdes d'abord ;
- des comptages séparés, car les habitudes sur les photos ne valent pas pour les vidéos ;
- une étape « Ajouter mes vidéos », proposée après une première session réussie.

**Fait en 0.3.0 :** second tri à part, les plus lourdes d'abord, sans suggestion.

**Réglé sur Android :** les photos se lisent avec leur seule autorisation. Une fois les photos accordées, Android 16 accorde aussi les vidéos sans rien afficher : c'est l'écran « Trier aussi vos vidéos ? » qui recueille l'accord.

## 5. Suggestions et apprentissage

### Signaux

Seul le flou est mesuré (voir ci-dessous). Un signal n'entre dans les suggestions qu'après mesure à l'étape 2.

| Signal | Méthode prévue | Coût | Limite connue |
|---|---|---|---|
| Capture d'écran | iPhone : marqueur du système. Android : nom du dossier | Presque nul | Dossiers différents selon les marques |
| Doublon, rafale | Empreinte proche et prises à peu de temps d'écart | Une analyse par photo | Seuils à régler |
| Flou | Contraste des détails sur la miniature | Faible | **Mesuré : pas assez fiable pour suggérer.** Sert seulement à conseiller la plus nette d'un groupe |
| Visage | Deux détecteurs `BlazeFace`, de près et de loin, avec `flutter_litert` | Une analyse par photo | **Mesuré**, voir plus bas : un petit visage peut échapper |
| Favori | Donnée du système | Nul | |
| Poids | Taille donnée par la bibliothèque galerie | À mesurer | Peu fiable sur iPhone, surtout pour les captures. Photo Live : vérifier que la partie vidéo est comptée |
| QR code | Lecture de code sur la miniature, si l'essai la montre simple et fiable | À mesurer | Sert seulement à **ne pas** suggérer |
| Document, reçu | **Pas de méthode fiable à ce stade** | | Retiré des règles de départ |

Le détecteur dit seulement s'il y a un visage. Il ne reconnaît personne.

### Photos floues : mesure et décision

`simulation/mesure_flou.py` compare six mesures sur 490 paires floue et nette de la même scène (RealBlur-J) et 2 500 photos ordinaires (COCO).

| Si 1 % des photos ordinaires sont signalées | Photos floues reconnues |
|---|---|
| Contraste des détails (mesure actuelle de l'application) | 59 %, et 13 % des nettes signalées à tort |
| Mesure « reflou » (Crété) | 55 %, aucune nette signalée |
| Six mesures combinées, testées sur d'autres scènes | 65 %, aucune nette signalée |

- **Décision : le flou ne devient pas un type suggéré.** J'ai regardé les 36 photos ordinaires jugées les plus floues par « reflou » et par la combinaison : ce sont surtout des photos réussies à arrière-plan flou, des portraits, des enfants, des animaux et des plats. Les erreurs tomberaient sur les photos auxquelles on tient.
- **Dans un groupe de photos semblables, la mesure actuelle convient.** Avec la marge de l'application (1,2 fois plus de détails), elle conseille la nette dans 98,6 % des paires et jamais la floue.
- **Limites :** RealBlur montre surtout du flou de bougé, de nuit. COCO contient aussi quelques vraies photos floues, donc une partie des « erreurs » n'en sont pas. À reprendre avec un modèle qui reconnaît le sujet, si l'essai de la ressemblance visuelle en apporte un.

### Photos semblables : comparer les détails, pas seulement les masses

Retour du 26 décembre sur un vrai téléphone : des paysages de montagne différents étaient réunis comme « semblables ». Jusqu'à la version 0.3.12, la règle ne comparait que la répartition du clair et du sombre, en 16 x 16 cases. Avec le ciel en haut et le sol en bas, deux vues différentes suffisaient.

Depuis la 0.3.13, les images sont superposées sans leurs grandes masses claires et sombres, puis découpées en 64 carreaux. Plus de 55 % des carreaux détaillés doivent se retrouver au même endroit, dans les deux sens. Un ciel uni ou un horizon droit ne compte pas.

Mesure avec le code de l'application (`simulation/paires_semblables.py`, puis `mesure_semblables.dart`), réglages choisis sur une moitié des photos, résultats sur l'autre :

| Paires de l'autre moitié | Réunies, 0.3.12 | Réunies, 0.3.13 |
|---|---|---|
| **À ne pas réunir** : deux vues d'un même paysage, un tiers en commun ou moins (544) | 93 | 1 |
| Deux photos de montagne (496) | 8 | 0 |
| Deux photos de mer, de neige, de champ ou de lac (11 656) | 144 | 0 |
| Deux photos au hasard (8 000) | 33 | 0 |
| **À réunir** : rafales réelles, RealBlur (1 063) | 95 % | 98 % |
| Les mêmes, dont une photo floue (1 063) | 92 % | 96 % |
| Paysages repris à main levée, simulés (136) | 96 % | 91 % |
| Autres photos à main levée, simulées (106) | 97 % | 98 % |
| Sujet qui se déplace, simulé (242) | 64 % | 57 % |

- **Le résumé d'image de l'IA ne suffit pas.** Ajouté à l'ancienne règle, même avec un seuil sévère (0,8), il laisse encore 8 % des vues différentes d'un même paysage réunies, au lieu de 15 % (deux moitiés ensemble). Il reconnaît le sujet, pas l'endroit. Il n'est donc pas utilisé ici.
- **L'ancienne règle, plus large, sert encore à protéger :** une photo qui a peut-être une jumelle n'est pas suggérée seule.
- **Limites :** les vues différentes d'un même lieu sont les deux côtés d'une même photo de COCO, pas deux vraies prises de vue. Les rafales réelles sont des scènes de nuit en ville. Des personnes qui bougent beaucoup donnent plus de groupes manqués. À confirmer sur la vraie galerie.

### Doublons : une copie reste toujours

« Doublon » n'augmente plus le score d'une photo. Le groupe devient l'unité affichée.

1. Une photo n'entre dans un groupe que si elle ressemble à **toutes** les autres. Cela évite d'enchaîner des photos de plus en plus différentes.
2. L'application conseille une photo à garder, sans rien cocher. Elle écarte du conseil les copies compressées : définition plus faible, ou original absent du téléphone.
3. Une copie n'est suggérée que si une autre reste dans la galerie, hors de la corbeille interne.
4. La règle est revérifiée sur la galerie réelle juste avant la suppression, car une copie a pu être effacée ailleurs.
5. « Supprimer les 3 » reste possible, mais seulement par un geste explicite.

La règle et son test sont dans `simulation/groupes_doublons.py`. Sur 20 000 scénarios tirés au hasard, aucun groupe n'est vidé par une suggestion. Ce test devra passer dans le code de l'application.

### Fonctionnement

1. **Au départ, aucune suggestion** hormis les groupes. Une question facultative au premier lancement (« Gardez-vous vos captures d'écran ? ») règle le point de départ.
2. **Comptage par type.** Après 8 choix spontanés sur un type de photo, si la tendance est nette, l'application pose une question : « Vous supprimez souvent vos captures d'écran. Vous en proposer ? » Les suggestions ne commencent qu'après un oui.
3. **Ce qui ne compte pas :** « passer », et au début les choix validés en lot. Ils sont enregistrés à part, pour décider plus tard sur de vraies données.
4. **Jamais suggérés seuls :** les visages, les favoris, les captures de moins de 30 jours (seuil à tester) et les photos avec un QR code. Un billet de train est aussi une capture d'écran.
5. **Ordre du paquet :** des plus récentes aux plus anciennes. Sur 8 photos, 2 sont toujours tirées au hasard et 5 au plus sont des suggestions, jamais plus de 3 d'affilée. La part de suggestions va donc de 0 à environ 63 %, selon leur acceptation.
6. **Lot de suggestions :** ouvert seulement à la demande de l'utilisateur, donc hors de la règle des 3. Rien n'est coché d'avance.
7. **Le poids ne sert qu'à classer** des suggestions déjà probables, et sur iPhone seulement si l'étape 0 le juge fiable. Une photo lourde n'est pas une photo à supprimer.
8. **La raison affichée vient des comptages :** « Vous supprimez 9 captures d'écran sur 10 ». L'écran « ce que j'ai appris » permet de corriger ou de couper chaque type.

**Délai à connaître.** Si 20 % de la galerie sont des captures, 8 choix sur ce type demandent environ 40 swipes. Pour des photos floues à 7 %, il en faut environ 115. Beaucoup de gens ne verront donc pas l'apprentissage dès leur première session. Montrer la progression (« 5 captures sur 8 ») aide à le rendre visible.

L'application ne supprime jamais une photo que l'utilisateur n'a pas validée.

### Ce que montre la nouvelle simulation

Données **inventées**, sans valeur de prédiction. J'ai retiré les doublons du score, exclu les visages, varié les goûts et testé trois qualités d'empreinte. Précision des 10 % de photos les mieux classées après 400 swipes, goûts variés :

| Qualité de l'empreinte | Règles seules | Comptages | Avec ressemblance visuelle |
|---|---|---|---|
| Très bonne (réglage de ma version 1) | 70 % | 77 % | 80 % |
| Moyenne | 70 % | 77 % | 78 % |
| Faible | 70 % | 77 % | 76 % |

- **Ma première simulation était trop favorable**, comme l'a montré le critique.
- Les comptages apportent déjà l'essentiel du gain pour des goûts variés. Avec une empreinte faible, la ressemblance fait même un peu moins bien. D'où l'ordre retenu.
- Pour un utilisateur très différent de la moyenne, la ressemblance peut compter davantage : 76 % contre 55 % avec une très bonne empreinte, 59 % contre 55 % avec une faible.

### Une vraie empreinte, des goûts inventés

`simulation/mesure_ressemblance.py` remplace l'empreinte inventée par celle de MobileNetV3 Small, sur 5 000 vraies photos (COCO). Les goûts restent **inventés** : ils dépendent du sujet de la photo, avec 20 % de captures. « Sujets reconnus » compte les choix par sujet (repas, animal…), reconnu à partir de l'empreinte dans 75 % des cas. 300 personnes simulées, 300 photos chacune :

| Précision des photos les mieux classées | Comptages | Ressemblance | Sujets reconnus | Classement parfait |
|---|---|---|---|---|
| Toutes les photos | 74 % | 76 % | 77 % | 80 % |
| Sans les captures | 39 % | 50 % | 56 % | 68 % |

- **Décision d'alors : ne pas ajouter la ressemblance** (revue le 26 décembre, voir ci-dessous). Elle ne gagne qu'environ 1,6 point sur les comptages, et 30 personnes n'auraient que 35 % de chances de le prouver. Avec des goûts plus précis ou plus capricieux, le gain tombe à 1 point ou moins.
- **Sans les captures, le gain est net mais ne suffit pas :** environ une suggestion sur deux serait fausse.
- **Pour l'essai en bêta :** regarder aussi les photos hors captures à part, sinon les captures cachent l'effet. Essayer d'abord les sujets reconnus : ils font mieux ici quand les goûts sont larges, et s'expliquent (« vous supprimez souvent vos photos de repas »).

### La ressemblance, ajoutée à la demande du porteur du projet

Le 26 décembre 2026, le porteur du projet a demandé l'IA complète, sans attendre l'essai avec 30 personnes. **La preuve sur de vrais goûts manque donc toujours.** Pour en limiter le risque, l'application se contrôle elle-même :

1. Chaque photo est résumée en 64 nombres par MobileNetV3 Small. Une régression logistique apprend des 1 000 derniers choix, tous les 10 choix.
2. Avant chaque choix, elle note ce qu'elle prévoyait. Elle ne demande à suggérer que si, sur les 40 dernières photos au-dessus d'un seuil (10 au moins), 70 % ont été écartées, marge d'erreur comprise. Si cela cesse d'être vrai, elle se met en pause.
3. Il faut aussi que 5 des 8 photos triées les plus ressemblantes aient été écartées. C'est la raison affichée.
4. Visages, favoris, codes et photos semblables à une autre sont exclus. Les captures gardent leur comptage.

`simulation/mesure_gouts.dart` fait tourner le code de l'application sur 2 493 vraies photos (COCO), avec des goûts **inventés** : 120 personnes, 800 choix chacune, environ 38 % de photos écartées.

| Goûts inventés | Suggestions justes | Personnes qui en reçoivent | Suggérées pour 100 photos, à la fin |
|---|---|---|---|
| Nets, par grand sujet | 74 % | 59 % | 3,9 |
| Nets, par sujet précis | 71 % | 34 % | 1,5 |
| Capricieux | 63 % | 28 % | 0,7 |
| Au hasard | aucune tendance à trouver | 2 % | 0 |

- **Une suggestion sur trois ou quatre serait fausse**, contre environ six sur dix en proposant au hasard. Les premières viennent vers 290 choix (médiane des personnes qui en reçoivent).
- COCO contient peu de tickets, de photos de poche ou de papiers : le vrai résultat peut être meilleur ou moins bon.
- **Visages**, sur COCO : vus dans 99 % des cas de près, 96 % à moyenne distance, 73 % s'ils sont petits, 30 % de très loin. En échange, 19 % des photos sans personne passent pour des portraits et ne sont pas suggérées ; des animaux en font partie.

### Comment prouver que l'apprentissage sert

L'ancien critère, « mieux que le hasard », est abandonné : des règles fixes le remplissent.

1. **D'abord un essai hors application.** Chaque personne trie 300 de ses photos tirées au hasard. Règles, comptages et ressemblance sont comparés sur ces mêmes photos. Les photos sont divisées en cinq parts ; chaque modèle apprend sur quatre et classe la cinquième. **Chaque part est classée séparément**, puis on fait la moyenne. Les photos à égalité comptent pour leur moyenne, sans tirage au sort.
2. **Ensuite un essai en aveugle dans la bêta**, comme le demande le critique : hasard, règles et apprentissage mélangés sans le dire.
3. **Relecture à froid** d'un échantillon des photos écartées. Si l'utilisateur valide par habitude 30 % des suggestions qu'il aurait dû refuser, le taux d'acceptation affiche 87 % pour 81 % de vraies bonnes suggestions.

**Critère unique, pour tous les documents :** l'écart avec les **règles seules** doit être positif, avec une borne basse à 95 % au-dessus de zéro. La ressemblance visuelle doit battre les **comptages** de la même façon. Un seuil de 10 points serait manqué même si l'apprentissage fonctionne, puisque le gain simulé est d'environ 5 points.

**Il faut 30 personnes.** Chance de conclure pour les comptages, livrés en premier :

| Calcul | 10 personnes | 20 | 30 | 40 |
|---|---|---|---|---|
| Part par part | 28 % | 51 % | 68 % | 80 % |
| **Part par part, égalités en moyenne (retenu)** | 32 % | 64 % | **81 %** | 91 % |

Le critique a trouvé l'erreur de ma version 2, qui mélangeait les scores de cinq modèles et ne donnait que 14 % à 30 personnes. Il obtient 85 % avec 240 personnes simulées ; j'en ai simulé 3 000, d'où des chiffres un peu plus bas sans la moyenne des égalités.

Pour la ressemblance visuelle face aux comptages, 30 personnes donnent 91 % de chances de conclure avec une très bonne empreinte, 38 % avec une moyenne et presque aucune avec une faible. Sans preuve, elle n'est pas ajoutée.

Ces chiffres viennent de données inventées. Ils servent à choisir la méthode, pas à prédire le résultat.

## 6. Étapes

| Étape | Contenu | Terminée quand |
|---|---|---|
| 0. Essai technique | Suppression de 1, 50 et 500 photos, refus, iCloud, Google Photos, place rendue, autorisations Android, solution de repli. **Poids annoncé et poids réel comparés sur 50 photos par iPhone** : captures, Photos Live, originaux restés dans iCloud | Tout est constaté sur un iPhone et un Android |
| 1. Swipe | Photos, mise de côté, relecture, annulation, récupérer la place | Une session complète sans perte de photo |
| 2. Mesure | Signaux et empreinte sur de vraies photos triées | Taux d'erreur connus, méthode choisie |
| 3. Suggestions | Groupes, comptages, « ce que j'ai appris » | Test des doublons réussi, critère ci-dessus atteint |
| 4. Publication | Déclarations, bêta, fiches | Acceptée par les deux stores |
| 5. Vidéos | Ajout proposé à l'utilisateur, tri par poids | Même niveau de sûreté que les photos |

Je n'ai pas pu confirmer la taille maximale d'un lot sur Android ; prévoir de découper.

## 7. Réponses au critique

### Deuxième critique

| Point | Réponse |
|---|---|
| C1 Essai | Accepté. Classement part par part, 30 personnes, un seul critère. J'ajoute le calcul des égalités. |
| C2 Suggestions | Toutes les recommandations du tableau sont reprises. |
| C3 Poids | Accepté. Mesure à l'étape 0, « environ » en attendant. |
| C4 Captures utiles | Accepté : 30 jours, et QR code si la détection est simple. |
| Plafond de 75 % | Corrigé : environ 63 %. |

### Première critique

| Point | Réponse |
|---|---|
| B1 Doublons | Accepté. Groupes, règle de la dernière copie, test automatique. |
| B2 Critères | Accepté. Nouveau critère et essai plus grand. J'ajoute un essai hors application. |
| B3 Différence | Accepté. L'apprentissage n'est plus présenté comme suffisant pour Apple. |
| B4 Offre gratuite | Côté technique, je recommande des suggestions gratuites et sans quota. **L'offre reste à trancher par le porteur du projet.** Un achat dans l'application et sa restauration ne seront ajoutés que si une offre payante est retenue. |
| B5 Place | Tranché par le porteur du projet : photos d'abord, vidéos ensuite. Le moment où la place est rendue est traité en section 2. |
| M1 Simulation | Accepté et refait. |
| M2 Signaux | Méthodes et coûts ajoutés ; taux à mesurer à l'étape 2. |
| M3 Visages | Accepté. |
| M4 Raisons | Accepté pour les comptages. **En désaccord** sur l'affichage de photos déjà supprimées : il faudrait en garder une copie, contre la volonté de l'utilisateur. |
| M11 Validations en lot | **Partiellement en désaccord.** Donner 0,3 au lieu de 1 aux suggestions acceptées n'a rien changé dans ma simulation (81 % dans les deux cas). Je n'ai pas simulé les lots présélectionnés. La base distingue les deux cas pour trancher sur de vraies données. En attendant, les lots ne comptent pas (C2). |

**Limite à accepter.** Les vidéos arrivent après, alors qu'elles pèsent en général plus que les photos. La version 1 libérera donc moins de place que ne l'attend quelqu'un dont le téléphone est plein. Il ne faut pas le promettre dans la fiche des stores.

## Sources

1. [Apple, modifier la photothèque](https://developer.apple.com/documentation/photokit/requesting-changes-to-the-photo-library.md)
2. [Android, accéder aux fichiers multimédias](https://developer.android.com/training/data-storage/shared/media?hl=zh-TW)
3. [Apple, supprimer des photos](https://support.apple.com/104967)
4. [Google Play, autorisations photo et vidéo](https://support.google.com/googleplay/android-developer/answer/16935362?hl=en) et [détails](https://support.google.com/googleplay/android-developer/answer/14115180)
5. [Apple, règles de l'App Store](https://developer.apple.com/app-store/review/guidelines/) (4.3, 5.1.1, 5.1.2)
6. [Google Play, niveau d'API cible](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)
7. [Google Play, tests des nouveaux comptes personnels](https://support.google.com/googleplay/android-developer/answer/14151465)
8. [MacRumors, durcissement de la règle 4.3(b)](https://macrumors.com/2026/06/09/app-store-guidelines-low-quality-apps/)
9. [Apple, exigences à venir](https://www.developer.apple.com/news/upcoming-requirements/)
10. [Google Play, sécurité des données](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
11. [RPX, US 9547369](https://insight.rpxcorp.com/patent/US9547369B1)
12. [IP Author, demande 19/069,937 de Match Group](https://insights.ipauthor.com/19069937.html)
13. [Google Patents, US 11449542](https://patents.google.com/patent/US11449542)
14. [photo_manager](https://pub.dev/packages/photo_manager)
15. [mediapipe_vision](https://pub.dev/packages/mediapipe_vision) et [versions minimales](https://github.com/google/flutter-mediapipe/blob/main/doc/mediapipe_core.md)
16. [Expo MediaLibrary](https://docs.expo.dev/versions/v59.0.0/sdk/media-library.md)
17. [JetBrains, Compose Multiplatform sur iOS](https://blog.jetbrains.com/kotlin/2025/05/compose-multiplatform-1-8-0-released-compose-multiplatform-for-ios-is-stable-and-production-ready/)
18. [Forum Apple, suppression bloquée](https://developer.apple.com/forums/thread/806349)
