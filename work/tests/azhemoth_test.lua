local base=(arg and arg[1]) or "EncounterLab/"
local EL={}
for _,file in ipairs({"Namespace.lua","Simulation.lua","Azhemoth.lua","AzhemothRaid.lua","AzhemothGuide.lua","Rehearsal.lua","Persistence.lua"}) do
    assert(loadfile(base..file))("EncounterLab",EL)
end
local A=EL.Azhemoth
local function run(sim,t,input)
    while sim.state.time<t-1e-8 and sim.state.status=="running" do
        sim:Advance(math.min(1/60,t-sim.state.time), input)
    end
end
local function place(s,x,y) s.player.x,s.player.y=x,y end
local function new(drill)
    local sim=A.New({seed=7123,azhemothDrill=drill})
    if not sim.drill then
        -- Fixture for tests that exercise fixed lanes and guaranteed own Spikes.
        sim.state.assignments={sling={2,5},spikes={2,5},shardlings={{9,5,8},{0,5,8}}}
    end
    return sim
end
local function near(a,b) assert(math.abs(a-b)<1e-6) end
local function check(name,fn) fn();print("PASS "..name) end
check("wall projection stays inside cave props on the shared shot ray",function()
    local x,y=A.WallTarget(8,0,20,0,0)
    assert(math.abs(x-(A.Boundary(0)-A.crystalInset))<.001);near(y,0)
    local u,v=A.WallTarget(7,3,14,20,0)
    assert(math.abs(math.sqrt(u*u+v*v)-(A.Boundary(math.atan2(v,u))-A.crystalInset))<.001)
end)
check("Sling follows input during cast then locks and fires",function()
    local sim=new("sling");local s=sim.state
    run(sim,2.1);assert(#s.lines==4 and s.lines[1].own)
    local h=s.shots[1]
    place(s,math.cos(h.angle)*23,math.sin(h.angle)*23)
    run(sim,5.50)
    assert(not s.player.dead)
    local x,y=s.shots[1].ex,s.shots[1].ey
    place(s,math.cos(h.angle+.33)*18,math.sin(h.angle+.33)*18)
    run(sim,5.65)
    near(s.lines[1].ex,x);near(s.lines[1].ey,y)
    assert(not s.player.dead)
    run(sim,9)
    assert(sim:GetResult().perfect and sim:GetResult().version=="azhemoth-8-sling")
end)
check("standing in the locked crystal path fails; replay retries unranked",function()
    local sim=new("sling");local s=sim.state
    local replay=EL.Rehearsal.New(sim)
    run(sim,2.1)
    local h=s.shots[1]
    place(s,math.cos(h.angle)*24,math.sin(h.angle)*24)
    run(sim,6)
    assert(s.player.dead and s.lastHit=="Crystalline Sling",tostring(s.lastHit))
    replay:Capture(sim)
    assert(replay.frozen and replay:Sample(6).player.dead)
    local retry=replay:Retry()
    assert(retry.state.assisted and retry.rewound and retry.state.time==0)
end)
check("shooting through another crystal reports a collision",function()
    local sim=new("sling");local s=sim.state
    run(sim,2.1)
    local h,k=s.shots[1],s.shots[2]
    place(s,k.x+(k.x-h.x)*.5,k.y+(k.y-h.y)*.5)
    run(sim,5.51)
    assert(s.player.dead and s.lastHit=="Sling crossed another crystal's path")
end)
check("aiming at an occupied wall reports a different collision",function()
    local sim=new("sling");local s=sim.state
    run(sim,2.1)
    local h=s.shots[1]
    place(s,math.cos(h.angle)*24,math.sin(h.angle)*24)
    s.wallCrystals={{x=h.ex,y=h.ey}}
    local reason,x,y=A.SlingConflict(s,h.ex,h.ey)
    assert(reason=="Sling hit a crystal at the wall" and x==h.ex and y==h.ey)
    run(sim,5.51)
    assert(s.player.dead and s.lastHit=="Sling hit a crystal at the wall")
end)
check("spikes mark four, expire in six seconds and leave persistent earth",function()
    local sim=new();local s=sim.state
    sim._checkHazards=function() end
    run(sim,28.10);assert(s.spike and #s.spike.others==3)
    near(s.spike.ends,34.095)
    place(s,0,-31);run(sim,34.10)
    assert(not s.spike and #s.crust>=2)
    local own=false
    for _,h in ipairs(s.crust) do
        if math.abs(h.x)<.001 and math.abs(h.y+31)<.001 then own=true end
    end
    assert(own)
end)
check("logged 8-second first Sling, two flight phases and final six-crystal kill",function()
    local sim=new();local s=sim.state
    sim._checkHazards=function() end -- Independent actuation of phases; contact tests use the real hazards.
    local function sling(at,count,cast)
        run(sim,at)
        assert(#s.shots==count, s.phase)
        near(s.phaseEnds-at,cast)
        local h=s.shots[1]
        local before=#s.wallCrystals
        local first=s.wallCrystals[1]
        if h.own then
            local clear=false
            for i=0,120 do
                local angle=h.angle+(i%2==0 and 1 or -1)*math.ceil(i/2)*math.pi/60
                local x,y=h.x+math.cos(angle)*20,h.y+math.sin(angle)*20
                local ex,ey=A.WallTarget(h.x,h.y,x,y,angle)
                if not A.SlingConflict(s,ex,ey) then place(s,x,y);clear=true;break end
            end
            assert(clear,"no clear aim for this volley")
        end
        run(sim,s.phaseEnds+1.12)
        assert(not s.player.dead,tostring(s.lastHit))
        assert(#s.wallCrystals==before+count and (not first or s.wallCrystals[1]==first))
    end
    sling(16.035,4,8)
    sling(48,4,8.009)
    sling(80.034,4,8)
    local guide=EL.AzhemothGuide
    run(sim,89.65)
    assert(guide.Critical(s,"deDE")=="KRITISCHE ÜBERLAPPUNG" and guide.Resolve(s)=="criticalPrep")
    local _,clock=guide.Critical(s,"deDE")
    assert(clock:find("Ablage",1,true) and clock:find("Rückflug",1,true))
    run(sim,92.20)
    local assigned=guide.Resolve(s)
    assert(assigned=="combined" or assigned=="combinedBad")
    run(sim,96.10);assert(#s.wallCrystals==12 and #s.lines==12 and s.lines[1].reverse)
    near(s.lines[1].x,s.wallCrystals[1].x);near(s.lines[1].y,s.wallCrystals[1].y)
    run(sim,98.05);assert(s.lines[1].reverse and #s.wallCrystals==12)
    run(sim,98.20);assert(guide.Resolve(s)=="criticalExit")
    run(sim,100);assert(guide.Resolve(s)=="criticalHold" and guide.Critical(s,"enUS")=="CRITICAL OVERLAP")
    run(sim,102.1);assert(#s.wallCrystals==0 and #s.lines==0 and not guide.Critical(s))
    run(sim,109.04);assert(s.aerial and #s.adds==2 and #s.shardlings==3)
    local a,b=s.adds[1],s.adds[2]
    assert((a.x-b.x)^2+(a.y-b.y)^2>40^2)
    run(sim,125.40);assert(#s.orbs>=5)
    run(sim,153);assert(#s.cover==2 and #s.adds==0 and #s.shardlings==1)
    place(s,s.cover[1].cx,s.cover[1].cy)
    run(sim,161.115);assert(not s.aerial and s.burnStart and not s.player.dead,tostring(s.lastHit))
    assert(s.landings==1)
    -- Dratnos' group repositions toward the burn pools only after descent.
    assert(s.boss.x==0 and s.boss.y==0 and s.burnAnchor and s.bossPath)
    run(sim,165)
    assert(s.boss.x^2+s.boss.y^2>100 and s.boss.x*s.burnAnchor.x+s.boss.y*s.burnAnchor.y>0)
    run(sim,175)
    assert(s.boss.x==0 and s.boss.y==0 and not s.burnAnchor)
    sling(192.11,5,8.02)
    sling(224.123,5,8.01)
    sling(256.126,5,8.01)
    run(sim,265.8);assert(guide.Resolve(s)=="criticalPrep")
    run(sim,274.30);assert(s.lines[1].reverse and #s.wallCrystals==15 and not s.spike)
    assert(guide.Resolve(s)=="criticalExit" and s.reboundPulseFX) -- overlapping Spikes does not cancel Rebound.
    run(sim,285.155);assert(s.aerial and #s.adds==2)
    run(sim,349);place(s,s.cover[2].cx,s.cover[2].cy)
    run(sim,359);assert(not s.aerial and s.burnStart and not s.player.dead,tostring(s.lastHit))
    assert(s.landings==2)
    sling(380,6,8)
    run(sim,403.05)
    assert(s.canFinish and not s.defeated and s.bossHealth>0)
    run(sim,A.flowDuration)
    local r=sim:GetResult();assert(r.perfect and s.defeated and s.bossHealth==0)
end)
check("both tank swaps belong to NPCs and do not damage the ranged player",function()
    local sim=new();local s=sim.state
    run(sim,3.8)
    assert(s.ranged and s.raid[1].role=="tank" and s.raid[2].role=="tank")
    assert(s.raid[1].task=="tank boss" and s.raid[2].task=="off tank")
    assert(EL.AzhemothGuide.Resolve(s)=="other")
    run(sim,4.71)
    assert(s.health==100 and s.tank==2 and s.raid[2].task=="tank boss")
end)
check("without cover Shattering Descent fails at landing",function()
    local sim=new();local s=sim.state
    sim._checkHazards=function() end
    run(sim,16.05)
    local h=s.shots[1]
    place(s,math.cos(h.angle)*20,math.sin(h.angle)*20)
    run(sim,48);h=s.shots[1];s.wallCrystals={};place(s,math.cos(h.angle)*20,math.sin(h.angle)*20)
    run(sim,80.034);h=s.shots[1];s.wallCrystals={};place(s,math.cos(h.angle)*20,math.sin(h.angle)*20)
    run(sim,153);assert(not s.player.dead,tostring(s.lastHit))
    place(s,0,0)
    run(sim,161.116)
    assert(s.player.dead and s.lastHit=="Shattering Descent: no cover" and #s.cover==2,tostring(s.lastHit))
    local feedback=EL.AzhemothGuide.Feedback(s,"deDE")
    assert(feedback:find("außerhalb",1,true) and feedback:find("Landestelle",1,true))
    assert(sim:Revive() and not s.aerial and s.burnStart and #s.cover==0)
end)
check("saved selections distinguish the two drill versions",function()
    EL.Store.Initialize(nil)
    local options=EL.Store.SaveOptions({scenario="azhemoth",azhemothDrill="sling"})
    assert(options.scenario=="azhemoth" and options.azhemothDrill=="sling")
end)

local Guide=EL.AzhemothGuide
check("guide names the current mechanic and previews the next in German",function()
    local sim=new();local s=sim.state
    run(sim,3.8)
    local name,action,detail,who=Guide.Text(Guide.Resolve(s),"deDE")
    assert(name=="Bonecrumble Slam" and who=="AUF DEM TANK" and action:find("Keine Aufgabe",1,true))
    assert(Guide.Next(s,"deDE"):find("Earthfracture Stomp",1,true) and #detail>0)
    run(sim,16.10)
    name,action,detail,who=Guide.Text(Guide.Resolve(s),"deDE")
    assert(name=="Crystalline Sling" and who=="AUF DIR" and #detail>0)
    assert(Guide.Next(s,"deDE"):find("Kristalle feuern",1,true))
end)
check("Sling targets each use a distinct moving simulated player, then sidestep on lock",function()
    local sim=new()
    sim._checkHazards=function() end
    run(sim,16.05)
    local s=sim.state
    local ids={}
    local h=s.shots[2]
    for i=2,#s.shots do
        assert(s.shots[i].raider and not ids[s.shots[i].raider])
        ids[s.shots[i].raider]=true
    end
    local bot=s.raid[h.raider]
    local firstX,firstY=bot.x,bot.y
    assert(bot.task=="aim crystal")
    place(s,math.cos(s.shots[1].angle)*23,math.sin(s.shots[1].angle)*23)
    local limit=23.95
    while s.time<limit-1e-8 do
        local bx,by=bot.x,bot.y
        sim:Advance(1/60,{})
        assert((bot.x-bx)^2+(bot.y-by)^2<.17^2,"bot snapped to position")
    end
    assert((bot.x-firstX)^2+(bot.y-firstY)^2>4)
    assert((bot.x-h.gx)^2+(bot.y-h.gy)^2<1.6,"raider failed to reach assigned lane")
    run(sim,24.16)
    assert(bot.task=="dodge shot")
    assert(Guide.Resolve(s)=="fire")
end)
check("simulated spikes land where the marked raider stood; a husk group moves into shelter",function()
    local sim=new()
    sim._checkHazards=function() end
    local s=sim.state
    run(sim,28.10)
    local ids={}
    for _,h in ipairs(s.spike.others) do
        assert(h.raider and not ids[h.raider]);ids[h.raider]=true
        assert(s.raid[h.raider].task=="drop spikes")
    end
    local m=s.spike.others[1]
    local bot=s.raid[m.raider]
    run(sim,34.09)
    local x,y=bot.x,bot.y
    run(sim,34.10)
    local found=false
    for _,p in ipairs(s.crust) do
        if (p.x-x)^2+(p.y-y)^2<(p.radius+4.0)^2 then found=true;break end
    end
    assert(found)
    s.crust={};s.aerial=true;s.time=153
    s.cover={{x=-24,y=0,cx=-32,cy=0},{x=24,y=0,cx=32,cy=0}}
    local h=s.raid[3]
    local start=(h.x-32)^2+h.y*h.y
    for i=1,240 do EL.AzhemothRaid.Update(s,1/60) end
    assert(h.task=="take cover" and (h.x-32)^2+h.y*h.y<start)
end)

check("unmarked volley gives every crystal to a different NPC with clear lanes",function()
    local sim=new()
    sim._checkHazards=function() end
    run(sim,16.05)
    local s=sim.state;local own=s.shots[1]
    place(s,math.cos(own.angle)*23,math.sin(own.angle)*23)
    run(sim,48.01)
    assert(#s.shots==4 and Guide.Resolve(s)=="watch")
    local owners,occupied={},{}
    local seg=EL.AzhemothRaid.SegmentDistanceSquared
    for _,h in ipairs(s.shots) do
        assert(not h.own and h.raider and not owners[h.raider])
        owners[h.raider]=true
        for _,k in ipairs(s.wallCrystals) do
            assert(seg(k.x,k.y,h.x,h.y,h.ex,h.ey)>=3.4^2,"NPC aims at old wall crystal")
        end
        for _,k in ipairs(occupied) do
            assert(seg(0,0,h.x-k.x,h.y-k.y,h.ex-k.ex,h.ey-k.ey)>=3^2,"two NPC crystals would collide")
        end
        occupied[#occupied+1]=h
    end
    run(sim,55.99)
    for _,h in ipairs(s.shots) do
        local bot=s.raid[h.raider]
        assert(bot.task=="aim crystal" and (bot.x-h.gx)^2+(bot.y-h.gy)^2<1.6,"raider missed bait position")
    end
    run(sim,56.15)
    for _,h in ipairs(s.shots) do assert(s.raid[h.raider].task=="dodge shot") end
end)


local function prepareSpikeDrop()
    local sim=new();local s=sim.state
    run(sim,28.10)
    assert(s.spike and s.spike.own)
    s.crust={}
    return sim,s
end
check("Spikes accepts a slightly inside edge drop but rejects the middle",function()
    local sim,s=prepareSpikeDrop()
    local edge=A.Boundary(0)*.68
    place(s,edge-2,0)
    assert(A.SpikePlacement(s)=="clear","drop two yards inside the old threshold should count")
    assert(Guide.Resolve(s)=="spikeReady")
    run(sim,34.10)
    assert(s.coachSuccess and s.coachSuccess.reason=="Spikes: clean edge drop")
    sim,s=prepareSpikeDrop()
    place(s,0,-12)
    assert(A.SpikePlacement(s)=="inside" and Guide.Resolve(s)=="spikeInside")
    run(sim,34.10)
    assert(s.coachError and s.coachError.reason=="Spikes: dropped inside")
end)
check("Spikes gives time to leave only the new personal puddle",function()
    local sim,s=prepareSpikeDrop()
    local x=A.Boundary(0)*.74
    place(s,x,0)
    run(sim,34.10)
    local function earthTick(state) return state.hitThrottle and state.hitThrottle.earth end
    local prev=earthTick(s)
    run(sim,35.55)
    assert(earthTick(s)==prev and Guide.Resolve(s)=="spikeout")
    place(s,x-5,0)
    run(sim,36.03)
    assert(earthTick(s)==prev)

    sim,s=prepareSpikeDrop()
    s.crust={{x=x,y=16,radius=4.2}}
    place(s,x,0);run(sim,34.10)
    prev=earthTick(s)
    place(s,x,16);run(sim,34.30)
    assert(earthTick(s)~=prev,"old puddles still tick during exit grace")

    sim,s=prepareSpikeDrop()
    place(s,x,0);run(sim,34.10)
    prev=earthTick(s)
    run(sim,36.03)
    assert(earthTick(s)~=prev,"lingering in the new puddle must tick after grace")
end)
check("placing Spikes into an old puddle actually grows it and explains the mistake",function()
    local sim=new();local s=sim.state
    sim._checkHazards=function() end
    run(sim,25.60);assert(Guide.Resolve(s)=="spikeCast")
    run(sim,28.10)
    local original=s.crust[1]
    local size=original.radius
    place(s,original.x,original.y)
    assert(Guide.Resolve(s)=="spikeBad")
    run(sim,34.10)
    assert(original.radius>size and s.coachError.reason=="Spikes: overlapping pool")
    assert(Guide.Feedback(s,"deDE"):find("gewachsen",1,true))
end)
check("a vacated launch point is safe but two moving crystals can collide",function()
    local s={ranged=true,wallCrystals={},shots={{x=0,y=0,own=true},{x=10,y=0,ex=30,ey=0}}}
    assert(not A.SlingConflict(s,20,0))
    s.shots[2].ex=-10
    assert(A.SlingConflict(s,20,0)=="Sling crossed another crystal's path")
end)
check("a collision stuns the raid and ticks before the wipe, then retry returns to aiming",function()
    local sim=new();local s=sim.state
    run(sim,16.05)
    local replay=EL.Rehearsal.New(sim)
    local h=s.shots[1]
    place(s,h.x+math.cos(h.angle)*24,h.y+math.sin(h.angle)*24)
    local x,y=A.WallTarget(h.x,h.y,s.player.x,s.player.y,h.angle)
    s.wallCrystals={{x=x,y=y}}
    run(sim,24.1)
    assert(not s.player.dead and Guide.Resolve(s)=="fire")
    place(s,0,0)
    run(sim,25.25)
    assert(Guide.Resolve(s)=="collision" and not A.Shoot(sim) and not A.Defend(sim))
    near(s.collision.ends-s.collision.at,8)
    local hp=s.health
    run(sim,26.35,{forward=1,jump=true,shoot=true})
    assert(s.health<hp and not s.player.dead and not s.shotCount and s.player.x==0 and s.player.y==0)
    run(sim,34)
    assert(s.player.dead and s.status=="wiped")
    assert(s.lastHit=="Sling hit a crystal at the wall")
    local t=s.time
    sim:Advance(.2,{forward=1})
    near(s.time,t)
    replay:Capture(sim)
    local retry=replay:Retry()
    assert(replay.frozen and retry.rewound and math.abs(retry.state.time-16.05)<1e-6 and Guide.Resolve(retry.state)=="aim")
end)
check("the purple protection shape is the same region used by descent",function()
    local h={x=24,y=0,cx=32,cy=0}
    assert(A.InShelter(27,3,h) and A.InShelter(36,4,h))
    assert(not A.InShelter(25,0,h) and not A.InShelter(30,4.1,h))
end)

check("ranged practice shot changes boss health, respects cooldown and doubles in gold",function()
    local sim=new();local s=sim.state
    run(sim,2)
    local hp=s.bossHealth
    assert(A.Shoot(sim));near(hp-s.bossHealth,A.shotDamage)
    assert(not A.Shoot(sim) and s.shotCount==1)
    run(sim,2.8)
    hp=s.bossHealth
    s.burnActive=true
    assert(A.Shoot(sim));near(hp-s.bossHealth,2*A.shotDamage)
    assert(s.practiceShot.buff and s.shotCount==2)
    assert(not A.Shoot(new("sling")))
end)
check("ranged shots can break an add into functional cover before scripted fallback",function()
    local sim=new();local s=sim.state
    sim._checkHazards=function() end
    for _,at in ipairs({16.05,80.05}) do
        run(sim,at)
        local h=s.shots[1]
        s.wallCrystals={}
        place(s,h.x+math.cos(h.angle)*16,h.y+math.sin(h.angle)*16)
    end
    run(sim,109.06)
    local h=s.adds[1]
    place(s,h.x*.72,h.y*.72)
    local target,kind=A.Target(s)
    assert(target==h and kind=="add")
    for i=1,24 do assert(A.Shoot(sim));if h.broken then break end;run(sim,s.time+.73) end
    assert(h.broken and #s.cover==1 and A.InShelter(s.cover[1].cx,s.cover[1].cy,s.cover[1]))
end)

check("orb footprint catches a sweep once, a near miss stays harmless",function()
    local function collision(y)
        local sim=new()
        local s=sim.state
        s.eventIndex=2;s.cycle=1;s.aerial=true;s.airStart=0;s.airAnchor=0
        s.orbs={{x=-.12,y=y,dx=1,dy=0}}
        place(s,0,0)
        run(sim,.04)
        return s
    end
    local hit=collision(A.orbRadius-.02)
    assert(#hit.orbs==0 and hit.orbImpact and hit.health==75 and hit.delugeDot)
    local miss=collision(A.orbRadius+.02)
    assert(#miss.orbs==1 and not miss.orbImpact and miss.health==100)
end)
check("cover cue confirms correct position; late add receives heroic echoes",function()
    local sim=new()
    local s=sim.state
    s.eventIndex=2;s.cycle=1;s.aerial=true;s.airStart=0;s.airAnchor=0;s.firstCrustAt=0
    s.cover={{x=24,y=0,cx=31,cy=0,length=14}}
    s.adds={{x=24,y=0,broken=true},{x=-24,y=0,health=.8,angle=math.pi,nextBlast=42}}
    s.nextCore=1.1
    run(sim,1.2)
    assert(s.airPressure==1 and s.lastDamage.reason=="Unbound Echoes","first Unbound Echoes stack begins at crystalization")
    run(sim,5.2)
    assert(s.airPressure==2,"an additional stack builds after five seconds")
    s.phase="Shattering Descent: get behind a husk";s.phaseEnds=9
    place(s,31,0)
    assert(A.Protected(s) and Guide.Resolve(s)=="safe")
    place(s,31,4.2)
    assert(not A.Protected(s) and Guide.Resolve(s)=="cover")
end)

check("the gold footprint shrinks continuously for the raid and the player",function()
    local s={time=15,burnStart=10,crust={{x=0,y=0,radius=6}}}
    local p={x=3,y=0}
    assert(A.PoolRadius(s,s.crust[1])==3 and A.GoldPool(s,p))
    s.time=15.01
    assert(not A.GoldPool(s,p))
    s.time=20;p.x=0
    assert(A.PoolRadius(s,s.crust[1])==0 and not A.GoldPool(s,p))
end)
check("gold burns but doubles the trainee's incoming healing and shot damage",function()
    local sim=new()
    local s=sim.state
    s.eventIndex=2;s.cycle=1;s.burnStart=0;s.crust={{x=0,y=0,radius=6}};s.health=50
    place(s,0,0)
    run(sim,.12)
    assert(s.burnActive and s.health==47 and s.lastDamage.reason=="Crumbled Azerite")
    run(sim,.41)
    assert(s.health==55)
    local hp=s.bossHealth
    assert(A.Shoot(sim));near(hp-s.bossHealth,2*A.shotDamage)
end)

check("holding the shot keeps reducing HP instead of stalling at a phase floor",function()
    local sim=new()
    local s=sim.state
    s.eventIndex=2;s.cycle=1;s.bossHealth=.61
    local prev=s.bossHealth
    run(sim,3,{shoot=true})
    assert(s.shotCount>=4 and s.bossHealth<prev and s.bossHealth>0 and not s.defeated)
    for _=1,3 do
        assert(s.practiceShot.bossDamage>0)
        near(s.practiceShot.bossDamage,A.shotDamage)
        local before=s.bossHealth
        run(sim,s.time+.76,{shoot=true})
        assert(s.bossHealth<before)
    end
    s.aerial=true;s.airStart=s.time;s.airAnchor=0
    run(sim,s.time+.8,{shoot=true})
    near(s.practiceShot.bossDamage,A.shotDamage*.01)
end)
check("a Personal reduces Rebound and a puddle overlap explains the death",function()
    local a,b=new(),new()
    for _,sim in ipairs({a,b}) do
        local s=sim.state
        s.eventIndex=2;s.cycle=2;s.landings=1;s.reboundPulse={next=.1,left=1}
    end
    assert(A.Defend(a) and not A.Defend(a))
    run(a,.11);run(b,.11)
    near(a.state.health,100-17*1.10*.55);near(b.state.health,100-17*1.10)
    b.state.player.dead=true
    b.state.lastHit="Crystalline Rebound"
    b.state.earthHitAt=b.state.time
    assert(Guide.Feedback(b.state,"deDE"):find("Pfütze",1,true))
end)
check("each landing adds ten percent to boss damage without buffing gold ticks",function()
    for stacks=0,2 do
        local sim=new();local s=sim.state
        s.landings=stacks;s.eventIndex=2;s.cycle=1;s.stompDot={next=.1,ends=.1}
        s.burnStart=0;s.crust={{x=0,y=0,radius=6}}
        place(s,0,0);run(sim,.12)
        near(s.health,100-3-4*(1+.1*stacks))
    end
end)

check("seeded assignments guarantee practice of each role without fixing the order",function()
    local signatures,openers,airSlots={},{},{}
    for seed=1,36 do
        local l=A.New({seed=seed}).state.assignments
        local r=A.New({seed=seed}).state.assignments
        local playerIntermissions=0
        local function row(t) return table.concat(t,",") end
        local signature=row(l.sling).."/"..row(l.spikes).."/"..row(l.shardlings[1]).."/"..row(l.shardlings[2])
        signatures[signature]=true
        openers[l.sling[1]]=true
        assert(row(l.sling)==row(r.sling) and row(l.spikes)==row(r.spikes))
        for air=1,2 do
            local targets=l.shardlings[air]
            assert(row(targets)==row(r.shardlings[air]) and targets[3]~=0)
            local unique={}
            for i,n in ipairs(targets) do
                assert(not unique[n] and (n==0 or n>=5 and n<=9))
                unique[n]=true
                if n==0 then
                    playerIntermissions=playerIntermissions+1;airSlots[air*10+i]=true
                end
            end
        end
        assert(playerIntermissions==1)
    end
    assert(openers[1] and openers[2] and openers[3])
    assert(airSlots[11] and airSlots[12] and airSlots[21] and airSlots[22])
    local count=0
    for _ in pairs(signatures) do count=count+1 end
    assert(count>=24)
end)
check("opening NPC-only Sling keeps four separate assignments and correct coach",function()
    local sim
    for seed=1,30 do
        sim=A.New({seed=seed})
        if sim.state.assignments.sling[1]==1 then break end
    end
    sim._checkHazards=function() end
    run(sim,16.05)
    local s=sim.state
    assert(Guide.Resolve(s)=="watch" and #s.shots==4)
    local ids={}
    for _,h in ipairs(s.shots) do
        assert(not h.own and h.raider and not ids[h.raider])
        ids[h.raider]=true
    end
    run(sim,25.15)
    assert(not s.player.dead and #s.wallCrystals==4)
end)
check("NPC and player fixate have distinct callouts through Deluge",function()
    for air=1,2 do
        local found
        for seed=1,36 do
            local sim=A.New({seed=seed})
            local p=sim.state.assignments.shardlings[1]
            if ((p[1]==0 or p[2]==0) and air==1) or (p[1]~=0 and p[2]~=0 and air==2) then found=sim;break end
        end
        assert(found)
        local sim,s=found,found.state
        -- Isolate the intermission; the full itinerary test above covers phase transitions.
        sim._checkHazards=function() end
        -- Seek using actual timeline; place the player on any assigned clear wall angle.
        while s.time<109.07 and s.status=="running" do
            local h=s.shots[1]
            if h and h.own and not h.locked then
                for i=0,120 do
                    local a=h.angle+(i%2==0 and 1 or -1)*math.ceil(i/2)*math.pi/60
                    local x,y=h.x+math.cos(a)*20,h.y+math.sin(a)*20
                    local ex,ey=A.WallTarget(h.x,h.y,x,y,a)
                    if not A.SlingConflict(s,ex,ey) then place(s,x,y);break end
                end
            end
            sim:Advance(1/60,{})
        end
        assert(s.aerial and not s.player.dead,tostring(s.lastHit))
        assert(Guide.Resolve(s)==(air==1 and "kite" or "kiteWatch"))
        local followers=0
        for _,h in ipairs(s.shardlings) do
            if h.raider then
                followers=followers+1
                assert(s.raid[h.raider].task=="kite own fixate")
            else
                place(s,h.x+4,h.y)
                local target,kind=A.Target(s)
                assert(target==h and kind=="shardling")
            end
        end
        assert(followers==(air==1 and 2 or 3))
        run(sim,126)
        assert(Guide.Resolve(s)==(air==1 and "delugeKite" or "delugeWatch"))
    end
end)
