# Sûreté de l'application, première version

24 décembre 2026. Branche `ingenieur`, commit `fba6d6a`, chemins depuis `application/`. Question unique : une photo peut-elle partir sans que la personne l'ait voulu, ou une photo gardée être perdue ?

**Réponse : je n'ai trouvé aucun chemin qui supprime une photo sans la confirmation du téléphone.** Mais l'application peut perdre la trace de ce qu'elle a mis à la corbeille, et remettre dans la liste une photo que la personne a voulu garder.

« Rejoué » : reproduit avec la vraie logique de tri et une fausse galerie. « Lu » : déduit du code, pas essayé sur un téléphone.

## Défauts, par gravité

| | Défaut | Où | Preuve | Correction proposée |
|---|---|---|---|---|
| **1** | **Fermeture pendant une suppression : l'application oublie les photos parties.** Rien n'est enregistré avant la fin de tous les lots. Avec 501 photos, fermée pendant la deuxième demande : 500 photos dans la corbeille du téléphone, **0 dans celle de l'application**. Le délai de la corbeille court sans qu'elle le dise. | `lib/tri.dart:363-383` | Rejoué | Enregistrer l'intention avant chaque demande, le résultat après chaque lot, et comparer à la galerie au démarrage |
| **2** | **Une photo restaurée hors de l'application redevient « à supprimer ».** Suite du défaut 1 : l'ancien choix est conservé, puis repris dès que la photo réapparaît. La relecture reste une protection. | `lib/tri.dart:233-239` | Rejoué | Une photo passée par la corbeille puis revenue doit être à trier, ou gardée |
| **3** | **Une seule lecture ratée vide la corbeille de l'application pour toujours.** Une photo invérifiable est traitée comme absente, puis la liste raccourcie est enregistrée. La carte SD retirée ou un accès réduit pourraient suffire (non essayé). Les choix, eux, sont protégés par `_ailleurs`. | `lib/tri.dart:276-279` et `454-459` | Rejoué | Distinguer « absente » et « impossible à vérifier », et garder la seconde |
| **4** | **Un enregistrement raté est silencieux.** Mémoire pleine, cas courant chez nos utilisateurs : une photo repassée à « garder » en relecture redevient « à supprimer » au lancement suivant. | `lib/tri.dart:513-515` | Rejoué | Prévenir, réessayer, et bloquer la suppression tant que l'écriture échoue |
| **5** | **Une photo retouchée peut passer pour intacte.** L'empreinte contient l'identifiant, la date de prise de vue et la taille en pixels, pas la date de modification. Une retouche sur place, aux mêmes dimensions, échappe à la règle 3 du README. | `lib/galerie.dart:61-62`, `165-172` | Lu | Ajouter la date de modification au contrôle fait juste avant la suppression |
| **6** | **On peut supprimer sans avoir vu l'image.** « Tout vu » dépend du défilement seul : une image pas encore chargée ou en « Aperçu impossible » compte comme vue. Vaut aussi avant la suppression **définitive**. | `lib/case_photo.dart:91-97`, `lib/image_photo.dart:48-50`, `lib/ecrans/corbeille.dart:116-127` | Lu | Écarter du lot les photos dont l'aperçu n'a pas été affiché |
| **7** | **Deux appuis rapides marquent aussi la photo suivante.** Rattrapable par Annuler ou la relecture. | `lib/ecrans/tri.dart:240-250` | Lu ; vu aussi dans la maquette | Ignorer un appui dans le premier quart de seconde d'une nouvelle photo |

**À essayer au doigt :** écarter deux doigts sur la photo pour zoomer pourrait être pris pour un swipe (`lib/carte.dart:74-87`, le zoom n'existe qu'en plein écran).

## Ce qui tient

- **Swipe et annulation :** une carte périmée est refusée, et l'annulation s'efface après une suppression.
- **Relecture :** la liste est figée à l'ouverture. Une photo ajoutée ensuite ne part pas, une photo gardée non plus.
- **Suppression définitive :** seulement des photos déjà dans la corbeille, revérifiées, avec confirmation du système. La bibliothèque 3.12.0 passe bien par cette demande sur Android 11 et plus.
- **Suggestions :** elles ordonnent et étiquettent, sans marquer aucune photo. Celles tirées au hasard n'en portent pas.

## Des données peuvent-elles sortir du téléphone ?

**Non dans la version finale, d'après le manifeste :** l'accès à Internet est retiré, et je n'ai vu aucun outil de statistiques. Trois réserves :

