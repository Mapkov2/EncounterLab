-- Situations called out in the two Heroic reviews. The exact positioning
-- of the extra wave is practice tuning, not measured combat-log coordinates.
local base=(arg[1] or "EncounterLab").."/"
local EL={}
for _,name in ipairs({"WorldcoreMelee","Simulation","KethrezarFight","EccutusFight","VixilathFight","OracleFight"}) do
    assert(loadfile(base..name..".lua"))("EncounterLab",EL)
end
-- The two pairs still deal two distinct bursts. A partner's burst does
-- not delay the personal prompt, but overlapping the other pair is unsafe.
local O=EL.OracleFight
local waves={}
for seed=1,16 do
    local f=O.New(seed,"pairs")
    local s=f.state
    for i=1,11 do f:Advance(.10,{}) end
    local a=assert(s.devourLink,"paired practice must assign a personal channel")
    assert(#s.adds==4 and (a.wave==1 or a.wave==2))
    waves[a.wave]=true
    s.player.x,s.player.y=a.x,a.y
    while s.time<a.kickAt do f:Advance(.05,{}) end
    assert(#s.bursts==1 and s.bursts[1].wave==a.wave)
    assert(O.KickWindow(s)==0 and f:Kick() and #s.bursts==2)
    assert(not s.devourLink and not s.lastMistake)
    local before=s.raidHP
    for i=1,11 do f:Advance(.1,{}) end
    assert(s.raidHP<before-3,"both bursts must deal damage")
end
assert(waves[1] and waves[2])
do
    local f=O.New(2,"pairs")
    local s=f.state
    for i=1,11 do f:Advance(.10,{}) end
    local a=assert(s.devourLink)
    s.player.x,s.player.y=a.x,a.y
    s.bursts={{wave=3-a.wave,ends=a.kickAt+1,next=s.time+1,ticks=3}}
    assert(O.KickWindow(s)>a.kickAt-s.time and f:Kick())
    assert(s.lastMistake.detail=="stacked" and #s.bursts==2)
end
print("PASS Oracle two paired interrupts with both personal assignments and real stacked damage")
-- Roughly half of the nine matrices are carried, as in Maximum at 49:13.
-- Reposition the runners independently of the ideal row and check the preview.
for _,start in ipairs({"pull","arrow","staff"}) do
    for seed=16,17 do
        local E=EL.EccutusFight
        local f=E.New(seed,start)
        local s=f.state
        for i=1,105 do f:Advance(.10,{}) end
        local m=assert(s.matrixCast)
        local carried=0
        for i,a in ipairs(s.raid) do a.x,a.y=.135,.21 end
        s.player.x,s.player.y=-.12,-.22
        for lane,cells in ipairs(m.cells) do
            for j,cell in ipairs(cells) do
                local x,y=E.MatrixPosition(m,lane,j)
                if math.abs(cell.x-x)+math.abs(cell.y-y)>.0001 then
                    carried=carried+1
                    assert((x==.135 and y==.21) or (x==-.12 and y==-.22))
                else assert(j~=3) end
            end
        end
        assert(carried==4 or carried==5,"unexpected number of carried matrices: "..carried)
    end
end
print("PASS Eccutus static and carried matrix positions in all three weapon phases")
for _,mode in ipairs({"staff","staff4"}) do
    local f=EL.EccutusFight.New(8,mode)
    local s=f.state
    for i=1,263 do f:Advance(.10,{}) end
    local q=assert(s.weapon)
    local size=mode=="staff4" and 4 or 3
    assert(q.kind=="staff" and q.own and #q.people==size)
    for i,v in ipairs(q.people) do v.x,v.y=q.goals[i].x,q.goals[i].y end
    f:Advance(.05,{})
    assert(math.abs(q.center.x-q.station.x)<.001 and math.abs(q.center.y-q.station.y)<.001)
    s.player.x=s.player.x+.12
    f:Advance(.05,{})
    assert(math.abs(q.center.x-q.station.x-.12/size)<.001)
    s.player.x=s.player.x-.12
    for i=1,55 do
        f:Advance(.1,{})
        for _,v in ipairs(q.people) do assert((v.x-q.center.x)^2+(v.y-q.center.y)^2>q.r^2) end
    end
    print("PASS Eccutus "..size.." tethers steer the centre and stay outside through release")
end
local function step(f,seconds)
    for i=1,math.floor(seconds*20+.5) do
        assert(not f.state.result)
        f:Advance(.05,{})
    end
end
local F=EL.KethrezarFight
do
    local f=F.New(17,"pull8")
    local s=f.state
    step(f,18.1)
    assert(s.phase==1 and s.orbCount==4,"eight lanes only after the shift")
    F.ApplyCoopBossDamage(s,80)
    step(f,3.9)
    assert(#s.orbs==8,"eight waves from full pull")
    local o=O.New(2,"pullPairs")
    assert(o.state.time==0)
    step(o,27.2)
    assert(o.state.devourLink.wave,"pairs from first Invocation")
    local e=EL.EccutusFight.New(8,"pull4")
    assert(e.state.time==0 and e.state.phase==1 and e.state.fourTethers)
    local v=EL.VixilathFight.New(2,"pullOperator")
    assert(v.state.time==0 and v.state.operator)
end
for _,mode in ipairs({"final","final8"}) do
    local f=F.New(17,mode)
    local s=f.state
    assert(s.phase==2 and s.bossHP==30)
    step(f,3.7)
    assert(#s.orbs==0)
    step(f,.15)
    local n=mode=="final8" and 8 or 4
    assert(#s.orbs==n and s.slam and s.slam.final)
    local slots,own={},0
    for _,o in ipairs(s.orbs) do
        assert(o.portalY<0 and o.y>o.portalY)
        if o.own then own=own+1
        else
            assert(o.slot>2 and s.raid[o.slot] and not slots[o.slot])
            slots[o.slot]=true
        end
    end
    assert(own<=1)
    step(f,12)
    assert(s.orbCount==2*n and #s.pools>0 and s.radius<.68)
    print("PASS Keth'rezar "..mode.." covers simultaneous Assault, distinct runners and persistent drops")
end
-- The previous load is the last FIRED shell, even after a missed window.
local V=EL.VixilathFight
local function prime(stage,seed,i)
    local f=V.New(seed,stage)
    local s=f.state
    s.time=V.Timeline.prime[i]-.05
    for j=#s.events,1,-1 do if s.events[j].at<s.time then table.remove(s.events,j) end end
    return f,s,s.cannons[1],s.cannons[2]
end
for i=1,4 do
    local special=i%2==1 and "dome" or "clear"
    local possible={"amp","clear","dome","empty"}
    for _,left in ipairs(possible) do for _,right in ipairs(possible) do
        local f,s,a,b=prime("pull",5,i)
        if left~="empty" then a.previous=left end
        if right~="empty" then b.previous=right end
        step(f,.1)
        assert(s.cycle==i)
        assert(a.plan~=left and b.plan~=right and a.plan~=b.plan)
        if left~=special or right~=special then assert(a.plan==special or b.plan==special) end
        if left~="amp" or right~="amp" then assert(a.plan=="amp" or b.plan=="amp") end
    end end
end
print("PASS Vixilath plans a complementary pair after 64 combinations of missed or alternate loads")
for seed=1,8 do
    local f=V.New(seed,"cargo")
    step(f,3.5)
    local c=f.state.cannons
    assert(c[1].ownRunner or c[2].ownRunner,"cargo practice must provide a runner assignment")
    f=V.New(seed,"clear")
    step(f,3.5)
    c=f.state.cannons
    assert(c[2].plan=="clear" and c[2].ownGunner,"cleanup practice must provide the Realmbreaker shot")
end
print("PASS cargo and cleanup drills teach the selected task across all assignments")
