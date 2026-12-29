local prefix=arg and arg[1] or "EncounterLab/"
local EL={}
assert(loadfile(prefix.."Simulation.lua"))("EncounterLab",EL)
assert(loadfile(prefix.."ArchaedasPuzzle.lua"))("EncounterLab",EL)
assert(loadfile(prefix.."ArchaedasFight.lua"))("EncounterLab",EL)
local F=EL.ArchaedasFight
local checks=0
local function check(name,run)
    run();checks=checks+1;print("PASS "..name)
end
local function untilTime(f,t)
    while f.state.time+1e-6<t and not f.state.result do f:Advance(.10) end
end
check("Containment initially tethers the nearest body independently of the kick assignment",function()
    local function spawn(nearPlayer)
        local f=F.New(13,"apparatus");local s=f.state
        local p=s.player
        local x,y=-1+35/210+.295,-.555
        if nearPlayer then p.x,p.y=x,y else p.x,p.y=.95,.92 end
        p.tx,p.ty=p.x,p.y
        for i,a in ipairs(s.raid) do a.x,a.y=i==6 and x+.05 or .8,.8 end
        s.raid[6].y=y
        s.time=F.Timeline.constructs[1]-.01
        f:Advance(.015)
        local a=s.adds[2]
        assert(a.slot==1 and a.tetherOwner==(nearPlayer and "player" or 6))
        return f,s,a
    end
    local other,raid,orb=spawn(false)
    raid.adds={orb}
    local holder=raid.raid[6]
    holder.x,holder.y=raid.eclipse+.60,orb.y
    untilTime(other,orb.castStart+.25)
    assert(holder.task=="tether" and holder.x>raid.eclipse and orb.x-raid.eclipse<.42,
        "light-side holder must bring its tether into reach of the dark-side interrupt")
    local f,s,a=spawn(true)
    s.adds={a};s.events={};s.nextEclipseTick=99
    s.player.x=.90;s.player.tx=.90
    f:Advance(.1)
    assert(s.containment==a,"distance alone must not clear a tether")
    untilTime(f,a.born+1.1)
    assert(s.lastDamage and s.lastDamage.name=="Containment")
end)
check("Extermination and Whirlwind tick once per second only while standing in a lane",function()
    for _,kind in ipairs({"extermination","whirlwind"}) do
        local f=F.New(41);local s=f.state
        s.events={};s.nextEclipseTick=99
        local p=s.player
        s.lanes={{kind=kind,start=.1,ends=2.1,x=-1,y=p.y,x2=1,y2=p.y,width=.025}}
        untilTime(f,1.2)
        assert(#s.damageRecap==2,kind.." needs a second pulse")
        local hits=s.damageRecap
        assert(math.abs(hits[2].time-hits[1].time-1)<.001)
        untilTime(f,2.2);assert(#hits==2)
    end
end)
check("Barrage and Null Fracture include the last tick, without drifting",function()
    for _,key in ipairs({"barrage","nullFracture"}) do
        local f=F.New(41);local s=f.state
        s.events={};s.nextEclipseTick=99
        local duration=key=="barrage" and 20 or 40
        s[key]={ends=duration,next=1,stacks=1}
        for i=1,duration do
            untilTime(f,i+.1)
            assert(s.lastDamage and math.abs(s.lastDamage.time-i)<.001,key.." tick "..i)
        end
        assert(not s[key])
    end
end)
local function solve(f)
    local s=f.state
    if not s.liveNetwork then return end
    local n=s.liveNetwork.nodes[1]
    assert(f:SetTarget(n.goalX,n.goalY))
    for _=1,240 do if s.result or not s.liveNetwork then break end;f:Advance(.10) end
    assert(s.access and not s.result,"network failed: "..tostring(s.reason))
end
local function moveAwayForSpread(f)
    assert(f:SetTarget(.93,-.9))
end
local function opening(f)
    moveAwayForSpread(f);untilTime(f,6.1)
    assert(f.state.lockdownEnds and f.state.mechanic=="Lockdown")
    untilTime(f,12.05)
    assert(f.state.liveNetwork,"network is not in the live arena")
end
check("12-player solo ring binds both groups of six to separate actors",function()
    for _,seed in ipairs({4,12,22,44}) do
        local f=F.New(seed,"ring");local s=f.state
        assert(#s.raid==11 and s.checkpoint=="ring")
        opening(f)
        local net=s.liveNetwork
        assert(net.ring and #net.nodes==6 and #net.edges==6 and net.crossingCount>0)
        for i,n in ipairs(net.nodes) do
            local a=i==1 and s.player or s.raid[i+1]
            local degree=0
            for _,e in ipairs(net.edges) do if e.a==i or e.b==i then degree=degree+1 end end
            assert(degree==2 and n.x==a.x and n.y==a.y)
        end
        solve(f)
        assert(s.raid[7].lockAccess==s.access and not s.raid[8].lockAccess)
    end
    local f=F.New(1,"ring");local s=f.state
    moveAwayForSpread(f);untilTime(f,6.1)
    assert(#s.marks==6 and s.raid[1].task=="spread" and not s.lockdownEnds)
    untilTime(f,12.1)
    assert(s.npcNetwork.ring and not s.liveNetwork and not s.access)
    for i,id in ipairs({8,9,10,11,1,2}) do
        local n,a=s.npcNetwork.nodes[i],s.raid[id]
        assert(n.x==a.x and n.y==a.y and a.task=="network")
    end
    untilTime(f,30)
    assert(s.npcAccess and s.raid[11].lockAccess==s.npcAccess and not s.raid[7].lockAccess and not s.access)
end)
check("spread becomes visible links with no teleport, automatic Access and no prompt",function()
    local f=F.New(4)
    local s=f.state
    moveAwayForSpread(f);untilTime(f,12.0)
    local p=s.player
    local x,y,z=p.x,p.y,p.z
    untilTime(f,12.1)
    assert(s.liveNetwork and not s.prompt)
    assert(p.x==x and p.y==y and p.z==z)
    local time=s.time
    solve(f)
    assert(s.time>time and s.access-s.time>77.8 and not s.liveNetwork and not s.prompt)
    assert(s.action:find("Eclipse",1,true) and s.networkClears==1 and s.lastNetworkSeed)
    assert(s.networkFade and s.networkFade.playerOwned and s.networkFade.crossingCount==0)
    assert(s.networkFade.clearedAt==s.networkClearedAt and s.raid[3].lockAccess==s.access and not s.raid[7].lockAccess)
    local npc=s.raid[3]
    local x=npc.x
    f:Advance(.20)
    assert(npc.task=="waiting-cross" and npc.x<x and not s.prompt)
    assert(s.access>s.time and s.player==p)
end)
check("Access group staggers crossings and each crossing is raid damage",function()
    local f=F.New(4)
    opening(f);solve(f)
    local s=f.state
    local prev
    local count=0
    local before=s.raidHealth
    assert(s.crossAdvice and s.crossAdvice.dark)
    for _=1,130 do
        f:Advance(.10)
        local c=s.lastCross
        if c and c.who=="raid" and c~=prev then
            if prev then assert(c.time-prev.time>=.899,"NPCs crossed together") end
            prev=c;count=count+1
            assert(s.raidHealth<before and not s.result)
        end
        if count==4 then break end
    end
    assert(count==4 and s.npcCrossCount==4)
    local edge=s.eclipse
    local p=s.player
    p.x,p.y=edge+.008,-.9;p.tx,p.ty=p.x,p.y
    local c=s.crossCount
    f:SetTarget(edge-.075,p.y);f:Advance(.07)
    assert(s.crossCount==c+1 and s.lastCross.who=="player")
    f:SetTarget(edge+.11,p.y);f:Advance(.24)
    assert(s.crossCount==c+2 and s.crossOverlap.burst>=2 and not s.result and s.raidHealth<95)
end)
check("fresh Access starts one-second Purging stacks without extending Access",function()
    local f=F.New(4)
    opening(f);solve(f)
    local s=f.state
    local clear=s.networkClearedAt
    assert(math.abs(s.accessCrossBy-clear-1)<.001 and math.abs(s.access-clear-78)<.001)
    assert(s.crossAdvice and s.crossAdvice.dark and s.action:find("Eclipse",1,true))
    s.player.x,s.player.y=.91,-.91
    f:SetTarget(.91,-.91)
    untilTime(f,clear+.8)
    assert(s.purging==0 and (not s.lastMistake or s.lastMistake.name~="Purging Protocol"))
    untilTime(f,clear+1.15)
    assert(s.purging==1 and s.lastDamage.name=="Purging Protocol")
    local amount=s.lastDamage.amount
    untilTime(f,clear+2.15)
    assert(s.purging==2 and s.lastDamage.amount>amount)
    untilTime(f,clear+4.15)
    assert(s.lastMistake and s.lastMistake.name=="Purging Protocol" and s.lastMistake.mechanical)
end)
check("the first crossing uses up the grace; stepping back out does not renew it",function()
    local f=F.New(4)
    opening(f);solve(f)
    local s=f.state
    local p=s.player
    p.x,p.y=s.eclipse+.01,-.9
    f:SetTarget(s.eclipse-.065,p.y);f:Advance(.19)
    assert(p.x<s.eclipse and not s.accessCrossBy and s.raidHealth<100)
    f:SetTarget(s.eclipse+.13,p.y);f:Advance(.25)
    assert(p.x>s.eclipse and not s.accessCrossBy)
    untilTime(f,s.time+1.1)
    assert(s.purging>0)
end)
check("continued Purging never pauses twice for the same stay in the light",function()
    local f=F.New(4)
    opening(f);solve(f)
    local s=f.state
    local clear=s.networkClearedAt
    s.player.x,s.player.y=.91,-.91
    f:SetTarget(.91,-.91)
    untilTime(f,clear+13)
    local stop=s.lastMistake
    assert(stop and stop.name=="Purging Protocol" and stop.mechanical)
    untilTime(f,clear+19)
    assert(s.lastDamage.name=="Purging Protocol","continuing cannot turn off damage")
    assert(s.lastMistake==stop or not s.lastMistake.mechanical,"same exposure must not open another review")
end)
check("Access expiry allows a short exit but no protection on re-entry",function()
    local f=F.New(4)
    opening(f);solve(f)
    local s=f.state
    local p=s.player
    p.x,p.y=s.eclipse-.055,-.9
    f:SetTarget(p.x,p.y)
    local expires=s.time+.10
    s.access=expires;s.nextEclipseTick=expires+.15
    untilTime(f,expires+1.6)
    assert(not s.access and s.accessReturnBy and s.accessReturnBy>s.time)
    assert(not s.lastMistake or s.lastMistake.name~="The Dark Eclipse")
    f:SetTarget(s.eclipse+.06,p.y);f:Advance(.25);f:Advance(.20)
    assert(p.x>s.eclipse and not s.accessReturnBy)
    f:SetTarget(s.eclipse-.055,p.y);f:Advance(.25);f:Advance(.20)
    untilTime(f,s.time+1.05)
    assert(s.lastMistake and s.lastMistake.name=="The Dark Eclipse")
end)
check("a bad live network does not stop casts and times out without granting Access",function()
    local f=F.New(4)
    opening(f)
    local s=f.state
    local source=s.liveNetwork
    local n=source.nodes[1]
    for i=2,5 do
        local a=source.nodes[i];local npc=s.raid[i+1]
        a.x,a.y=a.goalX,a.goalY;npc.x,npc.y=a.x,a.y
    end
    local badX,badY
    for _,x in ipairs({.93,.84,.42}) do for _,y in ipairs({-.92,.90,.05}) do
        n.x,n.y=x,y
        if EL.ArchaedasPuzzle.Analyze(source).crossingCount>0 then badX,badY=x,y;break end
    end if badX then break end end
    assert(badX)
    s.player.x,s.player.y=badX,badY;f:SetTarget(badX,badY)
    -- Avoid test-route deaths unrelated to holding a bad link.
    s.health=100
    untilTime(f,F.Timeline.forging[1]+.1)
    assert(s.liveNetwork and s.liveNetwork.remaining<10)
    local forged=false
    for _,e in ipairs(s.history) do if e.kind=="lure" then forged=true end end
    assert(forged,"boss cast was paused by Lockdown")
    untilTime(f,source.ends+.15)
    assert(not s.prompt and not s.result and not s.liveNetwork and not s.access)
    assert(s.lastMistake.name=="Lockdown Network timeout" and s.time>source.ends)
    assert(not s.raid[3].lockAccess and s.health>0)
end)
check("lethal personal Eclipse damage recovers without resetting boss or time",function()
    local f=F.New(13,"totality");local s=f.state
    local start=s.time
    s.player.x,s.player.tx=-.4,-.4;s.health=5;s.nextEclipseTick=start+.05
    untilTime(f,start+.20)
    assert(not s.result and s.recoveries==1 and s.lastMistake.name=="The Dark Eclipse")
    assert(s.time>=start+.20 and s.health>=35 and s.bossHealth<75 and s.player.x==-.4 and s.raidHealth==100)
    f:SetTarget(.93,-.9)
    untilTime(f,start+2.5)
    assert(s.player.x>s.eclipse and not s.result and s.recoveries==1)
    assert(s.lastDamage.name=="Whispers of the Worldsoul" or s.raidHealth<100)
end)
check("getting clipped by Lockdown marks penalizes the player but does not wipe the raid",function()
    local f=F.New(444);local s=f.state
    untilTime(f,6.1)
    local m=s.marks[#s.marks]
    assert(m and m.kind=="npcLockdown")
    assert(f:SetTarget(m.tx or m.x,m.ty or m.y))
    untilTime(f,11.9)
    s.health=40
    untilTime(f,12.25)
    assert(not s.result and s.lastMistake.name=="Lockdown" and s.lastMistake.recovered)
    assert(s.recoveries==1 and s.bossHealth<100 and s.time>12)
end)
check("kicking a shielded Apparatus from dark transfers fixation and drops the shield",function()
    local f=F.New(4);local s=f.state
    opening(f);solve(f)
    f:SetTarget(-.94,0);untilTime(f,F.Timeline.constructs[1]+.2)
    local a
    for _,v in ipairs(s.adds) do if v.kind=="apparatus" and v.own then a=v end end
    assert(a and a.shield)
    assert(f:SetTarget(s.eclipse-.055,a.y));untilTime(f,F.Timeline.constructs[1]+1.5)
    local ok,reason=f:Use()
    assert(not ok and reason=="no_cast" and not a.pullSide)
    untilTime(f,a.castStart+.25)
    local c=f:InterruptCast()
    assert(c and c.target==a and c.name=="Extermination Beam" and c.inRange and c.interruptible)
    assert(f:Use())
    assert(s.interruptFeedback.result=="interrupted" and s.interruptFeedback.redirect=="into_eclipse")
    local t=s.time
    untilTime(f,t+2.7)
    assert(a.x<s.eclipse and not a.shield and s.lastUse=="Interrupt")
    assert(a.health<100)
end)
local function runFull(seed,direct,duty)
    local f=F.New(seed);local s=f.state
    local flags={}
    local function shoot()
        if not duty or s.phase==2 or s.time%8<8*duty then
            if f:Damage() then flags.shots=(flags.shots or 0)+1 end
        end
    end
    local function step()
        local p=s.player
        local x,y
        local input=direct and {} or nil
        local function drive(tx,ty)
            if not direct then f:SetTarget(tx,ty);return end
            local dx,dy=tx-p.x,ty-p.y
            local d=math.sqrt(dx*dx+dy*dy)
            if d>.001 then
                input.yaw=math.atan2(dy,dx)
                local velocity=s.liveNetwork and .43*.40 or .43
                input.forward=math.min(1,d/(.1*velocity))
            end
        end
        if s.liveNetwork then
            local n=s.liveNetwork.nodes[1];drive(n.goalX,n.goalY)
            shoot()
        else
            if s.phase==1 then
                if s.lockdownEnds or not s.access then x,y=.89,-.88
                else x,y=math.max(-.95,s.eclipse-.13),-.84 end
                for _,a in ipairs(s.adds) do
                    if a.kind=="apparatus" and a.own and a.shield and s.access and s.time<a.born+9 then
                        x,y=math.max(-.95,s.eclipse-.08),a.y
                        if p.x<s.eclipse and f:Use() then flags.kick=true end
                        break
                    end
                end
                for _,m in ipairs(s.marks) do
                    if m.kind=="lure" and (x-m.x)^2+(y-m.y)^2<(m.radius+.065)^2 and m.ends-s.time<2.35 then
                        y=math.max(-.91,math.min(.91,y+(y>=m.y and .23 or -.23)))
                        if (x-m.x)^2+(y-m.y)^2<(m.radius+.065)^2 then y=math.max(-.91,math.min(.91,m.y+.28)) end
                    end
                end
            elseif s.phase==2 then
                flags.meltdown=true
                local own
                for _,a in ipairs(s.adds) do
                    if a.own and a.kind=="custodian" and (a.status=="channeling" or a.status=="component") then own=a;break end
                end
                if own then
                    if own.status=="component" then x,y=own.x,own.y
                    else x,y=own.x,own.y+.14 end
                else x,y=math.max(.39,s.eclipse+.16),-.79 end
                for _,m in ipairs(s.marks) do
                    if m.kind=="lightning" and (p.x-m.x)^2+(p.y-m.y)^2<m.radius^2 then
                        x,y=math.min(.9,p.x+.23),p.y-.2
                    end
                end
            else
                flags.totality=true
                x,y=math.min(.969,math.max(.78,s.eclipse+.17)),-.47
                if s.cosmos and s.cosmos.own then x,y=.969,-.91
                elseif s.cosmosDone then x=.969 end
                for _,l in ipairs(s.lanes) do
                    if l.kind=="eradicate" and l.start-s.time<.9 and l.ends>s.time then
                        -- Finish the constellation bait only when the lane between
                        -- the two right-wall destinations is no longer active.
                        if p.y>-.74 and y<-.80 then y=-.47
                        elseif p.y<-.78 and y>-.63 then y=-.92 end
                    end
                end
                if s.massWaves==1 and s.soakIndex==1 and s.masses[1] and s.time>s.masses[1].born and
                    (not s.lastMass or s.time-s.lastMass>=1.7) and not s.cosmos then
                    local a=s.masses[1];x,y=a.x,a.y
                end
                if s.massClear then flags.masses=true end
            end
            drive(x,y)
            shoot()
        end
        f:Advance(.10,input)
    end
    for _=1,6300 do
        if s.result then break end
        if s.time>=F.Timeline.wipe and not flags.wipeHP then flags.wipeHP=s.bossHealth end
        if s.phase==3 and not flags.phase3At then flags.phase3At=s.phaseAt end
        step()
    end
    if duty==0 then
        assert(s.result=="failed" and s.reason=="The Dark Eclipse" and s.bossHealth>10)
        return
    elseif duty then
        local remaining=F.Timeline.mainframe+.985*(F.Timeline.enrage-F.Timeline.mainframe)-s.time
        assert(s.result=="won" and s.bossHealth==0 and remaining>=3 and remaining<=15,
            ("Seed %d, %.0f%% active: %s with boss at %.2f%%, margin %.2fs"):format(seed,duty*100,tostring(s.result),s.bossHealth,remaining))
        assert(flags.wipeHP>=31 and flags.wipeHP<=40,"Damage tuning spilled over into logged pacing")
        print(("Seed %d at %.0f%% active: kill %.2fs before the Eclipse closes"):format(seed,duty*100,remaining))
        return
    end
    assert(s.result=="won" ,("Seed %d: %s at %.1fs (%s, %.1f%% HP, %.1f%% boss, %s components)"):format(seed,
        tostring(s.result),s.time,tostring(s.reason),s.health,s.bossHealth,
        s.console and s.console.counter or "not started"))
    local expected=s.assignments.lockdown[1] and 2 or 1
    assert(s.networkClears==expected and flags.kick and flags.meltdown and flags.totality and flags.masses)
    assert(s.console.counter==15 and s.bossHealth==0)
    assert(s.console.playerDeposits>0 and s.console.playerDeposits+s.console.npcDeposits==15)
    assert(s.time>F.Timeline.wipe and s.time<F.Timeline.enrage and s.massSetsCleared>=7 and s.cosmosWaves>=7)
    assert(flags.wipeHP>=23 and flags.wipeHP<=46,"unexpected HP at reference wipe "..tostring(flags.wipeHP))
    assert(flags.phase3At and s.console.discharge and math.abs(flags.phase3At-s.console.discharge-2.52)<.04,"Totality did not follow the 15th component: "..tostring(flags.phase3At))
    print(("Reference boundary: %.1f%% at 8:02; Totality %.2fs"):format(flags.wipeHP,flags.phase3At))
    print(("Seed %d: %d Lockdowns, %d Mass sets, kill at %.2fs"):format(seed,expected,s.massSetsCleared,s.time))
end
check("role seeds are deterministic and preserve both jobs across unchanged cast anchors",function()
    local openers,slots,cosmos,mirrors={},{},{},{}
    for seed=1,36 do
        local first,restart=F.New(seed).state,F.New(seed).state
        local a,b=first.assignments,restart.assignments
        assert(a.lockdown[1]==a.lockdown[3] and a.lockdown[2]~=a.lockdown[1])
        assert(a.cosmosStartOwn==b.cosmosStartOwn and a.cosmosMirror==b.cosmosMirror and a.massMirror==b.massMirror)
        openers[a.lockdown[1]]=true;cosmos[a.cosmosStartOwn]=true;mirrors[a.cosmosMirror]=true
        local assigned=0
        for i,k in ipairs(a.apparatus) do
            assert(a.lockdown[i]==b.lockdown[i] and k==b.apparatus[i])
            if k>0 then assert(a.lockdown[i]);slots[k]=true;assigned=assigned+1 end
            assert(first.events[i].kind=="lockdown" and first.events[i].at==F.Timeline.marks[i])
        end
        assert(assigned>0)
    end
    assert(openers[true] and openers[false] and slots[1] and slots[2] and slots[3] and slots[4])
    assert(cosmos[true] and cosmos[false] and mirrors[1] and mirrors[-1])
end)
check("unmarked first wave shows marked NPCs and does not open the personal puzzle",function()
    local f=F.New(13);local s=f.state
    moveAwayForSpread(f);untilTime(f,6.1)
    assert(s.lockdownWave==1 and not s.lockdownOwn and s.npcLockdown and not s.puzzle)
    assert(s.raid[3].task=="spread" and #s.marks==5)
    untilTime(f,12.2)
    assert(s.npcNetwork and #s.npcNetwork.edges==8 and s.raid[3].task=="network")
    untilTime(f,18)
    assert(s.npcAccess and not s.npcNetwork and not s.access and not s.puzzle)
    assert(s.raid[3].lockAccess==s.npcAccess and s.raid[7].lockAccess==s.npcAccess and not s.raid[8].lockAccess)
    assert((s.raid[3].task=="protected" or s.raid[3].task=="waiting-cross") and not s.networkFade.playerOwned)
end)
check("full route clears past 34% through all stages on varied assignment seeds",function()
    for _,seed in ipairs({4,7201,13,10}) do runFull(seed) end
    runFull(4,true)
end)
check("the practice burn allows mechanic downtime but does not award a passive kill",function()
    for _,seed in ipairs({4,7201,13,10}) do runFull(seed,true,.60) end
    runFull(4,true,.45)
    runFull(4,true,0)
end)
check("Meltdown triggers at the arena midpoint regardless of boss HP",function()
    for _,hp in ipairs({92,35}) do
        local f=F.New(41);local s=f.state
        s.events={};s.bossHealth=hp
        s.time=F.Timeline.mainframe-.20
        f:Advance(.10)
        assert(s.phase==1 and s.eclipse<0 and not s.console)
        f:Advance(.14)
        assert(s.phase==2 and s.console.counter==0 and s.eclipse>=0 and s.bossHidden)
    end
end)
check("checkpoints retain the same pull-relative eclipse and encounter logic",function()
    local mf=F.New(13,"mainframe")
    local sm=mf.state
    assert(sm.checkpoint=="mainframe" and sm.phase==2 and sm.time==F.Timeline.mainframe and sm.console.counter==0)
    untilTime(mf,F.Timeline.uploads[1][1]+.045)
    assert(sm.custodianWave==1 and #sm.adds==4 and sm.eclipse>0)
    assert(math.abs(sm.adds[1].born-F.Timeline.uploads[1][1])<.034)
    local f=F.New(13,"totality");local s=f.state
    assert(s.checkpoint=="totality" and s.phase==3 and s.time==F.Timeline.totality and s.console.counter==15 and s.eclipse>.1)
    f:SetTarget(.969,-.93)
    untilTime(f,F.Timeline.verdict+.04)
    assert(s.massWaves==1 and #s.masses==4)
    local time=s.time
    untilTime(f,F.Timeline.verdict+30.04)
    assert(s.time>time and not s.result and s.massWaves==2)
    local verdict
    for _,e in ipairs(s.history) do if e.kind=="verdict" then verdict=e.at end end
    assert(math.abs(verdict-F.Timeline.verdicts[2])<.001)
end)
check("No exposure to the late edge is safe past the hard Eclipse deadline",function()
    local f=F.New(13,"totality");local s=f.state
    -- Isolate the wall, not the damage or collision system.
    s.events={}
    s.bossHealth=99;s.health=100
    f:SetTarget(.969,-.93)
    while not s.result and s.time<F.Timeline.enrage+1 do f:Advance(.24) end
    assert(s.result=="failed" and s.reason=="The Dark Eclipse" and s.eclipse>.96)
end)
check("Consequence anchors and final-phase mechanic ordering do not drift",function()
    local t=F.Timeline
    assert(t.wipe==482 and t.totality==261.119 and t.verdict==279.884)
    assert(t.forging[7]==200.888 and t.slams[3]==114.851 and t.whirlwinds[2][2]==6)
    local f=F.New(13,"totality");local s=f.state
    f:SetTarget(.969,-.94)
    untilTime(f,t.verdict+.1)
    assert(math.abs(s.masses[1].expected-t.impacts[1][1])<.04)
    untilTime(f,t.cosmos[1]+.1)
    assert(s.cosmos and s.cosmosWaves==1 and s.masses[1].landed and s.masses[2].expected<t.cosmos[1]+8.1)
    untilTime(f,t.verdicts[2]+.1)
    assert(s.massWaves==2 and #s.masses==5 and s.masses[1].wave==1,"old Mass disappeared at new Verdict")
end)
check("Personal reduces real raid damage and cannot bypass a lethal phase failure",function()
    local a,b=F.New(13,"totality"),F.New(13,"totality")
    assert(b:Defensive() and not b:Defensive())
    untilTime(a,F.Timeline.totality+2.10);untilTime(b,F.Timeline.totality+2.10)
    assert(b.state.health>a.state.health)
    b.state.eclipse=.992
    b.state.time=F.Timeline.enrage
    b.state.defensiveUntil=b.state.time+10
    b:Advance(.10)
    assert(b.state.result=="failed" and b.state.reasonDetail)
end)
check("Forging Strike grows an orthogonal fractal with real hazard width",function()
    local f=F.New(41);local s=f.state
    s.events={{at=.2,kind="forgeWarn",data=.65},{at=.65,kind="lure"}}
    f:SetTarget(.93,-.9)
    untilTime(f,.70)
    local l
    for _,v in ipairs(s.lanes) do
        assert(v.kind=="circuit" and v.shows<=v.start and v.start<v.ends and v.width>0)
        assert(v.x==v.x2 or v.y==v.y2)
        if not l or v.start<l.start then l=v end
    end
    assert(#s.lanes>=10 and l)
    local p=s.player
    p.x,p.y=(l.x+l.x2)/2,(l.y+l.y2)/2;p.tx,p.ty=p.x,p.y
    untilTime(f,l.start+.1)
    assert(s.lastCircuitHit==l.circuit and not s.result)
    local dealt=0
    for _,v in ipairs(s.damageRecap) do if v.name=="Replication Circuit" then dealt=dealt+v.amount end end
    assert(dealt==37)
end)
check("Replication Circuit continues across the moving Eclipse and hits on the dark side",function()
    local f=F.New(41,"apparatus");local s=f.state
    s.time=110;s.access=165;s.nextEclipseTick=111
    -- Place the active tank at its lit-side position at this point in the pull;
    -- jumping the test clock skips the NPC movement from the checkpoint.
    s.raid[1].x,s.raid[1].y=-.22,.14
    s.raid[2].x,s.raid[2].y=-.21,.18
    s.events={{at=110.03,kind="forgeWarn",data=110.5},{at=110.5,kind="lure"}}
    f:SetTarget(.93,-.9)
    untilTime(f,110.65)
    local crossing
    for _,v in ipairs(s.lanes) do
        if v.kind=="circuit" and math.min(v.x,v.x2)<s.eclipse-.14 and math.max(v.x,v.x2)>s.eclipse+.07 then
            crossing=v;break
        end
    end
    assert(crossing,"expected a substantial dark-side branch, not just the tip")
    local p=s.player
    p.x,p.y=s.eclipse-.13,crossing.y;p.tx,p.ty=p.x,p.y
    untilTime(f,crossing.start+.05)
    assert(s.player.x<s.eclipse and s.protected and s.lastCircuitHit==crossing.circuit,
        "Unauthorized Access protects from Eclipse, not the circuit")
end)
check("opening and Stage One tank lead boss along lit edge continuously",function()
    local f=F.New(41);local s=f.state;local b=s.boss
    assert(b.x-s.eclipse>=.10 and b.x-s.eclipse<=.25,"boss starts away from early edge")
    local startX=b.x
    f:SetTarget(.93,-.9)
    -- Isolate movement and only one real Forging event; no puzzle controls.
    s.events={{at=35,kind="constructs"},{at=40,kind="forgeWarn",data=42.56},{at=42.56,kind="lure"}}
    local step=1/10;local followed;local rests,runs,furthest=0,0,0
    for _=1,435 do
        local x,y=b.x,b.y
        f:Advance(step)
        assert((b.x-x)^2+(b.y-y)^2<(.29*step)^2,"boss position snapped")
        assert(b.x>s.eclipse and b.x<s.eclipse+.27,"boss is detached from Eclipse edge")
        if b.moving then runs=runs+1 else rests=rests+1 end
        furthest=math.max(furthest,b.x-startX)
        if s.forging then
            local i=s.activeTank
            local other=s.raid[3-i]
            local tank=s.raid[i]
            assert(s.forging.tank==i and s.warderTank==3-i and other.task=="warder-tank")
            assert(tank.task=="boss-tank")
            assert((s.forging.x-tank.x)^2+(s.forging.y-tank.y)^2<.0004)
            assert((s.forging.x-b.x)^2+(s.forging.y-b.y)^2<.14^2)
            followed=true
        end
    end
    assert(followed and s.activeTank==2 and s.raid[1].fracturedWill and not s.raid[2].fracturedWill)
    assert(furthest>.095 and rests>=250 and runs>=6,("expected physical motion and rests (travel=%.4f, still=%d, moving=%d)"):format(furthest,rests,runs))
end)
check("boss is in range on both sides, honors explicit targeting and rejects a distant shot",function()
    local f=F.New(41);local s=f.state;s.events={}
    f:Advance(.10)
    local a=s.boss
    for _,side in ipairs({-1,1}) do
        s.player.x,s.player.y=s.eclipse+side*.07,a.y
        s.nextCast=0
        local hp=s.bossHealth
        assert(f:Damage("boss") and s.bossHealth<hp and s.lastShot.target=="boss")
    end
    s.player.x,s.player.y=.94,-.92;s.nextCast=0
    local hp=s.bossHealth
    assert(not f:Damage("boss") and s.bossHealth==hp)
    local d={kind="warder",x=a.x+.3,y=a.y,health=100,hp=100,born=0}
    s.adds={d};s.player.x,s.player.y=d.x,d.y
    assert(f:Damage("boss") and d.hp==100 and s.lastShot.target=="boss")
    s.nextCast=0
    assert(f:Damage(d) and d.hp<100 and s.lastShot.target=="warder")
end)
check("Totality reforms at the console, walks to the boundary and stays on boss tank for Verdict",function()
    local f=F.New(41,"totality");local s=f.state
    local b=s.boss
    assert(b.x==s.console.x and b.y==s.console.y)
    f:SetTarget(.96,-.90)
    for _=1,55 do
        local x,y=b.x,b.y;f:Advance(.10)
        assert((b.x-x)^2+(b.y-y)^2<.029^2)
    end
    assert(b.x>s.eclipse and b.x<s.eclipse+.28 and b.x>s.console.x+.12)
    untilTime(f,F.Timeline.verdict-2)
    assert(s.verdictTarget and s.activeTank==s.verdictTarget.tank)
    assert((s.verdictTarget.x-b.x)^2+(s.verdictTarget.y-b.y)^2<.15^2)
    untilTime(f,F.Timeline.verdict+.1)
    assert(s.raid[1].nullFracture and not s.raid[2].nullFracture and s.activeTank==2)
end)
check("Kicking an orb tethered to another NPC transfers it to the player before the shield drops",function()
    local f=F.New(13,"apparatus");local s=f.state
    untilTime(f,F.Timeline.constructs[1]+.17)
    local orb
    for _,a in ipairs(s.adds) do if a.kind=="apparatus" and a.own then orb=a;break end end
    s.adds={orb};orb.own=false;orb.fixate=5;orb.tetherOwner=5
    orb.x,orb.y=s.eclipse+.22,.15
    local p=s.player
    p.x,p.y=s.eclipse-.055,.25;p.tx,p.ty=p.x,p.y
    orb.castStart=s.time-.1;orb.cast=s.time+1;orb.interruptibleAt=0
    local cast=f:InterruptCast()
    assert(cast and not cast.onPlayer and cast.shield)
    assert(f:Use() and orb.tetherOwner=="player" and orb.shield)
    f:Advance(.15)
    assert(s.containment==orb and orb.x>s.eclipse and orb.shield)
    untilTime(f,s.time+1.3)
    assert(not orb.shield and orb.castName=="Titanic Barrage")
end)
check("A redirected Extermination Beam follows the new tether, not its original player",function()
    local f=F.New(13,"apparatus");local s=f.state
    untilTime(f,F.Timeline.constructs[1]+.17)
    local orb
    for _,a in ipairs(s.adds) do if a.kind=="apparatus" and a.own then orb=a;break end end
    s.adds={orb};orb.own=false;orb.fixate=5;orb.tetherOwner=5
    orb.x,orb.y=s.eclipse+.21,-.25
    local p=s.player
    p.x,p.y=s.eclipse+.22,.16;p.tx,p.ty=p.x,p.y
    orb.castStart,orb.cast,orb.interruptibleAt=s.time-.1,s.time+1,0
    assert(f:Use() and orb.tetherOwner=="player" and orb.shield)
    s.raid[5].y=-.8
    orb.cast=s.time+.01
    f:Advance(.02)
    local beam=s.lanes[#s.lanes]
    assert(beam and beam.kind=="extermination" and beam.y2>beam.y,"the beam should point toward the interrupter")
end)
check("Neutralization escalates every five seconds per shield and resets at the next threshold",function()
    local f=F.New(13,"apparatus");local s=f.state
    untilTime(f,F.Timeline.constructs[1]+.10)
    local w
    for _,a in ipairs(s.adds) do if a.kind=="warder" then w=a;break end end
    s.adds={w};w.hp=65;f:Advance(.10)
    w.absorb=100
    local function pulse()
        untilTime(f,w.nextShield-.12);s.corruption=0
        f:Advance(.2)
        return s.corruption
    end
    local first=pulse()
    assert(first>0 and pulse()>first+1,"a single shield must ramp up")
    w.hp=32;w.absorb=0;f:Advance(.1);w.absorb=100
    assert(math.abs(pulse()-first)<.5,"the second shield starts a fresh ramp")
end)
check("Warder tanks react to Resonance and keep the chosen side through midrange",function()
    local f=F.New(13,"apparatus");local s=f.state
    untilTime(f,F.Timeline.constructs[1]+.10)
    local w
    for _,a in ipairs(s.adds) do if a.kind=="warder" then w=a;break end end
    s.adds={w}
    local function direction(energy,sign)
        w.x,w.y,w.energy=s.eclipse,.49,energy
        local x=w.x
        f:Advance(.10)
        assert((w.x-x)*sign>0,"tank moving to wrong side for "..energy)
    end
    direction(85,-1);direction(50,-1)
    direction(15,1);direction(50,1)
end)
check("Warder starts at 50, ticks up in light and down in dark, and has two distinct shields",function()
    local f=F.New(13,"apparatus");local s=f.state
    untilTime(f,F.Timeline.constructs[1]+.10)
    local w
    for _,a in ipairs(s.adds) do if a.kind=="warder" then w=a;break end end
    s.adds={w}; assert(w.energy==50)
    -- Place the early Warder well inside the light for the first tick.
    w.x=s.eclipse+.75
    untilTime(f,w.nextResonance+.01)
    assert(w.energy==53)
    w.x=s.eclipse-.26;w.hp=65
    untilTime(f,w.nextResonance+.01)
    assert(w.energy==50 and w.shieldStage==1 and w.absorb>0)
    w.hp=32
    f:Advance(.10)
    assert(w.shieldStage==2 and w.absorb>0)
    s.boss.x,s.boss.y=w.x,w.y
    local p=s.player
    p.x,p.y=w.x,w.y;p.tx,p.ty=p.x,p.y
    w.absorb=0
    local before=w.hp
    assert(f:Damage(w) and math.abs(before-w.hp-1.45)<.001,
        "Projected Plating must reduce direct damage by 95%")
end)
check("F prioritizes the vulnerable redirected orb, visibly kills it and ends its cast",function()
    local f=F.New(13,"apparatus");local s=f.state
    untilTime(f,F.Timeline.constructs[1]+.17)
    local orb,warder
    for _,a in ipairs(s.adds) do
        if a.kind=="warder" then warder=a
        elseif a.kind=="apparatus" and a.own then orb=a end
    end
    assert(orb and warder)
    s.adds={warder,orb}
    orb.own=false;orb.fixate=5;orb.tetherOwner=5
    orb.x,orb.y=s.eclipse+.22,.15
    local p=s.player
    p.x,p.y=s.eclipse-.055,.25;p.tx,p.ty=p.x,p.y
    assert(f:Damage(orb) and math.abs(orb.hp-99.71)<.001,"Defense Matrix absorbs 99% of an explicit hit")
    orb.castStart=s.time-.1;orb.cast=s.time+1;orb.interruptibleAt=0
    assert(f:Use() and orb.tetherOwner=="player")
    untilTime(f,s.time+1.38)
    assert(not orb.shield and orb.castName=="Titanic Barrage")
    p.x,p.y=s.eclipse+.065,orb.y;p.tx,p.ty=p.x,p.y
    warder.x,warder.y=p.x,p.y
    local original=warder.hp
    local shots=0
    while orb.hp>0 and shots<4 do
        warder.x,warder.y=p.x,p.y
        local old=orb.hp
        if old<=29 then
            orb.castStart=s.time-.01;orb.cast=s.time+.40
            assert(f:InterruptCast().target==orb)
        end
        assert(f:Damage() and s.lastShot.target=="apparatus" and orb.hp<old)
        shots=shots+1
        if orb.hp>0 then untilTime(f,s.nextCast+.02) end
    end
    assert(shots>=2 and orb.hp==0 and orb.health==0 and warder.hp>=original-14)
    assert(orb.shatteredAt==s.time and not orb.tetherOwner and not s.containment and not f:InterruptCast())
    assert(s.impacts[#s.impacts].kind=="apparatusBreak")
    f:Advance(.10)
    for _,a in ipairs(s.adds) do assert(a~=orb) end
    assert(not s.barrage)
end)
check("Apparatus checkpoint exposes upcoming cast and a successful kick actually stops it",function()
    local f=F.New(13,"apparatus");local s=f.state
    assert(s.checkpoint=="apparatus" and s.phase==1 and s.access>s.time and s.player.x>s.eclipse)
    untilTime(f,F.Timeline.constructs[1]+.17)
    local orb
    for _,a in ipairs(s.adds) do if a.kind=="apparatus" and a.own then orb=a;break end end
    assert(orb and orb.castStart>s.time and orb.castName=="Extermination Beam")
    local p=s.player
    p.x,p.y,p.tx,p.ty=.94,.94,.94,.94
    untilTime(f,orb.castStart+.14)
    local h=f:InterruptCast()
    assert(h and h.start<h.ends and h.remaining>0 and not h.inRange)
    local ok,res=f:Use()
    assert(not ok and res=="out_of_range" and s.nextUse==0)
    orb.x=s.eclipse+.31 -- Isolate range after deliberately baiting it far away.
    p.x,p.y=s.eclipse-.055,orb.y;p.tx,p.ty=p.x,p.y
    h=f:InterruptCast()
    assert(h and h.target==orb and h.assigned and h.inRange)
    orb.interruptibleAt=s.time+.4
    ok,res=f:Use()
    assert(not ok and res=="immune" and s.nextUse==0)
    orb.interruptibleAt=nil
    assert(f:Use())
    local t=s.time
    ok,res=f:Use()
    assert(not ok and res=="cooldown")
    untilTime(f,t+2.7)
    assert(not orb.shield and orb.castName=="Titanic Barrage")
    p.x,p.y=s.eclipse+.065,orb.y;p.tx,p.ty=p.x,p.y
    untilTime(f,orb.castStart+.05)
    h=f:InterruptCast()
    assert(h and h.name=="Titanic Barrage" and h.inRange)
    assert(f:Use() and not orb.pullSide and not s.interruptFeedback.redirect)
end)
check("Mass checkpoint demonstrates physical player pull, helper bodies and wrong-order warning",function()
    local f,g=F.New(13,"mass"),F.New(13,"mass")
    local s,t=f.state,g.state
    assert(s.checkpoint=="mass" and s.phase==3 and s.time<F.Timeline.verdict and not s.bossHidden)
    g:SetTarget(.969,-.94)
    untilTime(f,F.Timeline.verdict+.15);untilTime(g,F.Timeline.verdict+.15)
    assert(#s.masses==4 and #t.masses==4)
    local a,b=s.masses[1],t.masses[1]
    f:SetTarget(a.x,a.y)
    untilTime(f,F.Timeline.verdict+3.1);untilTime(g,F.Timeline.verdict+3.1)
    assert(s.playerSoak==a and a.playerSoaking and s.soakStatus=="holding")
    assert(s.nearestMass==a and s.recommendedMass==a and a.eta<b.eta and a.rate>b.rate)
    assert(a.progress>b.progress and type(a.npcSoakers)=="number")
    local m=s.masses[2]
    s.player.x,s.player.y=m.x,m.y
    f:SetTarget(m.x,m.y);f:Advance(.1)
    assert(s.playerSoak==m and s.soakStatus=="wrong_order")
    untilTime(g,F.Timeline.verdict+7.7)
    assert(b.npcSoakers>=1 and not b.playerSoaking and b.rate>.018)
end)
check("Corrupted Mass waits for healing; simultaneous impacts triple damage during Corruption",function()
    local function prepare()
        local f=F.New(13,"mass")
        local s=f.state
        f:SetTarget(.969,-.94)
        untilTime(f,F.Timeline.verdict+1.6)
        assert(#s.masses==4 and not s.result)
        s.events={};s.marks={};s.lanes={}
        local m=s.masses[1]
        m.progress=.99995
        f:Advance(.10)
        assert(m.landed and s.massWaiting and s.massAbsorb>0 and s.soakStatus=="wait")
        assert(s.lastDamage.name=="Corrupted Mass" and s.lastDamage.amount==18)
        assert(not s.recommendedMass)
        return f,s
    end
    local f,s=prepare()
    assert(s.masses[2].npcSoakers==0)
    untilTime(f,s.time+.50)
    assert(s.massWaiting and s.massAbsorb>0 and s.masses[2].npcSoakers==0)
    untilTime(f,s.time+.75)
    assert(s.massAbsorb==0 and not s.massWaiting and s.recommendedMass==s.masses[2])
    s.masses[2].progress=.99995;f:Advance(.10)
    assert(s.lastDamage.amount==18 and not s.lastMassImpact.overlap)
    local g,t=prepare()
    t.masses[2].progress=.99995;g:Advance(.1)
    assert(t.lastMassImpact.overlap and t.lastDamage.amount==54 and not t.result)
    assert(g:Defensive()) -- Your Personal does not save the raid from the overlap.
    t.masses[3].progress=.99995;g:Advance(.1)
    assert(t.raidHealth==0 and t.recoveries==0)
    assert(t.result=="failed" and t.reason=="Corrupted Mass overlap" and t.reasonDetail:find("healers",1,true))
end)
check("own Mainframe pickup flies before counting; neither Use nor proximity to console deposits",function()
    local f=F.New(13,"mainframe");local s=f.state
    f:SetTarget(.75,-.91)
    untilTime(f,F.Timeline.uploads[1][1]+.14)
    local own
    for _,a in ipairs(s.adds) do if a.kind=="custodian" and a.own then own=a;break end end
    assert(own and own.status=="channeling" and s.console.activeChannels>=1)
    local p=s.player
    p.x,p.y=own.x,own.y+.16;p.tx,p.ty=p.x,p.y
    for _=1,4 do s.nextCast=0;assert(f:Damage(own)) end
    assert(own.status=="component")
    assert(not f:Use() and s.console.playerDeposits==0)
    f:SetTarget(own.x,own.y)
    f:Advance(.18)
    assert(own.status=="throwing" and s.componentThrow.own and s.console.inFlight>=1)
    assert(s.console.playerDeposits==0 and s.componentThrow.ex==s.console.x)
    f:Advance(.25);f:Advance(.25)
    assert(own.status=="deposited" and s.console.playerDeposits==1 and s.console.counter>=1 and s.console.lastArrival)
    assert((p.x-s.console.x)^2+(p.y-s.console.y)^2>.06)
end)
check("Umbral Constellation slows only on contact and pulses again after one second",function()
    local f=F.New(41,"mass");local s,p=f.state,f.state.player
    s.events={};s.nextEclipseTick=s.time+10
    p.x,p.y=.80,0;p.tx,p.ty=.95,0
    local start=s.time
    local l={kind="star",x=.67,y=0,x2=.96,y2=0,width=.034,start=start,ends=start+8}
    s.lanes={l}
    local function hits()
        local n=0
        for _,d in ipairs(s.damageRecap or {}) do if d.name=="Umbral Constellation" then n=n+1 end end
        return n
    end
    f:Advance(.25)
    assert(p.x>.830 and p.x<.834,"active contact must slow movement by 70% immediately")
    assert(hits()==1)
    f:SetTarget(p.x,p.y)
    untilTime(f,start+.9)
    assert(hits()==1,"beam damages more than once each second")
    untilTime(f,start+1.15)
    assert(hits()==2,"standing in a live beam must keep damaging the player")
    f:SetTarget(p.x,.60)
    untilTime(f,start+1.5)
    assert(p.y>l.width)
    local y=p.y
    f:Advance(.25)
    assert(p.y-y>.103,"slow must end after leaving the beam")
    untilTime(f,start+2.6)
    assert(hits()==2,"moving off the beam must stop its damage")
end)
check("the fifteenth Mainframe deposit starts Totality even before the reference pull's timestamp",function()
    local f=F.New(41,"mainframe");local s=f.state
    s.events={}
    s.console.counter,s.console.npcDeposits=14,14
    s.adds={{kind="custodian",status="throwing",x=.44,y=.5,born=s.time-10,
        arrives=s.time+.1,hp=0}}
    f:Advance(.2)
    assert(s.console.counter==15 and s.phase==2 and s.reforming and s.bossHidden)
    local reformAt=s.reforming
    untilTime(f,reformAt+.15)
    assert(s.phase==3 and s.console.done and not s.bossHidden)
    assert(s.phaseAt>=reformAt-1e-8 and s.phaseAt<reformAt+.04)
    assert(s.phaseAt<F.Timeline.totality-15)
    local verdict
    for _,e in ipairs(s.events) do if e.kind=="verdict" then verdict=e;break end end
    assert(verdict and math.abs((verdict.at-s.phaseAt)-(F.Timeline.verdict-F.Timeline.totality))<1e-8)
end)
check("a Warder killed in the Eclipse stops draining Resonance immediately",function()
    local f=F.New(41,"apparatus");local s,p=f.state,f.state.player
    untilTime(f,F.Timeline.constructs[1]+.3)
    local warder
    for _,a in ipairs(s.adds) do if a.kind=="warder" then warder=a;break end end
    assert(warder and not s.result)
    warder.x,warder.y=s.eclipse-.22,.49
    warder.hp,warder.health,warder.absorb,warder.shieldStage=1,1,0,2
    warder.energy,warder.nextResonance=3,s.time+.01
    p.x,p.y=s.eclipse+.12,.49;p.tx,p.ty=p.x,p.y
    assert(f:Damage(warder) and warder.hp==0)
    f:Advance(.10)
    assert(not s.result and warder.energy==3,"dead Warder drained to zero and triggered Overload")
    for _,a in ipairs(s.adds) do assert(a~=warder) end
end)
print(("ARCHAEDAS FIGHT %d checks; 0 failed. Offline simulation only."):format(checks))
