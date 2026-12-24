"""Simulation v2, apres la critique. Donnees SYNTHETIQUES : aucun chiffre ne predit la vraie precision.

Changements : doublons retires du score (voir groupes_doublons.py), photos avec visage detecte
jamais suggerees, empreinte plus ou moins separatrice, utilisateurs varies, acceptations par
habitude, et comparaison de quatre methodes :
  regles     poids fixes, aucun apprentissage
  comptages  apprend seulement sur les signaux lisibles (capture, flou, visage, favori)
  complet    comptages + empreinte, a priori centre sur les regles
  melange    moyenne de `complet` et du meme modele parti de zero, ponderee par leurs
             predictions passees : les regles perdent leur poids si elles se trompent
Usage : python3 simulation_v2.py
"""
import numpy as np

EMB, NF = 32, 4
TYPES = ["capture", "document", "floue", "personnes", "paysage", "repas", "divers"]
FREQ = np.array([.20, .07, .07, .29, .15, .09, .13])
TYPIQUE = np.array([.80, .60, .85, .10, .20, .35, .35])
ATYPIQUE = np.array([.10, .10, .60, .15, .75, .85, .35])
SIGNAL = {0: 0, 2: 1, 3: 2}     # type -> colonne du signal (capture, flou, visage)
PRIOR = np.concatenate([[-1.4, 1.6, 1.8, -1.0, -4.0], np.zeros(EMB)])
ZERO = np.zeros_like(PRIOR)
LAM = np.concatenate([np.full(1 + NF, .5), np.full(EMB, 3.)])
logit = lambda p: np.log(p / (1 - p))
sig = lambda z: 1 / (1 + np.exp(-np.clip(z, -30, 30)))


def person(rng):
    """Gouts tires autour de l'utilisateur typique (ecart-type 1,2 en logit)."""
    return sig(logit(TYPIQUE) + rng.normal(0, 1.2, len(TYPES)))


def library(rng, pref, n, C, rappel=.85, fausses=.04):
    t = rng.choice(len(TYPES), n, p=FREQ)
    F = np.zeros((n, NF))
    for k, c in SIGNAL.items():
        F[:, c] = np.where(t == k, rng.random(n) < rappel, rng.random(n) < fausses)
    F[:, 3] = rng.random(n) < .03
    p = np.where(F[:, 3] == 1, .01, pref[t])
    emb = (C[t] + rng.normal(0, 1, (n, EMB))) / np.sqrt(EMB) * 2
    return np.hstack([np.ones((n, 1)), F, emb]), (rng.random(n) < p).astype(float)


def fit(X, y, mean, sw=None, d=1 + NF + EMB):
    w = mean.copy(); X = X[:, :d]; m, L = mean[:d], LAM[:d]
    sw = np.ones(len(y)) if sw is None else sw
    v = m.copy()
    for _ in range(8):
        p = sig(X @ v)
        H = (X * (sw * (p*(1-p) + 1e-6))[:, None]).T @ X + np.diag(L)
        v = v - np.linalg.solve(H, X.T @ (sw*(p - y)) + L*(v - m))
    w[:d] = v
    return w


def ll(y, p, sw=1.):
    p = np.clip(p, .01, .99)
    return float((sw*(y*np.log(p) + (1-y)*np.log(1-p))).sum())


def scores(X, y, Xt):
    """Scores des quatre methodes sur Xt apres apprentissage sur (X, y)."""
    a = b = 0.; wa, wb = PRIOR, ZERO
    for i in range(0, len(y), 20):          # evaluation sequentielle pour ponderer
        a += ll(y[i:i+20], sig(X[i:i+20] @ wa)); b += ll(y[i:i+20], sig(X[i:i+20] @ wb))
        wa, wb = fit(X[:i+20], y[:i+20], PRIOR), fit(X[:i+20], y[:i+20], ZERO)
    m = sig(np.array([a - b]))[0]
    pa = sig(Xt @ wa)
    return {"regles": sig(Xt @ PRIOR), "comptages": sig(Xt @ fit(X, y, PRIOR, d=1+NF)),
            "complet": pa, "melange": m*pa + (1-m)*sig(Xt @ wb)}


def top(score, X, y, rng, frac):
    ok = (X[:, 3] == 0) & (X[:, 4] == 0)    # ni visage detecte, ni favori
    s, z = score[ok] + rng.random(ok.sum())*1e-6, y[ok]
    return z[np.argsort(-s)[:max(1, int(len(y)*frac))]].mean()


M = ("regles", "comptages", "complet", "melange")