- La version de **développement** garde l'accès à Internet (`android/app/src/debug/AndroidManifest.xml:6`). Ne donner aux testeurs que la version finale, et vérifier son manifeste fusionné.
- `allowBackup="false"` (`android/app/src/main/AndroidManifest.xml:17`) n'empêche pas forcément la copie vers un nouveau téléphone depuis Android 12. Il s'agit des choix, pas des photos. Des `dataExtractionRules` fermeraient ce cas.
- **Google Photos :** l'effet d'une mise à la corbeille sur une photo sauvegardée reste inconnu, comme le dit le README. À essayer **avant toute vraie galerie** : la photo pourrait aussi disparaître du compte en ligne.

## Avis

Corriger 1 à 4 avant de confier une vraie galerie à l'application. Les défauts 5 à 7 peuvent suivre, avant la bêta. Script : `verifications/surete_application.dart`.

## Vérification des corrections, version 0.1.1 (commit `9998ce3`)

**La branche peut être fusionnée dans `main` à ce commit**, sans conflit. **Mais pas encore de vraie galerie :** corriger N1 d'abord.

| Défaut | État | Preuve |
|---|---|---|
| 1. Fermeture pendant une suppression | Corrigé : 500 photos sur 500 retrouvées | Rejoué |
| 2. Photo restaurée ailleurs | Corrigé : plus dans la liste | Rejoué |
| 3. Lecture ratée | Corrigé : toujours suivie | Rejoué |
| 4. Enregistrement raté | **En partie** : signalé, et aucune demande de suppression. Reste N1 | Rejoué |
| 5. Photo retouchée | Corrigé : laissée de côté | Rejoué, règle de la galerie réelle lue |
| 6. Aperçu jamais affiché | Corrigé, corbeille comprise | Lu |
| 7. Deux appuis rapides | Corrigé, 250 ms | Lu |

**N1. Une photo gardée peut encore repasser « à supprimer », puis partir à la corbeille (rejoué).** Mémoire pleine, la personne repasse une photo à « garder ». L'application recharge ensuite ses choix depuis la mémoire, qui contient l'ancien. Cela arrive si une autre photo de la liste a changé (`lib/tri.dart`, `_charger` appelé à la fin de `supprimer`) ou avec « Choisir d'autres photos ». La place revenue, un nouvel appui sur « Supprimer » emporte la photo gardée. Cas rare, visible à l'écran, soumis à la confirmation du téléphone et récupérable.
**Correction :** dans `_charger`, si `memoireEnPanne` est vrai après `await _ecriture`, garder les choix en cours au lieu de relire l'ancienne version. Ajouter ce cas aux tests.

**Mineur, lu :** si l'on écarte deux doigts puis qu'un seul reste et glisse, le geste repart à un doigt et pourrait encore choisir (`lib/carte.dart`, `onScaleStart` remet `_deuxDoigts` à faux). À essayer sur un téléphone.

La sortie des choix vers un nouveau téléphone est exclue par `dataExtractionRules`. Je n'ai pas relancé les tests Flutter : mémoire de l'ordinateur trop juste pendant que l'émulateur tourne. Google Photos reste à essayer.
Script : `verifications/surete_application_v011.dart`.

## Relecture des différences, version 0.2.0

Lu : les différences de `77c8586` à `106b46c`, logique et écrans. Rejoué : la logique, avec une fausse galerie (`verifications/surete_application_v020.dart`). Pas essayé : un téléphone, les vraies demandes d'Android, la ressemblance sur de vraies photos.

**Avis : bon pour `main`. Aucun défaut assez grave pour déconseiller l'installation.** Aucun cas trouvé où une photo part sans choix, relecture et confirmation du téléphone.

Ce qui tient, rejoué :

- 260 groupes de trois, 520 photos à supprimer, donc deux demandes. Les photos gardées disparaissent pendant la première : la seconde retient 10 copies. Ensuite, « Supprimer définitivement » met de côté une copie de chacun des 250 autres groupes, même après une relance. Aucun groupe perdu.
- Même protection après « Tout oublier » et une relance.
- N1 est corrigé : mémoire pleine puis rechargement, la photo gardée le reste. Le cas des deux doigts l'est aussi (lu).

Restent quatre points, du plus au moins utile à corriger :

1. **« Supprimer les N » prend la place exacte de « Supprimer »** (lu). Quand un groupe suit une photo seule, le bouton rouge du bas à gauche passe d'une photo à douze au plus. La pause n'est que de 250 ms : en appuyant vite, on marque un groupe à peine vu. Aucune copie n'est alors protégée, car le choix compte comme volontaire. L'annulation et la relecture rattrapent l'erreur. Correction : ignorer ce bouton environ une seconde à l'arrivée d'un groupe, ou le déplacer.
2. **La protection dépend de l'ordre** (rejoué). Copie et photo gardée dans la même demande : une est retenue. Copie d'abord, photo gardée dans une demande suivante : les deux partent à la corbeille sans avertissement. Le choix est volontaire et réversible, mais la corbeille du téléphone se vide seule. Correction : le signaler dans la relecture.
3. **Après « Tout oublier », une dernière copie peut être suggérée** (rejoué). Il faut une copie effacée définitivement et l'autre pas encore triée. La règle du projet dit jamais. Correction : garder les moments des suppressions définitives, sans identifiant.
4. **Le texte de « Tout oublier » est inexact** (lu). Il promet que la liste ne change pas, mais les choix sur les photos hors de vue (accès partiel, carte SD retirée) sont effacés. Elles seront seulement à retrier.

