local prefix=arg and arg[1] or "EncounterLab/"
local EL={}
assert(loadfile(prefix.."ArchaedasPuzzle.lua"))("EncounterLab",EL)
local P=EL.ArchaedasPuzzle
local checks=0
local function check(label,f) f();checks=checks+1;print("PASS "..label) end
local function advance(m,n) for _=1,n do m:Advance(.10) end end
check("setup retains four rim links and four spokes; seed reproduces slots",function()
    local a,b=P.New(71269,5,1):Snapshot(),P.New(71269,5,1):Snapshot()
    local hubs=0
    for i,x in ipairs(a.nodes) do
        assert(x.degree==3 or x.degree==4)
        if x.degree==4 then hubs=hubs+1 end
        assert(x.x==b.nodes[i].x and x.y==b.nodes[i].y and x.degree==b.nodes[i].degree)
    end
    assert(hubs==1 and #a.edges==8 and a.crossingCount>0)
end)
check("idle and stacked placements cannot silently resolve",function()
    for seed=1,151 do
        local p=P.New(seed,5,1)
        advance(p,62)
        assert(p:Snapshot().phase=="network")
        advance(p,241)
        assert(p:Snapshot().result=="failed" and p:Snapshot().reason=="network",tostring(seed))
    end
    local s=P.New(1111,5,1):Snapshot()
    for _,n in ipairs(s.nodes) do n.x,n.y=0,0 end
    P.Analyze(s)
    assert(s.closeCount==10 and not P.IsClear(s) and P.PersonalCrossings(s,1)>0)
end)
check("crossings alone gate the solve, even with tight spacing and no hold",function()
    local p=P.New(9,5,5)
    local s=p:Snapshot()
    local hub
    for _,n in ipairs(s.nodes) do
        n.x,n.y=n.goalX,n.goalY
        n.tx,n.ty=n.x,n.y
        if n.degree==4 then hub=n end
    end
    hub.x,hub.y=-.449,-.451;hub.tx,hub.ty=hub.x,hub.y
    s.phase,s.remaining="network",23
    P.Analyze(s)
    assert(s.closeCount==1 and s.crossingCount==0)
    p:Advance(.016)
    assert(s.result=="solved" and s.closeCount==1)
end)
check("correct position clears all crossings for any assigned role",function()
    local hub=false
    for seed=1,48 do
        local p=P.New(seed,5,1)
        local s=p:Snapshot()
        local n=s.nodes[1]
        hub=hub or n.degree==4
        advance(p,61)
        assert(p:SetTarget(1,n.goalX,n.goalY))
        advance(p,100)
        assert(s.result=="solved" and s.crossingCount==0,tostring(seed))
    end
    assert(hub)
end)
check("6-second detonation penalizes walking into a teammate's spread circle",function()
    local p=P.New(21,5,1)
    local s=p:Snapshot()
    local n=s.nodes[2]
    assert(not p:SetTarget(2,0,0))
    assert(not p:SetTarget(1,0/0,0))
    assert(p:SetTarget(1,n.x,n.y))
    advance(p,61)
    assert(s.result=="failed" and s.reason=="overlap")
end)
check("a second wheel is synchronized training, both wheels must clear",function()
    for humans=6,10 do
        local p=P.New(917,10,humans)
        local s=p:Snapshot()
        advance(p,61)
        assert(s.phase=="network" and not s.result and #s.edges==16)
        for i,n in ipairs(s.nodes) do
            if n.wheel==1 and not n.bot then p:SetTarget(i,n.goalX,n.goalY) end
        end
        advance(p,60)
        assert(not s.result and s.crossingCount>0)
        for i,n in ipairs(s.nodes) do
            if n.wheel==2 and not n.bot then p:SetTarget(i,n.goalX,n.goalY) end
        end
        advance(p,70)
        assert(s.result=="solved" and s.crossingCount==0)
    end
end)
print(("ARCHAEDAS PUZZLE %d checks; 0 failed."):format(checks))

