# Photolège : trier ses photos

*Ébauche pour la **version avec publicité, pas encore développée**. Ne pas l'utiliser pour la version de test sans publicité. Nom recommandé, marque à vérifier : voir `inspirations.md`, section 8.*

**Description courte :** Triez vos photos d'un geste. L'appli apprend de vos captures d'écran.

*Longueurs vérifiées le 26 décembre 2026 : titre 28 caractères sur 30, description courte 69 sur 80, description environ 3200 sur 4 000 ([limites de Google](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en)).*

---

## Description

Vous avez écarté 9 captures d'écran sur 10 ? L'application le remarque, vous le dit, et vous demande si elle peut vous signaler les suivantes. Pour l'instant, elle n'apprend que sur les captures d'écran.

Commencez par vos photos. Ajoutez ensuite vos vidéos, si vous le voulez : les plus lourdes passent en premier, pour libérer plus de place en quelques gestes.

**Triez d'un geste**
À gauche pour supprimer, à droite pour garder, « Passer » si vous hésitez. Avancez mois par mois et arrêtez-vous quand vous voulez. Un doute ? Touchez la photo pour l'agrandir, ou annulez votre dernier geste.

**Vos vidéos, quand vous le décidez**
Une vidéo pèse en général bien plus qu'une photo. L'application vous montre les plus lourdes d'abord, et vous pouvez les lire avant de choisir. Elles ont leur propre liste. Vous les jugez vous-même : l'application ne suggère aucune vidéo à supprimer.

**Elle apprend sur vos captures d'écran, et vous explique**
Si vous les écartez presque toujours, et si vous êtes d'accord, elle vous signale celles de plus de 30 jours, sauf si elles montrent un code QR ou un code-barres. Chaque suggestion dit pourquoi elle est là. Les autres photos se trient sans suggestion. Dans « Vos habitudes », vous voyez ce que l'application a retenu et vous le corrigez.

**Rien ne part sans vous**
Vous revoyez toutes les photos choisies, avec la place qu'elles occupent environ, avant de confirmer. Elles passent ensuite par la corbeille de votre téléphone, où vous pouvez encore les récupérer pendant un temps. L'application ne suggère jamais de supprimer un favori.

**Gardez la bonne parmi les photos semblables**
Les photos presque identiques prises à la suite arrivent l'une après l'autre. L'application vous donne son avis quand elle en a un, comme « la plus nette » ou « trop sombre ». Vous pouvez aussi les voir toutes ensemble. Rien n'est coché d'avance : vous choisissez.

**Vos photos ne sont pas envoyées**
L'analyse des photos se fait sur votre téléphone. Vos photos et vos vidéos ne sont transmises ni à nous, ni à la régie publicitaire. Pas de compte.

**Une publicité, à la fin seulement**
Une annonce s'affiche sur l'écran de fin. Jamais pendant le tri, la relecture ou la suppression. Pour l'afficher, l'application utilise Internet, et Google reçoit des données techniques, comme l'adresse IP. Votre accord est demandé avant toute publicité.

**Gratuit, grâce à cette publicité**
Le tri, les suggestions et la comparaison des photos semblables sont gratuits, sans limite quotidienne. Des options payantes pourront s'ajouter plus tard.

**Bon à savoir**
La place est récupérée quand la corbeille du téléphone est vidée. Avec votre accord, l'application peut supprimer définitivement, tout de suite, ce qu'elle a mis à la corbeille. Si Google Photos ou un autre service sauvegarde votre galerie, une suppression peut aussi retirer sa copie.

**Crédits**
Photos d'exemple (CC BY 2.0, modifiées) : Jackson West, nyuhuhuu, cloud2013, UpSticksNGo Crew, Osamu Uchida, Antífama, Daniel Filgueiras, Norbert Seeböck. Licence : creativecommons.org/licenses/by/2.0. Détails : github.com/Wezord/SwipePhotos/blob/main/design/maquette/CREDITS.md

## À confirmer avant d'utiliser cette fiche

- Les photos et vidéos ne sont pas transmises : à vérifier dans le code et sur le trafic réseau.
- L'annonce n'apparaît que sur l'écran de fin.
- L'accord est demandé avant toute annonce, et le tri marche après un refus.
- Dans la Play Console, déclarer « contient des annonces ». Google l'affiche sur la fiche.

## Images de la fiche

Fichiers prêts à envoyer dans `design/google-play/pret/`.

1. Une capture d'écran avec « Vous avez écarté 9 captures d'écran sur 10 ». Titre : **Elle apprend quelles captures d'écran vous écartez**
2. Une vidéo à trier, avec sa durée et son poids. Titre : **Les vidéos les plus lourdes d'abord**
3. La relecture avant suppression. Titre : **Rien ne part sans vous**
4. L'écran « Vos habitudes ». Titre : **Vous voyez vos choix sur les captures d'écran**
5. Trois photos presque identiques. Titre : **Gardez la bonne**
6. Une photo glissée vers la droite. Titre : **Triez d'un geste**