def compare(runs=40):
    print("1) Precision des 10 % de photos les mieux classees (hors visages et favoris)")
    print(f"{'utilisateur':<12}{'separation':>11}{'swipes':>8}" + "".join(f"{m:>11}" for m in M))
    for name in ("typique", "atypique", "varies"):
        for sep in (.8, .4, .2):
            for n in (20, 100, 400):
                r = []
                for k in range(runs):
                    rng = np.random.default_rng(k)
                    pref = {"typique": TYPIQUE, "atypique": ATYPIQUE}.get(name)
                    pref = person(rng) if pref is None else pref
                    C = rng.normal(0, sep, (len(TYPES), EMB))
                    X, y = library(rng, pref, n, C); Xt, yt = library(rng, pref, 3000, C)
                    s = scores(X, y, Xt); r.append([top(s[m], Xt, yt, rng, .1) for m in M])
                print(f"{name:<12}{sep*8:>11.1f}{n:>8}" + "".join(f"{v:>11.0%}" for v in np.mean(r, 0)))


def puissance(pool=240, photos=300):
    """Essai : chaque personne trie `photos` tirees au hasard ; validation croisee en 5 parts,
    chacune classee separement (correction du critique, v2)."""
    print(f"\n2) Essai sur {photos} photos tirees au hasard par personne, gouts varies")
    print("Chance de conclure que l'ecart est positif (borne basse a 95 % > 0)")
    print(f"{'separation':>10}{'ecart mesure':>26}{'moyenne':>9}" + "".join(f"{f'{n} pers.':>10}" for n in (5, 10, 20, 30)))
    for sep in (.8, .4, .2):
        D = []
        for k in range(pool):
            rng = np.random.default_rng(5000 + k); pref = person(rng)
            X, y = library(rng, pref, photos, rng.normal(0, sep, (len(TYPES), EMB)))
            fold = np.arange(photos) % 5; parts = []
            for f in range(5):              # chaque part est classee seule : les scores de
                ici = fold == f             # modeles differents ne sont pas comparables
                s = scores(X[~ici], y[~ici], X[ici])
                parts.append([top(s[m], X[ici], y[ici], rng, .1) for m in M])
            D.append(np.mean(parts, 0))
        D = np.array(D); rng = np.random.default_rng(1)
        for a, b in (("comptages", "regles"), ("melange", "regles"), ("melange", "comptages")):
            d = D[:, M.index(a)] - D[:, M.index(b)]; out = []
            for n, t in ((5, 2.13), (10, 1.83), (20, 1.73), (30, 1.70)):
                z = d[rng.integers(0, pool, (4000, n))]
                out.append((z.mean(1) - t*z.std(1, ddof=1)/np.sqrt(n) > 0).mean())
            print(f"{sep*8:>10.1f}{a+' - '+b:>26}{d.mean():>+9.0%}" + "".join(f"{o:>10.0%}" for o in out))


def habitude(runs=24, total=400, sep=.4):
    """L'utilisateur accepte par habitude une part des suggestions qu'il aurait refusees."""
    print("\n3) Acceptations par habitude, gouts varies, swipes 200 a 400")
    print(f"{'habitude':>9}{'poids suggestion':>18}{'acceptees':>11}{'vraiment a supprimer':>22}{'part suggeree':>15}")
    for h in (0., .3):
        for poids in (1., .3):
            A, V, P = [], [], []
            for k in range(runs):
                rng = np.random.default_rng(9000 + k); pref = person(rng)
                X, y = library(rng, pref, 3000, rng.normal(0, sep, (len(TYPES), EMB)))
                left = np.ones(3000, bool); seen, lab, sw, hist = [], [], [], []; w = PRIOR; suite = 0
                sug = (X[:, 3] == 0) & (X[:, 4] == 0)
                for i in range(total):
                    if i % 20 == 0 and i: w = fit(X[seen], np.array(lab), PRIOR, np.array(sw))
                    rec = hist[-40:]; acc = np.mean(rec) if len(rec) >= 10 else 0
                    part = .2 + .55*np.clip((acc - .5)/.3, 0, 1)
                    idx = np.flatnonzero(left & sug); p = sig(X[idx] @ w); j = idx[np.argmax(p)]
                    s = i >= 10 and suite < 3 and p.max() >= .65 and rng.random() < part
                    if s:
                        l = 1. if y[j] or rng.random() < h else 0.
                        hist.append(l); suite += 1
                        if i >= 200: A.append(l); V.append(y[j])
                    else:
                        j = rng.choice(np.flatnonzero(left)); l = y[j]; suite = 0
                    if i >= 200: P.append(s)
                    left[j] = False; seen.append(j); lab.append(l); sw.append(poids if s else 1.)
            print(f"{h:>9.0%}{poids:>18}{np.mean(A):>11.0%}{np.mean(V):>22.0%}{np.mean(P):>15.0%}")


if __name__ == "__main__":
    import sys
    todo = sys.argv[1:] or ["compare", "puissance", "habitude"]
    for f in todo: {"compare": compare, "puissance": puissance, "habitude": habitude}[f]()
