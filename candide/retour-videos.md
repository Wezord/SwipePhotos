# Retour candide sur la version avec vidéos

*24 décembre 2026. Essais simulés : trois IA ont joué une personne qui découvre l'application. Ce ne sont pas de vrais utilisateurs : ces retours sont à vérifier avec de vraies personnes.*

**Méthode.** Fiche de store lue d'abord, puis maquette Android de `main` (`9b6d6c0`) essayée par captures d'écran, sans lire le code. Une seule exception, une fois les essais finis : une recherche de mots dans la maquette pour le point 1. J'ai revu moi-même les écrans des cinq points. L'application 0.3.1 n'a pas été essayée.

- **E**, 70 ans, peu à l'aise, peur de perdre ses souvenirs.
- **F**, 30 ans, pressée, téléphone plein, beaucoup de vidéos.
- **G**, 45 ans, méfiante, utilise la sauvegarde Google Photos.

## Ce qu'elles ont compris

| | E | F | G |
|---|---|---|---|
| Ajouter les vidéos | Oui, « une liste à part » | Oui, « exactement mon besoin » | Oui ; son refus est respecté |
| Avertissement Google Photos | Pas vu | Pas vu | Pas vu, et il lui a manqué |
| Liste en attente | Oui | Oui | Oui |
| Corbeille | Oui, mais ne sait ni où elle est, ni combien de temps | Oui | Oui, délai trop vague |
| Suppression définitive | Oui, seule elle s'arrêterait là | Oui, grâce au texte en gras | Oui, mais doute pour sa sauvegarde |

## Les cinq problèmes, par ordre d'importance

1. **Rien ne prévient que la copie Google Photos peut aussi partir.** La fiche de store le dit, mais la version Android de la maquette n'en parle nulle part. G aurait abandonné devant « Supprimer définitivement ».
   *Correction : avant l'étape 1, ajouter « Si Google Photos sauvegarde votre galerie, la copie en ligne peut aussi être supprimée ». Vérifier que l'application 0.3.1 l'affiche.*
2. **« Garder » ne garde pas toujours.** À la relecture, le bouton sauve la photo. À l'étape 2, le même bouton la laisse dans une corbeille qui « se vide seule après un délai fixé par le téléphone ». E et G la croiraient sauvée. C'est la plus grande crainte de E.
   *Correction : à l'étape 2, écrire « Laisser dans la corbeille » sur ce bouton, et indiquer le délai s'il est connu.*
3. **Les vidéos arrivent tard pour un téléphone plein.** F a trié une photo de 3 Mo, puis a dû chercher : « Ajouter mes vidéos » est tout en bas de « Vos photos », texte coupé. Elle aurait pu abandonner là. Ensuite, quatre vidéos lui ont rendu environ 3 Go.
   *Correction : remonter cette ligne juste sous « Continuer le tri ». Les photos peuvent rester en premier.*
4. **« Vous en avez supprimé 3 sur 3 » fait peur.** La phrase apparaît pendant le tri, quand rien n'est encore supprimé. E et G ont sursauté.
   *Correction : « Vous en avez écarté 3 sur 3 ».*
5. **La place libérée est difficile à suivre.** Après une vidéo de 82 Mo, F lit encore « Environ 3 Go libérés ». Puis « Vos photos » affiche « 0 Mo Libérés » en haut et « 3 Go libérés » en bas, à la ligne des vidéos.
   *Correction : dire « 82 Mo libérés cette fois, environ 3 Go en tout », et n'afficher qu'un total, photos et vidéos ensemble.*

## Ce qui marche, à garder

- Les vidéos les plus lourdes d'abord, avec leur poids : F a libéré de la place en 22 gestes.
- « Pas encore supprimées », les deux étapes numérotées et l'accord demandé par le téléphone.
- La relecture en images : F y a sauvé une vidéo d'anniversaire écartée trop vite.

## Mon avis sur la fiche

Je l'installerais plus volontiers qu'avant : les vidéos sont là, et la limite entre gratuit et payant est claire. Une phrase manque toujours pour un téléphone plein : les vidéos n'arrivent qu'en cinquième partie, alors que c'est elles que je cherche.

## Non vérifié

La lecture d'une vidéo, la corbeille d'un vrai téléphone, le choix d'une partie des photos (la maquette les prend toutes) et les vraies demandes d'Android.
