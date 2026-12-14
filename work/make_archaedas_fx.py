from pathlib import Path
from math import *
from random import Random
import struct
dst=Path("work/EncounterLab/Media")
N=128
def sat(x):return min(1,max(0,x))
def pack(x):return int(255*sat(x)+.5)
def write(name,fn):
    data=bytearray()
    for iy in range(N):
        for ix in range(N):
            # top-origin uncompressed BGRA, independent authored texture.
            x=(ix+.5-N/2)/(N/2);y=(iy+.5-N/2)/(N/2)
            r,g,b,a=fn(x,y);data.extend(map(pack,(b,g,r,a)))
    (dst/(name+".tga")).write_bytes(struct.pack("<BBBHHBHHHHBB",0,0,2,0,0,0,0,0,N,N,32,40)+data)
def ring(x,y):
    r=hypot(x,y);a=atan2(y,x)
    cutoff=sat((.998-r)/.023)
    rim=exp(-((r-.906)/.035)**2)
    inner=exp(-((r-.706)/.034)**2)
    teeth=(.5+.5*cos(a*14))**20*exp(-((r-.80)/.096)**2)
    swirl=(.50+.50*sin(a*7-34*r+.55*sin(a*4)))**3
    flare=sat(rim*.83+inner*.35+teeth*.58+swirl*.11)
    # A dim filled disc, sharp ring, and interrupted radial marks.
    light=.16+.72*flare
    return light,light,light,cutoff*(.54+.43*flare)
def orb(x,y):
    r=hypot(x,y);a=atan2(y,x)
    lob=r+.067*cos(a*5+.6)+.026*sin(a*9)
    edge=exp(-((lob-.72)/.051)**2)
    arc=(.5+.5*sin(a*4+10*r+.8*sin(a*2)))**5
    rim=.88*edge+.27*arc*exp(-((lob-.77)/.17)**2)
    light=.08+.72*sat(rim)+.10*arc
    alpha=max(.95*sat((.79-lob)/.08),.92*edge,.40*exp(-((lob-.77)/.20)**2))*sat((1-r)/.05)
    return light,light,light,alpha
write("ArchaedasRune",ring)
write("ArchaedasVoid",orb)

