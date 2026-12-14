"""Original Seat of the Architect floor / Eclipse art, no exported WoW assets."""
from PIL import Image, ImageDraw
from pathlib import Path
import math
import struct
import random

OUT = Path(__file__).parent / "EncounterLab" / "Media"
S = 1024
C = S / 2
P = math.pi
TAU = math.tau
rng = random.Random(93841)
clamp = lambda x, lo=0.0, hi=1.0: max(lo,min(hi,x))
im = Image.new("RGBA",(S,S))
px = im.load()

# Surface re-authored from the muted olive plate, dark petrol outer ring,
# bronze hub collar and restrained light seams in the testing footage.
rings = [(.064,.009),(.194,.011),(.237,.012),(.267,.020),(.303,.011),(.694,.017),
         (.739,.009),(.849,.011),(.924,.023),(.969,.013)]
for j in range(S):
    y=(j+.5-C)/C
    for i in range(S):
        x=(i+.5-C)/C
        r=math.hypot(x,y)
        th=math.atan2(y,x)
        if r>1.10:
            px[i,j]=(30,41,43,0); continue
        vign=clamp(1.34-.43*r,.60,1.0)
        bearing=clamp(.17+.37*x-.19*y,.02,.57)
        noise=(rng.random()-.5)*7 + 1.4*math.sin(185*x+32*y)*math.sin(55*y-29*x)
        worn=3.0*math.sin(17*x+37*y)*math.cos(34*x-20*y)+4*math.cos(4.5*x-7*y)
        patches=2.7*math.sin(81*x+47*y)*math.cos(21*x-92*y)
        grit=noise+worn+patches
        sector=(int((th+P+.02)*8/P)%4)
        seams=abs(math.sin(th*8 + (.20 if r>.75 else .045)))
        cut=clamp((.033-seams)*28) if .31<r<.96 else 0
        # A broad faded olive disc between a dark green hub and outer teal sectors.
        if r<.232:
            base=(28,51,50)
        elif r<.682:
            base=(145+2*sector,130+2*sector,88+sector)
        elif r<.932:
            base=(31+4*sector,49+3*sector,49+3*sector)
        elif r<1.014:
            base=(46,56,52)
        else:
            base=(24,36,39)
        notch=clamp(.11*math.sin(14*th+24*r)+.08*math.cos(th*9),0,.19) if r>.71 else .03
        glowA=math.exp(-((x+.48)**2/.033+(y-.34)**2/.051))*.24
        glowB=math.exp(-((x-.58)**2/.042+(y+.13)**2/.026))*.17
        hot=glowA+glowB
        # Directional scuffs and oxidised patches stay low-frequency enough
        # not to resemble mechanics. Catch warm light on the upper plate bevel.
        haze=math.sin(13*x-6*y+1.6*math.cos(10*y))*math.sin(8*x+10*y)
        brushed=math.sin(469*y+30*x)*math.sin(27*x-7*y)
        wornPlate=(math.exp(-((r-.31)/.036)**2)-math.exp(-((r-.675)/.032)**2))*.075
        weather=min(7,4.2*haze+2.1*brushed)+wornPlate*160
        color=[c*(vign-notch)+grit+weather+bearing*13-cut*14 for c in base]
        color=[color[0]+hot*75,color[1]+hot*51,color[2]+hot*13]
        for center,width in rings:
            d=(r-center)/width
            if -1.15<d<1.17:
                lift=clamp(1-abs(d+.48)*2.7)*.38
                deep=clamp(1-abs(d-.90)*3.3)*.65
                brass=(183,133,61) if center<.32 or center>.90 else (130,104,57)
                mix=clamp((1.1-abs(d))*5)
                for k,v in enumerate(brass):
                    material=(v*(1+lift-.52*deep)+(k==0)*bearing*19+grit*.63)*vign
                    color[k]=color[k]*(1-mix)+material*mix
        # Feather the unplayable image margin into the surrounding
        # modelled apron instead of stamping a dark square around the ring.
        coverage=clamp((1.10-r)/.085) if r>1.01 else 1
        px[i,j]=tuple(int(clamp(c,0,255)) for c in color)+(round(255*coverage),)

d=ImageDraw.Draw(im,"RGBA")
for n in range(16):
    theta=n*TAU/16
    nx,ny=math.cos(theta),math.sin(theta)
    ux,uy=-ny,nx
    def at(r,t=0):
        return C+C*(r*nx+t*ux),C+C*(r*ny+t*uy)
    # Radial braces span both bands; retain clear open surface between them.
    rail=[at(.300,-.006),at(.452,-.009),at(.520,-.018),at(.644,-.012),at(.698,-.008)]
    d.line(rail,fill=(73,75,63,255),width=3)
    d.line([at(.302,-.003),at(.452,-.006),at(.520,-.015),at(.643,-.009),at(.695,-.005)],
           fill=(154,134,91,255),width=1)
    if n%2==0:
        t=.015
        d.line([at(.315,t),at(.502,t+.002),at(.648,t-.002),at(.705,t)],fill=(152,132,88,255),width=2)
        d.line([at(.745,-.018),at(.86,-.018),at(.885,-.007),at(.906,-.006)],fill=(75,94,83,255),width=3)
        d.line([at(.751,.018),at(.866,.018),at(.889,.008),at(.906,.007)],fill=(120,102,61,255),width=2)
    d.line([at(.872,-.018),at(.917,-.018),at(.923,-.010),at(.923,.010),at(.917,.018),at(.872,.018)],
           fill=(72,77,64,255),width=2)
    for r in (.887,.914):
        a,b=at(r)
        d.ellipse((a-2,b-2,a+2,b+2),fill=(156,129,77,255))
    if n%2==0:
        a,b=at(1.032);d.ellipse((a-6,b-6,a+6,b+6),fill=(121,100,60,255))
        d.ellipse((a-2,b-2,a+2,b+2),fill=(238,181,86,255))
        d.line([at(.940,-.025),at(.914,0),at(.940,.025)],fill=(152,118,61,255),width=2)
    d.line([at(.154,-.025),at(.169,-.013),at(.169,.010),at(.154,.025)],fill=(125,111,70,255),width=2)
    a,b=at(.188);d.ellipse((a-2.5,b-2.5,a+2.5,b+2.5),fill=(185,161,96,255))

