local _,EL=...
local F={}; F.__index=F; EL.OracleFight=F
local min,max,sqrt,sin,cos,pi,abs=math.min,math.max,math.sqrt,math.sin,math.cos,math.pi,math.abs
local dt=1/60
F.scale=33
F.beamHalfAngle=.13
F.names={rift="Riftshred",hole="Black Hole",threads="Cosmic Threads",discharge="Dark Discharge",
 phantom="Devour Soul",burst="Phantasmal Burst",shade="Ravenous Shade",calamity="Calamity Foretold",
 rally="Rally the Light",blind="Blinding Light",hammer="Light's Hammer",leap="Ardent Leap",
 atone="Atonement Strike",hymn="Hymn of the Forgotten",waves="Waves of Agony",memory="Spirit Convergence",
 shatteredMind="Shattered Mind",release="Cosmic Release",beam="Desolation Beam",mind="Mind Crush",mist="Void Mist",deadline="Future Materialized",enrage="Whispers of Fate"}
local schedules={
 {rift={6.011,36.019,66.028,96.013},discharge={12.03,41.996,72,102.009},threads={16.020,76.014},
  phantom={27.037,87.031},shade={48.035,108.031},calamity={120.042}},
 {rally={6.54,26.53,46.54},hammer={8.042,28.025,48.011},atone={20.033,40.014,58.013}},
 {hymn={0},memory={4,15,27,39},waves={8,16,24,32,40,47}},
 {release={0},beam={10,57,98,142,171},rift={24.545,59.537,94.537,129.531,164.545},
 mind={27.516,97.547,167.519},phantom={47.545,117.548},shade={66.550,136.562}},
}
local growth=.031
local priority={deadline=9,mind=8,beam=7,phantom=6,blind=6,shade=5,threads=5,hammer=4,waves=4,rift=3}
local function xy(x,y) return {x=x,y=y} end
local function unit(x,y,role)
 return {x=x,y=y,z=0,yaw=pi/2,role=role}
