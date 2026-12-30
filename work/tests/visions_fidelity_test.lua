local root=(arg and arg[1] or "EncounterLab").."/"
local EL={WorldcoreSoloSpecs={},UI={}}
for _,name in ipairs({"Simulation","WorldcoreMelee","WorldcoreArt","GemellusFight","GemellusUI","OracleFight","OracleUI"}) do
 assert(loadfile(root..name..".lua"))("EncounterLab",EL)
end
local G,O=EL.GemellusFight,EL.OracleFight
local fails=0
local function test(label,fn)
 local ok,err=pcall(fn)
 print((ok and "PASS " or "FAIL ")..label..(ok and "" or " "..err))
 if not ok then fails=fails+1 end
end
local function tick(f,n)
 for i=1,n do f:Advance(.10,{}) end
end
local function d(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
for _,de in ipairs({true,false}) do
 local lang=de and "deDE" or "enUS"
 GetLocale=function() return lang end
 local coach=EL.WorldcoreSoloSpecs.gemellus.coach
 test(lang.." empowered Gravity warns before it moves the player",function()
  local f=G.New(3);local s=f.state
  s.events={{key="gravity",at=2}}
  assert(coach(s)~=G.names.gravity)
  s.shattered.swarm=true
  local name,action,detail=coach(s)
  assert(name==G.names.gravity and action:find(de and "innen" or "inward"))
  assert(detail:find(de and "Gegenlaufen" or "running") and detail:find(de and "Platz" or "room"))
  tick(f,21)
  assert(#s.pulses==1 and select(3,coach(s)):find(de and "Gegenlaufen" or "running"))
  s.pulses[2]={empowered=false};s.markers={{key="sear",from=s.player}}
  assert(select(2,coach(s)):find(de and "zwischen" or "between"))
  s.markers={{key="rip",from=s.player}}
  assert(coach(s)==G.names.rip)
 end)
 test(lang.." live star adds drive the kick, double stack and burn calls",function()
  local f=G.New(4,"pair");local s=f.state
  s.events={};s.constellation={name="pair",ends=s.time+20}
  s.adds={{role="major",hp=10},{role="major",hp=10},{role="minor",hp=0}}
  local _,action,detail=coach(s)
  assert(action:find(de and "beide" or "both") and not detail:find("Minoris"))
  s.adds[2].hp=0
  assert(not select(2,coach(s)):find(de and "beide" or "both"))
  s.adds[1].hp=0;tick(f,1)
  assert(s.shatterCount==3 and select(2,coach(s)):find("60%%"))
  s=G.New(1).state;s.constellation={name="invaders"}
  local a={x=0,y=-.4,hp=4,role="minor"}
  s.adds={a}
  _,action,detail=coach(s)
  assert(action:find("Minoris") and detail:lower():find("cleav"))
  a.ends=2
  assert(select(2,coach(s)):find(de and "Unterbrich" or "Interrupt"))
 end)
 test(lang.." two-stack checkpoint calls the gap before the first of two pushes",function()
  local f=G.New(4,"pair");local s=f.state
  for i=1,170 do
   local q=s.proliferate and s.proliferate.goal
   local c={}
   if q and d(s.player,q)>.015^2 then
    c.yaw=math.atan2(q.y-s.player.y,q.x-s.player.x);c.forward=1
   end
   f:Advance(.10,c)
   if #s.pulses>0 then break end
  end
  assert(s.constellation and s.constellation.name=="pair" and #s.pulses==1 and s.pulses[1].push==0)
  assert(select(2,coach(s)):find(de and "zwischen" or "between"))
 end)
end
test("Cleave reaches only living, clustered star adds within the attacker's range",function()
 for _,melee in ipairs({false,true}) do
  local f=G.New(4);local s=f.state
  s.melee=melee;s.player.x,s.player.y=0,0
  local edge=melee and 6/G.scale or .86
  local a,b,c,e={role="minor",hp=25,x=edge-.1,y=0},{role="minor",hp=25,x=edge-.05,y=0},
   {role="minor",hp=25,x=edge+.01,y=0},{role="minor",hp=25,x=-edge+.01,y=0}
  s.adds={a,b,c,e}
  assert(f:Damage() and a.hp==13 and b.hp<25 and b.hp>13 and c.hp==25 and e.hp==25)
  s.nextShot=0;b.hp=1;b.ends=2
  assert(f:Damage() and b.hp==0 and not b.ends and b.deadAt==s.time)
 end
end)
local function sear()
 local f=G.New(1)
 local s=f.state
 s.nextDust=90;s.events={}
 s.markers={{key="sear",from=s.player,r=6/G.scale,at=1,ends=7}}
 return f,s,s.raid[8]
end
test("Sear opens a lane around the trainee and NPCs resume their positions",function()
 local f,s,a=sear()
 s.player.x,s.player.y=a.x,a.y
 tick(f,11)
 assert(d(a,s.player)>(6/G.scale)^2 and not s.lastMistake)
 tick(f,70)
 assert(#s.markers==0 and d(a,s.player)<.02^2)
end)
test("A moving Sear hits nearby allies only on the damage beat",function()
 local f,s,a=sear()
 s.player.x,s.player.y=0,0
 tick(f,9)
 s.player.x,s.player.y=a.x,a.y
 f:Advance(.05,{})
 assert(s.raidHP==100 and not s.lastMistake)
 f:Advance(.10,{})
 assert(s.raidHP<100 and s.lastMistake and s.lastMistake.detail=="splash")
 local hp=s.raidHP
 f:Advance(.1,{})
 assert(s.raidHP>hp and #s.zones==0)
end)
test("A raider sidesteps a moving Sear instead of running through its center",function()
 local f,s,a=sear()
 s.player.x,s.player.y=a.x*.83,a.y*.83
 tick(f,4)
 assert(math.abs(a.x*s.player.y-a.y*s.player.x)>.02)
end)
test("Marked NPCs take distinct lanes even when the trainee is clear",function()
 local f=G.New(1);local s=f.state
 s.events={{key="sear",at=0}}
 tick(f,12)
 for _,m in ipairs(s.markers) do
  if m.from~=s.player then
   assert(m.x*m.x+m.y*m.y>.5^2)
   for _,a in ipairs(s.raid) do assert(a==m.from or d(a,m)>m.r^2) end
  end
 end
end)
test("A full raid hit takes the same six HP per body as a clipped trainee",function()
 local f,s=sear()
 s.markers[1].at=.01;s.raidHP=80
 for _,a in ipairs(s.raid) do a.x,a.y=s.player.x,s.player.y end
 f:Advance(1/60,{})
 assert(math.abs(s.raidHP-(74+3.8/60))<1e-8)
end)
test("Simultaneous Minoris casts spread across available targets before repeating",function()
 local f=G.New(1);local s=f.state
 s.events={}
 for i=1,4 do s.adds[i]={id=i,x=0,y=0,hp=15,ends=.01,role="minor"} end
 tick(f,1)
 local seen={}
 assert(#s.markers==8)
 for _,m in ipairs(s.markers) do
  assert(not seen[m.from],"one unit took multiple concurrent cast assignments")
  seen[m.from]=true
 end
end)
test("An empowered push draws allies inward before the hit",function()
 local f=G.New(1);local s=f.state
 s.shattered.swarm=true;s.events={{key="gravity",at=0}}
 local a=s.raid[7]
 local start=d(a,s.boss)
 tick(f,4)
 assert(d(a,s.boss)<start-.04)
end)
test("A late Sear never overrides assigned Proliferate locations",function()
 local f,s=sear()
 s.events={{key="stars",i=1,at=0}}
 tick(f,30)
 for i,a in ipairs(s.raid) do assert(d(a,s.proliferate.goals[i+1])<.01^2) end
end)
test("Healers triage the three spirits and move on after a save",function()
 local f=O.New(6,"arator");local s=f.state
 tick(f,57)
 local busy,count={},0
 for _,a in ipairs(s.adds) do
  if a.healer then
   assert(not busy[a.healer] and a.healer.role=="healer" and a.hp>1)
   busy[a.healer]=true;count=count+1
  end
 end
 assert(count==2)
 tick(f,48)
 assert(s.memoriesSaved==3 and not s.controlLoss)
end)
test("No healing is invented when both NPC healers are out of range",function()
 local f=O.New(6,"arator");local s=f.state
 s.events={}
 local a={id=1,x=0,y=-.86,role="memory",hp=1,born=-2,heal=0}
 s.adds={a}
 for i=3,4 do s.raid[i].x,s.raid[i].y=0,.89 end
 tick(f,1)
 assert(not a.healer and a.hp==1)
end)
test("Arator's golden wedges reach the far rim but spare the adjacent lane",function()
 local function wedge(x,y)
  local f=O.New(2,"arator");local s=f.state
  s.player.x,s.player.y=x,y
  s.events={{key="waves",at=.01}}
  tick(f,25)
  return s.lastMistake
 end
 local hit=wedge(0,-.94)
 assert(hit and hit.key=="waves" and not wedge(.94,0))
end)
test("Overlap highlights the moving stack, then the raid clears the lingering mist",function()
 local f=O.New(6,"final");local s=f.state
 s.events={{key="mind",at=0},{key="beam",at=.5}}
 tick(f,10)
 for _,de in ipairs({true,false}) do
  GetLocale=function() return de and "deDE" or "enUS" end
  local _,action,detail=EL.WorldcoreSoloSpecs.oracle.coach(s)
  assert(action:find(de and "Tank" or "tank") and detail:find(de and "Strahl" or "beam"))
 end
 for i=1,51 do
  s.player.x,s.player.y=s.mind.x,s.mind.y
  f:Advance(.1,{})
 end
 assert(s.mindSoaks==1)
 local z=s.zones[1];assert(z.key=="mist")
 tick(f,80)
 for _,a in ipairs(s.raid) do assert(d(z,a)>z.r^2) end
end)
test("Mind Crush with no sweep still requires the tank to leave Void Mist",function()
 local f=O.New(2,"final");local s=f.state
 s.events={{key="mind",at=0}}
 tick(f,80)
 local z=s.zones[1]
 for _,a in ipairs(s.raid) do assert(d(z,a)>z.r^2) end
 tick(f,45)
 assert(d(z,s.boss)>(z.r+.12)^2,"the tank must take the boss clear of the last soak")
 assert(d(s.boss,{x=0,y=0})<.30^2)
end)
test("A sweep delays repositioning, then the boss moves away from an off-center soak",function()
 local f=O.New(2,"final");local s=f.state
 s.boss.x,s.boss.y=-.085,-.224
 s.beam={start=0,active=0,ends=1,base=0,dir=1}
 local m={key="mind",x=-.117,y=.014,r=8/O.scale,ends=.05}
 s.dangers={m};s.events={};s.mind=m
 local prior=d(s.boss,m)
 tick(f,8)
 assert(d(s.boss,m)==prior)
 for i=1,26 do
  tick(f,1)
  local now=d(s.boss,m)
  assert(now>=prior,"boss turned into the pool")
  prior=now
 end
 assert(prior>(m.r+.1)^2)
end)
test("A second player does not speed up a Heroic rift",function()
 local function close(double)
  local f=O.New(6);local s=f.state
  local r={x=0,y=0,n=1,mass=.59,r=.08,active=0,own=not double}
  s.rifts={r};s.events={}
  s.player.x,s.player.y=0,0
  s.raid[4].x,s.raid[4].y=0,0
  tick(f,14)
  return r.mass
 end
 assert(math.abs(close(false)-close(true))<1e-8)
end)
test("Void Mist prompts an immediate exit in both languages before silence",function()
 local f=O.New(2,"final");local s=f.state
 s.events={{key="mind",at=0}}
 tick(f,60)
 s.player.x,s.player.y=s.mind.x,s.mind.y
 tick(f,1)
 for _,de in ipairs({true,false}) do
  GetLocale=function() return de and "deDE" or "enUS" end
  local title,action=EL.WorldcoreSoloSpecs.oracle.coach(s)
  assert(s.mistSilence==0 and title=="Void Mist" and action:find(de and "Raus" or "Leave"))
  s.player.x,s.player.y=-.7,-.4
  assert(EL.WorldcoreSoloSpecs.oracle.coach(s)~="Void Mist")
  s.player.x,s.player.y=s.zones[1].x,s.zones[1].y
 end
end)

-- Exercise real scene geometry without asking the client for any models.
local function noOp() end
local function node()
 return {Show=noOp,Hide=noOp,SetTexture=noOp,SetColorTexture=noOp,SetVertexColor=noOp,SetBlendMode=noOp,
  SetAlpha=noOp,SetPoint=noOp,SetSize=noOp,SetTexCoord=noOp,SetLightAmbientColor=noOp,SetLightDiffuseColor=noOp,
  CreateTexture=function(_,_,layer) local t=node();t.layer=layer;return t end}
end
local lines,quads,scenery={},{},{}
EL.WorldcoreProjection={line=node,quad=node,ringPool=node,ring=noOp,figure=noOp,hideActor=noOp,pin=noOp,
 hideRing=noOp,hideSurface=noOp,groundPatch=noOp,
 surface=function() return {tex=node(),split={node(),node()}} end,
 projected=function(_,tex,...)
  local dst=tex.layer=="BACKGROUND" and scenery or quads
  dst[#dst+1]={...}
 end,
 wave=function(_,_,...) lines[#lines+1]={...} end}
local function scene(name)
 assert(loadfile(root..name..".lua"))("EncounterLab",EL)
 return setmetatable({frame=node(),floorLayer=node(),ground=node(),overlay=node(),
  board={GetWidth=function() return 800 end,GetHeight=function() return 500 end},
  cx=0,cy=-32,cz=16,fx=0,fy=1,fz=0,rx=1,ry=0,
  ConfigureCamera=function() return true end,bands={},tiles={},sectors={},rings={},discs={},
  labels={},lines={},adds={},raid={},bosses={},sparks={}},EL[name])
end
test("Each projected Waves of Agony sector ends at the actual circular boundary",function()
 local f=O.New(2,"arator");f.state.events={{key="waves",at=.01}}
 tick(f,1)
 local draw=scene("OracleScene")
 assert(draw:Draw(f.state,{}))
 assert(#scenery>0 and #scenery<=12)
 assert(#quads==12)
 for _,q in ipairs(quads) do
  for _,j in ipairs({4,10}) do assert(math.abs(q[j]^2+q[j+1]^2-(O.scale*.943)^2)<1e-6) end
 end
end)
test("Two From One uses a single bright link between its two star cores",function()
 local s=G.New(4).state
 s.stars={{x=0,y=-.3,size=5},{x=0,y=.3,size=6}};s.starUntil=6
 lines={}
 assert(scene("GemellusScene"):Draw(s,{}))
 assert(#lines==1 and lines[1][2]*lines[1][5]<0)
end)
assert(fails==0,fails.." failed")
