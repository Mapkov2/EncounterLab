io.stdout:setvbuf("no")
local EL={}
assert(loadfile("EncounterLab/WorldcoreMelee.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/Simulation.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/VixilathFight.lua"))("EncounterLab",EL)
local F=EL.VixilathFight
local sqrt,abs,pi=math.sqrt,math.abs,math.pi
local function near(a,b,r) return (a.x-b.x)^2+(a.y-b.y)^2<r*r end
local function untilTime(f,t,c) while f.state.time<t-.00001 and not f.state.result do f:Advance(.1,c) end end
local function check(n,b) assert(b,n);print("PASS "..n) end
local function movement(s,x,y)
 local p=s.player;local d=sqrt((p.x-x)^2+(p.y-y)^2)
 return {yaw=math.atan2(y-p.y,x-p.x),forward=d>.013 and math.min(1,d/.023) or 0}
end
do
 local f=F.New(2,"omega")
 untilTime(f,20.30)
 local s=f.state
 local p,c=s.player,s.cannons[1]
 p.x,p.y=c.crate.x,c.crate.y
 c.previous="amp"
 local ok,reason=f:Interact("amp")
 check("the cache refuses the same shell for this cannon",not ok and reason=="repeat" and c.cache)
 check("runner chooses the shell at the cache",f:Interact("clear") and p.ammo.kind=="clear")
 p.x,p.y=s.cannons[2].x,s.cannons[2].y
 check("the other cannon cannot consume this shell",not f:Interact("load") and p.ammo.kind=="clear")
 p.x,p.y=c.x,c.y
 check("deposit binds the selected shell",f:Interact("load") and c.plan=="clear")
 p.sick=0
 ok,reason=f:Interact("dome")
 check("gunner cannot substitute a different shell",not ok and reason=="payload" and f:Interact("clear"))
end
do
 local f=F.New(2)
 local s=f.state
 s.events={{key="prime",index=1,at=0},{key="soak",index=1,at=0},{key="tankCrystal",index=1,at=0}}
 s.nextPulse=math.huge
 f:Advance(1/60,{})
 local o,c,p=s.crystals[1],s.cannons[1],s.player
 check("10-yard Cosmic Collision and 5-yard Void Eruption use bridge scale",
  abs(s.soak.r*F.scale-10)<.001 and abs(F.eruptionRadius*F.scale-5)<.001)
 s.cannons[2].mode="idle"
 s.soak=nil
 s.health=45
 untilTime(f,1.90)
 local hp=s.health
 f:Advance(.10,{})
 check("Heat Vent pulses after two seconds while the breech is open",s.health<hp)
 p.x,p.y=c.crate.x,c.crate.y
 assert(f:Interact("get"))
 p.x,p.y=c.x,c.y
 assert(f:Interact("load"))
 untilTime(f,2.90)
 hp=s.health
 f:Advance(.10,{})
 check("each Umbral Formation starts its own pulse after three seconds",s.health<hp)
 untilTime(f,3.90)
 hp=s.health
 f:Advance(.10,{})
 check("loading seals Heat Vent before the next tick",s.health>hp)
 s.raidHP=50
 p.x,p.y,p.destabilize=o.x,o.y,10
 f:Advance(1/60,{})
 check("Heroic cleanup has no Mythic Shuddering Tremor",o.dead and s.raidHP>50)
end
do
 local f=F.New(8)
 local s=f.state
 s.events,s.nextPulse={},math.huge
 local p,a=s.player,s.raid[9]
 p.ammo,a.ammo={expires=15,cannon=1},{expires=15,cannon=2}
 s.pools={{x=p.x,y=p.y,at=-4,cap=.08},{x=a.x,y=a.y,at=-4,cap=.08}}
 f:Advance(1/60,{})
 check("Miasma destroys both player and NPC cargo",s.volatilized==2 and not p.ammo and not a.ammo)
 s.pools={}
 for i=1,9 do
  untilTime(f,i-.10)
  local hp=s.raidHP
  f:Advance(.10,{})
  check("Volatile Detonation ticks for exactly 8 seconds, sample "..i,(s.raidHP<hp)==(i<=8))
 end
