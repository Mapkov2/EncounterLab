"""Original procedural Azhemoth material and VFX textures; no client assets exported."""
from pathlib import Path
import math, struct, random

OUT = Path(__file__).parent / "EncounterLab" / "Media"
N = 128
clamp = lambda x, low=0, high=1: min(high, max(low, x))
TAU = 2 * math.pi
rng = random.Random(3540)

def save(name, shader, size=N):
    N=size
    data = bytearray()
    for j in range(N):
        for i in range(N):
            x, y = 2*(i+.5)/N-1, 2*(j+.5)/N-1
            r, a = math.hypot(x,y), math.atan2(y,x)
            rgba = shader(x,y,r,a)
            data.extend(int(clamp(rgba[k])*255+.5) for k in (2,1,0,3))
    header = struct.pack("<BBBHHBHHHHBB",0,0,2,0,0,0,0,0,N,N,32,8)
    (OUT/("Azhemoth"+name+".tga")).write_bytes(header+data)

def field(x,y):
    return (.41*math.sin(13*x+5*y+.4*math.cos(17*y)) +
        .27*math.sin(27*y-5*x+math.cos(11*x))+
        .21*math.cos(41*x+37*y)+.11*math.sin(76*x-67*y))

def halo(r,mid,width):
    return math.exp(-((r-mid)/width)**2)

def cave(x,y,r,a):
    # Broken slate strata: shadowed facets, not gold noise pasted over every wall.
    warp=field(.72*x,.71*y)
    ledge=math.sin(11*y-4*x+2.2*warp+.46*math.sin(13*x))
    fracture=math.sin(12*x+3*y+3*warp)+.15*math.cos(44*y-7*x)
    dark=halo(fracture,.05,.11)*(.55+.45*halo(ledge,.15,.57))
    roll=.5+.5*math.cos(9*x+2.2*y+2*warp)
    lit=halo(ledge,.70,.34)
    fleck=rng.random()*.018+.014*math.cos(85*x+29*y+3*warp)
    g=clamp(.17+.080*roll+.056*warp+.036*lit-.059*dark+fleck)
    return (g*1.04,g*.99,g*.94,1)

def fissure(x,y,r,a):
    n=field(x,y)
    edge=r+.070*n+.055*math.sin(8*a)+.035*math.cos(15*a)
    shell=clamp((1-edge)*16)
    seam=math.exp(-((abs(n+.06*math.cos(a*4)))/.115)**2)
    wrinkle=(.5+.5*math.sin(38*r+4*math.sin(11*a)))**3
    return (.27+seam*.63+wrinkle*.06,.135+seam*.26+wrinkle*.04,.043+seam*.07,shell*.93)

def burn(x,y,r,a):
    n=field(x,y)
    edge=r+.07*n+.04*math.sin(11*a)
    shell=clamp((1-edge)*12)
    streak=halo(abs(n),0,.23)
    blue=clamp(.5+.70*math.sin(13*r-6*a+2*n))
    return (.61+.34*streak-.25*blue,.44+.29*streak+.10*blue,.16+.55*blue,shell*(.81+.12*streak))

def bloom(x,y,r,a):
    core=math.exp(-r*r*5)
    streak=(.5+.5*math.cos(4*a+11*r))**12 * .32
    return (min(1,.15+.86*core+streak),min(1,.28+.69*core+streak),1,clamp((1-r)*4)*(core*.78+streak))

def orb(x,y,r,a):
    # Lit marble where the solid gold meets the turbulent blue edge.
    q=math.sqrt(clamp(1-(r/.75)**2))
    nx,ny=x/.75,y/.75
    light=clamp(-nx*.35+ny*.57+q*.69)
    spec=clamp(-nx*.35+ny*.57+q*.69)**17
    t=field(x*1.22+.21*q,y*1.22)
    vein=.5+.5*math.sin(13*(x+.47*y)+5.2*t+2.2*q)
    ridge=(.5+.5*math.sin(30*y-26*x+7.7*t))**7
    warm=clamp((.12+.78*light)*(.59+.41*vein)+.13*ridge)
    core=clamp((.769-r)*65)
    # Broken white-blue arcs over two noisy/fainter glows, not an even cyan ring.
    arc=.46+.54*(.5+.5*math.sin(12*a+2.8*t))**2
    filament=halo(r,.777+.030*math.sin(8*a+2.8*t)+.020*math.cos(17*a),.024)*arc
    filament+=halo(r,.827+.039*math.cos(7*a-3*t),.019)*(.5+.5*math.cos(11*a+4*t))**2
    corona=halo(r,.822+.032*math.cos(5*a+3*t),.122)*(.68+.32*math.cos(10*a+4*t)**2)
    haze=clamp((.997-r)*9)*(.82+.18*math.cos(6*a+2*t))
    return ((.19+.78*warm+.37*spec)*core+(.72*filament+.15*corona)*(1-core),
            (.067+.66*warm+.37*spec)*core+(.86*filament+.36*corona)*(1-core),
            (.023+.24*warm+.30*spec)*core+(filament+.85*corona)*(1-core),
            clamp(core+(.90*filament+.67*corona)*haze))

# Mirror the simulation's traced outline rather than repeating an artificial tile grid.
outline=[(372,251),(403,253),(414,266),(420,283),(433,294),(439,308),(435,319),(427,329),
         (420,336),(415,350),(417,364),(406,366),(395,356),(384,362),(370,356),(356,351),
         (347,340),(346,327),(339,321),(336,309),(342,296),(341,286),(349,274),(359,263)]
