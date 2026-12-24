"""Regle de reference pour les photos presque identiques, et son test aleatoire.

Regle : une photo n'est suggeree que si une autre photo de son groupe reste dans la galerie
hors de la corbeille interne. Un geste explicite de l'utilisateur peut depasser cette regle,
une suggestion jamais. La regle est reverifiee sur la galerie reelle avant la suppression.
Usage : python3 groupes_doublons.py
"""
import random


def former_groupes(photos, proche):
    """Chaque photo doit ressembler a TOUTES celles du groupe, pour eviter les chaines A~B~C."""
    groupes = []
    for p in photos:
        g = next((g for g in groupes if all(proche(p, q) for q in g)), None)
        if g is None: groupes.append([p])
        else: g.append(p)
    return [frozenset(g) for g in groupes if len(g) > 1]


def restantes(groupe, galerie, corbeille):
    return {p for p in groupe if p in galerie and p not in corbeille}


def suggestions(groupe, galerie, corbeille, gardees, conseil):
    """Copies suggerables. `conseil` est la photo a garder ; elle change si elle a disparu."""
    r = restantes(groupe, galerie, corbeille)
    if len(r) < 2: return set()
    a_garder = (r & gardees) or ({conseil} if conseil in r else {min(r)})
    return r - a_garder


def lot_valide(lot, explicites, groupes, galerie):
    """Derniere verification : retire du lot les suggestions qui videraient un groupe."""
    lot = {p for p in lot if p in galerie}
    for g in groupes:
        if g & lot and not restantes(g, galerie, lot):
            retirables = (g & lot) - explicites
            if retirables: lot.discard(min(retirables))
    return lot


def test(essais=20000):
    rng = random.Random(0); vides = 0
    for _ in range(essais):
        n = rng.randint(2, 12); pos = {i: rng.random()*5 for i in range(n)}
        groupes = former_groupes(range(n), lambda a, b: abs(pos[a] - pos[b]) < 1)
        for g in groupes:
            assert max(pos[p] for p in g) - min(pos[p] for p in g) < 1
        galerie, corbeille, explicites, gardees = set(range(n)), set(), set(), set()
        for _ in range(rng.randint(1, 25)):
            a = rng.random(); g = rng.choice(groupes) if groupes else None
            if a < .5 and g:                       # suggestion acceptee
                s = suggestions(g, galerie, corbeille, gardees, max(g))
                if s:
                    corbeille.add(rng.choice(sorted(s)))
                    assert restantes(g, galerie, corbeille), "derniere copie suggeree"
            elif a < .65: p = rng.randrange(n); corbeille.add(p); explicites.add(p); gardees.discard(p)
            elif a < .8: gardees.add(rng.randrange(n)); corbeille -= gardees; explicites -= gardees
            elif a < .9: galerie.discard(rng.randrange(n))   # supprimee hors de l'application
            elif corbeille: p = rng.choice(sorted(corbeille)); corbeille.discard(p); explicites.discard(p)
        lot = lot_valide(corbeille, explicites, groupes, galerie)
        for g in groupes:
            if g & lot and not restantes(g, galerie, lot):
                vides += 1
                assert (g & lot) <= explicites, "groupe vide par une suggestion"
    print(f"{essais} scenarios : aucun groupe vide par une suggestion ; "
          f"{vides} vides par des gestes tous explicites")


if __name__ == "__main__":
    test()
