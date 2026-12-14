"""Original violet Titan platform, Null Zone and constellation star effect for the Gemellus drill."""
from pathlib import Path
from math import hypot, sin, cos, atan2, exp, pi
from random import Random
from struct import pack
out=Path(__file__).parent/'EncounterLab'/'Media'
def make(name,n,fn):
    data=bytearray()
    for y in range(n):
        for x in range(n):
            data.extend(int(max(0,min(255,c))) for c in fn(x,y,n))
    (out/name).write_bytes(pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,n,n,32,40)+data)
rng=Random(62027)
def deck(x,y,n):
    u,v=x/(n-1)*2-1,y/(n-1)*2-1
    r=hypot(u,v)
    a=atan2(v,u)
    gr=rng.randrange(-7,8)+sin(x*.093+y*.070)*3
    quadrant=abs(sin(a*1.5))
    beam=quadrant*r
    phi=((a+pi/3)%(2*pi/3))-pi/3
    glyph_u,glyph_v=r-.76,phi*.76
    glyph=(abs(hypot((glyph_u+.007)*1.1,glyph_v)-.037)<.009 and glyph_u>-.022
           or abs(glyph_v+.054)<.008 and -.025<glyph_u<.023)
    segment=.548<r<.569 and quadrant>.28
    fork_u,fork_v=r-.567,phi*.567
    spoke=(.578<r<.666 and .022<abs(fork_v)<.045
           or fork_u<=.012 and abs(hypot(fork_u-.012,fork_v)-.034)<.010)
    hot=segment or spoke or glyph
    if r>.977: rgb=(13,11,38)
    elif hot: rgb=(255,225,222) if not glyph else (255,213,174)
    elif abs(r-.575)<.013 or abs(r-.537)<.019: rgb=(130,68,159)
    elif abs(r-.603)<.018 or abs(r-.51)<.009: rgb=(29,13,58)
    elif r<.52: rgb=(70+9*cos(a*8),40,102+8*cos(a*8))
    elif .645<r and beam<.146: rgb=(65,41,98)
    elif abs(r-.945)<.006 or abs(r-.89)<.009 or abs(beam-.151)<.011: rgb=(104,78,141)
    else: rgb=(51+6*cos(a*8),31,77+8*cos(a*8))
    return (*(c+gr*(.4 if hot else 1) for c in rgb[::-1]),255)
def star(x,y,n):
    u,v=x/(n-1)*2-1,y/(n-1)*2-1
    r=hypot(u,v)
    a=atan2(v,u)
    center=exp(-(r/.10)**2)
    ring=exp(-((r-.21+.035*sin(a*7))/.08)**2)
    cross=(abs(cos(a*2))**17)*exp(-(r/.69)**2)
    halo=exp(-(r/.53)**2)
    alpha=min(1,center+ring*.74+cross*.42+halo*.28)*max(0,min(1,(1-r)*9))
    return 183+72*center,76+134*center+51*cross,42+156*center+55*cross,alpha*255
make('GemellusFloor.tga',512,deck)
make('GemellusStar.tga',128,star)
def null_zone(x,y,n):
    u,v=x/(n-1)*2-1,y/(n-1)*2-1
    r=hypot(u,v)
    a=atan2(v,u)
    q=r+.023*sin(a*5)+.013*sin(a*9+1.1)
    halo=exp(-((q-.927)/.041)**2)
    inner=exp(-((q-.87)/.089)**2)
    spot=max(0,cos(a*3+9*r))*exp(-((r-.61)/.14)**2)
    return 40+137*halo+57*inner+33*spot,4+35*halo+20*inner,7+14*halo,255*max(0,min(1,(.987-q)*32))
make('GemellusNull.tga',128,null_zone)
