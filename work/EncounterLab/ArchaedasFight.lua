local _,EL=...
local F={}; F.__index=F; EL.ArchaedasFight=F
-- Consequence Heroic PTR pull 24 (34% at 8:02). Impact/cast timestamps
-- are pull-relative. Values tagged "practice" reconstruct missing data.
local chronology={mainframe=210,totality=261.119,verdict=279.884,wipe=482,enrage=585,
    marks={6.041,69.017,132.023},npcClear={15.58,81.33,144.88},forging={27.698,59.460,90.715,122.476,153.730,185.446,200.888},
    constructs={35,101,166},slams={51.618,67.437,114.851,130.352,177.248,192.351},
    whirlwinds={{53.069,2},{100.258,6},{147.398,8},{194.592,8}},forgeCast={2.56,2.55,2.58,2.57,2.58,2.57,2.60},
    -- The log exposes damage on hit, not the cast time on empty ground.
    uploads={{213.061,4},{221.061,4},{229.061,3},{237.069,3},{245.069,3},{253.082,3}},
    lightning={221.058,231.050,241.049,251.024,261.006},
    verdicts={279.884,309.865,339.928,369.885,399.872,429.869,459.874},
    -- Star marks are six seconds before impact. Some marks are inferred from
    -- first beam damage instead of debuff events. Keep roughly 30s spacing.
    cosmos={290.930,320.982,350.930,380.930,411.477,440.901,470.901},
    eradicate={285.977,315.648,345.65,361.245,391.245,421.245,451.245,481.245},
    impacts={{289.419,298.875,305.24,311.17},{324.122,330.537,335.083,341.956},
        {352.281,359.251,365.434,369.503},{379.466,386.299,393.399,397.976}}}
F.Timeline=chronology
local min,max,abs,sqrt,cos,sin,pi=math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
local function limit(x,l,h) return min(h,max(l,x)) end
local function dist(x,y,a,b) return (x-a)^2+(y-b)^2 end
local function near(a,b,r) return dist(a.x,a.y,b.x,b.y)<=r*r end
local function vector(x,y,tx,ty,step)
    local dx,dy=tx-x,ty-y
    local n=sqrt(dx*dx+dy*dy)
    if n<=step then return tx,ty end
    return x+dx*step/n,y+dy*step/n
end
local function say(s,name,action,detail,ends)
    s.mechanic,s.action,s.detail,s.mechanicEnds=name,action,detail,ends
end
-- A separate training raid-health pool lets a player's death be recoverable
-- without making raid-wide hits (notably overlapping Masses) harmless.
local raidDamage={
    ["Core Discharge"]=true,["Reverberating Slams"]=true,["Whispers of the Worldsoul"]=true,
    ["Runaway Meltdown"]=true,["Totality"]=true,["Void Convulsions"]=true,
    ["Titanic Resonance"]=true,["Corrupted Mass"]=true,["Corrupted Mass overlap"]=true,
}
local mistakes={
    ["Lockdown"]=true,["Lockdown Network timeout"]=true,["Eclipsed Verdict"]=true,
    ["Forging Strike"]=true,["Replication Circuit"]=true,["Malevolent Upload"]=true,
    ["Dark Lightning"]=true,["Darkened Cosmos"]=true,["Directive: Eradicate"]=true,
    ["Umbral Constellation"]=true,["Directive: Bulwark"]=true,["Directive: Whirlwind"]=true,
    ["Extermination Beam"]=true,["Corrupted Mass overlap"]=true
}
local function wipe(s,reason,detail)
    if s.result then return end
    s.result="failed";s.raidHealth=0;s.health=0;s.reason=reason;s.reasonDetail=detail
    say(s,reason,"Raid wipe. Restart the pull or use a practice checkpoint.",detail)
