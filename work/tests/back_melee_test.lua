-- Worldcore solo. Exercise targets independently of the camera or UI.
local EL={}
local root=(arg[1] or "EncounterLab").."/"
for _,name in ipairs({"Namespace","WorldcoreMelee","Simulation","GemellusFight","OracleFight","ArchaedasPuzzle","ArchaedasFight","XalatathFight"}) do
 assert(loadfile(root..name..".lua"))("EncounterLab",EL)
end
local G,O,A,X=EL.GemellusFight,EL.OracleFight,EL.ArchaedasFight,EL.XalatathFight
local function new(F,chapter)
 local sim=F.New(4,chapter)
 sim.state.melee=true
 return sim,sim.state
end
local function denied(f,target)
 local s=f.state
 local n,ready,hp,at=s.shots,s.nextShot or s.nextCast,s.bossHP or s.bossHealth,s.shotAt
 assert(not f:Damage(target))
 assert(n==s.shots and ready==(s.nextShot or s.nextCast) and hp==(s.bossHP or s.bossHealth) and at==s.shotAt)
end
local function position(s,a,dx)
 s.player.x,s.player.y=a.x+(dx or 0),a.y
end
for _,F in ipairs({G,O,A,X}) do
 local f,s=new(F)
 local b,reach=F.MeleeTarget(s)
 assert(b==s.boss and reach>0 and reach<.5)
 position(s,b,reach+.001)
 denied(f)
 position(s,b,reach-.001)
 local before=s.bossHP or s.bossHealth
 assert(f:Damage() and (s.bossHP or s.bossHealth)<before)
 denied(f)
 s.result="won"
 assert(not F.MeleeTarget(s))
 local other=F.New(4)
 position(other.state,other.state.boss,.55)
 assert(other:Damage(),"ranged attack regressed")
end
do
 local f,s=new(G)
 position(s,s.boss)
 local pool={hp=65}
 local a={x=.10,y=.12,hp=65,pool=pool}
 local copy={x=.37,y=.12,hp=65,pool=pool}
 pool.members={a,copy}
 s.adds={{x=0,y=.12,hp=0},copy,a}
 assert(G.MeleeTarget(s)==a and f:Damage() and s.shotTarget==a and a.hp==53 and copy.hp==53)
 a.hp=0
 assert(G.MeleeTarget(s)==s.boss)
end
do
 local f,s=new(O)
 position(s,s.boss)
 local mage={role="mage",x=.14,y=s.boss.y,hp=22,assigned=true,castStart=0,ends=3}
 local warrior={role="warrior",x=.03,y=s.boss.y,hp=22}
 s.adds={{role="phantom",x=0,y=s.boss.y,hp=100},{role="memory",x=.01,y=s.boss.y,hp=1},warrior,mage}
 assert(O.MeleeTarget(s)==mage and f:Damage() and mage.hp==10 and s.shotTarget==mage)
 mage.ends=nil
 assert(O.MeleeTarget(s)==warrior)
 s.nextVision=2
 assert(not O.MeleeTarget(s))
 denied(f)
end
do
 local f,s=new(A,"mainframe")
 assert(not A.MeleeTarget(s))
 denied(f)
 for i=1,33 do f:Advance(.10,{}) end
 local a
 for _,add in ipairs(s.adds) do if add.own then a=add end end
 position(s,a,.42)
 denied(f,a)
 position(s,a,.05)
 assert(A.MeleeTarget(s)==a and f:Damage() and a.hp==71)
 local sim,r=new(A)
 position(r,r.boss)
 local b=r.boss
 local own={kind="apparatus",born=0,x=b.x+.12,y=b.y,hp=60,own=true}
 r.adds={{kind="warder",x=b.x+.01,y=b.y,hp=100,born=0,plating=true},own}
 assert(A.MeleeTarget(r)==own)
 own.shield=true
 assert(A.MeleeTarget(r)==b)
  assert(sim:Damage(own) and math.abs(own.hp-59.71)<.001)
  r.time=r.nextCast
  assert(sim:Damage("boss"))
end
do
 local f,s=new(X,"gates")
 assert(not X.MeleeTarget(s))
 denied(f)
 position(s,s.gates[s.gateIndex])
 for i=1,31 do f:Advance(.10,{}) end
 assert(s.player.subrealm)
 local ghost=s.adds[s.gateIndex==1 and 5 or 2]
 position(s,ghost)
 denied(f)
 local a=s.adds[s.gateIndex==1 and 1 or 6]
 position(s,a)
 assert(X.MeleeTarget(s)==a and f:Damage() and s.shotTarget==a and s.memoryHP<100)
 s.memoryHP=0;s.nextShot=0
 assert(not X.MeleeTarget(s))
 denied(f)
 local sim,r=new(X,"torment")
 for i=1,41 do sim:Advance(.10,{}) end
 assert(r.fear and X.MeleeTarget(r)==r.fear)
 position(r,r.fear,.1)
 r.player.yaw=0
 denied(sim)
 r.player.yaw=math.pi
 assert(sim:Damage() and r.shotTarget==r.fear)
 local last,z=new(X,"empress")
 z.black={x=z.boss.x,y=z.boss.y,r=.24}
 position(z,z.boss,.2)
 denied(last)
 position(z,z.boss,.30)
 assert(last:Damage())
 z.black.r=.345
 z.nextShot=0
 assert(not X.MeleeTarget(z))
 denied(last)
