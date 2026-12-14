"""Independently authored Titan forge texture with metal rails and amber circuitry."""
from pathlib import Path
from math import hypot, sin, cos, atan2, pi
from random import Random
from struct import pack
N=512
rng=Random(6202)
raw=bytearray()
for y in range(N):
    for x in range(N):
        u,v=(x-N/2)/(N/2),(y-N/2)/(N/2)
        r=hypot(u,v)
        a=atan2(v,u)
        gr=rng.randrange(-7,8)+sin(x*.31)*2+sin(x*.043+y*.091)*3
        ring=min(abs(r-.91),abs(r-.78),abs(r-.615),abs(r-.24))
        teeth=abs(sin(a*32))<.61
        ringlamp=(abs(r-.907)<.012 and abs(sin(a*8+.4))>.26) or abs(r-.237)<.010
        ribbed=.83<r<.875 and teeth
        center=abs(u)<.062 and abs(v)>.22
        corner=min(abs(v-.53),abs(v+.57))<.018 and abs(u)<.74
        rail=abs(abs(u)-.64)<.026 and abs(v)<.77
        if r>1:
            color=(17,19,19)
        elif ringlamp:
            glow=10*sin(x*.18+y*.091)
            color=(234+glow,192+glow,93+glow)
        elif r>.88 and abs(r-.907)<.027:
            color=(95,77,43)
        elif ribbed:
            color=(97,88,60)
        elif ring<.009 or center or corner or rail:
            glow=9*sin(x*.18+y*.091)
            color=(126+glow,103+glow,58+glow)
        elif ring<.030 or abs(abs(u)-.68)<.018 or abs(u)<.075:
            color=(72+8*cos(a*8),67+8*cos(a*8),55)
        elif r>.79:
            color=(61+14*cos(a*21),65+8*cos(a*21),60)
        elif abs(sin(a*4))*r<.008 or abs(r-.48)<.007:
            color=(40,48,54)
        else:
            color=(43+6*cos(a*6),56+7*cos(a*6),68+8*cos(a*6))
        raw.extend(int(min(255,max(0,c+gr))) for c in color[::-1])
        raw.append(255)
out=Path(__file__).parent/'EncounterLab'/'Media'/'EccutusFloor.tga'
out.write_bytes(pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,N,N,32,40)+raw)

# Amber arch above the forge, using original gradients and drawn arc.
from math import exp
n=256
pixels=bytearray()
for y in range(n):
    for x in range(n):
        u=(x-(n-1)/2)/((n-1)/2)
        v=y/(n-1)
        arch=1 if v>.35 else max(0,1-((.35-v)/.37)**2)**.5
        side=abs(u)-arch*.81
        core=max(0,1-(abs(u)/max(.01,arch*.82))**2)
        veil=core*(.27+.26*cos(v*5.2)+.18*sin(u*13+v*22))
        glow=exp(-((v-.82)/.32)**2)*core
        rim=exp(-(side/.043)**2)*max(0,min(1,arch*2))
        alpha=max(0,min(1,rim*.9+veil*.74+glow*.52))
        pixels.extend(int(min(255,max(0,k))) for k in (47+124*rim+45*glow,103+100*rim+39*glow,235+20*rim,255*alpha))
(out.parent/'EccutusForge.tga').write_bytes(pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,n,n,32,40)+pixels)
