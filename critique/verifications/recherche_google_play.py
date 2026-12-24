import re,urllib.request,urllib.parse,html,sys
from concurrent.futures import ThreadPoolExecutor as X
sys.stdout.reconfigure(encoding='utf-8')
def g(u):
  try:return urllib.request.urlopen(urllib.request.Request(u,headers={"User-Agent":"Mozilla/5.0"}),timeout=20).read().decode()
  except Exception as e:return ""
Q=["trier photos swipe","swipe photo cleaner","AI photo cleaner learns from your choices","photo cleaner learns your habits swipe","swipe delete photos AI suggestions","nettoyer galerie photos","photo cleaner on-device AI preferences"]
def s(q):return list(dict.fromkeys(re.findall(r"details\?id=([\w.]+)",g("https://play.google.com/store/search?"+urllib.parse.urlencode(dict(q=q,c="apps",hl="en",gl="FR"))))))
with X(4) as e: ids=list(dict.fromkeys(i for l in e.map(s,Q) for i in l))
print(len(ids))
def a(i):
  h=g(f"https://play.google.com/store/apps/details?id={i}&hl=en&gl=FR")
  t=html.unescape(re.sub(r"<[^>]+>","|",re.sub(r"<(script|style).*?</\1>","",h,flags=re.S)));t=re.sub(r"(\|\s*)+"," | ",t)
  d=t.find("About this app");t2=t[d:t.find("Data safety",d)]
  if not re.search("photo|gallery",t2,re.I):return None
  m=[x.strip() for x in re.findall(r"[^|.!]*\b(?:learns?|learning|adapts?|your habits|your preferences|your choices|your taste)\b[^|.!]*",t2,re.I)]
  inst=re.search(r"([0-9KM,]+\+) \| Downloads",t);n=re.search(r"([^|]{3,70}) - Apps on Google Play",t)
  return (n[1].strip() if n else i,i,inst and inst[1],m)
with X(6) as e: R=[r for r in e.map(a,ids) if r]
print("fiches photo lues",len(R))
for r in R:
  if r[3]:print(r)