Fusion : un seul conflit avec `main`, dans `.gitignore`, ajouté des deux côtés. Garder toutes les lignes des deux versions : celles d'`ingenieur` empêchent de publier la clé de signature.

### Vérification de la version 0.2.1

Différences de `106b46c` à `0519d45`, lues, puis cas rejoués avec les deux scripts (`surete_application_v020.dart` et `_v021.dart`). **Avis : bon pour `main`**, sans conflit. Aucun nouveau risque de suppression trouvé. Points 1 et 4 réglés (lus), 2 et 3 réglés sauf un cas chacun (rejoués) :

- **Point 2** : une copie est effacée définitivement, puis la photo gardée est mise à supprimer sans relancer l'application. L'avertissement de dernière copie n'apparaît pas ; il apparaît après une relance. `effacer` laisse la photo dans `_photos`, et `dernieresDeLeurGroupe` la croit encore là. Correction : l'en retirer.
- **Point 3** : « Oublier ces choix », pour un seul type, ne retient pas les moments. Si Android a vidé sa corbeille et que 60 jours ont passé, la dernière copie peut être suggérée. Correction : appeler `_retenirMoments` dans `oublier` comme dans `toutOublier`.

Dans les deux cas, il faut encore le choix de la personne, la relecture et la confirmation du téléphone.

## Relecture des différences, version 0.3.0 (vidéos)

Lu : les différences de `0519d45` à `d8734a0`. Rejoué avec une fausse galerie : les cas des versions 0.2.0 et 0.2.1, une rafale de 14 photos, 619 vidéos en deux demandes (`verifications/surete_application_v030.dart`). Pas essayé : un téléphone, de vraies vidéos, une sauvegarde Google Photos active.

**Avis : ne pas poster tel quel. Corriger d'abord le défaut 1, puis poster.** Il ne supprime rien à tort, mais il bloque l'application dans un usage courant, et il est nouveau dans cette version.

1. **Important : une rafale de plus de 12 photos peut bloquer l'application** (rejoué). Un groupe s'arrête à 12. On en garde une, on met les autres à la corbeille, on les supprime définitivement, puis on continue : le groupe suivant montre 10 photos déjà effacées. Tout choix sur ce groupe échoue ensuite : la liste devient illisible et plus rien ne s'enregistre jusqu'à la relance. Cause : `effacer` retire la photo de `_photos`, mais `_ordre` et `_aVoir` la proposent encore. Sans suppression définitive, le groupe montre aussi des photos déjà à la corbeille, sans blocage ; dans ce cas, déjà présent en 0.2.0, une copie reste bien dans la galerie. Correction : dans `_aVoir`, exclure ce qui est à la corbeille ou absent de `_photos`, avec un test sur 14 photos semblables.
2. **Mineur : le rappel « lecture impossible » se perd à la fermeture** (lu). Pas bloquant : une vidéo sans aperçu affiché ne part jamais, et une vidéo jamais ouverte n'a de toute façon pas de rappel. Mais l'écran de la corbeille ne le montre jamais, alors que la suppression y est définitive. Correction : l'y afficher et l'enregistrer.
3. **Mineur : l'écran d'ajout ne dit pas qu'Android peut ne rien demander** (lu). Il dit seulement que le téléphone « peut » demander son accord. Texte proposé : « Si vous avez déjà accepté toutes les photos, votre téléphone ne demandera rien : l'application verra vos vidéos dès que vous touchez Ajouter. »

Ce qui tient :

- Les deux cas de dernière copie sont corrigés (rejoué).
- Photos et vidéos ne se mélangent pas (lu) : type demandé à Android, liste, corbeille, clés de mémoire et demandes sont séparés.
- Chaque vidéo passe par la liste, la relecture avec aperçu affiché et la demande de suppression à Android (lu). Un refus laisse tout en place ; après accord, 619 vidéos sur 620 partent et la gardée reste (rejoué).
- Aucune vidéo n'est lue avant « Ajouter mes vidéos ». « Pas maintenant » est retenu et la proposition ne revient pas ; on peut encore les ajouter depuis « Vos photos » (lu).
- L'avertissement Google Photos s'affiche avant la demande, pour les photos puis pour les vidéos, tant qu'aucune suppression n'a abouti (lu).

