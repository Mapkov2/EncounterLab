local _,EL=...
local F={}; F.__index=F; EL.EccutusFight=F
local min,max,sqrt,cos,sin,pi,abs=math.min,math.max,math.sqrt,math.cos,math.sin,math.pi,math.abs
local dt=1/60
F.scale=28
F.beamSwapStacks=8 -- a practice handoff, not a game cap
local BEAM_OPEN_DELAY=1.6
function F.BeamStacks(p,time)
 return p and p.beamUntil>time and p.stacks or 0
end
F.names={matrix="Titanic Matrices",blade="Alignment Blade",arrow="Constellating Arrow",staff="Cynosure Staff",
 shrapnel="Stellar Shrapnel",hammer="Hammer of Conviction",wall="Containment Field",lens="Lens Flare",
 forge="Protocol: Forge Order",beam="Energy Beam",static="Celestial Static",overload="Matrix Obliteration",
 finish="Final Forge",crash="Holographic Crash"}
F.phaseAt={0,150.44,302.94}
F.forgeAt={115.39,267.92,420.42}
F.phaseName={"Alignment Blade","Constellating Arrow","Cynosure Staff"}
local function dist(x,y,u,v) return (x-u)^2+(y-v)^2 end
local function hypot(x,y) return sqrt(x*x+y*y) end
local function near(a,b,r) return dist(a.x,a.y,b.x,b.y)<r*r end
local function rnd(s,n) s.rng=s.rng*48271%2147483647;return s.rng%n+1 end
local function point(x,y) return {x=x,y=y} end
local function avatar(x,y,role)
 return {x=x,y=y,z=0,yaw=pi/2,role=role,stacks=0,beamUntil=0,nextDot=0}
end
local function move(a,goal,speed)
 local dx,dy=goal.x-a.x,goal.y-a.y
 local len=hypot(dx,dy)
 if len<.0005 then a.moving=false;return end
 local j=min(len,speed*dt)/len
 a.x,a.y=a.x+j*dx,a.y+j*dy
 a.yaw,a.moving=math.atan2(dy,dx),true
end
local function radial(x,y,r)
 local n=hypot(x,y)
 if n>r then return x/n*r,y/n*r end
 return x,y
end
local function dotSeg(x,y,a,b)
 local dx,dy=b.x-a.x,b.y-a.y
 local denom=dx*dx+dy*dy
 if denom<1e-10 then return dist(x,y,a.x,a.y),0 end
 local t=max(0,min(1,((x-a.x)*dx+(y-a.y)*dy)/denom))
 return dist(x,y,a.x+t*dx,a.y+t*dy),t
end
F.segmentDist=dotSeg
local function playerHit(s,dmg,why,detail)
 if why and (not s.lastMistake or s.lastMistake.key~=why or s.time-s.lastMistake.time>3) then
  s.lastMistake={time=s.time,key=why,name=F.names[why],detail=detail};s.mistakes=s.mistakes+1
 end
 if s.invulnerable>s.time then return end
 s.health=s.health-dmg*(s.defending>s.time and .48 or 1)
 if s.health<=0 then
  s.health,s.invulnerable=35,s.time+2.8;s.recoveries=s.recoveries+1
  if why and s.lastMistake then s.lastMistake.recovered=true end
 end
end
local function wipe(s,k)
 if not s.result then s.result,s.reason,s.failKey="failed",F.names[k],k end
end
local function raidHit(s,dmg,k)
 s.raidHP=max(0,s.raidHP-dmg);if s.raidHP<=0 then wipe(s,k) end
