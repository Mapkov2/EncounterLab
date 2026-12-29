local _,EL=...
local F={}; F.__index=F; EL.EccutusFight=F
local min,max,sqrt,cos,sin,pi,abs=math.min,math.max,math.sqrt,math.cos,math.sin,math.pi,math.abs
local dt=1/60
F.scale=28
F.lensRadius=8/F.scale
F.beamSwapStacks=8 -- a practice handoff, not a game cap
F.raidSize=12 -- three NPC shifts per beam, with the player opening one lane
local BEAM_OPEN_DELAY=1.6
function F.BeamStacks(p,time)
 return p and p.beamUntil>time and p.stacks or 0
end
F.names={matrix="Titanic Matrices",blade="Alignment Blade",arrow="Constellating Arrow",staff="Cynosure Staff",
 hammer="Hammer of Conviction",wall="Containment Field",lens="Lens Flare",
 forge="Protocol: Forge Order",beam="Energy Beam",static="Celestial Static",overload="Matrix Detonation",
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
 -- Keep impacts on the pull timeline when applying Arrow’s ten-second mark.
 local w=t-(p==2 and 5.5 or 0)
 cast(s,"weapon",w+26,1);cast(s,"weapon",w+55,2);cast(s,"weapon",w+83,3)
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
 -- Nine cells in the training room. Alternate four and five carried
 -- placements without changing the later seeded weapon assignments.
 local m={start=s.time,ends=s.time+8,cells=design,own=own,
  players={s.raid[5],s.raid[6],s.raid[7]},secondary={}}
 m.players[own]=s.player
 for i=1,1+(s.seed+s.phase)%2 do m.secondary[(own+i-1)%3+1]=s.raid[7+i] end
 s.matrixCast=m
 s.matrixDrops=design
end
function F.MatrixPosition(m,lane,i)
 local carrier=i==3 and m.players[lane] or i==2 and m.secondary[lane]
 local p=carrier or m.cells[lane][i]
 local x,y=radial(p.x,p.y,.86)
 return x,y,carrier
end
local function finishMatrix(s)
 local m=s.matrixCast
 for lane,g in ipairs(m.cells) do
  for i,base in ipairs(g) do
   local x,y,p=F.MatrixPosition(m,lane,i)
   s.matrixSerial=s.matrixSerial+1
   local o={x=x,y=y,alive=true,lane=lane,id=s.matrixSerial,spawn=s.time}
   s.matrices[#s.matrices+1]=o
   if p~=s.player and near(s.player,o,.095) then playerHit(s,12,"matrix","spawn") end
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
 local q={kind=kind,start=s.time,ends=s.time+(s.phase==1 and 5.65 or s.phase==2 and 10 or 6.02),r=.185,
  ordinal=ordinal,lines={},people={},lane=(ordinal+s.mirror+2)%3+1}
 local own=ordinal%3~=s.skipOwn[s.phase]
 if own then q.nextTether=s.time+1 end
 if kind=="staff" then
  q.station=idealTarget(s,q.lane,"staff")
  q.people={own and s.player or s.raid[5],s.raid[6],s.raid[7]}
  if s.fourTethers or s.team and s.team.count>=4 then q.people[4]=s.raid[8] end
  if s.team then
   -- Rotate the live slots on each cast. All clients use the same order.
   q.slots={}
   own=false
   for j=1,#q.people do
    q.people[j]=s.raid[j+4]
    if j<=s.team.count then
     local slot=1+((ordinal-1)*#q.people+j-1)%s.team.count
     q.slots[j]=slot
     if slot==s.team.slot then q.personal=j;own=true;q.people[j]=s.player end
    end
   end
   q.nextTether=own and s.time+1 or nil
  end
  q.goals={}
  for j=1,#q.people do
   local a=pi/2+(j-1)*2*pi/#q.people
   q.goals[j]=point(q.station.x+cos(a)*.265,q.station.y+sin(a)*.265)
  end
  q.goal=q.goals[q.personal or 1]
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
-- Assign by side of the starting formation. Crossing the room would let a
-- late runner steal the first tick of somebody else's lane.
local shifts={{5,6,7},{4,8,9},{3,2,10},{1,12,11}}
local function startForge(s)
 local f={start=s.time,ends=s.phase<3 and F.phaseAt[s.phase+1] or F.forgeAt[3]+31,
  charge=0,soaked=0,next=s.time+1,lanes={}}
 for i=1,4 do
  local x=(i-2.5)*.37
  f.lanes[i]={a=point(x,-sqrt(s.radius^2-x*x)),b=point(x*.18,.75),i=i}
 end
 f.own=s.phase==1 and (s.seed%2==0 and 1 or 4) or (s.seed%2==0 and 4 or 1)
 f.swapAt=s.time+BEAM_OPEN_DELAY+(F.beamSwapStacks-1)+.25
 f.cover,f.enabled,f.ownSoaks=f.lanes[f.own],true,0
 -- Leave the lane between turns so that the 15-second debuff can expire.
 f.duty={}
 for j,lane in ipairs(f.lanes) do
  for k,i in ipairs(shifts[j]) do
   local t=.32+.08*k
   local x,y=lane.a.x+(lane.b.x-lane.a.x)*t,lane.a.y+(lane.b.y-lane.a.y)*t
   f.duty[i]={lane=j,turn=k-1,stand=point(x,y),wait=point(x+(k==2 and -.08 or .08),y)}
  end
 end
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
  s.nextObliteration=s.nextObliteration or s.time+2
  playerHit(s,14);raidHit(s,14+(s.obliteration-1)*2.5,"overload")
 else
  s.cleared=s.cleared+1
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
local bossHome,bossForge=point(0,-.20),point(0,.66)
local function moveNPCs(s)
 local q,m,h,f=s.weapon,s.matrixCast,s.hammer,s.forge
 move(s.boss,f and bossForge or bossHome,.23)
 local shift,ownTurn
 if f and f.enabled then
  shift=math.max(0,1+math.floor((s.time-f.swapAt)/F.beamSwapStacks))
  ownTurn=f.reliefAt and math.floor((s.time-f.reliefAt)/F.beamSwapStacks) or shift-1
  f.helper=s.raid[shifts[f.own][1+max(0,ownTurn)%3]]
 end
 for i,a in ipairs(s.raid) do
  local go=s.lens and a.spread or a.home
  if m then
   for lane,p in ipairs(m.players) do
    if p==a then go=m.cells[lane][3]
    elseif m.secondary[lane]==a then go=m.cells[lane][2] end
   end
  end
  if h and i==h.tank then go=point(s.boss.x+cos(h.yaw)*.24,s.boss.y+sin(h.yaw)*.24) end
  if q and q.kind=="staff" then
   for j,p in ipairs(q.people) do
    if p==a then
     if q.locked then
      local angle=pi/2+(j-1)*2*pi/#q.people
      go=point(q.center.x+cos(angle)*.29,q.center.y+sin(angle)*.29)
     else go=q.goals[j] end
    end
   end
  elseif q then
   for _,pair in ipairs(q.people) do
    if pair.p==a then go=pair.goal end
   end
  end
  if shift then
   local duty=f.duty[i]
    local turn=duty.lane==f.own and ownTurn or shift
   go=turn>=0 and turn%3==duty.turn and duty.stand or duty.wait
  end
  move(a,go,i<3 and .36 or .34)
 end
end
local function calcWeapon(s)
 local q=s.weapon
 if not q then return end
 if q.nextTether and s.time+1e-8>=q.nextTether and (not q.dispelAt or s.time<q.dispelAt) then
  playerHit(s,q.kind=="staff" and 2.1 or 1)
  q.nextTether=q.nextTether+1
 end
 if q.kind=="staff" then
  if not q.locked then
   local x,y=0,0
   for j,a in ipairs(q.people) do
    if s.team and q.slots and q.slots[j] and j~=q.personal then
     a=s.team.peers[q.slots[j]] or s.raid[j+4]
     q.people[j]=a
    end
    x,y=x+a.x,y+a.y
   end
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
   playerHit(s,37,"staff","inside")
  end
  playerHit(s,7);raidHit(s,7,"staff")
 else
  if q.kind=="arrow" and q.own then playerHit(s,8) end
  for i,l in ipairs(q.lines) do
   local assigned=q.own==i or q.kind=="arrow" and q.own==i-1
   if (not assigned or q.decoy) and dotSeg(s.player.x,s.player.y,l.a,l.b)<.044^2 then
    playerHit(s,22,q.kind,q.own==i and "decoy" or "cross")
   end
   -- Freeze the impact even where a live player was the next leg's origin.
   l.a=point(l.a.x,l.a.y)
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
 if k=="wall" then
  for i=1,#o.segments do
   local a,b,y=F.WallSpan(s,o,i)
   if a and p.x>=a and p.x<=b and abs(p.y-y)<o.r then
    p.slowUntil=s.time+15
    if not o.nextHit or s.time+1e-8>=o.nextHit then
     o.nextHit=s.time+1;playerHit(s,8,k,k)
    end
    break
   end
  end
 else
  local y=F.WallPosition(o,s.time,1)
  local crossing=not o.hit and abs(p.y-y)<o.r
  local hits=0
  for _,a in ipairs(s.raid) do
   local splash=a.lens~=o and abs(a.y-y)<o.r
   if splash then a.lens=o end
   if (crossing or splash) and near(p,a,F.lensRadius) then
    if crossing then hits=hits+1 end
    if splash then playerHit(s,13,k,k) end
   end
  end
  if crossing then
   o.hit=true;playerHit(s,13,hits>0 and k or nil,k)
   if hits>0 then raidHit(s,hits*3,k) end
  end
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
   local hit=2+p.stacks*.52
   raidHit(s,hit/(1+#s.raid),"beam")
   if p==s.player then
    s.playerBeam=s.playerBeam+1
    if l.i==f.own and s.time<=f.swapAt then f.ownSoaks=f.ownSoaks+1 end
    playerHit(s,hit,p.stacks>=13 and "beam" or nil,"stacks")
   end
  else
   f.charge=f.charge+1;s.forgeLeaks=s.forgeLeaks+1
   if l.i==f.own and s.time<f.swapAt then
    f.missed=(f.missed or 0)+1
    if f.missed==2 then f.reliefAt=s.time end
   end
   raidHit(s,1.9,"forge")
  end
 end
 if s.time>=f.swapAt+1 and not f.warned then
  f.warned=true
  if f.ownSoaks==0 then playerHit(s,0,"forge","missed") end
 end
 if f.charge>=37 then wipe(s,"forge") end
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
  player=avatar(0,-.56,"ranged"),boss=avatar(0,-.20,"boss"),raid={},events={},matrices={},
  nextShot=0,playerShots=0,defending=0,defensiveReady=0,invulnerable=0,nextPulse=1,
  mirror=seed%2==0 and 1 or -1,skipOwn={},matrixCount=0,matrixSerial=0,cleared=0,detonated=0,
  obliteration=0,obliterationEnd=0,playerBeam=0,forgeLeaks=0,hammers=0,weaponHits={},mistakes=0,recoveries=0}
 for i=1,F.raidSize do
  local z=i*2*pi/F.raidSize
  local a=avatar(.33*cos(z),.29*sin(z)-.20,i<=2 and "tank" or i<=4 and "healer" or "ranged")
  a.spread,a.home=point(cos(z)*.65,sin(z)*.65),point(cos(z)*.29,sin(z)*.27-.20)
  s.raid[i]=a
 end
 for i=1,3 do s.skipOwn[i]=rnd(s,3)%3 end
 s.fourTethers=checkpoint=="staff4" or checkpoint=="pull4"
 local p=checkpoint=="arrow" and 2 or (checkpoint=="staff" or checkpoint=="staff4") and 3 or 1
 if checkpoint=="lastForge" then p=3;s.time,s.bossHP=F.forgeAt[3]-.5,6.5
 -- Match the upper end of measured melee entries to Staff (30.0–32.1%).
 -- The old 33% start cost more health than a complete run could carry here.
 elseif p>1 then s.time=F.phaseAt[p];s.bossHP=p==2 and 66 or 32;s.skipOwn[p]=0
 elseif checkpoint=="forge" then s.time=F.forgeAt[1]-.5;s.bossHP=73 end
 s.nextPulse=s.time+1;phase(s,p,true)
 return setmetatable({state=s,avatar=EL.Simulation.NewAvatar(),acc=0},F)
end
function F:Defensive()
 local s=self.state
 if not s.result and s.time>=s.defensiveReady then s.defending,s.defensiveReady=s.time+6,s.time+45;return true end
end
function F.MeleeTarget(s)
 if not s.result then return s.boss,.34 end
end
local function bossMultiplier(s)
 return (s.forge and 1.20 or 1)*(1-min(.60,s.matrixCount*.01))
end
function F:Damage()
 local s=self.state
 if s.result or s.time<s.nextShot then return false end
 if s.melee then
  if not EL.InMelee(s,F.MeleeTarget(s)) then return false end
 elseif not near(s.player,s.boss,1.45) then return false end
 -- Melee gives up swings while placing matrices and taking the beam.
 s.bossHP=max(0,s.bossHP-(s.melee and .109 or .087)*bossMultiplier(s))
 s.nextShot=s.time+.49;s.playerShots=s.playerShots+1;s.shotAt=s.time
 return true
end
local function step(self,c)
 local s=self.state
 local t=s.time+dt;s.time=t
 local p=s.player
 EL.Simulation.MoveAvatar(self.avatar,p,c,dt,F.scale,t,(p.slowUntil or 0)>t and .10 or 1,1.02)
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
 stepBeams(s);charged(s)
 if s.nextObliteration and t+1e-8>=s.nextObliteration and s.nextObliteration<=s.obliterationEnd+1e-8 then
  s.nextObliteration=s.nextObliteration+2
  playerHit(s,s.obliteration*5)
  raidHit(s,s.obliteration*6.5,"overload")
 end
 if t>=s.obliterationEnd then s.obliteration,s.nextObliteration=0,nil end
 if t>=s.nextPulse then
  s.nextPulse=s.nextPulse+1
  local stacks=F.BeamStacks(p,t)
  local pulse=(s.static and s.static>t and 4.6 or 0)+(s.forge and 3 or 0)
  playerHit(s,pulse+stacks*.48)
  for _,a in ipairs(s.raid) do stacks=stacks+F.BeamStacks(a,t) end
  raidHit(s,pulse*.68+stacks*.48/(1+#s.raid),stacks>0 and "beam" or "static")
 end
 s.health=min(100,s.health+dt*6.4);s.raidHP=min(100,s.raidHP+dt*4.4)
 s.bossHP=max(0,s.bossHP-dt*.089*bossMultiplier(s))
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