Fusion avec `main` : aucun conflit.

### Vérification de la version 0.3.1

Différences de `d8734a0` à `36efeea`, lues ; tous les cas précédents et trois nouveaux rejoués (`verifications/surete_application_v031.dart`). **Avis : à poster.** Les trois points sont réglés, sans nouveau défaut trouvé. Aucun conflit avec `main`.

- **Rafale de 14** (rejoué) : le second groupe ne montre que les 2 photos restantes, avec ou sans suppression définitive. Les choix s'enregistrent.
- **Photo reprise de la corbeille** (rejoué) : elle revient parmi les gardées, y compris après une relance, et compte de nouveau comme copie restante.
- **Dernière copie** (rejoué) : la protection tient dans tous les cas, avec 520 photos en deux demandes.
- **Choix sans photo ignoré** (lu) : aucune perte cachée trouvée. Partout où une photo sort de `_photos`, son choix est retiré aussi et elle est suivie dans la corbeille. Les photos hors de vue gardent leur choix à part.
- **Lecture ratée au démarrage** (rejoué) : les photos concernées restent suivies comme à la corbeille, les autres choix sont intacts, et tout se remet en place à l'ouverture suivante.
- **« Lecture impossible »** (rejoué) : le rappel survit à la fermeture et s'efface après une lecture réussie. Il est affiché aussi avant la suppression définitive (lu).

Reste à essayer sur un vrai téléphone : vraies vidéos, et suppression avec Google Photos actif, en commençant par une seule photo sans importance.

### Vérification de la version 0.3.2

Différences de `36efeea` à `a66798d`, lues ; les cas précédents rejoués, avec les mêmes résultats, et trois nouveaux (`verifications/surete_application_v032.dart`). Le code Android est seulement lu, pas exécuté. **Avis : à poster.** Aucun nouveau risque de suppression, aucun conflit avec `main`.

- **Code Android** (lu) : deux lectures, aucune écriture. Les réglages utilisés existent depuis Android 11, la version minimale. Une erreur, une table vide ou trois secondes sans réponse donnent un résultat vide : les poids sont alors lus fichier par fichier, et le texte dit « en général au bout de 30 jours ». En accès partiel, Android ne rend que les lignes autorisées ; il suffit qu'une date manque pour revenir à cette phrase.
- **Vidéos rangées après coup** (rejoué, poids rendus après 2,5 s) : la vidéo à l'écran et celle du dessous ne changent pas, seule la suite est rangée. Un choix visant une autre vidéo que celle à l'écran est refusé. Les 16 vidéos sont vues une fois, la passée revient en dernier.
- **Place libérée** (rejoué) : rien n'est compté à la corbeille ; 700 la première fois, puis 1 000 au total, gardé même sans accès aux vidéos. L'écran ajoute photos et vidéos (lu).
- **Textes** (lu) : « Reprendre » et « Laisser dans la corbeille » disent ce que fait l'application. « Écarté » aussi, à une nuance près, ci-dessous.

Trois points mineurs, non bloquants :

1. « Écartées : N » ne compte pas les captures écartées dans un groupe de semblables, alors que la phrase au-dessus dit qu'écarter, c'est mettre dans la liste. Ajouter « hors photos semblables ».
2. Une vidéo prête pendant que l'application est quittée est notée comme lue sans avoir été jouée : le rappel « lecture impossible » s'efface. Ne le noter qu'au démarrage réel de la lecture.
3. Si le téléphone ne donne pas les poids et que des fichiers ne répondent pas, la suppression les attend 15 secondes par groupe de 16. Rien n'est perdu, mais l'attente peut être longue.

## Avant Google Play : version 0.3.3 et fiche

Relu : l'application de `a66798d` à `b6c8667`, `marketing/fiche-store.md` et les huit images de `design/google-play/pret/`. Pas essayé : un téléphone, la compilation, l'envoi.

**Avis : l'application est prête pour un test interne. La fiche doit être corrigée avant toute publication ouverte au public**, et de préférence avant d'être saisie : points 1 à 3.

### Application

Les trois points mineurs sont réglés, sans nouveau risque de suppression. Les cas des versions précédentes donnent les mêmes résultats. Cas nouveau rejoué (`verifications/surete_application_v033.dart`) : 599 vidéos dont le poids n'arrive jamais partent en 4 secondes, en deux demandes, et la vidéo gardée reste. La lecture n'est notée qu'à son démarrage (lu). Le fichier pour Google Play refuse d'être produit sans clé de publication ou avec la clé de test (lu).

### Fiche : à corriger

