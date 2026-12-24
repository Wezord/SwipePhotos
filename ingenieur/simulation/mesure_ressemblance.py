"""Que vaut l'empreinte d'image d'un petit modele, sur de VRAIES photos mais avec des gouts INVENTES ?

Remplace l'empreinte synthetique de simulation_v2.py par celle de MobileNetV3 Small (famille du modele prevu
par l'architecture). Ne dit pas ce que les gens suppriment : seul l'essai aupres de 30 personnes le dira.

Donnees (jamais dans le depot) : COCO val2017, <donnees>/coco/val2017/*.jpg et <donnees>/annot/instances_val2017.json
Usage : python mesure_ressemblance.py <donnees>
"""
import collections, json, os, sys

import numpy as np

CAPTURES = .20  # part de captures, reconnues par leur dossier : l'empreinte n'y sert pas
MU, ECART = np.log(.35 / .65), 1.2  # gouts tires comme dans simulation_v2.py
sig = lambda z: 1 / (1 + np.exp(-np.clip(z, -30, 30)))


def empreintes(base):
    cache = f"{base}/empreintes.npz"
    if os.path.exists(cache):
        z = np.load(cache); return z["ids"], z["E"]
    import torch
    from PIL import Image
    from torchvision.models import MobileNet_V3_Small_Weights as W, mobilenet_v3_small
    m = mobilenet_v3_small(weights=W.DEFAULT).eval(); m.classifier = m.classifier[:2]  # 1024 valeurs
    noms = sorted(os.listdir(f"{base}/coco/val2017")); E = []
    moy, ect = np.array([.485, .456, .406]), np.array([.229, .224, .225])
    for i in range(0, len(noms), 64):
        lot = [np.asarray(Image.open(f"{base}/coco/val2017/{n}").convert("RGB").resize((224, 224), Image.BILINEAR)) for n in noms[i:i+64]]
        x = torch.tensor((np.stack(lot) / 255 - moy) / ect, dtype=torch.float32).permute(0, 3, 1, 2)
        with torch.no_grad(): E.append(m(x).numpy())
    E = np.concatenate(E); E /= np.linalg.norm(E, axis=1, keepdims=True); ids = np.array([int(n[:-4]) for n in noms])
    np.savez(cache, ids=ids, E=E); return ids, E


def themes(base, ids):
    """Sujet principal : une personne si elle occupe 5 % de l'image, sinon l'objet le plus etendu."""
    j = json.load(open(f"{base}/annot/instances_val2017.json")); cat = {c["id"]: c for c in j["categories"]}
    taille = {i["id"]: i["width"] * i["height"] for i in j["images"]}; aire = collections.defaultdict(collections.Counter)
    for a in j["annotations"]: aire[a["image_id"]][a["category_id"]] += a["area"] / taille[a["image_id"]]
    large, fin = [], []
    for i in ids:
        s = aire[i]
        c = 1 if s[1] > .05 else max(s, key=s.get, default=None)
        large.append(cat[c]["supercategory"] if c else "rien"); fin.append(cat[c]["name"] if c else "rien")
    return np.array(large), np.array(fin)


def ajuster(X, y, C):
    from sklearn.linear_model import LogisticRegression
    if len(set(y)) < 2: return lambda Z: np.zeros(len(Z))
    return LogisticRegression(C=C, max_iter=300).fit(X, y).decision_function


def top(s, y, k):
    """Part a supprimer parmi les k mieux classees ; les egalites comptent pour leur moyenne."""
    seuil = np.sort(s)[-k]; sur, bord = s > seuil + 1e-12, np.abs(s - seuil) <= 1e-12
    return (y[sur].sum() + (k - sur.sum()) * y[bord].mean()) / k


