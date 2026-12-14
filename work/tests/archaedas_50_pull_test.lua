io.stdout:setvbuf("no")
local prefix=arg and arg[1] or "EncounterLab/"
local EL={}
assert(loadfile(prefix.."Simulation.lua"))("EncounterLab",EL)
assert(loadfile(prefix.."ArchaedasPuzzle.lua"))("EncounterLab",EL)
assert(loadfile(prefix.."ArchaedasFight.lua"))("EncounterLab",EL)
local F=EL.ArchaedasFight
local function runFull(seed,direct,duty)
    local practiceDuty=duty and duty>0 and duty<.70
    local f=F.New(seed,arg and arg[2]);local s=f.state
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
        return s
    elseif practiceDuty then
        local remaining=F.Timeline.mainframe+.985*(F.Timeline.enrage-F.Timeline.mainframe)-s.time
        assert(s.result=="won" and s.bossHealth==0 and remaining>=3 and remaining<=15,
            ("Seed %d, %.0f%% active: %s with boss at %.2f%%, margin %.2fs"):format(seed,duty*100,tostring(s.result),s.bossHealth,remaining))
        assert(flags.wipeHP>=31 and flags.wipeHP<=40,"Damage tuning spilled over into logged pacing")
        return s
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
    return s
end

local win,neg,bad,earliest,latest=0,0,0,math.huge,0
local observed={}
for i=1,50 do
 local seed=4+(i-1)*131
 observed[seed]=true
 local duty
 if i>40 then duty=0 end
 local ok,result=pcall(runFull,seed,true,duty)
 if ok then
  if i<=40 then win=win+1;earliest=math.min(earliest,result.time);latest=math.max(latest,result.time)
  else neg=neg+1 end
  print(("%02d PASS %d %.2fs %s %s"):format(i,seed,result.time,result.result,result.reason or ""))
 else bad=bad+1;print(("%02d FAIL %d %s"):format(i,seed,result)) end
end
print(("ARCHAEDAS 50 PULLS: %d full-pull KOs (%.1f-%.1fs), %d deliberate failure runs, %d test failures"):format(win,earliest,latest,neg,bad))
os.exit(bad==0 and 0 or 1)
