local root=(arg[1] or "EncounterLab").."/"
local EL={}
for _,name in ipairs({"Simulation","WorldcoreMelee","Azhemoth","AzhemothRaid","AzhemothGuide",
    "KethrezarFight","EccutusFight","VixilathFight","GemellusFight","OracleFight",
    "ArchaedasPuzzle","ArchaedasFight","XalatathFight","WorldcoreCoop"}) do
    assert(loadfile(root..name..".lua"))("EncounterLab",EL)
end
local failed=0
local function check(label,test)
    local ok,err=pcall(test)
    if not ok then failed=failed+1 end
    print((ok and "PASS " or "FAIL ")..label.." "..(err or ""))
end
local function step(f,seconds)
    for i=1,math.floor(seconds*60+.5) do
        assert(not f.state.result,"unexpected end")
        f:Advance(1/60,{})
    end
end
local function close(x,y) return math.abs(x-y)<.0001 end
check("Azhemoth tanks physically separate the constructs and stop moving once broken",function()
    local f=EL.Azhemoth.New({seed=7123})
    local s=f.state
    s.cycle,s.eventIndex,s.aerial,s.airStart=1,2,true,0
    s.adds={{x=18,y=0,angle=0,health=1,nextBlast=90,tank=2},
        {x=-18,y=0,angle=math.pi,health=1,nextBlast=90,tank=1}}
    assert(EL.Azhemoth.Bonded(s))
    step(f,.15)
    assert(s.adds[1].x>18 and s.adds[1].health==1)
    step(f,.85)
    assert(not EL.Azhemoth.Bonded(s) and s.adds[1].health<1)
    local a=s.adds[1]
    a.health=.0101
    step(f,.05)
    assert(a.broken and a.x==s.cover[1].x)
    local x=a.x
    step(f,1)
    assert(a.x==x)
end)
check("Keth'rezar overlapping leaks cost more than two isolated impacts",function()
    local f=EL.KethrezarFight.New(2)
    local s=f.state
    s.nextOrbs=90
    s.orbs={{x=0,y=.02,own=true,speed=.08},{x=0,y=.02,own=true,speed=.08}}
    step(f,.05)
    assert(s.leaks==2 and s.player.stacks==2 and s.raidHP<100-2*5.8)
end)
check("Eccutus relief crew takes a missed beam without erasing the missed assignment",function()
    local f=EL.EccutusFight.New(2,"forge")
    local s=f.state
    step(f,6.1)
    local q=s.forge
    assert(q.ownSoaks==0 and q.cover.soaker and q.cover.soaker~=s.player and s.forgeLeaks>0)
    local first=q.cover.soaker
    step(f,7)
    assert(q.warned and q.ownSoaks==0 and q.cover.soaker and q.cover.soaker~=first)
    assert(first.stacks<=EL.EccutusFight.beamSwapStacks)
end)
check("Vixilath unclaimed companion cache adapts to a manual shell choice",function()
    local f=EL.VixilathFight.New(1)
    local s=f.state
    s.time=s.starts.prime[1]-.05
    step(f,.1)
    local a,b=unpack(s.cannons)
    s.player.x,s.player.y=a.crate.x,a.crate.y
    assert(f:Interact("amp") and b.plan=="dome" and b.cache)
    assert(s.player.ammo.kind=="amp" and not a.cache)
end)
check("Gemellus empowered Rip relocates the actual melee target and returns it",function()
    local f=EL.GemellusFight.New(9)
    local s=f.state
    s.melee=true;s.events={}
    s.player.x,s.player.y=0,.12
    s.markers={{x=.68,y=0,at=.05,r=.1,split=true,key="rip"},{x=-.7,y=0,at=.05,r=.1,split=true,key="rip"}}
    step(f,.1)
    assert(math.abs(s.boss.x)>.6 and not f:Damage())
    local x=s.boss.x
    step(f,.45)
    assert(s.boss.x*x<0)
    step(f,.45)
    assert(close(s.boss.x,0) and close(s.boss.y,.12) and f:Damage())
    s.markers={{x=.68,y=0,at=s.time,r=.1,key="rip"}}
    step(f,.1)
    assert(close(s.boss.x,0))
end)
check("Oracle NPCs wait for late conflicting bursts but respect the cast deadline",function()
    local f=EL.OracleFight.New(2,"pairs")
    local s=f.state
    step(f,1.2)
    local a
    for _,v in ipairs(s.adds) do if v.target~=s.player then a=v;break end end
    a.kickAt=s.time
    s.bursts={{wave=3-a.wave,ends=s.time+2,next=s.time+1,ticks=2}}
    step(f,.15)
    assert(a.hp>0)
    a.ends=s.time+.25
    step(f,.1)
    assert(a.hp==0)
end)
check("Oracle failed spirit disables raid throughput until the stun expires",function()
    local f=EL.OracleFight.New(5,"arator")
    local s=f.state
    s.events={}
    s.adds={{x=s.boss.x,y=s.boss.y,role="memory",hp=1,born=s.time,heal=0}}
    step(f,.05)
    local hp,raid=s.bossHP,s.raidHP
    s.nextWhisper=s.time+60
    step(f,1)
    assert(s.controlLoss=="memory" and s.bossHP==hp and s.raidHP==raid)
    step(f,19.5)
    assert(s.bossHP<hp and s.raidHP>raid)
end)
check("Archaedas free helpers take over a star carrier's Mass",function()
    local f=EL.ArchaedasFight.New(13,"mass")
    local s=f.state
    step(f,6)
    s.events={};s.lanes={}
    local m=s.masses[1]
    m.x,m.y,m.expected=.54,0,s.time+4
    s.marks={{kind="otherStar",assigned=3,tx=.3,ty=.65,ends=s.time+8}}
    step(f,.1)
    assert(s.raid[3].task=="star" and s.raid[7].soakTarget==m)
end)
check("Xal'atath a reachable backup catches a fragment when the runner is occupied",function()
    local f=EL.XalatathFight.New(4,"infinity")
    local s=f.state
    step(f,2.2)
    local q=assert(s.black)
    q.spawn=q.ends
    s.player.x,s.player.y=-.7,0
    local a={key="shred",x=q.x+.46,y=q.y,aim=q,own=false,runner=s.raid[5]}
    s.adds[#s.adds+1]=a
    local backup=s.raid[6]
    a.runner.x,a.runner.y=-.7,0
    a.runner.catchAt={x=a.x,y=a.y}
    backup.x,backup.y=a.x,a.y
    step(f,.05)
    assert(a.deadAt and backup.shredStacks==1 and not s.raid[5].catchAt and s.shield==0)
end)
local W=EL.WorldcoreCoop
local function duo(f,g,id)
    local a,b=f.state,g.state
    W.Attach(a,id,1,2)
    W.Attach(b,id,2,2)
    return a,b
end
local function packet(s)
    local wire=assert(W.Pack(s.team,s.time))
    assert(#wire<=72)
    return assert(W.Unpack(wire))
end
check("Vixilath damage is cumulative per target and per sender, even with dropped packets",function()
    local f,g=EL.VixilathFight.New(4),EL.VixilathFight.New(4)
    local a,b=duo(f,g,"vixilath")
    for _,v in ipairs({f,g}) do
        local s=v.state
        s.events={{key="wing",index=2,at=0}}
        step(v,.1)
        s.player.x,s.player.y=s.adds[1].x,s.adds[1].y
    end
    local hp=a.adds[1].hp
    assert(g:Damage())
    local old=packet(b)
    step(g,.6)
    assert(g:Damage())
    local latest=packet(b)
    W.ApplyBoard(a,2,latest)
    assert(close(a.adds[1].hp,hp-26))
    W.ApplyBoard(a,2,old);W.ApplyBoard(a,2,latest)
    assert(close(a.adds[1].hp,hp-26) and a.bossHP>99)
    assert(not W.Unpack(string.rep("1",73)) and not W.Unpack("2,-3/") and not W.Unpack("999,99999999/"))
end)
check("Keth'rezar drops are shared once and only on their own pull clock",function()
    local f,g=EL.KethrezarFight.New(5),EL.KethrezarFight.New(5)
    local a,b=duo(f,g,"kethrezar")
    local p=b.player
    p.stacks,p.dropAt,p.nextDot,p.x,p.y=3,.05,1,.65,0
    step(g,.1);step(f,.1)
    local v=packet(b)
    W.ApplyBoard(a,2,v);W.ApplyBoard(a,2,v)
    assert(#a.pools==1 and close(a.pools[1].x,.65) and close(a.pools[1].full,b.pools[1].full))
    a.player.x,a.player.y=.65,0
    step(f,1.6)
    assert(a.player.activePool==a.pools[1])
end)
check("Oracle assigns distinct links and transmits only a player's own kick",function()
    local f,g=EL.OracleFight.New(5),EL.OracleFight.New(5)
    local a,b=duo(f,g,"oracle")
    for _,v in ipairs({f,g}) do
        v.state.events={{key="phantom",at=.05,n=1}}
        step(v,.1)
    end
    local x,y=assert(a.devourLink),assert(b.devourLink)
    assert(x.slot~=y.slot and x.wave==y.wave and x.target==a.player and y.target==b.player)
    b.player.x,b.player.y=y.x,y.y
    assert(g:Kick())
    local frame=packet(b)
    W.ApplyBoard(a,2,frame)
    assert(a.adds[y.slot].hp==0 and a.devourLink==x and #a.bursts==1)
    W.ApplyBoard(a,2,frame)
    assert(#a.bursts==1 and x.hp>0)
end)
check("Azhemoth peers can finish a construct for cover but cannot bypass Bond",function()
    local f=EL.Azhemoth.New({seed=17})
    local s=f.state
    W.Attach(s,"azhemoth",1,2)
    s.aerial,s.cycle=true,1
    s.adds={{x=24,y=0,health=.10,angle=0},{x=-14,y=0,health=1,angle=math.pi}}
    local msg=assert(W.Unpack("11,950;/"))
    W.ApplyBoard(s,2,msg)
    assert(s.adds[1].health==.1)
    s.adds[2].x=-24
    W.ApplyBoard(s,2,assert(W.Unpack("11,1900;/")))
    assert(s.adds[1].broken and #s.cover==1)
end)
check("Eccutus partners steer the same Staff, each at their own point",function()
    local f,g=EL.EccutusFight.New(8,"staff4"),EL.EccutusFight.New(8,"staff4")
    local a,b=duo(f,g,"eccutus")
    step(f,26.3);step(g,26.3)
    a.player.x,a.player.y=-.3,.28
    b.player.x,b.player.y=.5,.15
    a.team.peers[2]=b.player;b.team.peers[1]=a.player
    step(f,.05);step(g,.05)
    local q,z=a.weapon,b.weapon
    assert(q.own and z.own and q.goal==q.goals[1] and z.goal==z.goals[2])
    assert(close(q.center.x,z.center.x) and close(q.center.y,z.center.y))
    assert(q.people[2]==b.player and z.people[1]==a.player)
end)
check("Gemellus peers damage the same pool through different copies",function()
    local f,g=EL.GemellusFight.New(3),EL.GemellusFight.New(3)
    local a,b=duo(f,g,"gemellus")
    for _,v in ipairs({f,g}) do
        v.state.events={{key="mercurial",at=.05}}
        step(v,.1)
    end
    local pool=a.adds[1].pool
    local hp=pool.hp
    b.player.x,b.player.y=b.adds[1].x,b.adds[1].y
    assert(g:Damage())
    W.ApplyBoard(a,2,packet(b))
    assert(close(pool.hp,hp-12) and a.adds[1].hp==pool.hp)
end)
check("Archaedas counts partners physically pulling down a Mass",function()
    local f=EL.ArchaedasFight.New(4,"mass")
    local s=f.state
    step(f,6)
    W.Attach(s,"archaedas",1,2)
    local m=s.masses[2]
    m.born=s.time;m.x,m.y=.55,-.64
    s.player.x,s.player.y=.35,.65
    s.team.peers[2]={x=m.x,y=m.y}
    step(f,.05)
    assert(m.rate>.12 and m.soaking and not m.playerSoaking)
    s.team.peers[2]=nil;step(f,.05)
    assert(close(m.rate,.018))
end)
check("Xal'atath memory damage crosses gates but never skips entry",function()
    local f=EL.XalatathFight.New(7)
    local s=f.state
    W.Attach(s,"xalatath",1,2)
    s.phase=2;s.memoryHP=100
    local msg=assert(W.Unpack("1,245;/"))
    W.ApplyBoard(s,2,msg)
    assert(s.memoryHP==100)
    s.player.subrealm=true
    W.ApplyBoard(s,2,assert(W.Unpack("1,490;/")))
    assert(close(s.memoryHP,97.55) and s.bossHP==100)
end)
check("Vixilath counts a player only once and accepts only the host's resolved Miasma",function()
    local f,g=EL.VixilathFight.New(4),EL.VixilathFight.New(4)
    local a,b=duo(f,g,"vixilath")
    for _,s in ipairs({a,b}) do
        s.player.x,s.player.y=0,.4
        for i,v in ipairs(s.raid) do v.x,v.y=(i<=3 and 0 or .6),.4 end
        s.coopActors={[3]={x=0,y=.4}}
        s.soak={target=s.player,x=0,y=.4,r=.15,ends=.01,own=true}
    end
    a.team.peers[2]=b.player
    step(f,.05);step(g,.05)
    assert(close(a.pools[1].cap,.14))
    local msg=packet(a)
    b.pools[1].x=.3
    W.ApplyBoard(b,2,msg)
    assert(b.pools[1].x==.3)
    W.ApplyBoard(b,1,msg)
    assert(close(b.pools[1].x,0) and close(b.pools[1].cap,.14))
end)
check("Paused and stale peers cannot contribute or replay hits when they return",function()
    local f=EL.XalatathFight.New(7)
    local s=f.state
    W.Attach(s,"xalatath",1,2)
    s.phase=2;s.memoryHP=100;s.player.subrealm=true
    local r={at=1,hp=100,paused=true,x=0,y=0,board=assert(W.Unpack("1,245;/"))}
    local c={Remote=function() return r end}
    W.UpdateTeam(c,s,1)
    assert(not s.team.peers[2] and s.memoryHP==100)
    r.paused=false
    W.UpdateTeam(c,s,3)
    assert(not s.team.peers[2] and s.memoryHP==100)
    r.at=3
    W.UpdateTeam(c,s,3);W.UpdateTeam(c,s,3.5)
    assert(s.team.peers[2]==r and close(s.memoryHP,97.55))
end)
check("Gemellus cleave reaches six stars on one shared attack, once",function()
    local f,g=EL.GemellusFight.New(3),EL.GemellusFight.New(3)
    local a,b=duo(f,g,"gemellus")
    for _,s in ipairs({a,b}) do
        s.player.x,s.player.y=0,.1
        for i=1,6 do s.adds[i]={role="minor",x=.01*i,y=.1,hp=25,netKey=100+i} end
    end
    a.team.peers[2]=b.player
    assert(g:Damage())
    local msg=packet(b)
    assert(#msg==1 and msg[1].key==101)
    W.ApplyBoard(a,2,msg);W.ApplyBoard(a,2,msg)
    for i,x in ipairs(a.adds) do assert(x.hp<25 and close(x.hp,b.adds[i].hp)) end
end)
check("Archaedas applies the receiving construct's shield before shared damage",function()
    local s=EL.ArchaedasFight.New(4).state
    W.Attach(s,"archaedas",1,2)
    local add={kind="warder",wave=2,slot=1,hp=100,shield=true,x=.95,y=.95}
    s.adds={add}
    W.ApplyBoard(s,2,assert(W.Unpack("21,100;/")))
    assert(close(add.hp,99.71))
    add.shield=false
    W.ApplyBoard(s,2,assert(W.Unpack("21,200;/")))
    assert(close(add.hp,70.71))
end)
assert(failed==0,failed.." raid decision tests failed")