def personne(k, E, theme, n, bruit):
    rng = np.random.default_rng(k); noms = np.unique(theme); gout = dict(zip(noms, rng.normal(MU, ECART, len(noms))))
    i = rng.choice(len(E), n, replace=False); capt = rng.random(n) < CAPTURES
    z = np.array([gout[t] for t in theme[i]]) + rng.normal(0, bruit, n)
    z[capt] = rng.normal(np.log(4), ECART) + rng.normal(0, bruit, capt.sum())
    X = np.c_[capt * 1., np.where(capt[:, None], 0, E[i])]
    return X, (rng.random(n) < sig(z)).astype(int), (theme[i] == "person") & ~capt, sig(z), i


METHODES = ("comptages", "ressemblance", "sujets reconnus", "sujets connus", "parfait")


def essai(k, E, P, theme, Cs, n=300, bruit=0., appris=None):
    """Protocole de l'essai : 5 parts, chacune classee seule. Une ligne pour toutes les photos sans personne
    visible, une pour ces memes photos sans les captures, ou les comptages ne savent rien."""
    X, y, visage, vrai, i = personne(k, E, theme, n, bruit); part = np.arange(n) % 5; r = []
    capt = X[:, :1]; libre = 1 - capt; V = np.eye(len(np.unique(theme)))[np.unique(theme, return_inverse=True)[1][i]]
    vues = (capt, X * np.r_[1, np.full(E.shape[1], Cs[0] ** .5)], np.c_[capt, libre * P[i] * Cs[1] ** .5], np.c_[capt, libre * V])
    for f in range(5):
        ap = np.flatnonzero(part != f)[:appris]; lignes = []
        notes = [ajuster(v[ap], y[ap], 1.)(v) for v in vues] + [vrai]
        for ici in ((part == f) & ~visage, (part == f) & ~visage & (capt[:, 0] == 0)):
            m = max(1, round(ici.sum() / 6)); lignes.append([top(s[ici], y[ici], m) for s in notes])
        r.append(lignes)
    return np.mean(r, 0)


if __name__ == "__main__":
    from sklearn.linear_model import LogisticRegression
    base = sys.argv[1]; ids, E = empreintes(base); large, fin = themes(base, ids)
    E = E - E.mean(0); E /= np.linalg.norm(E, axis=1, keepdims=True)
    # Le modele de sujets apprend sur une moitie des photos ; les personnes simulees n'ont que l'autre.
    a = np.random.default_rng(0).random(len(E)) < .5
    m = LogisticRegression(C=10, max_iter=1000).fit(E[a], large[a]); P = m.predict_proba(E[~a])
    print(f"sujet reconnu {np.mean(m.classes_[P.argmax(1)] == large[~a]):.0%}", dict(collections.Counter(large.tolist()).most_common()))
    E, large, fin = E[~a], large[~a], fin[~a]
    lot = lambda r, t, Cs, **o: np.array([essai(k, E, P, t, Cs, **o) for k in r])
    essais = {C: lot(range(1000, 1200), large, (C, C)).mean(0)[0] for C in (.3, 1, 3, 10)}
    Cs = tuple(max(essais, key=lambda C: essais[C][j]) for j in (1, 2)); print("reglages, choisis sur d'autres personnes :", Cs)
    rng = np.random.default_rng(1)
    for nom, t, o in (("sujets larges", large, {}), ("sujets precis", fin, {}), ("larges, choix capricieux", large, dict(bruit=1.5)),
                      ("larges, 40 choix appris", large, dict(appris=40)), ("larges, 100 choix appris", large, dict(appris=100)),
                      ("larges, 800 choix appris", large, dict(n=1000))):
        r = lot(range(300), t, Cs, **o)
        for l, quoi in enumerate(("toutes", "sans captures")):
            ligne = f"{nom:26}{quoi:14}" + "".join(f"{x} {v:.0%} | " for x, v in zip(METHODES, r[:, l].mean(0)))
            for j in (1, 2):
                d = r[:, l, j] - r[:, l, 0]; z = d[rng.integers(0, len(d), (4000, 30))]
                ligne += f"{METHODES[j]} {d.mean():+.1%}, conclure a 30 : {(z.mean(1) - 1.70 * z.std(1, ddof=1) / 30 ** .5 > 0).mean():.0%} | "
            print(ligne, flush=True)
