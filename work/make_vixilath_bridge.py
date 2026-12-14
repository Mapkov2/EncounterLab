"""Draw original bronze/tan bridge surface for the rehearsal."""
from pathlib import Path
from math import sin, cos
from random import Random
from struct import pack
N=512
rng=Random(120240)
raw=bytearray()
for y in range(N):
    for x in range(N):
        u,v=x/(N-1),y/(N-1)
        n=rng.randrange(-8,9)+sin(x*.13+y*.23)*2+sin(x*.02+y*.04)*3
        side=min(u,1-u)
        rail=abs(side-.079)
        seam=abs((v*6)%1-.50)
        # Repeated circular blue lenses set in bronze, outside the main deck.
        lens=((side-.11)/.019)**2+(((v*5)%1-.52)/.052)**2
        if lens<.64:
            color=(62,112,137)
        elif lens<1.10:
            color=(142,106,65)
        elif side<.022 or rail<.008:
            color=(158,119,60)
        elif side<.066:
            color=(102,76,51)
        elif abs(u-.50)<.006 and seam<.05:
            color=(147,126,101)
        elif seam<.007 or abs(side-.18)<.004:
            color=(145,126,102)
        else:
            color=(158+6*cos(y*.027),138+6*cos(y*.027),110+3*cos(y*.027))
        raw.extend(int(min(255,max(0,col+n))) for col in color[::-1])
        raw.append(255)
p=Path(__file__).parent/'EncounterLab'/'Media'/'VixilathBridge.tga'
p.write_bytes(pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,N,N,32,40)+raw)
