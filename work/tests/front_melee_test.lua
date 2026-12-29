local root=(arg and arg[1] or "EncounterLab").."/"
local EL={}
for _,name in ipairs({"Namespace","WorldcoreMelee","Simulation","Azhemoth","AzhemothRaid",
                       "KethrezarFight","EccutusFight","VixilathFight"}) do
    assert(loadfile(root..name..".lua"))("EncounterLab",EL)
end
local A,K,E,V=EL.Azhemoth,EL.KethrezarFight,EL.EccutusFight,EL.VixilathFight
local function hit(f)
    if f.state.scenario=="azhemoth" then return A.Shoot(f) end
    return f:Damage()
end
local function hp(s) return s.bossHealth or s.bossHP end
local function place(p,t,d) p.x,p.y=t.x+d,t.y end
for _,kind in ipairs({A,K,E,V}) do
    local function new() return kind.New(kind==A and {seed=23} or 23) end
    local ranged=new()
    assert(hit(ranged),"ranged opener must still work")
    local f=new()
    local s=f.state
    s.melee=true
    local target,reach=kind.MeleeTarget(s)
    assert(target==s.boss and reach>0,"ground boss should be targetable")
    local before,ready,shots=hp(s),s.nextShot or s.shotReady,s.playerShots or s.shotCount
    place(s.player,target,reach+.001)
    assert(not hit(f) and hp(s)==before,"out of reach")
    assert((s.nextShot or s.shotReady)==ready and (s.playerShots or s.shotCount)==shots,"miss spent cooldown")
    place(s.player,target,reach-.001)
    assert(hit(f) and hp(s)<before,"in reach")
    assert(not hit(f),"normal cooldown still applies")
end
do
    local f=A.New({seed=17})
    local s=f.state
    s.melee,s.aerial=true,true
    place(s.player,s.boss,0)
    assert(not A.MeleeTarget(s) and not hit(f),"flying boss cannot be hit")
    local add={x=4,y=0,health=.08,angle=0}
    local other={x=-40,y=0,health=1,angle=math.pi} -- outside Resonant Bond
    local shard={x=3,y=0,health=.2}
    s.adds,s.shardlings={add,other},{shard}
    assert(A.MeleeTarget(s)==shard and A.Target(s)==shard and hit(f) and #s.shardlings==0,"fixate first")
    s.time=s.shotReady
    assert(A.MeleeTarget(s)==add and hit(f) and add.broken and #s.cover==1,"finish a reachable add")
    s.time=s.shotReady
    assert(A.MeleeTarget(s)==other and not hit(f),"no hit on far add or broken shell")
    other.broken=true
    assert(not A.MeleeTarget(s) and not hit(f),"no stale shell target")
end
do
    local f=K.New(17)
    local s=f.state
    s.melee=true
    for _=1,171 do f:Advance(.1,{}) end
    assert(s.domain.active and not s.player.inside and not K.MeleeTarget(s) and not hit(f),"outside assignment")
end
do
    local f=K.New(17,"final")
    local s=f.state
    s.melee=true
    f:Advance(.25,{})
    f:Advance(.25,{})
    place(s.player,s.boss,0)
    assert(s.boss.hidden and not K.MeleeTarget(s) and not hit(f),"no hit during the shift")
    f:Advance(.25,{})
    f:Advance(.25,{})
    place(s.player,s.boss,.1)
    assert(K.MeleeTarget(s)==s.boss and hit(f),"reacquire after the shift")
end
do
    local f=V.New(17)
    local s=f.state
    s.melee=true
    place(s.player,s.boss,.1)
    local distant={x=.4,y=.67,hp=85,kind="wing"}
    local wing={x=.1,y=.68,hp=10,kind="wing",cast="spit",selfKick=true}
    s.adds={distant,wing}
    assert(V.MeleeTarget(s)==wing and hit(f) and wing.hp==0 and s.shotTarget==wing,"hit the reachable cast")
    s.time=s.nextShot
    assert(V.MeleeTarget(s)==s.boss and hit(f) and s.shotTarget==s.boss and distant.hp==85,"retarget boss")
    s.time=s.nextShot
    local bug={x=.12,y=.67,hp=35,kind="bug",cast="leap",selfControl=true}
    s.adds={distant,bug}
    assert(V.MeleeTarget(s)==bug and hit(f) and bug.hp==22,"hit the burrower that targets you")
    s.time=s.nextShot
    s.player.stunnedUntil=s.time+1
    assert(not hit(f),"stun prevents attack")
end
print("PASS Worldcore melee 1-4: reach, cooldown, add priority, flight, shift and ranged openers")
