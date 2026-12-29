local _,EL=...
local F={};F.__index=F;EL.VixilathFight=F
local abs,min,max,sqrt,sin,cos,pi=math.abs,math.min,math.max,math.sqrt,math.sin,math.cos,math.pi
local step,titanshellAmp=1/60,1.50
local noMovement={}
F.scale=39
F.eruptionRadius=5/F.scale
F.omegaHalf=.105
function F.InFrontal(s,a)
 return s.beam and abs(a.x-s.beam.x)<F.omegaHalf and a.y<s.boss.y
end
-- Five completed Heroic casts in 68RWBjHrAbczP3VY/33 took 8.18–8.20 s.
F.spitDuration=8.19
F.bridge={half=.53,rear=-1.08,front=.95}
F.names={prime="Cannon Primed!",ammo="Munitions Cache",volatile="Volatile Detonation",dome="Aegisguard Canister",
 amp="Colossal Titanshell",clear="Realmbreaker Round",beam="Omega Beam",crystal="Unstable Energy",
 spire="Umbral Formation",soak="Cosmic Collision",miasma="Cosmic Miasma",add="Winged Horror",
 spit="Void Spit",leap="Frantic Leap",slam="Voidclaw Slam",heat="Heat Vent",fall="Bridge Fall",finish="Omega Overload"}
F.Timeline={
 -- First Void Spit per Winged Horror. Include interrupted attempts. Where
 -- only the successful cast is logged, subtract its duration from the hit.
 wing={33.661,35.784,85.578,110.682,113.302,197.274,197.717,204.967,
       274.841,277.837,342.735,363.865,365.674},
 prime={20.24,95.32,183.94,264.19},beam={46.415,215.477,384.351},
 crystal={6.844,62.333,100.117,137.753,175.417,230.978,269.011,306.672,344.750},
 soak={22.130,82.586,125.160,167.620,228.048,270.941,313.466,355.989},
 slam={9.503,28.916,66.185,85.738,105.188,127.071,146.480,165.908,185.335,204.846,242.506,261.946,281.370,300.800,320.264,340.093,359.143},
}
local function norm(x,y)return sqrt(x*x+y*y)end
local function dist(a,b)return (a.x-b.x)^2+(a.y-b.y)^2 end
local function near(a,b,r)return dist(a,b)<=r*r end
local function at(x,y)return {x=x,y=y}end
local function cap(v,l,h)return max(l,min(h,v))end
local function rng(s,n)s.rng=s.rng*48271%2147483647;return s.rng%n+1 end
local function person(x,y,role)
 return {x=x,y=y,z=0,yaw=pi/2,role=role,destabilize=0,sick=0}
end
local function move(a,goal,speed)
 local x,y=goal.x-a.x,goal.y-a.y
 local d=norm(x,y)
 if d<.0008 then a.moving=false;return end
 local t=min(d,speed*step)/d
 a.x,a.y,a.yaw,a.moving=a.x+t*x,a.y+t*y,math.atan2(y,x),true
end
local function mismatch(s,k,detail)
 if not s.lastMistake or s.lastMistake.key~=k or s.time-s.lastMistake.time>3 then
  s.lastMistake={time=s.time,key=k,name=F.names[k],detail=detail};s.mistakes=s.mistakes+1
 end
end
function F.AegisMultiplier(s,unit)
 local d=s.dome
 return d and d.at<=s.time and s.time<d.ends and near(unit,d,d.r) and .40 or 1
end
local function hp(s,amount,k,detail)
 if k then mismatch(s,k,detail) end
 if s.time<s.invulnerable then return end
 s.health=s.health-amount*F.AegisMultiplier(s,s.player)*(s.defending>s.time and .48 or 1)
 if s.health<=0 then
  s.health,s.invulnerable=35,s.time+2.8;s.recoveries=s.recoveries+1
 end
end
local function wipe(s,why)
 if not s.result then s.result,s.failKey,s.reason="failed",why,F.names[why] end
end
local function raid(s,amount,k)
 s.raidHP=max(0,s.raidHP-amount)
 if s.raidHP<=0 then wipe(s,k) end
