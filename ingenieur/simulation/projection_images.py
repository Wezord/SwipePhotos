"""Fabrique application/assets/ia/projection.bin et les donnees de mesure_gouts.dart.

La projection ramene les 1 024 valeurs du modele d'image a 64 (analyse en composantes principales). Elle est
calculee sur une moitie de COCO val2017 ; photos.tsv ne contient que l'autre moitie, pour une mesure honnete.

Donnees (jamais dans le depot) : <donnees>/val2017/*.jpg et <donnees>/annotations/instances_val2017.json
  python projection_images.py <donnees>                        ecrit projection.bin
  python projection_images.py <donnees> <regards.txt>          ecrit <donnees>/photos.tsv
regards.txt vient de regards_coco.dart. Demande numpy, pillow et ai-edge-litert.
"""
import collections, json, os, sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

IA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../application/assets/ia/")
TAILLE = 64


def ouvrir():
    global modele
    from ai_edge_litert.interpreter import Interpreter
    modele = Interpreter(IA + "images.tflite", num_threads=1); modele.allocate_tensors()


def sortie(chemin):
    from PIL import Image
    im = Image.open(chemin).convert("RGB").resize((224, 224), Image.BILINEAR)
    # Entre 0 et 1 : entre -1 et 1, les sujets se reconnaissent bien moins (61 % au lieu de 73 %).
    modele.set_tensor(modele.get_input_details()[0]["index"], np.asarray(im, np.float32)[None] / 255)
    modele.invoke(); return modele.get_tensor(modele.get_output_details()[0]["index"]).ravel().copy()


def sujets(base):
    """Sujet principal : une personne si elle occupe 5 % de l'image, sinon l'objet le plus etendu."""
    j = json.load(open(f"{base}/annotations/instances_val2017.json")); cat = {c["id"]: c for c in j["categories"]}
    taille = {i["id"]: i["width"] * i["height"] for i in j["images"]}; aire = collections.defaultdict(collections.Counter)
    for a in j["annotations"]: aire[a["image_id"]][a["category_id"]] += a["area"] / taille[a["image_id"]]
    def sujet(i):
        s = aire[i]; c = 1 if s[1] > .05 else max(s, key=s.get, default=None)
        return (cat[c]["supercategory"], cat[c]["name"]) if c else ("rien", "rien")
    return sujet


if __name__ == "__main__":
    base = sys.argv[1]; noms = sorted(os.listdir(f"{base}/val2017"))
    moitie = np.random.default_rng(0).random(len(noms)) < .5
    if len(sys.argv) == 2:
        with ProcessPoolExecutor(initializer=ouvrir) as ex:
            E = np.stack(list(ex.map(sortie, [f"{base}/val2017/{n}" for n in noms], chunksize=50)))
        E /= np.linalg.norm(E, axis=1, keepdims=True); m = E[moitie].mean(0)
        V = np.linalg.svd(E[moitie] - m, full_matrices=False)[2][:TAILLE]
        np.r_[m, V.ravel()].astype("<f4").tofile(IA + "projection.bin")
    else:
        sujet = sujets(base); regards = dict(l.split() for l in open(sys.argv[2]))
        with open(f"{base}/photos.tsv", "w") as f:
            for n, appris in zip(noms, moitie):
                if not appris: i = int(n[:-4]); print(*sujet(i), regards[str(i)], sep="\t", file=f)
