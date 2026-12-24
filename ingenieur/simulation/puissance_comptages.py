"""Combien de personnes pour montrer que les comptages battent les regles seules ?

Donnees SYNTHETIQUES. Suit la correction du critique (classement part par part), sur 3 000
personnes simulees au lieu de 240. Les comptages donnent beaucoup de scores egaux : `exact`
calcule la precision moyenne sur tous les departages possibles au lieu d'en tirer un au hasard.
Usage : python3 puissance_comptages.py
"""
import numpy as np
from simulation_v2 import EMB, NF, PRIOR, TYPES, fit, library, person

N, POOL = 300, 3000


def haut(score, X, y, rng=None, frac=.1):
    ok = (X[:, 3] == 0) & (X[:, 4] == 0)
    s, z = np.round(score[ok], 9), y[ok]
    k = max(1, int(len(y) * frac))
    if rng is not None:
        return z[np.lexsort((rng.random(len(s)), -s))[:k]].mean()
    seuil = np.sort(s)[-k]
    sur, ex = s > seuil, s == seuil
    return (z[sur].sum() + (k - sur.sum()) * z[ex].mean()) / k


D = {"un departage au hasard": [], "departage exact": []}
for i in range(POOL):
    rng = np.random.default_rng(50000 + i)
    X, y = library(rng, person(rng), N, np.zeros((len(TYPES), EMB)))
    part = np.arange(N) % 5
    g = {k: [] for k in D}
    for f in range(5):
        T = part == f
        w = fit(X[~T], y[~T], PRIOR, d=1 + NF)
        a, b = X[T] @ w, X[T] @ PRIOR
        g["un departage au hasard"].append(haut(a, X[T], y[T], rng) - haut(b, X[T], y[T], rng))
        g["departage exact"].append(haut(a, X[T], y[T]) - haut(b, X[T], y[T]))
    for k in D: D[k].append(np.mean(g[k]))

rng = np.random.default_rng(1)
print("Comptages - regles, 300 photos par personne")
for k, d in D.items():
    d = np.array(d); out = []
    for n, t in ((10, 1.833), (20, 1.729), (30, 1.699), (40, 1.685)):
        z = d[rng.integers(0, POOL, (20000, n))]
        out.append(f"{n} pers. {(z.mean(1) - t*z.std(1, ddof=1)/n**.5 > 0).mean():.0%}")
    print(f"{k:<24} ecart {d.mean():+.1%} : " + ", ".join(out))
