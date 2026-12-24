"""Simulation de la logique d'apprentissage (donnees SYNTHETIQUES, pas de vraies photos).

Compare trois modeles qui estiment P(suppression) apres N swipes :
  regles   : poids heuristiques fixes, aucun apprentissage
  zero     : regression logistique apprise en partant de zero
  hybride  : la meme regression, dont l'a priori est centre sur les regles
Puis simule le deck complet, ou la part de suggestions suit la precision mesuree.
Usage : python3 simulation_apprentissage.py
"""
import numpy as np

EMB = 32                       # empreinte visuelle reduite
TYPES = ["capture", "document", "floue", "doublon", "personnes", "paysage", "repas", "divers"]
FREQ = np.array([.17, .06, .06, .13, .25, .13, .08, .12])
FLAGS = 5                      # capture, document, flou, doublon, favori
# Regles de depart : biais puis poids des 5 signaux, 0 pour l'empreinte
PRIOR = np.concatenate([[-1.4, 1.6, 1.2, 1.8, 1.8, -4.0], np.zeros(EMB)])
# Precision a priori : les regles sont modifiables, l'empreinte est plus contrainte
LAMBDA = np.concatenate([np.full(1 + FLAGS, .5), np.full(EMB, 3.)])
USERS = {                      # P(suppression) par type de photo
    "typique":  [.80, .60, .85, .80, .10, .20, .35, .35],
    "atypique": [.10, .10, .60, .30, .15, .75, .85, .35],
}
sig = lambda z: 1 / (1 + np.exp(-np.clip(z, -30, 30)))


def library(rng, user, n, centers):
    t = rng.choice(len(TYPES), n, p=FREQ)
    flags = np.zeros((n, FLAGS))
    for k in range(4):         # detecteurs imparfaits : 85 % de rappel, 4 % de faux positifs
        flags[:, k] = np.where(t == k, rng.random(n) < .85, rng.random(n) < .04)
    flags[:, 4] = rng.random(n) < .03
    p = np.array(USERS[user])[t]
    p = np.where(flags[:, 4] == 1, .01, p)
    emb = centers[t] + rng.normal(0, 1.0, (n, EMB))
    X = np.hstack([np.ones((n, 1)), flags, emb / np.sqrt(EMB) * 2])
    return X, (rng.random(n) < p).astype(float)


def fit(X, y, mean):
    """MAP d'une regression logistique avec a priori gaussien (Newton)."""
    w = mean.copy()
    for _ in range(12):
        p = sig(X @ w)
        g = X.T @ (p - y) + LAMBDA * (w - mean)
        H = (X * (p * (1 - p) + 1e-6)[:, None]).T @ X + np.diag(LAMBDA)
        w -= np.linalg.solve(H, g)
    return w


def wilson(k, n, z=1.28):      # borne basse a 90 %
    if n == 0: return 0.
    p = k / n
    return (p + z*z/2/n - z*np.sqrt(p*(1-p)/n + z*z/4/n/n)) / (1 + z*z/n)


def precision_top(score, y, frac=.10):
    k = int(len(y) * frac)
    return y[np.argsort(-score)[:k]].mean()


def compare(runs=60):
    steps = [0, 20, 50, 100, 200, 400]
    zero = np.zeros_like(PRIOR)
    for user in USERS:
        res = {m: np.zeros((runs, len(steps))) for m in ("regles", "zero", "hybride")}
        base = []
        for r in range(runs):
            rng = np.random.default_rng(r)
            C = rng.normal(0, .8, (len(TYPES), EMB))
            X, y = library(rng, user, 400, C)
            Xt, yt = library(rng, user, 3000, C)
            base.append(yt.mean())
            for i, n in enumerate(steps):
                res["regles"][r, i] = precision_top(Xt @ PRIOR + rng.random(3000)*1e-6, yt)
                res["zero"][r, i] = precision_top(Xt @ fit(X[:n], y[:n], zero) + rng.random(3000)*1e-6, yt)
                res["hybride"][r, i] = precision_top(Xt @ fit(X[:n], y[:n], PRIOR) + rng.random(3000)*1e-6, yt)
        print(f"\nUtilisateur {user} (taux de suppression au hasard : {np.mean(base):.0%})")
        print("Precision des 10 % de photos les mieux classees, selon le nombre de swipes")
        print("swipes    " + "".join(f"{s:>7}" for s in steps))
        for m, v in res.items():
            print(f"{m:<10}" + "".join(f"{x:>7.0%}" for x in v.mean(0)))


def deck(runs=60, total=600, seuil=.65):
    """Deck : part de suggestions de 20 % a 80 % selon la precision recente mesuree."""
    for user in USERS:
        share, prec, rnd = (np.zeros((runs, total)) for _ in range(3))
        prec[:] = rnd[:] = np.nan
        for r in range(runs):
            rng = np.random.default_rng(1000 + r)
            C = rng.normal(0, .8, (len(TYPES), EMB))
            X, y = library(rng, user, 4000, C)
            left = np.ones(4000, bool); seen = []; hist = []; w = PRIOR
            for i in range(total):
                if i % 10 == 0 and i: w = fit(X[seen], y[seen], PRIOR)
                rec = hist[-40:]
                lb = wilson(sum(rec), len(rec)) if len(rec) >= 10 else 0
                s = .2 + .6 * np.clip((lb - .4) / .35, 0, 1)
                share[r, i] = s
                idx = np.flatnonzero(left)
                p = sig(X[idx] @ w); ok = p >= seuil
                if rng.random() < s and ok.any():
                    j = idx[np.argmax(p)]; hist.append(y[j]); prec[r, i] = y[j]
                else:
                    j = rng.choice(idx); rnd[r, i] = y[j]
                left[j] = False; seen.append(j)
        print(f"\nDeck complet, utilisateur {user}")
        print("swipes         part suggeree   suggestions acceptees   suppression au hasard")
        for a, b in [(0, 50), (50, 100), (100, 200), (200, 400), (400, 600)]:
            print(f"{a:>3}-{b:<10}{share[:, a:b].mean():>12.0%}{np.nanmean(prec[:, a:b]):>20.0%}{np.nanmean(rnd[:, a:b]):>24.0%}")


if __name__ == "__main__":
    compare(); deck()
