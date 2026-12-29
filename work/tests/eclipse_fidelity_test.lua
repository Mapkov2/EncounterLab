local path=(arg[1] or "EncounterLab").."/"
local EL={}
for _,name in ipairs({"Simulation","ArchaedasPuzzle","ArchaedasFight","ArchaedasCoach","XalatathFight"}) do
    assert(loadfile(path..name..".lua"))("EncounterLab",EL)
end
local function advance(f,seconds)
    local finish=f.state.time+seconds
    while f.state.time<finish-.00001 do
        assert(not f.state.result)
        f:Advance(math.min(.1,finish-f.state.time),{})
    end
end
local function close(a,b) return math.abs(a-b)<.00001 end
local F=EL.ArchaedasFight
local checks,failures=0,0
local function check(name,run)
    checks=checks+1
    local ok,err=pcall(run)
    if not ok then failures=failures+1 end
    print((ok and "PASS " or "FAIL ")..name.." "..(err or ""))
end
check("Cosmos tracks its moving bearer until impact",function()
    local f=F.New(13,"mass")
    local s=f.state
    s.events={{kind="cosmos",at=s.time}}
    local a=s.raid[7]
    a.x,a.y=.88,.86
    advance(f,.15)
    local m=s.marks[1]
    assert(m.kind=="otherStar" and m.assigned==7)
    assert(close(m.x,a.x) and close(m.y,a.y) and a.moving)
    local x,y=a.x,a.y
    advance(f,1)
    assert(close(m.x,a.x) and close(m.y,a.y) and (a.x~=x or a.y~=y))
    advance(f,4.8)
    x,y=m.x,m.y
    advance(f,.1)
    local found=false
    for _,star in ipairs(s.stars) do if close(star.x,x) and close(star.y,y) then found=true end end
    assert(found)
end)
check("Crossing advice and the next NPC wait for raid health before entering",function()
    local f=F.New(13)
    local s=f.state
    s.time=50;s.events={};s.eclipse=-1+50/F.Timeline.mainframe
    s.nextEclipseTick=51;s.access=90;s.raidHealth=4
    local a=s.raid[3]
    a.x,a.y,a.lockAccess=s.eclipse+.035,.2,90
    advance(f,.15)
    assert(a.task=="waiting-cross" and a.x>s.eclipse)
    assert(s.action:find("heal",1,true))
    local _,de=EL.ArchaedasCoach.Read(s,true)
    assert(de:find("Heilung",1,true))
    advance(f,1)
    assert(s.npcCrossCount==1 and a.x<s.eclipse)
end)
local function massTrial()
    local f=F.New(13,"mass")
    local s=f.state
    advance(f,6)
    s.events={};s.lanes={}
    local m=s.masses[1]
    m.x,m.y,m.expected=.54,0,s.time+4
    for i=3,6 do s.raid[i].x,s.raid[i].y=m.x,m.y end
    return f,s,m
end
check("Helpers use the safe part of a Mass under a persistent star beam",function()
    local f,s,m=massTrial()
    s.lanes={{kind="star",x=.16,y=0,x2=.96,y2=0,start=s.time,ends=s.time+10,width=.034}}
    s.player.x,s.player.y=m.x,0
    advance(f,.05)
    assert(m.npcSoakers==0 and not s.recommendedMass)
    assert(select(4,EL.ArchaedasCoach.Read(s,false))=="starMass")
    advance(f,.6)
    assert(m.npcSoakers>=3)
    for i=3,6 do assert(math.abs(s.raid[i].y)>.034) end
end)
check("Helpers suspend a fully blocked pull, then resume after Eradicate",function()
    local f,s,m=massTrial()
    s.lanes={{kind="eradicate",x=-1,y=0,x2=1,y2=0,start=s.time+.6,ends=s.time+2,width=.16}}
    advance(f,.5)
    assert(m.npcSoakers==0 and not s.recommendedMass)
    assert(s.raid[3].task=="dodge" and math.abs(s.raid[3].y)>.1)
    advance(f,2.4)
    assert(m.npcSoakers>0 and s.recommendedMass==m)
end)
check("Personal Cosmos disables conflicting pull prompt",function()
    local f,s,m=massTrial()
    s.cosmos={own=true,ends=s.time+2}
    advance(f,.1)
    assert(not s.recommendedMass and s.soakStatus~="out")
    advance(f,2.1)
    assert(s.recommendedMass==m)
end)
local function mawTrial()
    local f=EL.XalatathFight.New(4,"infinity")
    advance(f,2.2)
    local s=f.state
    local q=assert(s.black)
    q.spawn=q.ends
    s.player.x,s.player.y=-.7,0
    return f,s,q
end
check("Helpers take a path around the horizon on the way back from the crescent",function()
    local f,s,q=mawTrial()
    local helper=s.raid[5]
    local goal=helper.station
    helper.x,helper.y=2*q.x-goal.x,2*q.y-goal.y
    for i=1,130 do
        advance(f,.05)
        assert((helper.x-q.x)^2+(helper.y-q.y)^2>q.r^2,"helper ran through the horizon")
    end
    assert((helper.x-goal.x)^2+(helper.y-goal.y)^2<.01^2)
end)
check("Missed unassigned Shred enters the horizon instead of vanishing",function()
    local f,s,q=mawTrial()
    local a={key="shred",x=q.x+.43,y=q.y,aim=q,own=false}
    s.adds[#s.adds+1]=a
    advance(f,.1)
    assert(not a.deadAt)
    advance(f,1.3)
    assert(s.shield>1.8 and q.r>.24)
end)
check("A real helper intercepts outside the horizon and takes the timed effect",function()
    local f,s,q=mawTrial()
    q.spawn=s.time
    for n=1,3 do
        q.n=n-1
        if (n+math.floor(s.entered)+s.seed)%3==0 then break end
    end
    advance(f,.05)
    local a=s.adds[#s.adds]
    assert(a and a.key=="shred" and not a.own and a.runner)
    q.spawn=q.ends
    for i=1,50 do if a.deadAt then break end;advance(f,.05) end
    local helper=a.runner
    assert(a.deadAt and helper.shredStacks==1 and s.npcIntercepts==1 and s.intercepts==0)
    assert((helper.x-a.x)^2+(helper.y-a.y)^2<.09^2 and s.shield==0)
    advance(f,5.1)
    assert(helper.shredStacks==0 and s.npcShredTicks==10)
end)
assert(failures==0,failures.." of "..checks.." failed")
