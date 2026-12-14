"""Original feathered Guardian lane/wake atlas. No client assets."""
from pathlib import Path
import math
import struct

W,H=256,128
out=Path(__file__).parent/"EncounterLab"/"Media"/"ArchaedasCharge.tga"
clamp=lambda v,lo=0,hi=1: min(hi,max(lo,v))
def smooth(a,b,v):
    t=clamp((v-a)/(b-a))
    return t*t*(3-2*t)
data=bytearray()
for j in range(H):
    cross=2*(j+.5)/H-1
    distance=abs(cross)
    edge=1-smooth(.83,1,distance)
    for i in range(W):
        wake=i>=W//2
        u=(i%(W//2)+.5)/(W//2)
        if not wake:
            # Faint directional grooves inside the two underlit boundary rails.
            rails=math.exp(-((distance-.77)/.122)**2)
            center=math.exp(-(distance/.66)**2)
            local=(u*12-distance*.37)%1
            chevron=math.exp(-((local-.54)/.12)**2)*center
            end=smooth(0,.026,u)*(1-smooth(.974,1,u))
            alpha=(.16+.42*rails+.12*chevron+.074*center)*edge*end
            pale=.56+.25*rails+.18*chevron
        else:
            # Broad turbulent apron, moving interior filaments, tapered tail.
            body=math.exp(-(distance/.54)**2)
            twist=.16*math.sin(13*u+2.6*cross)+.08*math.sin(46*u-3*cross)
            vane=math.exp(-((cross-twist)/.17)**2)
            split=math.exp(-((distance-.41-.08*math.cos(28*u))/ .18)**2)
            tail=smooth(0,.65,u)*(1-smooth(.90,1,u))
            alpha=(.27*body+.48*vane+.14*split)*edge*tail
            pale=.52+.43*vane+.10*split
        value=int(clamp(pale)*255+.5)
        data.extend((255,int((.84+.16*clamp(pale))*255+.5),value,int(clamp(alpha)*255+.5)))
head=struct.pack("<BBBHHBHHHHBB",0,0,2,0,0,0,0,0,W,H,32,8)
out.write_bytes(head+data)