1. **Trompeur : la fiche promet un apprentissage général.** L'application n'apprend que sur les captures d'écran, et ne suggère que celles de plus de 30 jours, sans code. Une personne qui trie ses paysages ne verra jamais de suggestion. « Les suggestions arrivent après quelques dizaines de photos triées, le temps de vous connaître » est donc faux pour elle. Proposition pour ce passage : « Pour l'instant, elle apprend sur vos captures d'écran. Si vous en écartez presque toujours, elle vous demande si elle peut vous signaler les suivantes. Chaque suggestion dit pourquoi elle est là. » Description courte : « Triez vos photos d'un geste. L'appli apprend quelles captures vous écartez. » Titre de la capture 1 : garder « Elle apprend de vos choix » est acceptable, car l'écran parle bien de captures d'écran.
2. **Imprécis : « Les photos presque identiques s'affichent ensemble ».** Seulement si elles ont été prises à deux minutes d'écart au plus ; un doublon reçu plus tard n'est pas regroupé. Proposition : « Les photos presque identiques prises à la suite s'affichent ensemble. »
3. **Nom différent** : la fiche dit « Photolège », le téléphone affichera « Swipe Photo ». Choisir le même nom partout.
4. **Mineur** : « Vos favoris ne sont jamais proposés à la suppression » peut faire croire qu'ils ne passent pas dans le tri. Proposition : « L'application ne suggère jamais de supprimer un favori. »
5. **Mineur** : pour rendre la place, l'application ne vide que ce qu'elle a mis elle-même à la corbeille. Proposition : « L'application peut supprimer définitivement, tout de suite, ce qu'elle a mis à la corbeille. »

### Fiche : ce qui est exact

Geste, « Passer », annulation, mois par mois, vidéos les plus lourdes d'abord et lisibles avant de choisir, aucune suggestion sur les vidéos, relecture avec la place occupée, corbeille, traitement sur le téléphone, ni compte ni publicité, avertissement Google Photos.

### Images

Les six captures montrent de vrais écrans de l'application, avec des photos d'exemple et des titres justes. Les auteurs des photos visibles sont tous cités. Un écart : la capture 4 date de la 0.3.2 et n'a pas la phrase ajoutée depuis sur les photos semblables. La refaire avant la publication.

### Fiche corrigée (`f291c37`)

Relu : la fiche, les captures 1 et 4, et les changements de l'application depuis `b6c8667`, qui ne portent que sur le nom. **Avis : la fiche décrit fidèlement l'application.** Les cinq points et la capture 4 sont réglés.

- **Apprentissage** : la limite aux captures d'écran est dite dès le premier paragraphe, puis en détail, et dans les titres des captures 1 et 4. Les conditions citées sont celles du code : accord, plus de 30 jours, pas de code QR ni de code-barres. « Les autres photos se trient sans suggestion » lève le doute.
- **Nom** : « Photolège » sur la fiche comme sous l'icône.

Dans les textes, il reste deux détails, non bloquants : la description courte dit « captures » sans « d'écran » (proposition, 69 caractères : « Triez vos photos d'un geste. L'appli apprend de vos captures d'écran. ») ; `design/google-play/LISEZMOI.md` dit encore que la fiche garde les anciens titres, ce qui n'est plus vrai.

Avant une publication ouverte à tous, il reste, hors de la fiche :

1. Essayer l'application sur de vrais téléphones, avec de vraies vidéos et Google Photos actif.
2. Vérifier les marques proches de « Photolège » : la recherche n'a pas pu être faite.
3. Compléter et publier la politique de confidentialité : nom, développeur, contact et date y sont encore vides.
4. Envoyer les déclarations à Google, dont l'accès à toutes les photos et vidéos, qui peut être refusé, et trancher la question des mesures du lecteur vidéo.
5. Faire le test fermé demandé aux comptes personnels récents : 12 testeurs pendant 14 jours.

## Version 0.3.6 : français et anglais

Commit relu : `20a38b7`. **Avis : fusion approuvée, rien ne bloque.**

Lu : les deux fichiers de textes, comparés l'un à l'autre. Suppression, corbeille,
restauration, derniers exemplaires, Google Photos et confidentialité ont le même sens
dans les deux langues. L'état du tri, la mémoire et l'apprentissage n'ont pas changé.
Pas de conflit avec `main`.