end
local bodyblock=F.New(41)
local bs=bodyblock.state
bs.events={}
bs.player.x,bs.player.y=0,.28
bs.player.ammo={cannon=1,expires=15}
for _,a in ipairs(bs.raid) do a.x,a.y=.40,.36 end
bs.raid[1].x,bs.raid[1].y=0,.04
bs.adds={{kind="wing",cast="force",x=0,y=-.04,z=2.1,hp=85,ends=0,target=bs.player,aim={x=0,y=.28},selfKick=true}}
check("Dark Force is intercepted, not kicked like Void Spit",not bodyblock:Kick() and bs.nextKick==0)
bodyblock:Advance(.12,{})
check("Dark Force is blocked by the first player instead of erupting on the marked carrier",
 bs.player.ammo and bs.volatilized==0 and bs.darkForceHits==1)

local amp=F.New(41)
local as=amp.state
as.events={}
local ac=as.cannons[1]
as.player.x,as.player.y=ac.x,ac.y
ac.mode,ac.plan="loaded","amp"
check("Titanshell fires a 20-second boss vulnerability",amp:Interact("amp") and as.ampUntil-as.time==20)
local base=as.bossHP
check("Titanshell gives 50 percent more player damage",amp:Damage() and abs(base-as.bossHP-.074*1.50)<1e-8)
as.time=20;local expired=as.bossHP
check("Titanshell no longer amplifies after 20 seconds",amp:Damage() and abs(expired-as.bossHP-.074)<1e-8)
local clean=F.New(41)
local cs=clean.state
cs.events={}
local cc=cs.cannons[1]
cs.player.x,cs.player.y=cc.x,cc.y
cc.mode,cc.plan="loaded","clear"
check("Realmbreaker gives the player a 12-second cleanup window",clean:Interact("clear") and cs.player.destabilize-cs.time==12)
for i,a in ipairs(cs.raid) do
 assert(a.destabilize-cs.time==12,"Realmbreaker must give Destabilize to raid member "..i)
end
check("Realmbreaker gives all NPCs Destabilize",true)
cs.nextPulse=math.huge
for i=2,14,2 do
 untilTime(clean,i-.10)
 local hp=cs.health
 clean:Advance(.10,{})
 check("Destabilize ticks every 2s through 12s, sample "..i,(cs.health<hp)==(i<=12))
end

