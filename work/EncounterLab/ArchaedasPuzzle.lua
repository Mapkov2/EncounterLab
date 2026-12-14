-- Heroic PTR five-player wheel: four rim links and four spokes to one hub.
-- Groups can rehearse two independent wheels; this is not a claimed live 10-target graph.
local _,EL=...
local P={}; EL.ArchaedasPuzzle=P
local M={}; M.__index=M
local min,max,sqrt,floor,abs=math.min,math.max,math.sqrt,math.floor,math.abs
local function clamp(v,l,h) return min(h,max(l,v)) end
local function valid(v) return type(v)=="number" and v==v and abs(v)<math.huge end
local function cross(a,b,c) return (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x) end
local function on(a,b,c)
    return abs(cross(a,b,c))<.000001 and c.x>=min(a.x,b.x)-.000001 and c.x<=max(a.x,b.x)+.000001
        and c.y>=min(a.y,b.y)-.000001 and c.y<=max(a.y,b.y)+.000001
end
local function intersect(a,b,c,d)
    local x,y,z,w=cross(a,b,c),cross(a,b,d),cross(c,d,a),cross(c,d,b)
    return x*y<-.000000000001 and z*w<-.000000000001 or on(a,b,c) or on(a,b,d) or on(c,d,a) or on(c,d,b)
