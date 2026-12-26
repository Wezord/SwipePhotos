# SwipePhotos

Application Android et iPhone pour trier les photos de sa galerie en les faisant glisser :

- à gauche pour supprimer ;
- à droite pour garder.

Au fil des swipes, un algorithme apprend quelles photos supprimer et en propose de plus en plus.

## Branches

Chaque agent travaille sur sa branche. Le manager coordonne les agents et fusionne leurs branches dans `main`.

| Branche | Rôle |
| --- | --- |
| `candide` | Regard neuf, sans aucune connaissance du projet |
| `ingenieur` | Recherche et conception technique |
| `marketing` | Attentes du public et promotion du produit |
| `design` | Design de l'application |
| `critique` | Critique du travail des autres agents |

## Application

[`application/`](application/README.md) contient un **prototype** Android en Flutter, version 0.3.10. Il trie les photos et, si vous le souhaitez, les vidéos. Il n'est pas prêt pour un usage courant : ne l'essayez pas sur des photos ou des vidéos sans sauvegarde.

## Documents

- **Candide** : [retour de première ouverture](candide/retour-candide.md)
- **Marketing** : [étude marketing](marketing/etude-marketing.md)
- **Design** : [fiche design](design/fiche-design.md), [maquette](design/maquette/index.html) (à télécharger et ouvrir dans un navigateur) et [crédits des images](design/maquette/CREDITS.md)
- **Critique** : [critique v1](critique/critique-v1.md), [critique v2](critique/critique-v2.md), [sûreté du prototype](critique/critique-application-v1.md) et [scripts de vérification](critique/verifications/)
- **Ingénieur** : [architecture](ingenieur/architecture.md) et [simulations](ingenieur/simulation/) ; le prototype continue sur la branche [`ingenieur`](https://github.com/Wezord/SwipePhotos/tree/ingenieur)
