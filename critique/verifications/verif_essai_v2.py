"""Contre-verification de ingenieur/simulation/simulation_v2.py (donnees synthetiques).

L'essai propose peut-il montrer que les comptages battent les regles seules ?
Compare la methode actuelle (scores des 5 parts melanges) et un classement part par part.
Usage : python3 verif_essai_v2.py chemin/vers/simulation_v2.py
"""
import sys

import numpy as np

g = {"__name__": "variante"}
exec(open(sys.argv[1], encoding="utf-8").read(), g)
N, PERSONNES = 300, 240
melange, par_part, reel = [], [], []
for k in range(PERSONNES):
    rng = np.random.default_rng(5000 + k)
    pref = g["person"](rng)
    C = rng.normal(0, .4, (len(g["TYPES"]), g["EMB"]))
    X, y = g["library"](rng, pref, N, C)
    Xt, yt = g["library"](rng, pref, 3000, C)
    part = np.arange(N) % 5
    s = {"regles": X @ g["PRIOR"], "comptages": np.zeros(N)}
    for f in range(5):
        w = g["fit"](X[part != f], y[part != f], g["PRIOR"], d=1 + g["NF"])
        s["comptages"][part == f] = X[part == f] @ w

    def haut(m, ok):
        return g["top"](s[m][ok], X[ok], y[ok], rng, .1)

    tout = np.ones(N, bool)
    melange.append(haut("comptages", tout) - haut("regles", tout))
    par_part.append(np.mean([haut("comptages", part == f) - haut("regles", part == f) for f in range(5)]))
    w = g["fit"](X, y, g["PRIOR"], d=1 + g["NF"])
    reel.append(g["top"](Xt @ w, Xt, yt, rng, .1) - g["top"](Xt @ g["PRIOR"], Xt, yt, rng, .1))

print(f"gain sur 3 000 photos nouvelles : {np.mean(reel):+.1%}")
rng = np.random.default_rng(1)
for nom, d in (("scores des parts melanges", melange), ("classement part par part", par_part)):
    d = np.array(d)
    chances = []
    for n, t in ((10, 1.83), (20, 1.73), (30, 1.70)):
        z = d[rng.integers(0, PERSONNES, (4000, n))]
        chances.append(f"{n} pers. {(z.mean(1) - t * z.std(1, ddof=1) / n ** .5 > 0).mean():.0%}")
    print(f"{nom} : ecart mesure {d.mean():+.1%}, chance de conclure : {', '.join(chances)}")
