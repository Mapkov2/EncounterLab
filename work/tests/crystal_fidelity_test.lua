-- Position, timing and concurrent mechanic regressions. Use the actual encounter step.
local base=arg[1] or "EncounterLab"
local EL={}
for _,name in ipairs({"WorldcoreMelee","Simulation","Azhemoth","AzhemothRaid","AzhemothGuide","KethrezarFight"}) do
    assert(loadfile(base.."/"..name..".lua"))("EncounterLab",EL)
end
local A,K=EL.Azhemoth,EL.KethrezarFight
local failures=0
local function check(label,test)
    local ok,err=pcall(test)
    if not ok then failures=failures+1 end
    print((ok and "PASS " or "FAIL ")..label..(ok and "" or " "..err))
end
local function close(x,y) assert(math.abs(x-y)<1e-6) end
local function step(f,seconds)
    for i=1,math.floor(seconds*60+.5) do f:Advance(1/60,{}) end
end
check("Azhemoth: first contact wins, independently of wall insertion order",function()
    local s={ranged=true,wallCrystals={{x=40,y=0},{x=18,y=0}},shots={{x=0,y=0,own=true}}}
    local _,x,_,t=A.SlingConflict(s,50,0)
    close(x,18);close(t,(18-2.8)/50)
    s.shots[2]={x=20,y=0,ex=-30,ey=0}
    local reason,x,y,t=A.SlingConflict(s,50,0)
    assert(reason=="Sling crossed another crystal's path")
    close(t,(20-2.6)/100);close(x,t*50);close(y,0)
    local marker=A.New({seed=7123}).state
    marker.phase,marker.shots="Crystalline Sling: aim at a free wall",s.shots
    marker.slingConflict,marker.conflictX,marker.conflictY=reason,x,y
    assert(EL.AzhemothGuide.Resolve(marker)=="blocked")
    s.shots[2]={x=20,y=0,ex=70,ey=0}
    local _,_,_,parallel=A.SlingConflict(s,50,0)
    close(parallel,(18-2.8)/50)
end)
check("Azhemoth: the collision stun also stops NPC damage, then releases it",function()
    local f=A.New({seed=7123})
    local s=f.state
    s.collision={reason="collision",at=0,tick=.1,ends=.1}
    step(f,.08)
    close(s.bossHealth,1)
    step(f,.12)
    assert(s.bossHealth<1 and s.health<100 and not s.collision)
end)
check("Azhemoth: frontal danger is narrow at the caster and wide at the lip",function()
    local h={x=-7,y=3,angle=math.pi/2}
    assert(not A.InBlast(h,-5,4) and A.InBlast(h,-1,16) and not A.InBlast(h,-7,18))
    assert(not A.InBlast(h,-7,2) and not A.InBlast(h,.1,16))
end)
check("Azhemoth: melee NPCs take a reachable gold pool, not an isolated distant buff",function()
    local s=A.New({seed=7123}).state
    s.burnStart,s.time=1,1
    s.boss.x,s.boss.y=14,0
    s.crust={{x=-24,y=0,radius=4},{x=24,y=0,radius=4}}
    local p=s.raid[5]
    p.x,p.y=-24,0
    for n=1,360 do s.time=s.time+1/60; EL.AzhemothRaid.Update(s,1/60) end
    assert(p.role=="melee" and A.GoldPool(s,p)==s.crust[2])
    assert((s.boss.x-p.x)^2+p.y^2<=(s.boss.radius+5)^2)
end)
local function air(distance)
    local f=A.New({seed=7123})
    local s=f.state
    s.eventIndex,s.cycle,s.aerial,s.airStart=2,1,true,0
    s.player.x,s.player.y=18,0
    s.adds={{x=24,y=0,angle=0,health=1,nextBlast=90},{x=24-distance,y=0,angle=math.pi,health=1,nextBlast=90}}
    return f,s