def game_tga(image, name):
    w,h=image.size
    header=struct.pack("<BBBHHBHHHHBB",0,0,2,0,0,0,0,0,w,h,32,8)
    body=image.transpose(Image.Transpose.FLIP_TOP_BOTTOM).tobytes("raw","BGRA")
    (OUT/name).write_bytes(header+body)

game_tga(im,"ArchaedasFloor.tga")
# Low rolling electric-blue front. Folded density and tapered crowns keep
# a visible flame boundary without drawing rigid vertical laser bars.
W,H=256,128
fx=Image.new("RGBA",(W,H)); fp=fx.load()
for y in range(H):
    z=(H-y-.5)/H
    for x in range(W):
        u=(x+.5)/W
        drift=.11*math.sin(TAU*(4*u-.57*z))+.047*math.cos(TAU*(11*u+.83*z))
        broad=(.5+.5*math.sin(TAU*(8*u+.33*z+drift)))**2.0
        hot=(.5+.5*math.cos(TAU*(11*u-.56*z+drift)))**4.0
        teeth=(.5+.5*math.sin(TAU*(17*u+.43*z+drift)))**2.5
        crown=.34+.31*broad+.23*teeth
        smoke=clamp((crown-z)/.22)
        foot=math.exp(-((z-.11)/.17)**2)
        focus=(broad*.78+hot*.54)*smoke
        a=clamp(.15*smoke+.53*focus+.37*foot+.10*teeth*smoke)
        fp[x,y]=(int(34+69*hot*smoke),int(73+101*focus+40*foot),255,int(a*250))
game_tga(fx,"ArchaedasCurtain.tga")


# Four original brushed-metal samples. UVs stay inside each 256px quadrant.
# TL: sunken panel, TR: structural rib, BL: brass bevel, BR: tread plate.
M = 512
m = Image.new("RGBA",(M,M)); mp=m.load()
rmat=random.Random(24310)
for j in range(M):
    qy=j//(M//2); v=(j%(M//2)+.5)/(M//2)
    for i in range(M):
        qx=i//(M//2); u=(i%(M//2)+.5)/(M//2)
        depth=min(u,v,1-u,1-v)
        grain=6*(rmat.random()-.5)+3*math.sin(545*u+37*v)+2.5*math.sin(179*v+11*u)
        rub=5*math.sin(8*u-12*v)*math.cos(7*v)+4.2*math.cos(37*u+17*v)
        streaks=math.sin(15*u+1.4*math.cos(8*v))*math.sin(4*v+3*u)
        if qy==0 and qx==0:
            diffuse=134+36*math.exp(-((u-.38)/.25)**2)+18*(1-v)
            channel=min(u,1-u)
            rim=26*math.exp(-((channel-.022)/.015)**2)-41*math.exp(-((channel-.044)/.021)**2)
            v1=diffuse+rim+grain+rub+streaks*8
            col=(v1*.92,v1*.99,v1)
        elif qy==0 and qx==1:
            bridge=18*math.cos(7*u+2*v)+15*math.exp(-((u-.26)/.095)**2)
            v1=174+bridge+grain+rub+7*math.sin(34*u)
            col=(v1*.94,v1*.98,v1)
        elif qy==1 and qx==0:
            gleam=math.exp(-((v-.34)/.16)**2)*44
            lips=21*math.exp(-((v-.10)/.051)**2)-49*math.exp(-((v-.86)/.13)**2)
            oxidation=math.sin(18*u+11*v)*math.sin(17*v-2*u)**2
            v1=174+gleam+lips+grain+rub+9*oxidation
            col=(v1*1.06,v1*.98,v1*.87)
        else:
            d0=abs(math.sin(u*math.pi*5))
            v1=142+18*math.cos(v*10-1)+22*math.exp(-((d0-.14)/.09)**2) + grain+rub
            col=(v1*.93,v1*.99,v1)
        ao=1-.23*math.exp(-(depth/.053)**2)
        mp[i,j]=tuple(int(clamp(c*ao,0,255)) for c in col)+(255,)
md=ImageDraw.Draw(m,"RGBA")
for ox,oy in ((0,0),(256,0),(256,256)):
    for x in (20,235):
        for y in (22,69,186,233):
            md.ellipse((ox+x-3,oy+y-3,ox+x+4,oy+y+4), fill=(68,72,74,255))
            md.ellipse((ox+x-2,oy+y-3,ox+x+2,oy+y+1),fill=(191,197,196,255))
for y in (31,59,199,225):
    md.line([(37,y),(60,y+7),(196,y+7),(219,y)],fill=(107,113,112,255),width=2)
    md.line([(37,y-1),(60,y+6),(196,y+6),(219,y-1)],fill=(176,179,174,255),width=1)
for x in (26,229):
    md.line([(x,318),(x,450)],fill=(131,118,101,255),width=2)
game_tga(m,"ArchaedasMetal.tga")
