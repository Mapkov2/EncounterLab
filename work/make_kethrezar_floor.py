"""Generate the original Keth'rezar stone, ring and brass-inlay atlas."""
from pathlib import Path
from math import hypot, sin, cos, atan2, pi
from random import Random
from struct import pack

N=512
rng=Random(620)
raw=bytearray()
for y in range(N):
    for x in range(N):
        u,v=(x-N/2)/(N/2),(y-N/2)/(N/2)
        r=hypot(u,v)
        a=atan2(v,u)
        gr=rng.randrange(-7,8)+sin(x*.034+y*.053)*3+sin(y*.19+x*.11)*2
        wedge=abs(sin(a*6))
        if r>1:
            color=(12,11,28)
        elif r>.924:
            color=(29,23,48) if r>.953 else (74,58,87)
        elif .682<r<.708 or abs(sin(a*2+pi/2))*r<.038 and .708<r<.924:
            q=21*sin(r*730)+25
            color=(160+q,110+q,66+q)
        elif .58<r<.682:
            cell=(a%(pi/16))/(pi/16)
            height=(r-.58)/.102
            rune=(height>.22 and height<.78 and abs(cell-.5)<.055 or
                  abs(height-.40)<.055 and .31<cell<.70 or
                  abs(height-.66)<.06 and .50<cell<.77)
            # Slate relief incised into the pale annulus, with a bright chamfer.
            color=(79,67,81) if rune else (139,124,141)
        elif .565<r<.58 or abs(r-.20)<.009:
            color=(155,112,74)
        elif r>.708:
            color=(105+wedge*15,96+wedge*13,117+wedge*10)
        else:
            seam=abs(sin(a*4))*r<.007 or abs(r-.35)<.003
            color=(84,75,92) if seam else (106+6*cos(a*5),96+6*cos(a*5),113+6*cos(a*5))
        raw.extend(int(min(255,max(0,c+gr))) for c in color[::-1])
        raw.append(255)
out=Path(__file__).parent/'EncounterLab'/'Media'/'KethrezarFloor.tga'
out.write_bytes(pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,N,N,32,40)+raw)

# Distinct original effect atlas entries: elongated spinning portal and moving orb.
from math import exp
for feature in ('Rift','Orb','VoidOrb'):
    pixels=bytearray()
    for y in range(128):
        for x in range(128):
            u,v=(x-63.5)/63.5,(y-63.5)/63.5
            if feature=='Rift':
                u*=1.33
            r=hypot(u,v)
            a=atan2(v,u)
            if feature=='Rift':
                wave=sin(a*5-r*13)*.045+sin(a*13+r*7)*.021
                cool=exp(-((r-.62-wave)/.063)**2)
                rim=exp(-((r-.74-wave)/.10)**2)
                soul=exp(-(r/.36)**2)*(.62+.28*sin(a*3+12*r))
                red=58+75*rim+45*soul
                green=26+145*cool+60*soul
                blue=156+92*cool
                alpha=min(1,cool*.94+rim*.58+soul*.66)*max(0,min(1,(1-r)*9))
            elif feature=='Orb':
                energy=exp(-(r/.30)**2)
                veins=exp(-((r-.47-.043*sin(a*6-18*r))/.093)**2)
                halo=exp(-(r/.62)**2)
                red=40+154*energy+43*veins
                green=45+183*energy+53*veins
                blue=145+107*energy+51*veins
                alpha=min(1,energy+veins*.74+halo*.35)*max(0,min(1,(1-r)*8))
            else:
                # The actual projectile is a near-black indigo sphere, not a white sun.
                core=max(0,min(1,(.69-r)*26))
                rim=exp(-((r-.64-.027*sin(a*8-17*r))/.060)**2)
                highlight=exp(-(((u+.24)/.28)**2+((v-.26)/.22)**2))
                veins=(.5+.5*sin(a*4+29*r+2.2*sin(17*u)))**9*core
                red=10+25*highlight+28*veins+31*rim
                green=12+26*highlight+25*veins+44*rim
                blue=43+94*highlight+51*veins+115*rim
                alpha=min(1,core+rim*.81)*max(0,min(1,(1-r)*8))
            pixels.extend(int(min(255,max(0,c))) for c in (blue,green,red,alpha*255))
    (out.parent/f'Kethrezar{feature}.tga').write_bytes(pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,128,128,32,40)+pixels)
