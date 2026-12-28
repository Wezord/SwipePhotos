# Images de la fiche Google Play

Prêtes à envoyer, dans `pret/`. Textes tirés de `marketing/fiche-store.md`, écrans tirés de l'application 0.3.15 (commit `e7943c3`). La fiche doit accompagner cette version ou une plus récente.

| Fichier | Format demandé par Google | Titre | Texte alternatif |
|---|---|---|---|
| `icone-512.png` | 512 x 512, PNG 32 bits, 1 Mo au plus [1] | | |
| `presentation-1024x500.png` | 1024 x 500, PNG 24 bits sans transparence [1] | On garde ou on jette ? | Une photo floue assombrie avec une corbeille, une photo de barque avec une coche. |
| `capture-1.png` | 1080 x 1920 (9:16), PNG 24 bits, 8 Mo au plus [1] | « Celle-ci aussi ? » Elle a remarqué vos captures d'écran | Une capture d'écran avec une suggestion : vous avez écarté 9 captures d'écran sur 10. |
| `capture-2.png` | idem | 3 min 48 de chatons, 1,3 Go | Une vidéo de chatons à trier, avec son poids et sa durée. |
| `capture-3.png` | idem | On relit avant de supprimer | La liste des 4 photos à supprimer, avec un bouton de confirmation. |
| `capture-4.png` | idem | 9 écartées, 1 gardée : elle tient les comptes | L'écran Vos habitudes : 9 captures d'écran écartées, 1 gardée. |
| `capture-5.png` | idem | Trois fois le même chien | Une photo de chien, la meilleure de trois photos presque identiques. |
| `capture-6.png` | idem | À droite, elle reste | Une photo de glace glissée vers la droite, avec une coche. |
| `capture-7.png` | idem | La barque va dans « Vacances » | Une photo de barque glissée vers la droite, avec un dossier. |

Google demande 2 captures au moins et 8 au plus, sans cadre de téléphone, avec un titre sur 20 % de l'image au plus [1]. Ici, le titre en occupe 19 %. L'icône est un carré plein : Google arrondit lui-même les coins [2].

## Changer le nom ou un titre

Tout est dans `textes.json`. Le nom « Photolège », provisoire, n'apparaît sur aucune image. Pour l'écrire sur l'image de présentation, mettre `nomSurPresentation` à `true`. Puis lancer `node faire.js` (Playwright requis).

## Refaire les captures

`captures_play.dart` dessine les vrais écrans de l'application avec des photos d'exemple. Le mode d'emploi est en tête du fichier. Il demande l'application 0.3.12 ou plus récente. Pour la 0.3.15, sans Playwright, les nouveaux écrans ont été posés dans les images existantes, au même endroit : `faire.js` donne la même mise en page. Les modèles d'image ne tournent pas dans ce banc d'essai : ils sont remplacés, et aucune suggestion affichée n'en dépend. Les captures anglaises attendent la validation des textes anglais. L'icône de lancement de l'application reprend `icone.svg`.

## Crédits, à recopier dans la description de la fiche

Les photos sont sous licence CC BY 2.0, qui impose de citer les auteurs là où elles sont montrées :

> Photos d'exemple (CC BY 2.0, modifiées) : Jackson West, nyuhuhuu, cloud2013, UpSticksNGo Crew, Osamu Uchida, Antífama, Daniel Filgueiras, Norbert Seeböck. Détails : github.com/Wezord/SwipePhotos/blob/main/design/maquette/CREDITS.md

Les autres images (météo, recette, ticket) ont été dessinées pour ce projet. Police : Schibsted Grotesk, licence OFL, dans `police/`.

## Sources

1. [Éléments graphiques de la fiche, aide Google Play](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en)
2. [Spécifications de l'icône, Android](https://developer.android.com/distribute/google-play/resources/icon-design-specifications)
