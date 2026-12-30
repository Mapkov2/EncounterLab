"""Bake original Worldcore surfaces and silhouettes. Offline only, requires NumPy.

Run py -3.13 work/make_worldcore_art.py from the repository root.
Coordinates run from -1 to 1 with north at the top. All distance fields use
room-relative units, so the bevels do not depend on camera distance or UI scale.
"""
from pathlib import Path
import math
import struct
import numpy as np

MEDIA = Path(__file__).parent / "EncounterLab" / "Media"
N = 1024
pi, sin, cos, exp = np.pi, np.sin, np.cos, np.exp
gold, brass, steel = (175, 129, 65), (116, 85, 49), (82, 102, 120)
axis = (np.arange(N, dtype=np.float32)+.5)*2/N-1
x, y = np.meshgrid(axis, axis)
r, a = np.hypot(x, y), np.arctan2(y, x)


def save(name, rgb, alpha=1):
    h, w = rgb.shape[:2]
    frame = np.empty((h, w, 4), dtype=np.uint8)
    frame[..., :3] = np.clip(rgb[..., ::-1]+.5, 0, 255)
    frame[..., 3] = np.clip(alpha*255+.5, 0, 255)
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 40)
    path = MEDIA / (name+".tga")
    path.write_bytes(header+frame.tobytes())
    print(path.name, w, h, flush=True)


def sat(t):
    return np.clip(t, 0, 1)


def band(d, w, feather=.002):
    return sat((w-abs(d))/feather+.5)


def bell(d, w):
    return exp(-(d/w)**2)


def fold(angle, n):
    return (angle+pi/n) % (2*pi/n)-pi/n


def local(n, angle=a):
    u = fold(angle, n)
    return r*cos(u), abs(r*sin(u))


def noise(n, seed):
    """Value noise with repeatable, continuously interpolated lattice values."""
    f = (axis+1)*(n/2)
    k = np.floor(f).astype(int)
    t = f-k.astype(np.float32)
    t *= t*(3-2*t)
    g = np.random.default_rng(seed).standard_normal((n+1, n+1), dtype=np.float32)
    z = g[:, k]*(1-t)+g[:, k+1]*t
    return z[k]*(1-t[:, None])+z[k+1]*t[:, None]


grain = noise(610, 3)
cloud = noise(9, 6)*.44+noise(24, 21)*.28+noise(69, 19)*.18+noise(181, 31)*.10
stone = 1+cloud*.114+grain*.035+.020*sin(x*238+y*81+cloud*8)
polish = np.clip(.83+.14*cos(a*3+1.6)+.10*sin(a*7)+.09*cloud+.025*grain, .57, 1.24)


class Surface:
    def __init__(self, base):
        self.rgb = np.empty((N, N, 3), dtype=np.float32)
        self.rgb[:] = base
        self.height = np.zeros_like(r)
        self.light = np.zeros_like(self.rgb)
        self.alpha = 1

    def coat(self, mask, color, height=0):
        m = mask.astype(np.float32, copy=False)
        if height:
            self.height += m*height
        for i, v in enumerate(color):
            self.rgb[..., i] += (v-self.rgb[..., i])*m

    def shine(self, mask, color):
        for i, v in enumerate(color):
            self.light[..., i] += mask*v

    def rail(self, distance, width, tint=brass, mask=1, lift=1):
        inset = band(distance, width+.004, .004)*mask
        self.coat(inset, (24, 22, 32), -.65)
        body = band(distance, width, .004)*mask
        self.coat(body, [v*polish for v in tint], 1.65*lift)
        if width >= .009:
            self.shine(band(abs(distance)-width*.64, .0013)*mask, (28, 22, 14))

    def gems(self, n, radius, size, tint, offset=0):
        u, v = local(n, a+offset)
        shape = abs(u-radius)+v*1.35
        self.rail(shape, size+.009, gold)
        self.coat(band(shape, size), (29, 38, 57), -.8)
        self.shine(band(shape, size*.78)*(.76+.23*sin((u-v)*120))+
                   .26*bell(shape, size*1.9), tint)

    def finish(self, name):
        # Directional highlights on recessed joints and burnished metal.
        gy, gx = np.gradient(self.height)
        l = np.clip((gx*.85+gy)*.46, -.44, .54)
        color = self.rgb*(stone+l)[..., None]+self.light
        save(name, color, self.alpha)


