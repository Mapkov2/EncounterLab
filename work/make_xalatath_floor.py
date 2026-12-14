from PIL import Image,ImageDraw
from pathlib import Path
import math,random,struct
D=Path(__file__).parent/'EncounterLab'/'Media'
random.seed(2909)
n=512
im=Image.new('RGBA',(n,n));p=im.load()
for y in range(n):
    for x in range(n):
        X,Y=(x-255.5)/256,(y-255.5)/256
        r,a=math.hypot(X,Y),math.atan2(Y,X)
        if r>=.974:
            p[x,y]=(0,0,0,0)
            continue
        neb=(1+math.sin(5.5*X+5.0*Y+3*math.sin(8*r)))/2
        creases=3.0*math.sin(39*r)+2.5*math.sin(29*X+4*math.cos(15*Y))
        rnd=random.randrange(-5,6)+int(creases)
        c=(29+neb*13,23+neb*8,43+neb*19)
        for radius,width,color in [(.23,.008,(73,61,93)),(.40,.004,(80,65,112)),(.57,.008,(62,53,85)),(.59,.004,(32,26,54)),(.64,.005,(86,72,124)),(.82,.012,(58,42,90)),(.90,.005,(96,69,138)),(.936,.012,(28,21,49)),(.959,.006,(76,56,110))]:
            if abs(r-radius)<width:
                c=color
        if r>.405 and abs(math.sin(a*7-.096*math.sin(70*r)))<.036: c=(15,13,28)
        if random.randrange(1380)==0:
            c=(132,108,184)
        p[x,y]=tuple(max(0,min(255,int(q+rnd))) for q in c)+(255,)
d=ImageDraw.Draw(im)
def trace(a,rr,pts,width,color):
    points=[(256+256*((u+rr)*math.cos(a)-v*math.sin(a)),256+256*((u+rr)*math.sin(a)+v*math.cos(a))) for u,v in pts]
    d.line(points,fill=color,width=width)
for i in range(7):
    a=2*math.pi*i/7
    trace(a,.54,[(-.13,0),(-.07,-.04),(.11,-.04),(.2,0),(.11,.04),(-.07,.04),(-.13,0)],2,(80,65,126,255))
    trace(a,.739,[(-.085,0),(-.02,-.023),(.05,0),(-.02,.023),(-.085,0)],2,(123,93,164,255))
    trace(a,.29,[(-.04,-.03),(.05,-.015),(.08,0),(.05,.015),(-.04,.03)],2,(93,64,137,255))
def tga(im,name):
    x,y=im.size
    header=struct.pack("<BBBHHBHHHHBB",0,0,2,0,0,0,0,0,x,y,32,0x28)
    (D/name).write_bytes(header+im.tobytes('raw','BGRA'))
tga(im,"XalatathFloor.tga")

