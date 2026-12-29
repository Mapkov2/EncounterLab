local _,EL=...
local F={}; F.__index=F; EL.KethrezarFight=F
local min,max,sqrt,sin,cos,pi=math.min,math.max,math.sqrt,math.sin,math.cos,math.pi
local dt=1/60
F.scale=28
F.names={domain="Abyssal Domain",crush="Abyssal Crush",orb="Writhing Madness",leak="Writhing Madness",
    pool="Consuming Horror",wrath="Phantasmal Wrath",echo="Phantasmal Oblivion",edge="Void Bound",
    assault="Abyssal Assault",space="End of Oblivion",raid="Oblivion's Grasp"}
local function d(x,y,u,v) return (x-u)^2+(y-v)^2 end
local function within(p,o,r) return d(p.x,p.y,o.x,o.y)<r*r end
local function polar(a,r) return cos(a)*r,sin(a)*r end
local function magnitude(x,y) return sqrt(x*x+y*y) end
local function rand(s,n)
    s.rng=s.rng*48271%2147483647
    return s.rng%n+1
end
local function approach(p,x,y,speed)
    local dx,dy=x-p.x,y-p.y
    local len=magnitude(dx,dy)
    if len<.001 then p.moving=false; return end
    local step=min(speed*dt,len)
    p.x,p.y=p.x+dx/len*step,p.y+dy/len*step
    p.yaw=math.atan2(dy,dx);p.moving=true
end
local function person(x,y,role,group)
    return {x=x,y=y,yaw=pi/2,z=0,role=role,group=group,stacks=0,tempered=0}
end
local function summarize(s,key,detail)
    if s.lastMistake and s.lastMistake.key==key and s.time-s.lastMistake.time<2.6 then return end
    s.lastMistake={time=s.time,key=key,name=F.names[key],detail=detail}
    s.mistakes=s.mistakes+1
end
local function wipe(s,key)
    s.result="failed";s.reason=F.names[key];s.failKey=key
end
local function raidHit(s,amount,key)
    s.raidHP=max(0,s.raidHP-amount)
    if s.raidHP<=0 then wipe(s,key) end
end
local function hit(s,amount,key,detail)
    if s.invulnerable>s.time then return end
    s.health=s.health-(s.defending>s.time and .48 or 1)*amount
    if key then summarize(s,key,detail) end
    if s.health<=0 then
        s.health=35;s.invulnerable=s.time+2.8;s.recoveries=s.recoveries+1
        if key and s.lastMistake then s.lastMistake.recovered=true end
    end
end
local madnessTick=1.8
local function addMadness(s,p)
    p.stacks=p.stacks+1
    p.dropAt=s.time+5
    p.dropGoal=nil
    p.nextDot=p.nextDot and min(p.nextDot,s.time+1) or s.time+1
end
local function tank(s,slot)
    return s.raid[slot<=1 and 1 or 2]
end
function F.TeamLetter(group) return group==1 and "A" or "B" end
local function beginDomain(s)
    s.domainCount=s.domainCount+1
    local grp=(s.domainCount-1)%2+1
    local a={x=0,y=-.15,r=.47,group=grp,start=s.time,impact=s.time+5,ends=s.time+24.5,hits=0}
    if grp==1 then s.pairSoaks=0 end
    s.domain=a
    s.nextDomain=s.nextDomain+(grp==1 and 40 or 60)
end
local function releaseDomain(s)
    if not s.domain then return end
    local function release(p)
        p.inside=nil
    end
    release(s.player)
    for _,p in ipairs(s.raid) do release(p) end
    s.domain=nil;s.slam=nil