end
check("Azhemoth: Resonant Bond blocks raid damage and both player roles through 40 yd",function()
    for _,range in ipairs({39.99,40,40.01}) do
        for _,melee in ipairs({true,false}) do
            local f,s=air(range)
            s.melee=melee
            assert((not not A.Shoot(f))==(range>40))
            local hp=s.adds[1].health
            step(f,.1)
            if range<=40 then
                close(hp,1);close(s.adds[1].health,1);close(s.adds[2].health,1)
            else assert(hp<1 and s.adds[1].health<hp and s.adds[2].health<1) end
        end
    end
end)
check("Azhemoth: cleave uses distance from the attacked add and can break a fixate",function()
    local f,s=air(48)
    local function small(d,hp) return {x=24+d,y=0,health=hp,raider=3} end
    local near,far=small(8,1),small(8.01,1)
    s.shardlings={near,far,small(2,.05)}
    assert(A.Shoot(f) and near.health<1 and far.health==1 and #s.shardlings==2)
    assert(not A.Shoot(f) and #s.shardlings==2)
end)
local huskIndex
local function beforeHusks(distance)
    -- Seek the actual first husk event once, without embedding its array index.
    if not huskIndex then
        local live=A.New({seed=7123})
        live._checkHazards=function() end
        while live.state.time<152.9 and not live.state.player.dead do
            local state=live.state
            local h=state.shots[1]
            if h and not h.locked and h.own then
                state.player.x,state.player.y=h.x+math.cos(h.angle)*16,h.y+math.sin(h.angle)*16
            end
            live:Advance(1/60,{})
        end
        assert(live.state.time>=152.9)
        huskIndex=live.state.eventIndex
    end
    local f,s=air(distance)
    s.time,s.elapsed,s.airStart,s.eventIndex=152.9,152.9,109.04,huskIndex
    return f,s
end
check("Azhemoth: no automatic husks while bonded, no shelter through Descent",function()
    local f,s=beforeHusks(32)
    step(f,.3)
    assert(#s.cover==0 and #s.adds==2)
    assert(EL.AzhemothGuide.Resolve(s)=="bond")
    step(f,8)
    assert(s.player.dead and s.lastHit=="Shattering Descent: no cover")
end)
check("Azhemoth: a single legitimate husk can shelter the group at landing",function()
    local f,s=beforeHusks(48)
    s.adds[1].health=.011
    step(f,.3)
    assert(#s.cover==1 and s.adds[1].broken and not s.adds[2].broken)
    s.player.x,s.player.y=s.cover[1].cx,s.cover[1].cy
    step(f,4.2)
    for _,npc in ipairs(s.raid) do assert(npc.task=="take cover") end
    step(f,3.8)
    assert(not s.player.dead and s.burnStart and #s.adds==0 and #s.cover==0)
end)
check("Keth'rezar: a previous pool cannot pause a second pool's growth",function()
    local f=K.New(24)
    local s=f.state
    local old={x=0,y=s.player.y,start=-5,r=.06}
    local growing={x=.35,y=0,start=0,r=K.PoolRadius(1),full=K.PoolRadius(5)}
    s.pools={old,growing}
    step(f,1.3)
    assert(s.player.activePool==old)
    close(growing.r,growing.full)
end)
check("Keth'rezar: NPC Madness ticks also reduce effective raid healing",function()
    local f=K.New(24)
    local s=f.state
    local n=s.raid[3]
    n.stacks,n.dropAt,n.nextDot=4,5,1
    s.raidHP=70
    step(f,.5)
    assert(s.raidHP>70 and s.raidHP<71.90)
    step(f,.5+1/60)
    assert(s.raidHP<73.1 and n.nextDot==2)
end)
check("Keth'rezar: assigned NPCs place Madness on distinct free rim positions",function()
    local f=K.New(24)
    local s=f.state
    local a,b=s.raid[5],s.raid[7]
    local old={x=0,y=-.88,r=.09,start=-4}
    s.pools={old}
    for _,p in ipairs({a,b}) do p.x,p.y=0,-.55;p.stacks,p.dropAt,p.nextDot=4,2,1 end
    step(f,2.1)
    assert(#s.pools==3)
    for i=2,3 do
        local p=s.pools[i]
        assert(p.x*p.x+p.y*p.y>.80^2)
        for j=1,i-1 do
            local q=s.pools[j]
            assert((p.x-q.x)^2+(p.y-q.y)^2>=(p.full+(q.full or q.r))^2)
        end
    end
end)
check("Keth'rezar: an inaccessible incoming orb passes from Outer to an actual Inner interceptor",function()
    local f=K.New(17)
    step(f,17.1)
    local s=f.state
    assert(s.domain.active and not s.player.inside)
    local n=s.raid[5]
    n.x,n.y=.28,-.15
    local o={x=.48,y=-.15,speed=.08,own=true,slot=7}
    s.orbs={o}
    step(f,.05)
    assert(o.own)
    step(f,.24)
    assert(not o.own and s.raid[o.slot].inside and o.slot>2)
    step(f,1.4)
    for _,active in ipairs(s.orbs) do assert(active~=o) end
    assert(s.leaks==0 and s.raid[o.slot].stacks==1)
end)
check("Keth'rezar: one leaked orb spends 13 raid HP across impact and four ticks",function()
    local f=K.New(17)
    local s=f.state
    s.raidHP,s.nextPulse,s.nextOrbs=40,90,90
    s.orbs={{x=0,y=.02,own=true,speed=.08}}
    step(f,.5)
    assert(s.leaks==1 and s.raidHP>34)
    step(f,4)
    close(s.raidHP,40-13+4.5*3.8*.9)
end)
check("Keth'rezar: the echo ray reaches the boundary without projecting through the wall",function()
    local s=K.New(17).state
    local e={x=-.83,y=0}
    local x,y=K.EchoEnd(s,e,{x=0,y=.2})
    close(x*x+y*y,s.radius*s.radius)
    close((x-e.x)*.2,y*.83)
    local a,b=K.EchoEnd(s,e,e)
    close(a,e.x);close(b,e.y)
end)
assert(failures==0,failures.." crystal fidelity regressions")