Essayé en anglais sur le téléphone simulé (Android 16, photos d'exemple) :

| Geste | Résultat |
|---|---|
| Supprimer 5 photos, accepter | galerie de 617 à 612, texte exact : encore récupérables |
| « Restore » sur une photo | elle revient, galerie à 613 |
| Suppression définitive, refuser | rien ne change, l'écran le dit |
| Suppression définitive, accepter | 5 fichiers effacés, galerie toujours à 613 |
| Passer de l'anglais au français et retour | immédiat |

À améliorer, sans bloquer :

1. « Correct », à côté de « Suggestion: delete », peut se lire « c'est exact ».
   Le bouton ouvre seulement les habitudes. Écrire « Change ».
2. « Android erases them by itself » : plutôt « on its own ».
   « Deletion to check » : plutôt « Check this deletion ».
3. En français, pour une seule photo : « 1 photo pas encore affichées : elles ne seront
   pas supprimées ». L'anglais est juste.
4. Dans les deux langues, « Elles iront » et « They will go » même pour une seule photo.

Pas vérifié : les vidéos en anglais, les avertissements Google Photos et derniers
exemplaires en anglais à l'écran (textes lus seulement), un vrai téléphone.
Les tests automatiques n'ont pas été relancés ici.

## Version 0.3.7 : swipe élargi et photos semblables

Commit relu : `95622ab`. **Avis : fusion approuvée. Corriger 1 et 2 avant de donner
cette version à des testeurs.** Rien n'est effacé sans relecture ni accord d'Android :
ces défauts ajoutent des photos à la liste, « Annuler » les en retire.

Relancés ici : 178 tests réussis, analyse sans remarque, pas de conflit avec `main`.
Mes essais sont dans `verifications/surete_application_v037.dart`.

À corriger avant les testeurs :

1. **Sauver une photo en condamne d'autres.** Groupe de 4, vue d'ensemble : glisser la
   photo 1 à gauche affiche « Garder 3, supprimer 1 ». La glisser à droite pour se
   raviser affiche « Garder 1, supprimer 3 », au même endroit. Un appui met dans la liste
   trois photos jamais choisies. Pareil si l'on garde une photo seule, puis que l'on
   touche « Voir les 4 ensemble ». L'écran annonce pourtant « à droite : garder ».
   Correction : après un swipe, une photo sans choix reste gardée ; ne réserver
   « supprimer les autres » qu'à un bouton qui le dit.
2. **Pincer pour agrandir peut trier.** Deux doigts posés sur deux photos voisines puis
   écartés : celle de gauche est à supprimer, celle de droite gardée. Un groupe de deux
   est aussitôt validé. La règle « deux doigts ne choisissent jamais » ne vaut que
   dans une même case. Correction : compter les doigts pour toute la grille.

Moins pressé :

3. Phrase fausse quand la plus nette est trop sombre et qu'une autre, presque aussi
   nette, est conseillée : « l'autre est la plus nette ou trop sombre », « les autres sont
   la plus nettes ». Ne pas citer « la plus nette » parmi les défauts.
4. Deux images de netteté nulle (toutes unies) : la première est dite « la plus nette ».
   Exiger un écart réel.
5. On ne peut plus passer un groupe : « Passer » y a disparu, et `separer` ne sert plus.
6. Un geste que le téléphone interrompt compte comme un choix, s'il est assez long.
   Ancien, mais la zone touche maintenant le bord, où Android a son geste « retour ».
7. La politique publiée (`marketing/politique-confidentialite.md` et sa version anglaise)
   ne parle pas de la netteté ni de la luminosité ; celle de l'application, si.
8. Écran de 320 x 568 avec texte doublé : la vue d'ensemble déborde de 10 pixels.

L'avis lui-même est prudent : il donne sa raison, ne coche rien, et dit quand rien ne
départage. Il ne regarde ni les visages ni les yeux fermés : « la meilleure » peut donc
être une photo où quelqu'un cligne des yeux. À dire dans le tutoriel.

Les quatre retouches de texte demandées pour la 0.3.6 sont faites.

Pas vérifié : l'application à l'écran, le téléphone simulé étant pris par un autre essai.
Le swipe sur toute la vignette, bouton compris, est vérifié par les tests seulement.
Le point 6 n'a pas été reproduit avec le vrai geste « retour ».

## Version 0.3.8 : corrections de la 0.3.7

Commit relu : `9c484a1`, corrections seulement. **Avis : fusion approuvée, et essai sur
un vrai téléphone possible.** Les deux défauts à corriger le sont ; mes essais de la
0.3.7 rejoués (`verifications/surete_application_v038.dart`) :

| Point de la 0.3.7 | Constat |
|---|---|
| 1. Se raviser | « Garder 3, supprimer 1 », puis « Garder les 4 » ; liste vide |
| 1. Garder une photo seule, puis voir ensemble | « Garder les 4 » |
| 2. Pincer sur deux photos voisines | rien n'est choisi ; un seul doigt choisit encore ensuite |
| 3 et 4. Phrases de l'avis | justes ; deux images unies « se valent » |
| 5. Passer un groupe | il part à la fin, « Annuler » le ramène entier |
| 6. Geste interrompu par le téléphone | ne choisit plus rien |
| 8. Petit écran, texte doublé | ne déborde plus |

Le bouton « Garder » de la grille propose toujours « Garder 1, supprimer 3 », en le
disant. C'est voulu : dès qu'un swipe a lieu, les photos sans choix sont gardées.

Relancés ici : 184 tests réussis, analyse sans remarque, pas de conflit avec `main`.
À savoir : passer un groupe oublie les choix commencés dedans, sans rien supprimer.
Reste ouvert : le point 7, politique publiée, avant toute mise en ligne.

Pas vérifié : l'écran, le pincement avec de vrais doigts, et le fichier APK. Le passer
par `securite/verifier_apk.sh` avant de le donner.

## Version 0.3.9 : nouveau style et apprentissage par l'image

Commit relu : `19f1242`. **Avis : fusion approuvée. Essai sur le téléphone du porteur du
projet possible, en le prévenant du point 1.** Aucun défaut trouvé ne supprime une photo.

Garde-fous de l'IA, lus dans le code et testés :

| Garde-fou | Constat |
|---|---|
| Accord avant les suggestions | respecté ; après un « non », les images ne sont plus analysées |
| Favori, code, image illisible | jamais suggérés |
| Visage vu | jamais suggéré ; un visage petit est manqué une fois sur quatre (mesure de l'ingénieur), l'écran le dit |
| Dernière copie | 75 paires de photos jumelles au goût de la personne : aucune proposée |
| Rien de coché d'avance | vrai dans « Celles-ci aussi ? », puis relecture et accord d'Android |
| Raison affichée | vraie : elle compte les 8 photos triées les plus proches |

À corriger :

1. **Arrêt brutal, à écarter sur un vrai téléphone.** L'APK livré (arm64), sur le
   téléphone simulé qui traduit ce code, se ferme 4 fois sur 4, en moins de 40 secondes,
   au chargement des modèles (`libLiteRt.so`, lecture des processeurs). La cause probable
   est la traduction : la liste des processeurs y est incohérente. Mais ce code n'a jamais
   tourné sur un vrai processeur ARM, et un tel arrêt échappe aux `try` de Dart. Comme
   l'analyse part toute seule, l'application se fermerait à chaque ouverture.
   Correction : noter « essai en cours » avant de charger les modèles, l'effacer après la
   première photo ; si la note est là à l'ouverture, ne plus analyser les images.
2. **Consigne trompeuse dans la grille** : « Touchez celles à garder, ou glissez-les »
   laisse croire que glisser garde, alors qu'à gauche on écarte. Dire les deux sens.
3. **Lenteur dans une grande galerie** : 10 000 photos, 965 choix, 2 148 suggestions,
   chaque mise à jour de « Celles-ci aussi ? » prend 0,7 s sur ce PC, à chaque appui et
   toutes les 20 photos. Garder les avis déjà calculés tant que les goûts ne changent pas.
4. « Ce qui compte » ne dit pas que les choix faits dans « Celles-ci aussi ? » ne
   comptent pas non plus.

Relancés ici : 207 tests réussis, analyse sans remarque, mes essais des versions 0.3.7 et
0.3.8 sans régression, pas de conflit avec `main`. Mes essais sont dans
`verifications/surete_application_v039.dart`. La grille et ses nouveaux signes, dessinés
par un test en clair et en sombre, sont lisibles.

APK : pas d'accès à Internet, non débogable, bibliothèques alignées sur 16 Ko. Signé
avec la **clé de test**, la même que la 0.3.6 : bon pour une mise à jour d'essai, pas pour
Google Play. Passer ensuite à la version signée demandera de désinstaller.

Pas vérifié : les suggestions à l'écran avec les vrais modèles (à cause du point 1),
l'icône à thème, et la justesse sur de vrais goûts. L'ingénieur l'estime à trois
suggestions justes sur quatre au mieux, sur des goûts inventés.

## Version 0.3.11 : ranger, tutoriel et protection de l'IA

Commit relu : `a4bafbb`. **Avis : fusion dans `main` approuvée. Test fermé : pas encore**,
deux points le bloquent. Aucune photo perdue ni abîmée dans mes essais.

Bloque le test fermé :

1. **Un gros rangement fige l'application.** 500 photos déplacées d'un coup sur le
   téléphone simulé : écran figé environ 15 s. Avec 374 photos, Android affiche
   « Photolège ne répond pas », avec « Fermer l'application ». La bibliothèque déplace les
   fichiers un par un sur le fil de l'écran, environ 40 par seconde. 126 photos passent
   en 4 s, sans alerte. Correction : garder une seule demande d'accord, mais déplacer hors
   du fil de l'écran (code Kotlin de l'application), avec un compteur. À défaut, limiter à
   100 photos par demande.
2. **Les politiques de confidentialité à publier sont en retard** sur l'application, en
   français et en anglais : rien sur « Ranger » (fichiers déplacés, noms de dossiers et
   choix retenus), ni sur les conseils déjà montrés.

Avant d'inviter des testeurs, hors du code : un essai sur un vrai téléphone, où l'IA n'a
toujours pas tourné, et une version signée par le porteur du projet. L'APK livré porte la
clé de test.

Essais sur le téléphone simulé :

| Essai | Résultat |
|---|---|
| 500 photos vers un dossier | toutes arrivées ; dates, noms et dimensions inchangés |
| « Fermer l'application » après le gel | à la réouverture, l'état est juste |
| Tout ramener par l'application | galerie identique au départ, 609 photos |
| Photo du dossier WhatsApp | Android demande l'accord, puis refuse ; la photo reste en place et dans la liste ; un dossier vide est créé |
| APK livré (arm64), IA qui s'arrête | fermé aux ouvertures 1 et 3, puis ouvertures 4, 5 et 6 normales, sans IA : la protection marche |

Moins pressé :

3. Si une relecture échoue après un déplacement, l'application dit « Aucune photo n'a été
   déplacée » alors que certaines l'ont été (lu dans `rangement.dart`, non reproduit).
   Relire la galerie dans tous les cas.
4. Fermer soi-même l'application pendant le premier chargement de l'IA compte comme un
   arrêt. Deux fois sans réussite entre-temps, et l'IA s'éteint pour de bon : prévoir un
   bouton « Réessayer » dans « Vos habitudes ».
5. Supposé, à vérifier : Google Photos ne sauvegarde pas d'office les dossiers autres que
   l'appareil photo. Une photo sortie de « Camera » pourrait ne plus être sauvegardée.
   Le dire dans l'écran « Ranger » si c'est confirmé.

Vérifié aussi : 232 tests réussis, analyse sans remarque, mes essais des versions 0.3.7 à
0.3.9 sans régression. « Celles-ci aussi ? » ne ralentit plus (20 ms au lieu de 690 pour
10 000 photos). Le conseil de la suggestion paraît une seule fois, au bon moment
(`verifications/surete_application_v0311.dart`). Textes anglais : même sens que les
français, naturels ; seul « What the app owes to others » sonne traduit, écrire
« Third-party software and models ». APK : pas d'accès à Internet, non débogable.

Pas vérifié : carte SD, vrai téléphone, conseils du tutoriel à l'écran.

## Version 0.3.12 : fusion et test fermé approuvés

Contrôle des différences `a4bafbb..767da63`, le 26 décembre 2026, sur l'émulateur (version x86_64). Les deux points qui bloquaient la 0.3.11 sont réglés.

| Essai | Résultat |
|---|---|
| Tests du projet et analyse du code | 235 réussis, aucun défaut signalé |
| Mes contrôles de sûreté (`verifications/surete_application_v0312.dart`) | tous réussis |
| Déplacer 500 photos de deux dossiers vers un seul | environ 15 secondes de déplacement, compteur visible, aucune alerte d'Android |
| Fermer l'application de force pendant un déplacement de 374 photos | arrêt à 154 photos déplacées, 220 restées dans leur dossier, chaque photo présente une seule fois |
| Rouvrir puis reprendre | l'application propose exactement les 220 restantes, et les déplace |
| Galerie après les retours | 608 photos dans leur dossier de départ, mêmes noms, dates et poids |
| Politique de confidentialité, français et anglais | les parties qui décrivent l'application sont identiques à l'écran « Confidentialité », rangement et conseils compris |

Au départ, l'index d'Android comptait 609 lignes : l'une d'elles, `Screenshot_T097.jpg` dans `Gros`, ne correspondait à aucun fichier (dossier vide). Android l'a retirée pendant l'essai. La vraie photo est toujours là.

**Défaut mineur, sans blocage.** Après la fermeture forcée, les 154 photos déjà déplacées gardent leur note « à déplacer ». Elles ne sont plus proposées tant qu'elles restent dans le dossier. Si la personne les en sort plus tard, l'application proposera de les y remettre, toujours avec confirmation. Il suffit d'oublier, à l'ouverture, les notes des photos déjà arrivées.

**Pas essayé :** un vrai téléphone, l'APK arm64 (contrôlé, pas lancé), le bouton « Réessayer » à l'écran (seulement lu dans le code) et la fermeture par Android de l'écran pendant sa fenêtre de confirmation.

**À faire avant d'envoyer aux testeurs :** l'essai sur un vrai téléphone, la version signée par le porteur du projet (l'APK livré porte la clé de test), et les champs entre crochets de la politique : nom, date, contact, délai.
