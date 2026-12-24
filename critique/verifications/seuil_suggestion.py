import numpy as np
r=np.random.default_rng(0)
for p in (.3,.5,.6):
    for N in (10,20,40):
        x=r.random((200000,N))<p; d=x.cumsum(1); n=np.arange(1,N+1)
        ok=(n>=3)&((d+1)/(n+2)>=.75)
        print(f"supprime {p:.0%} du type, {N} choix: suggestion declenchee au moins une fois {ok.any(1).mean():.0%}")
