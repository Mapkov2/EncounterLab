local _,EL=...
local F={}; F.__index=F; EL.XalatathFight=F
local min,max,sqrt,sin,cos,pi,abs=math.min,math.max,math.sqrt,math.sin,math.cos,math.pi,math.abs
local dt=1/60
local gateWindup,returnWindow=3,2
local harbingerHandoff=108
F.scale=35
-- Training formation. Keep one open lane due south for the player, with
-- eleven moving allies so every Sun and Star can have a partner.
F.raidSize=12
F.cloakRadius=8/F.scale
F.burnGoal=10.5 -- drill threshold, not a journal number
local function spreadAngle(slot) return -pi/2+slot*2*pi/F.raidSize end
F.names={dissent="Whispers of Dissension",betray="Betrayal",fear="Psychic Torment",
 barrage="Barrage",plummet="Plummet",swarm="Swarm",scar="Scar",promise="False Promises",cone="Entrap",
 blade="Blade of the Black Empire",gate="Horizon's Gates",memory="Dark Recollections",dilate="Spacetime Dilation",
 hammer="Twilight Execution",escape="Break Free",ascend="Ascension",devour="Devour the Worldsoul",
 crescent="Crescent of Light",march="March of the Eclipse",deliver="Deliverance",maw="Maw of Infinity",
 shreds="Shreds of Infinity",fracture="Fracture the Cosmos",cloak="Galaxy's Cloak",nova="Supernova",
 fusion="Fusion Nova",heaven="Heavenfall",arm="Armageddon",weeps="Azeroth Weeps"}