end
local function hit(s,n,reason,detail)
    if s.result then return end
    if raidDamage[reason] then
        s.raidHealth=max(0,s.raidHealth-n)
        if s.raidHealth==0 then wipe(s,reason,detail);return end
    end
    if s.time<(s.recoverUntil or 0) then
        if reason=="Lockdown Network timeout" then s.lastMistake={name=reason,detail=detail,time=s.time,mechanical=true} end
        return false
    end
    local mechanical=mistakes[reason] or reason=="The Dark Eclipse" and not s.access
        or reason=="Purging Protocol" and s.purging>=4 and not s.purgeStopIssued
    if s.time<(s.defensiveUntil or 0) then n=n*.56 end
    s.lastDamage={name=reason,amount=n,time=s.time}
    local recap=s.damageRecap
    if not recap then recap={};s.damageRecap=recap end
    recap[#recap+1]=s.lastDamage
    if #recap>8 then table.remove(recap,1) end
    s.health=max(0,s.health-n)
    if s.health==0 then
        s.recoveries=s.recoveries+1
        s.health=35;s.recoverUntil=s.time+2.8
        s.stunnedUntil,s.slowUntil,s.barrage,s.nullFracture=nil,nil,nil,nil
        s.lastMistake={name=reason,detail=detail,time=s.time,recovered=true,mechanical=mechanical}
        if reason=="Purging Protocol" and mechanical then s.purgeStopIssued=true end
        return false
    elseif mechanical
        and (not s.lastMistake or (not s.lastMistake.recovered and s.lastMistake.name~=reason)
            or s.time-s.lastMistake.time>=4) then
        s.lastMistake={name=reason,detail=detail,time=s.time,mechanical=true}
    end
    if reason=="Purging Protocol" and s.lastMistake and s.lastMistake.time==s.time
        and s.lastMistake.name==reason and s.lastMistake.mechanical then s.purgeStopIssued=true end
    return true
end
local function schedule(s,delay,kind,data)
    s.events[#s.events+1]={at=s.time+delay,kind=kind,data=data}
end
local function scheduleAt(s,when,kind,data) schedule(s,max(0,when-s.time),kind,data) end
-- Cosmetic records only; actual collision still uses the original mark.
local function impact(s,x,y,r,kind)
    local fx=s.impacts
    if not fx then fx={};s.impacts=fx end
    for i=#fx,1,-1 do if s.time-fx[i].time>1.0 then table.remove(fx,i) end end
    if #fx==20 then table.remove(fx,1) end
    fx[#fx+1]={x=x,y=y,radius=r,kind=kind,time=s.time}
end
local CROSS_GAP=.90 -- training pacing, not a Blizzard cooldown
local CROSS_DAMAGE=6
local function waitForHealing(s)
    -- Reserve a second pulse for players coming back as Access expires.
    return s.raidHealth<=2*CROSS_DAMAGE
end
local ACCESS_RETURN_GRACE=3 -- training allowance when Access expires
local function grantAccess(s,duration)
    s.access=s.time+duration
    s.accessCrossBy=s.player.x>=s.eclipse and s.time+1 or nil
    if s.accessCrossBy then s.nextEclipseTick=s.accessCrossBy end
    s.purging,s.purgeStopIssued,s.accessReturnBy=0,nil,nil
end
local function crossing(s,y,who)
    if s.phase~=1 or s.result then return end
    local prev=s.lastCross
    local burst=prev and s.time-prev.time<CROSS_GAP and prev.burst+1 or 1
    s.lastCross={time=s.time,who=who,burst=burst}
    s.crossCount=(s.crossCount or 0)+1
    if who=="raid" then s.npcCrossCount=(s.npcCrossCount or 0)+1 end
    if burst>1 then s.crossOverlap=s.lastCross end
    impact(s,s.eclipse,y,.11,"crossing")
    hit(s,CROSS_DAMAGE,"Void Convulsions","Every crossing hits the raid. Wait for the last pulse, then cross once.")
end
local function mark(s,x,y,r,delay,kind)
    local m={x=x,y=y,radius=r,ends=s.time+delay,kind=kind}
    s.marks[#s.marks+1]=m
    return m
end
local function lane(s,x,y,x2,y2,w,wait,life,kind)
    s.lanes[#s.lanes+1]={x=x,y=y,x2=x2,y2=y2,width=w,start=s.time+wait,ends=s.time+wait+life,kind=kind}
end
local function move(a,x,y,step) a.x,a.y=vector(a.x,a.y,x,y,step) end
local function tankIndex(s)
    if s.phase==3 then return 1+s.massWaves%2 end
    return 1+s.tankTurn%2
end
local function tankRoute(s)
    local wave=(s.time-s.phaseAt)*.079+s.routePhase
    local offset=s.phase==3 and .19 or .16
    local x=limit(s.eclipse+offset+.014*cos(wave),-.84,.942)
    local y=(s.phase==3 and .19 or .14)+.13*sin(wave)+.038*sin(wave*2.7+.3)
    return x,y
end
local function moveBoss(s,dt)
    local b=s.boss
    if s.bossHidden then b.moving=false;return end
    local tank=s.raid[tankIndex(s)]
    local tx,ty=tankRoute(s)
    -- The tank leads from the illuminated side. The boss follows on the
    -- near edge of his melee reach, never stepping deep into the Eclipse.
    tx=limit(tank.x-.090,max(-.86,tx-.045),min(.942,tx+.06))
    ty=limit(tank.y-.028,ty-.105,ty+.105)
    -- Follow in small steps and plant the boss between them. The wall is
    -- continuous; its sub-yard drift should not play a constant run cycle.
    local d=dist(b.x,b.y,tx,ty)
    local threshold=b.moving and .014 or .047
    b.tx,b.ty=tx,ty
    local ox,oy=b.x,b.y
    if d>threshold*threshold then
        local remaining=sqrt(d)
        move(b,tx,ty,min(.28*dt,remaining-.012))
    end
    b.moving=dist(ox,oy,b.x,b.y)>1e-10
    local dx,dy=tank.x-b.x,tank.y-b.y
    if dx*dx+dy*dy>.022^2 then b.yaw=math.atan2(dy,dx) end
end
local function newNPCs(count)
    local t={}
    for i=1,count do t[i]={x=.42+.31*cos(i*2*pi/count),y=.04+.56*sin(i*2*pi/count),role=i<=2 and "tank" or "dps",id=i} end
    return t
end
local function assignments(seed)
    local rng=seed
    local function draw(n)
        rng=rng*48271%2147483647
        return 1+rng%n
    end
    -- Lockdown alternates halves of the raid in the PTR footage. Pick which
    -- half the trainee joins, rather than allowing impossible consecutive shifts.
    local opens=draw(2)==1
    local a={lockdown={opens,not opens,opens},apparatus={0,0,0},
        cosmosStartOwn=draw(2)==1,cosmosMirror=draw(2)==1 and 1 or -1,
        massMirror=draw(2)==1 and 1 or -1}
    local eligible=opens and {1,3} or {2}
    local main=eligible[draw(#eligible)]
    a.apparatus[main]=draw(4)
    if #eligible==2 and draw(2)==1 then a.apparatus[main==1 and 3 or 1]=draw(4) end
    return a
end
local function cue(s,key,duration)
    s.cue=key;s.cueEnds=s.time+duration
end
local function setCast(a,finish)
    a.cast=finish
    a.castStart=finish-(a.shield and 2.85 or 2.35)
    a.castName=a.shield and "Extermination Beam" or "Titanic Barrage"
end
local function activeCast(s,a)
    return a.kind=="apparatus" and a.hp>0 and s.time>=a.castStart and s.time<a.cast
end
local function breakCast(s,a,side,byPlayer)
    local spell=a.castName
    a.interruptibleAt=s.time+5
    a.lastInterrupted=s.time
    a.interruptedByPlayer=byPlayer
    local redirect=a.shield
    if redirect then
        a.pullSide=side
        a.tetherOwner=byPlayer and "player" or a.fixate
        a.nextContainment=s.time+1
    end
    setCast(a,s.time+8)
    return spell,redirect
end
local function killApparatus(s,a)
    if a.shatteredAt then return end
    a.shatteredAt=s.time
    a.pullSide=nil;a.tetherOwner=nil
    if s.containment==a then s.containment=nil end
    impact(s,a.x,a.y,.090,"apparatusBreak")
end
local function adds(s)
    local e=s.eclipse
    s.constructs=s.constructs+1
    local wave=s.constructs
    local w={kind="warder",x=e+.24,y=.52,hp=100,health=100,energy=50,born=s.time,wave=wave,
        shieldStage=0,nextResonance=s.time+1.5}
    s.adds[#s.adds+1]=w
    for i=1,4 do
        local own=i==s.assignments.apparatus[wave]
        local a={x=e+.21+.085*i,y=(i-2.5)*.37,kind="apparatus",hp=100,health=100,
            shield=true,born=s.time,wave=wave,own=own,side=1,
            fixate=3+i,slot=i,nextContainment=s.time+1}
        -- The assigned kicker may be different from the first tether target.
        local closest=dist(a.x,a.y,s.player.x,s.player.y)
        a.tetherOwner="player"
        for index,actor in ipairs(s.raid) do
            local d=dist(a.x,a.y,actor.x,actor.y)
            if d<closest then a.tetherOwner,closest=index,d end
        end
        setCast(a,s.time+(own and 6.85 or 4.75+i*.65))
        s.adds[#s.adds+1]=a
    end
    cue(s,"constructs",10)
end
-- The player's half uses the player and slots 3..7 in the larger pull.
-- The other half has its own six actors, including the two NPC tanks.
local opposite={8,9,10,11,1,2}
local function otherSlot(s,i) return s.six and opposite[i] or i+2 end
local function makeNetwork(s,seed,own)
    if not s.six then return EL.ArchaedasPuzzle.New(seed,5,own and 1 or 5):Snapshot() end
    local actors={}
    for i=1,6 do
        actors[i]=own and (i==1 and s.player or s.raid[i+1]) or s.raid[opposite[i]]
    end
    return EL.ArchaedasPuzzle.SixPlayerRing(seed,actors)
end
local function startNetwork(s)
    local seed=(s.seed+7919*s.lockdownWave)%2147483646+1
    local net=makeNetwork(s,seed,true)
    local p=s.player
    local cx=limit(p.x,max(-.65,s.eclipse+.17),.66)
    local cy=limit(p.y,-.65,.65)
    for i,n in ipairs(net.nodes) do
        -- Bind the puzzle to the actors' actual blast locations, not a second
        -- arena. Nobody is teleported when the marks become tethers.
        local actor=i==1 and p or s.raid[i+1]
        n.x,n.y=actor.x,actor.y
        n.goalX,n.goalY=cx+n.goalX*.52,cy+n.goalY*.52
    end
    net.phase="network";net.started=s.time;net.ends=s.time+24
    net.remaining=24;net.nextTick=s.time+1
    s.lastNetworkSeed=seed;s.liveNetwork=EL.ArchaedasPuzzle.Analyze(net)
end
local function stepNetwork(s,dt)
    local net=s.liveNetwork
    if not net then return end
    net.remaining=max(0,net.ends-s.time)
    for i,n in ipairs(net.nodes) do
        local a=i==1 and s.player or s.raid[i+1]
        if i>1 then
            local x,y=a.x,a.y
            move(a,n.goalX,n.goalY,.24*dt)
            a.moving=dist(x,y,a.x,a.y)>1e-10
            if a.moving then a.yaw=math.atan2(a.y-y,a.x-x) end
            a.task="network"
        end
        n.x,n.y=a.x,a.y
    end
    EL.ArchaedasPuzzle.Analyze(net)
    if EL.ArchaedasPuzzle.IsClear(net) then
        net.clearedAt=s.time;net.playerOwned=true;net.playerZ=s.player.z
        s.liveNetwork=nil;s.networkFade=net
        grantAccess(s,78)
        for i=2,#net.nodes do
            local a=s.raid[i+1]
            a.lockAccess=s.access;a.lockEnter=s.time+.65+(i-2)*.22
        end
        s.networkClears=(s.networkClears or 0)+1
        s.networkClearedAt=s.time
    elseif net.remaining<=1e-7 then
        s.liveNetwork=nil
        -- This is a practice deadline, not a confirmed encounter wipe.
        -- Resolve the drill as missed, don't grant the failed group Access.
        hit(s,24,"Lockdown Network timeout","Lines still crossed. You did not earn Access. Stay in the light and keep fighting.")
    elseif s.time>=net.nextTick then
        net.nextTick=net.nextTick+1
        hit(s,1.3,"Lockdown Network","Keep moving until every link is clear. The raid and the Eclipse are still active.")
    end
end
local function marked(self,n)
    local s=self.state
    local own=s.assignments.lockdown[n]
    s.lockdownOwn,s.lockdownWave=own,n
    if not own then
        cue(s,"watchLock",10)
        s.npcLockdown={ends=s.time+6,wave=n}
        local count=s.six and 6 or 5
        for j=1,count do
            local i=otherSlot(s,j)
            local angle=(j+2)*2*pi/count
            local a=s.raid[i]
            local m={x=a.x,y=a.y,tx=limit(s.eclipse+.42+.23*cos(angle),-.90,.9),ty=.42*sin(angle),radius=.13,
                ends=s.time+6,kind="npcLockdown",assigned=i}
            s.marks[#s.marks+1]=m
        end
        return
    end
    s.lockdownEnds=s.time+6
    for i=3,s.six and 7 or 6 do
        local a=s.raid[i]
        local x=limit(a.x+(i%2==0 and .10 or -.09),s.eclipse+.07,.90)
        local y=limit(a.y+(i%2==0 and .14 or -.14),-.87,.87)
        if s.six then
            local angle=(i-3)*2*pi/5
            x,y=limit(s.eclipse+.45+.27*cos(angle),-.9,.9),.43*sin(angle)
        end
        s.marks[#s.marks+1]={x=a.x,y=a.y,tx=x,ty=y,radius=.14,ends=s.time+6,kind="npcLockdown",assigned=i}
    end
    cue(s,"spread",6)
end
local function stepNpcNetwork(s,dt)
    local wave=s.npcLockdown
    if not wave or s.time<wave.ends then return end
    local net=s.npcNetwork
    if not net then
        local seed=(s.seed+6257*wave.wave)%2147483646+1
        net=makeNetwork(s,seed,false)
        local cx=limit(s.eclipse+.45,-.58,.59)
        for i,n in ipairs(net.nodes) do
            local a=s.raid[otherSlot(s,i)]
            n.x,n.y=a.x,a.y
            n.goalX,n.goalY=cx+n.goalX*.57,n.goalY*.80
        end
        s.npcNetwork=net
    end
    local left=max(.02,chronology.npcClear[wave.wave]-s.time)
    for i,n in ipairs(net.nodes) do
        local a=s.raid[otherSlot(s,i)]
        local x,y=a.x,a.y
        local speed=min(.27,sqrt(dist(x,y,n.goalX,n.goalY))/left+.03)
        move(a,n.goalX,n.goalY,speed*dt)
        n.x,n.y=a.x,a.y
        a.moving=dist(x,y,a.x,a.y)>1e-10
        if a.moving then a.yaw=math.atan2(a.y-y,a.x-x) end
        a.task="network"
    end
    EL.ArchaedasPuzzle.Analyze(net)
    if EL.ArchaedasPuzzle.IsClear(net) then
        net.clearedAt=s.time
        s.networkFade=net;s.npcAccess=s.time+78
        for i=1,#net.nodes do
            local a=s.raid[otherSlot(s,i)]
            a.lockAccess=s.npcAccess;a.lockEnter=s.time+i*.20
        end
        s.npcLockdown=nil;s.npcNetwork=nil
    end
end
local function resetArea(s)
    s.events={};s.adds={};s.marks={};s.lanes={};s.masses={};s.access,s.accessCrossBy=nil,nil
    s.npcLockdown,s.npcNetwork,s.liveNetwork,s.networkFade=nil,nil,nil,nil
    for _,a in ipairs(s.raid) do a.lockAccess=nil end
    s.purging,s.purgeStopIssued,s.accessReturnBy=0,nil,nil
    s.nextEclipseTick=s.time+1;s.cue=nil;s.cueEnds=0
end
local function intermission(s)
    local leftover=s.adds
    s.phase=2;s.phaseAt=s.time;s.eclipse=0
    resetArea(s)
    s.adds=leftover
    s.console={x=0,y=0,counter=0,goal=15,playerDeposits=0,npcDeposits=0,
        activeChannels=0,inFlight=0,components=0}
    s.custodianWave=0;s.bossHidden=true;s.bossInRange=false;s.activeTank=nil
    for _,u in ipairs(chronology.uploads) do scheduleAt(s,u[1]-2,"upload",u[2]) end
    scheduleAt(s,214.043,"meltdown")
    for _,impact in ipairs(chronology.lightning) do scheduleAt(s,impact-2,"lightning",impact) end
    schedule(s,2,"whispers")
    cue(s,"mainframe",5)
end
local function upload(s,count)
    s.custodianWave=s.custodianWave+1
    for i=1,count do
        local x=max(s.eclipse+.16,.23)+((i*3+s.custodianWave)%4)*.13
        local y=(i-(count+1)*.5)*.34
        s.adds[#s.adds+1]={x=x,y=y,kind="custodian",own=i==math.ceil(count/2)
          and (s.custodianWave==1 or s.custodianWave==3 or s.custodianWave==5),wave=s.custodianWave,
          hp=100,health=100,born=s.time+2,status="landing",formationIndex=i}
        mark(s,x,y,.13,2,"upload")
    end
    cue(s,"upload",2)
end
local function discharge(s)
    if s.console.discharge then return end
    s.console.discharge=s.time
    hit(s,17,"Core Discharge","Heal up before the 15th core. The shockwave pushes away from the Mainframe.")
    local p=s.player
    local dx,dy=p.x-s.console.x,p.y-s.console.y
    local d=max(.04,sqrt(dx*dx+dy*dy))
    p.x,p.y=limit(p.x+.15*dx/d,-.97,.97),limit(p.y+.15*dy/d,-.97,.97)
    p.tx,p.ty=p.x,p.y
    s.reforming=s.time+2.52;s.events={};s.marks={};s.lanes={}
    cue(s,"discharge",2.52)
end
-- The floor spans two scene units. Match the 7/.43 movement scale.
local bossReach,addReach=7.5*.43/7,6*.43/7
local function finale(s)
    local lingering=s.adds
    s.phase=3;s.phaseAt=s.time
    resetArea(s);s.bossHidden=false
    for _,a in ipairs(lingering) do
        if a.kind~="custodian" then s.adds[#s.adds+1]=a end
    end
    s.console.done=true;s.console.inFlight=0;s.console.activeChannels=0;s.console.components=0
    s.nextComponent=nil
    -- Hidden throughout Meltdown; come back at the restored Mainframe,
    -- then let the tank physically lead us to the new light-side boundary.
    s.boss.x,s.boss.y=s.console.x,s.console.y
    s.boss.tx,s.boss.ty=s.boss.x,s.boss.y;s.boss.moving=false
    s.bossInRange=near(s.player,s.boss,s.melee and bossReach or s.bossRange)
    s.activeTank=tankIndex(s)
    s.reforming=nil
    cue(s,"totality",8)
    for i=1,4 do schedule(s,i*2,"totality") end
    for i,t in ipairs(chronology.verdicts) do
        local at=t-chronology.totality
        schedule(s,at-3.52,"verdictWarn",at+s.time)
        schedule(s,at,"verdict",i)
    end
    for _,t in ipairs(chronology.cosmos) do schedule(s,t-chronology.totality,"cosmos") end
    for _,t in ipairs(chronology.eradicate) do schedule(s,t-chronology.totality-3.5,"eradicate") end
    schedule(s,2,"whispers")
end
local function deposit(s,byPlayer)
    local c=s.console
    c.counter=c.counter+1;c.lastArrival=s.time
    if byPlayer then c.playerDeposits=c.playerDeposits+1 else c.npcDeposits=c.npcDeposits+1 end
    if c.counter>=c.goal then discharge(s) end
end
local function overwriteChannels(s)
    local n=0
    for _,a in ipairs(s.adds) do
        if a.kind=="custodian" and a.hp>0 and a.status=="channeling" then n=n+1 end
    end
    return n
end
local function execEvent(self,e)
    local s=self.state
    local k=e.kind
    local record=s.history
    if #record>=400 then table.remove(record,1) end
    record[#record+1]={at=e.at,seen=s.time,kind=k,data=e.data}
    if k=="lockdown" then marked(self,e.data)
    elseif k=="constructs" then adds(s)
    elseif k=="slams" then
        local caster
        for _,a in ipairs(s.adds) do
            if a.kind=="warder" and a.hp>0 then caster=a;break end
        end
        if caster then
            impact(s,caster.x,caster.y,.23,"warderSlam")
            hit(s,caster.enraged and 48 or 8,"Reverberating Slams","Two raid-wide hits from the Warder. Keep clear of the other mechanics.")
            if not e.data then cue(s,"slams",2.5);schedule(s,1.1,"slams",true) end
        end
    elseif k=="forgeWarn" then
        local id=tankIndex(s)
        local tank=s.raid[id]
        s.forging={x=tank.x,y=tank.y,ends=e.data,tank=id}
        mark(s,tank.x,tank.y,.18,e.data-s.time,"forging")
        cue(s,"forge",e.data-s.time)
    elseif k=="lure" then
        local hitTank=tankIndex(s)
        local anchor=s.forging or s.raid[hitTank]
        s.forging=nil;s.tankTurn=s.tankTurn+1
        local tank=s.raid[hitTank]
        tank.fracturedWill=s.time+50
        tank.knockbackUntil=s.time+1.4
        -- Forking right-angle path from the actual tank impact. Preserve the
        -- log cast anchor; branch sizes and reveal cadence are practice tuning.
        local flip=s.tankTurn%2==0 and -1 or 1
        local x0,y0=limit(anchor.x,-.89,.84),limit(anchor.y,-.67,.67)
        -- PTR footage shows the dark-facing forks continuing well beyond
        -- the Eclipse curtain. It is not a clipping plane for this hazard.
        local function circuitX(dx)
            return limit(x0+(dx<0 and dx*(.50/.19) or dx),-.94,.94)
        end
        local function strip(ax,ay,bx,by,ix)
            local x,y=circuitX(ax),limit(y0+ay*flip,-.92,.92)
            local u,v=circuitX(bx),limit(y0+by*flip,-.92,.92)
            if dist(x,y,u,v)<.024^2 then return end
            local strike=3.10+.16*ix
            lane(s,x,y,u,v,.043,strike,.62,"circuit")
            local l=s.lanes[#s.lanes];l.shows=s.time+ix*.17;l.circuit=s.tankTurn
        end
        strip(0,0,0,.29,0);strip(0,0,0,-.29,0)
        strip(0,.29,.34,.29,1);strip(0,.29,-.19,.29,1)
        strip(0,-.29,.34,-.29,1);strip(0,-.29,-.19,-.29,1)
        strip(.34,.29,.34,.06,2);strip(.34,-.29,.34,-.06,2)
        strip(-.19,.29,-.19,.51,2);strip(-.19,-.29,-.19,-.51,2)
        strip(.34,.06,.52,.06,3);strip(.34,-.06,.52,-.06,3)
        strip(.52,.06,.52,.24,4);strip(.52,-.06,.52,-.24,4)
        strip(-.19,.29,-.19,-.29,3);strip(-.19,0,0,0,4)
        strip(.34,.06,.34,-.06,3);strip(0,0,.34,0,4)
        strip(.52,.06,.52,-.06,4);strip(.34,0,.52,0,5)
        cue(s,"lure",4.4)
        schedule(s,4.5,"bulwark")
    elseif k=="bulwark" then
        local x=limit(s.eclipse+.36,.10,.91)
        lane(s,x,-.65,x+.024,.29,.041,1.25,4.6,"bulwark")
        cue(s,"bulwark",5.5)
    elseif k=="guardian" then
        local count=e.data or 2
        for i=1,count do
            local x=limit(s.eclipse-.40+(i-1)*1.65/max(1,count),-.91,.89)
            local dir=i%2==0 and 1 or -1
            lane(s,x,dir*.94,x+.05,-dir*.94,.032,4+.20*(i-1),2.1,"whirlwind")
        end
        cue(s,"guardian",5.9)
    elseif k=="upload" then upload(s,e.data)
    elseif k=="whispers" then
        hit(s,s.phase==3 and 3.8 or 2.3,"Whispers of the Worldsoul",
            "This pulse is unavoidable. Stay clear of other hazards so healers can recover the raid.")
        schedule(s,2,"whispers")
    elseif k=="meltdown" then
        hit(s,9*(1+.05*overwriteChannels(s)),"Runaway Meltdown",
            "Kill channeling Custodians and deposit their components. Their Overwrite channels increase raid damage.")
        schedule(s,4,"meltdown")
    elseif k=="lightning" then
        mark(s,s.player.x,s.player.y,.15,2,"lightning")
        for i=4,6 do mark(s,s.raid[i].x,s.raid[i].y,.125,2,"lightning") end
        cue(s,"lightning",2)
    elseif k=="totality" then
        hit(s,8,"Totality","This raid-wide pulse hits four times. Save healing room during the transition.")
    elseif k=="eradicate" then
        for i=1,5 do
            local y=(i-3)*.355
            lane(s,-1,y,1,y,.05,2+.25*i,1.3,"eradicate")
        end
        cue(s,"eradicate",5)
        if s.time>=s.phaseAt+210 then schedule(s,30,"eradicate") end
    elseif k=="verdictWarn" then
        local id=tankIndex(s)
        local a=s.raid[id]
        s.verdictTarget={x=a.x,y=a.y,ends=e.data,tank=id}
        local m=mark(s,a.x,a.y,.15,e.data-s.time,"tankVerdict")
        m.tank=id
        cue(s,"verdict",e.data-s.time)
    elseif k=="verdict" then
        local tank=s.raid[tankIndex(s)]
        s.verdictTarget=nil
        tank.nullFracture=s.time+40
        s.massWaves=s.massWaves+1;s.soakIndex=1
        local x=limit(s.eclipse+.23,.52,.925)
        local dir=(s.massWaves%2==0 and -1 or 1)*s.assignments.massMirror
        -- In the log the previous set can still be landing when the next
        -- Verdict is cast. Keep both sets in the world rather than deleting it.
        local old=s.masses
        s.masses={}
        for _,m in ipairs(old) do if not m.landed then s.masses[#s.masses+1]=m end end
        local offsets=chronology.impacts[e.data or 0]
        for i=1,4 do
            local impact=offsets and offsets[i]-chronology.verdicts[e.data] or ({9.5,16.3,22.0,27.0})[i]
            s.masses[#s.masses+1]={x=limit(x+((i%2==0) and .13 or 0),-.9,.94),y=dir*(-.65+(i-1)*.43),
                radius=.138,progress=0,order=i,wave=s.massWaves,born=s.time+1.4,expected=s.time+impact}
        end
        if not e.data or e.data==#chronology.verdicts then
            schedule(s,30-3.52,"verdictWarn",s.time+30)
            schedule(s,30,"verdict")
        end
    elseif k=="cosmos" then
        local own=((s.cosmosWaves%2==0)==s.assignments.cosmosStartOwn)
        s.cosmosWaves=s.cosmosWaves+1
        local mirror=(s.cosmosWaves%2==0 and -1 or 1)*s.assignments.cosmosMirror
        s.cosmos={ends=s.time+6,own=own,mirror=mirror}
        for i=1,own and 2 or 3 do
            local y=mirror*(-.65+(i-1)*.58)
            local bearer=s.raid[6+i]
            -- Personal circles follow their owners. Keep the intended drop
            -- along the light-side margin, separate from the Mass route.
            local point={x=bearer.x,y=bearer.y,tx=min(.94,s.eclipse+.125),ty=y,
                radius=.12,ends=s.time+6,kind="otherStar",assigned=6+i}
            s.marks[#s.marks+1]=point
        end
        cue(s,"cosmos",6)
        if s.cosmosWaves>=#chronology.cosmos then schedule(s,30,"cosmos") end
    end
end
local function resolveCircles(s)
    for i=#s.marks,1,-1 do
        local m=s.marks[i]
        local tank=m.tank and s.raid[m.tank]
        if tank then
            m.x,m.y=tank.x,tank.y
            local cue=s.verdictTarget
            if cue then cue.x,cue.y=m.x,m.y end
        end
        if s.time>=m.ends then
            if m.kind=="otherStar" then
                local a=s.raid[m.assigned] or m
                s.stars[#s.stars+1]={x=a.x,y=a.y,born=s.time,untilTime=s.time+19}
                m.x,m.y=a.x,a.y
            end
            impact(s,m.x,m.y,m.radius,m.kind)
            if near(s.player,m,m.radius) then
                if m.kind=="npcLockdown" then
                    hit(s,62,"Lockdown",s.lockdownEnds and
                        "Your mark overlapped another player. Spread before the six-second mark expires." or
                        "You stayed in another player's six-second blast. Leave the blue rings even when you aren't marked.")
                elseif m.kind=="tankVerdict" then
                    local stacks=s.nullFracture and s.time<s.nullFracture.ends and (s.nullFracture.stacks or 1) or 0
                    if hit(s,40*(1+2*stacks),"Eclipsed Verdict","Stay outside the tank's impact. Null Fracture makes the next hit much worse.") then
                        s.nullFracture={ends=s.time+40,next=stacks>0 and s.nullFracture.next or s.time+1,stacks=stacks+1}
                    end
                elseif m.kind=="forging" then hit(s,43,"Forging Strike","Stay away from the NPC handling the tank strike.")
                else hit(s,37,m.kind=="lure" and "Replication Circuit" or m.kind=="upload" and "Malevolent Upload" or m.kind=="lightning" and "Dark Lightning" or "Darkened Cosmos",
                    "Leave the marked ground before it detonates.") end
            end
            table.remove(s.marks,i)
        end
    end
end
local function distanceToLane(p,l,fraction)
    local dx,dy=l.x2-l.x,l.y2-l.y
    local f=limit(((p.x-l.x)*dx+(p.y-l.y)*dy)/(dx^2+dy^2),0,fraction or 1)
    return dist(p.x,p.y,l.x+dx*f,l.y+dy*f)
end
local function resolveLanes(s)
    for i=#s.lanes,1,-1 do
        local l=s.lanes[i]
        if s.time+1e-8>=l.ends then table.remove(s.lanes,i)
        elseif l.kind=="star" or l.kind=="extermination" or l.kind=="whirlwind" then
            if s.time+1e-8>=(l.nextTick or l.start) and distanceToLane(s.player,l)<=l.width*l.width then
                l.nextTick=s.time+1
                if l.kind=="star" then hit(s,29,"Umbral Constellation","The beam slows and deals damage while you stay in it. Take the route around the stars.")
                elseif l.kind=="extermination" then hit(s,32,"Extermination Beam","Sidestep the beam; kick from the dark side to strip the shield.")
                else hit(s,27,"Directive: Whirlwind","Step sideways out of the guardian's path.") end
            end
        elseif not l.hit and s.time>=l.start and distanceToLane(s.player,l)<=l.width*l.width then
            l.hit=true
            if l.kind=="circuit" then
                if s.lastCircuitHit~=l.circuit then
                    s.lastCircuitHit=l.circuit
                    hit(s,37,"Replication Circuit","Leave the blue branches before the circuit discharges. Step into an empty square.")
                end
            elseif l.kind=="eradicate" then
                if hit(s,46,"Directive: Eradicate","Find the gap between the lightning lines before they activate.") then
                    s.stunnedUntil=s.time+6
                end
            elseif l.kind=="bulwark" then
                if hit(s,39,"Directive: Bulwark","Stay out of the guardian barrier.") then
                    s.stunnedUntil=s.time+2
                    local p=s.player;p.y=limit(p.y+(p.y>=l.y and .15 or -.15),-.97,.97)
                end
            end
        end
    end
end
-- Only the next group should pull. Corruption is the healing absorb,
-- not a fixed countdown: the next hit does triple damage if it remains.
local MASS_ABSORB, MASS_DAMAGE = 7.5, 18
local function waitingForMassHeal(s)
    return (s.massAbsorb or 0)>0.001
end
local function readyMass(s)
    for _,m in ipairs(s.masses) do if not m.landed then return m end end
end
-- Prefer the centre, then a free part of the footprint on either side
-- of a beam. Do not send the helpers into an imminent lightning sweep.
local function laneRisk(s,p)
    for _,l in ipairs(s.lanes) do
        if (l.kind=="star" or l.kind=="eradicate") and l.ends>s.time and l.start<=s.time+.85
            and distanceToLane(p,l)<=(l.width+.018)^2 then return l.kind end
    end
end
local offsets={0,0, 0,1, 0,-1, 1,0, -1,0, .7,.7, .7,-.7, -.7,.7, -.7,-.7}
local function approach(s,m)
    local q=m.slot or {}
    m.slot=q
    for i=1,#offsets,2 do
        q.x,q.y=m.x+offsets[i]*m.radius*.72,m.y+offsets[i+1]*m.radius*.72
        if q.x>s.eclipse+.015 and q.x<=.97 and q.x>=-.97 and abs(q.y)<=.97 and not laneRisk(s,q) then
            return q
        end
    end
end
local function otherRaid(s,dt)
    local e=s.eclipse
    local main=tankIndex(s)
    local m=s.phase==3 and readyMass(s)
    local assist=m and not waitingForMassHeal(s) and s.time>=m.expected-4.75
    local slot=assist and approach(s,m)
    local committed=0
    s.activeTank=(s.phase==1 or s.phase==3) and main or nil
    s.warderTank=nil
    for i,a in ipairs(s.raid) do
        local a1=i*2*pi/#s.raid+s.phaseAt*.013
        local x,y=max(e+.18,.35)+.12*cos(a1),.54*sin(a1)
        a.task,a.soakTarget=nil,nil
        local lockMark
        -- Tanks join their six for the spread and network. After the solve
        -- they resume their tank routes, even while eligible for Access.
        local markedTank=s.six and i<=2 and s.npcLockdown
        if i<=2 and a.lockAccess and s.time>=a.lockAccess then a.lockAccess=nil end
        if s.phase~=2 and i<=2 and not markedTank then
            if i==main then
                local bx,by=tankRoute(s)
                x,y=bx+.09,by+.028
                local strike=s.forging or s.verdictTarget
                if strike and strike.tank==i and s.time<strike.ends then x,y=strike.x,strike.y end
                a.task="boss-tank"
            else
                local w
                for _,v in ipairs(s.adds) do
                    if v.kind=="warder" and v.hp>0 then w=v;break end
                end
                if w then
                    x,y=w.x+(w.x<e and -.09 or .09),w.y-.135
                    a.task="warder-tank";s.warderTank=i
                else
                    local bx,by=tankRoute(s)
                    x,y=bx+.085,by+(i==1 and .18 or -.18)
                    a.task="off-tank"
                end
                if s.time<(a.knockbackUntil or 0) then x=min(.96,x+.13) end
            end
        elseif s.phase==1 then
            local lock
            for _,m in ipairs(s.marks) do if m.assigned==i then lock=m;break end end
            if lock then
                x,y=lock.tx or lock.x,lock.ty or lock.y;a.task="spread";lockMark=lock
            else
                if a.lockAccess then
                    local dark=a.x<e
                    local enter=s.time<a.lockAccess
                    if dark~=enter then
                        local last=s.lastCross
                        local slotOpen=not waitForHealing(s) and (not last or s.time-last.time>=CROSS_GAP)
                            and (not enter or s.time>=(a.lockEnter or 0))
                        x,y=e+(slotOpen and (enter and -.18 or .18) or (dark and -.035 or .035)),a.y
                        a.task=slotOpen and "protected" or "waiting-cross"
                    elseif enter then
                        x,y=e-.18,.75*sin(a1);a.task="protected"
                    else a.lockAccess=nil end
                end
                -- A free tether holder on the lit side brings the orb within
                -- kick range of the opposite group without crossing early.
                if not a.task and a.x>=e then
                    for _,orb in ipairs(s.adds) do
                        if orb.shield and orb.tetherOwner==i then
                            x,y=e+.14,orb.y;a.task="tether";break
                        end
                    end
                end
            end
        elseif s.phase==2 then
            local j=i%5+1
            for _,v in ipairs(s.adds) do
                if v.kind=="custodian" and v.wave==s.custodianWave and v.formationIndex==j then
                    if v.status=="deposited" or v.status=="throwing" then x,y=s.console.x+.03,s.console.y+.07*cos(a1)
                    else x,y=v.x+.09,v.y+.13 end
                    break
                end
            end
        elseif assist and committed<4 then
            if slot then
                x,y=slot.x+.012*cos(a1),slot.y+.012*sin(a1)
                a.task,a.soakTarget="soak",m
            else
                x,y=max(e+.065,m.x),m.y+(m.y>0 and -.20 or .20)
                a.task="dodge"
            end
        end
        for _,m in ipairs(s.marks) do
            if m.kind=="otherStar" and m.assigned==i then
                x,y=m.tx,m.ty;a.task,a.soakTarget,lockMark="star",nil,m;break
            end
        end
        if a.soakTarget then committed=committed+1 end
        local linked=s.liveNetwork and i>=3 and i<=#s.liveNetwork.nodes+1
        if s.npcNetwork then
            if s.six then linked=i>=8 or i<=2 else linked=i>=3 and i<=7 end
        end
        if linked then
            a.task="network"
        else
            local ox,oy=a.x,a.y
            x,y=limit(x,-.97,.97),limit(y,-.97,.97)
            local exact=lockMark or a.role=="tank" or a.task=="soak" or a.task=="star"
            local stop=exact and 0 or a.moving and .007 or .023
            if dist(ox,oy,x,y)>stop*stop then move(a,x,y,.33*dt) end
            if (ox<e)~=(a.x<e) then crossing(s,a.y,"raid") end
            a.moving=dist(ox,oy,a.x,a.y)>1e-10
            if a.moving then a.yaw=math.atan2(a.y-oy,a.x-ox) end
            if lockMark then lockMark.x,lockMark.y=a.x,a.y end
        end
    end
end
local function stepConstructs(s,dt)
    local p=s.player
    for i=#s.adds,1,-1 do
        local a=s.adds[i]
        if a.kind=="warder" and a.hp>0 then
            -- Allow the tank room to finish crossing before the next change.
            -- These turn points are practice calls, not encounter thresholds.
            if a.energy>=62 then a.tankSide=-1
            elseif a.energy<=38 then a.tankSide=1 end
            local side=a.tankSide or 1
            local wasDark=a.x<s.eclipse
            local ox,oy=a.x,a.y
            move(a,s.eclipse+.31*side,.49,.15*dt)
            a.moving=dist(ox,oy,a.x,a.y)>1e-10
            if a.moving then a.yaw=math.atan2(a.y-oy,a.x-ox) end
            if wasDark~=(a.x<s.eclipse) then crossing(s,a.y,"warder") end
            if s.time>=a.nextResonance then
                a.nextResonance=a.nextResonance+1.5
                a.resonanceAt=s.time
                a.energy=limit(a.energy+(a.x<s.eclipse and -3 or 3),0,100)
            end
            a.plating=not s.bossHidden and near(a,s.boss,.19)
            if a.hp<=66-a.shieldStage*33 and a.shieldStage<2 then
                a.shieldStage=a.shieldStage+1;a.absorb=15;a.nextShield=s.time+5;a.shieldPulses=0
            end
            if (a.absorb or 0)>0 and s.time+1e-8>=a.nextShield then
                a.nextShield=a.nextShield+5;a.shieldPulses=a.shieldPulses+1
                s.corruption=(s.corruption or 0)+4*a.shieldPulses
            end
            if a.energy<=0 then wipe(s,"Corruption Overload","The Warder emptied its Resonance in the dark. Tank swaps must move it back into the light.")
            elseif a.energy>=100 and not a.enraged then a.enraged=true end
            local damage=(a.plating and .26 or 5.2)*dt
            local taken=min(a.absorb or 0,damage)
            a.absorb=(a.absorb or 0)-taken
            a.hp=max(0,a.hp-damage+taken)
            a.health=a.hp
        elseif a.kind=="apparatus" and a.hp>0 then
            local onPlayer=a.tetherOwner=="player"
            if a.pullSide then
                local dark=a.pullSide<0
                if onPlayer then dark=p.x<s.eclipse end
                local goal=dark and max(-.96,s.eclipse-.15) or min(.96,s.eclipse+.20)
                move(a,goal,onPlayer and p.y or a.y,.30*dt)
            elseif a.shield then
                local target=onPlayer and p or s.raid[a.tetherOwner]
                move(a,max(s.eclipse+.05,target.x),target.y,.09*dt)
            end
            local current=a.x<s.eclipse and -1 or 1
            if current~=a.side then
                a.side=current;a.pullSide=nil
                if current<0 then a.shield=false;a.destabilizedAt=s.time end
                setCast(a,s.time+6.35)
                crossing(s,a.y,"apparatus")
            end
            if not a.shield then
                a.hp=max(0,a.hp-8.5*dt);a.health=a.hp
                if a.hp==0 then killApparatus(s,a) end
            elseif onPlayer then
                s.containment=a
                if s.time+1e-8>=a.nextContainment then
                    a.nextContainment=a.nextContainment+1
                    hit(s,3.8,"Containment","The tether slows you. Cross once with Access, then kick to bring the Apparatus across.")
                end
            end
            local assist=a.shield and (not a.own or s.time>=a.born+17) and not a.pullSide
                or not a.shield and a.side<0
            if a.hp>0 and assist and activeCast(s,a) and s.time>=a.cast-(a.shield and 1.65 or .42)
               and s.time>=(a.interruptibleAt or 0) then
                -- The simulated kicker reacts to the same window a player sees.
                -- Only breaking a shielded cast redirects the Containment tether.
                breakCast(s,a,a.shield and -1 or 1,false)
            end
            if a.hp>0 and s.time>=a.cast then
                if a.shield then
                    local t=onPlayer and p or s.raid[a.tetherOwner]
                    local dx,dy=t.x-a.x,t.y-a.y
                    local d=max(.02,sqrt(dx*dx+dy*dy))
                    lane(s,a.x,a.y,limit(a.x+dx/d*1.1,-.99,.99),limit(a.y+dy/d*1.1,-.99,.99),
                        .037,1.15,2.0,"extermination")
                    cue(s,"extermination",3.1)
                else
                    hit(s,18,"Titanic Barrage","Interrupt or finish the destabilized Apparatus.")
                    local stacks=1+(s.barrage and s.barrage.stacks or 0)
                    s.barrage={ends=s.time+20,next=s.barrage and s.barrage.next or s.time+1,stacks=stacks}
                end
                setCast(a,s.time+8)
            end
        end
        if a.kind~="custodian" and a.hp<=0 then table.remove(s.adds,i) end
        if s.containment==a and (not a.shield or a.tetherOwner~="player" or a.hp<=0) then s.containment=nil end
    end
end
local function stepCustodians(s,dt)
    if s.reforming then return end
    local c=s.console
    local playerChoice,choiceD,channels,loose,flying=nil,nil,0,0,0
    local throws=s.componentThrows or {}
    s.componentThrows=throws
    for i=#throws,1,-1 do if s.time-throws[i].time>1.0 then table.remove(throws,i) end end
    for _,a in ipairs(s.adds) do
        if a.kind=="custodian" then
            local age=s.time-a.born
            if age>=0 and a.status=="landing" then a.status="channeling" end
            if a.status=="channeling" and (not a.own or age>21) then
                a.hp=max(0,a.hp-(a.own and 7 or 20)*dt);a.health=a.hp
                if a.hp==0 then a.status="component";a.dropAt=s.time end
            end
            if a.status=="component" then
                local d=dist(s.player.x,s.player.y,a.x,a.y)
                local byPlayer=d<=.14^2
                local npc=s.raid[3+((a.formationIndex or 1)-1)%7]
                local npcPicked=not a.own and (near(npc,a,.15) and s.time>=a.dropAt+.8
                    or s.time>=a.dropAt+2.2+(a.y+.7))
                if byPlayer or npcPicked then
                    a.status="throwing";a.arrives=s.time+.51;a.playerPickup=byPlayer
                    local throw={x=a.x,y=a.y,ex=c.x,ey=c.y,time=s.time,own=byPlayer}
                    s.componentThrow=throw;throws[#throws+1]=throw
                    s.lastComponent={picked=s.time,own=byPlayer}
                else
                    local priority=d-(a.own and .42 or 0)
                    if not choiceD or priority<choiceD then playerChoice,choiceD=a,priority end
                    loose=loose+1
                end
            end
            if a.status=="throwing" then
                if s.time>=a.arrives then
                    a.status="deposited";deposit(s,a.playerPickup)
                    if s.reforming then return end
                else flying=flying+1 end
            elseif a.status=="channeling" then channels=channels+1 end
        end
    end
    s.nextComponent=playerChoice
    c.activeChannels,c.components,c.inFlight=channels,loose,flying
end
local function resolveMasses(s,dt)
    local p=s.player
    local first=readyMass(s)
    local count,nearestD,playerD=0,nil,nil
    s.playerSoak,s.nearestMass=nil,nil
    for _,m in ipairs(s.masses) do
        if not m.landed then
            local d=dist(p.x,p.y,m.x,m.y)
            if not nearestD or d<nearestD then s.nearestMass,nearestD=m,d end
            local active=s.time>=m.born
            local soak=active and d<=m.radius^2
            local bodies=0
            if active and m==first and not waitingForMassHeal(s) then
                for _,a in ipairs(s.raid) do
                    if a.soakTarget==m and near(a,m,m.radius) and a.x>s.eclipse and not laneRisk(s,a) then bodies=bodies+1 end
                end
            end
            -- Assistance aims at the reference cadence but requires physical
            -- helpers inside the footprint. Player pull always stacks.
            local baseline=.018
            local rate=baseline
            if bodies>0 then
                local catchup=max(0,(1-m.progress)/max(.08,m.expected-s.time)-baseline)
                rate=rate+min(2.4,catchup)*min(1,bodies/3)
            end
            if soak then
                count=count+1
                rate=rate+.104
                if not playerD or d<playerD then s.playerSoak,playerD=m,d end
            end
            local partners=active and s.team and EL.WorldcoreCoop.Count(s,m,m.radius) or 0
            rate=rate+partners*.104
            m.playerSoaking,m.npcSoakers,m.rate=soak,bodies,active and rate or 0
            m.soaking=soak or bodies>0 or partners>0
            if active then
                m.progress=min(1,m.progress+rate*dt)
                m.eta=(1-m.progress)/rate
                if m.progress>=.9999 then
                    m.landed=true;m.landedAt=s.time;m.eta=0
                    impact(s,m.x,m.y,m.radius,"mass")
                    local absorbed=waitingForMassHeal(s)
                    hit(s,absorbed and MASS_DAMAGE*3 or MASS_DAMAGE,
                        absorbed and "Corrupted Mass overlap" or "Corrupted Mass",
                        absorbed and "Another Mass landed before healers cleared Corruption. Pull one down, step out, and wait for the absorb to clear." or
                            "The landing damages everyone, even outside the circle. Heal up before pulling the next Mass.")
                    s.massAbsorb=(s.massAbsorb or 0)+MASS_ABSORB
                    s.lastMassImpact={order=m.order,wave=m.wave,overlap=absorbed,time=s.time}
                    s.lastMass=s.time
                    s.massLanded=(s.massLanded or 0)+1
                    if s.massLanded%4==0 then s.massClear=true;s.massSetsCleared=s.massSetsCleared+1 end
                end
            else
                m.eta=m.expected-s.time
            end
        end
    end
    local next=readyMass(s)
    s.nextMass=next;s.soakIndex=next and next.order or 5
    s.playerSoakCount=count
    s.massHealRemaining=(s.massAbsorb or 0)/7
    s.massWaiting=next and waitingForMassHeal(s) or false
    s.massRisk=next and (laneRisk(s,p) or (s.cosmos and s.cosmos.own and "cosmos")) or nil
    if next and not s.massRisk and not approach(s,next) then s.massRisk=laneRisk(s,next) end
    s.recommendedMass=next and not s.massRisk and not s.massWaiting and next.x>s.eclipse+.015 and next or nil
    if count>1 then s.soakStatus="overlap"
    elseif s.playerSoak and s.playerSoak.landed then s.soakStatus="landed"
    elseif s.playerSoak and s.playerSoak~=next then s.soakStatus="wrong_order"
    elseif s.playerSoak and s.massWaiting then s.soakStatus="wait"
    elseif s.massRisk then s.soakStatus="avoid"
    elseif s.playerSoak then s.soakStatus="holding"
    elseif s.massWaiting then s.soakStatus="wait"
    elseif next and not s.recommendedMass then s.soakStatus="eclipsed"
    elseif next then s.soakStatus="out"
    else s.soakStatus=nil end
end
local function phaseOneDamage(s,amount)
    -- Avoid a visibly stalled bar: use diminishing returns when well ahead
    -- of the phase's rehearsal pacing, rather than a 40% hard floor.
    local expected=100-.10*s.time
    local pace=limit((s.bossHealth-expected)/10+.55,.20,1)
    s.bossHealth=max(49,s.bossHealth-amount*pace)
end
local planned={lockdown="Lockdown",constructs="Deploy Constructs",lure="Forging Strike",
    guardian="Directive: Whirlwind",upload="Malevolent Upload",eradicate="Directive: Eradicate",
    verdictWarn="Eclipsed Verdict",cosmos="Darkened Cosmos",lightning="Dark Lightning"}
local function instruction(s)
    s.upcoming=nil
    if s.result then return end
    for _,e in ipairs(s.events) do
        if e.at>s.time and planned[e.kind] and (not s.upcoming or e.at<s.upcoming.at) then
            s.upcoming={name=planned[e.kind],at=e.at}
        end
    end
    local p=s.player
    local c=s.cueEnds>s.time and s.cue or nil
    s.crossAdvice=nil
    if s.phase==1 and not s.liveNetwork and not s.lockdownEnds then
        local last=s.lastCross
        local wait=last and max(0,CROSS_GAP-(s.time-last.time)) or 0
        if s.access and s.access>s.time and p.x>=s.eclipse then
            local grace=s.accessCrossBy and max(0,s.accessCrossBy-s.time) or 0
            s.crossAdvice={wait=wait,dark=true,grace=grace}
        elseif p.x<s.eclipse and not s.protected and (s.networkClearedAt or s.accessReturnBy) then
            local grace=s.accessReturnBy and max(0,s.accessReturnBy-s.time) or 0
            s.crossAdvice={wait=wait,dark=false,grace=grace}
        end
    end
    if s.phase==1 then
        if s.liveNetwork then
            local net=s.liveNetwork
            local own=EL.ArchaedasPuzzle.PersonalCrossings(net,1)
            local hub=net.nodes[1].degree==4
            local action=own==0 and "Your links are clear. Give the others room to finish."
                or net.ring and "Two links. Move between your neighbours until all lines turn blue."
                or hub and "Four links: move inside the group."
                or "Three links: take a clear outside corner."
            say(s,"Lockdown Network",action,
                ("%d crossings left. At zero the whole network breaks and grants Access."):format(net.crossingCount),net.ends)
        elseif s.crossAdvice and c~="lure" and c~="forge" then
            local w=s.crossAdvice
            local goal=w.dark and "the Eclipse" or "the light"
            w.heal=waitForHealing(s)
            say(s,w.dark and "Unauthorized Access" or "Void Convulsions",
                w.heal and "Hold at the edge for raid healing."
                or w.wait>0 and ("Move to the edge. Let the last pulse settle (%.1fs), then cross into %s."):format(w.wait,goal)
                or ("CROSS NOW into %s. Go once, not back and forth."):format(goal),
                (w.grace or 0)>0 and (w.dark and "Purging starts in %.1fs. Cross after the last pulse."
                    or "Access expired. You have %.1fs to get back into the light."):format(w.grace)
                or w.dark and ("Purging x%d. Damage increases each second in the light."):format(s.purging)
                or "One crossing, one raid-wide pulse. Let other players cross separately.",
                w.dark and ((w.grace or 0)>0 and s.accessCrossBy or s.access) or s.accessReturnBy)
        elseif s.lockdownEnds then
            say(s,"Lockdown","You are marked. Spread apart before the detonation.",
                "Keep your circle clear of your teammates. The network forms after six seconds.",s.lockdownEnds)
        elseif c=="watchLock" then
            say(s,"Lockdown","Another team is marked. Keep clear of their circles and beams.",
                "Their solved network lets them take the next shift in the Eclipse.",s.cueEnds)
        elseif s.access and p.x>s.eclipse and s.purging>1 then
            say(s,"Unauthorized Access","Cross into the purple half once, then stay inside.",
                "Purging Protocol ramps outside. The buff cuts Eclipse damage; crossing itself hits the raid.",s.access)
        elseif c=="forge" then
            say(s,"Forging Strike","Give the active tank room and prepare to dodge the circuit.",
                "NPC tanks swap after the hit. Don't stand inside the impact circle.",s.cueEnds)
        elseif c=="lure" then
            say(s,"Forging Strike / Replication Circuit","Step off the blue branches into an empty square.",
                "The fractal grows from the tank slam. Standing on a branch slows you; leave before it fires.",s.cueEnds)
        elseif c=="extermination" then
            say(s,"Extermination Beam","Sidestep the beam; interrupt your tether from the dark side.",
                "The bright lane shows the beam before it starts. Don't run along it.",s.cueEnds)
        elseif c=="bulwark" then
            say(s,"Directive: Bulwark","Go around the guardian barrier.",
                "Touching it knocks you away and stuns you for two seconds.",s.cueEnds)
        elseif c=="guardian" then
            say(s,"Directive: Whirlwind","Dodge sideways out of the guardian lanes.",
                "Stay on your assigned side of the Eclipse while moving.",s.cueEnds)
        elseif c=="slams" then
            say(s,"Reverberating Slams","Two raid-wide hits. Avoid other damage during the overlap.",
                "Both slams hit the entire raid. Use Personal if low; there is no safe spot for the slams.",s.cueEnds)
        elseif s.access and s.access-s.time<8 then
            say(s,"Unauthorized Access","Watch the expiration. Return to the lit side when it drops.",
                "Do not cross back early: stay protected on the dark side until your shift ends.",s.access)
        else
            local own,warder
            for _,a in ipairs(s.adds) do
                if a.hp>0 then
                    if a.kind=="warder" then warder=a
                    elseif a.kind=="apparatus" and (a.tetherOwner=="player" or a.own) then
                        if not own or a.tetherOwner=="player" then own=a end
                    end
                end
            end
            if own and own.shield then
                say(s,"Containment Apparatus",s.protected and "Kick its cast from the dark side to take the tether."
                    or "Stay in the light unless you have Access. Let a player inside kick.",
                    "Kick transfers the tether to the interrupter. Only crossing into the Eclipse removes its shield.",own.cast)
            elseif own then
                say(s,"Titanic Barrage","Shield down. Get in reach, attack the orb and kick Barrage.",
                    "Barrage applies a stacking DoT. Players on the lit side can interrupt without crossing.",own.cast)
            elseif not s.access and p.x<s.eclipse then
                say(s,"The Dark Eclipse","Move back to the lit side now.",
                    "Without Unauthorized Access, the dark area deals heavy ticking damage.")
            elseif warder then
                local action=warder.plating and "Attack the boss until the tank separates the Warder."
                    or (warder.absorb or 0)>0 and "Break the Warder's Neutralizing Shield with F."
                    or "Switch to the Warder with F. Stay on your assigned side."
                say(s,"Worldcore Warder",action,
                    "Starts at 50. Light charges, dark drains. At 0 it explodes; at 100 it enrages. NPC tanks handle the swaps.")
            elseif s.access then
                say(s,"Unauthorized Access","Stay on the dark side; damage vulnerable adds.",
                    "The Warder gains Resonance in the light and loses it in the dark. NPC tanks handle the swaps.",s.access)
            else
                say(s,"The Titans' Will","Stay in the light. Keep damage on the boss.",
                    "The Eclipse moves toward the center. Only players with Unauthorized Access should enter it.",chronology.mainframe)
            end
        end
    elseif s.phase==2 then
        if s.reforming then
            say(s,"Core Discharge","The Mainframe is restored. Recover from the knockback and stay in the light.",
                "The boss reforms and then channels four Totality pulses.",s.reforming)
        elseif p.x<s.eclipse then
            say(s,"The Dark Eclipse","Move into the shrinking lit half before returning for a core.",
                "The Eclipse keeps moving during Meltdown. You can no longer stay inside safely.")
        elseif c=="lightning" or c=="upload" then
            say(s,c=="lightning" and "Dark Lightning" or "Malevolent Upload","Dodge the impact circles. Do not soak them.",
                "Kill the Custodians after they land. Run over their cores to send them to the console.",s.cueEnds)
        else
            local dropped
            for _,a in ipairs(s.adds) do if a.kind=="custodian" and a.status=="component" then dropped=a;break end end
            say(s,"Runaway Meltdown",dropped and "Walk over a blue core. It flies to the console on its own." or
                "Kill the Corrupted Custodians to make them drop cores.",
                "No soaking here. Adds amplify Meltdown while channeling. 15/15 cores ends the intermission.",nil)
        end
    elseif p.x<s.eclipse+.028 and s.time-s.phaseAt>8 then
        say(s,"The Dark Eclipse","The lit strip is shrinking. Move ahead of the boundary.",
            "Only move into the numbered soak if it is still reachable without crossing the Eclipse.")
    elseif c=="totality" then
        say(s,"Totality","Heal through four pulses. Move into the lit half.",
            "Damage resumes during the final burn; stay in front of the advancing wall.",s.cueEnds)
    elseif c=="verdict" then
        say(s,"Eclipsed Verdict","Give the active tank room. Get ready to stagger the falling Masses.",
            "The tank impact applies Null Fracture. Your job starts when the Mass circles appear.",s.cueEnds)
    elseif c=="cosmos" and s.cosmos and s.cosmos.own then
        say(s,"Darkened Cosmos","You are marked. Place your star near the lit edge.",
            "It drops at your location after six seconds. Then move away from the links.",s.cueEnds)
    elseif c=="eradicate" and s.soakIndex<=4 and #s.masses>0 then
        say(s,"Eradicate + Corrupted Mass","Dodge the lightning before committing to a soak.",
            ("After the lanes pass, continue on circle %d. Don't pull two Masses down together."):format(s.soakIndex),s.cueEnds)
    elseif s.soakIndex<=4 and #s.masses>0 then
        say(s,"Corrupted Mass",s.massWaiting and "Wait outside until Corruption is healed off." or
            ("Pull Mass %d down. Leave the other circles empty."):format(s.soakIndex),
            "Under a Mass it falls faster. Each impact hits the whole raid and absorbs healing.",
            s.massWaiting and s.time+s.massHealRemaining or nil)
    elseif c=="cosmos" then
        say(s,"Darkened Cosmos","Other players are marked. Keep clear of the star placements.",
            "Keep attacking. Watch for the lines that form between their stars.",s.cueEnds)
    elseif c=="eradicate" then
        say(s,"Directive: Eradicate","Move into a gap between the lightning lines.",
            "The guardians sweep right across the room. Keep dealing damage from the safe lane.",s.cueEnds)
    else
        say(s,"Totality","Keep attacking and retreat ahead of the Eclipse.",
            "Kill the boss before the dark wall covers the room.",nil)
    end
end
function F.New(seed,checkpoint)
    seed=tonumber(seed) or 1
    if seed~=seed or seed==math.huge or seed==-math.huge then seed=1 end
    seed=limit(math.floor(seed),1,2147483646)
    local p={x=.58,y=-.13,tx=.58,ty=-.13}
    local s={seed=seed,phase=1,phaseAt=0,time=0,health=100,raidHealth=100,recoveries=0,bossHealth=100,player=p,
        boss={x=.02,y=.15,yaw=math.pi,tx=.02,ty=.15},eclipse=-1,
        routePhase=(seed%19)*2*math.pi/19,activeTank=1,bossRange=1.04,
        events={},history={},marks={},lanes={},adds={},masses={},stars={},
        six=checkpoint=="ring",raid=newNPCs(checkpoint=="ring" and 11 or 9),assignments=assignments(seed),massWaves=0,massSetsCleared=0,cosmosWaves=0,constructs=0,tankTurn=0,
        soakIndex=1,purging=0,cueEnds=0,checkpoint=checkpoint or "pull",
        nextEclipseTick=1,nextCast=0,nextUse=0}
    local openingX,openingY=tankRoute(s)
    s.boss.x,s.boss.y=openingX+.04,openingY
    s.boss.tx,s.boss.ty=s.boss.x,s.boss.y
    s.raid[1].x,s.raid[1].y=s.boss.x+.095,s.boss.y+.028
    s.raid[2].x,s.raid[2].y=s.boss.x+.075,s.boss.y-.19
    s.bossInRange=near(p,s.boss,s.bossRange)
    local self=setmetatable({state=s},F)
    if checkpoint=="mainframe" then
        s.time=chronology.mainframe;s.bossHealth=75
        intermission(s)
    elseif checkpoint=="totality" or checkpoint=="mass" then
        s.time=chronology.totality;s.bossHealth=75
        s.eclipse=(s.time-chronology.mainframe)/(chronology.enrage-chronology.mainframe)
        s.console={x=0,y=0,counter=15,goal=15,playerDeposits=0,npcDeposits=15}
        finale(s)
        if checkpoint=="mass" then
            -- Skip the already witnessed Totality intro, not the Verdict windup.
            s.time=chronology.verdict-3.85;s.phaseAt=chronology.totality
            local filtered={}
            for _,e in ipairs(s.events) do if e.at>=s.time then filtered[#filtered+1]=e end end
            s.events=filtered;s.cue=nil;s.cueEnds=0;s.nextEclipseTick=s.time+1
            schedule(s,2,"whispers")
            s.eclipse=(s.time-chronology.mainframe)/(chronology.enrage-chronology.mainframe)
            local bx,by=tankRoute(s)
            s.boss.x,s.boss.y,s.boss.tx,s.boss.ty=bx,by,bx,by
            s.raid[1].x,s.raid[1].y=bx+.09,by+.028
            s.raid[2].x,s.raid[2].y=bx+.08,by-.18
            p.x,p.y=bx+.19,by-.39;p.tx,p.ty=p.x,p.y
            s.bossInRange=true
        end
    else
        if checkpoint=="apparatus" then
            s.time=chronology.constructs[1]-.65;s.tankTurn=1
            s.bossHealth=96
            s.eclipse=-1+s.time/chronology.mainframe
            -- This checkpoint trains the first wave even if a Full Pull seed
            -- would give its personal kick to the later side.
            s.assignments.apparatus[1]=s.assignments.apparatus[1]>0 and s.assignments.apparatus[1] or 1+(seed%4)
            s.assignments.apparatus[2]=0
            s.assignments.lockdown={true,false,true}
            local bx,by=tankRoute(s)
            s.boss.x,s.boss.y,s.boss.tx,s.boss.ty=bx,by,bx,by
            local tank=s.raid[tankIndex(s)]
            tank.x,tank.y=bx+.09,by+.028
            s.activeTank=tankIndex(s)
            p.x,p.y=s.eclipse+.095,(s.assignments.apparatus[1]-2.5)*.37
            grantAccess(s,58)
            p.tx,p.ty=p.x,p.y
            s.nextEclipseTick=s.time+1;s.bossInRange=true
        else
            s.checkpoint=s.six and "ring" or "pull"
        end
        for n,t in ipairs(chronology.marks) do if t>=s.time then scheduleAt(s,t,"lockdown",n) end end
        for _,t in ipairs(chronology.constructs) do if t>=s.time then scheduleAt(s,t,"constructs") end end
        for i,t in ipairs(chronology.forging) do if t>=s.time then
            scheduleAt(s,t-chronology.forgeCast[i],"forgeWarn",t);scheduleAt(s,t,"lure")
        end end
        for _,w in ipairs(chronology.whirlwinds) do if w[1]>=s.time then scheduleAt(s,w[1]-4,"guardian",w[2]) end end
        for _,t in ipairs(chronology.slams) do if t>=s.time then scheduleAt(s,t,"slams") end end
    end
    local look=s.phase==2 and s.console or s.boss
    p.yaw=math.atan2(look.y-p.y,look.x-p.x)
    p.displayYaw=p.yaw
    instruction(s)
    return self
end
function F:SetTarget(x,y)
    local s=self.state
    if type(x)~="number" or type(y)~="number" or x~=x or y~=y or s.result then return false end
    s.player.tx,s.player.ty=limit(x,-.97,.97),limit(y,-.97,.97)
    return true
end
local function attackTarget(s,target,melee)
    if s.result or s.bossHealth<=0 then return end
    local p=s.player
    local best,score,distant,distance
    local reach=melee and addReach or .64
    local bossInRange=s.bossInRange
    if melee then bossInRange=not s.bossHidden and near(p,s.boss,bossReach) end
    if target~="boss" and target~=s.boss then
        for _,a in ipairs(s.adds) do
            if a.hp>0 and a.born<=s.time and (not a.shield or target==a)
               and (target or a.kind~="warder" or not a.plating or not bossInRange) then
                local dd=dist(p.x,p.y,a.x,a.y)
                -- A dropped shield is a short kill window; don't let a nearby
                -- Warder intercept F while the Apparatus is within shot range.
                local priority=dd
                if a.kind=="apparatus" then
                    priority=priority-((a.tetherOwner=="player" or a.own) and 2 or 1)
                elseif melee and a.kind=="custodian" and a.own then
                    priority=priority-1
                end
                if dd<=reach^2 and (a==target or not target and (not score or priority<score)) then
                    best,score=a,priority
                    if a==target then break end
                elseif melee and s.bossHidden and not target and (not distance or dd<distance) then
                    distant,distance=a,dd
                end
            end
        end
    end
    if best then return best,reach end
    if (not target or target=="boss" or target==s.boss) and not s.bossHidden then
        return s.boss,melee and bossReach or s.bossRange
    end
    return distant,reach
end
function F.MeleeTarget(s) return attackTarget(s,nil,true) end
local function constructKey(a)
    if a.kind=="custodian" then return 100+10*a.wave+a.formationIndex end
    return 10*a.wave+(a.slot or 0)
end
local function hitConstruct(s,best,amount)
    if best.kind=="warder" and not s.bossHidden and near(best,s.boss,.19) then amount=amount*.05 end
    if best.shield then amount=amount*.01 end
    local shield=min(best.absorb or 0,amount)
    best.absorb=(best.absorb or 0)-shield
    best.hp=max(0,best.hp-amount+shield);best.health=best.hp
    if best.hp==0 then
        if best.kind=="custodian" then best.status="component";best.dropAt=s.time
        elseif best.kind=="apparatus" then killApparatus(s,best) end
    end
end
local constructDamage=29
function F.TeamHit(s,key,hits)
    if hits%1~=0 or hits>14 then return end
    for _,a in ipairs(s.adds) do
        if a.hp>0 and constructKey(a)==key and a.status~="landing" then
            hitConstruct(s,a,hits*constructDamage)
            return true
        end
    end
end
function F:Damage(target)
    local s=self.state
    if s.result or s.time<s.nextCast or s.time<(s.stunnedUntil or 0) then return false end
    local best,reach=attackTarget(s,target,s.melee)
    if not best or s.melee and not EL.InMelee(s,best,reach) then return false end
    if best~=s.boss then
        -- Count shots on the wire. Mitigation is local to the target.
        if s.team then EL.WorldcoreCoop.Strike(s,constructKey(best),1) end
        hitConstruct(s,best,constructDamage)
        s.lastShot={x=best.x,y=best.y,time=s.time,target=best.kind}
    elseif s.melee or near(s.player,s.boss,reach) then
        if s.phase==1 then phaseOneDamage(s,.34)
        else
            local expected=75-.185*(s.time-s.phaseAt)
            local pace=limit((s.bossHealth-expected)/7+.65,.28,1)
            s.bossHealth=max(0,s.bossHealth-(s.time>=chronology.wipe and .42 or .185)*pace)
        end
        s.lastShot={x=s.boss.x,y=s.boss.y,time=s.time,target="boss"}
    else return false end
    s.nextCast=s.time+.70
    return true
end
function F:InterruptCast()
    local s=self.state
    if s.result then return nil end
    local p=s.player
    local best,d
    for _,a in ipairs(s.adds) do
        if activeCast(s,a) then
            local dd=dist(p.x,p.y,a.x,a.y)
            local priority=dd-(a.own and .24 or 0)-(dd<=.52^2 and 4 or 0)
            if not d or priority<d then best,d=a,priority end
        end
    end
    if not best then return nil end
    return {name=best.castName,start=best.castStart,ends=best.cast,x=best.x,y=best.y,
        remaining=best.cast-s.time,inRange=near(p,best,.52),
        interruptible=s.time>=(best.interruptibleAt or 0),assigned=best.own,slot=best.slot,target=best,
        shield=best.shield,onPlayer=best.tetherOwner=="player"}
end
function F:Use()
    local s=self.state
    local function respond(result,cast,redirect)
        s.interruptFeedback={result=result,time=s.time,name=cast and cast.name,redirect=redirect,
            x=cast and cast.x,y=cast and cast.y,slot=cast and cast.slot}
        return result=="interrupted",result
    end
    if s.result then return respond("finished") end
    if s.time<s.nextUse then return respond("cooldown") end
    if s.time<(s.stunnedUntil or 0) then return respond("stunned") end
    local cast=self:InterruptCast()
    if not cast then return respond("no_cast") end
    if not cast.inRange then return respond("out_of_range",cast) end
    if not cast.interruptible then return respond("immune",cast) end
    local side=s.player.x<s.eclipse and -1 or 1
    local _,redirect=breakCast(s,cast.target,side,true)
    s.nextUse=s.time+2.25
    s.lastUse="Interrupt"
    s.kickAt=s.time
    return respond("interrupted",cast,redirect and (side<0 and "into_eclipse" or "stays_in_light") or nil)
end
function F:Defensive()
    local s=self.state
    if s.result or s.time<(s.defensiveReady or 0) then return false end
    s.defensiveReady=s.time+55;s.defensiveUntil=s.time+6
    return true
end
local function stepFight(self,dt)
    local s=self.state
    local p=s.player
    local wasDark=p.x<s.eclipse
    if s.phase==1 then
        s.eclipse=-1*(1-min(1,s.time/chronology.mainframe))
    else
        s.eclipse=min(1.02,max(0,(s.time-chronology.mainframe)/(chronology.enrage-chronology.mainframe)))
    end
    local speed=s.time<(s.slowUntil or 0) and .13 or s.containment and .43*.70 or .43
    for _,m in ipairs(s.marks) do
        if m.kind=="lure" and near(p,m,m.radius) then speed=min(speed,.13);break end
    end
    for _,l in ipairs(s.lanes) do
        if l.kind=="circuit" and s.time>l.shows and s.time<l.ends then
            local progress=min(1,(s.time-l.shows)/.31)
            if distanceToLane(p,l,progress)<=l.width*l.width then speed=min(speed,.086);break end
        elseif l.kind=="star" and s.time>=l.start and s.time<l.ends then
            if distanceToLane(p,l)<=l.width*l.width then speed=min(speed,.43*.30) end
        end
    end
    if s.liveNetwork then speed=speed*.40 end
    local stunned=s.time<(s.stunnedUntil or 0)
    if self.controls then
        if stunned then self.avatar._jumpQueued=false end
        EL.Simulation.MoveAvatar(self.avatar,p,stunned and {} or self.controls,dt,7/.43,s.time,stunned and 0 or speed/.43,.97)
    elseif not stunned then
        move(p,p.tx,p.ty,speed*dt)
    end
    local dark=p.x<s.eclipse
    if dark then
        s.accessCrossBy,s.purging,s.purgeStopIssued=nil,0,nil
    else
        s.accessReturnBy=nil
    end
    if s.access and s.time>=s.access then
        s.accessReturnBy=dark and s.access+ACCESS_RETURN_GRACE or nil
        s.access,s.accessCrossBy,s.purging,s.purgeStopIssued=nil,nil,0,nil
    end
    if wasDark~=dark then crossing(s,p.y,"player") end
    s.protected=dark and s.access and s.access>s.time or nil
    if s.time+1e-8>=s.nextEclipseTick then
        local pulse=s.nextEclipseTick
        s.nextEclipseTick=pulse+1
        if dark then
            if s.time>=(s.accessReturnBy or 0) then
                hit(s,s.access and 2.6 or s.phase==3 and 15 or 13,"The Dark Eclipse",
                    "Stay in the light unless your Lockdown group earned Unauthorized Access.")
            end
        elseif s.access and s.time+1e-8>=(s.accessCrossBy or 0) then
            s.purging=s.purging+1
            hit(s,min(14,s.purging*1.1),"Purging Protocol","Once the network clears, cross into the Eclipse. The damage ramps if you remain outside.")
        elseif not s.access and s.phase==1 and math.floor(pulse+1e-8)%2==0 then
            hit(s,2.1,"Resonance of the Worldsoul","This pulse is unavoidable on the lit side. Keep clear of avoidable damage.")
        end
    end
    if s.barrage then
        if s.time+1e-8>=s.barrage.next and s.barrage.next<=s.barrage.ends+1e-8 then
            s.barrage.next=s.barrage.next+1
            hit(s,2.3*(s.barrage.stacks or 1),"Titanic Barrage","Interrupt or finish the destabilized Apparatus. Barrage leaves a damage-over-time effect.")
        end
        if s.barrage and s.time+1e-8>=s.barrage.ends then s.barrage=nil end
    end
    if s.nullFracture then
        if s.time+1e-8>=s.nullFracture.next and s.nullFracture.next<=s.nullFracture.ends+1e-8 then
            s.nullFracture.next=s.nullFracture.next+1
            hit(s,3.1*(s.nullFracture.stacks or 1),"Null Fracture","You were caught by the tank slam. Leave its impact before the next Verdict.")
        end
        if s.nullFracture and s.time+1e-8>=s.nullFracture.ends then s.nullFracture=nil end
    end
    if s.result then return end
    local heal=(s.phase==2 and 5.2 or s.phase==3 and 7.0 or 3.8)*dt
    local massHeal=min(s.massAbsorb or 0,heal)
    s.massAbsorb=(s.massAbsorb or 0)-massHeal
    heal=heal-massHeal
    local absorbed=min(s.corruption or 0,heal)
    s.corruption=(s.corruption or 0)-absorbed
    s.health=min(100,s.health+heal-absorbed)
    -- Aggregate raid health is a rehearsal model, not Combat Log player HP.
    -- The Corruption heal absorb stops raid recovery until it has been healed.
    if s.massAbsorb<=.001 then s.raidHealth=min(100,s.raidHealth+12*dt) end
    resolveCircles(s);resolveLanes(s)
    if s.result then return end
    stepNpcNetwork(s,dt)
    if s.lockdownEnds and s.time>=s.lockdownEnds then
        impact(s,p.x,p.y,.17,"npcLockdown")
        s.lockdownEnds=nil
        startNetwork(s)
    end
    stepNetwork(s,dt)
    if s.result then return end
    local done
    repeat
        done=true
        for i,e in ipairs(s.events) do
            if s.time+1e-8>=e.at then table.remove(s.events,i);execEvent(self,e);done=false;break end
        end
    until done or s.result
    if s.result then return end
    otherRaid(s,dt)
    moveBoss(s,dt)
    s.bossInRange=not s.bossHidden and near(p,s.boss,s.melee and bossReach or s.bossRange)
    if s.phase==1 then
        stepConstructs(s,dt)
        phaseOneDamage(s,.09*dt)
        -- Arena centre is x=0. Meltdown is triggered by the wall, not HP.
        if s.eclipse>=0 then intermission(s) end
    elseif s.phase==2 then
        stepConstructs(s,dt)
        stepCustodians(s,dt)
        -- The deposit, not the reference pull's clock, ends Meltdown.
        if s.reforming and s.time+1e-8>=s.reforming then finale(s) end
        if s.phase==2 and s.time-s.phaseAt>=110 then wipe(s,"Runaway Meltdown","The console was not restored in time. Keep killing and depositing each wave.") end
    else
        stepConstructs(s,dt)
        if s.cosmos and s.time>=s.cosmos.ends then
            if s.cosmos.own then
                impact(s,p.x,p.y,.14,"otherStar")
                local star={x=p.x,y=p.y,born=s.time,untilTime=s.time+20}
                s.stars[#s.stars+1]=star
            end
            local first=#s.stars-2
            for i=max(1,first),#s.stars-1 do
                local a,b=s.stars[i],s.stars[i+1]
                if dist(a.x,a.y,b.x,b.y)>.001 then lane(s,a.x,a.y,b.x,b.y,.034,.85,19,"star") end
            end
            s.lastStarAt=s.time;s.cosmos=nil;s.cosmosDone=true
        end
        for i=#s.stars,1,-1 do if s.stars[i].untilTime<=s.time then table.remove(s.stars,i) end end
        resolveMasses(s,dt)
        s.practiceTail=s.time>=chronology.wipe
        s.bossHealth=max(0,s.bossHealth-(s.practiceTail and .295 or .098)*dt)
        if s.bossHealth<=0 and not s.result then s.result="won";say(s,"Echo of Archaedas defeated","Heroic rehearsal complete.","You survived Lockdown, rebuilt the Mainframe and finished the final burn.")
        elseif s.eclipse>=.985 then wipe(s,"The Dark Eclipse","The arena is fully eclipsed. Do more damage while using the remaining lit floor.") end
    end
    instruction(s)
end
function F:Advance(dt,controls)
    local s=self.state
    if type(dt)~="number" or dt~=dt or dt<0 or s.result then return s end
    self.controls=controls
    if controls then
        self.avatar=self.avatar or EL.Simulation.NewAvatar()
        if controls.jump then self.avatar._jumpQueued=true end
    end
    dt=min(dt,.25)
    while dt>1e-8 and not s.result do
        local step=min(dt,controls and 1/60 or 1/30)
        s.time=s.time+step
        local prior=s.lastMistake
        stepFight(self,step)
        dt=dt-step
        if self.learningStops and s.lastMistake~=prior and s.lastMistake and s.lastMistake.mechanical then break end
    end
    return s
end
