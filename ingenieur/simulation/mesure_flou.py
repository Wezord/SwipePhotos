"""Compare des mesures de flou sur de vraies photos publiques.

Donnees (a telecharger a part, jamais dans le depot) :
- RealBlur-J, images de test (Rim et al., ECCV 2020), une paire sur deux : <donnees>/realblur/{b,s}/*.jpg
- COCO val2017, photos d'amateurs reduites a 640 pixels : <donnees>/coco/val2017/*.jpg
Usage : python mesure_flou.py <donnees>
"""
import glob, sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image
from scipy.ndimage import uniform_filter1d

COTE, T = 512, 32  # taille de l'apercu dans l'application, cote d'un carreau


def gris(chemin, coupe=None):
    im = Image.open(chemin).convert("RGB")
    if coupe: im = im.crop((0, 0, *coupe))  # RealBlur : bords ajoutes
    im.thumbnail((COTE, COTE), Image.LANCZOS)
    a = np.asarray(im, float)
    return (a[..., 0] + 2 * a[..., 1] + a[..., 2]) / 4


def carreaux(v):
    h, w = v.shape[0] // T * T, v.shape[1] // T * T
    return v[:h, :w].reshape(h // T, T, w // T, T).swapaxes(1, 2).reshape(-1, T, T)


def crete(g, axe):
    """Part des details perdue quand on floute encore : petite si l'image est deja floue."""
    d = np.abs(np.diff(g, axis=axe)); f = np.abs(np.diff(uniform_filter1d(g, 9, axis=axe), axis=axe))
    return d, np.maximum(0, d - f)


def mesures(g):
    """Chaque mesure est grande pour une image nette."""
    l = np.zeros_like(g)
    l[1:-1, 1:-1] = 4*g[1:-1, 1:-1]-g[:-2, 1:-1]-g[2:, 1:-1]-g[1:-1, :-2]-g[1:-1, 2:]
    lt = (carreaux(l) ** 2).mean((1, 2)); vt = carreaux(g).var((1, 2))
    r = {"laplacien": np.log((l ** 2).mean() + .1), "laplacien / contraste": np.log(((l ** 2).mean() + .1) / (g.var() + 10)),
         "meilleurs carreaux": np.log(np.percentile(lt, 90) + .1)}
    utiles = vt > 60  # un ciel ou un mur ne dit rien
    r["meilleurs carreaux / contraste"] = np.percentile(np.log((lt[utiles] + .1) / vt[utiles]), 90) if utiles.sum() >= 5 else np.nan
    pires, pires_c = [], []
    for axe in (0, 1):
        d, p = crete(g, axe); pires.append(p.sum() / (d.sum() + 1))
        td, tp = carreaux(d).sum((1, 2)), carreaux(p).sum((1, 2)); ok = td > 2 * T * T
        pires_c.append(np.percentile(tp[ok] / td[ok], 90) if ok.sum() >= 5 else np.nan)
    r["reflou"] = min(pires); r["reflou, meilleurs carreaux"] = min(pires_c)
    return r


def lire(chemins, coupe=None):
    with ThreadPoolExecutor(8) as ex: L = list(ex.map(lambda c: mesures(gris(c, coupe)), chemins))
    return {k: np.array([m[k] for m in L]) for k in L[0]}


def combiner(base, ordinaires, flou, net):
    """Regression logistique sur les six mesures ; une scene n'est jamais dans les deux parts."""
    from sklearn.linear_model import LogisticRegression
    from sklearn.pipeline import make_pipeline
    from sklearn.preprocessing import StandardScaler
    O, F, N = (np.nan_to_num(np.c_[list(x.values())].T) for x in (ordinaires, flou, net))
    lignes = open(f"{base}/realblur/frames.tsv").read().splitlines()[1:][::2]  # chemins d'origine, avec la scene
    scenes = np.array([l.split("scene")[1].split("/")[0] for l in lignes]); noms = np.array(sorted(set(scenes)))
    np.random.RandomState(0).shuffle(noms)
    o, f, n, part = np.zeros(len(O)), np.zeros(len(F)), np.zeros(len(N)), np.arange(len(O)) % 5
    for k in range(5):
        te, to = np.isin(scenes, noms[k::5]), part == k
        X = np.r_[O[~to], N[~te], F[~te]]; Y = np.r_[np.ones(len(X) - (~te).sum()), np.zeros((~te).sum())]
        m = make_pipeline(StandardScaler(), LogisticRegression(class_weight="balanced")).fit(X, Y)
        o[to], f[te], n[te] = (m.decision_function(x) for x in (O[to], F[te], N[te]))
    for taux in (.005, .01, .02):
        s = np.quantile(o, taux)
        print(f"six mesures combinees, fausses {taux:4.1%}: floues vues {np.mean(f < s):4.0%}, nettes {np.mean(n < s):3.0%}")


if __name__ == "__main__":
    base = sys.argv[1]
    flou, net = (lire(sorted(glob.glob(f"{base}/realblur/{d}/*.jpg")), (750, 640)) for d in "bs")
    chemins = sorted(glob.glob(f"{base}/coco/val2017/*.jpg"))[::2]
    ordinaires = lire(chemins)
    print(f"{len(flou['reflou'])} floues, {len(net['reflou'])} nettes de la meme scene, {len(chemins)} photos ordinaires")
    for k in flou:
        o, f, n = ordinaires[k], flou[k], net[k]
        rang = np.nanmean([(np.nan_to_num(n, nan=9) > x).mean() for x in f if x == x])
        ligne = f"{k:32} nette > floue {rang:4.0%} |"
        for taux in (.005, .01, .02, .05):
            s = np.nanquantile(o, taux); ligne += f" fausses {taux:4.1%}: floues vues {np.mean(f < s):4.0%}, nettes {np.mean(n < s):3.0%} |"
        print(ligne + f" sans avis {np.isnan(f).mean():.0%}/{np.isnan(o).mean():.0%}")
    # Deux photos de la meme scene : la nette est-elle bien designee ? (marge de l'application : x 1,2)
    d = net["laplacien"] - flou["laplacien"]
    print(f"meme scene, marge x 1,2 : nette conseillee {np.mean(d > np.log(1.2)):.1%}, floue conseillee {np.mean(d < -np.log(1.2)):.1%}")
    combiner(base, ordinaires, flou, net)
    np.savez(f"{base}/flou.npz", chemins=chemins, **{f"o_{i}": v for i, v in enumerate(ordinaires.values())})