end
local function point(a,r) return xy(cos(a)*r,sin(a)*r) end
local center=xy(0,0)
local function dist(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
local function inside(a,b,r) return dist(a,b)<r*r end
local function ang(a,b) return math.atan2(a.y-b.y,a.x-b.x) end
local function diff(a,b) return (a-b+pi)%(2*pi)-pi end
local function move(a,b,speed)
 local x,y=b.x-a.x,b.y-a.y
 local l=sqrt(x*x+y*y)
 if l<.002 then a.moving=false;return end
 local k=min(l,speed*dt)/l
 a.x,a.y,a.yaw,a.moving=a.x+k*x,a.y+k*y,math.atan2(y,x),true
end
local function rand(s,n) s.rng=s.rng*48271%2147483647;return s.rng%n+1 end
local function record(s,k,detail)
 if not s.lastMistake or s.lastMistake.detail~=detail or s.time-s.lastMistake.time>3.75 then
  s.lastMistake={time=s.time,key=k,name=F.names[k],detail=detail};s.mistakes=s.mistakes+1
 end
end
local function fail(s,k)
 if not s.result then s.result,s.failKey,s.reason="failed",k,F.names[k] end
end
local function hurt(s,n,k,detail)
 if k then record(s,k,detail or k) end
 if s.time>=s.invuln then
  s.health=s.health-n*(s.personal>s.time and .49 or 1)
  if s.health<=0 then s.health,s.invuln,s.recoveries=33,s.time+3,s.recoveries+1 end
 end
end
local function raidHit(s,n,k)
 s.raidHP=max(0,s.raidHP-n)
 if s.raidHP==0 then fail(s,k) end
end
local function spawn(s,k,p,h)
 s.addSeq=s.addSeq+1
 local a=unit(p.x,p.y,k)
 a.id,a.hp,a.max,a.born=s.addSeq,h,h,s.time
 s.adds[#s.adds+1]=a
 return a
end
local function remove(a,t) a.hp=0;a.deadAt=t end
local function enter(s,phase)
 s.phase,s.entered=phase,s.time
 s.events={}
 for k,times in pairs(schedules[phase]) do
  for i,t in ipairs(times) do s.events[#s.events+1]={key=k,at=s.time+t,n=i} end
 end
 table.sort(s.events,function(a,b) return a.at==b.at and a.key<b.key or a.at<b.at end)
 s.index,s.adds,s.rifts,s.zones,s.dangers,s.threads,s.bursts=1,{},{},{},{},{},{}
 s.nextWhisper=s.time+3;s.currentCast=nil;s.beam=nil;s.mind=nil
 s.discharge=nil;s.shift=nil;s.nextVision=nil;s.energy=0;s.devourAbsorb=0;s.devourLink=nil;s.reposition=nil
 s.player.goal=nil;s.silenced=0;s.disorientedUntil=0;s.mistSilence=0;s.nextKick=s.time
 s.boss=unit(0,phase==1 and .78 or .09,"boss")
 if phase==1 then
  s.boss.yaw=-pi/2
  for i=1,2 do s.raid[i].x,s.raid[i].y=(i==1 and .11 or -.11),s.boss.y-.15 end
 end
 s.controlLoss=nil;s.consumed=nil;s.bleed=nil;s.activeHoles=0;s.nextCare=0;s.raidStun=0
 s.bossHP=phase==1 and 100 or phase==4 and (s.oracleHP or 62) or 100
 if phase==2 or phase==3 then s.deadline=s.time+(phase==2 and 66.8 or 59) end
 s.history[#s.history+1]={phase=phase,at=s.time,hp=s.bossHP}
end
F.FollowPhase=enter
function F.New(seed,chapter)
 seed=max(1,min(2147483646,math.floor(tonumber(seed) or 1)))
 local phase=({turalyon=2,arator=3,final=4})[chapter] or 1
 local s={seed=seed,rng=seed,chapter=chapter or "pull",time=0,health=100,raidHP=100,
  player=unit(.02,-.40,"ranged"),raid={},personal=0,defensiveReady=0,invuln=0,
  nextShot=0,silenced=0,history={},addSeq=0,mistakes=0,recoveries=0,shots=0,kicks=0,
  riftsClosed=0,blackHoles=0,memoriesSaved=0,mindSoaks=0,beamSweeps=0,rallyCount=0}
 for i=1,10 do
  local q=point(i*2*pi/10,i<3 and .20 or .53)
  s.raid[i]=unit(q.x,q.y,i<3 and "tank" or i<5 and "healer" or "ranged")
 end
 s.paired=chapter=="pairs" or chapter=="pullPairs"
 enter(s,phase)
 if chapter=="pairs" then
  s.time=schedules[1].phantom[1]-1
  s.nextWhisper,s.bossHP=27,92
  s.player.y=.42
  while s.events[s.index].at<s.time do s.index=s.index+1 end
 end
 return setmetatable({state=s,avatar=EL.Simulation.NewAvatar(),acc=0},F)
end
local function marker(s,k,p,r,wait,target)
 local a={key=k,x=p.x,y=p.y,r=r,start=s.time,ends=s.time+wait,target=target}
 s.dangers[#s.dangers+1]=a
 return a
end
local function assignment(s,n)
 return (s.seed+n+s.phase)%3~=0
end
local function newRifts(s,n)
 local tilt=((s.seed+n*5)%27)/27*2*pi
 for i=1,(s.phase==4 and 5 or 4) do
  local p=point(tilt+i*2*pi/5,i%2==0 and .60 or .48)
  local r={x=p.x,y=p.y,at=s.time,mass=.59,r=.080,n=i,active=s.time+2,
    own=i==1 and assignment(s,n)}
  s.rifts[#s.rifts+1]=r
 end
end
local function invocation(s,k,n)
 local ph=k=="phantom"
 local paired=ph and (s.paired or s.team)
 if ph then s.linkWave=(s.linkWave or 0)+1 end
 local player=paired or assignment(s,n+1)
 local spot=rand(s,4)
 for i=1,(ph and 4 or 3) do
  local a=spawn(s,k,point((i-.7)*2*pi/4+.12*rand(s,4),.79),ph and 1000 or 51)
  a.target=player and i==(ph and spot or ((spot-1)%3+1)) and s.player or s.raid[i+4]
  a.slot=i
  if ph and s.team then
   a.linkSlot=i<=s.team.count and 1+((s.linkWave-1)*4+i-1)%s.team.count or nil
   a.target=a.linkSlot==s.team.slot and s.player or s.raid[i+4]
   a.linkKey=700+10*s.linkWave+i
  end
  a.wave=paired and (i<=2 and 1 or 2) or nil
  a.kickAt=s.time+(paired and (a.wave==1 and 4 or 9) or ph and (4+(i-1)*3.35) or 0)
  a.ends=s.time+(ph and 18.2 or 25)
  if ph then
   a.castStart=s.time
   if a.target==s.player then s.devourLink=a;s.devourAbsorb=a.ends-s.time;a.nextDevour=s.time+1 end
  else a.moving=true end
 end
end
local function event(s,e)
 local t,p,k,n=s.time,s.player,e.key,e.n
 if k=="rift" then newRifts(s,n)
 elseif k=="threads" then
  -- The lines target player positions even when every rift was soaked.
  for i=1,4 do
   local a=ang(i==1 and p or s.raid[i+3],center)
   s.threads[#s.threads+1]={a=point(a+pi,.943),b=point(a,.943),start=t,active=t+3.0,ends=t+5.25}
  end
 elseif k=="discharge" then
  local a=s.raid[1+(n%2)]
  local m=marker(s,k,a,12/F.scale,3,a);m.n=n;s.discharge=m
  a.dischargeUntil=m.ends+5;a.dischargeSide=n%2==0 and 1 or -1
 elseif k=="phantom" or k=="shade" then invocation(s,k,n)
 elseif k=="calamity" then s.shift=t+6.0;s.currentCast={key=k,start=t,ends=s.shift}
 elseif k=="rally" then
  s.rallyCount=s.rallyCount+1
  local a=.95+n*1.83
  for i=1,2 do
   local m=spawn(s,"mage",point(a+(i==1 and -.38 or .38),.68),48)
   m.nextPulse=t+1
   m.castStart=t+2.0;m.ends=t+5.8+.76*(i-1);m.assigned=i==1 and assignment(s,n)
   local w=spawn(s,"warrior",point(a+(i==1 and -.13 or .13),.71),53)
   w.leapAt=t+3.2+i*.68
  end
 elseif k=="hammer" then
  if assignment(s,n) then marker(s,k,p,.13,6,p) end
  marker(s,k,s.raid[8],.13,6,s.raid[8])
 elseif k=="atone" then
  local a=s.raid[n%2+1]
  local m=marker(s,k,s.boss,.46,2,a);m.dir=ang(a,s.boss)
 elseif k=="hymn" then s.currentCast={key=k,start=t,ends=t+4}
 elseif k=="memory" then
  for i=1,3 do
   local a=spawn(s,k,point(n*.83+2*pi*i/3,.89),100)
   a.hp,a.heal=1,0
  end
 elseif k=="waves" then
  local a=rand(s,12)*pi/6
  local far=.943+sqrt(dist(s.boss,center))+1e-8
  for i=1,2 do local m=marker(s,k,s.boss,far,2.4);m.dir=a+i*pi;m.width=pi/4 end
 elseif k=="release" then
  local a=ang(p,s.boss);local v=point(a,.18)
  p.x,p.y=p.x+v.x,p.y+v.y;hurt(s,16)
 elseif k=="beam" then
  s.beam={start=t,active=t+2.25,ends=t+10.5,base=ang(p,s.boss),dir=rand(s,3)==1 and -1 or 1}
  s.beamSweeps=s.beamSweeps+1
 elseif k=="mind" then
  s.mind=marker(s,k,s.raid[1],8/F.scale,6,s.raid[1])
 end
end
local function isCast(a,t)
 return a.hp>0 and a.ends and a.ends>t and a.castStart and a.castStart<=t
end
function F.ActiveCast(s)
 local found
 for _,a in ipairs(s.adds) do
  if isCast(a,s.time) and (a.role=="phantom" and a.target==s.player or
     a.role=="mage" and a.assigned) and (not found or a.ends<found.ends) then found=a end
 end
 if found then
  return {key=found.role=="phantom" and "phantom" or "blind",start=found.castStart,ends=found.ends,add=found}
 end
 return s.currentCast
end
local function conflicting(a,b) return not a.wave or a.wave~=b.wave end
local function safeKick(s,a)
 local ready=a.kickAt
 for _,b in ipairs(s.bursts) do if conflicting(a,b) then ready=max(ready,b.ends) end end
 return min(ready,a.ends-.35)
end
local function snap(s,a,npc)
 local t=s.time
 for _,o in ipairs(s.bursts) do
  if o.ends>t and not npc and conflicting(a,o) then record(s,"burst","stacked");break end
 end
 s.bursts[#s.bursts+1]={ends=t+3,next=t+1,ticks=3,wave=a.wave}
 if a.target==s.player then s.devourAbsorb=0;s.devourLink=nil end
 remove(a,t)
end
local function abilitiesBlocked(s)
 return s.silenced>s.time or (s.disorientedUntil or 0)>s.time or (s.mistSilence or 0)>s.time
end
function F.TeamHit(s,key,amount,slot)
 for _,a in ipairs(s.adds) do
  if a.hp>0 then
   if a.linkKey==key and a.linkSlot==slot and amount==1 then
    snap(s,a,true)
    return true
   elseif a.id==key and (a.role=="mage" or a.role=="warrior" or a.role=="shade") and amount%12==0 then
    a.hp=max(0,a.hp-amount)
    if a.hp==0 then remove(a,s.time) end
    return true
   end
  end
 end
end
function F:Kick()
 local s=self.state
 if s.result or s.nextKick>s.time or abilitiesBlocked(s) then return false,"unavailable" end
 local q=F.ActiveCast(s)
 if not q or not q.add or not inside(s.player,q.add,1.35) then return false,"noCast" end
 local a=q.add
 s.kicks=s.kicks+1;s.nextKick=s.time+14
 if a.role=="phantom" then
  if s.team then EL.WorldcoreCoop.Strike(s,a.linkKey,1) end
  snap(s,a,false)
 else a.castStart,a.ends=nil,nil;a.kicked=true end
 return true
end
function F:Defensive()
 local s=self.state
 if not s.result and (s.disorientedUntil or 0)<=s.time and s.defensiveReady<=s.time then
  s.personal,s.defensiveReady=s.time+6,s.time+45;return true
 end
end
local addReach,bossReach=6/F.scale,8/F.scale
local function attackTarget(s,melee)
 if s.result or s.nextVision or s.bossHP<=0 then return end
 local nearest,best
 for _,a in ipairs(s.adds) do
  if a.hp>0 and (a.role=="mage" or a.role=="shade" or a.role=="warrior") then
   local d=dist(s.player,a)
   if melee and d<=addReach^2 or not melee and d<.24^2 then
    if melee and a.role=="mage" and a.assigned and isCast(a,s.time) then return a,addReach end
    if not best or d<best then nearest,best=a,d end
   end
  end
 end
 if nearest then return nearest,addReach end
 return s.boss,bossReach
end
function F.MeleeTarget(s) return attackTarget(s,true) end
function F:Damage()
 local s=self.state
 if s.nextShot>s.time or abilitiesBlocked(s) then return false end
 local nearest,reach=attackTarget(s,s.melee)
 if not nearest or s.melee and not EL.InMelee(s,nearest,reach) then return false end
 s.nextShot=s.time+.47;s.shots=s.shots+1;s.shotAt=s.time
 if nearest~=s.boss then
  if s.team then EL.WorldcoreCoop.Strike(s,nearest.id,12) end
  nearest.hp=max(0,nearest.hp-12)
  if nearest.hp==0 then nearest.deadAt=s.time end
 else
  -- Offset the trip to rifts, hammer drops and Mind Crush, not missed hits.
  local power=s.phase==1 and .07 or s.phase==4 and .12 or .31
  s.bossHP=max(0,s.bossHP-(s.melee and 1.20*power or power))
 end
 s.shotTarget=nearest
 return true
end
local function lineHit(p,a,b,r)
 local x,y=b.x-a.x,b.y-a.y
 local k=max(0,min(1,((p.x-a.x)*x+(p.y-a.y)*y)/(x*x+y*y)))
 return (p.x-a.x-k*x)^2+(p.y-a.y-k*y)^2<r*r
end
function F.BeamAngle(b,t)
 return b.base+b.dir*max(0,t-b.active)/(b.ends-b.active)*2*pi*1.08
end
local function raidMove(s)
 local t=s.time
 for i,a in ipairs(s.raid) do
  local radius=i<3 and .22 or s.phase==3 and a.role=="healer" and .25 or .51
  local aim=point((i/10)*2*pi,radius)
  if s.phase>=2 then aim=xy(aim.x+s.boss.x,aim.y+s.boss.y)
  elseif i<=2 then aim=xy(i==1 and .11 or -.11,s.boss.y-.15) end
  if s.phase==4 and s.beam and t<s.beam.ends then
   aim=point(F.BeamAngle(s.beam,t)+s.beam.dir*(.70+i*.09),i<=2 and .24 or .45+i*.019)
   aim.x,aim.y=aim.x+s.boss.x,aim.y+s.boss.y
  end
  local duty
  for _,r in ipairs(s.rifts) do
   if not r.own and not r.hole and r.mass>0 and r.n+3==i then
    local danger=s.beam and t>=s.beam.active-.4 and
     abs(diff(ang(r,s.boss),F.BeamAngle(s.beam,t+.45)))<.38
    if not danger then duty=r;aim=r end
   end
  end
  for _,l in ipairs(s.threads) do
   if t<l.ends and t>=l.active-.9 and lineHit(aim,l.a,l.b,.081) then
    local d=ang(l.b,l.a)+pi/2;aim=xy(aim.x+.13*cos(d),aim.y+.13*sin(d))
   end
  end
  if s.mind and i>=2 then
   local q=point(i*pi/5,.08);aim=xy(s.mind.x+q.x,s.mind.y+q.y)
  end
  if s.phase==1 and t<(a.dischargeUntil or 0) then aim=xy(.64*a.dischargeSide,.46) end
  for _,m in ipairs(s.dangers) do
   if m.key=="hammer" and m.target==a then aim=point(pi*.14+m.start*.045,.80) end
   if m.key=="waves" then
    local turn=diff(ang(aim,m),m.dir)
    if abs(turn)<m.width+.12 then
     local q=point(m.dir+(turn<0 and -1 or 1)*(m.width+.12),radius)
     aim=xy(m.x+q.x,m.y+q.y)
    end
   end
  end
  for _,a2 in ipairs(s.adds) do
   if a2.hp>0 and a2.role=="shade" and a2.target==a and (not duty or inside(a,a2,.16)) then
    aim=point(.4+i*2*pi/10+(t-a2.born)*.36,.41)
   end
  end
  if s.phase==4 and not s.mind and not duty then
   for _,z in ipairs(s.zones) do
    if z.key=="mist" then
     if inside(aim,z,z.r+.04) then
      local q=point(ang(s.boss,z)+.10*i,z.r+.06)
      aim=xy(z.x+q.x,z.y+q.y)
     end
     -- Steer around the pool when the straight route would cross it again.
     if inside(a,z,z.r+.05) and (a.x-z.x)*(aim.x-a.x)+(a.y-z.y)*(aim.y-a.y)<0 then
      local v=ang(a,z)
      local q=point(v+(diff(ang(aim,z),v)<0 and -.42 or .42),z.r+.09)
      aim=xy(z.x+q.x,z.y+q.y)
     end
    end
   end
  end
  move(a,aim,.32)
 end
end
-- Two healers triage spirits by distance to Arator. A third spirit waits.
local function triage(s)
 s.nextCare=s.time+.25
 for _,a in ipairs(s.adds) do a.healer=nil end
 for i=3,4 do
  local h,best=s.raid[i]
  for _,a in ipairs(s.adds) do
   if a.role=="memory" and a.hp>0 and not a.healer and s.time-a.born>=1.3
    and inside(h,a,40/F.scale) and (not best or dist(a,s.boss)<dist(best,s.boss)) then best=a end
  end
  if best then best.healer=h end
 end
end
local function adds(s)
 local p,t=s.player,s.time
 if s.phase==3 and t>=s.nextCare then triage(s) end
 for _,a in ipairs(s.adds) do
  if a.hp>0 then
   if a.role=="phantom" then
    if a.target~=p and not a.linkSlot and t>=safeKick(s,a) then snap(s,a,true)
    elseif t>=a.ends then
     if a.target==p then record(s,"phantom","missedKick") end
     snap(s,a,true)
    elseif a.target==p and t>=a.nextDevour then
     a.nextDevour=a.nextDevour+1;hurt(s,4)
    end
   elseif a.role=="shade" then
    move(a,a.target,.129)
    a.hp=a.hp-dt*((t-a.born>3) and 5.2 or 0)
    if a.hp<=0 then remove(a,t)
    elseif inside(a,a.target,.053) then
     if a.target==p then
      record(s,"shade","caught");s.consumed={next=t+1,ticks=8}
     end
     raidHit(s,5,"shade");remove(a,t)
    end
   elseif a.role=="mage" then
    if a.nextPulse and t>=a.nextPulse then
     a.nextPulse=a.nextPulse+1;hurt(s,2.4);raidHit(s,2.4,"rally")
    end
    if a.ends then
     if not a.assigned and t>a.ends-.73 then a.ends=nil;a.kicked=true
     elseif t>=a.ends then
      record(s,"blind","blind");s.disorientedUntil=t+10;s.controlLoss="blind";a.ends=nil
     end
    end
    a.hp=a.hp-dt*4.9
    if a.hp<=0 then remove(a,t) end
   elseif a.role=="warrior" then
    move(a,s.boss,.19)
    if a.leapAt and t>=a.leapAt then
     local from=assignment(s,a.id) and p or s.raid[7]
     marker(s,"leap",from,.091,1.75)
     a.leapAt=nil
    end
    a.hp=a.hp-dt*8
    if a.hp<=0 then remove(a,t) end
   elseif a.role=="memory" then
    move(a,s.boss,.115)
    if a.healer and t>=s.raidStun then a.heal=a.heal+dt*46 end
    a.hp=max(1,min(100,a.heal))
    if a.heal>=100 then s.memoriesSaved=s.memoriesSaved+1;remove(a,t)
    elseif inside(a,s.boss,.035) then
     raidHit(s,42,"memory");hurt(s,27,"memory");remove(a,t)
     s.disorientedUntil=t+20;s.raidStun=t+20;s.controlLoss="memory"
    end
   end
  end
 end
end
local function ground(s)
 local p,t=s.player,s.time
 for _,r in ipairs(s.rifts) do
  if r.mass>0 and t>=r.active then
   local own=max(abs(p.x-r.x),abs(p.y-r.y))<r.r*.85
   local soaked=own
    if not soaked and s.team then
     for _,v in pairs(s.team.peers) do
      if max(abs(v.x-r.x),abs(v.y-r.y))<r.r*.85 then soaked=true;break end
     end
    end
   if not soaked then for i,a in ipairs(s.raid) do
    if not (s.coopActors and s.coopActors[i]) and max(abs(a.x-r.x),abs(a.y-r.y))<r.r*.85 then soaked=true;break end
   end end
   if not r.hole then
    r.mass=max(0,min(1,r.mass+dt*(soaked and -.26 or growth)))
    r.r=.044+r.mass*.092
    if r.mass==0 then s.riftsClosed=s.riftsClosed+1 end
    if r.mass>=1 then
     r.hole=true;s.blackHoles=s.blackHoles+1;r.next=t+1
     -- Split the former three-second pressure budget over one-second ticks.
     r.pulse=(s.activeHoles>0 and 4.7 or 2.6)/3
     s.activeHoles=s.activeHoles+1
     if r.own then record(s,"hole","unsoaked") end
    end
   end
   if r.hole and t+1e-8>=r.next then
    r.next=r.next+1;hurt(s,2.3/3);raidHit(s,r.pulse,"hole")
   elseif own and not r.hole and t>=(r.next or 0) then
    r.next=t+1;hurt(s,3.8)
   end
  end
 end
 for _,l in ipairs(s.threads) do
  if t>=l.active and t<l.ends and lineHit(p,l.a,l.b,.049) and t>=(s.threadTick or 0) then
   s.threadTick=t+.50;hurt(s,18,"threads","threads")
  end
 end
 for i=#s.dangers,1,-1 do
  local m=s.dangers[i]
  if m.target and m.key~="atone" then m.x,m.y=m.target.x,m.target.y end
  if t>=m.ends then
   local hit=inside(p,m,m.r)
   local k=m.key
   if k=="discharge" then
    s.zones[#s.zones+1]={key=k,x=m.x,y=m.y,r=m.r,ends=t+5,target=m.target};s.discharge=nil
   elseif k=="hammer" then
    s.zones[#s.zones+1]={key=k,x=m.x,y=m.y,r=m.r,ends=t+25,nextHeal=t+5.2,grace=t+1.25}
    if m.target==p and inside(m,s.boss,m.r+.055) then record(s,k,"healBoss") end
   elseif k=="mind" then
    local count=(hit and 1 or 0)+(s.team and EL.WorldcoreCoop.Count(s,m,m.r) or 0)
    for i,a in ipairs(s.raid) do
     if not (s.coopActors and s.coopActors[i]) and inside(a,m,m.r) then count=count+1 end
    end
    if not hit then record(s,k,"missedSoak");s.disorientedUntil=t+10;s.controlLoss="shatteredMind"
    else hurt(s,110/count);s.mindSoaks=s.mindSoaks+1 end
    local mist={key="mist",x=m.x,y=m.y,r=m.r,ends=t+18,grace=t+1.6}
    s.zones[#s.zones+1]=mist;s.mind=nil
    -- Move the boss away from the actual soak after the sweep has finished.
    local away=point(ang(s.boss,mist),.41)
    local x,y=mist.x+away.x,mist.y+away.y
    local limit=max(1,sqrt(x*x+y*y)/.38)
    s.reposition={x=x/limit,y=y/limit,ends=mist.ends}
   elseif k=="waves" or k=="atone" then
    if k=="atone" then raidHit(s,8,k) end
    if hit and abs(diff(ang(p,m),m.dir))<(m.width or .51) then
     hurt(s,k=="waves" and 32 or 33,k,k);raidHit(s,k=="atone" and 13 or 3,k)
    end
   elseif k=="leap" and hit then
    hurt(s,23,k,k);s.bleed={next=t+2,ticks=5,stacks=(s.bleed and s.bleed.stacks or 0)+1}
   end
   table.remove(s.dangers,i)
  end
 end
 for i=#s.zones,1,-1 do
  local z=s.zones[i]
  if t>=z.ends then table.remove(s.zones,i)
  else
   if z.target then z.x,z.y=z.target.x,z.target.y end
   if z.nextHeal and t>=z.nextHeal then
    z.nextHeal=t+5.2
    if inside(s.boss,z,z.r) then s.bossHP=min(100,s.bossHP+10);record(s,"hammer","healBoss") end
    for _,a in ipairs(s.adds) do
     if a.hp>0 and inside(a,z,z.r) then a.hp=min(a.max,a.hp+a.max*.10) end
    end
   end
   if t>=(z.grace or 0) and t>=(z.next or 0) and inside(p,z,z.r) then
    z.next=t+1;hurt(s,13,z.key,z.key)
    if z.key=="mist" then s.mistSilence=t+1.1 end
   end
  end
 end
 if s.beam then
  local b=s.beam
  if t>=b.ends then s.beam=nil
  elseif t>=b.active and abs(diff(ang(p,s.boss),F.BeamAngle(b,t)))<F.beamHalfAngle and t>=(b.next or 0) then
   b.next=t+.50;hurt(s,29,"beam","beam")
  end
 end
end
function F.KickWindow(s)
 local a=s.devourLink
 if not a then return end
 return max(0,safeKick(s,a)-s.time),a.slot
end
function F.Focus(s)
 local t=s.time
 local best={key=s.phase==1 and "rift" or s.phase==2 and "deadline" or s.phase==3 and "hymn" or "enrage",ends=t}
 if (s.disorientedUntil or 0)>t then return {key=s.controlLoss or "shatteredMind",ends=s.disorientedUntil,own=true},s.events[s.index] end
 local score=0
 local function offer(key,ends,own,thing)
  local q=(priority[key] or 1)+(own and 4 or 0)
  if q>score then best={key=key,ends=ends,own=own,thing=thing};score=q end
 end
 local ca=F.ActiveCast(s)
 if ca then offer(ca.key,ca.ends,ca.add~=nil,ca.add) end
 for _,a in ipairs(s.adds) do
  if a.hp>0 and a.role=="shade" and a.target==s.player then offer("shade",a.ends,true,a) end
 end
 for _,m in ipairs(s.dangers) do
  if m.key~="hammer" or m.target==s.player then offer(m.key,m.ends,m.target==s.player,m) end
 end
 for _,r in ipairs(s.rifts) do
  if r.own and not r.hole and r.mass>0 then offer("rift",t+(1-r.mass)/growth,true,r) end
 end
 for _,l in ipairs(s.threads) do if t<l.ends then offer("threads",l.ends,false,l) end end
 if s.beam then offer("beam",s.beam.ends,false,s.beam) end
 if s.phase==2 or s.phase==3 then
  if s.deadline-t<7 then offer("deadline",s.deadline,true,s.boss) end
 end
 return best,s.events[s.index]
end
local function step(self,c)
 local s=self.state
 s.time=s.time+dt
 local p,t=s.player,s.time
 if (s.disorientedUntil or 0)>t then
  self.avatar._jumpQueued=nil
  self.avatar._planarVX,self.avatar._planarVY=0,0
  EL.Simulation.MoveAvatar(self.avatar,p,{},dt,F.scale,t,1,1.05)
 else
  EL.Simulation.MoveAvatar(self.avatar,p,c,dt,F.scale,t,s.silenced>t and .63 or 1,1.05)
 end
 local radius=sqrt(p.x*p.x+p.y*p.y)
 if radius>.943 then
  p.x,p.y=p.x*.943/radius,p.y*.943/radius
 end
 local e=s.events[s.index]
 while e and t>=e.at do
  event(s,e);s.index=s.index+1;e=s.events[s.index]
 end
 if s.currentCast and t>=s.currentCast.ends then s.currentCast=nil end
 if s.shift and t>=s.shift then
  s.oracleHP=max(35,s.bossHP);enter(s,2);return
 end
 if s.nextVision and t>=s.nextVision and not s.coopFollower then enter(s,s.phase+1);return end
 if s.nextVision then return end
 if s.phase==2 or s.phase==3 then
  s.energy=min(100,(t-s.entered)/(s.deadline-s.entered)*100)
  if t>=s.deadline then fail(s,"deadline");return end
 elseif s.phase==1 then s.energy=min(100,t/120.042*100) end
 if s.phase==4 and not s.beam and not s.mind then
  if s.reposition and t>=s.reposition.ends then s.reposition=nil end
  move(s.boss,s.reposition or point((t-s.entered)*.026,.24),s.reposition and .085 or .036)
 end
 if t>=s.raidStun then raidMove(s) end
 adds(s);ground(s)
 for i=#s.bursts,1,-1 do
  local b=s.bursts[i]
  if t>=b.next then
   b.next=b.next+1;b.ticks=b.ticks-1;hurt(s,4);raidHit(s,4.7,"burst")
   if b.ticks==0 then table.remove(s.bursts,i) end
  end
 end
 if s.consumed and t>=s.consumed.next then
  local a=s.consumed;a.ticks=a.ticks-1;a.next=a.next+1
  hurt(s,8)
  if a.ticks==0 then s.consumed=nil end
 end
 if s.bleed and t>=s.bleed.next then
  local a=s.bleed;a.ticks=a.ticks-1;a.next=a.next+2
  hurt(s,3*a.stacks)
  if a.ticks==0 then s.bleed=nil end
 end
 if t>=s.nextWhisper then
  s.nextWhisper=t+(s.phase==3 and 2 or 3)
  local ramp=s.phase==4 and max(0,(t-s.entered-170)/9) or 0
  hurt(s,5+ramp*2.15)
  raidHit(s,7+ramp*4.7,s.activeHoles>0 and "hole" or "enrage")
 end
 if t<s.raidStun then return end
 local healing=6.4*dt
 -- While Devour Soul channels, its target cannot heal through the tether.
 -- Track time left on the absorb, independent of the healing rate.
 s.devourAbsorb=s.devourLink and max(0,s.devourLink.ends-t) or 0
 local absorbed=s.devourLink and healing or 0
 s.health=min(100,s.health+healing-absorbed);s.raidHP=min(100,s.raidHP+4.4*dt)
 local rate=({.166,1.04,1.31,.121})[s.phase]
 local floor=s.phase==1 and 35 or 0
 s.bossHP=max(floor,s.bossHP-rate*dt)
 if s.bossHP<=0 and not s.result then
  if s.phase==4 then s.result="won"
  elseif s.phase==2 or s.phase==3 then
   s.nextVision=t+(s.phase==2 and 1.6 or 2.2);s.adds={};s.dangers={};s.zones={}
  end
 end
end
function F:Advance(elapsed,c)
 if self.state.result then return end
 c=c or {}
 if c.jump then self.avatar._jumpQueued=true end
 self.acc=self.acc+min(.25,elapsed)
 while self.acc>=dt-1e-8 and not self.state.result do
  local before=self.state.lastMistake
  self.acc=max(0,self.acc-dt);step(self,c)
  if self.learningStops and before~=self.state.lastMistake then self.acc=0;break end
 end
end