do
 local f=F.New(41,"omega")
 untilTime(f,35.9)
 local wings={}
 for _,a in ipairs(f.state.adds) do if a.kind=="wing" then wings[#wings+1]=a end end
 check("two Winged Horrors start before the first Omega Beam",#wings==2 and wings[1].cast=="spit" and wings[2].cast=="spit")
 check("second Void Spit hits near 43.964s",abs(wings[2].ends-43.964)<.03)
 local g=F.New(8)
 local s=g.state
 s.events={};s.nextPulse=50;s.health=80
 s.dome={at=0,ends=10,x=s.player.x,y=s.player.y,r=.12}
 s.beam={next=0,ends=1,x=s.player.x+.25}
 g:Advance(1/60,{})
 check("Aegis takes 60 percent off a nonfrontal hit",abs(s.health-(80-16*.4+5.8/60))<.001)
 check("a distant boss remains unshielded",F.AegisMultiplier(s,s.boss)==1)
 local a={x=s.player.x,y=s.player.y,kind="wing",hp=85}
 s.adds={a}
 check("Aegis protects hostile adds inside it too",g:Damage() and abs(85-a.hp-13*.4)<.001)
 s.time=10
 check("shield expires even before the next simulation tick",F.AegisMultiplier(s,s.player)==1)
end
local control=F.New(41)
local ts=control.state
ts.events={}
local player=ts.player
local wing={kind="wing",x=player.x,y=player.y,z=2.1,hp=85,cast="spit",ends=.10,target=player,selfKick=true}
ts.adds={wing}
check("Winged Horror's Void Spit is interrupted without a projectile",control:Kick() and not wing.ends and #ts.darkForce==0)
wing.cast,wing.ends,wing.target="spit",.10,player
control:Advance(.12,{})
check("uncaught Void Spit leaves a 20s slow and periodic damage instead of an orb",player.spitUntil-ts.time>19 and player.spitTick>ts.time and #ts.darkForce==0)
local leap=F.New(19)
local ls=leap.state
ls.events={}
local lp=ls.player
lp.ammo={expires=15,cannon=1}
local bug={kind="bug",x=lp.x,y=lp.y,z=0,hp=35,cast="leap",ends=.10,target=lp,selfControl=true}
ls.adds={bug}
check("Stun cancels the Burrower's Leap without destroying the cargo",leap:Stun() and not bug.ends and lp.ammo)
bug.cast,bug.ends,bug.target,bug.stunned="leap",.10,lp,0
leap:Advance(.12,{})
check("uncaught Frantic Leap stuns the target and detonates that target's ammo",not lp.ammo and lp.stunnedUntil-ls.time>1.9 and ls.volatilized==1)

local oldX,oldY=lp.x,lp.y
leap:Advance(.10,{forward=1,jump=true})
check("a leap stun stops movement, jumping and attacks",lp.x==oldX and lp.y==oldY and lp.z==0 and not leap:Damage())
local spawn=F.New(41)
local ss=spawn.state
ss.events={{key="add",at=.1,index=1}}
ss.player.x,ss.player.y=0,-.7
ss.player.ammo={expires=15,cannon=1}
spawn:Advance(.10,{})
untilTime(spawn,1.65)
local seenLeap=false
for _,a in ipairs(ss.adds) do
 if a.cast=="leap" and a.target==ss.player and a.ends-ss.time>4 then seenLeap=true end
end
check("a spawned Burrower telegraphs Leap during a cargo window",seenLeap and spawn:Stun())
EL.WorldcoreSoloSpecs={}
assert(loadfile("EncounterLab/VixilathUI.lua"))("EncounterLab",EL)
local spec=EL.WorldcoreSoloSpecs.vixilath
do
 local f=F.New(1,"omega")
 untilTime(f,20.30)
 local s=f.state
 local c=s.cannons[2]
 local _,_,detail=spec.coach(s)
 check("runner sees the requested type at the cache",detail:find(F.names[c.plan],1,true))
 s.player.x,s.player.y=c.crate.x,c.crate.y
 assert(f:Interact("clear"))
 check("coach identifies the actual selected payload",spec.coach(s)==F.names.clear)
end
local title,action=spec.coach(ls)
check("the player sees why their ammo was lost after Leap",title=="Frantic Leap" and action:find("Stunned",1,true))
local found
for _,item in ipairs(spec.actions) do if item[1]=="stun" then found=true end end
check("the trainer exposes a separate Stun action",found)

local function run(seed,mode,chapter)
 local f=F.New(seed,chapter)
 local s=f.state
 if mode=="melee" then s.melee=true end
 local prev,seen=nil,{}
 local loaded,fired
 while s.time<442 and not s.result do
  local p=s.player
  local x,y=.17,.21
  if s.melee then x,y=.12,.48 end
  local override,task=nil,nil
   local staging=F.PlannedOperator(s)
   if staging then
    x,y=staging.crate.x,staging.crate.y
    if abs(p.x-x)>.04 and p.y>-.55 then y=p.y end
    override=true
   end
  if s.dome and (s.beam or s.time>s.dome.at and s.time-s.dome.at<15) and mode~="no-cover" then x,y=s.dome.x+.06,s.dome.y-.07;override=true end
  if not override then
   for _,c in ipairs(s.cannons) do
    if c.ownRunner and c.mode=="primed" and mode~="skip-cannon" then
     task=c
     if p.ammo then
      local g=F.CargoGoal(s,c,p);x,y=g.x,g.y
       if near(p,c,.115) and f:Interact("load") and c.ownGunner then loaded=s.time end
      if mode=="volatile" then
       for _,o in ipairs(s.crystals) do if not o.dead then x,y=o.x,o.y;break end end
      end
     else
      x,y=c.crate.x,c.crate.y
      if abs(p.x-x)>.04 and p.y>-.55 then y=p.y end
      if near(p,c.crate,.115) then f:Interact("get") end
     end
     break
    elseif c.ownGunner and c.mode=="loaded" and mode~="skip-cannon" then
     task=c;x,y=c.x,c.y
     if s.soak and s.soak.own and s.time<c.aimAt-3 then x,y=0,.41 end
     if near(p,c,.12) and s.time>=c.aimAt then
      if c.plan=="dome" and mode=="boss-shield" then f:Interact(c.plan,s.boss.x,s.boss.y)
       elseif f:Interact(c.plan) and c.ownRunner and c.plan=="dome" then fired=s.time end
     end
     break
    end
   end
   if not task and s.soak then
    if s.soak.own then x,y=0,.41 else x,y=s.soak.x,s.soak.y end
   end
   if not task and p.destabilize>s.time then
    for _,o in ipairs(s.crystals) do if not o.dead then x,y=o.x,o.y;break end end
   end
   if not task then
    for _,m in ipairs(s.marks) do
     if m.own then x,y=m.spot.x,m.spot.y;if mode=="edge" then x=.60 end;break end
    end
   end
   if mode=="no-cover" and s.beam then x,y=-.35,-.3 end
  end
  f:Advance(.10,movement(s,x,y))
  if mode~="low-dps" and s.time%1.8<1.40 then f:Damage() end
  if s.health<42 then f:Defensive() end
  if mode~="volatile" then f:Kick();f:Stun() end
  if s.lastMistake~=prev then
   local m=s.lastMistake
   if m then seen[m.key]=(seen[m.key] or 0)+1 end
   prev=m
  end
 end
 return f,seen,loaded,fired
end
for _,mode in ipairs({"ranged","melee"}) do
 local whole,_,carried,shot=run(4,mode,"pullOperator")
 check("Operator from pull participates in both Omegas, "..mode,
  whole.state.result=="won" and whole.state.omegaCount>=2 and whole.state.primes==4 and carried and shot and shot>=carried+20 and shot<F.Timeline.beam[2])
 local sim,_,loaded,fired=run(4,mode,"operator")
 local s=sim.state
 check("Heroic solo operator loads and fires Aegis before Omega, "..mode,
  s.result=="won" and loaded and fired and fired>=loaded+20 and fired<F.Timeline.beam[2])
end
local b=F.New(2,"omega");untilTime(b,20.30)
check("first priming opens both caches before Omega",b.state.cannons[1].mode=="primed" and b.state.cannons[2].cache)
local p=b.state.player;local c=b.state.cannons[1]
p.x,p.y=c.crate.x,c.crate.y
check("runner physically takes matching crate",b:Interact("get") and p.ammo.cannon==1)
p.x,p.y=c.x,c.y
check("load consumes crate and locks same operator for 20 seconds",b:Interact("load") and not p.ammo and c.mode=="loaded" and not b:Interact("dome"))
untilTime(b,45)
check("NPC gunner can fire on a prepared lane or objective expires",c.mode=="spent" or c.mode=="expired")
local f=F.New(3)
f.state.cannons[1].mode="loaded";f.state.cannons[1].previous="dome"
f.state.player.x,f.state.player.y=f.state.cannons[1].x,f.state.cannons[1].y
local ok,why=f:Interact("dome")
check("same cannon cannot repeat the last shell",not ok and why=="repeat")
do
 local s=run(25911,"melee").state
 check("melee can leave for ammo, fire both cycles and return before the third Omega",
  s.result=="won" and s.omegaCount==2 and s.cannonShots==8 and s.playerShotsByCannon==2 and s.shatters>=3 and s.soaksDone>=6)
end
local modes={"skip-cannon","skip-cannon","no-cover","no-cover","boss-shield","volatile","edge","edge","low-dps","low-dps"}
local clear,fails=0,0
local first,last=math.huge,0
for i=1,50 do
 local mode=i<=40 and "standard" or modes[i-40]
 local seed=25709+i*101
 if mode=="boss-shield" then while seed%4~=0 do seed=seed+1 end end
 local trial,h=run(seed,mode)
 local s=trial.state;local success
 if mode=="standard" then
  success=s.result=="won" and s.omegaCount>=2 and s.cannonShots>=6 and s.shatters>=3 and s.playerShotsByCannon>=1 and s.soaksDone>=6
  if success then clear=clear+1;first=math.min(first,s.time);last=math.max(last,s.time) end
 elseif mode=="skip-cannon" then success=(h.prime or 0)>0
 elseif mode=="no-cover" then success=(h.beam or 0)>0
 elseif mode=="boss-shield" then success=(h.dome or 0)>0
 elseif mode=="volatile" then success=(h.volatile or 0)>0
 elseif mode=="edge" then success=(h.fall or 0)>0
 elseif mode=="low-dps" then success=s.result=="failed" and s.bossHP>0 end
 if not success then fails=fails+1 end
 print(("%02d %s %s %.1fs HP %.1f%% omega %d cannon %d player cannon %d clear %d soak %d volatile %d reason %s"):format(
  i,mode,success and "PASS" or "FAIL",s.time,s.bossHP,s.omegaCount,s.cannonShots,s.playerShotsByCannon,s.shatters,s.soaksDone,s.volatilized,tostring(s.failKey)))
end
print(("VIXILATH 50 PULLS: %d full-pull KOs (%.1f–%.1fs), 10 deliberate failure runs, %d test failures"):format(clear,first,last,fails))
assert(fails==0,"Vixilath 50-pull gate failed")