def azhemoth():
    # Match the irregular collision outline in Azhemoth.lua, including its
    # asymmetric SE corner. The renderer spans 200 yards for this room.
    outline = [(372,251),(403,253),(414,266),(420,283),(433,294),(439,308),
               (435,319),(427,329),(420,336),(415,350),(417,364),(406,366),
               (395,356),(384,362),(370,356),(356,351),(347,340),(346,327),
               (339,321),(336,309),(342,296),(341,286),(349,274),(359,263)]
    border = [((u-386)*.01161, (v-306)*.01161) for u, v in outline]
    inside = np.zeros_like(x, dtype=bool)
    edge = np.ones_like(x)
    for (u,v),(q,w) in zip(border, border[1:]+border[:1]):
        dx, dy = q-u, w-v
        if dy:
            inside ^= ((v>y)!=(w>y)) & (x<u+(y-v)*dx/dy)
        t = sat(((x-u)*dx+(y-v)*dy)/(dx*dx+dy*dy))
        edge = np.minimum(edge, np.hypot(x-u-t*dx, y-v-t*dy))
    ground = np.where(inside, edge, -edge)
    s = Surface((66, 62, 58))
    # Fractured basalt. Voronoi ridges bend in the same mineral field as the veins.
    u, v = x*19+.23*cloud, y*24+.16*noise(17, 91)
    ix, iy = np.floor(u), np.floor(v)
    first, second = np.full_like(r, 10), np.full_like(r, 10)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            cx, cy = ix+i, iy+j
            d = (cx+.5+.39*sin(cx*41+cy*13)-u)**2+(cy+.5+.37*cos(cx*17-cy*53)-v)**2
            second = np.minimum(second, np.maximum(first, d))
            first = np.minimum(first, d)
    crack = bell(second-first, .065)*sat(.55+cloud*.6)
    s.height += (cloud*.6+noise(100, 8)*.21-crack)*(.67+sat(.19-ground)*4)
    s.coat(crack*.54, (20, 19, 27))
    s.shine(sat(noise(21, 43)+.4)*.43, (21, 29, 36))
    ore = np.zeros_like(r)
    for u,v in [(346,309),(432,305),(412,272),(415,345),(379,357),(357,344)]:
        ore += bell(np.hypot(x-(u-386)*.01161+.025*cloud, y-(v-306)*.01161), .093)
    s.coat(sat(ore*.62), (141, 91, 47))
    s.shine(ore*(.47+1.5*crack+bell(first, .07)*.67), (118, 79, 24))
    s.shine(sat(noise(250,44)-1.4)*sat(ore*3), (188,157,83))
    s.coat(sat((-ground-.012-cloud*.038)/.13), (11, 12, 17))
    s.light *= sat((ground+.095)/.11)[...,None]
    s.finish("AzhemothRoomFloor")


def kethrezar():
    s = Surface((97, 82, 110))
    s.coat(r>.707, (70, 60, 88))
    s.coat(r>.924, (32, 27, 55))
    s.coat(r>1, (14, 12, 32))
    s.coat(band(r-.632,.045), (144, 124, 149), 1)
    for radius, w in [(.197,.006),(.563,.006),(.578,.005),(.692,.012),(.923,.009)]:
        s.rail(r-radius,w,gold)
    u,v = local(8)
    s.rail(v, .002, (86,69,99), (r>.203)&(r<.551), .43)
    s.rail(abs(u-.815)+.55*v-.121,.005,(145,109,91), (r>.712)&(r<.91))
    s.rail(abs(abs(x)-abs(y))-.018, .008, gold, (r>.711)&(r<.93))
    # Incised glyphs alternate fork, lozenge and broken chevron shapes.
    u,v = local(40)
    h = u-.634
    glyph = np.minimum(abs(abs(h)+v-.024), abs(v-.006))
    s.coat(band(glyph,.0026)*(abs(h)<.029)*(v<.029), (52, 42, 68), -.58)
    s.shine(bell(r-.57,.012), (30,23,44))
    s.gems(8,.846,.024,(125,130,213))
    s.finish("KethrezarFloor")


