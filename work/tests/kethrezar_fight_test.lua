io.stdout:setvbuf("no")
local EL={}
assert(loadfile("EncounterLab/WorldcoreMelee.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/Simulation.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/KethrezarFight.lua"))("EncounterLab",EL)
local F=EL.KethrezarFight
local sqrt,cos,sin,pi,abs=math.sqrt,math.cos,math.sin,math.pi,math.abs
local function mag(x,y) return sqrt(x*x+y*y) end
local function untilTime(f,t,c)
    while f.state.time<t-.00001 and not f.state.result do f:Advance(.05,c) end
end
local function echoFor(s)
    for i,e in ipairs(s.echoWave and s.echoWave.echoes or {}) do if e.own then return i,e end end
end
local function edgeGoal(s,side)
    local p=s.player
    local cache=s._testGoal
    if cache and cache.side==side and s.time-cache.at<.55 and cache.count==#s.pools then return cache.x,cache.y end
    local aim=math.atan2(p.y,p.x)
    local best,bx,by=math.huge
    for j=0,47 do
        local rad=s.radius-.065
        local a=aim+j*pi/24
        local x,y=cos(a)*rad,sin(a)*rad
        local score=mag(x-p.x,y-p.y)
        if side and side*x<.085 then score=score+4 end
        local dm=s.domain
        if dm and dm.active and not p.inside and mag(x-dm.x,y-dm.y)<dm.r+.035 then score=score+4 end
        for _,q in ipairs(s.pools) do
            if mag(x-q.x,y-q.y)<q.r+.045 then score=score+1.4 end
            if F.segmentDist(q.x,q.y,p,{x=x,y=y})<(q.r+.009)^2 then score=score+.18 end
        end
        if score<best then best,bx,by=score,x,y end
    end
    s._testGoal={x=bx,y=by,side=side,at=s.time,count=#s.pools};return bx,by
end
local function tactic(s,mode)
    local p,a,q,w=s.player,s.domain,s.slam,s.echoWave
    if mode=="idle" then return {} end
    local x,y
    if a and not a.active then
        if p.group==a.group then return {yaw=math.atan2(a.y+.17-p.y,a.x+.12-p.x),forward=mag(a.x+.12-p.x,a.y+.17-p.y)>.025 and 1 or 0} end
        local dx,dy=p.x-a.x,p.y-a.y
        local r=mag(dx,dy)
        if r<a.r+.10 then x,y=a.x+dx/math.max(.001,r)*(a.r+.105),a.y+dy/math.max(.001,r)*(a.r+.105) end
    end
    if not x and q and (q.final or p.inside) and (q.ends-s.time<(p.inside and 1.50 or 2.1)) then
        x,y=-q.side*.20,q.final and -.16 or a.y+.16
        if p.stacks>0 and q.final then x,y=edgeGoal(s,-q.side) end
    end
    if not x and w then
        local i=echoFor(s)
        if i and not w.fired and mode~="echo-miss" then x,y=F.EchoAim(w,i)
        else x,y=0,0 end
    end
    if not x and p.stacks>0 and not p.inside then x,y=edgeGoal(s,q and q.final and -q.side or nil) end
    if not x and mode~="orb-miss" then
        for _,o in ipairs(s.orbs) do
            if o.own and (not (a and a.active) or (not not p.inside)==(mag(o.x-a.x,o.y-a.y)<a.r)) then
                local dx,dy=s.boss.x-o.x,s.boss.y-o.y
                local len=mag(dx,dy)
                if len>.07 then
                    local pr=math.min(.21,len-.04)
                    x,y=o.x+dx/len*pr,o.y+dy/len*pr
                    if a and a.active and mag(x-a.x,y-a.y)<a.r+.022 then
                        local len=mag(o.x-a.x,o.y-a.y)
                        x,y=a.x+(o.x-a.x)/len*(a.r+.035),a.y+(o.y-a.y)/len*(a.r+.035)
                    end
                end
                break
            end
        end
    end
    if not x then
        if p.inside then x,y=.10,a.y+.13
        elseif a and a.active then
            local dx,dy=p.x-a.x,p.y-a.y
            local r=mag(dx,dy)
            x,y=a.x+dx/math.max(.001,r)*(a.r+.17),a.y+dy/math.max(.001,r)*(a.r+.17)
        elseif s.phase==2 then x,y=.09,s.melee and s.boss.y-.19 or -.18
        elseif s.melee then x,y=0,-.21
        else x,y=0,-.66 end
    end
    local len=mag(x-p.x,y-p.y)
    return {yaw=math.atan2(y-p.y,x-p.x),forward=len>.015 and math.min(1,len/.023) or 0}
end
local function pull(seed,mode,limit,checkpoint)
    local f=F.New(seed,checkpoint)
    local s=f.state
    if mode=="melee" then s.melee=true end
    local first,got={},{}
    local previous
    while s.time<(limit or ((mode=="no-dps" or mode=="idle") and 920 or 410)) and not s.result do
        local c=tactic(s,mode)
        f:Advance(.10,c)
        if mode~="idle" and mode~="no-dps" and s.time%1.8<1.38 then f:Damage() end
        if s.lastMistake~=previous then
            local m=s.lastMistake
            if m then
                got[m.key]=(got[m.key] or 0)+1
                first[m.key]=first[m.key] or m.time
            end
            previous=m
        end
    end
    return f,got,first
end
local function check(k,b) assert(b,k);print("PASS "..k) end
for _,mode in ipairs({"ranged","melee"}) do
    local whole=pull(7,mode,nil,"pull8").state
    check("Eight-orb full pull goes through Domain and Echoes in "..mode,
        whole.result=="won" and whole.orbPressure and whole.assaultCount>=7 and whole.echoClears==2 and whole.domainCount>=4)
    local f=pull(7,mode,365,"final8")
    local s=f.state
    check("Eight-orb practice ends with a playable "..mode.." kill",
        s.result=="won" and s.orbCount>=32 and s.orbCount==s.orbWave*8 and s.playerSoaks>0 and s.playerDrops>0)
end
local a=F.New(2)
untilTime(a,12.05)
check("first Domain starts at 12 and hits at 17",a.state.domain.group==1 and math.abs(a.state.domain.impact-17)<.04)
untilTime(a,17.1)
check("missed assignment recorded with why",a.state.lastMistake.key=="domain" and a.state.lastMistake.detail=="missed")
untilTime(a,52.1)
check("second cohort starts at 52",a.state.domain.group==2)
local inner=F.New(2)
untilTime(inner,12.05)
local ds=inner.state
local dm=ds.domain
ds.player.x,ds.player.y=dm.x,dm.y
ds.nextPulse,ds.nextOrbs=90,90
untilTime(inner,17.84)
ds.health=70
untilTime(inner,18.05)
check("Domain deals its own one-second pulse inside only",ds.player.inside and ds.health<70)
local outer=F.New(2)
untilTime(outer,12.05)
outer.state.nextPulse,outer.state.nextOrbs=90,90
untilTime(outer,17.84)
outer.state.health=70
untilTime(outer,18.05)
check("Domain aura does not reach the party outside",not outer.state.player.inside and outer.state.health>70)

local b=F.New(3,"echo")
untilTime(b,84.95)
b.state.health,b.state.nextPulse=63,90.34
untilTime(b,85.1)
check("echo checkpoint restores true ranged immunity and four simultaneous Echoes",b.state.player.tempered>b.state.time and #b.state.echoWave.echoes==4)
check("Void-Tempered resists Wrath damage and its periodic effect",b.state.health>=63 and not b.state.player.nextWrathTick)
local wrath=F.New(2,"echo")
untilTime(wrath,84.95)
local wx=wrath.state
wx.player.tempered=0
wx.nextPulse=90.35
untilTime(wrath,85.10)
check("untempered Wrath starts its own two-second periodic damage",wx.player.nextWrathTick and math.abs(wx.player.nextWrathTick-(wx.player.wrathUntil-28))<.001)
untilTime(wrath,wx.player.nextWrathTick-.10)
wx.health=65
untilTime(wrath,wx.player.nextWrathTick+.035)
check("Wrath ticks before the independent Oblivion's Grasp raid pulse",wx.nextPulse==90.35 and wx.health<65)

local e=F.New(2,"final")
for _,side in ipairs({-1,1}) do
 local q={x=.23*side,side=side,final=true}
 check("no permanent safe stripe between successive half-room hits",F.InSlam(q,{x=0}) and F.InSlam(q,{x=side*.002}) and not F.InSlam(q,{x=-side*.002}))
end
untilTime(e,247.6)
check("final checkpoint shrinks from the golden ring and starts a six-second slam",e.state.radius<.68 and e.state.slam.final and e.state.slam.ends-e.state.slam.start==6)
do
 local s=e.state
 local bossY=s.boss.y
 local q=s.slam
 s.player.x,s.player.y=q.side*.10,-.09
 untilTime(e,q.ends+.04)
 local x,y=s.player.x,s.player.y
 check("the final half-room hit stuns even when the tank soaks",s.player.stunUntil and s.player.stunUntil>s.time and not e:Damage())
 check("a stun cannot consume the personal",not e:Defensive() and s.defensiveReady==0)
 e:Advance(.15,{jump=true,forward=1})
 check("Assault stun blocks directional input",s.player.x==x and s.player.y==y)
 untilTime(e,s.player.stunUntil+.1)
 check("attacks resume after the stun",e:Damage())
 untilTime(e,s.phaseAt+30)
 check("final boss stays fixed while floor contracts",s.radius<.60 and s.boss.y==bossY and not s.boss.moving)
end
local p=F.New(19)
p.state.player.x,p.state.player.y=0,-.66
p.state.orbs={{x=0,y=-.66,slot=5,speed=.08,own=true}}
p:Advance(.05)
local prev=p.state.player.dropAt
untilTime(p,.5)
p.state.orbs={{x=0,y=-.66,slot=5,speed=.08,own=true}}
p:Advance(.05)
check("orb stacks refresh expiry",p.state.player.stacks==2 and p.state.player.dropAt>prev+.40)
local preview=F.PoolRadius(p.state.player.stacks)
untilTime(p,5.6)
local pool=p.state.pools[1]
local initial=pool.r
check("new pool warns of its final stacked footprint before filling it",initial<preview and pool.full==preview and F.PoolRadius(0)==0)
untilTime(p,6.1)
check("stacked pool grows on the floor",pool.r>initial and pool.r<preview)
untilTime(p,7)
check("full stacked pool matches preview when damaging",pool.r==preview and p.state.player.activePool==pool)
check("stacked pool persists with a larger material radius",#p.state.pools==1 and p.state.pools[1].r>.05)
local threshold=F.New(2)
untilTime(threshold,18)
local ts=threshold.state
check("threshold fixture has active Domain and pending Crush", ts.domain.active and not ts.slam)
ts.player.x,ts.player.y=.91,0
ts.orbs={{x=0,y=.02,slot=5,speed=.08,own=true}}
local pool={x=-.85,y=0,r=.05,start=1}
ts.pools={pool}
ts.player.tempered=100
ts.bossHP=30.12
local oldMistake=ts.lastMistake
check("a shot above 30% keeps phase one active", threshold:Damage() and ts.bossHP>30 and ts.phase==1 and ts.domain~=nil)
ts.nextShot=0
check("the exact threshold shot changes phase immediately", threshold:Damage() and ts.bossHP==30 and ts.phase==2 and ts.time==ts.phaseAt)
check("the transition clears Domain roles, pending Crush and old orbs but keeps pools", not ts.domain and not ts.slam and #ts.orbs==0 and ts.pools[1]==pool and ts.player.tempered==0)
check("the smaller boundary repositions without Void Bound", mag(ts.player.x,ts.player.y)<ts.radius and not ts.player.boundUntil)
threshold:Advance(.05,{})
check("no old orb leak or boundary mistake after transition", ts.lastMistake==oldMistake and not ts.player.boundUntil)
untilTime(threshold,ts.phaseAt+2.6)
check("hard push still opens with the finale's Assault", ts.slam and ts.slam.final)

local liveCrush=F.New(2)
untilTime(liveCrush,20)
local cs=liveCrush.state
check("30 percent fixture has an in-progress Crush",cs.slam and not cs.slam.final)
cs.boss.x,cs.boss.y=.12,.15
cs.bossHP=30.2
F.ApplyCoopBossDamage(cs,.20)
check("shared hit at 30 cancels a real Crush and opens a visible transition",
    cs.phase==2 and cs.bossHP==30 and not cs.slam and cs.shift and cs.shift.untilAt>cs.time)
check("outside floor is gone on the threshold tick",cs.radius==.68)
local oldPools=#cs.pools
untilTime(liveCrush,cs.phaseAt+.43)
check("boss disappears in the center",cs.boss.hidden and mag(cs.boss.x,cs.boss.y)<.001)
check("shot cannot hit a vanished boss",not liveCrush:Damage())
untilTime(liveCrush,cs.phaseAt+1.28)
check("boss returns on the far side before the first Assault",not cs.boss.hidden and cs.boss.y>.43 and cs.time<cs.nextAssault)
check("30 percent shift keeps existing floor puddles",#cs.pools>=oldPools)

local echoPush=F.New(3,"echo")
untilTime(echoPush,85.1)
local es=echoPush.state
es.echoWave.fire=es.time+.01
es.player.wrathUntil=es.time+30
es.bossHP=30.001
local lastMistake=es.lastMistake
echoPush:Advance(1/60,{})
check("raid DPS pushing 30% cancels Echoes before the beam fires", es.phase==2 and es.bossHP==30 and not es.echoWave and es.lastMistake==lastMistake and not es.player.wrathUntil)

local function domainRound(seed, double)
    local f=F.New(seed,"domain")
    local s=f.state
    for hit=1,2 do
        local at=hit==1 and 17.15 or 57.15
        untilTime(f,at-.40)
        local a=s.domain
        s.player.x,s.player.y=a.x,a.y+((s.player.group==hit or double) and .30 or .64)
        untilTime(f,at)
        check("both inner portals open at the lock",#(s.domain.portals or {})==2)
        local teamIn=0
        for _,n in ipairs(s.raid) do
            if n.inside then teamIn=teamIn+1 end
            assert((not not n.inside)==(n.group==hit),"NPC must follow its assigned team")
        end
        check("both NPC teams follow their circle; five inside",teamIn==5)
        check("player sees exact soaks for the current A/B pair",s.pairSoaks==(double and hit or (s.player.group<=hit and 1 or 0)))
        local reason=s.lastMistake
        untilTime(f,at+1)
        for _,o in ipairs(s.orbs) do assert(not o.domainPortal,"no inner orb before Crush") end
        untilTime(f,at+4.4)
        local struckPortal=a.portals[s.impact.side<0 and 1 or 2]
        local found=false
        for _,o in ipairs(s.orbs) do
            if o.domainPortal and o.portalX==struckPortal.x and o.born==s.impact.start then found=true end
        end
        check("Crush releases an inner orb on the struck side",found and a.hits==1)
        if hit==2 then return s,reason end
    end
end
check("Team A can take only the first Domain",domainRound(2).player.group==1)
check("Team B can take only the second Domain",domainRound(3).player.group==2)
local _,double=domainRound(2,true)
check("an extra soak while Tempered gets its own explanation",double and double.detail=="repeatDomain")

do
    local s=pull(17492,"melee").state
    check("melee can honor both Domain assignments and follow the boss after the shift",
        s.result=="won" and s.domainCount>=4 and s.echoClears>=2 and s.assaultCount>=7 and s.playerSoaks>=3)
end
local fails,clears,total=0,0,0
local earliest,latest=math.huge,0
local counts={}
for i=1,50 do
    local mode=i<=40 and "standard" or i<=44 and "echo-miss" or i<=47 and "orb-miss" or i<=49 and "idle" or "no-dps"
    local f,got=pull(17191+i*301,mode)
    local s=f.state
    local success
    if mode=="standard" then
        success=s.result=="won" and s.phase==2 and s.domainCount>=4 and s.echoCount>=2 and s.echoClears==2 and s.assaultCount>=7 and s.playerSoaks>=3
        if success then clears=clears+1;earliest=math.min(earliest,s.time);latest=math.max(latest,s.time) end
    elseif mode=="echo-miss" then success=(got.echo or 0)>0 and s.echoSurvivors>0
    elseif mode=="orb-miss" then success=(got.leak or 0)>0 and s.leaks>0
    elseif mode=="idle" then success=(got.domain or 0)>0 and (got.wrath or 0)>0 and s.result=="failed"
    elseif mode=="no-dps" then success=s.result=="failed" and s.bossHP>0 and s.phase==2 and s.assaultCount>=10 end
    if not success then fails=fails+1 end
    total=total+1;counts[mode]=(counts[mode] or 0)+1
    print(string.format("%02d %s %s %.1fs HP %.1f%% phase %d domains %d echoes %d solved %d survive %d slams %d orbs %d leaks %d mistakes %d reason %s",
        i,mode,success and "PASS" or "FAIL",s.time,s.bossHP,s.phase,s.domainCount,s.echoCount,s.echoClears,s.echoSurvivors,s.assaultCount,s.playerSoaks,s.leaks,s.mistakes,tostring(s.failKey)))
end
print(("KETHREZAR %d PULLS: %d full-pull KOs (%.1f-%.1fs), %d deliberately failed mechanics/low-DPS scenarios, %d test failures"):format(total,clears,earliest,latest,total-counts.standard,fails))
assert(total==50 and fails==0,"Kethrezar pull gate failed")

