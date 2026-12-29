io.stdout:setvbuf("no")
local EL={}
assert(loadfile("EncounterLab/WorldcoreMelee.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/Simulation.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/EccutusFight.lua"))("EncounterLab",EL)
EL.WorldcoreSoloSpecs={}
assert(loadfile("EncounterLab/EccutusUI.lua"))("EncounterLab",EL)
local spec=EL.WorldcoreSoloSpecs.eccutus
local F=EL.EccutusFight
local sqrt,abs,cos,sin,pi=math.sqrt,math.abs,math.cos,math.sin,math.pi
local function len(x,y)return sqrt(x*x+y*y)end
local function untilTime(f,t,c) while f.state.time<t-.00001 and not f.state.result do f:Advance(.10,c) end end
local function check(name,b) assert(b,name);print("PASS "..name) end
do
 local f=F.New(2,"forge")
 local s=f.state
 if not s.forge then untilTime(f,F.forgeAt[1]+.05) end
 local e=assert(s.forge)
 check("Range POV: forge training hands off at eight stacks, not ten",
    F.beamSwapStacks==8 and e.swapAt-e.start>=8.6 and e.swapAt-e.start<9.5)
end
local function tactics(s,mode)
 local p=s.player
 local x,y=.12,-.38
 if s.melee then x,y=s.boss.x+.12,s.boss.y-.18 end
 if s.matrixCast then
  local m=s.matrixCast
  local goal=m.cells[m.own][3]
  if mode~="drop" then x,y=goal.x,goal.y end
 elseif s.weapon then
  local q=s.weapon
  if q.kind=="staff" then
   if q.locked and q.center and mode~="staff" then
    local dx,dy=p.x-q.center.x,p.y-q.center.y
    local d=len(dx,dy)
    if d<.01 then dx,dy,d=0,-1,1 end
    x,y=q.center.x+dx/d*.29,q.center.y+dy/d*.29
   elseif q.own and mode~="staff" then x,y=q.goal.x,q.goal.y
   elseif q.own then x,y=q.station.x,q.station.y end
  elseif q.own and mode==q.kind then x,y=.12,-.79
  elseif q.own and not q.decoy then x,y=q.goal.x,q.goal.y end
 elseif s.hammer then
  local a=s.hammer.yaw+pi/2
  local r=s.melee and .25 or .37
  x,y=s.boss.x+cos(a)*r,s.boss.y+sin(a)*r
 elseif s.forge and s.forge.enabled then
  local f=s.forge
  local l=f.cover
  local t=.27
  if mode~="forge" and (s.time<f.swapAt or mode=="stacks") then x,y=l.a.x+(l.b.x-l.a.x)*t,l.a.y+(l.b.y-l.a.y)*t
  elseif s.melee then x,y=.02,.50
  else x,y=l.a.x+(l.b.x-l.a.x)*t+(f.own==1 and .18 or -.18),l.a.y+(l.b.y-l.a.y)*t end
 elseif s.wall then
  x,y=.12,s.wall.dir*.74
 end
 local d=len(p.x-x,p.y-y)
 return {yaw=math.atan2(y-p.y,x-p.x),forward=d>.013 and math.min(1,d/.023) or 0}
end
local function pull(seed,mode,limit,checkpoint)
 local f=F.New(seed,checkpoint)
 local s=f.state
 if mode=="melee" then s.melee=true end
 local seen,previous={}
 while s.time<(limit or 464) and not s.result do
  f:Advance(.10,tactics(s,mode))
  if mode~="no-dps" and s.time%1.8<1.46 then f:Damage() end
  if s.health<47 then f:Defensive() end
  if s.lastMistake~=previous then
   local m=s.lastMistake
   if m then seen[m.key]=(seen[m.key] or 0)+1 end
   previous=m
  end
 end
 return f,seen
end
for _,mode in ipairs({"ranged","melee"}) do
 local whole=pull(13,mode,463,"pull4").state
 check("Four tethers after Blade and Arrow from pull with "..mode,
    whole.result=="won" and whole.fourTethers and whole.weaponHits.blade and whole.weaponHits.arrow and whole.weaponHits.staff)
 local sim=pull(13,mode,463,"staff4")
 local s=sim.state
 check("Four tethers into the final Forge with "..mode,
    s.fourTethers and s.result=="won" and (s.weaponHits.staff or 0)>0)