def eccutus():
    s = Surface((47,64,76))
    s.coat(r>.78, (29,45,57))
    s.coat(band(r-.85,.026), (82,79,62))
    u,v = local(32)
    s.coat((v<.009)&(r>.79)&(r<.89), (12,25,32), -.68)
    s.rail(abs(x)-.643,.024,brass,r<.975)
    s.rail(abs(y+.02)-.552,.016,brass,abs(x)<.74)
    s.rail(x,.063,brass,(r>.22)&(r<.98))
    s.rail(abs(x)-.045,.004,gold,(r>.245)&(r<.97))
    s.coat((abs(x)<.03)&(r>.24)&(r<.96)&(cos(y*135)>.63),(54,48,48),-.7)
    for radius,w in [(.24,.012),(.612,.008),(.778,.008),(.90,.024),(.948,.009)]:
        s.rail(r-radius,w,gold if radius<.7 else brass)
    u,v = local(8)
    track = abs(u-.461)+abs(v-.126)*.57-.146
    s.rail(track,.003,(111,117,107),(v>.02)&(r<.61))
    s.shine(bell(r-.903,.006)*(abs(sin(a*8+.4))>.26)+.83*bell(r-.24,.005),(178,134,54))
    s.shine(bell(r-.24,.04)*.26+bell(r-.903,.034)*.24,(132,75,27))
    s.gems(8,.70,.026,(75,175,219),pi/8)
    s.coat(r>1,(14,19,23))
    s.finish("EccutusFloor")


def vixilath():
    s = Surface((160,142,116))
    v = (y+.2) % .4-.2
    u = abs(x)
    s.coat(u>.66, (110,91, 70))
    s.coat(u>.897, (68,72,78))
    s.rail(u-.826,.026,gold)
    s.rail(u-.664,.009,brass)
    s.rail(u-.974,.013,brass)
    s.rail(u-.60,.004,(160,126,78))
    s.rail(v,.005,(138,115,91),u<.805,.6)
    s.coat(band(x,.003)*(abs(v)>.04), (113,94,83),-.38)
    # Bronze expansion splices with paired bevels and recessed sapphire lenses.
    s.rail(abs(v)-.145+.034*sat((u-.35)/.21),.003,(135,111,85), (u>.09)&(u<.59))
    s.coat((u>.865)&(u<.956)&(sin(y*103)>.1),(40,47,54),-.7)
    s.rail(u-.916,.006,steel)
    d = np.hypot(u-.742, v*1.91)
    s.rail(d,.061,gold)
    s.coat(band(d,.039), (23,48,63),-1)
    s.shine(bell(d,.025)+bell(d,.079)*.24, (82,145,176))
    s.coat(band(np.hypot(u-.548,v*1.91),.015), brass, .84)
    s.coat(band(abs(v)-.033,.004)*(u<.132-.85*abs(v)), (171,136,82),.46)
    s.finish("VixilathBridge")


def gemellus():
    s = Surface((66,42,96))
    s.coat(r>.58,(38,27,64))
    s.coat(band(r-.775,.084),(82,55,104),.3)
    s.coat(band(r-.86,.022),(111,75,127),.7)
    silver=(156,127,173)
    for radius,w in [(.53,.007),(.557,.017),(.676,.009),(.86,.011),(.942,.018)]:
        s.rail(r-radius,w,silver)
    u,v = local(8,a+pi/8)
    d=np.hypot(u-1.10,v)
    s.rail(d-.466,.021,(91,70,113),(r>.57)&(r<.936))
    s.rail(d-.448,.005,silver,(r>.57)&(r<.936))
    s.rail(v,.013,(110,78,130),(r>.545)&(r<.945))
    s.shine((bell(r-.558,.007)+.32*bell(r-.55,.04))*(v>.03), (148,99,174))
    s.shine(bell(r-.939,.005), (98,69,117))
    s.coat(band(r-.314-.062*cos(8*a),.0025), (86,61,113),-.32)
    s.gems(8,.786,.034,(251,156,71))
    s.coat(r>.979,(11,13,31))
    s.finish("GemellusFloor")


def oracle():
    s = Surface((25,40,58))
    s.coat(r<.405,(105,78,64))
    u,v = local(8)
    s.rail(v,.003,(120,90,64),(r>.095)&(r<.396),.46)
    s.rail(v,.009,steel,(r>.46)&(r<.94))
    s.rail(u-.755+v*.78,.006,(76,104,121),(v>.04)&(r>.5))
    for radius,w in [(.39,.009),(.419,.016),(.493,.006),(.91,.011),(.954,.014)]:
        s.rail(r-radius,w,gold if radius<.5 else steel)
    u,v = local(4)
    s.rail(v-.114,.006,steel,(u>.624)&(r<.93))
    s.rail(abs(u-.804)+v-.15,.009,brass,(u>.59)&(r<.943))
    s.shine(bell(r-.418,.01)+.4*bell(r-.42,.045),(206,134,85))
    s.shine((bell(r-.924,.004)+.27*bell(r-.922,.05))*(v>.11),(71,115,157))
    s.gems(4,.798,.061,(235,155,71))
    s.alpha=sat((.975-r)*520)
    s.finish("OracleFloor")