end
local function startEchoes(s)
    s.echoCount=s.echoCount+1;s.nextEcho=s.nextEcho+100
    local p=s.player
    if p.tempered<=s.time then
        summarize(s,"wrath")
        p.wrathUntil,p.nextWrathTick=s.time+30,s.time+2
        local len=max(.01,magnitude(p.x,p.y))
        if len<=.01 then p.y=-.12 else p.x,p.y=p.x/len*.87,p.y/len*.87 end
    end
    raidHit(s,12,"wrath")
    local w={echoes={},start=s.time,fire=s.time+15.45,ends=s.time+22.45}
    local shift=rand(s,8)*pi/12
    local own=((s.echoCount+s.echoOffset)%2==0) and rand(s,4) or 0
    local bot=3
    for i=1,4 do
        local x,y=polar(shift+(i-1)*pi/2,.83)
        local assigned
        if i==own then assigned=p else assigned=s.raid[bot];bot=bot+1 end
        w.echoes[i]={x=x,y=y,target=assigned,own=i==own,id=i}
    end
    s.echoWave=w
end
local function segmentDist(x,y,a,b,ray)
    local dx,dy=b.x-a.x,b.y-a.y
    local len=dx*dx+dy*dy
    if len<.0000001 then return d(x,y,a.x,a.y),0 end
    local f=((x-a.x)*dx+(y-a.y)*dy)/len
    local q=max(0,ray and f or min(1,f))
    return d(x,y,a.x+dx*q,a.y+dy*q),f
