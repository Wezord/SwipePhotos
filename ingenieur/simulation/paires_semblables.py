"""Paires de photos pour regler et mesurer le regroupement des photos semblables (application/lib/semblables.dart).

Aucune photo ne va dans le depot. Donnees : COCO val2017 (images et annotations) et RealBlur-J (50 rafales reelles).
Usage : python paires_semblables.py <donnees> <sortie>    ecrit <sortie>/img/<numero>.jpg (512 pixels) et <sortie>/paires.csv

Differentes : deux paysages d'un meme theme (montagne...), deux photos au hasard, deux rafales, et deux cotes d'un MEME
paysage, qui se recouvrent peu : meme lieu, meme lumiere, autre vue. Semblables : rafales reelles, puis photos recadrees,
tournees et eclaircies comme a main levee, sans et avec un sujet qui se deplace. moitie : r = reglage, m = mesure.
"""
import collections, csv, io, itertools, json, os, re, sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

base, sortie = sys.argv[1:3]; os.makedirs(f"{sortie}/img", exist_ok=True); rng = np.random.default_rng(7)
cap, sujets = collections.defaultdict(list), collections.defaultdict(list)
for a in json.load(open(f"{base}/annot/captions_val2017.json"))["annotations"]: cap[a["image_id"]].append(a["caption"].lower())
for a in json.load(open(f"{base}/annot/instances_val2017.json"))["annotations"]:
    if not a["iscrowd"] and a["area"] > 12000: sujets[a["image_id"]].append(a["segmentation"])
THEMES = {"montagne": "mountain", "neige": "snow|ski", "mer": r"beach|ocean|\bsea\b", "champ": "field|hill|meadow", "eau": "lake|river"}
deux = lambda m: [i for i in sorted(cap) if sum(bool(re.search(m, c)) for c in cap[i]) >= 2]
theme = {k: deux(m) for k, m in THEMES.items()}
paysages = sorted(set(sum(theme.values(), []))); tout = sorted(cap)
lire = lambda i: Image.open(f"{base}/coco/val2017/{i:012d}.jpg").convert("RGB")
numero = itertools.count(1); paires = []; moitie = lambda i: "rm"[i % 2]


def garder(im, q=88):
    im = im.copy(); im.thumbnail((512, 512), Image.LANCZOS); n = next(numero); im.save(f"{sortie}/img/{n}.jpg", quality=q); return n


def main_levee(im):
    """Deux vues de la meme scene : decalage de 6 % au plus, zoom de 10 %, rotation de 3 degres, lumiere de 20 %."""
    l, h = im.size; r = []
    for k in range(2):
        z = .84 * (1 if k == 0 else rng.uniform(.9, 1.1)); dx, dy, t = (0, 0, 0) if k == 0 else rng.uniform([-.06, -.06, -3], [.06, .06, 3])
        c, s = np.cos(np.radians(t)), np.sin(np.radians(t)); L, H = int(l * .84), int(h * .84); e = z / .84
        cx, cy = l * (.5 + dx * .84), h * (.5 + dy * .84)
        v = im.transform((L, H), Image.AFFINE, (e * c, -e * s, cx - e * (c * L - s * H) / 2, e * s, e * c, cy - e * (s * L + c * H) / 2), Image.BICUBIC)
        if k: v = ImageEnhance.Brightness(v).enhance(rng.uniform(.8, 1.2))
        a = np.asarray(v, float); r.append(Image.fromarray((a + rng.normal(0, 3, a.shape)).clip(0, 255).astype("uint8")))
    if rng.random() < .3: r[1] = r[1].filter(ImageFilter.GaussianBlur(rng.uniform(.5, 2)))
    return r


# Rafales reelles : frames.tsv liste deux fois plus d'images que n'en garde le dossier.
scene = [re.search(r"scene(\d+)", x["sharp"])[1] for x in csv.DictReader(open(f"{base}/realblur/frames.tsv"), delimiter="\t")][::2]
raf = collections.defaultdict(list)
for i, s in enumerate(scene): raf[s].append((garder(Image.open(f"{base}/realblur/s/{i+1:04d}.jpg").convert("RGB")), garder(Image.open(f"{base}/realblur/b/{i+1:04d}.jpg").convert("RGB"))))
for k, s in enumerate(sorted(raf)):
    for (a, af), (b, bf) in itertools.combinations(raf[s], 2): paires += [(a, b, 1, "rafale reelle", moitie(k)), (a, bf, 1, "rafale reelle, une floue", moitie(k))]
for (i, s), (j, t) in itertools.combinations(enumerate(sorted(raf)), 2):
    if i % 2 == j % 2: paires += [(a[0], b[0], 0, "autre scene de nuit", moitie(i)) for a, b in zip(raf[s][:4], raf[t][:4])]

for i in list(rng.permutation(paysages)[:240]) + list(rng.permutation(tout)[:240]):
    im = lire(i); a, b = main_levee(im); quoi = "main levee, paysage" if i in paysages else "main levee, autre"
    paires.append((garder(a), garder(b), 1, quoi, moitie(i)))
    # Le meme sujet, decoupe dans une autre photo, a deux places devant le meme decor.
    j = rng.choice(sorted(sujets)); f = lire(j); m = Image.new("L", f.size); d = ImageDraw.Draw(m)
    for p in sujets[j][rng.integers(len(sujets[j]))]: d.polygon(p, fill=255)
    bo = m.getbbox(); f, m = f.crop(bo), m.crop(bo); e = (rng.uniform(.08, .2) * a.width * a.height / (np.asarray(m) > 0).sum()) ** .5
    t = (max(1, int(f.width * e)), max(1, int(f.height * e))); f, m = f.resize(t), m.resize(t); a, b = main_levee(im)
    x, y = rng.uniform(.1, .6) * a.width, rng.uniform(.1, .5) * a.height; ex = rng.choice([-1, 1]) * rng.uniform(.05, .15) * a.width
    a.paste(f, (int(x), int(y)), m); b.paste(f, (int(x + ex), int(y)), m); paires.append((garder(a), garder(b), 1, "sujet qui bouge", moitie(i)))

for i in paysages:
    im = lire(i); l, h = im.size
    if l < 600: continue
    for o, quoi in ((.1, "meme paysage, autre cote"), (.35, "meme paysage, un tiers en commun")):
        w = l / (2 - o); paires.append((garder(im.crop((0, 0, int(w), h))), garder(im.crop((int(l - w), 0, l, h))), 0, quoi, moitie(i)))

n = {i: garder(lire(i)) for i in sorted(set(paysages) | set(rng.permutation(tout)[:900].tolist()))}
for k, ids in theme.items():
    for p in "rm":
        l = list(itertools.combinations([i for i in ids if moitie(i) == p], 2))
        paires += [(n[l[x][0]], n[l[x][1]], 0, f"deux paysages : {k}", p) for x in rng.permutation(len(l))[:4000]]
for p in "rm":
    ids = [i for i in n if moitie(i) == p]
    for _ in range(8000): a, b = rng.choice(ids, 2, replace=False); paires.append((n[a], n[b], 0, "au hasard", p))
csv.writer(open(f"{sortie}/paires.csv", "w", newline="")).writerows(paires)
print(next(numero) - 1, "images", collections.Counter((x[3], x[4]) for x in paires))