def archaedas():
    s = Surface((138,121,82))
    s.coat(r>.69,(46,65,68))
    s.coat(r<.296,(37,65,72))
    s.coat(band(r-.795,.039),(72,81,75))
    s.coat(band(r-.895,.024),(93,83,60))
    u,v=local(16)
    s.coat((v<.005)&(r>.292)&(r<.937),(58,51,43),-.67)
    s.rail(v-.015,.0025,(183,145,86),(r>.317)&(r<.674),.4)
    for radius,w in [(.062,.011),(.192,.01),(.24,.009),(.269,.019),(.302,.009),
                     (.69,.017),(.737,.006),(.848,.008),(.924,.019),(.964,.009)]:
        s.rail(r-radius,w,gold)
    s.rail(abs(u-.797)+v*.31-.045,.003,(135,122,87),(r>.745)&(r<.843))
    s.rail(r-.518,.002,(165,135,83),v>.025,.32)
    s.gems(16,.793,.02,(73,138,151))
    s.shine(.65*bell(r-.266,.009)+.49*bell(r-.688,.004),(177,115,40))
    s.alpha=sat((1.087-r)*12)
    s.finish("ArchaedasFloor")


def xalatath():
    s = Surface((36,24,57))
    # Two families of sweeping ribs meet in a seven-pointed vault.
    s.shine(bell(sin(6*x+8*y+sin(11*r)+cloud*.30),.45)*.64,(17,14,39))
    s.coat(band(r-.817,.069),(43,27,66))
    for radius,w in [(.23,.005),(.4,.004),(.57,.007),(.637,.005),
                     (.82,.009),(.91,.005),(.954,.013)]:
        s.rail(r-radius,w,(87,64,118))
    for sign in (-1,1):
        u,v=local(7,a+sign*(r-.48)*.84)
        s.rail(v,.008,(73,55,103),(r>.39)&(r<.948))
        s.shine(bell(v,.0027)*sat((r-.4)*6)*(r<.932), (39,35,85))
    s.gems(7,.862,.027,(187,108,222))
    s.shine((noise(974,74)>3.34)*(r>.4),(109,104,174))
    s.alpha=sat((.974-r)*512)
    s.finish("XalatathFloor")


