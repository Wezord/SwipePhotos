"""Contre-verification de ingenieur/simulation/simulation_apprentissage.py (donnees synthetiques).

1. Rapproche les types de photos dans l'empreinte, donc les rend plus difficiles a distinguer.
2. Rejoue le paquet complet avec les regles seules, sans aucun apprentissage.
Usage : python3 verif_simulation.py chemin/vers/simulation_apprentissage.py
"""
import sys

src = open(sys.argv[1], encoding="utf-8").read()


def variante(ancien, nouveau, source=src):
    assert ancien in source, f"texte introuvable, la simulation a change : {ancien}"
    espace = {"__name__": "variante"}
    exec(source.replace(ancien, nouveau), espace)
    return espace


CENTRES = "rng.normal(0, .8, (len(TYPES), EMB))"
for ecart in (.8, .4, .2, .1):
    print(f"\n######## ecart-type des centres = {ecart} (valeur de l'ingenieur : 0.8)")
    v = variante(CENTRES, CENTRES.replace(".8", str(ecart)))
    v["compare"](30)
    if ecart in (.8, .2):
        v["deck"](30)

print("\n######## paquet complet, regles seules")
variante("w = fit(X[seen], y[seen], PRIOR)", "w = PRIOR")["deck"](60)