F.memories={"Beguiled","Abandoned","Subjugated","Devoured","Unbridled","Profaned"}
F.names.gateWindup="One With the Worldsoul"
F.names.gateSoon="Horizons approaching"
F.names.release="Recollections defeated"
F.names.sustain="The Harbinger"
F.names.empress="Empress of the Eclipse"
local script={
 dissent={6,51,96},barrage={12,57},plummet={16,62,107},swarm={25,71},promise={32,79},blade={40,86},
 fear={45,91},
}
local final={
 fracture={8,55,98,141,174},cloak={12,59,103,145},heaven={25,70,113,159},devour={32,78,122,166},
 maw={42,88,133,176},arm={52},
}
local function xy(x,y) return {x=x,y=y} end
local center=xy(0,0)
local function point(a,r) return xy(cos(a)*r,sin(a)*r) end
local function around(b,a,r) return xy(b.x+cos(a)*r,b.y+sin(a)*r) end
local function angle(a,b) return math.atan2(a.y-b.y,a.x-b.x) end
local function diff(a,b) return (a-b+pi)%(2*pi)-pi end
local function dist(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
local function inside(a,b,r) return dist(a,b)<r*r end
local function unit(x,y,role) return {x=x,y=y,z=0,yaw=pi/2,role=role} end
local function rand(s,n) s.rng=s.rng*48271%2147483647;return s.rng%n+1 end
local function go(a,b,speed)
 local x,y=b.x-a.x,b.y-a.y
 local l=sqrt(x*x+y*y)
 if l<.002 then a.moving=false;return end
 local k=min(l,speed*dt)/l
 a.x,a.y,a.yaw,a.moving=a.x+k*x,a.y+k*y,math.atan2(y,x),true
end
local function hitline(p,a,b,r)
 local x,y=b.x-a.x,b.y-a.y
 local k=max(0,min(1,((p.x-a.x)*x+(p.y-a.y)*y)/(x*x+y*y)))
 return (p.x-a.x-k*x)^2+(p.y-a.y-k*y)^2<r*r
end
local function record(s,k,detail)
 if not s.lastMistake or s.lastMistake.detail~=detail or s.time-s.lastMistake.time>3.7 then
  s.lastMistake={time=s.time,key=k,name=F.names[k],detail=detail};s.mistakes=s.mistakes+1
 end
end
local function lose(s,k)
 if not s.result then s.result,s.failKey,s.reason="failed",k,F.names[k] end
end
local function hurt(s,n,k,detail)
 if k then record(s,k,detail or k) end
 if s.time>=s.invuln then
  s.health=s.health-n*(s.personal>s.time and .51 or 1)
  if s.health<=0 then s.health,s.invuln,s.recoveries=32,s.time+3,s.recoveries+1 end
 end
end
local function raid(s,n,k)
 s.raidHP=max(0,s.raidHP-n)
 if s.raidHP==0 then lose(s,k) end
end
local function place(s,k,q,fields)
 s.seq=s.seq+1
 local v=unit(q.x,q.y,k)
 v.id,v.key,v.born=s.seq,k,s.time
 for a,b in pairs(fields or {}) do v[a]=b end
 return v
end
local function add(s,k,q,fields)
 local v=place(s,k,q,fields);s.adds[#s.adds+1]=v;return v
end
local function mark(s,k,q,fields)
 local v=place(s,k,q,fields);s.marks[#s.marks+1]=v;return v
end
local function drop(s,m,k,r,l)
 s.zones[#s.zones+1]={key=k,x=m.x,y=m.y,r=r,ends=s.time+l}
end
local function plan(s,map)
 s.events,s.nextEvent={},1
 for k,ats in pairs(map) do for i,t in ipairs(ats) do s.events[#s.events+1]={key=k,at=s.entered+t,i=i} end end
 table.sort(s.events,function(a,b) return a.at==b.at and a.key<b.key or a.at<b.at end)
end
local function enter(s,phase)
 s.phase,s.entered=phase,s.time
 s.adds,s.marks,s.zones,s.orbits,s.pulses={},{},{},{},{}
 s.fear,s.crescent,s.black,s.dissent,s.cast=nil,nil,nil,nil,nil
 s.barrage,s.orbitOwn,s.delivery,s.promise,s.spread=nil,nil,nil,nil,nil
 s.releaseAt=nil
 s.shredUntil,s.shredTick,s.shredDot=0,nil,0
 s.shield,s.silence,s.charge,s.energy,s.worldsoulMight=0,0,0,0,0
 s.nextPulse=s.time+(phase==3 and 2 or 1)
 s.activeTank,s.nextAsteroid=s.raid[1],nil
 s.boss=unit(0,phase==1 and .18 or .09,"boss")
 s.player.subrealm=false
 s.player.goal=nil
 if phase==1 then
  plan(s,script)
  s.nextStrike,s.harvest=s.time+2,0
  s.fearIndex,s.energyStart=1,s.time
 elseif phase==2 then
  plan(s,{})
  s.gates={point(pi*.76,.62),point(-pi*.24,.62)}
  s.gateIndex=rand(s,2);s.gatesOpenAt=s.time+gateWindup;s.gateAt=s.gatesOpenAt+13
  s.cast={key="gateWindup",start=s.time,ends=s.gatesOpenAt}
  s.memoryHP,s.memoryOpen=100,false
  s.dilation,s.nextDilation=0,nil
  s.memoryDeadline=s.time+49
  for i=1,6 do add(s,"memory",point(i*pi/3,.38),{idName=i,hp=100,side=i<=3 and 1 or 2}) end
 elseif phase==3 then
  plan(s,{})
  s.burstDamage,s.breakPulses=0,0
  s.cast={key="hammer",start=s.time,ends=s.time+30}
 elseif phase==4 then
  plan(s,final);s.cast={key="ascend",start=s.time,ends=s.time+4}
  s.devourIndex=1;s.energyStart=s.cast.ends
 end
 s.history[#s.history+1]={phase=phase,at=s.time,hp=s.bossHP}
end
F.FollowPhase=enter
-- Start selected mechanics a few seconds before their first tell. Keep the
-- same event order, cast durations and collision code as a complete pull.
local entries={
 torment={phase=1,offset=script.fear[1]-4},
 orbits={phase=4,offset=final.cloak[1]-3},
 light={phase=4,offset=final.devour[1]-4},
 infinity={phase=4,offset=final.maw[1]-2},
}
local function startAt(s,entry)
 s.entered=-entry.offset
 s.energyStart=s.entered
 if s.phase==4 then
  s.cast=nil
  s.energyStart=s.entered+4
  if entry.offset>final.devour[1] then
   -- Model a successful preceding crescent and spent Deliverance charge.
   s.devourIndex,s.emPower,s.worldsoulMight=2,1,1
   s.energyStart=s.entered+final.devour[1]+7
  end
 end
 for i,e in ipairs(s.events) do
  e.at=e.at-entry.offset
  if e.at<0 then s.nextEvent=i+1 end
 end
end
function F.New(seed,chapter)
 seed=max(1,min(2147483646,math.floor(tonumber(seed) or 1)))
 local entry=entries[chapter]
 local phase=entry and entry.phase or ({gates=2,hammer=3,empress=4})[chapter] or 1
 local s={seed=seed,rng=seed,chapter=chapter or "pull",time=0,seq=0,
  history={},health=100,raidHP=100,bossHP=({100,69,69,44})[phase],
  player=unit(.04,-.37,"ranged"),raid={},personal=0,defensiveReady=0,invuln=0,nextShot=0,
  shots=0,mistakes=0,recoveries=0,clearedFears=0,closedMemories=0,breaks=0,
  cleansed=0,evaporated=0,intercepts=0,clash=0,crest=0,emPower=0,
  pulverized=0,pulverizedStacks=0,pulverizedTicks=0,shredTicks=0,mawTicks=0,npcIntercepts=0,npcShredTicks=0}
 for i=1,F.raidSize-1 do
  local a=i*2*pi/(F.raidSize-1)
  local q=point(a,i<3 and .23 or .55)
  s.raid[i]=unit(q.x,q.y,i<3 and "tank" or i<5 and "healer" or "ranged")
  s.raid[i].home=point(a,i<=2 and .24 or .54)
 end
 enter(s,phase)
 if entry then startAt(s,entry) end
 return setmetatable({state=s,avatar=EL.Simulation.NewAvatar(),acc=0},F)
end
local function roll(s,i)
 return (i+s.seed)%3~=0
end
local function makeOrbit(s,target,tone,base,slot)
 local o={key="cloak",target=target,tone=tone,base=base,slot=slot,start=s.time,untilAt=s.time+16}
 s.orbits[#s.orbits+1]=o
 if target~=s.player then target.orbit=o end
 return o
end
function F.OrbitXY(o,t)
 return around(o.target,o.base+(t-o.start)*1.48,.085)
end
local function cast(s,k,t)
 s.cast={key=k,start=s.time,ends=s.time+t};return s.cast
end
local function schedule(s,e)
 local t,p,b,k,i=s.time,s.player,s.boss,e.key,e.i
 local a=rand(s,16)*pi/8
 if k=="dissent" then
  s.dissent={ends=t+8,marked=roll(s,i),rival=s.raid[5],start=t}
 elseif k=="barrage" then
  s.barrage={start=t,ends=t+6,next=t+1}
 elseif k=="plummet" then
  local t1=roll(s,i+1) and p or s.raid[5]
  mark(s,k,t1,{r=.13,ends=t+5,target=t1,group=1})
  mark(s,k,s.raid[8],{r=.13,ends=t+5,target=s.raid[8],group=2})
 elseif k=="swarm" or k=="fracture" then
  for j=-1,1 do
   local c=point(a+pi/2,j*.36)
   local m=mark(s,k,c,{r=k=="swarm" and .075 or .060,ends=t+(k=="swarm" and 3.2 or 2.85)})
   m.a,m.b=around(c,a+pi,1),around(c,a,1)
  end
 elseif k=="promise" then
  cast(s,k,16)
  s.promise={ends=t+16,next=t+2,pulses=0}
  for j=1,3 do
   local d=a+j*2*pi/3
   local q=point(d,.63)
   local m=mark(s,"cone",q,{dir=d+pi+.11,r=1.38,width=.40,ends=t+5+3*(j-1),real=j~=i%3+1})
   m.tell=point(d,.75)
  end
 elseif k=="blade" or k=="heaven" or k=="arm" then
  local q=s.activeTank
  mark(s,k,q,{target=q,r=k=="heaven" and .36 or 0,ends=t+(k=="heaven" and 5 or 3.1)})
 elseif k=="fear" then
  s.energy,s.fearIndex=100,i+1
  local dir=angle(p,b)+pi*.58
  local q=around(p,dir,.27)
  if dist(q,center)>.80^2 then q=point(dir,.38) end
  s.fear=add(s,"nightmare",q,{hp=58,max=58,ends=t+20})
  cast(s,k,20);hurt(s,14)
 elseif k=="cloak" then
  s.spread={ends=t+3.4,spot=point(spreadAngle(F.raidSize),.68)}
  local sun=roll(s,i)
  for j=1,F.raidSize do
   local q=s.raid[j] or p
   local pair=math.ceil(j/2)
   local m=mark(s,k,q,{target=q,r=F.cloakRadius,ends=s.spread.ends,slot=j})
   m.tone=((pair%2==0)==sun) and "sun" or "star"
   m.spot=point(spreadAngle(j),.68)
   m.meeting=point(spreadAngle(2*pair-.5),.59)
   -- Align orbital phases within each pair so meeting is a viable solve.
   m.base=pair*.86
  end
 elseif k=="devour" then
  local q=cast(s,k,7)
  s.crescent={start=t,ends=q.ends,dir=a,spot=point(a,.79),r=.24}
  s.energy=100
 elseif k=="maw" then
  local q=cast(s,k,20)
  s.black={x=b.x,y=b.y,r=.24,start=t,ends=q.ends,spawn=t+1,n=0,nextTick=t+1}
 end
end
-- The assignment is a practice strategy. The runner must physically meet
-- the fragment before it enters the expanding horizon.
local function catchShard(s,a)
 local v=a.runner
 if v and inside(a,v,.083) and not inside(v,a.aim,a.aim.r) then return v end
 if not v then return end
 -- A nearby unassigned ally can step in. Never abandon another
 -- fragment or a live pairing and never credit a body inside the Maw.
 for i=3,#s.raid do
  local other=s.raid[i]
  if other~=v and not other.catchAt and not (other.orbit and not other.orbit.done)
   and inside(a,other,.083) and not inside(other,a.aim,a.aim.r) then return other end
 end
end
local function delegateShard(s,shard,a)
 local q=shard.aim
 local point=around(q,a,max(.49,q.r+.12))
 local best
 for i=3,#s.raid do
  local v=s.raid[i]
  if not v.catchAt and not (v.orbit and not v.orbit.done) then
   local score=dist(v,point)+.08*(v.shredStacks or 0)
   if not best or score<best then best=score;shard.runner=v end
  end
 end
 if shard.runner then shard.runner.catchAt=point end
end
-- Return from the crescent along the near side of the horizon. A failed
-- interception can enlarge it while a runner is already on the way.
local function skirtMaw(a,goal,b)
 if dist(a,goal)<.002^2 or not hitline(b,a,goal,b.r+.02) then return goal end
 local heading=angle(a,b)
 local delta=diff(angle(goal,b),heading)
 local step=heading+max(-.38,min(.38,delta))
 local r=b.r+.07
 local turn=a.mawTurn or {}
 turn.x,turn.y=b.x+r*cos(step),b.y+r*sin(step)
 a.mawTurn=turn
 return turn
end
local function moveRaid(s)
 local t=s.time
 for i,a in ipairs(s.raid) do
  local q=a.home
  if s.dissent and s.dissent.rival==a then q=point(pi*.64,.72) end
  if s.phase==2 then
   local side=(i%2==1 and i<#s.raid) and s.gateIndex or 3-s.gateIndex
   a.gateIndex=side
   local gate=s.gates[side]
   if not s.player.subrealm or side~=s.gateIndex then
    q=around(gate,i*pi*.62,.070+i%3*.037)
   else q=point(i*pi/6,.39+i%3*.07) end
  end
  if s.black then
   if a.mawAt~=s.black.start then
    a.mawAt=s.black.start
    a.station=around(s.black,i*2*pi/#s.raid,.65)
   end
   q=a.catchAt or a.station
  end
  if s.crescent then q=around(s.crescent.spot,i*2*pi/#s.raid,.078) end
  for _,m in ipairs(s.marks) do
   if m.target==a and m.key=="plummet" then q=point(m.group==1 and pi*.68 or -pi*.16,.66) end
   if m.target==a and m.key=="cloak" then q=m.spot end
  end
  if a.orbit and not a.orbit.done then
   local o=a.orbit
   q=(s.time<o.start+1.2 and o.spot or o.meeting) or q
  end
  if s.black then q=skirtMaw(a,q,s.black) end
  go(a,q,.31)
 end
end
function F.Defensive(self)
 local s=self.state
 if not s.result and s.defensiveReady<=s.time then
  s.personal,s.defensiveReady=s.time+6,s.time+43;return true
 end
end
function F.FaceNightmare(s)
 if not s.fear then return false end
 local delta=diff(angle(s.fear,s.player),s.player.yaw)
 return abs(delta)<=.74,delta
end
local function endFear(s)
 s.fear.deadAt=s.time;s.fear=nil;s.cast=nil
 s.energy,s.energyStart=0,s.time
end
-- The larger Empress can still be struck from outside a fresh 8.4 yd
-- Maw. Missed fragments widen it and can close that safe window.
local addReach,bossReach,empressReach=6/F.scale,8/F.scale,12/F.scale
-- Coach and world label use the same facing and reach rules as Damage.
function F.NightmareAim(s)
 local facing,turn=F.FaceNightmare(s)
 if not facing then return false,turn end
 if s.melee and not EL.InMelee(s,s.fear,addReach) then return false,turn,true end
 return true,turn
end
function F.MeleeTarget(s)
 if s.result or s.bossHP<=0 then return end
 if s.fear then return s.fear,addReach end
 if s.phase==4 then
  if s.black and (s.black.r>=empressReach or inside(s.player,s.black,s.black.r)) then return end
  return s.boss,empressReach
 end
 if s.phase~=2 then
  if s.phase~=1 or s.bossHP>74 then return s.boss,bossReach end
  return
 end
 if not s.player.subrealm or s.releaseAt or s.memoryHP<=0 then return end
 -- Target only a visible memory. All six share one health pool.
 local closest,best
 for _,a in ipairs(s.adds) do
  if a.key=="memory" and a.side==s.gateIndex and not a.deadAt then
   local r=dist(s.player,a)
   if not best or r<best then closest,best=a,r end
  end
 end
 return closest,addReach
end
function F.TeamHit(s,key,amount)
 if key~=1 or s.phase~=2 or s.releaseAt then return end
 if s.player.subrealm then s.memoryHP=max(0,s.memoryHP-amount) end
 return true
end
function F.ApplyBossHit(s,amount)
 local absorbed=min(amount,s.shield)
 s.shield=s.shield-absorbed
 s.bossHP=max(s.phase==1 and 74 or 0,s.bossHP-(amount-absorbed))
end
function F:Damage()
 local s=self.state
 if s.result or s.nextShot>s.time or s.silence>s.time then return false end
 if s.phase==2 and (not s.player.subrealm or s.releaseAt or s.memoryHP<=0) then return false end
 if s.fear and not F.FaceNightmare(s) then return false end
 local target,reach
 if s.melee then
  target,reach=F.MeleeTarget(s)
  if not EL.InMelee(s,target,reach) then return false end
 end
 local haste=s.player.subrealm and (1+.10*s.dilation) or 1
 s.nextShot=s.time+.48/haste;s.shots=s.shots+1;s.shotAt=s.time
 if s.fear then
  local f=s.fear
  f.hp=max(0,f.hp-12);s.shotTarget=f
  if f.hp==0 then
   endFear(s);s.clearedFears=s.clearedFears+1
  end
 elseif s.phase==2 then
  if s.team then EL.WorldcoreCoop.Strike(s,1,2.45) end
  s.memoryHP=max(0,s.memoryHP-2.45);s.shotTarget=target or s.adds[s.gateIndex==1 and 2 or 5]
 elseif s.phase==3 then
  s.burstDamage=s.burstDamage+.16;s.bossHP=max(18,s.bossHP-.16);s.shotTarget=s.boss
 else
  -- Only Empress needs a stronger strike for the spread and crescent trips.
  local n=(s.phase==1 and .065 or s.melee and .080 or .072)*(1+s.emPower)
  if s.team then n=n/s.team.count end
  F.ApplyBossHit(s,n);s.shotTarget=s.boss
  if s.team then return true,nil,n end
 end
 return true
end
F.crescentRules={inner=.60,outer=.947,halfArc=.43}
function F.InCrescent(q,p)
 local r,c=dist(p,center),F.crescentRules
 return r>=c.inner^2 and r<=c.outer^2 and abs(diff(angle(p,center),q.dir))<=c.halfArc
end
function F:Deliverance(x,y)
 local s=self.state
 if s.result or s.charge<=0 or type(x)~="number" or type(y)~="number" or x*x+y*y>.96^2 then return false end
 local q=xy(x,y)
 s.charge=s.charge-1;s.delivery={x=x,y=y,start=s.time,ends=s.time+1.1}
 local n=0
 for _,a in ipairs(s.adds) do
  if a.key=="march" and not a.deadAt and inside(a,q,.26) then a.deadAt=s.time;n=n+1 end
 end
 s.evaporated=s.evaporated+n
 if n==0 then record(s,"deliver","empty") end
 return true
end
-- The journal supplies intervals and amplification. Damage is scaled to
-- trainer health. Allow the last tick, even across a phase transition.
local function periodicDamage(s,t)
 if s.phase==4 then
  for _,v in ipairs(s.raid) do
   if v.shredTick and t+1e-8>=v.shredTick then
    s.npcShredTicks=s.npcShredTicks+1
    raid(s,.75*v.shredStacks/F.raidSize,"shred")
    v.shredTick=v.shredTick+.5
    if v.shredTick>v.shredUntil+1e-8 then v.shredTick=nil;v.shredStacks=0 end
   end
  end
 end
 if s.pulverizedTick and t+1e-8>=s.pulverizedTick then
  s.pulverizedTicks=s.pulverizedTicks+1
  hurt(s,4.8*s.pulverizedStacks)
  s.pulverizedTick=s.pulverizedTick+2
 end
 if s.pulverizedTick and t+1e-8>=s.pulverized then s.pulverizedTick=nil;s.pulverizedStacks=0 end
 if s.shredTick and t+1e-8>=s.shredTick then
  s.shredTicks=s.shredTicks+1
  hurt(s,.75*s.shredDot)
  s.shredTick=s.shredTick+.5
 end
 if s.shredTick and t+1e-8>=s.shredUntil then s.shredTick=nil;s.shredDot=0 end
end
-- NPC tank model. The swing/asteroid cadence and healing rate are estimates.
-- Only Heavenfall radiates damage to nearby players.
local function swapTank(s,q)
 s.activeTank=s.raid[q==s.raid[1] and 2 or 1]
end
local function skyHit(q,n)
 q.heavenHits=(q.heavenHits or 0)+1
 q.heavenDamage=(q.heavenDamage or 0)+n
end
local function tankRound(s,t)
 if s.phase==1 then
  for i=1,2 do
   local q=s.raid[i]
   if q.absorb and q.absorb>0 then q.absorb=max(0,q.absorb-48*dt) end
  end
  if t+1e-8>=s.nextStrike then
   s.nextStrike=s.nextStrike+2
   s.harvest=s.harvest+(t<(s.activeTank.woundUntil or 0) and 180 or 60)
  end
 elseif s.nextAsteroid and t+1e-8>=s.nextAsteroid then
  local q=s.activeTank
  s.nextAsteroid=s.nextAsteroid+2
  q.asteroids=(q.asteroids or 0)+1;q.asteroidAt=t
 end
end
local function rounds(s)
 local p,t,b=s.player,s.time,s.boss
 tankRound(s,t)
 periodicDamage(s,t)
 if s.dissent and t>=s.dissent.ends then s.dissent=nil end
 if s.dissent and s.dissent.marked and inside(p,s.dissent.rival,.116) and t>=(s.dissent.next or 0) then
  s.dissent.next=t+1.75;hurt(s,23,"betray","contact")
 end
 if s.barrage then
  if t+1e-8>=s.barrage.next then
   s.barrage.next=s.barrage.next+1;hurt(s,6)
  end
  if t+1e-8>=s.barrage.ends then s.barrage=nil end
 end
 if s.promise then
  if t+1e-8>=s.promise.next then
   s.promise.next=s.promise.next+2;s.promise.pulses=s.promise.pulses+1;hurt(s,5);raid(s,4,"promise")
  end
  if t+1e-8>=s.promise.ends then s.promise=nil end
 end
 if s.fear and t>=s.fear.ends then
  endFear(s)
  hurt(s,140,"fear","nightmare");raid(s,30,"fear")
 end
 for i=#s.marks,1,-1 do
  local m=s.marks[i]
  if m.target then m.x,m.y=m.target.x,m.target.y end
  if m.key=="heaven" and m.channeling and t+1e-8>=m.nextPulse and m.nextPulse<=m.ends+1e-8 then
   m.pulses=m.pulses+1;m.nextPulse=m.channeling+.30*(m.pulses+1)
   skyHit(m.target,m.direct)
   local proximity=max(5,20-sqrt(dist(p,m))*18)
   hurt(s,proximity*.032,inside(p,m,m.r) and "heaven" or nil,"falloff")
   raid(s,.30,"heaven")
  end
  if t+1e-8>=m.ends then
   local k=m.key
   local keep=false
   local here=inside(p,m,m.r)
   if k=="plummet" then
    if here then
     if s.pulverizedStacks>0 then hurt(s,18*6,k,"pulverized") else hurt(s,18) end
     s.pulverizedStacks=s.pulverizedStacks+1
     s.pulverizedTick=s.pulverizedTick or t+2
     s.pulverized=t+16
    end
    if m.target==p and inside(p,s.raid[8],.20) then hurt(s,24,k,"doubleDrop");raid(s,15,k) end
   elseif k=="cone" and m.real and here and abs(diff(angle(p,m),m.dir))<m.width then hurt(s,77,k,"realCone")
   elseif k=="swarm" or k=="fracture" then
    if hitline(p,m.a,m.b,m.r) then hurt(s,k=="swarm" and 50 or 32,k,k) end
    if k=="swarm" then s.zones[#s.zones+1]={key="scar",a=m.a,b=m.b,r=m.r*.86,ends=t+16} end
   elseif k=="heaven" and not m.channeling then
    m.direct=t<(m.target.heavenUntil or 0) and 6 or 1
    skyHit(m.target,3*m.direct);m.target.heavenUntil=t+120
    local n=max(5,20-sqrt(dist(p,m))*18)
    hurt(s,n*.45,here and k or nil,"falloff");raid(s,5,k)
    m.channeling,m.pulses,m.nextPulse,m.ends=t,0,t+.30,t+6
    keep=true
   elseif k=="heaven" then
    swapTank(s,m.target)
   elseif k=="blade" then
    m.target.bladeDamage,m.target.absorb,m.target.woundUntil=500+s.harvest,600,t+25
    s.harvest=0;swapTank(s,m.target)
   elseif k=="arm" then
    if not s.nextAsteroid then s.nextAsteroid=t end
   elseif k=="cloak" then
    if m.target~=p and here then hurt(s,19,k,"spread") end
    local o=makeOrbit(s,m.target,m.tone,m.base,m.slot)
    o.spot,o.meeting=m.spot,m.meeting
    if m.target==p then
     s.spread=nil
     s.orbitOwn={orbit=o,match=s.raid[F.raidSize-1],tone=m.tone,goal=m.meeting}
    end
   end
   if not keep then table.remove(s.marks,i) end
  end
 end
 for i=#s.zones,1,-1 do
  local q=s.zones[i]
  if t>=q.ends then table.remove(s.zones,i)
  elseif (q.a and hitline(p,q.a,q.b,q.r) or not q.a and inside(p,q,q.r)) and t+1e-8>=(q.next or 0) then
   q.next=t+1;hurt(s,12,q.key,q.key)
  end
 end
 if s.crescent and t>=s.crescent.ends then
  local q=s.crescent
  if F.InCrescent(q,p) then s.charge=s.charge+1;s.emPower=s.emPower+1;s.crest=s.crest+1
  else hurt(s,140,"devour","noCrescent");raid(s,30,"devour") end
  for j=1,5 do
   local q2=point(q.dir+pi+(j-3)*.10,.86)
   add(s,"march",q2,{aim=q.spot,ends=t+8})
  end
  s.worldsoulMight=s.worldsoulMight+1
  s.devourIndex=s.devourIndex+1;s.energyStart=t
  s.energy=0;s.crescent=nil
 end
 if s.black then
  local q=s.black
  if t+1e-8>=q.nextTick then
   q.nextTick=q.nextTick+1;s.mawTicks=s.mawTicks+1
   local might=1+.1*s.worldsoulMight
   hurt(s,5*might);raid(s,2.5*might,"maw")
  end
  if t+1e-8>=q.ends then s.black=nil
  else
   if inside(p,q,q.r) and t>=(p.mawAt or 0) then
    p.mawAt=t+1.2;hurt(s,140,"maw","horizon")
    local e=around(q,angle(p,q),q.r+.09);p.x,p.y=e.x,e.y
   end
   if t>=q.spawn then
    q.n=q.n+1;q.spawn=t+2.6
    local why=roll(s,q.n+math.floor(s.entered))
    local a=why and angle(p,q)+(q.n%2==0 and -.39 or .44) or rand(s,12)*pi/6
    local shard=add(s,"shred",around(q,a,.76),{aim=q,own=why})
    if not why then delegateShard(s,shard,a) end
   end
  end
 end
 for _,a in ipairs(s.adds) do
  if not a.deadAt and a.key=="march" then
   go(a,a.aim,.206)
   if inside(a,p,.075) or t>=a.ends then
    if inside(a,p,.075) then hurt(s,44,"march","chargeLane") end
    a.deadAt=t
   end
  elseif not a.deadAt and a.key=="shred" then
   go(a,a.aim,.18)
   if s.black~=a.aim then a.deadAt=t
   elseif inside(a,a.aim,a.aim.r) then
    a.deadAt=t;s.black.r=min(.57,s.black.r+.035);s.shield=s.shield+1.9
   elseif inside(a,p,.083) and not inside(p,a.aim,a.aim.r) then
    a.deadAt=t;s.intercepts=s.intercepts+1;s.shredDot=s.shredDot+1;s.shredUntil=t+5
    s.shredTick=s.shredTick or t+.5
   elseif a.runner then
    local v=catchShard(s,a)
    if v then
     a.deadAt=t;s.npcIntercepts=s.npcIntercepts+1
     v.shredStacks=(v.shredStacks or 0)+1;v.shredUntil=t+5
     v.shredTick=v.shredTick or t+.5
    end
   end
   if a.deadAt and a.runner then a.runner.catchAt=nil end
  end
 end
 for i,o in ipairs(s.orbits) do
  if not o.done then
   if t>=o.untilAt then
    o.done=true
    if o.target==p then hurt(s,59,"nova","expired") end
   elseif t>o.start+1.2 then
    local q=F.OrbitXY(o,t)
    for j=i+1,#s.orbits do
     local z=s.orbits[j]
     if not z.done and inside(q,F.OrbitXY(z,t),.056) then
      o.done,z.done=true,true
      if o.target==p or z.target==p then
       if o.tone~=z.tone then s.clash=s.clash+1;hurt(s,58,"fusion","mixedOrbit")
       else s.cleansed=s.cleansed+1 end
      end
      break
     end
    end
   end
  end
 end
 if s.orbitOwn and s.orbitOwn.orbit.done then s.orbitOwn=nil end
end
function F.Focus(s)
 local t,p=s.time,s.player
 if s.phase==2 then
  if s.releaseAt then return "release",s.releaseAt,false end
  if t<s.gatesOpenAt then return "gateWindup",s.gatesOpenAt,true end
  return p.subrealm and "memory" or "gate",p.subrealm and s.memoryDeadline or s.gateAt,true
 end
 if s.phase==3 then return "hammer",s.entered+30,false end
 if s.fear then return "fear",s.fear.ends,true end
 local first,second,ends,ends2,own,score,score2=nil,nil,t,t,false,-1,-1
 local function offer(key,untilAt,mine,priority)
  if untilAt<=t then return end
  local value=priority-max(0,untilAt-t)*.32
  if key==first then
   if value>score then ends,own,score=untilAt,mine,value end
  elseif value>score then
   second,ends2,score2=first,ends,score
   first,ends,own,score=key,untilAt,mine,value
  elseif value>score2 then
   second,ends2,score2=key,untilAt,value
  end
 end
 if s.crescent then offer("crescent",s.crescent.ends,true,130) end
 if s.charge>0 then
  for _,a in ipairs(s.adds) do if a.key=="march" and not a.deadAt then offer("deliver",a.ends,true,105) end end
 end
 if s.black then
  local nearRim=inside(p,s.black,s.black.r+.085)
  offer("maw",s.black.ends,true,nearRim and 124 or 83)
 end
 if s.orbitOwn then
  local at=s.orbitOwn.orbit.untilAt
  offer("cloak",at,true,(at-t<4) and 113 or 94)
 end
 if s.dissent and s.dissent.marked then offer("dissent",s.dissent.ends,true,95) end
 for _,m in ipairs(s.marks) do
  local k=m.key
  if m.target==p then offer(k,m.ends,true,107)
  elseif k=="cone" and m.real then
   offer(k,m.ends,false,inside(p,m,m.r) and abs(diff(angle(p,m),m.dir))<m.width+.05 and 118 or 70)
  elseif k=="swarm" or k=="fracture" then
   offer(k,m.ends,false,hitline(p,m.a,m.b,m.r+.05) and 120 or 74)
  elseif k=="arm" or k=="blade" then offer(k,m.ends,false,45)
  elseif k=="heaven" or k=="plummet" then
   offer(k,m.ends,false,inside(p,m,m.r+.12) and 97 or 66)
  end
 end
 if s.promise then offer("promise",s.promise.ends,false,40) end
 if s.barrage then offer("barrage",s.barrage.ends,false,63) end
 if s.cast and (s.cast.key=="ascend") then offer("ascend",s.cast.ends,false,110) end
 if first then return first,ends,own,score2>=60 and second or nil,ends2 end
 if s.phase==1 and t-s.entered>=harbingerHandoff-4 then return "gateSoon",t,false end
 return s.phase==4 and (t-s.entered>=110 and "weeps" or "empress") or "sustain",t,false
end
local function step(self,c)
 local s=self.state
 s.time=s.time+dt
 local t,p=s.time,s.player
 EL.Simulation.MoveAvatar(self.avatar,p,c,dt,F.scale,t,s.silence>t and .58 or 1,1.08)
 local r=sqrt(dist(p,center));if r>.946 then p.x,p.y=p.x*.946/r,p.y*.946/r end
 local e=s.events[s.nextEvent]
 while e and t>=e.at do schedule(s,e);s.nextEvent=s.nextEvent+1;e=s.events[s.nextEvent] end
 if s.cast and t>=s.cast.ends and s.phase~=3 then s.cast=nil end
 moveRaid(s);rounds(s)
 local elapsed=t-s.entered
 if s.phase==1 then
  local nextFear=script.fear[s.fearIndex]
  if nextFear and not s.fear then
   s.energy=max(0,min(100,100*(t-s.energyStart)/(s.entered+nextFear-s.energyStart)))
  end
  s.bossHP=max(74,s.bossHP-(s.fear and .123 or .147)*dt)
  -- Don't erase a cast that is still in the air (last Plummet used to vanish).
  if elapsed>=harbingerHandoff and not s.fear and #s.marks==0 then enter(s,2);return end
 elseif s.phase==2 then
  local q=s.gates[s.gateIndex]
  if not p.subrealm and t>=s.gatesOpenAt and inside(p,q,.15) then
   p.subrealm=true;s.memoryOpen=t;s.nextDilation=t+1
  end
  if not p.subrealm and t>=s.gateAt then
   record(s,"gate","missGate");s.gateAt=t+9;raid(s,25,"gate")
  end
  if s.releaseAt then
   if t>=s.releaseAt and not s.coopFollower then enter(s,3);return end
  elseif p.subrealm then
   if t>=s.nextDilation then
    s.dilation=s.dilation+1;s.nextDilation=s.nextDilation+1
    hurt(s,1.8+.28*s.dilation);raid(s,1.2+.22*s.dilation,"dilate")
   end
   s.memoryHP=max(0,s.memoryHP-dt*1.72)
   for _,a in ipairs(s.adds) do if a.key=="memory" then a.hp=s.memoryHP end end
   if s.memoryHP==0 then
    s.closedMemories=s.closedMemories+1;s.releaseAt=t+returnWindow
    for _,a in ipairs(s.adds) do if a.key=="memory" then a.deadAt=t end end
   end
  end
  if not s.releaseAt and t>=s.memoryDeadline then lose(s,"dilate");return end
 elseif s.phase==3 then
  s.bossHP=max(18,s.bossHP-.15*dt)
  s.burstDamage=s.burstDamage+.15*dt
 else
  local nextDevour=final.devour[s.devourIndex]
  if not s.crescent and nextDevour then
   s.energy=max(0,min(100,100*(t-s.energyStart)/(s.entered+nextDevour-s.energyStart)))
  end
  local amount=.101*(1+s.emPower*.28)*dt
  F.ApplyBossHit(s,amount)
  if s.bossHP<=0 and not s.result then s.result="won" end
  if elapsed>=207 then lose(s,"weeps") end
 end
 if s.phase~=2 and t+1e-8>=s.nextPulse then
  s.nextPulse=s.nextPulse+(s.phase==3 and 2 or 1)
  if s.phase==3 then s.breakPulses=s.breakPulses+1 end
  local w=s.phase==4 and max(0,(elapsed-110)/12) or 0
  local might=1+.10*s.worldsoulMight
  hurt(s,(s.phase==3 and 5 or 2.5+.5*w)*might)
  raid(s,(s.phase==3 and 9 or 3+w*.7)*might,s.phase==3 and "escape" or "weeps")
 end
 if s.phase==3 and t+1e-8>=s.cast.ends and not s.coopFollower and not s.result then
  if s.burstDamage<F.burnGoal then lose(s,"escape");return end
  s.breaks=s.breaks+1;s.bossHP=max(18,s.bossHP-s.burstDamage);enter(s,4);return
 end
 s.health=min(100,s.health+6.5*dt);s.raidHP=min(100,s.raidHP+4.9*dt)
end
function F:Advance(elapsed,c)
 if self.state.result then return end
 c=c or {}
 self.acc=self.acc+min(.25,elapsed)
 if c.jump then self.avatar._jumpQueued=true end
 while self.acc>=dt-1e-8 and not self.state.result do
  local before=self.state.lastMistake
  self.acc=max(0,self.acc-dt);step(self,c)
  if self.learningStops and before~=self.state.lastMistake then self.acc=0;break end
 end
end

