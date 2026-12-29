-- Heroic PTR-inspired solo rehearsal. All timings and geometry are training values.
local _,EL=...
local A={radius=68, crystalInset=5.5, orbRadius=1.85, shelterStart=2.6, shelterHalf=4, drillDuration=9, flowDuration=418, shotDamage=.00125, shotCooldown=.72}
EL.Azhemoth=A
local sin,cos,sqrt,pi,min,max=math.sin,math.cos,math.sqrt,math.pi,math.min,math.max
local atan2=math.atan2
-- Traced playable outline from PTR UiMap 2705 / art 2238. The lower
-- southern and upper northern corridors are capped at the pull boundary.
local contour={{372,251},{403,253},{414,266},{420,283},{433,294},{439,308},
    {435,319},{427,329},{420,336},{415,350},{417,364},{406,366},{395,356},
    {384,362},{370,356},{356,351},{347,340},{346,327},{339,321},{336,309},
    {342,296},{341,286},{349,274},{359,263}}
local ox,oy,scale=386,306,1.161
A.contour={}
for i,v in ipairs(contour) do A.contour[i]={(v[1]-ox)*scale,(oy-v[2])*scale} end
-- Positive intersection between a ray from the arena center and the
-- contour. Sharing this function keeps walls, movement and Sling aligned.
function A.Boundary(angle)
    local dx,dy=cos(angle),sin(angle)
    local best=100
    for i,a in ipairs(A.contour) do
        local b=A.contour[i%#A.contour+1]
        local ex,ey=b[1]-a[1],b[2]-a[2]
        local den=dx*ey-dy*ex
        if math.abs(den)>1e-8 then
            local t=(a[1]*ey-a[2]*ex)/den
            local u=(a[1]*dy-a[2]*dx)/den
            if t>0 and u>=0 and u<=1 and t<best then best=t end
        end
    end
    return best
end
local function mix(a,b,f) return a+(b-a)*f end
local function clamp(f) return min(1,max(0,f)) end
local function d2(x,y,u,v) return (x-u)^2+(y-v)^2 end
local function contact(ax,ay,bx,by,x,y,r,first)
    local dx,dy=bx-ax,by-ay
    local len=dx*dx+dy*dy
    local f=len>0 and ((x-ax)*dx+(y-ay)*dy)/len or 0
    local q=clamp(f)
    if d2(ax+q*dx,ay+q*dy,x,y)>r*r then return false end
    if not first or len==0 then return true,q end
    -- Entry time on the relative ray, including contacts before its closest point.
    return true,clamp(f-sqrt(max(0,(r*r-d2(ax+f*dx,ay+f*dy,x,y))/len)))
end
A.blastLength,A.blastSlope=14,.53
function A.InBlast(h,x,y)
    local dx,dy=x-h.x,y-h.y
    local u,v=cos(h.angle),sin(h.angle)
    local forward=dx*u+dy*v
    return forward>0 and forward<A.blastLength and math.abs(dy*u-dx*v)<forward*A.blastSlope
end

-- Keep the footprint just inside the rock props. Aim, impact, collision and rebound use this same point.
function A.WallTarget(x,y,px,py,angle)
    local dx,dy=px-x,py-y
    local len=sqrt(dx*dx+dy*dy)
    if len<.01 then dx,dy=cos(angle),sin(angle) else dx,dy=dx/len,dy/len end
    local lo,hi=0,100
    for i=1,19 do
        local m=(lo+hi)*.5
        local a,b=x+m*dx,y+m*dy
        if a*a+b*b<=(A.Boundary(atan2(b,a))-A.crystalInset)^2 then lo=m else hi=m end
    end
    return x+lo*dx,y+lo*dy
end
function A.ShelterGeometry(h)
    local dx,dy=h.cx-h.x,h.cy-h.y
    local len=sqrt(dx*dx+dy*dy)
    if len<.01 then return 0,1,0 end
    return dx/len,dy/len,h.length or len+8
end
function A.InShelter(x,y,h)
    local dx,dy,len=A.ShelterGeometry(h)
    local u,v=x-h.x,y-h.y
    local along=dx*u+dy*v
    return along>=A.shelterStart and along<=len and math.abs(dx*v-dy*u)<=A.shelterHalf
end
function A.Protected(s)
    for _,h in ipairs(s.cover) do
        if A.InShelter(s.player.x,s.player.y,h) then return true end
    end
    return false
end
function A.Version(options) return options and options.azhemothDrill=="sling" and "azhemoth-8-sling" or "azhemoth-9-flow" end
function A.DrillName(options)
    return options and options.azhemothDrill=="sling" and "Crystalline Sling drill" or "Heroic PTR: Ranged DPS"
end
local function fail(self,reason)
    local s,p=self.state,self.state.player
    if p.dead then return end
    s.health=0
    s.failureSerial=s.failureSerial+1
    s.failure={serial=s.failureSerial,reason=reason,time=s.time,x=p.x,y=p.y}
    self:_kill(reason)
end
local function hurt(self,reason,damage,key,spacing)
    local s=self.state
    s.hitThrottle=s.hitThrottle or {}
    if s.time<(s.hitThrottle[key] or 0) then return false end
    s.hitThrottle[key]=s.time+(spacing or 1)
    if s.landings and key~="core" and key~="shardling" and key~="jagged" and key~="gold" then
        damage=damage*(1+.1*s.landings)
    end
    if s.time<(s.defensiveUntil or 0) then damage=damage*.55 end
    if key=="earth" then s.earthHitAt=s.time end
    s.health=max(0,(s.health or 100)-damage)
    s.lastDamage={reason=reason,time=s.time}
    if key~="collision" and key~="tremor" and key~="gold" and key~="core" and key~="stompDot" and key~="reboundPulse" and key~="spikeDot" and key~="spikeBurst" and key~="stomp" and key~="delugeDot" and key~="jagged" then s.coachError={reason=reason,time=s.time} end
    if s.health<=0 then fail(self,reason) end
    return true
end
function A.Stunned(s) return s.collision and s.time>=s.collision.at end
function A.Defend(sim)
    local s=sim.state
    if not s.ranged or s.player.dead or s.defeated or s.status~="running"
        or A.Stunned(s) or s.time<(s.defensiveReady or 0) then return false end
    s.defensiveUntil,s.defensiveReady=s.time+7,s.time+60
    return true
end
local function volley(self)
    local s=self.state
    s.shots={}
    local count=3+math.max(1,s.cycle)
    local a=s.startAngle+s.volley*.48
    for i=1,count do
        local theta=a+(i-1)*2*pi/count
        local x,y=s.boss.x+cos(theta)*8,s.boss.y+sin(theta)*8
        local ex,ey=A.WallTarget(x,y,cos(theta)*14,sin(theta)*14,theta)
        -- Keep the first position as the player's aim/camera reference when marked.
        local own=i==1 and (self.drill or s.assignments.sling[s.cycle]~=s.volley)
        s.shots[i]={x=x,y=y,angle=theta,ex=ex,ey=ey,own=own}
    end
    EL.AzhemothRaid.AssignSling(s)
end
local function target(s,h,i)
    if h.own and not h.locked then return A.WallTarget(h.x,h.y,s.player.x,s.player.y,h.angle) end
    return h.ex,h.ey
end
function A.SlingConflict(s,x,y)
    local h=s.shots[1]
    if not h or not h.own then return end
    local reason,cx,cy,at
    for _,k in ipairs(s.wallCrystals) do
        local hit,f=contact(h.x,h.y,x,y,k.x,k.y,2.8,true)
        if hit and (not at or f<at) then reason,cx,cy,at="Sling hit a crystal at the wall",k.x,k.y,f end
    end
    for j=2,#s.shots do
        local k=s.shots[j]
        -- In a full pull both crystals move. Only the isolated aiming drill
        -- also rejects crossing the other crystal's launch point.
        local hit,f=contact(h.x-k.x,h.y-k.y,x-k.ex,y-k.ey,0,0,2.6,true)
        if not hit and not s.ranged then hit,f=contact(h.x,h.y,x,y,k.x,k.y,2,true) end
        if hit and (not at or f<at) then
            reason,cx,cy,at="Sling crossed another crystal's path",mix(h.x,x,f),mix(h.y,y,f),f
        end
    end
    return reason,cx,cy,at
end
local function lock(self)
    local s=self.state
    for i,h in ipairs(s.shots) do h.ex,h.ey=target(s,h,i);h.locked=true end
    local h=s.shots[1]
    local conflict,_,_,f=A.SlingConflict(s,h.ex,h.ey)
    if not conflict then return end
    if self.drill then return fail(self,conflict) end
    local at=mix(s.time,s.nextEventAt,f)
    s.collision={reason=conflict,at=at,ends=at+8,tick=at+1}
end
local function land(s)
    for _,h in ipairs(s.shots) do
        h.ox,h.oy=s.boss.x,s.boss.y
        h.x,h.y=h.ex,h.ey
        s.wallCrystals[#s.wallCrystals+1]=h
    end
    s.shots={}
end
local function phase(s,name,ends) s.phase,s.phaseEnds=name,ends end

-- Video combat-meter anchors: early Slam ~0:05, first Sling ~0:23,
-- first take-off ~1:47, orb volley ~2:16 and first Descent ~2:40.
-- Subsequent anchors use the same pull on the video timeline, not a rescaled loop.
-- See docs/azhemoth.md for timed observations vs. interpolated cast starts.
-- Kalamazi public Heroic fight 12 validates casts and repeated intervals.
-- The end of the second air phase and six-crystal finish use the longer
-- Dratnos pull. The other group killed before a third Sling.
local flow={
    {0,"cycle"},{3.19,"tankCast"},{4.706,"tank"},{9.62,"stompCast"},{12.139,"stomp"},
    {16.035,"aim"},{24.035,"fire"},{25.135,"land"},{25.585,"spikeCast"},{28.095,"spike"},{34.095,"spikeDrop"},
    {35.22,"tankCast"},{36.720,"tank"},{41.614,"stompCast"},{44.114,"stomp"},
    {48.00,"aim"},{56.009,"fire"},{57.109,"land"},{57.622,"spikeCast"},{60.122,"spike"},{66.122,"spikeDrop"},
    {67.188,"tankCast"},{68.688,"tank"},{73.614,"stompCast"},{76.134,"stomp"},
    {80.034,"aim"},{88.034,"fire"},{89.134,"land"},{89.588,"spikeCast"},{92.108,"spike"},
    {96.005,"recall"},{98.025,"return"},{98.108,"spikeDrop"},{102,"drain"},
    {104.04,"ascend"},{109.04,"air"},{122.293,"delugeCast"},{125.293,"deluge"},{142.144,"delugeCast"},{145.154,"deluge"},
    {153,"husks"},{157.115,"descent"},{161.115,"burn"},{164,"cycle"},
    {179.318,"tankCast"},{180.808,"tank"},{185.70,"stompCast"},{188.20,"stomp"},
    {192.11,"aim"},{200.13,"fire"},{201.23,"land"},{201.705,"spikeCast"},{204.205,"spike"},{210.205,"spikeDrop"},
    {211.311,"tankCast"},{212.811,"tank"},{217.72,"stompCast"},{220.234,"stomp"},
    {224.123,"aim"},{232.133,"fire"},{233.233,"land"},{233.704,"spikeCast"},{236.224,"spike"},{242.224,"spikeDrop"},
    {243.318,"tankCast"},{244.828,"tank"},{249.733,"stompCast"},{252.243,"stomp"},
    {256.126,"aim"},{264.136,"fire"},{265.236,"land"},{265.725,"spikeCast"},{268.235,"spike"},
    {272.118,"recall"},{274.138,"return"},{274.235,"spikeDrop"},{278,"drain"},{280.155,"ascend"},
    {285.155,"air"},{297.894,"delugeCast"},{300.904,"deluge"},{316.5,"delugeCast"},{319.5,"deluge"},{337,"delugeCast"},{340,"deluge"},
    {349,"husks"},{355,"descent"},{359,"burn"},{361,"cycle"},
    {368,"tankCast"},{369.5,"tank"},{373,"stompCast"},{375.5,"stomp"},
    {380,"aim"},{388,"fire"},{389.1,"land"},{394.5,"spikeCast"},{397,"spike"},{403,"spikeDrop"},
}
local forecast={stompCast="stomp",aim="aim",fire="fire",land="tremor",spikeCast="spikeCast",
    spike="spikes",spikeDrop="spikeout",recall="recall",["return"]="rebound",ascend="ascend",
    air="adds",delugeCast="deluge",husks="shelter",descent="cover",burn="burn",kill="done"}
local checkpoints={aim=true,spikeCast=true,recall=true,ascend=true,husks=true}
local isolated={{2,"aim"},{5.5,"fire"},{6.25,"land"}}

local function poolAt(s,x,y,r)
    for _,h in ipairs(s.crust) do
        if d2(x,y,h.x,h.y)<=(r+h.radius)^2 then return h end
    end
end
local spikeExitGrace,spikeEdgeTolerance=1.8,3
local function pool(s,x,y,r,playerGraceUntil)
    local h=poolAt(s,x,y,r)
    if h then h.radius=min(11,h.radius+1.6);return true end
    s.crust[#s.crust+1]={x=x,y=y,radius=r,playerGraceUntil=playerGraceUntil}
end
function A.SpikePlacement(s)
    local p=s.player
    if poolAt(s,p.x,p.y,4.2) then return "overlap" end
    for _,h in ipairs(s.spike and s.spike.others or {}) do
        local bot=s.raid[h.raider]
        if bot and d2(p.x,p.y,bot.x,bot.y)<=(4.2+3.8)^2 then return "overlap" end
    end
    local dropEdge=A.Boundary(atan2(p.y,p.x))*.68-spikeEdgeTolerance
    if d2(p.x,p.y,0,0)<dropEdge^2 then return "inside" end
    return "clear"
end
function A.Bonded(s)
    local a,b=s.adds[1],s.adds[2]
    return b and not a.broken and not b.broken and d2(a.x,a.y,b.x,b.y)<=40^2
end
local function breakAdd(s,h,i)
    if h.broken then return end
    h.health,h.broken=.01,true
    local vx,vy=cos(h.angle),sin(h.angle)
    local length=min(16,A.Boundary(h.angle)-sqrt(h.x*h.x+h.y*h.y)-1.4)
    s.cover[#s.cover+1]={x=h.x,y=h.y,cx=h.x+vx*7,cy=h.y+vy*7,slot=i,starts=s.time,length=length}
    if not s.firstCrustAt then s.firstCrustAt=s.time end
end
-- Shot and raid rates leave a real HP reserve through the fixed last mechanic.
local function damageBoss(s,amount)
    local before=s.bossHealth
    s.bossHealth=max(s.canFinish and 0 or .001,before-amount)
    return before-s.bossHealth
end
function A.MeleeTarget(s)
    if not s.ranged or s.player.dead or s.defeated or A.Stunned(s) then return end
    if not s.aerial then return s.boss,s.boss.radius+5,"boss" end
    -- Kite your own fixate at the edge of melee. Never redirect a swing
    -- to the healthier add on the opposite side of the room.
    local p=s.player
    local best,index,dist,kind,reach
    for i,h in ipairs(s.shardlings) do
        local d=d2(p.x,p.y,h.x,h.y)
        if not h.raider and d<=5^2 then return h,5,"shardling",i end
        if not dist or d<dist then best,index,dist,kind,reach=h,i,d,"shardling",5 end
    end
    for i,h in ipairs(s.adds) do
        if not h.broken then
            local d=d2(p.x,p.y,h.x,h.y)
            if not dist or d<dist or (kind=="shardling" and d<=7.5^2) then
                best,index,dist,kind,reach=h,i,d,"add",7.5
            end
        end
    end
    return best,reach,kind,index
end
function A.Target(s)
    if s.melee then
        local h,reach,kind,i=A.MeleeTarget(s)
        return h,kind,i,reach
    end
    if not s.aerial then return s.boss,"boss" end
    local p=s.player
    local best,index,dist
    for i,h in ipairs(s.shardlings) do
        if not h.raider and d2(p.x,p.y,h.x,h.y)<19^2 then return h,"shardling",i end
    end
    for i,h in ipairs(s.adds) do
        local d=d2(p.x,p.y,h.x,h.y)
        if not h.broken and (not dist or d<dist) then best,index,dist=h,i,d end
    end
    if best then
        local other=s.adds[3-index]
        if other and not other.broken and other.health-best.health>.18
            and d2(p.x,p.y,other.x,other.y)<=48^2 then
            return other,"add",3-index
        end
        return best,"add",index
    end
    for i,h in ipairs(s.shardlings) do
        local d=d2(p.x,p.y,h.x,h.y)
        if not dist or d<dist then best,index,dist=h,i,d end
    end
    if best then return best,"shardling",index end
    return s.boss,"boss"
end
local function hitConstruct(s,h,i,amount)
    for j=#s.shardlings,1,-1 do
        local small=s.shardlings[j]
        if d2(h.x,h.y,small.x,small.y)<=8^2 then
            small.health=small.health-.145*amount/.095
            if small.health<=0 then table.remove(s.shardlings,j) end
        end
    end
    h.health=max(0,h.health-amount)
    if h.health<=.01 then breakAdd(s,h,i) end
end
function A.TeamHit(s,key,amount)
    local i=key-s.cycle*10
    local h=s.aerial and s.adds[i]
    if not h or h.broken or amount%9.5~=0 then return end
    if not A.Bonded(s) then hitConstruct(s,h,i,amount/100) end
    return true
end
function A.Shoot(sim)
    local s=sim.state
    if not s.ranged or s.player.dead or s.defeated or s.status~="running" or A.Stunned(s) then return false,"inactive" end
    if s.time<(s.shotReady or 0) then return false,"cooldown" end
    local h,kind,i,reach=A.Target(s)
    if not h then return false,"no target" end
    local p=s.player
    if s.melee then
        if not EL.InMelee(s,h,reach) then return false,"range" end
    elseif d2(p.x,p.y,h.x,h.y)>48^2 then return false,"range" end
    local amount=kind=="boss" and A.shotDamage or kind=="add" and .095 or .29
    if s.burnActive and kind=="boss" then amount=amount*2 end
    if s.aerial and kind=="boss" then amount=amount*.01 end
    if kind=="boss" then amount=damageBoss(s,amount)
    elseif kind=="add" then
        if A.Bonded(s) then return false,"bond" end
        if s.team then EL.WorldcoreCoop.Strike(s,s.cycle*10+i,amount*100) end
        hitConstruct(s,h,i,amount)
    else
        h.health=h.health-amount
        if h.health<=0 then table.remove(s.shardlings,i) end
    end
    s.shotReady=s.time+A.shotCooldown
    s.practiceShot={time=s.time,x=p.x,y=p.y,z=(p.z or 0)+1.4,ex=h.x,ey=h.y,ez=kind=="boss" and 7 or kind=="add" and 4 or 1.8,buff=s.burnActive,bossDamage=kind=="boss" and amount or nil}
    s.shotCount=(s.shotCount or 0)+1
    return true
end
function A.PoolRadius(s,h)
    if not s.burnStart then return h.radius end
    return h.radius*clamp(1-(s.time-s.burnStart)/10)
end
function A.GoldPool(s,unit)
    if not s.burnStart then return end
    for _,h in ipairs(s.crust) do
        local r=A.PoolRadius(s,h)
        if r>0 and d2(unit.x,unit.y,h.x,h.y)<=r*r then return h end
    end
end
local function beginBurn(s)
    s.landings=(s.landings or 0)+1
    for _,h in ipairs(s.cover) do pool(s,h.x,h.y,3.8) end
    -- Group tactic seen after the landing: tank near a cluster of burn pools.
    -- Pick a covered side, but stay between the gold and the arena center.
    local anchor,score
    for _,h in ipairs(s.cover) do
        local nearby=0
        for _,patch in ipairs(s.crust) do
            if d2(h.x,h.y,patch.x,patch.y)<=25^2 then nearby=nearby+1 end
        end
        if not score or nearby>score then anchor,score=h,nearby end
    end
    s.burnAnchor=anchor
    s.bossPath=anchor and {fromX=0,fromY=0,x=anchor.x*.58,y=anchor.y*.58,
        starts=s.time+.65,ends=s.time+3} or nil
    s.recenterAt=nil
    s.aerial,s.burnStart=false,s.time
    s.burnReached,s.descentPath,s.failedDescent=nil,nil,nil
    s.boss.x,s.boss.y,s.boss.z=0,0,0
    s.descentFX={x=0,y=0,time=s.time}
    s.cover,s.orbs,s.shardlings,s.adds={},{},{},{}
    if s.cycle==2 then
        -- Ramp the raid through the entire final ground phase, never drop HP at a scripted kill.
        s.finalRaidDps=max(.0012,(s.bossHealth-.12)/(403-s.time))
    end
    phase(s,"Burn: enter Crumbled Azerite",s.nextEventAt)
end
local function event(self,id)
    local s,p=self.state,self.state.player
    if checkpoints[id] and not self.drill then s.checkpoint=s.checkpoint+1 end
    if id=="cycle" then
        s.cycle=s.cycle+1
        s.cover,s.adds,s.shardlings,s.orbs={}, {}, {}, {}
        s.escapePoolUntil=nil
        s.criticalOverlap=nil
        phase(s,"Crystalline Assault",s.nextEventAt)
    elseif id=="stomp" then
        local a=s.startAngle+s.stomps*1.17+pi
        s.stomps=s.stomps+1
        local edge=A.Boundary(a)*.78
        local x,y=cos(a)*edge,sin(a)*edge
        s.bossPath={fromX=s.boss.x,fromY=s.boss.y,x=x,y=y,starts=s.time-0.8,ends=s.time+.7}
        pool(s,x,y,6)
        s.stompFX={x=x,y=y,time=s.time}
        hurt(self,"Earthfracture Stomp",16,"stomp",1)
        s.stompDot={next=s.time+3,ends=s.time+30}
        s.recenterAt=s.time+1.4
        phase(s,"Earthfracture Stomp: Fractured Earth",s.nextEventAt)
    elseif id=="stompCast" then
        local a=s.startAngle+s.stomps*1.17+pi
        local edge=A.Boundary(a)*.78
        local x,y=cos(a)*edge,sin(a)*edge
        s.bossPath={fromX=s.boss.x,fromY=s.boss.y,x=x,y=y,starts=s.time,ends=s.nextEventAt}
        phase(s,"Earthfracture Stomp",s.nextEventAt)
    elseif id=="tankCast" then
        s.tankWindow={ends=s.nextEventAt,active=s.tank}
        phase(s,"Bonecrumble Slam",s.nextEventAt)
    elseif id=="tank" then
        s.tankWindow=nil;s.tank=3-s.tank;s.tankSwapFX=s.time
        phase(s,"Bonecrumble Slam: simulated tank swap",s.nextEventAt)
    elseif id=="drain" then s.wallCrystals={};phase(s,"Reposition",s.nextEventAt)
    elseif id=="aim" then s.volley=s.volley+1;volley(self);phase(s,"Crystalline Sling: aim at a free wall",s.nextEventAt)
    elseif id=="fire" then lock(self);phase(s,"Crystalline Sling: move clear",s.nextEventAt)
    elseif id=="land" then
        local nearest=100
        s.wallImpact={}
        local pressure=0
        for _,h in ipairs(s.shots) do
            local distance=sqrt(d2(p.x,p.y,h.ex,h.ey))
            nearest=min(nearest,distance)
            pressure=pressure+max(0,1-distance/64)*11
            s.wallImpact[#s.wallImpact+1]={x=h.ex,y=h.ey,time=s.time}
        end
        if not self.drill then hurt(self,"Crystalline Tremor",pressure,"tremor",1) end
        s.tremor={distance=nearest,untilTime=s.time+2.5}
        land(s);phase(s,"Crystalline Tremor",s.nextEventAt)
    elseif id=="spikeCast" then
        local mark,recall,rebound,drop=unpack(flow,s.eventIndex,s.eventIndex+3)
        if mark and mark[2]=="spike" and recall and recall[2]=="recall"
            and rebound and rebound[2]=="return" and drop and drop[2]=="spikeDrop" then
            s.criticalOverlap={markAt=mark[1],returnAt=rebound[1],dropAt=drop[1],ends=rebound[1]+4}
        end
        phase(s,"Rupturing Spikes",s.nextEventAt)
    elseif id=="spike" then
        local own=s.assignments.spikes[s.cycle]~=s.volley
        s.spike={ends=s.nextEventAt,radius=8,others={},own=own,next=s.time+1}
        if s.criticalOverlap then s.criticalOverlap.own=own end
        for i=1,own and 3 or 4 do
            local a=s.startAngle+i*math.pi/2+s.stomps*.17
            local edge=A.Boundary(a)*.83
            s.spike.others[i]={x=cos(a)*edge,y=sin(a)*edge}
        end
        EL.AzhemothRaid.AssignSpikes(s)
        phase(s,"Rupturing Spikes: drop at the edge",s.nextEventAt)
    elseif id=="spikeDrop" then
        local own=s.spike and s.spike.own
        local nearby=own and 1 or 0
        if own and not p.dead then
            local placement=A.SpikePlacement(s)
            pool(s,p.x,p.y,4.2,s.time+spikeExitGrace)
            if placement=="overlap" then s.coachError={time=s.time,reason="Spikes: overlapping pool"}
            elseif placement=="inside" then s.coachError={time=s.time,reason="Spikes: dropped inside"}
            else s.coachSuccess={time=s.time,reason="Spikes: clean edge drop"} end
        end
        for _,h in ipairs(s.spike and s.spike.others or {}) do
            local bot=s.raid[h.raider]
            if bot then
                pool(s,bot.x,bot.y,3.8)
                if d2(p.x,p.y,bot.x,bot.y)<=8^2 then nearby=nearby+1 end
            end
        end
        if nearby>0 then hurt(self,"Rupturing Spikes",nearby*16,"spikeBurst",1) end
        if not own and nearby>0 and not p.dead then
            s.coachError={time=s.time,reason="Spikes: stood in another circle"}
        end
        if own then
            s.spikeFX={x=p.x,y=p.y,time=s.time}
            s.escapePoolUntil=s.time+spikeExitGrace
        end
        s.spike=nil
        if s.cycle==3 then s.canFinish=true end
        if s.phase~="Crystalline Rebound: dodge" then
            phase(s,own and "Fractured Earth: move out" or "Reposition",s.nextEventAt)
        end
    elseif id=="recall" then phase(s,"Crystalline Rebound: leave the lines",s.nextEventAt)
    elseif id=="return" then
        s.returnStart,s.returnEnd=s.time,s.time+3.45
        s.reboundPulse={next=s.time,left=3}
        phase(s,"Crystalline Rebound: dodge",s.returnEnd)
    elseif id=="ascend" then
        phase(s,"Brilliant Ascent",s.nextEventAt)
    elseif id=="air" then
        s.wallCrystals={}
        s.airStart=s.time;s.nextOrb=nil;s.orbEmits=0;s.airAnchor=s.startAngle+.8+s.cycle*.7
        s.cover={};s.orbs={};s.adds={};s.shardlings={};s.aerial=true
        s.orbImpact=nil;s.firstCrustAt=nil;s.nextCore=s.time+3;s.airPressure=nil
        for sign=-1,1,2 do
            local angle=s.airAnchor+(sign==1 and pi or 0)
            local x,y=cos(angle),sin(angle)
            s.adds[#s.adds+1]={x=x*21,y=y*21,angle=angle,tank=sign==1 and 1 or 2,health=1,nextBlast=s.time+(sign==1 and 9 or 6)}
        end
        local targets=s.assignments.shardlings[s.cycle]
        for i=1,3 do
            local a=s.airAnchor+i*2*pi/3
            s.shardlings[i]={x=cos(a)*7,y=sin(a)*7,health=1,
                expires=s.time+(i==3 and (s.cycle==1 and 53 or 75) or 22+i*3),
                raider=targets[i]~=0 and targets[i] or nil}
        end
        phase(s,"Brilliant Ascent: kite and dodge orbs",s.nextEventAt)
    elseif id=="delugeCast" then
        phase(s,"Radiant Deluge: incoming",s.nextEventAt)
    elseif id=="deluge" then
        s.nextOrb=s.time;s.orbEmits=5
        phase(s,"Radiant Deluge",s.nextEventAt)
    elseif id=="husks" then
        if #s.cover==2 then s.adds={} end
        phase(s,"Crystalized Crust: find a husk",s.nextEventAt)
    elseif id=="descent" then
        s.descentPath={starts=s.nextEventAt-.75,ends=s.nextEventAt}
        phase(s,"Shattering Descent: get behind a husk",s.nextEventAt)
    elseif id=="burn" then
        if not A.Protected(s) then
            s.descentFX={x=0,y=0,time=s.time}
            s.failedDescent=true
            fail(self,"Shattering Descent: no cover")
            return
        end
        s.coachSuccess={time=s.time,reason="Shattering Descent: sheltered"}
        beginBurn(s)
    end
end
local function stepMechanics(self,dt)
    local s,t=self.state,self.state.time
    local events=self.drill and isolated or flow
    local previousPhase=s.phase
    local previousLines=s.lines
    local e=events[s.eventIndex]
    while e and t>=e[1]-1e-8 do
        s.eventIndex=s.eventIndex+1
        s.nextEventAt=(events[s.eventIndex] or {self.duration})[1]
        event(self,e[2]);e=events[s.eventIndex]
        if s.player.dead then break end
    end
    if s.forecastIndex~=s.eventIndex then
        s.forecastIndex=s.eventIndex
        s.upcoming=nil
        for i=s.eventIndex,#events do
            local next=events[i]
            if forecast[next[2]] then
                s.upcoming={key=forecast[next[2]],at=next[1]}
                break
            end
        end
    end
    if s.aerial then
        local p=s.player
        local a=(s.airAnchor or 0)+(t-s.airStart)*.29
        local bounce=math.sin((t-s.airStart)*1.8)
        s.boss.x,s.boss.y,s.boss.z=cos(a)*10,sin(a)*10,7.5+bounce*2.7
        local land=s.descentPath
        if land and t>=land.starts then
            if not land.x then land.x,land.y,land.z=s.boss.x,s.boss.y,s.boss.z end
            local f=clamp((t-land.starts)/(land.ends-land.starts))
            s.boss.x,s.boss.y,s.boss.z=land.x*(1-f),land.y*(1-f),land.z*(1-f*f)
        end
        local living=0
        for _,h in ipairs(s.adds) do
            if not h.broken then
                living=living+1
                -- Move to the tank's outward station. Keep the actual centre
                -- for Bond, frontal checks and the position of the final husk.
                if h.tank and not h.settled then
                    local dx,dy=24*cos(h.angle)-h.x,24*sin(h.angle)-h.y
                    local length=sqrt(dx*dx+dy*dy)
                    local part=length<=dt*4 and 1 or dt*4/length
                    h.x,h.y=h.x+dx*part,h.y+dy*part
                    h.settled=part==1
                end
            end
        end
        local echoes=living==1 and s.firstCrustAt and (1+math.floor((t-s.firstCrustAt)/5)) or 0
        s.airPressure=echoes>0 and echoes or nil
        local pressure=1+min(echoes,8)*.30
        if s.nextCore and t>=s.nextCore and living>0 then
            s.nextCore=s.nextCore+3
            hurt(self,echoes>0 and "Unbound Echoes" or "Pulsing Core",living*4*pressure,"core",1)
        end
        local bonded=A.Bonded(s)
        for i,h in ipairs(s.adds) do
            if not h.broken and not bonded then
                h.health=h.health-dt*(s.cycle==1 and .02255 or .01553)
                if h.health<=.01 then breakAdd(s,h,i) end
            end
            if not h.broken and t>=h.nextBlast-1e-8 then
                if A.InBlast(h,p.x,p.y) then fail(self,"Radiant Blast") end
                h.nextBlast=h.nextBlast+9
            end
        end
        for i=#s.shardlings,1,-1 do
            local h=s.shardlings[i]
            if t>=h.expires then table.remove(s.shardlings,i)
            else
                local watched=h.raider and s.raid[h.raider] or s.player
                local dx,dy=watched.x-h.x,watched.y-h.y
                local len=sqrt(dx*dx+dy*dy)
                h.px,h.py=h.x,h.y
                if len>0 then local move=min(len,dt*3.3)/len;h.x,h.y=h.x+dx*move,h.y+dy*move end
            end
        end
        if s.nextOrb and t>=s.nextOrb-1e-8 then
            local a=atan2(p.y-s.boss.y,p.x-s.boss.x)
            for i=-2,2 do
                local yaw=a+i*.31+(5-s.orbEmits)*.11
                s.orbs[#s.orbs+1]={x=s.boss.x,y=s.boss.y,dx=cos(yaw),dy=sin(yaw)}
            end
            s.orbEmits=s.orbEmits-1
            s.nextOrb=s.orbEmits>0 and s.nextOrb+2.15 or nil
        end
        for i=#s.orbs,1,-1 do
            local h=s.orbs[i]
            if h.exiting then table.remove(s.orbs,i)
            else
                h.px,h.py=h.x,h.y
                h.x,h.y=h.x+h.dx*13*dt,h.y+h.dy*13*dt
                local range=d2(h.x,h.y,0,0)
                h.exiting=range>35^2 and range>(A.Boundary(atan2(h.y,h.x))+A.orbRadius)^2
            end
        end
    else
        s.boss.z=0
        if s.recenterAt and t>=s.recenterAt then
            s.bossPath={fromX=s.boss.x,fromY=s.boss.y,x=0,y=0,starts=t,ends=t+2.6}
            s.recenterAt=nil
        end
        local path=s.bossPath
        if path then
            local f=clamp((t-path.starts)/(path.ends-path.starts))
            s.boss.x,s.boss.y=mix(path.fromX,path.x,f),mix(path.fromY,path.y,f)
            if f>=1 then s.bossPath=nil end
        end
    end
    if not s.player.dead then
        local dot=s.stompDot
        if dot and t>=dot.next then
            hurt(self,"Earthfracture Stomp",4,"stompDot",.5)
            dot.next=dot.next+3
            if dot.next>dot.ends then s.stompDot=nil end
        end
        local spikes=s.spike
        if spikes and spikes.own and t>=spikes.next then
            hurt(self,"Rupturing Spikes",4,"spikeDot",.5)
            spikes.next=spikes.next+1
        end
        local pulse=s.reboundPulse
        if pulse and t>=pulse.next then
            s.reboundPulseFX={x=s.boss.x,y=s.boss.y,time=t}
            hurt(self,"Crystalline Rebound",17,"reboundPulse",.5)
            pulse.left=pulse.left-1;pulse.next=pulse.next+2
            if pulse.left<=0 then s.reboundPulse=nil;s.criticalOverlap=nil end
        end
    end
    if s.burnStart and t-s.burnStart>=10 then
        if not s.burnReached then s.coachError={time=t,reason="Crumbled Azerite: missed buff"} end
        s.crust={};s.burnStart,s.burnAnchor,s.burnActive=nil,nil,false
        s.bossPath={fromX=s.boss.x,fromY=s.boss.y,x=0,y=0,starts=t,ends=t+2.6}
    end
    if s.delugeDot and not s.player.dead then
        if t>=s.delugeDot.ends then s.delugeDot=nil
        elseif t>=s.delugeDot.tick then
            hurt(self,"Radiant Deluge",3,"delugeDot",.5)
            s.delugeDot.tick=s.delugeDot.tick+1
        end
    end
    if not self.drill and not s.aerial and not s.defeated and not A.Stunned(s) then
        local raidDps=s.finalRaidDps or (s.cycle<2 and .0018 or .00118)
        if s.burnStart and #s.raid>0 then
            -- Credit only the NPCs actually standing in transformed pools.
            -- The player's own bonus is applied separately by Shoot.
            local buffed=0
            for _,unit in ipairs(s.raid) do
                if (unit.role~="melee" or d2(unit.x,unit.y,s.boss.x,s.boss.y)<=(s.boss.radius+5)^2)
                    and A.GoldPool(s,unit) then buffed=buffed+1 end
            end
            raidDps=raidDps*(1+buffed/#s.raid)
        end
        if s.canFinish then raidDps=max(.010,raidDps) end
        damageBoss(s,dt*raidDps)
        if s.canFinish and s.bossHealth<=0 then s.defeated=true;phase(s,"Azhemoth defeated",t) end
    end
    if s.defeated then s.bossHealth=0 end
    if s.bleed and not s.player.dead then
        if t>=s.bleed.expires then s.bleed=nil
        elseif t>=s.bleed.tick then
            hurt(self,"Jagged Fists",s.bleed.stacks*2.5,"jagged",.5)
            s.bleed.tick=s.bleed.tick+2
        end
    end
    if A.Stunned(s) then
        local c=s.collision
        if t>=c.tick then
            hurt(self,c.reason,18,"collision",.5)
            c.tick=c.tick+1
            if c.tick>c.ends+.01 then s.collision=nil end
        end
        s.healAt=t+.4
    elseif s.healAt and t>=s.healAt and not s.player.dead then
        s.health=min(100,(s.health or 100)+(s.burnActive and 8 or 4));s.healAt=t+.4
    end
    if not A.Stunned(s) then EL.AzhemothRaid.Update(s,dt) end
    s.lines={}
    s.slingConflict,s.conflictX,s.conflictY=nil,nil,nil
    for i,h in ipairs(s.shots) do
        local ex,ey=target(s,h,i)
        local f=clamp(1-(s.phaseEnds-t)/(self.drill and .75 or 1.10))
        local flying=s.phase=="Crystalline Sling: move clear"
        if h.own and not flying then s.slingConflict,s.conflictX,s.conflictY=A.SlingConflict(s,ex,ey) end
        s.lines[#s.lines+1]={x=h.x,y=h.y,ex=ex,ey=ey,own=h.own,raider=h.raider,
            mx=flying and mix(h.x,ex,f) or h.x,my=flying and mix(h.y,ey,f) or h.y}
    end
    if s.phase:find("Crystalline Rebound",1,true) then
        local f=s.phase=="Crystalline Rebound: dodge" and clamp((t-s.returnStart)/(s.returnEnd-s.returnStart)) or 0
        for _,h in ipairs(s.wallCrystals) do
            s.lines[#s.lines+1]={x=h.x,y=h.y,ex=h.ox,ey=h.oy,
                mx=mix(h.x,h.ox,f),my=mix(h.y,h.oy,f),reverse=true}
        end
    end
    self.trailingLines=nil
    if (previousPhase=="Crystalline Sling: move clear" or previousPhase=="Crystalline Rebound: dodge") and previousPhase~=s.phase then
        self.trailingLines=previousLines
    end
    self.fromTime=t-dt
end
local function hazards(self)
    local s,p=self.state,self.state.player
    if p.dead then return end
    local angle=atan2(p.y,p.x)
    local edge=d2(p.x,p.y,0,0)<35^2 and 100 or A.Boundary(angle)
    if d2(p.x,p.y,0,0)>edge^2 then
        if self.drill then s.arenaExit=true;fail(self,"Fell off the platform");return end
        p.x,p.y=cos(angle)*(edge-.55),sin(angle)*(edge-.55)
    end
    local ax,ay=self._previousX or p.x,self._previousY or p.y
    local from,t=self.fromTime,s.time
    for _,set in ipairs({s.lines,self.trailingLines or {}}) do
        for _,h in ipairs(set) do
            local starts,ends,label
            if h.reverse and s.returnStart and (s.phase=="Crystalline Rebound: dodge" or set==self.trailingLines) then
                starts,ends,label=s.returnStart,s.returnEnd,"Crystalline Rebound"
            elseif not h.reverse and (s.phase=="Crystalline Sling: move clear" or set==self.trailingLines) then
                ends=set==self.trailingLines and t or s.phaseEnds
                starts,label=ends-(self.drill and .75 or 1.10),"Crystalline Sling"
            end
            if starts and t>starts and from<ends then
                local left,right=max(from,starts),min(t,ends)
                local a,b=clamp((left-starts)/(ends-starts)),clamp((right-starts)/(ends-starts))
                local a1,a2=clamp((left-from)/max(.000001,t-from)),clamp((right-from)/max(.000001,t-from))
                local qx,qy=mix(ax,p.x,a1),mix(ay,p.y,a1)
                local rx,ry=mix(ax,p.x,a2),mix(ay,p.y,a2)
                if contact(qx-mix(h.x,h.ex,a),qy-mix(h.y,h.ey,a),rx-mix(h.x,h.ex,b),ry-mix(h.y,h.ey,b),0,0,1.35) then
                    if self.drill then fail(self,label);return end
                    if hurt(self,label,28,label,.85) then
                        local dx,dy=h.ex-h.x,h.ey-h.y
                        local len=sqrt(dx*dx+dy*dy)
                        if len>.01 then self._forcedMovement={x=p.x,y=p.y,dx=dx*4/len,dy=dy*4/len,starts=t,duration=.24,height=.8} end
                    end
                end
            end
        end
    end
    for i=#s.orbs,1,-1 do
        local h=s.orbs[i]
        if s.aerial and contact(ax-(h.px or h.x),ay-(h.py or h.y),p.x-h.x,p.y-h.y,0,0,A.orbRadius)
            and hurt(self,"Radiant Deluge",25,"deluge",.12) then
            s.delugeDot={ends=t+8,tick=t+1}
            s.orbImpact={x=h.x,y=h.y,time=t}
            table.remove(s.orbs,i)
        elseif h.exiting then table.remove(s.orbs,i) end
    end
    for _,h in ipairs(s.shardlings) do
        if not h.raider and contact(ax-(h.px or h.x),ay-(h.py or h.y),p.x-h.x,p.y-h.y,0,0,1.4) and
           hurt(self,"Azerite Shardling reached you",10,"shardling",1.3) then
            local old=s.bleed
            s.bleed={stacks=min(7,(old and old.stacks or 0)+1),expires=t+16,tick=old and old.tick or t+2}
        end
    end
    s.burnActive=A.GoldPool(s,p)~=nil
    if s.burnActive then
        if not s.burnReached then s.coachSuccess={time=t,reason="Crumbled Azerite: buff gained"} end
        s.burnReached=true
    end
    for _,h in ipairs(s.crust) do
        local rad=A.PoolRadius(s,h)
        if s.burnStart then
            if contact(ax,ay,p.x,p.y,h.x,h.y,rad) then hurt(self,"Crumbled Azerite",3,"gold",2) end
        elseif t>=(h.playerGraceUntil or 0) then
            -- Only sweep the dangerous part of the frame if grace expired mid-step.
            local fraction=h.playerGraceUntil and h.playerGraceUntil>from and clamp((h.playerGraceUntil-from)/max(.000001,t-from)) or 0
            if contact(mix(ax,p.x,fraction),mix(ay,p.y,fraction),p.x,p.y,h.x,h.y,rad) then
                hurt(self,"Fractured Earth",15,"earth",1)
            end
        end
    end

end
local stunnedInput={}
local function step(self,input,dt)
    if self.state.player.dead and not self.drill then self.state.status="wiped";return end
    if A.Stunned(self.state) then
        input=stunnedInput
        self._jumpQueued,self._planarVX,self._planarVY=false,0,0
    end
    dt=min(dt,max(0,self.duration-self.state.time))
    self.baseStep(self,input,dt,self.state.elapsed+dt)
    if self.state.ranged and input.shoot then A.Shoot(self) end
    if self.state.player.dead and not self.drill then self.state.status="wiped"
    elseif self.state.defeated or self.state.time>=self.duration-1e-8 then self.state.status="finished" end
end
local function result(self)
    local r=self.baseResult(self)
    if r then r.version=self.version;r.highscoreEligible=r.highscoreEligible and not self.rewound end
    return r
end
local function revive(self)
    if not self.baseRevive(self) then return false end
    local s,p=self.state,self.state.player
    p.x,p.y,p.previousX,p.previousY=0,-5,0,-5
    s.status="running";s.assisted=true;s.health=100;s.bleed=nil;s.delugeDot=nil;s.coachError=nil
    s.collision=nil
    if s.failedDescent then beginBurn(s) end
    return true
end
local function assignments(self)
    local function draw(n) return 1+math.floor(self:_random()*n) end
    local plan={sling={draw(3),3+draw(3)},spikes={draw(3),3+draw(3)},shardlings={}}
    -- Training distribution: both jobs in each full pull, in random order.
    -- The long-lived third Shardling remains an NPC job for the shelter lesson.
    local kiteAir,kiteSlot=draw(2),draw(2)
    for air=1,2 do
        local eligible={5,6,7,8,9}
        local targets={}
        for i=1,3 do
            targets[i]=air==kiteAir and i==kiteSlot and 0 or table.remove(eligible,draw(#eligible))
        end
        plan.shardlings[air]=targets
    end
    return plan
end
function A.New(options)
    options=options or {}
    local self=EL.Simulation.New({loop=1,seed=options.seed,mode=options.mode,timeScale=options.timeScale,assist=options.assist})
    self.drill=options.azhemothDrill=="sling"
    self.version=A.Version(options)
    self.duration=self.drill and A.drillDuration or A.flowDuration
    self.baseStep,self.baseResult,self.baseRevive=self._step,self.GetResult,self.Revive
    self._step,self.GetResult,self.Revive=step,result,revive
    self._moveWaves,self._checkHazards=stepMechanics,hazards
    self._queue,self._queueIndex,self._startTime={},1,0
    local s,p=self.state,self.state.player
    s.scenario,s.time,s.arenaRadius,s.speed="azhemoth",0,A.radius,self.options.timeScale
    s.ranged=not self.drill
    s.pools,s.waves,s.shots,s.lines,s.wallCrystals,s.cover,s.orbs,s.crust={},{},{},{},{},{},{},{}
    s.failureSerial,s.checkpoint,s.volley,s.eventIndex=0,1,0,1
    s.cycle,s.stomps,s.tank=0,0,1
    s.adds,s.shardlings={},{};s.health,s.healAt,s.bossHealth=100,.4,1
    s.startAngle=self:_random()*.40-pi/2-.45
    if not self.drill then s.assignments=assignments(self) end
    p.x,p.y,p.yaw,p.displayYaw=0,-21,pi/2,pi/2
    p.previousX,p.previousY,p.previousYaw,p.previousDisplayYaw=p.x,p.y,p.yaw,p.displayYaw
    s.boss.x,s.boss.y,s.boss.z,s.boss.radius=0,0,0,5.5
    EL.AzhemothRaid.New(s)
    s.upcoming=self.drill and {key="aim",at=2} or {key="stomp",at=9.62}
    phase(s,"Get ready",self.drill and 2 or 5)
    return self
end