end
local function cast(s,key,at,arg)
 s.events[#s.events+1]={key=key,at=at,arg=arg}
end
local function phase(s,p,skip)
 local t=F.phaseAt[p]
 s.phase,s.phaseAt,s.forge,s.weapon,s.hammer=p,t,nil,nil,nil
 s.phaseShot=0
 cast(s,"static",t+3)
 cast(s,"matrix",t+10)
 cast(s,"weapon",t+26,1);cast(s,"weapon",t+55,2);cast(s,"weapon",t+83,3)
 cast(s,"hammer",t+40,1);cast(s,"hammer",t+70,2)
 cast(s,"wall",t+50)
 cast(s,"lens",t+101.5)
 cast(s,"forge",F.forgeAt[p])
 if p<3 then cast(s,"phase",F.phaseAt[p+1],p+1) else cast(s,"finish",F.forgeAt[p]+31) end
 if skip then for i=#s.events,1,-1 do if s.events[i].at<s.time then table.remove(s.events,i) end end end
end
local function arrowNodes(flip)
 return {point(-.78*flip,-.47),point(-.28*flip,.44),point(.26*flip,-.44),point(.75*flip,.45)}
end
local function pattern(p,flip)
 local list={}
 if p==2 then
  local nodes=arrowNodes(flip)
  for i=1,3 do
   local a,b=nodes[i],nodes[i+1]
   list[i]={}
   for j=1,3 do
    local t=.12+.20*j
    list[i][j]=point(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t)
   end
  end
 elseif p==3 then
  for i=1,3 do
   local x=(i-2)*.49*flip
   list[i]={point(x-.04,-.04),point(x+.044,.026),point(x-.019,.11)}
  end
 else
  for i=1,3 do
   local x=(i-2)*.47*flip
   list[i]={point(x,-.34),point(x,-.10),point(x,.16)}
  end
 end
 return list
end
local function setMatrixWarning(s)
 local design=pattern(s.phase,s.mirror)
 local own=rnd(s,3)
 s.matrixCast={start=s.time,ends=s.time+8,cells=design,own=own,
  players={s.raid[5],s.raid[6],s.raid[7]}}
 s.matrixCast.players[own]=s.player
 s.matrixDrops=design
end
function F.MatrixPosition(m,lane,i)
 local p=i==3 and m.players[lane] or m.cells[lane][i]
 return radial(p.x,p.y,.86)
end
local function finishMatrix(s)
 local m=s.matrixCast
 for lane,g in ipairs(m.cells) do
  for i,base in ipairs(g) do
   local p=m.players[lane]
   local x,y=F.MatrixPosition(m,lane,i)
   s.matrixSerial=s.matrixSerial+1
   local o={x=x,y=y,alive=true,lane=lane,id=s.matrixSerial,spawn=s.time}
   s.matrices[#s.matrices+1]=o
   if i<3 and near(s.player,o,.095) then playerHit(s,12,"matrix","spawn") end
   if p==s.player and i==3 and not near(o,base,.17) then playerHit(s,0,"matrix","drop") end
  end
 end
 s.matrixCast=nil
end
local function charged(s)
 local count=0
 for _,o in ipairs(s.matrices) do if o.alive then count=count+1 end end
 s.matrixCount=count
end
local function aliveIn(s,lane)
 local out={}
 for _,o in ipairs(s.matrices) do if o.lane==lane and o.alive then out[#out+1]=o end end
 return out
end
local function idealTarget(s,lane,which)
 local cells=s.matrixDrops or pattern(s.phase,s.mirror)
 local arr=aliveIn(s,lane)
 local a=arr[1] or cells[lane][1]
 local b=arr[#arr] or cells[lane][3]
 if which=="staff" then
  local x,y=0,0
  for _,o in ipairs(arr) do x,y=x+o.x,y+o.y end
  return #arr>0 and point(x/#arr,y/#arr) or b
 end
 return point(a.x+(b.x-a.x)*1.32,b.y+.21)
end
local function lineBetween(a,b,extended)
 local dx,dy=b.x-a.x,b.y-a.y
 local len=max(.001,hypot(dx,dy))
 return {a=a,b=point(b.x+(extended or 0)*dx/len,b.y+(extended or 0)*dy/len),owner=b}
end
local function beginWeapon(s,ordinal)
 local kind=({"blade","arrow","staff"})[s.phase]
 local q={kind=kind,start=s.time,ends=s.time+(s.phase==1 and 5.65 or s.phase==2 and 4.5 or 6.02),r=.185,
  ordinal=ordinal,lines={},people={},lane=(ordinal+s.mirror+2)%3+1}
 local own=ordinal%3~=s.skipOwn[s.phase]
 if kind=="staff" then
  q.station=idealTarget(s,q.lane,"staff")
  q.people={own and s.player or s.raid[5],s.raid[6],s.raid[7]}
  q.goals={}
  for j=1,#q.people do
   local a=pi/2+(j-1)*2*pi/#q.people
   q.goals[j]=point(q.station.x+cos(a)*.265,q.station.y+sin(a)*.265)
  end
  q.goal=q.goals[1]
  q.own=own
 else
  local nodes=kind=="arrow" and arrowNodes(s.mirror)
  if nodes then q.origin=nodes[1] end
  for i=1,3 do
   local marked=own and i==q.lane and s.player or s.raid[4+i]
   local goal=nodes and nodes[i+1] or idealTarget(s,i,"blade")
   local x=(i-2)*.47*s.mirror
   local from=not nodes and point(x,-.86) or nil
   q.people[i]={p=marked,from=from,goal=goal}
   if marked==s.player then
    q.own=i;q.goal=goal
    if kind=="blade" and (s.seed+ordinal)%3==0 then q.dispelAt=q.ends-1.10 end
   end
  end
 end
 s.phaseShot=ordinal;s.weapon=q
end
-- The three visible panels in the PTR footage are staggered in the
-- sweep direction. These coordinates are a training reconstruction.
local containment={{-.98,-.38,.19},{-.28,.28,-.15},{.38,.98,.08}}
local function wall(s,lens)
 local dir=rnd(s,2)==1 and -1 or 1
 local v={dir=dir,start=s.time,ends=s.time+(lens and 10.5 or 13),r=lens and .045 or .031}
 if lens then s.lens=v else v.segments=containment;s.wall=v end
end
function F.WallPosition(w,time,i)
 local progress=max(0,min(1,(time-w.start)/(w.ends-w.start)))
 local panel=w.segments and w.segments[i]
 local travel=panel and 1.17 or .97
 return w.dir*((progress*2-1)*travel+(panel and panel[3] or 0))
end
function F.WallSpan(s,w,i)
 local y=F.WallPosition(w,s.time,i)
 if abs(y)>=s.radius then return end
 local bound=sqrt(s.radius^2-y^2)
 local panel=w.segments and w.segments[i]
 local a,b=panel and max(-bound,panel[1]) or -bound,panel and min(bound,panel[2]) or bound
 if a<b then return a,b,y end
end
local function startForge(s)
 local f={start=s.time,ends=s.phase<3 and F.phaseAt[s.phase+1] or F.forgeAt[3]+31,
  charge=0,soaked=0,next=s.time+1,lanes={}}
 for i=1,4 do
  local x=(i-2.5)*.37
  f.lanes[i]={a=point(x,-.92),b=point(x*.18,.75),i=i}
 end
 f.own=s.phase==1 and (s.seed%2==0 and 1 or 4) or (s.seed%2==0 and 4 or 1)
 f.swapAt=s.time+BEAM_OPEN_DELAY+(F.beamSwapStacks-1)+.25
 f.helper,f.cover,f.enabled,f.ownSoaks=s.raid[7],f.lanes[f.own],true,0
 s.forge=f
end
local function destroy(s,o,kind)
 if not o.alive then return end
 o.alive=false;o.deadAt=s.time;o.cause=kind
 if kind=="lens" then
  s.detonated=s.detonated+1
  if s.time>=s.obliterationEnd then s.obliteration,s.nextObliteration=0,nil end
  s.obliteration=s.obliteration+1
  s.obliterationEnd=s.time+30
  s.nextObliteration=s.nextObliteration or s.time+5.2
  raidHit(s,14+(s.obliteration-1)*2.5,"overload")
 else
  s.cleared=s.cleared+1
  for i=1,8 do
   local a=(i-.5)*pi/4+s.mirror*.07
   s.shards[#s.shards+1]={x=o.x,y=o.y,ox=o.x,oy=o.y,dx=cos(a),dy=sin(a),born=s.time}
  end
 end
end
local function recordImpact(s,x,y,r,key)
 s.impact={x=x,y=y,r=r,key=key,at=s.time,ends=s.time+.65}
end
local function broad(s)
 for _,m in ipairs(s.matrices) do
  m.marked=false
  if m.alive then
   local q=s.weapon
   if q and q.kind=="staff" then m.marked=q.center and near(m,q.center,q.r)
   elseif q then for _,l in ipairs(q.lines) do if dotSeg(m.x,m.y,l.a,l.b)<.043^2 then m.marked=true end end end
   local h=s.hammer
   if h and not m.marked then
    local x,y=m.x-s.boss.x,m.y-s.boss.y
    local a=math.atan2(y,x)
    m.marked=hypot(x,y)<.64 and abs((a-h.yaw+pi)%(2*pi)-pi)<.32
   end
  end
 end
end
local function moveNPCs(s)
 local q,m,h,f=s.weapon,s.matrixCast,s.hammer,s.forge
 local bossAim=f and point(0,.66) or point(0,-.20)
 move(s.boss,bossAim,.23)
 for i,a in ipairs(s.raid) do
  local z=i*pi/5
  local go=point(cos(z)*.29,sin(z)*.27-.20)
  if m then
   for lane,p in ipairs(m.players) do if p==a then go=m.cells[lane][3] end end
  end
  if h and i==h.tank then go=point(s.boss.x+cos(h.yaw)*.24,s.boss.y+sin(h.yaw)*.24) end
  if q and q.kind=="staff" then
   for j,p in ipairs(q.people) do
    if p==a then
     if q.locked then
      local angle=j*2*pi/3
      go=point(q.center.x+cos(angle)*.29,q.center.y+sin(angle)*.29)
     else go=q.goals[j] end
    end
   end
  elseif q then
   for _,pair in ipairs(q.people) do
    if pair.p==a then go=pair.goal end
   end
  end
  if f and f.enabled then
   for j,l in ipairs(f.lanes) do
    local assigned=j==f.own and 7 or (j<=2 and j or j+1)
    if i==assigned then
     local early=j==f.own and s.time<f.swapAt
     local t=early and .57 or .48
     go=point(l.a.x+(l.b.x-l.a.x)*t+(early and .14 or 0),l.a.y+(l.b.y-l.a.y)*t)
    end
   end
  end
  move(a,go,i<3 and .36 or .34)
 end
end
local function calcWeapon(s)
 local q=s.weapon
 if not q then return end
 if q.kind=="staff" then
  if not q.locked then
   local x,y=0,0
   for _,a in ipairs(q.people) do x,y=x+a.x,y+a.y end
   q.center=point(x/#q.people,y/#q.people)
   if q.ends-s.time<=1.05 then q.locked=true end
  end
 else
  for i,v in ipairs(q.people) do
   if q.own==i and q.dispelAt and s.time>=q.dispelAt and not q.decoy then
    q.decoy=point(v.p.x,v.p.y)
   end
   local target=q.own==i and q.decoy or v.p
   local from=v.from
   if q.kind=="arrow" then from=i==1 and q.origin or q.people[i-1].p end
   q.lines[i]=lineBetween(from,target,q.kind=="blade" and .25 or 0)
  end
 end
end
local function fireWeapon(s)
 local q=s.weapon;if not q then return end
 local used,ownHits,hadTarget=0,0,0
 for _,o in ipairs(s.matrices) do
  if o.alive then
   if o.lane==q.lane or q.kind=="arrow" and q.own and o.lane==q.own+1 then hadTarget=hadTarget+1 end
   if q.kind=="staff" then
    if near(o,q.center,q.r) then destroy(s,o,q.kind);used=used+1;ownHits=ownHits+1 end
   else
    for i,l in ipairs(q.lines) do
     if dotSeg(o.x,o.y,l.a,l.b)<.043^2 then
      destroy(s,o,q.kind);used=used+1;if q.own==i or q.kind=="arrow" and q.own==i-1 then
       if q.kind~="arrow" or o.lane==q.own or o.lane==q.own+1 then ownHits=ownHits+1 end
      end
      break
     end
    end
   end
  end
 end
 if q.kind=="staff" then
  recordImpact(s,q.center.x,q.center.y,q.r,"staff")
  if near(s.player,q.center,q.r) then
   s.player.staffUntil,s.player.staffTick=s.time+10,s.time+1
   playerHit(s,37,"staff","inside")
  end
  raidHit(s,7,"staff")
 else
  if q.kind=="arrow" and q.own then
   playerHit(s,8)
  else
   for i,l in ipairs(q.lines) do
    -- Once dispelled, the decoy fixes the charge in place. The former
    -- target has to leave that line too, even if it cleared every matrix.
    if (q.own~=i or q.decoy) and dotSeg(s.player.x,s.player.y,l.a,l.b)<.044^2 then
     playerHit(s,22,q.kind,q.own==i and "decoy" or "cross")
    end
   end
  end
  s.flash={lines=q.lines,ends=s.time+.34}
 end
 if q.own and hadTarget>0 and (ownHits==0 or q.kind=="arrow" and ownHits<hadTarget) then
  playerHit(s,0,q.kind,q.kind=="arrow" and "ricochet" or "aim")
 end
 s.weaponHits[q.kind]=(s.weaponHits[q.kind] or 0)+used
 s.lastWeapon=q.kind;s.weapon=nil
end
local function startHammer(s,n)
 local direction=pi/2
 local found
 for _,o in ipairs(s.matrices) do
  if o.alive and near(o,s.boss,.64) and (not found or dist(o.x,o.y,s.boss.x,s.boss.y)<dist(found.x,found.y,s.boss.x,s.boss.y)) then found=o end
 end
 if found then direction=math.atan2(found.y-s.boss.y,found.x-s.boss.x) end
 s.hammer={start=s.time,ends=s.time+4,yaw=direction,tank=n}
end
local function fireHammer(s)
 local h=s.hammer
 local function cone(o)
  local x,y=o.x-s.boss.x,o.y-s.boss.y
  return hypot(x,y)<.64 and abs((math.atan2(y,x)-h.yaw+pi)%(2*pi)-pi)<.32
 end
 for _,o in ipairs(s.matrices) do if o.alive and cone(o) then destroy(s,o,"hammer") end end
 if cone(s.player) then playerHit(s,43,"hammer","cone") end
 s.hammers=s.hammers+1;s.hammer=nil
end
local function stepWalls(s,k)
 local o=s[k];if not o then return end
 local p=s.player
 if not o.hit then
  for i=1,o.segments and #o.segments or 1 do
   local a,b,y=F.WallSpan(s,o,i)
   if a and p.x>=a and p.x<=b and abs(p.y-y)<o.r then
    o.hit=true
    if k=="wall" then p.slowUntil=s.time+15 end
    playerHit(s,k=="wall" and 8 or 13,k,k)
    break
   end
  end
 end
 if k=="lens" then
  local y=F.WallPosition(o,s.time,1)
  for _,m in ipairs(s.matrices) do
   if m.alive and abs(m.y-y)<o.r+.014 then destroy(s,m,"lens") end
  end
 end
 if s.time>=o.ends then s[k]=nil end
end
local function stepBeams(s)
 local f=s.forge
 if not f or not f.enabled or s.time<f.start+BEAM_OPEN_DELAY then return end
 for _,l in ipairs(f.lanes) do
  local candidate,first
  local function check(p)
   local d,n=dotSeg(p.x,p.y,l.a,l.b)
   if d<.043^2 and n>.06 and n<.96 and (not first or n<first) then candidate,first=p,n end
  end
  for _,p in ipairs(s.raid) do check(p) end
  check(s.player)
  l.soaker=candidate
 end
 if s.time<f.next then return end
 f.next=s.time+1
 for _,l in ipairs(f.lanes) do
  local p=l.soaker
  if p then
   p.stacks=p.beamUntil>=s.time and p.stacks+1 or 1
   p.beamUntil=s.time+15
   f.soaked=f.soaked+1
   if p==s.player then
    s.playerBeam=s.playerBeam+1
    if l.i==f.own and s.time<=f.swapAt then f.ownSoaks=f.ownSoaks+1 end
    playerHit(s,2+p.stacks*.52,p.stacks>=13 and "beam" or nil,"stacks")
   end
  else
   f.charge=f.charge+1;s.forgeLeaks=s.forgeLeaks+1
   raidHit(s,1.9,"forge")
  end
 end
 if s.time>=f.swapAt+1 and not f.warned then
  f.warned=true
  if f.ownSoaks==0 then playerHit(s,0,"forge","missed") end
 end
 if f.charge>=37 then wipe(s,"forge") end
end
local function moveShards(s)
 for i=#s.shards,1,-1 do
  local o=s.shards[i]
  local age=s.time-o.born
  if age>1.1 then table.remove(s.shards,i)
  else
   local travel=age*.43
   o.x,o.y=o.ox+o.dx*travel,o.oy+o.dy*travel
   if age>.14 and not o.hit and near(s.player,o,.027) then
    o.hit=true;playerHit(s,12,"shrapnel","dodge")
   end
  end
 end
end
local function process(s,e)
 local k=e.key
 if k=="phase" then phase(s,e.arg);raidHit(s,9,"crash")
 elseif k=="static" then s.static=s.time+40;raidHit(s,10,"static")
 elseif k=="matrix" then setMatrixWarning(s)
 elseif k=="weapon" then beginWeapon(s,e.arg)
 elseif k=="hammer" then startHammer(s,e.arg)
 elseif k=="wall" then wall(s,false)
 elseif k=="lens" then wall(s,true)
 elseif k=="forge" then
  startForge(s)
 elseif k=="finish" then wipe(s,"finish") end
end
function F.New(seed,checkpoint)
 seed=max(1,min(2147483646,math.floor(tonumber(seed) or 1)))
 local s={seed=seed,rng=seed,time=0,phase=1,health=100,raidHP=100,bossHP=100,radius=.96,
  player=avatar(0,-.56,"ranged"),boss=avatar(0,-.20,"boss"),raid={},events={},matrices={},shards={},
  nextShot=0,playerShots=0,defending=0,defensiveReady=0,invulnerable=0,nextPulse=1,
  mirror=seed%2==0 and 1 or -1,skipOwn={},matrixCount=0,matrixSerial=0,cleared=0,detonated=0,
  obliteration=0,obliterationEnd=0,playerBeam=0,forgeLeaks=0,hammers=0,weaponHits={},mistakes=0,recoveries=0}
 for i=1,10 do
  local z=i*2*pi/10
  s.raid[i]=avatar(.33*cos(z),.29*sin(z)-.20,i<=2 and "tank" or i<=4 and "healer" or "ranged")
 end
 for i=1,3 do s.skipOwn[i]=rnd(s,3)%3 end
 local p=checkpoint=="arrow" and 2 or checkpoint=="staff" and 3 or 1
 if checkpoint=="lastForge" then p=3;s.time,s.bossHP=F.forgeAt[3]-.5,8
 elseif p>1 then s.time=F.phaseAt[p];s.bossHP=p==2 and 66 or 33;s.skipOwn[p]=0
 elseif checkpoint=="forge" then s.time=F.forgeAt[1]-.5;s.bossHP=73 end
 s.nextPulse=s.time+1;phase(s,p,true)
 return setmetatable({state=s,avatar=EL.Simulation.NewAvatar(),acc=0},F)
end
function F:Defensive()
 local s=self.state
 if not s.result and s.time>=s.defensiveReady then s.defending,s.defensiveReady=s.time+6,s.time+45;return true end
end
function F:Damage()
 local s=self.state
 if s.result or s.time<s.nextShot or not near(s.player,s.boss,1.45) then return false end
 local multiplier=(s.forge and 1.48 or 1)*(1-min(.60,s.matrixCount*.01))
 s.bossHP=max(0,s.bossHP-.087*multiplier)
 s.nextShot=s.time+.49;s.playerShots=s.playerShots+1;s.shotAt=s.time
 return true
end
local function step(self,c)
 local s=self.state
 local t=s.time+dt;s.time=t
 local p=s.player
 EL.Simulation.MoveAvatar(self.avatar,p,c,dt,F.scale,t,(p.slowUntil or 0)>t and .40 or 1,1.02)
 p.x,p.y=radial(p.x,p.y,s.radius)
 for i=#s.events,1,-1 do
  local e=s.events[i]
  if t>=e.at then table.remove(s.events,i);process(s,e) end
 end
 moveNPCs(s)
 if s.matrixCast and t>=s.matrixCast.ends then finishMatrix(s) end
 calcWeapon(s);broad(s)
 if s.weapon and t>=s.weapon.ends then fireWeapon(s) end
 if s.hammer and t>=s.hammer.ends then fireHammer(s) end
 stepWalls(s,"wall");stepWalls(s,"lens")
 stepBeams(s);moveShards(s);charged(s)
 if p.staffTick and t>=p.staffTick then
  playerHit(s,2.1)
  p.staffTick=p.staffTick+1
  if p.staffTick>p.staffUntil+1e-8 then p.staffTick,p.staffUntil=nil,nil end
 end
 if s.nextObliteration and t>=s.nextObliteration and s.nextObliteration<=s.obliterationEnd then
  s.nextObliteration=s.nextObliteration+5.2
  playerHit(s,s.obliteration*10)
  raidHit(s,s.obliteration*13,"overload")
 end
 if t>=s.obliterationEnd then s.obliteration,s.nextObliteration=0,nil end
 if t>=s.nextPulse then
  s.nextPulse=s.nextPulse+1
  local stack=p.beamUntil>t and p.stacks or 0
  local pulse=(s.static and s.static>t and 4.6 or 0)+(s.forge and 3 or 0)+stack*.48
  playerHit(s,pulse)
  raidHit(s,pulse*.68,"static")
 end
 s.health=min(100,s.health+dt*6.4);s.raidHP=min(100,s.raidHP+dt*4.4)
 local multiplier=(s.forge and 1.48 or 1)*(1-min(.60,s.matrixCount*.01))
 s.bossHP=max(0,s.bossHP-dt*.078*multiplier)
 if s.bossHP<=0 and not s.result then s.result="won" end
end
function F:Advance(elapsed,c)
 if self.state.result then return end
 c=c or {}
 if c.jump then self.avatar._jumpQueued=true end
 self.acc=self.acc+min(.25,elapsed)
 while self.acc>=dt-1e-8 and not self.state.result do
  local old=self.state.lastMistake
  self.acc=max(0,self.acc-dt);step(self,c)
  if self.learningStops and old~=self.state.lastMistake then self.acc=0;break end
 end
end