def props():
    """Eight distinct exterior structures in one atlas, with an inset UV gutter."""
    colors=[(255,168,61),(153,109,245),(80,202,234),(117,196,217),
            (232,153,242),(253,185,95),(94,189,201),(162,89,237)]
    k=(np.arange(256,dtype=np.float32)+.5)/256
    X,H=np.meshgrid(k*2-1,1-k)
    U=abs(X)
    atlas=np.zeros((512,1024,3),np.float32)
    alpha=np.zeros((512,1024),np.float32)
    for i, c in enumerate(colors):
        # Shard cluster, split arch, kiln, buttress, astrolabe, reliquary, fluted tower, spines.
        crown=[.95-abs(X+.13)*.75+.13*cos(13*X),.93-U*.52,
               .87-.18*(U>.45)-.21*(U>.77),.98-.61*U,
               .78+.15*cos(X*4),.96-U*.44,.95-.25*(U>.34)-.06*(U>.61),
               .92-.62*abs(U-.38)+.09*cos(19*U)][i]
        j=U+.085*sin(H*5+i)
        if i==0: j=abs(X+.29*H-.07)
        if i==7: j=abs(U-.48+.26*sin(H*4))
        opaque=(H<crown)&(j<.82-.24*H)
        if i==1: opaque &= (U>.196)|(H>.72-U*.76)
        if i==4: opaque=((abs(np.hypot(X*.61,H-.58)-.31)<.042)|(U<.076)|(H<.26-.16*U))&(U<.81)
        windows=bell(j-.24,.038)*sat((H-.21)*14)
        lens=np.hypot(X*.7,H-.54)
        bevel=band(j-.45,.027)+band(H-crown+.07,.019)
        if i in (0,7):
            bevel=band(j-.09,.02)+band(j-.29,.028)
            windows=bell(j-.32,.145)*H
        color=(.15+.09*cos(j*20)+.1*(X<0)+.07*sin(33*H))*(.36+H)
        hot=(.66*windows+.45*bell(lens-.121,.013)+.8*bell(lens,.069)+.36*bevel)
        tile=(slice(i//4*256,i//4*256+256),slice(i%4*256,i%4*256+256))
        atlas[tile]=color[...,None]*np.array((130,134,166))+hot[...,None]*np.array(c)
        alpha[tile]=opaque*sat(H*9)*sat((.985-H)*45)*sat((.94-U)*23)
    save("WorldcoreSpire",atlas,alpha)
    k=(np.arange(128,dtype=np.float32)+.5)/64-1
    u,v=np.meshgrid(k,k)
    d=np.hypot(u,v)
    save("WorldcoreShadow",np.zeros((128,128,3),np.float32),(.62*bell(d,.28)+.45*bell(d,.60))*sat((1-d)*5))


def company():
    """Four backlit stand-ins for the compact co-op markers beyond native slots."""
    # Work in model space at 4x resolution. Downsample premultiplied colours
    # to retain the one-pixel highlight along a shoulder at normal UI sizes.
    k = (np.arange(512, dtype=np.float32)+.5)/256-1
    x, y = np.meshgrid(k, -k)
    u = abs(x)
    sheet = np.zeros((128,512,3), np.float32)
    alpha = np.zeros((128,512), np.float32)
    for i in range(4):
        ink = np.zeros_like(x)

        def plate(mask, value):
            ink[mask] = np.broadcast_to(value, x.shape)[mask]

        def oval(cx, cy, w, h):
            return ((x-cx)/w)**2+((y-cy)/h)**2 < 1

        # Greaves with flared boots, then the cloak and layered breastplate.
        leg = abs(u-(.153-.125*y))
        plate((leg<.121)&(y<-.11)&(y>-.83), 89+54*(x<0))
        plate((abs(u-.29)<.164)&(y<-.73)&(y>-.87), 123)
        plate((leg<.121)&(y<-.51)&(y>-.57), 236)
        edge = [.27,.38,.30,.34][i]-.17*y
        plate((u<edge)&(y<.38)&(y>[-.32,-.78,-.46,-.62][i]+.19*u), 56+91*bell(u-edge+.05,.041))
        plate((u<.29+.17*y)&(y<.48)&(y>-.23+.29*u), 145+70*(x<0))
        plate((u<.29)&(abs(y+.12-.43*u)<.039), 249)
        plate((u<.105)&(abs(y-.17)+u<.14), 255)
        # Wing, round, blade and pointed pauldrons.
        shoulder = abs(u-.395)
        plate((shoulder<.118)&(y>-.17)&(y<.37), 110)
        top = [.51+.16*u,.57-.99*shoulder,.41+.37*u,.62-.55*shoulder][i]
        plate((shoulder<.23)&(y<top)&(y>.17+.7*shoulder), 214-69*(x>0))
        plate((shoulder<.24)&(y<top)&(y>top-.069), 255)
        if i==0:
            plate(oval(.48,-.035,.25,.35), 237)
            plate(oval(.48,-.035,.20,.30), 100+69*(x<.48))
            plate((abs(x-.48)+abs(y+.035)*.59)<.11, 255)
        if i==2:
            plate((abs(x+.60)<.041)&(abs(y)<.76), 184)
            plate((abs(x+.60)<.115)&(y>.43)&(y<.88-2*abs(x+.60)), 252)
            plate(oval(.41,-.04,.21,.18), 208)
        if i in (1,3):
            plate((abs(x-.625+.12*y)<.039)&(abs(y)<.79), 210)
            plate(abs(x-.535)+abs(y-.67)*.71<.155, 255)
        if i==3:
            plate((u>.14)&(u<.36)&(y<.94)&(y>.58)&(abs(y-.46-u*1.29)<.12), 234)
        plate(oval(0,.61,.233,.271), 105+114*(x<0))
        plate((u<.237)&(abs(y-.65+.23*u)<.047), 255)
        plate((u<.172)&(abs(y-.55+.21*u)<.055), 37)
        plate((u<.034)&(y>.41)&(y<.78), 249)
        # Separate the figure from both light and dark floors.
        mask = ink>0
        rim = mask.copy()
        for d in (-12,12):
            rim |= np.roll(mask,d,axis=0) | np.roll(mask,d,axis=1)
        ink[rim & ~mask] = 15
        tile = slice(128*i,128*(i+1))
        a = rim.reshape(128,4,128,4).mean(axis=(1,3))
        value = ink.reshape(128,4,128,4).mean(axis=(1,3))/np.maximum(a,.001)
        sheet[:,tile] = value[...,None]
        alpha[:,tile] = a
    save("WorldcoreCompany",sheet,alpha)


if __name__=="__main__":
    for draw in (azhemoth,kethrezar,eccutus,vixilath,gemellus,oracle,archaedas,xalatath,props,company):
        draw()