end
local function event(s,key,time,i)
 s.events[#s.events+1]={key=key,at=time,index=i}
end
local function hazard(s,a,r,x,y)
 return dist(a,at(x,y))<r*r
end
local function spareRunner(s)
 if s.player.ammo then return false end
 for _,c in ipairs(s.cannons) do
  if c.ownRunner and c.mode=="primed" then return false end
 end
 return true
end
function F.CargoGoal(s,c,p)
 if p.y>c.y-.19 then return c end
 local best,goal
 local sign=c.x<0 and -1 or 1
 for _,offset in ipairs({.435,.481,.381,.314,.250}) do
  local x=offset*sign
  local score=abs(p.x-x)*.8+abs(c.x-x)*.35
  for _,o in ipairs(s.crystals) do
   if not o.dead and o.y>=p.y-.04 and o.y<c.y-.125 and abs(x-o.x)<o.r+.024 then score=score+3 end
  end
  for _,o in ipairs(s.pools) do
   if o.y>=p.y-.04 and o.y<c.y-.10 and abs(x-o.x)<o.r+.025 then score=score+4 end
  end
  if not best or score<best then best,goal=score,x end
 end
 if abs(p.x-goal)>.035 then return at(goal,p.y) end
 return at(goal,c.y-.13)
end
local function setDomeAim(s,x,y)
 s.domeAim={x=cap(x,-.42,.42),y=cap(y,-.57,.81)}
end
local function volatile(s,caster,user,kind)
 if caster.ammo then
  caster.ammo=nil;s.volatilized=s.volatilized+1
  s.volatileEnd=s.time+8
  s.volatileTick=s.volatileTick or s.time+1
  if user then hp(s,25,"volatile",kind) end
 end
end
local function spawnCrystal(s,x,y,owner)
 local crystal={x=x,y=y,r=.070,at=s.time,nextPulse=s.time+3}
 s.crystals[#s.crystals+1]=crystal
 if near(s.player,crystal,F.eruptionRadius) and owner~=s.player then hp(s,13,"crystal","nearCrystal") end
end
local function settleCrystal(s,m)
 local a=m.target
 local x,y=a.x,a.y
 if a==s.player then
  if abs(x)>.34 or y<-.25 then mismatch(s,"crystal","runnerLane") end
  local dx,dy=x-m.originX,y-m.originY
  local d=norm(dx,dy)
  if d<.02 then dx,dy,d=x<0 and -1 or 1,.18,1.02 end
  a.x,a.y=x+dx/d*.070,y+dy/d*.070
  s.playerCrystals=s.playerCrystals+1
 end
 spawnCrystal(s,x,y,a)
end
local function extinguish(s,c)
 if not c.dead then c.dead=true;c.shatter=s.time;s.shatters=s.shatters+1 end
end
local function fire(s,c,kind,own)
 if c.mode~="loaded" or kind==c.previous or not kind or kind~=c.plan then return false end
 c.previous,c.mode,c.flash=kind,"spent",s.time
 c.loadedBy=nil;s.cannonShots=s.cannonShots+1
 s.shotTypes[kind]=(s.shotTypes[kind] or 0)+1
 if own then s.playerShotsByCannon=s.playerShotsByCannon+1 end
 if kind=="dome" then
  s.dome={x=s.domeAim.x,y=s.domeAim.y,r=.225,at=s.time,ends=s.time+18}
  for _,e in ipairs(s.events) do
   if e.key=="beam" and e.at<=s.dome.ends then s.dome.stackAt=e.at-3 end
  end
  if near(s.boss,s.dome,s.dome.r) and own then mismatch(s,"dome","onBoss") end
 elseif kind=="amp" then
  s.ampFrom,s.ampUntil=s.time,s.time+20
  s.bossHP=max(0,s.bossHP-2.25*F.AegisMultiplier(s,s.boss))
 else
  s.clearAt=s.time;s.player.destabilize=s.time+12;s.nextClearTick=s.time+2
  hp(s,12);raid(s,8,"clear")
  for _,a in ipairs(s.raid) do a.destabilize=s.time+12 end
 end
 return true
end
local function shellPlan(s,upcoming)
 -- Plan both guns together. Missing a shot does not erase the previous
 -- shell, so the usual left/right rotation may have to be reversed.
 local special,backup=upcoming and "dome" or "clear",upcoming and "clear" or "dome"
 local left,right=upcoming and special or "amp",upcoming and "amp" or special
 local a,b=s.cannons[1].previous,s.cannons[2].previous
 if left==a or right==b then
  if right~=a and left~=b then left,right=right,left
  else left,right=a=="amp" and special or "amp",backup end
 end
 return left,right
end
function F.PlannedOperator(s)
 if not s.operator or s.cycle>=3 or s.time<F.Timeline.prime[3]-13 or s.soak and s.soak.own then return end
 local left,right=shellPlan(s,true)
 if left=="dome" then return s.cannons[1] elseif right=="dome" then return s.cannons[2] end
end
local function prime(s,i)
 s.cycle=i;s.primes=s.primes+1
 local p=F.Timeline.prime[i]
 local upcoming=i%2==1
 local left,right=shellPlan(s,upcoming)
 for j,c in ipairs(s.cannons) do
  if c.mode=="primed" or c.mode=="loaded" then raid(s,8,"heat") end
  c.plan=j==1 and left or right
  c.nextVent=s.time+2
  c.mode,c.open,c.deadline="primed",p,p+(i==3 and 35 or 24)
  c.ownRunner=(i+s.assignment)%2==0 and j==(s.assignment%2+1)
  c.ownGunner=(i+s.assignment)%2==1 and j==(s.assignment%2+1)
  if s.operator and i==3 then c.ownRunner,c.ownGunner=c.plan=="dome",c.plan=="dome" end
  c.aimAt=upcoming and max(p+11,(i==1 and 46.415 or 215.477)-4.8) or p+22
  c.cache=true;c.loadedBy=nil
 end
 setDomeAim(s,.10,.26)
end
function F.AtCache(p,c) return c.cache and c.mode=="primed" and near(p,c.crate,.125) end
local function pickup(s,c,a,kind)
 if not c.cache or c.mode~="primed" or a.ammo or a.sick>s.time then return false end
 kind=kind or c.plan
 if kind==c.previous then return false,"repeat" end
 -- Once cargo is in someone's hands never change its type. If the
 -- partner has not picked up yet, preserve the shield or cleanup shot.
 if kind~=c.plan then
  local other=s.cannons[3-c.id]
  local needed=s.cycle%2==1 and "dome" or "clear"
  local partner=kind==needed and "amp" or needed
  if other.cache and other.mode=="primed" and partner~=other.previous then other.plan=partner end
  c.plan=kind
 end
 c.cache=false;a.ammo={cannon=c.id,kind=kind,expires=s.time+15};return true
end
local function deposit(s,c,a)
 if not a.ammo or a.ammo.cannon~=c.id or c.mode~="primed" then return false end
 c.plan=a.ammo.kind
 a.ammo=nil;a.sick=s.time+20
 c.mode,c.loadedAt,c.loadedBy="loaded",s.time,a
 return true
end
function F:Interact(k,x,y)
 local s=self.state;local p=s.player
 if s.result then return false,"finished" end
 if (p.stunnedUntil or 0)>s.time then return false,"stunned" end
 if k=="aim" and tonumber(x) and tonumber(y) then setDomeAim(s,x,y);return true end
 local c
 local shell=k=="dome" or k=="amp" or k=="clear"
 for _,o in ipairs(s.cannons) do
  if (k=="get" or shell) and near(p,o.crate,.125) then return pickup(s,o,p,shell and k) end
  if k=="load" and near(p,o,.125) or shell and near(p,o,.135) and o.mode=="loaded" then c=o;break end
 end
 if not c then return false,"range" end
 if k=="load" then return deposit(s,c,p) end
 if p.sick>s.time then return false,"exhausted" end
 if c.previous==k then return false,"repeat" end
 if k~=c.plan then return false,"payload" end
 if k=="dome" and x and y then setDomeAim(s,x,y) end
 if fire(s,c,k,true) then p.sick=s.time+20;return true end
 return false,"notReady"
end
function F:Kick()
 local s=self.state
 if (s.player.stunnedUntil or 0)>s.time then return false,"stunned" end
 if s.result or s.nextKick>s.time then return false,"cooldown" end
 local target
 for _,a in ipairs(s.adds) do
  if a.hp>0 and a.kind=="wing" and a.ends and a.cast~="force" and near(s.player,a,.47) then
   if a.cast=="spit" and a.selfKick then target=a;break end
   target=target or a
  end
 end
 if not target then return false,"noCast" end
 target.ends,target.target,target.aim,target.cast=nil,nil,nil,nil
 target.next=s.time+6;s.nextKick=s.time+15;s.playerKicks=s.playerKicks+1
 return true
end
function F:Stun()
 local s=self.state
 if (s.player.stunnedUntil or 0)>s.time then return false,"stunned" end
 if s.result or s.nextStun>s.time then return false,"cooldown" end
 for _,a in ipairs(s.adds) do
  if a.hp>0 and a.kind=="bug" and a.cast=="leap" and near(s.player,a,.53) then
   a.target,a.aim,a.ends,a.cast=nil,nil,nil,nil
   a.stunned,a.next,a.waitForCargo=s.time+3,math.huge,nil
   s.nextStun=s.time+20;s.playerStuns=s.playerStuns+1
   return true
  end
 end
 return false,"noLeap"
end
function F:Defensive()
 local s=self.state
 if not s.result and (s.player.stunnedUntil or 0)<=s.time and s.time>=s.defensiveReady then s.defending,s.defensiveReady=s.time+6,s.time+45;return true end
end
function F.MeleeTarget(s)
 if s.result or (s.player.stunnedUntil or 0)>s.time then return end
 local nearby
 for _,a in ipairs(s.adds) do
  if a.hp>0 and EL.InMelee(s,a,.16) then
   if (a.cast=="spit" and a.selfKick) or (a.cast=="leap" and a.selfControl) then return a,.16 end
   if not nearby or a.kind=="wing" then nearby=a end
  end
 end
 if nearby then return nearby,.16 end
 return s.boss,.34
end
function F.TeamHit(s,key,amount)
 for _,a in ipairs(s.adds) do
  if a.netKey==key and a.hp>0 then
   a.hp=max(0,a.hp-amount)
   if a.hp==0 then a.deadAt=s.time;a.ends=nil end
   return true
  end
 end
end
function F.TeamDrop(s,o,slot)
 local pool=s.pools[o.seq]
 if slot==1 and pool and abs(pool.at-o.at)<3 and o.r>=.077 and o.r<=.20 then
  pool.x,pool.y,pool.cap=o.x,o.y,o.r
  pool.r=min(pool.r,o.r)
  return true
 end
end
function F:Damage()
 local s=self.state
 if s.result or s.time<s.nextShot or (s.player.stunnedUntil or 0)>s.time then return false end
 local target
 if s.melee then
  local reach
  target,reach=F.MeleeTarget(s)
  if not EL.InMelee(s,target,reach) then return false end
 else
  for _,a in ipairs(s.adds) do
   if a.hp>0 and a.kind=="wing" and near(s.player,a,.46) then target=a;break end
  end
 end
 s.nextShot=s.time+.49;s.shotAt=s.time;s.playerShots=s.playerShots+1
 s.shotTarget=target or s.boss
 if target and target~=s.boss then
  local amount=13*F.AegisMultiplier(s,target)
  if s.team then EL.WorldcoreCoop.Strike(s,target.netKey,amount) end
  target.hp=max(0,target.hp-amount);return true
 end
 local amp=s.ampUntil>s.time and titanshellAmp or 1
 local shield=F.AegisMultiplier(s,s.boss)
 -- The rear cache, cannon and Aegis assignments pull melee off the boss.
 s.bossHP=max(0,s.bossHP-(s.melee and .135 or .074)*amp*shield)
 return true
end
local function makeAdds(s)
 s.addWaves=s.addWaves+1
 for i=1,3 do
  s.adds[#s.adds+1]={kind="bug",netKey=s.addWaves*10+i,x=(i-2)*.19,y=-.77,z=0,hp=i==2 and 57 or 35,next=i==2 and s.time+1 or math.huge,waitForCargo=i==2 and s.time+16 or nil}
 end
end
local function wave(s,key,i)
 local p=s.player
 if key=="prime" then prime(s,i)
 elseif key=="beam" then
  s.beam={start=s.time,ends=s.time+10,x=s.boss.x,next=s.time+.50,warned=false}
  s.omegaCount=s.omegaCount+1
 elseif key=="crystal" then
  local own=(i+s.assignment)%3~=0 and spareRunner(s) and not F.PlannedOperator(s)
  for n=1,2 do
   local a=own and n==1 and p or s.raid[4+n]
   s.marks[#s.marks+1]={target=a,ends=s.time+5.5,originX=a.x,originY=a.y,own=a==p,spot=at(n==1 and -.16 or .16,.28)}
  end
 elseif key=="slam" then
  local a=s.raid[(i-1)%2+1]
  s.tankSlam={x=a.x,y=a.y,ends=s.time+.52}
  if near(p,a,.11) then hp(s,20,"slam","tank") end
 elseif key=="tankCrystal" then
  local a=s.raid[(i-1)%2+1]
  spawnCrystal(s,cap(a.x,-.19,.19),max(.35,a.y),a)
 elseif key=="soak" then
  local own=(not s.team or s.team.slot==1) and (i+s.assignment)%3==1 and spareRunner(s) and not F.PlannedOperator(s)
  -- The carrier of the circle must not chase its own moving stack offset.
  local a=own and p or s.raid[3]
  s.soak={target=a,ends=s.time+8,r=10/F.scale,own=own,x=a.x,y=a.y,
   spot=at(i%2==1 and -.16 or .16,.07-.16*(math.floor((i-1)/2)%3))}
 elseif key=="add" then makeAdds(s)
 elseif key=="wing" then
  s.adds[#s.adds+1]={kind="wing",netKey=100+i,x=i%2==1 and -.472 or .472,y=i%3==0 and -.30 or -.47,
   z=2.1,hp=85,next=s.time,spitNext=true,selfKick=(i+s.assignment)%3==1}
 elseif key=="finish" then wipe(s,"finish") end
end
function F.New(seed,checkpoint)
 seed=max(1,min(2147483646,math.floor(tonumber(seed) or 1)))
 local s={seed=seed,rng=seed,assignment=seed%4,time=0,phase=1,phaseAt=0,
  boss=person(0,.67,"boss"),player=person(.08,.25,"ranged"),raid={},events={},
  health=100,raidHP=100,bossHP=100,cannons={},crystals={},marks={},pools={},adds={},darkForce={},darkForceHits=0,
  starts=F.Timeline,cycle=0,primes=0,ampFrom=0,ampUntil=0,volatileEnd=0,defending=0,defensiveReady=0,
  invulnerable=0,mistakes=0,recoveries=0,shatters=0,playerCrystals=0,nextShot=0,playerShots=0,playerKicks=0,npcKicks=0,nextKick=0,playerStuns=0,nextStun=0,
  omegaCount=0,soaksDone=0,cannonShots=0,playerShotsByCannon=0,volatilized=0,shotTypes={},addWaves=0,nextPulse=2}
 for i=1,10 do
  local angle=pi/4+i*2*pi/10
  s.raid[i]=person(.32*cos(angle),.27+.21*sin(angle),i<=2 and "tank" or i<=4 and "healer" or "ranged")
 end
 for i=1,2 do
  local x=i==1 and -.43 or .43
  s.cannons[i]={id=i,x=x,y=.47,crate=at(x,-.87),mode="idle",cache=false}
 end
 for key,list in pairs(F.Timeline) do
  for i,t in ipairs(list) do
   event(s,key,t,i)
   if key=="slam" then event(s,"tankCrystal",t+6,i) end
  end
 end
 for i,t in ipairs({58,93,136,178,226,262,309,354}) do event(s,"add",t,i) end
 event(s,"finish",440)
 s.operator=checkpoint=="operator" or checkpoint=="pullOperator"
 if checkpoint=="omega" then s.time=17.5;s.bossHP=91
 elseif checkpoint=="operator" then
  -- The third priming has time for one operator to load, wait and fire.
  s.time,s.bossHP=F.Timeline.prime[3]-.5,52
  s.cannons[1].previous,s.cannons[2].previous="amp","clear"
  s.player.x,s.player.y=s.cannons[1].crate.x,-.77
 elseif checkpoint=="cargo" then s.time=92;s.bossHP=70;s.assignment=0
 elseif checkpoint=="clear" then
  s.time=92;s.bossHP=70;s.assignment=1
  for i=1,4 do spawnCrystal(s,(i-2.5)*.10,.20+(i%2)*.12,nil) end
 end
 if s.time>0 then
  s.nextPulse=s.time+1
  for i=#s.events,1,-1 do if s.events[i].at<s.time then table.remove(s.events,i) end end
 end
 return setmetatable({state=s,avatar=EL.Simulation.NewAvatar(),acc=0},F)
end
local function npc(s)
 local p=s.player
 for i,a in ipairs(s.raid) do
  local angle=pi/4+i*2*pi/10
  local go=i<=2 and at(i==1 and -.16 or .16,.60) or at(.27*cos(angle),.28+.16*sin(angle))
  if s.soak and i>=3 and i<9 then
   go=a==s.soak.target and s.soak.spot or at(s.soak.x+cos(angle)*.10,s.soak.y+sin(angle)*.10)
  end
  for _,m in ipairs(s.marks) do if m.target==a then go=m.spot end end
  if s.dome and s.time>s.dome.at and (s.beam or s.dome.stackAt and s.time>=s.dome.stackAt) then
   -- Stack on the protected side. The centre of a well-placed dome can
   -- still lie in Omega's frontal strip.
   local d=s.dome
   local x=(s.beam and s.beam.x) or s.boss.x
   local side=d.x<x and -1 or 1
   go=at(x+side*max(F.omegaHalf+.06,abs(d.x-x))+cos(angle)*.05,d.y+sin(angle)*.075)
  end
  for j,c in ipairs(s.cannons) do
   if c.mode=="primed" and i==j+8 and not c.ownRunner then
    if a.ammo then
     go=F.CargoGoal(s,c,a)
     if near(a,c,.108) then deposit(s,c,a) end
    elseif c.cache then
     go=c.crate
     if abs(a.x-c.x)>.035 and a.y>-.52 then go=at(c.x,a.y) end
     if near(a,c.crate,.095) then pickup(s,c,a) end
    end
   elseif c.mode=="loaded" and i==j+6 and not c.ownGunner then
    go=c
    if s.time>=c.aimAt and near(a,c,.12) then fire(s,c,c.plan,false) end
   end
  end
  -- The whole raid gets the debuff; the four designated NPC clearers move first.
  if i<=4 and a.destabilize>s.time and not s.beam and (not s.soak or i<3) then
   local pick,best
   for _,c in ipairs(s.crystals) do
    if not c.dead and c.claimed~=s.time then
     local d=dist(a,c)
     if not best or d<best then pick,best=c,d end
    end
   end
   if pick then pick.claimed=s.time;go=pick end
  end
  local dx,dy=cap(go.x,-.49,.49),cap(go.y,-1.03,.88)
  move(a,at(dx,dy),.246)
 end
end
local function launchDarkForce(s,a)
 local dx,dy=a.aim.x-a.x,a.aim.y-a.y
 local len=norm(dx,dy)
 if len<.01 then dx,dy,len=0,1,1 end
 s.darkForce[#s.darkForce+1]={x=a.x,y=a.y,dx=dx/len,dy=dy/len,ends=s.time+2.6,target=a.target}
end
local function stepDarkForce(s)
 for i=#s.darkForce,1,-1 do
  local o=s.darkForce[i]
  local distance=.88*step
  local hit,first
  local function check(p)
   local x,y=p.x-o.x,p.y-o.y
   local along=x*o.dx+y*o.dy
   local sr=.069^2-(x*x+y*y-along*along)
   if sr<0 or along+sqrt(sr)<0 then return end
   local entry=max(0,along-sqrt(sr))
   if entry<=distance and (not hit or entry<first) then hit,first=p,entry end
  end
  check(s.player)
  for _,p in ipairs(s.raid) do check(p) end
  if hit then
   s.darkForceHits=s.darkForceHits+1
   local carrying=hit.ammo~=nil
   volatile(s,hit,hit==s.player,"bat")
   if hit==s.player then hp(s,17,not carrying and hit==o.target and "add" or nil,"cast")
   else raid(s,17*F.AegisMultiplier(s,hit)/(1+#s.raid),"add") end
   table.remove(s.darkForce,i)
  elseif s.time>=o.ends then table.remove(s.darkForce,i)
  else o.x,o.y=o.x+o.dx*distance,o.y+o.dy*distance end
 end
end
local function carrier(s)
 if s.player.ammo then return s.player end
 for _,p in ipairs(s.raid) do if p.ammo then return p end end
end
local function stepAdds(s)
 for _,a in ipairs(s.adds) do
  if a.hp>0 then
   local clearRate=a.kind=="wing" and 3.7 or (a.waitForCargo or a.cast=="leap") and 2.2 or 10
   a.hp=max(0,a.hp-clearRate*step*F.AegisMultiplier(s,a))
   if a.hp>0 and s.time>=(a.stunned or 0) then
    if a.ends then
     if s.time>=a.ends then
      local p=a.target
      if p then
       if a.cast=="leap" then
        a.x,a.y=p.x,p.y
        a.waitForCargo=nil
        p.stunnedUntil=s.time+2
        local carrying=p.ammo~=nil
        volatile(s,p,p==s.player,"leapCargo")
        if p==s.player then hp(s,16,not carrying and "leap" or nil,"leap") end
       elseif a.cast=="spit" then
        if a.selfKick then
         p.spitUntil,p.spitTick=s.time+20,s.time+1
         if p==s.player then hp(s,10,"spit","spit") end
        end
       elseif a.cast=="force" and a.aim then launchDarkForce(s,a) end
      end
      a.target,a.aim,a.ends,a.cast=nil,nil,nil,nil
      a.next=a.kind=="bug" and math.huge or s.time+5
     elseif a.cast=="spit" and not a.selfKick and a.ends-s.time<=1 then
      a.target,a.aim,a.ends,a.cast=nil,nil,nil,nil
      a.next=s.time+6;s.npcKicks=s.npcKicks+1
     elseif a.cast=="leap" and not a.selfControl and a.ends-s.time<=3.35 then
      -- NPC backup demonstrates controlling a Leap that targets an NPC carrier.
      a.target,a.aim,a.ends,a.cast=nil,nil,nil,nil
      a.stunned,a.next,a.waitForCargo=s.time+3,math.huge,nil
     end
    elseif s.time>=a.next then
     -- Subsequent casts and personal assignments are rehearsal choices.
     local p=carrier(s)
     if a.kind=="wing" then
      a.target=a.spitNext and s.player or p or s.player
      a.aim=at(a.target.x,a.target.y)
      a.cast,a.ends=a.spitNext and "spit" or "force",s.time+(a.spitNext and F.spitDuration or 2.6)
      a.spitNext=not a.spitNext
     elseif p then
      a.target,a.aim,a.cast,a.ends=p,at(p.x,p.y),"leap",s.time+5
      a.selfControl=p==s.player
     elseif a.waitForCargo and s.time<a.waitForCargo then a.next=s.time+.30
     else a.next,a.waitForCargo=math.huge,nil end
    elseif a.kind=="bug" and not a.waitForCargo then move(a,s.boss,.17) end
   end
  end
 end
end
local function simulate(self,c)
 local s=self.state
 local p=s.player
 local t=s.time+step;s.time=t
 local haste=(p.ammo and .95 or 1)*((p.spitUntil or 0)>t and .5 or 1)
 if (p.stunnedUntil or 0)>t then
  self.avatar._jumpQueued=false
  self.avatar._planarVX,self.avatar._planarVY=0,0
  c,haste=noMovement,0
 end
 EL.Simulation.MoveAvatar(self.avatar,p,c,step,F.scale,t,haste,1.15)
 if p.spitTick and t>=p.spitTick then
  hp(s,3)
  p.spitTick=p.spitTick+1
  if p.spitTick>p.spitUntil then p.spitTick=nil end
 end
 if abs(p.x)>F.bridge.half or p.y>F.bridge.front or p.y<F.bridge.rear then
  volatile(s,p,true,"edge")
  hp(s,120,"fall","edge")
  p.x,p.y=cap(p.x,-.45,.45),cap(p.y,-.95,.84)
 end
 for i=#s.events,1,-1 do
  local e=s.events[i]
  if t>=e.at then table.remove(s.events,i);wave(s,e.key,e.index) end
 end
 npc(s)
 for i=#s.marks,1,-1 do
  local m=s.marks[i]
  if m.ends<=t then settleCrystal(s,m);table.remove(s.marks,i) end
 end
 local crystals=0
 for _,o in ipairs(s.crystals) do
  if not o.dead then
   if near(p,o,o.r) then
    if p.destabilize>t and not p.ammo then extinguish(s,o)
    elseif p.ammo then volatile(s,p,true,"crystal") end
   end
   for _,a in ipairs(s.raid) do
    if o.dead then break end
    if near(a,o,o.r) then
     if a.destabilize>t and not a.ammo then extinguish(s,o)
     elseif a.ammo then volatile(s,a,false,"crystal") end
    end
   end
   if not o.dead then
    crystals=crystals+1
    if t+1e-8>=o.nextPulse then
     o.nextPulse=o.nextPulse+3
     hp(s,1);raid(s,.70,"spire")
    end
   end
  end
 end
 s.crystalCount=crystals
 if p.ammo and t>=p.ammo.expires then volatile(s,p,true,"expiry") end
 for _,a in ipairs(s.raid) do if a.ammo and t>=a.ammo.expires then volatile(s,a,false,"expiry") end end
 if s.soak then
  local m=s.soak
  -- The leader chooses the carrier. Keep the last known point through
  -- brief loss or a resolution packet arriving before our local impact.
  local leader=s.team and s.team.peers[1]
  if leader and leader.area==1 then m.target=leader end
  m.x,m.y=m.target.x,m.target.y
  if t>=m.ends then
   local n=(near(p,m,m.r) and 1 or 0)+(s.team and EL.WorldcoreCoop.Count(s,m,m.r) or 0)
   for i,a in ipairs(s.raid) do
    if not (s.coopActors and s.coopActors[i]) and near(a,m,m.r) then n=n+1 end
   end
   if n<4 then mismatch(s,"soak","alone");raid(s,19,"soak") end
   if near(p,m,m.r) then hp(s,27/max(1,n)*2) elseif m.own then hp(s,20,"soak","missed") end
   s.soaksDone=s.soaksDone+1
   s.pools[#s.pools+1]={x=m.x,y=m.y,r=.055,cap=max(.077,.20-n*.015),at=t}
   if s.team and s.team.slot==1 then EL.WorldcoreCoop.Drop(s,m.x,m.y,s.pools[#s.pools].cap,s.soaksDone) end
   s.soak=nil
  end
 end
 for _,v in ipairs(s.pools) do
  v.r=min(v.cap,.055+(t-v.at)*.011)
  if near(p,v,v.r) then
   volatile(s,p,true,"miasma")
   if t-v.at>=1 and t+1e-8>=(p.poolReady or 0) then
    p.poolReady=t+1;hp(s,5,"miasma","pool")
   end
  end
  for i=9,10 do
   local a=s.raid[i]
   if a.ammo and near(a,v,v.r) then volatile(s,a,false,"miasma") end
  end
 end
 if s.dome and s.dome.ends<=t then s.dome=nil end
 if s.beam then
  local b=s.beam
  if t>=b.next then
   b.next=t+.5
   local safe=F.AegisMultiplier(s,p)<1
   local front=F.InFrontal(s,p)
   local mistake=not safe and "cover" or front and "frontal"
   hp(s,front and 30 or 16,mistake and b.warned~=mistake and "beam" or nil,mistake)
   b.warned=mistake
   local exposure=F.AegisMultiplier(s,p)*(front and 30/16 or 1)
   for _,a in ipairs(s.raid) do
    exposure=exposure+F.AegisMultiplier(s,a)*(F.InFrontal(s,a) and 30/16 or 1)
   end
   raid(s,9.4*exposure/(1+#s.raid),"beam")
  end
  if t>=b.ends then s.beam=nil end
 end
 for _,c in ipairs(s.cannons) do
  if c.mode=="primed" and t+1e-8>=c.nextVent then
   c.nextVent=c.nextVent+2
   hp(s,1.5);raid(s,1,"heat")
  end
  if (c.mode=="primed" or c.mode=="loaded") and t>=c.deadline then
   if c.ownRunner or c.ownGunner then mismatch(s,"prime","timeout") end
   c.mode,c.cache="expired",false;raid(s,8,"heat")
  end
 end
 stepAdds(s);stepDarkForce(s)
 if s.nextClearTick and t+1e-8>=s.nextClearTick then
  hp(s,1.5);raid(s,1,"clear")
  s.nextClearTick=s.nextClearTick+2
  if s.nextClearTick>p.destabilize+1e-8 then s.nextClearTick=nil end
 end
 if s.volatileTick and t+1e-8>=s.volatileTick then
  hp(s,2);raid(s,2,"volatile")
  s.volatileTick=s.volatileTick+1
  if s.volatileTick>s.volatileEnd+1e-8 then s.volatileTick=nil end
 end
 if t>=s.nextPulse then
  s.nextPulse=s.nextPulse+2
  hp(s,2.6);raid(s,1.82,"spire")
 end
 s.health=min(100,s.health+5.8*step);s.raidHP=min(100,s.raidHP+4.2*step)
 local amp=s.ampUntil>t and titanshellAmp or 1
 local shield=F.AegisMultiplier(s,s.boss)
 s.bossHP=max(0,s.bossHP-.094*amp*shield*step)
 if s.bossHP<=0 and not s.result then s.result="won" end
end
function F:Advance(elapsed,c)
 if self.state.result then return end
 c=c or {}
 if c.jump then self.avatar._jumpQueued=true end
 self.acc=self.acc+min(.25,elapsed)
 while self.acc>=step-1e-8 and not self.state.result do
  local old=self.state.lastMistake
  self.acc=max(0,self.acc-step);simulate(self,c)
  if self.learningStops and old~=self.state.lastMistake then self.acc=0;break end
 end
end