end
local function length2(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
function P.Analyze(s)
    local total,close=0,0
    local es,ns=s.edges,s.nodes
    if not es or not ns then return s end
    for _,e in ipairs(es) do e.crossed=false end
    for i=1,#ns do for j=i+1,#ns do
        if ns[i].wheel==ns[j].wheel and length2(ns[i],ns[j])<.062^2 then close=close+1 end
    end end
    for i,e in ipairs(es) do
        local a,b=ns[e.a],ns[e.b]
        for j=i+1,#es do
            local f=es[j]
            if e.wheel==f.wheel then
                local c,d=ns[f.a],ns[f.b]
                local shared=(a==c or a==d) and a or (b==c or b==d) and b
                local bad
                if shared then
                    local u,v=a==shared and b or a,c==shared and d or c
                    bad=on(shared,u,v) or on(shared,v,u)
                else bad=intersect(a,b,c,d) end
                if bad then total=total+1;e.crossed=true;f.crossed=true end
            end
        end
    end
    s.crossingCount,s.closeCount=total,close
    return s
end
local target={{-.48,-.48},{.48,-.48},{.48,.48},{-.48,.48},{0,0}}
-- A scaled, twisted but separated starting arrangement.
local initial={{-.50,-.53},{.48,.53},{.52,-.35},{-.50,.48},{.11,-.16}}
-- The PTR trigger is geometry, not an exact spot, minimum spacing or a hold.
-- An overlapping/zero-length beam still participates in geometric intersections.
function P.IsClear(s)
    return s.crossingCount==0
end
function P.PersonalCrossings(s,slot)
    local n=0
    for _,edge in ipairs(s.edges) do
        if edge.crossed and (edge.a==slot or edge.b==slot) then n=n+1 end
    end
    return n
end
-- Optional 12-player rehearsal. A six-person cycle models the two-neighbour
-- explanation. The precise PTR link graph is uncertain. Keep the existing
-- five-person wheel and its group protocol separate.
function P.SixPlayerRing(seed,actors)
    local s={count=6,ring=true,phase="network",nodes={},edges={}}
    local order={1,2,3,4,5,6}
    for i,a in ipairs(actors) do
        s.nodes[i]={x=a.x,y=a.y,wheel=1,degree=2}
        s.edges[i]={wheel=1}
    end
    -- Deal the links at the actual blast positions. Redeal an already solved
    -- ring before showing it, without moving any of the participants.
    for attempt=1,12 do
        for i=6,2,-1 do
            seed=seed*16807%2147483647
            local j=1+seed%i
            order[i],order[j]=order[j],order[i]
        end
        for i,id in ipairs(order) do
            local angle=(i-1)*math.pi/3
            s.nodes[id].goalX,s.nodes[id].goalY=.52*math.cos(angle),.52*math.sin(angle)
            s.edges[i].a,s.edges[i].b=id,order[i%6+1]
        end
        if not P.IsClear(P.Analyze(s)) then break end
    end
    return s
end
function P.New(seed,count,humans)
    seed=valid(seed) and clamp(floor(seed),1,2147483646) or 1
    count=count==10 and 10 or 5
    humans=valid(humans) and clamp(floor(humans),1,count) or 1
    local s={seed=seed,count=count,humans=humans,phase="spread",remaining=6,nodes={},edges={},elapsed=0,hold=0,wheelActed={}}
    local rng=seed
    local function draw(n) rng=rng*16807%2147483647; return 1+rng%n end
    local rounds=count/5
    for wheel=1,rounds do
        local ids={}
        for i=1,5 do ids[i]=(i-1)*rounds+wheel end
        for i=#ids,2,-1 do local j=draw(i);ids[i],ids[j]=ids[j],ids[i] end
        local direction=draw(2)==1 and -1 or 1
        local mirror=draw(2)==1 and -1 or 1
        local scale,base=rounds==2 and .54 or 1,rounds==2 and (wheel==1 and -.49 or .49) or 0
        local shift=draw(3)-2
        for i,id in ipairs(ids) do
            local tx,ty=base+scale*target[i][1]*direction,target[i][2]*mirror
            local p=humans==1 and target[i] or initial[i]
            local x,y=base+p[1]*scale*direction,(p[2]+shift*.04)*mirror
            s.nodes[id]={x=x,y=y,tx=x,ty=y,goalX=tx,goalY=ty,bot=id>humans,wheel=wheel,degree=i==5 and 4 or 3}
        end
        for i=1,4 do
            s.edges[#s.edges+1]={a=ids[i],b=ids[i%4+1],wheel=wheel}
            s.edges[#s.edges+1]={a=ids[i],b=ids[5],wheel=wheel}
        end
    end
    if humans==1 then
        local own=s.nodes[1]
        local candidates={}
        for y=-6,6 do for x=-6,6 do candidates[#candidates+1]={own.goalX+x*.12,own.goalY+y*.12} end end
        local start=draw(#candidates)
        for k=1,#candidates do
            local c=candidates[(start+k-2)%#candidates+1]
            if abs(c[1])<=.90 and abs(c[2])<=.90 and (count~=10 or c[1]<-.08) then
                own.x,own.y=c[1],c[2]
                local clear=true
                for j,n in ipairs(s.nodes) do
                    if j~=1 and length2(own,n)<.24^2 then clear=false;break end
                end
                if clear and P.Analyze(s).crossingCount>0 then
                    own.tx,own.ty=own.x,own.y
                    break
                end
            end
        end
    end
    return setmetatable({state=P.Analyze(s)},M)
end
function M:Snapshot() return self.state end
function M:SetTarget(slot,x,y)
    local s=self.state
    local n=s.nodes[slot]
    if s.result or not n or n.bot or not valid(x) or not valid(y) then return false end
    local left,right=-.95,.95
    if s.count==10 then if n.wheel==1 then right=-.06 else left=.06 end end
    n.tx,n.ty=clamp(x,left,right),clamp(y,-.94,.94)
    if s.phase=="network" and (n.tx-n.x)^2+(n.ty-n.y)^2>.025^2 then s.wheelActed[n.wheel]=true end
    return true
end
local function move(n,x,y,step)
    local dx,dy=x-n.x,y-n.y
    local d=sqrt(dx*dx+dy*dy)
    local t=d>0 and min(1,step/d) or 0
    n.x,n.y=n.x+dx*t,n.y+dy*t
end
local function failed(s,why) s.result="failed";s.reason=why end
function M:Advance(dt)
    local s=self.state
    if s.result or not valid(dt) or dt<=0 then return end
    dt=min(dt,.25)
    s.elapsed=s.elapsed+dt
    local spread=s.phase=="spread"
    s.remaining=max(0,s.remaining-dt)
    for _,n in ipairs(s.nodes) do
        if n.bot and not spread and (s.humans==1 or s.wheelActed[n.wheel]) then move(n,n.goalX,n.goalY,dt*.27)
        else move(n,n.tx,n.ty,dt*(spread and .59 or .236)) end
    end
    P.Analyze(s)
    if spread then
        if s.remaining>1e-8 then return end
        local radius=s.count==10 and .105 or .19
        for i,a in ipairs(s.nodes) do for j=i+1,#s.nodes do
            local b=s.nodes[j]
            if length2(a,b)<radius^2 then failed(s,"overlap");return end
        end end
        s.phase,s.remaining="network",24
    else
        if P.IsClear(s) then s.result="solved" end
        if not s.result and s.remaining<=0 then failed(s,"network") end
    end
end