end
print("PASS Worldcore melee 5-8: reach, target priority, phase gates, attack cost and ranged parity")

-- A moving player must be able to meet the existing raid DPS checks.
-- Use normal inputs, real clocks and damage. These paths test feasibility,
-- not flawless mechanics, survival without recoveries or class balance.
local function steer(p,x,y)
 local dx,dy=x-p.x,y-p.y
 return {yaw=math.atan2(dy,dx),forward=math.min(1,math.sqrt(dx*dx+dy*dy)/.041)}
end
local function toward(p,q) return steer(p,q.x,q.y) end
local function gemellus(f,s,p)
 if s.proliferate and s.proliferate.goal then return toward(p,s.proliferate.goal) end
 for _,m in ipairs(s.markers) do
  if m.key=="rip" and m.from==p then return toward(p,m.drop) end
 end
 f:Kick()
 return steer(p,s.boss.x,s.boss.y-.13)
end
local function oracle(f,s,p)
 local cast=O.ActiveCast(s)
 if cast and cast.add and (cast.add.role=="mage" or s.time>=cast.add.kickAt and #s.bursts==0) then f:Kick() end
 if s.mind then return toward(p,s.mind) end
 for _,m in ipairs(s.dangers) do
  if m.key=="hammer" and m.target==p and m.ends-s.time<2.8 then return steer(p,.51,-.55) end
 end
 for _,r in ipairs(s.rifts) do
  if r.own and not r.hole and r.mass>0 then return toward(p,r) end
 end
 if s.beam then
  local a=O.BeamAngle(s.beam,s.time)+s.beam.dir
  return steer(p,s.boss.x+.16*math.cos(a),s.boss.y+.16*math.sin(a))
 end
 return steer(p,s.boss.x,s.boss.y-.16)
end
local function archaedas(f,s,p)
 if s.liveNetwork then
  local n=s.liveNetwork.nodes[1]
  return steer(p,n.goalX,n.goalY)
 elseif s.phase==1 then
  if s.lockdownEnds then return steer(p,.89,-.88) end
  if s.access then
   for _,a in ipairs(s.adds) do
    if a.own and a.shield then
     if p.x<s.eclipse then f:Use() end
     return steer(p,math.max(-.95,s.eclipse-.08),a.y)
    end
   end
   return steer(p,math.max(-.95,s.eclipse-.08),s.boss.y-.15)
  end
 elseif s.phase==2 then
  for _,a in ipairs(s.adds) do
   if a.kind=="custodian" and a.own and (a.status=="channeling" or a.status=="component") then return toward(p,a) end
  end
  return steer(p,.55,-.66)
 elseif s.cosmos and s.cosmos.own then return steer(p,.96,-.88) end
 return steer(p,math.min(.96,s.boss.x+.1),s.boss.y-.23)
end
local function xalatath(f,s,p)
 if s.fear then
  local a=steer(p,s.fear.x,s.fear.y)
  if EL.InMelee(s,s.fear,.13) then a.forward=0 end
  return a
 end
 if s.phase==2 then return toward(p,X.MeleeTarget(s) or s.gates[s.gateIndex]) end
 if s.crescent then return toward(p,s.crescent.spot) end
 if s.black then
  local q=s.black
  local nearest,dist
  for _,a in ipairs(s.adds) do
   if a.key=="shred" and not a.deadAt and a.own then
    local r=math.sqrt((a.x-q.x)^2+(a.y-q.y)^2)
    if r>q.r+.055 and (not dist or r<dist) then nearest,dist=a,r end
   end
  end
  local a=nearest or p
  local angle=math.atan2(a.y-q.y,a.x-q.x)
  return steer(p,q.x+(q.r+.08)*math.cos(angle),q.y+(q.r+.08)*math.sin(angle))
 end
 if s.spread then return toward(p,s.spread.spot) end
 if s.orbitOwn then return toward(p,s.orbitOwn.goal) end
 if s.charge>0 then
  for _,a in ipairs(s.adds) do
   if a.key=="march" and not a.deadAt then f:Deliverance(a.x,a.y);break end
  end
 end
 return steer(p,s.boss.x,s.boss.y-.16)
end
local function pull(name,F,path)
 local f,s=new(F)
 local attacks=0
 while not s.result and s.time<610 do
  f:Advance(.10,path(f,s,s.player))
  -- Even inside melee range, spend part of each cycle off the attack key.
  if s.time%4<3.4 and f:Damage() then attacks=attacks+1 end
  if s.health<45 then f:Defensive() end
 end
 assert(s.result=="won" and attacks>0,("%s phase %d at %.1f, %s, %.1f%% left"):format(name,s.phase,s.time,tostring(s.reason),s.bossHP or s.bossHealth))
 print(("PASS %s melee: %.1fs, %d attacks"):format(name,s.time,attacks))
 return s
end
assert(pull("Gemellus",G,gemellus).shatterCount==3)
assert(pull("Oracle",O,oracle).phase==4)
assert(pull("Archaedas",A,archaedas).console.counter==15)
assert(pull("Xal'atath",X,xalatath).clearedFears==2)
