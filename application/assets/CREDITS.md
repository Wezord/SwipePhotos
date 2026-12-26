# Modèles d'image livrés dans l'application

L'écran « Licences » affiche `licences/` : `apache-2.0.txt` et `litert.txt.gz`, extraits de `litert-2.4.1.aar` sans changement. **À reprendre à chaque nouvelle version de LiteRT.**

| Fichier | Origine | Licence |
|---|---|---|
| `ia/images.tflite` | Google MediaPipe, `image_embedder/mobilenet_v3_small/float32` | Apache 2.0 |
| `ia/visages_proches.tflite` | Google MediaPipe, BlazeFace courte portée | Apache 2.0 |
| `ia/visages_loin.tflite` | Google MediaPipe, BlazeFace longue portée | Apache 2.0 |
| `ia/projection.bin` | Calculée par `ingenieur/simulation/projection_images.py` sur la moitié de COCO val2017 ; ne contient aucune photo | Comme le dépôt |

Les modèles viennent de `storage.googleapis.com/mediapipe-models` et `storage.googleapis.com/mediapipe-assets`, sans modification. Licences lues dans les fiches des modèles de visage et dans le fichier du modèle d'image.