end
F.segmentDist=segmentDist
local function echoAim(w,i)
    local e,n=w.echoes[i],w.echoes[i%#w.echoes+1]
    return e.x+(n.x-e.x)*.49,e.y+(n.y-e.y)*.49
end
F.EchoAim=echoAim
function F.EchoEnd(s,e,target)
    local dx,dy=target.x-e.x,target.y-e.y
    local len=magnitude(dx,dy)
    if len<.001 then return e.x,e.y end
    dx,dy=dx/len,dy/len
    local along=e.x*dx+e.y*dy
    local t=sqrt(max(0,along^2+s.radius^2-e.x^2-e.y^2))-along
    return e.x+dx*t,e.y+dy*t
end
local function refreshEchoes(s)
    local w=s.echoWave
    if not w then return end
    local p=s.player
    if s.time>=w.fire and not w.fired then
        w.fired=true
        local cleared,own,playerHit={},nil,false
        for i,e in ipairs(w.echoes) do
            local x,y=F.EchoEnd(s,e,e.target)
            e.aim={x=x,y=y}
            local nearest,best=nil,math.huge
            for j,n in ipairs(w.echoes) do
                if i~=j then
                    local dist,f=segmentDist(n.x,n.y,e,e.aim)
                    if dist<.066^2 and f>.02 and f<best then best=f;nearest=j end
                end
            end
            if nearest then cleared[nearest]=true end
            if e.own then own={expected=i%#w.echoes+1,hit=nearest} end
            if not e.own and segmentDist(p.x,p.y,e,e.aim)<.036^2 then playerHit=true end
        end
        local survivors=0
        for i,e in ipairs(w.echoes) do e.dead=cleared[i]; if not e.dead then survivors=survivors+1 end end
        s.echoSurvivors=s.echoSurvivors+survivors
        if survivors==0 then s.echoClears=s.echoClears+1 end
        if own and survivors>0 and own.hit~=own.expected then summarize(s,"echo","aim") end
        if own then hit(s,5) end
        if playerHit then hit(s,19,"echo","crossed") end
        w.nextTick=s.time+.85
    elseif w.fired and s.time>=w.nextTick then
        w.nextTick=w.nextTick+1
        for _,e in ipairs(w.echoes) do
            if not e.dead then
                local inside=segmentDist(p.x,p.y,e,e.aim)<.035^2
                if inside then hit(s,16,"echo","crossed") end
                raidHit(s,2.4,"echo")
            end
        end
    end
    if s.time>=w.ends then s.echoWave=nil end
end
local function spawnOrb(s,a,own,slot,near)
    local x,y=polar(a,near and .35 or s.radius-.018)
    local o={x=x,y=y,portalX=x,portalY=y,own=own,slot=slot,speed=near and .095 or .083,born=s.time}
    s.orbs[#s.orbs+1]=o
    s.orbCount=s.orbCount+1
end
local function orbs(s)
    local wave=s.orbWave+1;s.orbWave=wave
    local available=not s.domain or s.domain.active and not s.player.inside
    local own=available and (wave+s.orbOffset)%3~=0
    -- Maximum 46:34: seven or eight at the rear in a large raid. This
    -- optional pressure drill uses eight lanes and the existing NPC group.
    if s.orbPressure and s.phase==2 then
        local assigned=wave%2==0 and 3 or 6
        for j=1,8 do
            spawnOrb(s,-pi/2+(j-4.5)*.29,own and j==assigned,3+(j+wave-2)%8)
        end
        s.nextOrbs=s.time+12
        return
    end
    local radial=math.atan2(s.player.y,s.player.x)
    local a=s.phase==2 and (-pi/2+(wave%2==0 and -.42 or .42)) or radial+(wave%2==0 and .18 or -.18)
    spawnOrb(s,a,own,7)
    local availableBots={}
    for i=3,#s.raid do
        if not s.domain or s.raid[i].group~=s.domain.group then availableBots[#availableBots+1]=i end
    end
    for j=1,3 do
        local b=(s.phase==2 and -pi/2 or pi/2)+(j-2)*.64+.14
        spawnOrb(s,b,false,availableBots[j],j==1 and s.phase==1 and not s.domain)
    end
    if not own then
        local o=s.orbs[#s.orbs-3]
        o.slot=availableBots[4]
        if s.phase==1 and s.domain then
            o.x,o.y=polar(pi/2-1.10,s.radius-.018)
            o.portalX,o.portalY=o.x,o.y
        end
    end
    s.nextOrbs=s.time+(s.phase==2 and 12 or 13)
end
-- Each Crush releases Madness on the struck side. The portals are shown
-- throughout the lock; their exact coordinates are trainer approximations.
local function crushOrb(s,a,side)
    local portal=a.portals[side<0 and 1 or 2]
    local slot=a.group+(side<0 and 4 or 6)
    local own=a.hits==1 and s.player.inside and s.player.group==a.group
    s.orbs[#s.orbs+1]={x=portal.x,y=portal.y,portalX=portal.x,portalY=portal.y,domainPortal=true,
        own=own,slot=slot,speed=.066,born=s.time}
    s.orbCount=s.orbCount+1
end
local function orbStep(s)
    local p=s.player
    for i=#s.orbs,1,-1 do
        local o=s.orbs[i]
        local dx,dy=s.boss.x-o.x,s.boss.y-o.y
        local len=magnitude(dx,dy)
        local a=s.domain
        local gated=a and a.active
        local inner=gated and within(o,a,a.r)
        local take=within(p,o,.050) and (not gated or (not not p.inside)==inner) and s.invulnerable<=s.time and p.z<1.6 and p.stacks<8
        local npc=s.raid[o.slot]
        -- Once through the locked wall, only Inner can still reach this orb.
        if inner and (o.own and not p.inside or not o.own and npc and not npc.inside) then
            local best=math.huge
            for j=3,#s.raid do
                local n=s.raid[j]
                if n.inside then
                    local cost=d(n.x,n.y,o.x,o.y)+n.stacks*.01
                    if cost<best then best,npc,o.slot,o.own=cost,n,j,false end
                end
            end
        end
        if take then
            addMadness(s,p)
            s.playerSoaks=s.playerSoaks+1
            table.remove(s.orbs,i)
        elseif not o.own and npc and (not gated or (not not npc.inside)==inner) and within(npc,o,.069) then
            addMadness(s,npc)
            table.remove(s.orbs,i)
        elseif len<=.09 then
            -- Each unresolved raid-wide application compounds the next
            -- impact. Personal catches do not count as raid-wide stacks.
            s.unresolved=(s.leakUntil or 0)>s.time and s.unresolved+1 or 1
            s.leakUntil=s.time+5
            for _,a in ipairs(s.raid) do addMadness(s,a) end
            addMadness(s,p);summarize(s,"leak",o.own and "leak" or "leakOther")
            -- Four ticks before the five-second drop share the old raid hit.
            raidHit(s,(13-4*madnessTick)*s.unresolved,"leak");s.leaks=s.leaks+1
            table.remove(s.orbs,i)
        else
            o.x,o.y=o.x+dx/len*o.speed*dt,o.y+dy/len*o.speed*dt
        end
    end
end
function F.PoolRadius(stacks)
    if stacks<=0 then return 0 end
    return min(.097,.030+.012*stacks)
end
function F.TeamDrop(s,o)
    if o.r<.042 or o.r>.097 or o.x^2+o.y^2>1 then return end
    s.pools[#s.pools+1]={x=o.x,y=o.y,r=F.PoolRadius(1),full=o.r,start=min(s.time,o.at),remote=true}
    return true
end
-- Use the existing exit grace for the growth animation. The outline always
-- shows the final footprint, including while the pool is still forming.
local poolGrace,smallPool=1.18,F.PoolRadius(1)
local function dot(s,p,own)
    if p.stacks==0 then return end
    if s.time+1e-8>=p.dropAt then
        local r=F.PoolRadius(p.stacks)
        s.pools[#s.pools+1]={x=p.x,y=p.y,r=smallPool,full=r,own=own,start=s.time}
        if own then
            s.playerDrops=s.playerDrops+1
            if s.team then EL.WorldcoreCoop.Drop(s,p.x,p.y,r,s.playerDrops) end
            local bad=magnitude(p.x,p.y)<(s.phase==1 and .59 or s.radius*.53)
            if p.inside and s.domain then
                local a=s.domain
                if within(p,a,a.r-.15) then summarize(s,"pool","innerDrop") end
            elseif bad then summarize(s,"pool","drop") end
        end
        p.stacks,p.nextDot,p.dropGoal=0,nil,nil
    elseif s.time+1e-8>=p.nextDot then
        p.nextDot=p.nextDot+1
        if own then hit(s,madnessTick*p.stacks)
        else raidHit(s,madnessTick*p.stacks/#s.raid,"orb") end
    end
end
local function beginSlam(s)
    local a=s.domain
    local final=s.phase==2
    local side=rand(s,2)==1 and -1 or 1
    local count=final and s.assaultCount or a.hits
    local t=final and (count==0 and 1 or math.floor((count-1)/2)%2==0 and 2 or 1) or a.group
    local x=side*(final and s.radius*.36 or a.r*.48)
    s.slam={start=s.time,ends=s.time+(final and 6 or 2.8),side=side,x=x,y=final and .12 or a.y,
        r=final and .105 or .12,tank=t,final=final}
end
-- The tank point is offset. The cleave bisects the floor, otherwise standing
-- at x=0 avoids both halves without ever doing the short side change.
function F.SlamSplit(q) return 0 end
function F.InSlam(q,p) return (p.x-F.SlamSplit(q))*q.side>=0 end
local function resolveSlam(s)
    local q,p=s.slam,s.player
    local wrongSide=F.InSlam(q,p)
    local inDomain=q.final or p.inside
    local soaker=tank(s,q.tank)
    local playerSoak=inDomain and within(p,q,q.r)
    local tankSoak=within(soaker,q,q.r)
    local key=q.final and "assault" or "crush"
    if not (tankSoak or playerSoak) then
        local anySoak=false
        for _,n in ipairs(s.raid) do
            if (q.final or n.inside) and within(n,q,q.r) then anySoak=true;break end
        end
        if not anySoak then
            raidHit(s,22,key)
            if inDomain then hit(s,15,key,"unchecked");p.stunUntil=s.time+1 end
        end
    end
    if wrongSide and inDomain then
        local damage=q.final and 34 or 26
        if q.final then p.stunUntil=s.time+1 end
        if q.final and (p.assaultUntil or 0)>s.time then damage=damage*3 end
        hit(s,damage,key)
        p.z=max(p.z or 0,1.6)
    end
    if q.final then
        if playerSoak then p.assaultUntil=s.time+15 end
        s.assaultCount=s.assaultCount+1;s.nextAssault=q.start+7
        if tankSoak then
            soaker.tankStacks=(soaker.tankUntil or 0)>s.time and (soaker.tankStacks or 0)+1 or 1
            soaker.tankUntil=s.time+15
        end
    else
        local a=s.domain
        a.hits=a.hits+1
        if a.portals then crushOrb(s,a,q.side) end
    end
    q.start,q.ends=s.time,s.time+.83
    s.impact=q;s.slam=nil
end
local function finalBoss(s)
    local b,t=s.boss,s.shift
    if not t then return end
    local age=s.time-s.phaseAt
    if age<.38 then
        local k=1-age/.38
        b.x,b.y,b.moving=t.x*k,t.y*k,true
    elseif age<.95 then
        b.x,b.y,b.moving,b.hidden=0,0,false,true
    else
        b.x,b.y,b.moving,b.hidden=0,.48,false,nil
        if s.time>=t.untilAt then s.shift=nil end
    end
end
local function endOfOblivion(s)
    s.phase,s.phaseAt,s.bossHP=2,s.time,30
    s.radius=.68
    s.shift={x=s.boss.x,y=s.boss.y,untilAt=s.time+1.25}
    s.domain,s.slam,s.impact,s.echoWave,s.pairSoaks=nil,nil,nil,nil,0
    s.orbs={}
    s.nextAssault,s.nextOrbs=s.time+2.5,s.time+3.8
    local function release(p)
        p.inside,p.wallReady,p.wrathUntil,p.nextWrathTick,p.tempered=nil,nil,nil,nil,0
        -- The room shrinks under you; that is not walking into Void Bound.
        local len=magnitude(p.x,p.y)
        if len>s.radius then
            local r=s.radius-.065
            p.x,p.y=p.x/len*r,p.y/len*r
        end
    end
    release(s.player)
    for _,p in ipairs(s.raid) do release(p) end
end
local function damageBoss(s,amount)
    if s.phase==1 and s.bossHP-amount<=30 then endOfOblivion(s)
    else s.bossHP=max(0,s.bossHP-amount) end
end
F.ApplyCoopBossDamage=damageBoss
function F.New(seed,checkpoint)
    seed=max(1,min(2147483646,math.floor(tonumber(seed) or 1)))
    local s={seed=seed,rng=seed,time=0,phase=1,phaseAt=0,health=100,raidHP=100,bossHP=100,radius=.96,
        raid={},boss={x=0,y=.02,yaw=-pi/2,z=0},player=person(0,-.67,"ranged",seed%2+1),
        pairSoaks=0,domainCount=0,nextDomain=12,nextEcho=85,echoCount=0,echoSurvivors=0,echoClears=0,
        nextOrbs=18,orbWave=0,orbCount=0,orbs={},pools={},assaultCount=0,playerSoaks=0,playerDrops=0,leaks=0,
        nextPulse=2,playerShots=0,nextShot=0,invulnerable=0,defending=0,defensiveReady=0,mistakes=0,recoveries=0}
    for i=1,10 do
        local x,y=polar(pi/2+(i-1)*pi/5,i<=2 and .16 or .35)
        s.raid[i]=person(x,y,i<=2 and "tank" or i<=4 and "healer" or "ranged",(i-1)%2+1)
    end
    s.echoOffset,s.orbOffset=rand(s,2),rand(s,3)
    s.orbPressure=checkpoint=="pull8" or checkpoint=="final8"
    if checkpoint=="domain" then
        s.time=6;s.nextPulse=8;s.bossHP=99.33
    elseif checkpoint=="echo" then
        s.time=76;s.nextDomain=112;s.nextOrbs=105;s.domainCount=2;s.nextPulse=78;s.bossHP=76
        s.player.tempered=140;s.pairSoaks=1
        for _,a in ipairs(s.raid) do a.tempered=140 end
    elseif checkpoint=="final" or checkpoint=="final8" then
        s.time=245;s.nextPulse=246;s.domainCount=5;s.echoCount=2;s.bossHP=30
        s.player.y=-.36
        endOfOblivion(s)
    end
    return setmetatable({state=s,avatar=EL.Simulation.NewAvatar(),acc=0},F)
end
function F:Defensive()
    local s=self.state
    if not s.result and s.time>=s.defensiveReady and (s.player.stunUntil or 0)<=s.time then
        s.defending,s.defensiveReady=s.time+6,s.time+45
        return true
    end
end
function F.MeleeTarget(s)
    if s.result or s.boss.hidden or (s.player.stunUntil or 0)>s.time then return end
    if s.domain and s.domain.active and not s.player.inside then return end
    return s.boss,.32
end
function F:Damage()
    local s=self.state
    if s.time<s.nextShot or (s.player.stunUntil or 0)>s.time then return false end
    if s.melee then
        if not EL.InMelee(s,F.MeleeTarget(s)) then return false end
    elseif s.result or s.boss.hidden or not within(s.player,s.boss,1.44) then return false end
    local scale=(s.player.boundUntil or 0)>s.time and .5 or 1
    -- The outside team loses contact during Domain, then chases the moving boss.
    local power=s.phase==1 and (s.melee and .144 or .104) or (s.melee and .185 or .167)
    -- Crossing 30% releases the raid immediately. Split the shot first.
    local amount=power*scale
    if s.team then amount=amount/s.team.count end
    damageBoss(s,amount)
    s.nextShot=s.time+.48;s.playerShots=s.playerShots+1;s.shotAt=s.time
    if s.team then return true,nil,amount end
    return true
end
-- Reserve a nearby rim slot once per drop or side change. During Assault keep
-- it inside the floor that will still exist when the debuff expires.
local shrinking=.00385
local function dropGoal(s,p,a,q)
    local side=q and (q.final or p.inside) and -q.side or 0
    local slot=p.dropGoal
    if slot and slot.expires==p.dropAt and slot.side==side and slot.inner==p.inside
        and slot.phase==s.phase then return slot.x,slot.y end
    local cx,cy,r=0,0,s.radius
    if p.inside then cx,cy,r=a.x,a.y,a.r
    elseif s.phase==2 then r=r-(p.dropAt-s.time)*shrinking end
    local size=F.PoolRadius(p.stacks)
    r=r-size-.017
    local start=math.atan2(p.y-cy,p.x-cx)
    slot={r=size,expires=p.dropAt,side=side,inner=p.inside,phase=s.phase}
    local cost=math.huge
    for j=0,23 do
        local dx,dy=polar(start+math.ceil(j/2)*(j%2==0 and 1 or -1)*pi/12,r)
        local x,y=cx+dx,cy+dy
        local score=d(p.x,p.y,x,y)
        if side~=0 and x*side<.06 then score=score+20 end
        for _,h in ipairs(s.pools) do
            if d(h.x,h.y,x,y)<(size+(h.full or h.r)+.012)^2 then score=score+2 end
        end
        for _,n in ipairs(s.raid) do
            local h=n.dropGoal
            if n~=p and h and d(h.x,h.y,x,y)<(size+h.r+.012)^2 then score=score+2 end
        end
        if score<cost then
            cost=score
            slot.x,slot.y=x,y
        end
        if j==0 and score<1 and side==0 then break end
    end
    p.dropGoal=slot
    return slot.x,slot.y
end
local function npcStep(s)
    local a,q,w=s.domain,s.slam,s.echoWave
    for i,p in ipairs(s.raid) do
        local angle=pi/2+(i-1)*pi/5
        local x,y=polar(angle,i<=2 and .17 or .37)
        if s.phase==2 then x,y=polar(angle,s.radius*.46) end
        local target
        for _,o in ipairs(s.orbs) do
            local reachable=not a or not a.active or (not not p.inside)==within(o,a,a.r)
            if not o.own and o.slot==i and reachable and (not target or d(o.x,o.y,s.boss.x,s.boss.y)<d(target.x,target.y,s.boss.x,s.boss.y)) then target=o end
        end
        if target then
            x,y=target.x,target.y
            local dx,dy=s.boss.x-x,s.boss.y-y
            local len=max(.001,magnitude(dx,dy))
            x,y=x+dx/len*.030,y+dy/len*.030
        end
        if a and not a.active then
            if i==a.group then x,y=a.x,a.y
            elseif p.group==a.group then x,y=a.x+(i-5)*.048,a.y+.21
            elseif within(p,a,a.r+.03) or d(x,y,a.x,a.y)<(a.r+.06)^2 then x,y=a.x+.13,a.y+a.r+.09 end
        elseif a and p.inside then
            if not target then
                local side=i<=6 and -1 or 1
                x,y=side*.16,a.y+.19+(i-5)*.013
            end
        elseif a and (within(p,a,a.r+.025) or d(x,y,a.x,a.y)<(a.r+.04)^2) then
            local ang=math.atan2(p.y-a.y,p.x-a.x)
            x,y=a.x+cos(ang)*(a.r+.045),a.y+sin(ang)*(a.r+.045)
        end
        if not target and p.stacks>0 and p.dropAt-s.time<2.7 and (not a or a.active) then
            x,y=dropGoal(s,p,a,q)
        end
        if q then
            if i==q.tank then x,y=q.x,q.y
            elseif (p.inside or q.final) and (q.ends-s.time<.95 or not target) and x*q.side>=0 then
                x=-q.side*max(.08,math.abs(x))
            end
        end
        if w and not w.fired then
            for j,e in ipairs(w.echoes) do if e.target==p then x,y=echoAim(w,j) end end
        end
        local len=magnitude(x,y); local r=s.radius-.035
        if len>r then x,y=x/len*r,y/len*r end
        approach(p,x,y,i<=2 and .36 or .32)
        if a and a.active and (not not p.inside)~=within(p,a,a.r) then
            local dx,dy=p.x-a.x,p.y-a.y
            local length=max(.001,magnitude(dx,dy))
            local r=a.r+(p.inside and -.035 or .035)
            p.x,p.y=a.x+dx/length*r,a.y+dy/length*r
        end
    end
end
local function step(self,controls)
    local s=self.state
    local p=s.player
    s.time=s.time+dt
    local t=s.time
    local wasFinal=s.phase==2
    if not wasFinal then damageBoss(s,dt*.112) end
    local a=s.domain
    local slow=(p.boundUntil or 0)>t and .5 or 1
    if (p.horrorUntil or 0)>t then slow=slow*.5 end
    local x,y=p.x,p.y
    if (p.stunUntil or 0)>t then
        self.avatar._jumpQueued=false
        self.avatar._planarVX,self.avatar._planarVY=0,0
        controls={}
    end
    EL.Simulation.MoveAvatar(self.avatar,p,controls,dt,F.scale,t,slow*(1+min(.42,p.stacks*.10)),1.02)
    local len=magnitude(p.x,p.y)
    if len>s.radius then
        p.x,p.y=p.x/len*(s.radius-.065),p.y/len*(s.radius-.065)
        if (p.boundUntil or 0)<t then hit(s,14,"edge") end
        p.boundUntil=t+15
    end
    if a and a.active and (p.inside~=nil)~=within(p,a,a.r) then
        p.x,p.y=x,y
        if t>(p.wallReady or 0) then
            local dx,dy=x-a.x,y-a.y
            local length=max(.001,magnitude(dx,dy))
            local r=a.r+(p.inside and -.046 or .046)
            p.x,p.y=a.x+dx/length*r,a.y+dy/length*r
            p.wallReady=t+.7
        end
    end
    if s.phase==1 then
        approach(s.boss,0,a and -.055 or .02,.22)
        if not a and t>=s.nextDomain and not s.echoWave then beginDomain(s) end
        if t>=s.nextEcho and not s.echoWave and not a then startEchoes(s) end
    else
        s.radius=max(.13,.68-(t-s.phaseAt)*shrinking)
        if s.shift then finalBoss(s) end
        if not s.slam and t>=s.nextAssault then beginSlam(s) end
        if s.radius<=.14 then wipe(s,"space") end
    end
    a=s.domain
    if a then
        if not a.active and t>=a.impact then
            a.active=true
            a.nextPulse=t+1
            a.portals={{x=a.x-.35,y=a.y+.22},{x=a.x+.35,y=a.y+.22}}
            if within(p,a,a.r) then
                p.inside=true
                s.pairSoaks=s.pairSoaks+1
                local repeated=p.tempered>t
                hit(s,repeated and 57 or 13,repeated and "domain" or nil,repeated and "repeatDomain" or nil)
                if repeated then
                    -- A recent training revive prevents damage, not the assignment feedback.
                    summarize(s,"domain","repeatDomain")
                elseif p.group~=a.group then summarize(s,"domain","wrongGroup") end
                p.tempered=t+90
            elseif p.group==a.group then summarize(s,"domain","missed") end
            for _,n in ipairs(s.raid) do
                n.inside=n.group==a.group and true or nil
                if n.inside then n.tempered=t+90 end
                local dx,dy=n.x-a.x,n.y-a.y
                local radius=magnitude(dx,dy)
                if (radius<a.r)~=not not n.inside then
                    local r=n.inside and a.r-.045 or a.r+.045
                    n.x,n.y=a.x+dx/max(.001,radius)*r,a.y+dy/max(.001,radius)*r
                end
            end
            raidHit(s,10,"domain")
        end
        if a.active and not s.slam and a.hits<4 and t>=a.impact+1.5+a.hits*4.74 then beginSlam(s) end
        if t>=a.ends then releaseDomain(s)
        elseif a.active and a.nextPulse and t>=a.nextPulse then
            a.nextPulse=a.nextPulse+1
            if p.inside then hit(s,1.5) end
        end
    end
    if t>=s.nextOrbs and (s.phase==2 or not s.echoWave and s.nextEcho-t>9) then orbs(s) end
    npcStep(s)
    if s.slam and t>=s.slam.ends then resolveSlam(s) end
    orbStep(s);refreshEchoes(s)
    dot(s,p,true)
    local healingLost=0
    for _,n in ipairs(s.raid) do
        dot(s,n,false)
        healingLost=healingLost+min(.8,.10*n.stacks)
    end
    local touching=false
    for _,o in ipairs(s.pools) do
        if o.full and o.r<o.full then o.r=smallPool+(o.full-smallPool)*min(1,(t-o.start)/poolGrace) end
        if not touching and within(p,o,o.r) and t-o.start>poolGrace then
            if (p.horrorUntil or 0)<t then
                p.horrorUntil=t+1.1
                local first=o~=p.activePool
                hit(s,9,first and "pool" or nil,"walk")
            end
            p.activePool=o
            touching=true
        end
    end
    if not touching then p.activePool=nil end
    if p.nextWrathTick and t>=p.nextWrathTick then
        hit(s,12)
        p.nextWrathTick=p.nextWrathTick+2
        if p.nextWrathTick>p.wrathUntil+1e-8 then p.nextWrathTick,p.wrathUntil=nil,nil end
    end
    if t>=s.nextPulse then
        s.nextPulse=s.nextPulse+2
        hit(s,s.phase==2 and 7 or 4)
        raidHit(s,s.phase==2 and 7.5 or 4.2,"raid")
    end
    s.health=min(100,s.health+dt*(p.inside and 5.3 or 5.0)*max(.2,1-.10*p.stacks))
    s.raidHP=min(100,s.raidHP+dt*(s.phase==2 and 4.05 or 3.8)*(1-healingLost/#s.raid))
    if wasFinal and not s.boss.hidden then damageBoss(s,dt*.180) end
    if s.bossHP<=0 and not s.result then s.result="won" end
end
function F:Advance(elapsed,controls)
    if self.state.result then return end
    controls=controls or {}
    if controls.jump then self.avatar._jumpQueued=true end
    self.acc=self.acc+min(.25,elapsed)
    while self.acc>=dt-1e-8 and not self.state.result do
        local old=self.state.lastMistake
        self.acc=max(0,self.acc-dt);step(self,controls)
        if self.learningStops and old~=self.state.lastMistake then self.acc=0;break end
    end
end
