io.stdout:setvbuf("no")
local EL={}
assert(loadfile("EncounterLab/Simulation.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/XalatathFight.lua"))("EncounterLab",EL)
local F=EL.XalatathFight
local sqrt,abs,cos,sin,pi=math.sqrt,math.abs,math.cos,math.sin,math.pi
local function xy(x,y) return {x=x,y=y} end
local center=xy(0,0)
local function d(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
local function ang(a,b) return math.atan2(a.y-b.y,a.x-b.x) end
local function diff(a,b) return (a-b+pi)%(2*pi)-pi end
local function near(a,b,r) return d(a,b)<r*r end
local function at(a,r,b) b=b or center;return xy(b.x+cos(a)*r,b.y+sin(a)*r) end
local function move(p,q)
 local k=sqrt(d(p,q))
 return {yaw=ang(q,p),forward=k>.017 and math.min(1,k/.027) or 0}
end
local function hitline(p,a,b,r)
 local x,y=b.x-a.x,b.y-a.y
 local k=math.max(0,math.min(1,((p.x-a.x)*x+(p.y-a.y)*y)/(x*x+y*y)))
 return d(p,xy(a.x+x*k,a.y+y*k))<r*r
end
local function aimOrbit(s,wantSame)
 local p=s.player
 local z=s.orbitOwn
 local o=z.orbit
 local x=F.OrbitXY(o,s.time+.24)
 local best,chosen
 for _,a in ipairs(s.orbits) do
  if not a.done and a.target~=p and ((a.tone==o.tone)==wantSame) then
   local r=F.OrbitXY(a,s.time+.24)
   local q=xy(p.x+r.x-x.x,p.y+r.y-x.y)
   local k=d(q,p)
   if not best or k<best then best,chosen=k,q end
  end
 end
 return chosen
end
local function safeSpot(s)
 local p,t=s.player,s.time
 local function score(q)
  local v=d(q,xy(.05,-.38))+.75*d(q,p)
  for _,m in ipairs(s.marks) do
   if m.key=="cone" and m.real and near(q,m,m.r) and abs(diff(ang(q,m),m.dir))<m.width+.11 then v=v+1.6 end
   if m.a and hitline(q,m.a,m.b,m.r+.055) then v=v+1.45 end
   if m.target and m.target~=p and near(q,m,m.r+.075) then v=v+2.10 end
  end
  for _,m in ipairs(s.zones) do
   if m.a and hitline(q,m.a,m.b,m.r+.03) then v=v+1.3 end
  end
  return v
 end
 local aim,best=p,score(p)
 for _,r in ipairs({.34,.53,.70,.85}) do for j=1,16 do
  local q=at(j*pi/8,r)
  local v=score(q)
  if v<best then best,aim=v,q end
 end end
 return aim
end
local function tactics(s,mode)
 local p,t=s.player,s.time
 if s.fear then
  if mode=="fear" then return move(p,at(ang(p,s.fear),.44,s.fear)) end
  return {yaw=ang(s.fear,p),forward=0}
 end
 if s.phase==2 and not p.subrealm then return move(p,mode=="gate" and s.gates[3-s.gateIndex] or s.gates[s.gateIndex]) end
 if s.crescent then
  return move(p,mode=="crescent" and at(s.crescent.dir+pi,.72) or s.crescent.spot)
 end
 if s.black then
  local q=s.black
  if mode=="maw" then return move(p,q) end
  local best,target
  for _,a in ipairs(s.adds) do
   if not a.deadAt and a.key=="shred" and a.own and not near(a,q,q.r+.13) then
    local q2=at(ang(a,q),math.max(q.r+.12,sqrt(d(a,q))-.13),q)
    local k=d(q2,p)
    if not best or k<best then best,target=k,q2 end
   end
  end
  return move(p,target or at(ang(p,q),q.r+.16,q))
 end
 if s.orbitOwn then
  if mode=="orbit" then return move(p,at(pi,.83)) end
  local aim=aimOrbit(s,mode~="mixed")
  if aim then return move(p,aim) end
 end
 if mode=="dissent" and s.dissent and s.dissent.marked then return move(p,s.dissent.rival) end
 if mode=="cone" then
  for _,m in ipairs(s.marks) do if m.key=="cone" and m.real then return move(p,at(m.dir,.40,m)) end end
 end
 return move(p,safeSpot(s))
end
local function pull(seed,mode,chapter)
 local f=F.New(seed,chapter)
 local s=f.state
 local prior,seen=nil,{}
 while s.time<430 and not s.result do
  local c=tactics(s,mode)
  f:Advance(.10,c)
  if not (mode=="hammer" or mode=="fear" and s.fear) and (s.fear or s.phase==3 or s.time%1.8<1.46) then f:Damage() end
  if s.charge>0 then
   local active={}
   for _,a in ipairs(s.adds) do if a.key=="march" and not a.deadAt then active[#active+1]=a end end
   if #active>0 then
    if mode=="deliver" then f:Deliverance(.12,.06)
    else local a=active[math.ceil(#active/2)];f:Deliverance(a.x,a.y) end
   end
  end
  if s.health<45 then f:Defensive() end
  if prior~=s.lastMistake then
   local m=s.lastMistake
   if m then seen[m.detail]=(seen[m.detail] or 0)+1 end
   prior=m
  end
 end
 return s,seen
end
do
 local f=F.New(41,"empress")
 local s=f.state
 while s.time-s.entered<25.1 do f:Advance(.10,{}) end
 local m
 for _,a in ipairs(s.marks) do if a.key=="heaven" then m=a;break end end
 assert(m and m.target and m.target.role=="tank","Heavenfall marks the current tank")
 local ends=m.ends
 while s.time<ends+.35 do f:Advance(.05,{}) end
 assert(m.channeling and math.abs(m.ends-ends-6)<.04 and m.pulses>=1,"six-second proximity channel after impact")
 while s.time<m.ends+.10 do f:Advance(.05,{}) end
 assert(m.pulses==20,"Heavenfall emits 20 distance pulses")
 assert(abs(m.target.heavenUntil-m.channeling-120)<.001 and m.target.heavenHits==21)
 local prev=m.target.heavenDamage
 -- Reusing this tank during Heavenstruck multiplies direct hits, not raid falloff.
 s.marks={{key="heaven",target=m.target,r=.36,ends=s.time+.1}}
 f:Advance(.15,{})
 assert(abs(m.target.heavenDamage-prev-3*6)<.001)
 print("PASS Heavenfall impact, timed channel and live proximity pulses")
end
local function untilAt(f,at)
 while f.state.time+1e-6<at and not f.state.result do f:Advance(.05,{}) end
 assert(not f.state.result)
end
do
 local f=F.New(41);local s=f.state
 s.events={{key="blade",i=1,at=4.5}}
 untilAt(f,7.5)
 local m=s.marks[1];local tank=m.target
 assert(tank.role=="tank" and s.harvest>0)
 local stored=s.harvest
 s.player.x,s.player.y=tank.x,tank.y
 untilAt(f,7.7)
 assert(s.mistakes==0 and s.activeTank~=tank and s.harvest==0)
 assert(tank.bladeDamage==500+stored and tank.absorb>0 and tank.woundUntil>s.time+24)
 s.activeTank=tank
 untilAt(f,8.2);assert(s.harvest==180,"wound triples Hungering Strikes")
 untilAt(f,33);assert(tank.absorb==0 and s.harvest>180)
 local a=F.New(41,"empress");s=a.state
 s.events={{key="arm",i=1,at=.1}}
 untilAt(a,3.1)
 local q=s.marks[1].target
 s.player.x,s.player.y=q.x,q.y
 untilAt(a,7.5)
 assert(q.asteroids>=3 and s.mistakes==0,"asteroids hit the tank repeatedly without fake splash")
 print("PASS single-target tank hits, harvested damage, swap, wound and repeated asteroids")
end
do
 local f=F.New(2,"hammer");local s=f.state
 local start=s.bossHP
 while s.time<29.99 do f:Damage();f:Advance(.1,{}) end
 assert(s.breakPulses==15 and s.phase==4 and abs(s.bossHP-(start-2*s.burstDamage))<.001)
 local g=F.New(7);s=g.state
 s.events={{key="promise",i=1,at=.1}}
 untilAt(g,.2);local promise=s.promise
 untilAt(g,16.2)
 assert(not s.promise and promise.pulses==8)
 print("PASS last Break Free pulse, exact Twilight Execution echo and eight False Promises pulses")
end
for _,seed in ipairs({1,2}) do
 local f=F.New(seed,"empress");local s=f.state
 untilAt(f,15.2)
 assert(s.spread and #s.marks==12 and #s.raid==11)
 for _,m in ipairs(s.marks) do assert(math.abs(m.r*F.scale-8)<1e-6) end
 s.player.x,s.player.y=s.spread.spot.x,s.spread.spot.y
 untilAt(f,15.55)
 assert(not s.spread and s.orbitOwn and #s.orbits==12)
 local mine=s.orbitOwn
 assert(mine.match.orbit.tone==mine.tone and mine.orbit.untilAt-mine.orbit.start==16)
 assert(not s.lastMistake or s.lastMistake.detail~="spread")
 untilAt(f,18)
 local live=0
 for _,o in ipairs(s.orbits) do if not o.done then live=live+1 end end
 assert(live==2 and mine==s.orbitOwn,"other five pairs should resolve independently")
 s.player.x,s.player.y=mine.goal.x,mine.goal.y
 untilAt(f,18.1)
 assert(s.cleansed==1 and not s.orbitOwn and mine.match.orbit.done)
end
do
 local f=F.New(41,"empress");local s=f.state
 untilAt(f,15.35)
 local a=s.raid[1]
 s.player.x,s.player.y=a.x+.20,a.y
 untilAt(f,15.5)
 assert(s.lastMistake and s.lastMistake.detail=="spread","7 yards from a tank is unsafe")
end
print("PASS eight-yard spread, both Heroic orbit types and all six pairs")
do
 local f=F.New(41);local s=f.state
 untilAt(f,44.9)
 assert(s.energy>99 and not s.fear)
 untilAt(f,45.1)
 assert(s.energy==100 and s.fear)
 local yaw=ang(s.fear,s.player)
 s.player.yaw=yaw+pi
 assert(not f:Damage() and s.shots==0)
 s.player.yaw=yaw
 for i=1,5 do assert(f:Damage());untilAt(f,s.time+.5) end
 assert(not s.fear and s.energy<2 and s.clearedFears==1)
end
do
 local f=F.New(7);local s=f.state
 s.time=107;s.nextEvent=#s.events;s.nextPulse=108;s.nextStrike=108
 untilAt(f,112.2)
 assert(s.phase==2 and s.pulverizedStacks==1 and s.pulverizedTicks==0)
 untilAt(f,128.2)
 assert(s.pulverizedTicks==8 and s.pulverizedStacks==0)
end
do
 local f=F.New(4,"empress");local s=f.state
 untilAt(f,42.2)
 local q=s.black
 assert(q and s.mawTicks==0)
 local function fragment(x,y)
  s.adds[#s.adds+1]={key="shred",x=x,y=y,aim=q,own=true}
 end
 q.spawn=q.ends
 fragment(s.player.x,s.player.y);fragment(s.player.x,s.player.y)
 f:Advance(.1,{})
 assert(s.shredDot==2 and s.shredTicks==0 and s.intercepts==2)
 untilAt(f,42.8)
 assert(s.shredTicks==1)
 untilAt(f,47.3)
 assert(s.shredTicks==10 and s.shredDot==0 and s.mawTicks==5)
 local r=q.r
 fragment(q.x+.001,q.y)
 f:Advance(.1,{})
 assert(q.r>r and s.shield>1.8)
 untilAt(f,62.2)
 assert(not s.black and s.mawTicks==20)
end
print("PASS Torment energy, facing, Pulverized through Gates, Maw and stacking Shred ticks")
do
 local f=F.New(2,"gates");local s=f.state
 untilAt(f,.1)
 local mine=1
 for _,a in ipairs(s.raid) do if a.gateIndex==s.gateIndex then mine=mine+1 end end
 assert(mine==6 and #s.raid+1-mine==6)
 for _,entry in ipairs({{"torment","fear",4},{"orbits","cloak",3},{"light","devour",4},{"infinity","maw",2}}) do
  local f=F.New(25,entry[1]);local s=f.state
  local next=s.events[s.nextEvent]
  assert(next.key==entry[2] and next.at==entry[3] and s.time==0 and not s.cast)
  untilAt(f,next.at-.1)
  if entry[2]=="fear" or entry[2]=="devour" then assert(s.energy>95 and s.energy<100) end
  untilAt(f,next.at+.1)
  if entry[2]=="fear" then assert(s.fear and s.energy==100)
  elseif entry[2]=="cloak" then assert(s.spread and #s.marks==12)
  elseif entry[2]=="devour" then
   assert(s.crescent and s.energy==100)
   s.player.x,s.player.y=s.crescent.spot.x,s.crescent.spot.y
   untilAt(f,11.1)
   assert(s.charge==1 and #s.adds==5 and f:Deliverance(s.adds[3].x,s.adds[3].y) and s.evaporated==5)
  else assert(s.black and s.devourIndex==2 and s.emPower==1 and s.charge==0) end
 end
end
print("PASS equal Eye groups and all four mechanic entry points")
local modes={{"dissent",nil,"contact"},{"fear",nil,"nightmare"},{"cone",nil,"realCone"},
 {"gate","gates","missGate"},{"hammer","hammer","escape"},{"crescent","empress","noCrescent"},
 {"deliver","empress","empty"},{"maw","empress","horizon"},{"orbit","empress","expired"},{"mixed","empress","mixedOrbit"}}
local times,wins,neg,failures={},0,0,0
for i=1,50 do
 local c=modes[i-40] or {}
 local mode=c[1] or "standard"
 local s,m=pull(1839+i*131,mode,c[2])
 local ok
 if i<=40 then
  ok=s.result=="won" and #s.history==4 and s.clearedFears==2 and s.closedMemories==1
    and s.breaks==1 and s.crest>=2 and s.evaporated>=5 and s.intercepts>=2 and s.cleansed>=1
  if ok then wins=wins+1;times[#times+1]=s.time end
 elseif c[3]=="escape" then ok=s.failKey=="escape"
 else ok=m[c[3]]~=nil end
 if i>40 and ok then neg=neg+1 end
 if not ok then failures=failures+1 end
 local history={}
 for j,p in ipairs(s.history) do history[j]=(("%.1f / %.1f%%"):format(p.at,p.hp)) end
 local misses={}
 for k,n in pairs(m) do misses[#misses+1]=k..":"..n end
 table.sort(misses)
 print(("%02d %s %s %.1fs result=%s key=%s entries=%s fear=%d gate=%d crest=%d deliver=%d intercept=%d pair=%d mistakes=%s"):format(
   i,ok and "PASS" or "FAIL",mode,s.time,tostring(s.result),tostring(s.failKey),table.concat(history,", "),s.clearedFears,
   s.closedMemories,s.crest,s.evaporated,s.intercepts,s.cleansed,table.concat(misses,",")))
end
table.sort(times)
print(("XALATATH 50 PULLS: %d full-pull KOs (%.1f-%.1fs), %d deliberate failure runs, %d test failures"):format(wins,times[1] or 0,times[#times] or 0,neg,failures))
os.exit(failures==0 and 0 or 1)

