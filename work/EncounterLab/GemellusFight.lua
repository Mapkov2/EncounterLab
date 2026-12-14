local _,EL=...
local F={}; F.__index=F; EL.GemellusFight=F
local min,max,sqrt,cos,sin,pi,abs=math.min,math.max,math.sqrt,math.cos,math.sin,math.pi,math.abs
local fixed=1/60
F.scale=31
F.names={sear="Psychic Sear",rip="Cosmic Rip",zone="Null Zone",gravity="Gravity Pulse",blast="Galactic Blast",
 cinders="Astral Cinders",wrack="Wrack",stars="Proliferate",invaders="Cosmic Invaders",swarm="Leader of the Swarm",
 pair="Two From One",silence="Silent Oblivion",edge="Platform Fall",enrage="Proliferate: Enrage",dust="Candescent Stardust"}
F.layouts={"invaders","swarm","pair"}
F.proliferate={99.016,201.263,303.495,405.727}
local timelines={
 {sear={5.576,40.863,75.328},rip={16.283,64.174},blast={20.161,39.639,56.674,74.109},gravity={23.836,70.457},cinders={11.856,33.778,54.463,82.126},mercurial={34.993}},
 {sear={127.168,162.434},rip={137.867,185.421},blast={141.715,161.212,178.237},gravity={145.625,191.70},cinders={133.940,155.444,176.517},mercurial={156.156}},
 {sear={228.600,262.809},rip={239.335,287.059},blast={243.621,261.098,278.786},gravity={246.061,292.143},cinders={235.393,256.454,277.073},mercurial={258.0}},
 {sear={328.995,364.105},rip={340.087,387.366},blast={343.114,362.890,380.314},gravity={346.762,392.875},cinders={336.154,357.526,378.599},mercurial={360.0}},
}
local function xy(x,y) return {x=x,y=y} end
local function len(x,y) return sqrt(x*x+y*y) end
local function d(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
local function hit(a,b,r) return d(a,b)<r*r end
local function point(a,r) return xy(cos(a)*r,sin(a)*r) end
local function round(s,n) s.rng=s.rng*48271%2147483647;return s.rng%n+1 end
local function unit(x,y,role) return {x=x,y=y,z=0,yaw=pi/2,role=role} end
local function go(a,b,speed)
 local x,y=b.x-a.x,b.y-a.y
 local l=len(x,y)
 if l<.001 then a.moving=false;return end
 local dl=min(l,speed*fixed)/l
 a.x,a.y,a.yaw,a.moving=a.x+dl*x,a.y+dl*y,math.atan2(y,x),true
end
local function mistake(s,k,detail)
 if not s.lastMistake or s.lastMistake.key~=k or s.time-s.lastMistake.time>3.1 then
  s.lastMistake={time=s.time,key=k,name=F.names[k],detail=detail};s.mistakes=s.mistakes+1
 end
end
local function fail(s,k)
 if not s.result then s.result,s.failKey,s.reason="failed",k,F.names[k] end
end
local function damage(s,n,k,detail)
 if k then mistake(s,k,detail) end
 if s.time>=s.invuln then
  s.health=s.health-n*(s.personal>s.time and .49 or 1)
  if s.health<=0 then s.health,s.invuln=36,s.time+2.7;s.recoveries=s.recoveries+1 end
 end
end
local function hurtRaid(s,n,k)
 s.raidHP=max(0,s.raidHP-n)
 if s.raidHP<=0 then fail(s,k) end
end
local function knock(p,from,amount)
 local x,y=p.x-from.x,p.y-from.y
 local r=max(.001,len(x,y))
 p.x,p.y=p.x+amount*x/r,p.y+amount*y/r
end
local function outside(s)
 local p=s.player
 local r=len(p.x,p.y)
 if r>.962 then
  p.x,p.y=p.x/r*.73,p.y/r*.73;p.z=0
  damage(s,120,"edge","fall")
 end
end
function F.Classify(nodes)
 local seen,groups={},{ }
 for i,a in ipairs(nodes) do
  if not seen[i] then
   seen[i]=true
   local todo={i};local ix=1;local x,y=0,0
   while ix<=#todo do
    local v=nodes[todo[ix]]
    x,y=x+v.x,y+v.y
    for j,b in ipairs(nodes) do
     if not seen[j] and hit(v,b,.118) then seen[j]=true;todo[#todo+1]=j end
    end
    ix=ix+1
   end
   groups[#groups+1]={x=x/#todo,y=y/#todo,size=#todo,slots=todo}
  end
 end
 local big,small,other=0,0,0
 for _,g in ipairs(groups) do
  if g.size>=4 then big=big+1 elseif g.size==1 then small=small+1 else other=other+1 end
 end
 local name=other==0 and (big==0 and small>0 and "invaders" or big==1 and small>0 and "swarm" or big==2 and small==0 and "pair") or nil
 return name,groups,big,small,other
end
local function nodes(s)
 local out={s.player}
 for _,a in ipairs(s.raid) do out[#out+1]=a end
 return out
end
local function goals(s,k)
 local p=s.proliferate
 local tilt=(p.wave-1)*pi/5+(s.seed%7)*pi/28
 local out={}
 local n=#s.raid+1
 local stackRole=(s.seed+p.wave)%3~=0
 local centerA=point(tilt,.37)
 local centerB=point(tilt+pi,.37)
 for i=1,n do
  local a=tilt+(i-1)*2*pi/n
  if k=="pair" then
   local spot=i<=5 and centerA or centerB
   out[i]=xy(spot.x+cos(a)*.035,spot.y+sin(a)*.035)
  elseif k=="swarm" and (stackRole and i<=4 or not stackRole and i>=2 and i<=5) then
   out[i]=xy(centerA.x+cos(a)*.035,centerA.y+sin(a)*.035)
  else
   out[i]=point(a,.64)
  end
 end
 p.goals=out;p.goal=out[1]
end
function F:SetPlan(k)
 local s=self.state
 if s.result or s.shattered[k] or not (k=="pair" or k=="swarm" or k=="invaders") then return false,"used" end
 if s.proliferate and s.proliferate.ends-s.time<2.8 then return false,"locked" end
 s.plan=k
 if s.proliferate then goals(s,k) end
 return true
end
local function suggest(s)
 for _,k in ipairs(F.layouts) do if not s.shattered[k] then return k end end
end
local function beginProliferate(s,n)
 s.wave=n
 s.proliferate={wave=n,start=s.time,ends=F.proliferate[n]}
 s.plan=s.plan and not s.shattered[s.plan] and s.plan or suggest(s)
 goals(s,s.plan)
end
local function spawn(s,k,x,y,hp,at)
 s.addSeq=s.addSeq+1
 local a=unit(x,y,k);a.id=s.addSeq;a.hp=hp;a.max=hp;a.next=at or s.time+3;a.gen=0
 s.adds[#s.adds+1]=a
 return a
end
local function poolDamage(s,pool,amount)
 pool.hp=max(0,pool.hp-amount)
 for _,a in ipairs(pool.members) do
  if not a.split then
   a.hp=pool.hp
   if a.hp==0 then a.deadAt=s.time;a.ends=nil end
  end
 end
end
local function splitMercurial(s,a)
 local pool=a.pool
 -- All visible copies track one effective pool; splitting must not refill it.
 a.hp=0;a.deadAt=s.time;a.split=true;a.ends=nil
 local one=spawn(s,a.role,a.x-.058,a.y+.018,pool.hp,s.time+1.25)
 local two=spawn(s,a.role,a.x+.058,a.y-.018,pool.hp,s.time+1.5)
 one.gen,two.gen=a.gen+1,a.gen+1
 one.pool,two.pool,one.max,two.max=pool,pool,pool.max,pool.max
 pool.members[#pool.members+1]=one;pool.members[#pool.members+1]=two
 s.splits=s.splits+1
end
local function finishProliferate(s)
 local p=s.proliferate
 local k,groups=F.Classify(nodes(s))
 s.stars=groups;s.starUntil=s.time+6;s.proliferate=nil
 if not k or s.shattered[k] or s.wave>=4 then
  s.enraged=s.time;s.nextRage=s.time+.65
  mistake(s,"stars",s.wave>=4 and "fourth" or k and "repeated" or "invalid")
  return
 end
 local large={}
 local small={}
 for _,g in ipairs(groups) do
  if g.size>=4 then large[#large+1]=g else small[#small+1]=g end
 end
 for i,g in ipairs(large) do spawn(s,"major",g.x,g.y,86,s.time+4+i*.52) end
 -- Each isolated star produces a Minoris at the actual player's location.
 -- On the reference pull the first four-second casts completed 9.68 s
 -- and 9.26 s after Proliferate. Later casts depend on interrupts.
 local first=k=="invaders" and 5.68 or 5.26
 for _,g in ipairs(small) do
  spawn(s,"minor",g.x,g.y,25,s.time+first)
 end
 s.constellation={name=k,start=s.time,ends=s.time+20}
 hurtRaid(s,12,"stars")
end
local function incoming(s,a,k,at,detail)
 local o={key=k,x=a.x,y=a.y,r=k=="rip" and .115 or .113,at=at,detail=detail,from=a}
 s.markers[#s.markers+1]=o
 return o
end
local function target(s,which,count,own)
 local chosen={}
 if own then chosen[1]=s.player end
 if which=="rip" then
  chosen[#chosen+1]=s.raid[1];chosen[#chosen+1]=s.raid[2]
 end
 local off=round(s,8)
 for j=1,8 do
  if #chosen>=count then break end
  local a=s.raid[3+(off+j-1)%8]
  chosen[#chosen+1]=a
 end
 return chosen
end
local function sear(s,from)
 local own=(s.eventSeq+s.seed)%3~=0
 for i,a in ipairs(target(s,"sear",from and 2 or 4,own)) do
  local m=incoming(s,a,"sear",s.time+1.02,"sear")
  m.r=.114;m.ends=m.at+6;m.next=m.at
 end
end
local function rip(s,from)
 local amp=s.shattered.pair and not from
 local own=amp or (s.eventSeq+s.seed)%3~=0
 for i,a in ipairs(target(s,"rip",amp and 8 or from and 3 or 5,own)) do
  local m=incoming(s,a,"rip",s.time+2.02,"ripSpot")
  local ang=math.atan2(a.y,a.x)
  if a==s.player then ang=s.player.y<0 and -pi/2+((s.eventSeq%3)-1)*.43 or pi+((s.eventSeq%3)-1)*.37 end
  m.drop=point(ang,.735);m.radius=.108
 end
end
local function gravity(s,from)
 local b=from or s.boss
 s.pulses[#s.pulses+1]={x=b.x,y=b.y,start=s.time,ends=s.time+2.0,next=s.time+.5,
  empowered=not from and s.shattered.swarm,from=from}
end
local function blast(s)
 local a=s.raid[s.tank]
 s.blast={target=a,x=a.x,y=a.y,ends=s.time+1.01}
 s.tank=3-s.tank
end
local function cinders(s,from)
 local own=(s.eventSeq+s.seed)%4<2
 for _,a in ipairs(target(s,"cinders",from and 1 or 2,own)) do
  if a==s.player then
   s.cindersUntil=s.time+40;s.dispelAt=s.time+4.0+(s.seed%3)*.65
  end
 end
 if s.shattered.invaders then
  s.wrackPending=(s.wrackPending or 0)+14;s.wrackAt=s.time+4
 end
end
local function process(s,e)
 s.eventSeq=s.eventSeq+1
 local name=e.key
 if name=="stars" then beginProliferate(s,e.i)
 elseif name=="sear" then sear(s)
 elseif name=="rip" then rip(s)
 elseif name=="gravity" then gravity(s)
 elseif name=="blast" then blast(s)
 elseif name=="cinders" then cinders(s)
 elseif name=="mercurial" then
  local q=point(math.atan2(s.boss.y,s.boss.x)+pi,.42)
  local a=spawn(s,"mercurial",q.x,q.y,128,s.time+.84)
  a.pool={hp=a.hp,max=a.max,members={a}}
 end
end
local function seal(s)
 local c=s.constellation
 if not c then return end
 local n=0
 for _,a in ipairs(s.adds) do if a.hp>0 and a.role~="mercurial" then n=n+1 end end
 if n==0 and not c.earned then
  c.earned=true;s.shattered[c.name]=true;s.shatterCount=s.shatterCount+1
  s.plan=suggest(s);s.lastShatter=c.name;s.shatterAt=s.time
 end
 if c.earned or s.time>=c.ends then
  c.shieldDown=true
  if c.earned then s.constellation=nil end
 end
end
local function events(s)
 for index=#s.events,1,-1 do
  local e=s.events[index]
  if s.time>=e.at then table.remove(s.events,index);process(s,e) end
 end
end
local function findCast(s)
 local best
 for _,a in ipairs(s.adds) do
  if a.hp>0 and a.ends and not a.uninterruptible and hit(a,s.player,.57) and (not best or a.ends<best.ends) then best=a end
 end
 return best
end
F.FindCast=findCast
function F:Kick()
 local s=self.state
 if s.result or s.nextKick>s.time then return false,"cooldown" end
 local a=findCast(s)
 if not a then return false,"noCast" end
 s.nextKick=s.time+14;s.kicks=s.kicks+1
 if a.role=="mercurial" and a.gen<3 then
  a.pool.assisted=true
  splitMercurial(s,a)
 else a.next=s.time+5.0;a.ends=nil end
 return true
end
function F:Defensive()
 local s=self.state
 if not s.result and s.defensiveReady<=s.time then s.personal,s.defensiveReady=s.time+6,s.time+45;return true end
end
function F:Damage()
 local s=self.state
 if s.result or s.nextShot>s.time or s.silenced>s.time then return false end
 s.nextShot=s.time+.47;s.shots=s.shots+1;s.shotAt=s.time
 local nearest,best
 for _,a in ipairs(s.adds) do
  local r=d(a,s.player)
  if a.hp>0 and r<.86^2 and (not best or r<best) then nearest,best=a,r end
 end
 if nearest then
  if nearest.pool then poolDamage(s,nearest.pool,12)
  else
   nearest.hp=max(0,nearest.hp-12)
   if nearest.hp==0 then nearest.deadAt=s.time end
  end
  s.shotTarget=nearest
 else
  local shield=s.constellation and not s.constellation.shieldDown and .01 or 1
  s.bossHP=max(0,s.bossHP-.070*(1+.20*s.shatterCount)*shield)
  s.shotTarget=s.boss
 end
 return true
end
function F.New(seed,chapter)
 seed=max(1,min(2147483646,math.floor(tonumber(seed) or 1)))
 local s={seed=seed,rng=seed,time=0,phase=1,wave=0,health=100,raidHP=100,bossHP=100,radius=.962,
  player=unit(.02,-.40,"ranged"),boss=unit(0,.12,"boss"),raid={},events={},adds={},markers={},zones={},pulses={},
  tank=1,plan="invaders",shattered={},shatterCount=0,stars={},starUntil=0,addSeq=0,eventSeq=0,
  nextKick=0,nextShot=0,nextDust=2,personal=0,defensiveReady=0,invuln=0,silenced=0,shots=0,kicks=0,splits=0,mistakes=0,
  recoveries=0,wrack=0,cindersUntil=0,dispelAt=0,chapter=chapter or "pull"}
 for i=1,10 do local o=point(i*2*pi/10,i<=2 and .24 or .42);s.raid[i]=unit(o.x,o.y,i<=2 and "tank" or i<=4 and "healer" or "ranged") end
 local offset=chapter=="swarm" and 2 or chapter=="pair" and 3 or chapter=="stars" and 1 or 0
 if offset>0 then
  s.time=F.proliferate[offset]-11;s.nextDust=s.time+2;s.bossHP=offset==1 and 78 or offset==2 and 58 or 36
  for i=1,offset-1 do s.shattered[F.layouts[i]]=true;s.shatterCount=i end
  s.plan=F.layouts[offset]
 end
 for i,phase in ipairs(timelines) do
  for k,list in pairs(phase) do
   for _,at in ipairs(list) do
    local lead=k=="sear" and 1.02 or k=="rip" and 2.02 or k=="blast" and 1.01 or k=="gravity" and 1.0 or 0
    if at-lead>=s.time then s.events[#s.events+1]={key=k,at=at-lead,i=i} end
   end
  end
  if F.proliferate[i]-9>=s.time then s.events[#s.events+1]={key="stars",at=F.proliferate[i]-9,i=i} end
 end
 return setmetatable({state=s,avatar=EL.Simulation.NewAvatar(),acc=0},F)
end
local function npc(s)
 for i,a in ipairs(s.raid) do
  local goal
  if s.proliferate then goal=s.proliferate.goals[i+1] end
  if not goal then
   for _,m in ipairs(s.markers) do if m.from==a then goal=m.drop end end
  end
  goal=goal or point(i*2*pi/10,i<=2 and .22 or .41)
  go(a,goal,.34)
 end
end
local function addTick(s)
 for _,a in ipairs(s.adds) do
  if a.hp>0 then
   local rate=a.role=="minor" and 2.3 or a.role=="major" and 5.2 or 9.0
   if a.pool then
    local pool=a.pool
    if pool.assisted then
     local angle=(a.id%8)*pi/4
     go(a,xy(s.boss.x+.095*cos(angle),s.boss.y+.095*sin(angle)),.15)
    end
    if pool.lastTick~=s.time then
     pool.lastTick=s.time
     local stacked=0
     for _,m in ipairs(pool.members) do
      if m.hp>0 and hit(m,s.boss,.22) then stacked=stacked+1 end
     end
     -- Split copies only contribute extra cleave once pulled onto the boss.
     poolDamage(s,pool,rate*(1+.36*max(0,stacked-1))*fixed)
    end
   else a.hp=max(0,a.hp-rate*fixed) end
   if a.hp==0 then a.deadAt=s.time;a.ends=nil
   elseif a.ends and a.pool and a.pool.assisted and a.assistAt and s.time>=a.assistAt then
    if a.gen<3 then splitMercurial(s,a)
    else a.ends=nil;a.next=s.time+4 end
   elseif a.ends and a.ends<=s.time then
    if a.role=="mercurial" then
     s.silenced=s.time+12;damage(s,19,"silence","failure");hurtRaid(s,13,"silence")
    elseif a.role=="minor" then sear(s,a) end
    a.ends=nil;a.next=s.time+4+(a.id%4)
   elseif not a.ends and s.time>=a.next then
    if a.role=="major" then
     if a.nextKind=="rip" then rip(s,a);a.nextKind="gravity" else gravity(s,a);a.nextKind="rip" end
     a.next=s.time+5.0;a.uninterruptible=true
    else
     a.ends=s.time+(a.role=="mercurial" and 3.2 or 4)
     if a.pool then a.assistAt=s.time+.26+(a.id%3)*.10 end
    end
   end
  end
 end
end
local function run(self,control)
 local s,p=self.state,self.state.player
 s.time=s.time+fixed
 local t=s.time
 EL.Simulation.MoveAvatar(self.avatar,p,control,fixed,F.scale,t,(p.slow or 0)>t and .65 or 1,1.05)
 outside(s);events(s);npc(s)
 if s.proliferate and t>=s.proliferate.ends then finishProliferate(s) end
 if s.enraged and t>=s.nextRage then
  s.nextRage=t+.65;damage(s,24);hurtRaid(s,15+(t-s.enraged)*2.8,"enrage")
 end
 if s.blast and t>=s.blast.ends then
  local b=s.blast
  b.target.blastStacks=(b.target.blastUntil or 0)>t and (b.target.blastStacks or 0)+1 or 1
  b.target.blastUntil=t+30
  if hit(p,b.target,.10) then damage(s,29,"blast","tank");knock(p,s.boss,.12) end
  s.blast=nil
 end
 for i=#s.markers,1,-1 do
  local m=s.markers[i]
  if m.from then m.x,m.y=m.from.x,m.from.y end
  if m.key=="sear" and m.ends then
   if t>=m.ends then table.remove(s.markers,i)
   elseif t>=(m.next or m.at) then
    m.next=(m.next or m.at)+1
    if m.from==p then damage(s,2.4)
    elseif hit(p,m,m.r) then damage(s,6,"sear","blue") end
   end
  elseif t>=m.at then
   if m.key=="rip" then
    s.zones[#s.zones+1]={x=m.x,y=m.y,r=.095,at=t,ends=t+120}
    if m.from==p then
     if len(p.x,p.y)<.51 then mistake(s,"rip","ripSpot") end
     s.ripUntil=t+22
    elseif hit(p,m,m.r) then damage(s,14,"rip","clipped");s.ripUntil=t+22 end
   elseif hit(p,m,m.r) then
    damage(s,14,"sear","blue")
   end
   table.remove(s.markers,i)
  end
 end
 for _,z in ipairs(s.zones) do
  if z.ends>t and ((z.at+.80)<t) and hit(p,z,z.r) and (p.zoneReady or 0)<t then
   p.zoneReady=t+2.1;p.slow=t+.95
   damage(s,12,"zone","zone")
  end
 end
 for i=#s.pulses,1,-1 do
  local g=s.pulses[i]
  if t>=g.ends then table.remove(s.pulses,i)
  elseif t>=g.next then
   g.next=t+.68
   knock(p,g,g.empowered and .121 or .061)
   if len(p.x,p.y)>.96 then
    mistake(s,"gravity",g.empowered and "empower" or "fall");outside(s)
   end
   damage(s,g.empowered and 10 or 6)
   hurtRaid(s,g.empowered and 6 or 3,"gravity")
  end
 end
 addTick(s);seal(s)
 if s.dispelAt>0 and t>=s.dispelAt then s.cindersUntil=0;s.dispelAt=0 end
 if t>=s.nextDust then
  s.nextDust=t+2
  local dot=(s.cindersUntil>t and 8 or 0)+((s.ripUntil or 0)>t and 5 or 0)
  damage(s,4.0*(1+(3-s.shatterCount)*.05+s.shatterCount*.10)+dot)
  hurtRaid(s,4.9+s.shatterCount*.43+s.wrack*.08,"dust")
 end
 if s.wrackPending and t>=(s.wrackAt or 0) then
  s.wrack=s.wrack+s.wrackPending;s.wrackPending=nil
 end
 if s.wrack>0 then s.wrack=max(0,s.wrack-3.1*fixed) end
 s.health=min(100,s.health+6.6*fixed);s.raidHP=min(100,s.raidHP+(3.8-s.wrack*.024)*fixed)
 local shield=s.constellation and not s.constellation.shieldDown and .01 or 1
 s.bossHP=max(0,s.bossHP-.099*fixed*(1+.20*s.shatterCount)*shield)
 if s.bossHP<=0 and not s.result then s.result="won" end
 s.phase=min(4,s.wave+1)
end
function F:Advance(elapsed,c)
 if self.state.result then return end
 c=c or {}
 if c.jump then self.avatar._jumpQueued=true end
 self.acc=self.acc+min(.25,elapsed)
 while self.acc>=fixed-1e-8 and not self.state.result do
  local m=self.state.lastMistake;self.acc=max(0,self.acc-fixed)
  run(self,c)
  if self.learningStops and m~=self.state.lastMistake then self.acc=0;break end
 end
end