end
local f=F.New(2)
untilTime(f,11)
check("Titanic Matrices warn for eight seconds",f.state.matrixCast and abs(f.state.matrixCast.ends-f.state.matrixCast.start-8)<.001)
untilTime(f,18.1)
check("matrices are physically spawned and mitigate boss damage",f.state.matrixCount==9 and #f.state.matrices==9)
local a=F.New(1,"arrow");local b=F.New(2,"staff");local c=F.New(3,"forge")
check("third phase, second phase and forge startpoints resume the timed pull",a.state.phase==2 and b.state.phase==3 and c.state.time>114)
untilTime(c,117.1)
check("forge startpoint produces four physical interception segments",c.state.forge and #c.state.forge.lanes==4 and c.state.forge.enabled)
do
 local f=F.New(41)
 local s=f.state
 s.events={}
 local hp=s.bossHP
 assert(f:Damage())
 local hit=hp-s.bossHP
 hp=s.bossHP
 f:Advance(1/60,{})
 local npc=hp-s.bossHP
 s.forge=c.state.forge
 s.time=c.state.time
 hp=s.bossHP
 assert(f:Damage())
 check("Forge Order increases player damage by 20 percent",abs(hp-s.bossHP-hit*1.20)<1e-8)
 hp=s.bossHP
 f:Advance(1/60,{})
 check("Forge Order also increases raid damage by 20 percent",abs(hp-s.bossHP-npc*1.20)<1e-8)
end
local field=F.New(41)
untilTime(field,56.5)
local fs=field.state
local w=fs.wall
check("Containment has three staggered sections",w and w.segments and #w.segments==3)
local a,b,y=F.WallSpan(fs,w,2)
local leftA,leftB,leftY=F.WallSpan(fs,w,1)
local rightA,rightB,rightY=F.WallSpan(fs,w,3)
check("wall sections have open gaps and different sweep positions",leftA<leftB and leftB<a and b<rightA and rightA<rightB and leftY~=y and rightY~=y)
local previously=fs.player.slowUntil
fs.player.x,fs.player.y=(b+rightA)/2,y
field:Advance(1/60,{})
check("a player in the gap does not get the wall slow",fs.player.slowUntil==previously)
fs.player.x,fs.player.y=0,F.WallPosition(w,fs.time+1/60,2)
field:Advance(1/60,{})
check("contact with a visible panel applies Containment slow",fs.player.slowUntil>fs.time and fs.lastMistake.key=="wall")
check("the Containment stop teaches the gap and slow",fs.lastMistake.detail=="wall"
 and spec.why(fs.lastMistake.detail):find("gap",1,true)
 and spec.why(fs.lastMistake.detail):find("slow",1,true))
do
 local move,speed=EL.Simulation.MoveAvatar
 EL.Simulation.MoveAvatar=function(...) speed=select(7,...);return move(...) end
 field:Advance(1/60,{})
 EL.Simulation.MoveAvatar=move
 check("Containment slows movement by 90 percent for 15 seconds",
  speed==.10 and abs(fs.player.slowUntil-fs.time-15)<.02)
 fs.nextPulse,fs.static,fs.health=math.huge,nil,48
 for i=1,60 do
  fs.player.x,fs.player.y=0,F.WallPosition(w,fs.time+1/60,2)
  field:Advance(1/60,{})
 end
 check("staying in a Containment panel deals damage again after one second",fs.health<48)
end
local lens=F.New(41)
untilTime(lens,106.75)
local ls=lens.state
local lensA,lensB,lensY=F.WallSpan(ls,ls.lens,1)
check("Lens Flare is still a continuous separate sweep",not ls.lens.segments and lensA<-.50 and lensB>.50)
ls.player.x,ls.player.y=.33,lensY
ls.raid[1].x,ls.raid[1].y=ls.player.x+.26,lensY+.06
local lensSlow=ls.player.slowUntil
local hudName,hudAction,hudDetail=spec.coach(ls)
lens:Advance(1/60,{})
check("the Containment gap is not safe against Lens Flare",ls.lastMistake and ls.lastMistake.key=="lens")
check("Lens contact leaves slow unchanged",ls.player.slowUntil==lensSlow)
local why=spec.why(ls.lastMistake.detail or ls.lastMistake.key)
check("the Lens stop teaches the continuous sweep and matrix priority",ls.lastMistake.detail=="lens"
 and why:find("no gaps",1,true) and why:find("matrices",1,true) and not why:find("slow",1,true))
check("the live Lens coach teaches the same rules",hudName==F.names.lens
 and hudAction:find("matrices",1,true) and hudDetail:find("no gaps",1,true))
GetLocale=function() return "deDE" end
check("the German Lens stop teaches the same rules",spec.why("lens"):find("keine L",1,true)
 and spec.why("lens"):find("Matrizen",1,true))
GetLocale=nil
do
 local f=F.New(41)
 untilTime(f,106.75)
 local s=f.state
 s.events,s.nextPulse,s.matrices,s.lastMistake={},math.huge,{},nil
 local p=s.player
 p.x,p.y=0,F.WallPosition(s.lens,s.time+1/60,1)
 for _,a in ipairs(s.raid) do a.x,a.y=.35,p.y+.10 end
 local hp=s.health
 f:Advance(1/60,{})
 check("crossing alone costs health but avoids the eight-yard splash mistake",s.health<hp and not s.lastMistake)
 s.raid[1].lens=nil
 s.raid[1].x,s.raid[1].y=p.x+7/F.scale,F.WallPosition(s.lens,s.time+1/60,1)
 hp=s.health
 f:Advance(1/60,{})
 check("a nearby teammate crossing Lens Flare splashes the player",s.health<hp-10 and s.lastMistake.key=="lens")
end

do
 local f=F.New(2)
 local s=f.state
 untilTime(f,11)
 local m=assert(s.matrixCast)
 s.player.x,s.player.y=.91,0
 local x,y=F.MatrixPosition(m,m.own,3)
 local u,v=F.MatrixPosition(m,m.own,1)
 check("player matrix follows the bearer up to the edge, static matrices stay put",
  abs(x-.86)<1e-6 and y==0 and u==m.cells[m.own][1].x and v==m.cells[m.own][1].y)
 untilTime(f,18.1)
 check("the impact matches the live preview",abs(s.matrices[3*m.own].x-x)<1e-6)
end
local function dispelTrial(dodge)
 local f=F.New(2)
 local s=f.state;s.skipOwn[1]=0
 untilTime(f,26.2)
 local q=assert(s.weapon)
 s.player.x,s.player.y=q.goal.x,q.goal.y
 untilTime(f,30.7)
 assert(q.decoy)
 if dodge then s.player.x=s.player.x+.12 end
 untilTime(f,31.8)
 return s.lastMistake and s.lastMistake.detail=="decoy"
end
check("a dispel locks aim but does not immunize the stationary target",dispelTrial(false) and not dispelTrial(true))
local arrow=F.New(41,"arrow")
untilTime(arrow,F.phaseAt[2]+26.1)
local aq=assert(arrow.state.weapon)
check("Arrow marks last 10 seconds without changing the logged impact",
 abs(aq.ends-aq.start-10)<.001 and abs(aq.ends-F.phaseAt[2]-30.5)<.03)
check("Arrow uses a single ordered ricochet through the marks",
 aq.kind=="arrow" and aq.lines[1].a==aq.origin and
 aq.lines[2].a==aq.lines[1].owner and aq.lines[3].a==aq.lines[2].owner)
local staffFormation=F.New(41,"staff")
untilTime(staffFormation,F.phaseAt[3]+26.1)
local formation=assert(staffFormation.state.weapon)
check("Staff teaches a balanced spread outside the surge before lock",
 formation.kind=="staff" and formation.station and formation.own and
 len(formation.goal.x-formation.station.x,formation.goal.y-formation.station.y)>formation.r)

local rot=F.New(41)
untilTime(rot,106.75)
local rs=rot.state
rs.events,rs.static,rs.nextPulse={},nil,math.huge
rs.matrices={{x=0,y=F.WallPosition(rs.lens,rs.time+1/60,1),alive=true}}
rs.player.y=.75
rot:Advance(1/60,{})
check("A surviving Matrix detonates and starts a distinct 2-second raidwide DoT",
 rs.detonated>0 and rs.nextObliteration and abs(rs.nextObliteration-rs.time-2)<.04)
untilTime(rot,rs.nextObliteration-.12)
local beforeRot=rs.raidHP
untilTime(rot,rs.nextObliteration+.03)
check("Matrix Detonation keeps hurting the raid after the sweep moves on",rs.raidHP<beforeRot)

do
 local s=staffFormation.state
 s.nextPulse,s.static,s.health=math.huge,nil,63
 untilTime(staffFormation,formation.start+.94)
 local before=s.health
 staffFormation:Advance(.12,{})
 check("Cynosure Staff hurts its tethered target during setup",s.health<before)
 s.player.x,s.player.y=0,.13
 formation.center,formation.locked,formation.ends={x=0,y=.13},true,s.time
 before=s.health
 staffFormation:Advance(1/60,{})
 check("Staff impact hits inside but leaves no Mythic DoT on Heroic",
  s.health<before-30 and not s.player.staffUntil and not s.player.staffTick)
 check("Heroic disarms do not spawn Mythic Stellar Shrapnel",s.cleared>0 and (not s.shards or #s.shards==0))
end
for _,mode in ipairs({"standard","melee"}) do
 local final=pull(18302,mode,nil,"lastForge").state
 check("Final Forge checkpoint can be killed as "..mode,final.result=="won" and final.playerBeam>=6)
end
do
 local s=pull(18302,"melee").state
 check("melee returns after beam duty and clears all three weapons before Final Forge",
  s.result=="won" and s.phase==3 and s.hammers==6 and s.playerBeam>=16 and s.detonated==0)
end
local fails,clears,total=0,0,0
local earliest,latest=math.huge,0
local counts={}
local modeList={"blade","arrow","staff","drop","stacks","forge","no-dps","no-dps","staff","blade"}
for i=1,50 do
 local mode=i<=40 and "standard" or modeList[i-40]
 local seed=17731+i*571
 if mode=="blade" or mode=="arrow" then
  local stage=mode=="blade" and 1 or 2
  while F.New(seed).state.skipOwn[stage]==1 do seed=seed+1 end
 end
 local f,h=pull(seed,mode)
 local s=f.state
 local ok
 if mode=="standard" then
  ok=s.result=="won" and s.phase==3 and s.hammers>=6 and (s.weaponHits.blade or 0)>=4 and (s.weaponHits.arrow or 0)>=4 and (s.weaponHits.staff or 0)>=1 and s.playerBeam>=6
  if ok then clears=clears+1;earliest=math.min(earliest,s.time);latest=math.max(latest,s.time) end
 elseif mode=="no-dps" then ok=s.result=="failed" and s.bossHP>0 and s.phase==3
 elseif mode=="drop" then ok=(h.matrix or 0)>0
 elseif mode=="stacks" then ok=(h.beam or 0)>0
 else ok=(h[mode] or 0)>0 end
 if not ok then fails=fails+1 end
 total=total+1;counts[mode]=(counts[mode] or 0)+1
 print(("%02d %s %s %.1fs HP %.1f%% phase %d blade %d arrow %d staff %d hammers %d beam %d det %d reason %s"):format(
  i,mode,ok and "PASS" or "FAIL",s.time,s.bossHP,s.phase,s.weaponHits.blade or 0,s.weaponHits.arrow or 0,s.weaponHits.staff or 0,s.hammers,s.playerBeam,s.detonated,tostring(s.failKey)))
end
print(("ECCUTUS %d PULLS: %d full-pull KOs (%.1f-%.1fs), %d deliberately failed mechanics/low-DPS scenarios, %d test failures"):format(total,clears,earliest,latest,total-counts.standard,fails))
assert(total==50 and fails==0,"Eccutus pull gate failed")