outline=[((x-386)*1.161,(306-y)*1.161) for x,y in outline]
edges=[]
for (x,y),(u,v) in zip(outline,outline[1:]+outline[:1]):
    dx,dy=u-x,v-y
    edges.append((x,y,u,v,dx,dy,1/(dx*dx+dy*dy)))
def ground_distance(x,y):
    inside=False
    near=100000
    for px,py,qx,qy,dx,dy,inv in edges:
        if (py>y)!=(qy>y) and x<px+(y-py)*dx/dy: inside=not inside
        ux,uy=x-px,y-py
        f=clamp((ux*dx+uy*dy)*inv)
        near=min(near,(ux-f*dx)**2+(uy-f*dy)**2)
    d=math.sqrt(near)
    return d if inside else -d

def lattice(x,y):
    i,j=math.floor(x),math.floor(y)
    u,v=x-i,y-j
    u,v=u*u*(3-2*u),v*v*(3-2*v)
    def hash_at(a,b):
        n=(a*900871+b*996493+190297)*(a*72229+b*47269+4783)
        return (n^(n>>11))%65521/32760.5-1
    aa=hash_at(i,j)*(1-u)+hash_at(i+1,j)*u
    bb=hash_at(i,j+1)*(1-u)+hash_at(i+1,j+1)*u
    return aa*(1-v)+bb*v

# Hand-placed mineral banks, located in the original map coordinate system.
# The playfield is mostly stone; the amber is found in interrupted deposits.
BANKS=[(346,309,9,10,1.00),(430,306,9,15,1.00),(411,270,8,11,.82),
       (414,343,7,9,.84),(379,355,12,7,.54),(360,341,6,9,.46)]
BANKS=[((a-386)*1.161,(306-b)*1.161,1/(w*w),1/(h*h),v) for a,b,w,h,v in BANKS]

def room_floor(x,y,r,a):
    wx,wy=x*100,y*100
    d=ground_distance(wx,wy)
    # Continuous material under the walls; no cut-to-black outline at the foot.
    if d < -22: return (.032,.030,.026,1)
    wide=lattice(6*x+2,5*y-4)
    warp=lattice(11*x,10*y)
    x1,y1=21*x+1.6*wide,25*y+1.5*warp
    bed=lattice(x1,y1)
    grit=lattice(131*x+1.2*bed,147*y)
    gravel=lattice(265*x,278*y)
    flat=.66*lattice(45*x+1.5*wide,59*y)+.34*grit
    # Sparse compressed cracks with light upper lip; small stone facets in between.
    geo=7.8*x-5.3*y+1.27*lattice(9*x,11*y)+.19*flat
    seam=math.sin(geo)
    fractures=halo(seam,0,.063)*clamp(.43+.90*bed)
    lip=halo(seam,.105,.055)*clamp(.37+.85*bed)
    diagonal=halo(wy-.88*wx-8+2.8*warp,0,1.15)*clamp(.47+.80*wide)
    shade=.261+.054*wide+.072*bed+.035*flat+.026*grit+.015*gravel
    shade+=.050*lip-.064*fractures-.047*diagonal
    pocket=0
    for px,py,ix,iy,v in BANKS:
        spot=(wx-px+2.6*bed)**2*ix+(wy-py+2.3*warp)**2*iy
        pocket=max(pocket,v*math.exp(-spot))
    # Mineral basins and short jagged veins, with warm bounce on adjacent stone.
    cut=math.sin(12*x+11*y+3*bed+1.6*flat)
    stain=clamp((pocket-.12)*1.09)
    quartz=clamp((pocket-.26)*2.1)*(.44+.56*halo(cut,.21,.53))
    gold=quartz*(.62+.38*halo(seam,0,.32))
    light=clamp(pocket*.29)*(.64+.36*wide)
    wall=clamp(1+d*.035,.28,1)-.13*halo(d,0,4)
    vignette=1-clamp((-d-3)/25)*.37
    shade*=wall*vignette
    return (shade*1.04+stain*.13+gold*.40+light*.23,
            shade*.985+stain*.061+gold*.225+light*.16,
            shade*.858+stain*.012+gold*.054+light*.072,1)

def veil(x,y,r,a):
    wind=.53+.45*math.sin(38*x+10*y+3*field(x,y))
    body=clamp(1-abs(x))**.45*clamp((1-abs(y)) * 2)
    return (.65+.29*wind,.39+.32*wind,1,body*(.17+.47*wind))

def mark(x,y,r,a):
    band=halo(r,.90,.049)+halo(r,.85,.11)*.32
    # Neutral source lets the renderer distinguish safe, occupied and overlapping rings.
    light=.73+.27*clamp(band)
    return (light,light,light,clamp(band+.10*clamp(1-r)))

def burst(x,y,r,a):
    gap=.52+.48*math.sin(a*17+10*r)
    arc=halo(r,.73,.11)
    dust=clamp(1-r)*clamp(.45+field(x,y))
    return (1,.93,.75,clamp(arc*(.50+.50*gap)+dust*.52))

for name,shader in (("Cave",cave),("Fissure",fissure),("Burn",burn),("Bloom",bloom),
                    ("Orb",orb),("Veil",veil),("Mark",mark),("Burst",burst)):
    save(name,shader,512 if name=="Cave" else N)

save("RoomFloor",room_floor,1024)
