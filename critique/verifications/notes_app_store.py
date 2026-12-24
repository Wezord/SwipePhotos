import sys,json,urllib.request,urllib.parse
sys.stdout.reconfigure(encoding="utf-8")
def g(u): return json.load(urllib.request.urlopen(u,timeout=30))
for c in("fr","us"):
  r=g(f"https://itunes.apple.com/lookup?id=1583884012,1666645584,918263212,1390326774,984305203,6444738335,1277110040,6450713784,6803244640,1510944943&country={c}")
  for a in r["results"]: print(c,a["trackName"][:45],"|",a.get("userRatingCount"),round(a.get("averageUserRating",0),2),a.get("formattedPrice"),a["currentVersionReleaseDate"][:10],a["releaseDate"][:10])
for t in("trier photos","supprimer photos","nettoyer photos"):
  r=g("https://itunes.apple.com/search?"+urllib.parse.urlencode(dict(term=t,country="fr",entity="software",limit=15)))
  print("\n==",t)
  for a in r["results"]: print(" ",a["trackName"][:50],"|",a.get("userRatingCount"),a["releaseDate"][:10])
