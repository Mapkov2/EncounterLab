from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path
import math, random, struct
dest = Path(__file__).parent / 'EncounterLab' / 'Media'
random.seed(2906)
N = 512
im = Image.new("RGBA", (N,N))
pix=im.load()
for y in range(N):
    for x in range(N):
        dx,dy=(x-255.5)/256,(y-255.5)/256
        r=math.hypot(dx,dy)
        a=math.atan2(dy,dx)
        if r>.974:
            pix[x,y]=(0,0,0,0)
            continue
        band = (90,74,57) if r<.406 else (27,39,50)
        for radius,width,color in [(.405,.009,(39,29,25)),(.432,.014,(13,21,30)),(.461,.012,(93,77,60)),(.483,.020,(117,97,72)),(.516,.012,(37,39,40)),(.546,.013,(61,81,98)),(.869,.006,(76,104,121)),(.888,.013,(36,54,69)),(.937,.008,(67,93,112)),(.956,.01,(22,35,54))]:
            if abs(r-radius)<width:
                band=color
        quad=abs(math.sin(2*a))
        if abs(r-.495)<.013 and quad>.27:
            band=(255,229,182)
        elif r>.55 and quad*r<.135:
            band=(39,54,67) if quad*r>.105 else (22,28,34)
        if r>.56 and .135<quad*r<.151:
            band=(81,105,117)
        if r>.56 and abs(math.sin(8*a+.023*math.sin(44*r)))<.053:
            band=(61,87,107) if math.sin(8*a)>.0 else (14,24,34)
        if r<.40 and abs(math.sin(4*a))<.016 and r>.145:
            band=(68,59,48)
        grain = random.randrange(-7,8)+int(3*math.sin(r*180))+int(3*math.sin(4*a))
        pix[x,y]=tuple(max(0,min(255,n+grain)) for n in band)+(255,)
d=ImageDraw.Draw(im)
def stamp(a,r,width,lines,c):
    for line in lines:
        pts=[(256+256*(r*math.cos(a)+u*math.cos(a)-v*math.sin(a)),256+256*(r*math.sin(a)+u*math.sin(a)+v*math.cos(a))) for u,v in line]
        d.line(pts,fill=c,width=width)
for i in range(8):
    a=math.pi*i/4
    stamp(a,.73,3,[[(-.105,-.023),(-.052,-.023),(-.035,-.054),(.047,-.054),(.071,-.033),(.163,-.033)],
                    [(-.105,.023),(-.052,.023),(-.035,.054),(.047,.054),(.071,.033),(.163,.033)]],(56,81,99,255))
    if i%2==0:
        stamp(a,.489,5,[[(-.071,-.038),(-.03,-.051),(.01,-.030),(.059,-.025)],[(-.071,.038),(-.03,.051),(.01,.030),(.059,.025)]],(251,218,156,255))
        stamp(a,.697,4,[[(-.019,-.034),(.007,-.021),(.025,.002),(.007,.021),(-.019,.034)],[(-.027,-.015),(-.012,0),(-.027,.015)]],(231,195,139,255))
def save_tga(im, name):
    width, height = im.size
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 0x28)
    (dest/name).write_bytes(header + im.tobytes("raw", "BGRA"))

save_tga(im, "OracleFloor.tga")
f=Image.new("RGBA",(128,128))
p=f.load()
for y in range(128):
    for x in range(128):
        u,v=(x-63.5)/58,(y-63.5)/58
        a=math.atan2(v,u)
        q=max(abs(u),abs(v))+ .019*math.sin(14*a+x/6)+.012*math.sin(27*a+y/8)
        border=math.exp(-((q-.867)/.042)**2)
        glow=math.exp(-((q-.86)/.126)**2)
        inside=max(0,min(1,(.935-q)*25))
        grain=random.random()*.16
        p[x,y]=(int(16+179*border),int(17+211*border),min(255,int(72+176*border+177*glow+grain*43)),min(255,int(218*inside+201*glow)))
save_tga(f, "OracleRift.tga")
def effect(name, fn):
    im=Image.new("RGBA",(128,128))
    p=im.load()
    for y in range(128):
        for x in range(128):
            u,v=(x-63.5)/62.5,(y-63.5)/62.5
            r,a=math.hypot(u,v),math.atan2(v,u)
            p[x,y]=tuple(int(max(0,min(255,n))) for n in fn(r,a,u,v))
    save_tga(im,name)

def mist(r,a,u,v):
    q=r+.02*math.sin(5*a)+.026*math.sin(8*a+.8)
    wave=(.5+.5*math.sin(a*2-15*r+3*math.sin(u*6+v*5)))**2
    broad=math.exp(-((q-.73)/.30)**4)
    glow=wave*broad*(.76+.24*math.sin(a*7))
    return 12+67*glow,10+27*glow,60+151*glow,243*min(1,max(0,(1-q)*12))

def hammer(r,a,u,v):
    spiral=(.5+.5*math.sin(26*r-3*a+1.9*math.sin(a)))**2
    rim=math.exp(-((r-.755)/.14)**2)
    halo=math.exp(-(r/.62)**2)
    alpha=(.30+.36*rim+.27*spiral+.39*halo)*min(1,max(0,(1-r)*9))
    return 255,177+70*halo+28*spiral,70+135*halo+67*spiral,alpha*255
effect('OracleMist.tga',mist)
effect('OracleHammer.tga',hammer)


