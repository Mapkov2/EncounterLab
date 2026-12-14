io.stdout:setvbuf("no")
local EL={}
assert(loadfile("EncounterLab/Simulation.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/OracleFight.lua"))("EncounterLab",EL)
local F=EL.OracleFight
local sqrt,abs,cos,sin,pi=math.sqrt,math.abs,math.cos,math.sin,math.pi
local function d(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
local function ang(a,b) return math.atan2(a.y-b.y,a.x-b.x) end
local function diff(a,b) return (a-b+pi)%(2*pi)-pi end
local function xy(x,y) return {x=x,y=y} end
local function polar(b,a,r) return xy(b.x+r*cos(a),b.y+r*sin(a)) end
local function move(p,q)
 local k=sqrt(d(p,q))
 return {yaw=ang(q,p),forward=k>.017 and math.min(1,k/.027) or 0}
end
local function line(p,a,b)
 local x,y=b.x-a.x,b.y-a.y
 local k=math.max(0,math.min(1,((p.x-a.x)*x+(p.y-a.y)*y)/(x*x+y*y)))
 return d(p,xy(a.x+x*k,a.y+y*k))
end
local function tactics(s,mode)
 local p,t,b=s.player,s.time,s.boss
 if s.mind and mode~="mind" then return move(p,s.mind) end
 if s.mind and mode=="mind" then return move(p,xy(0,-.8)) end
 if s.beam then
  local q=s.beam
  local a=F.BeamAngle(q,t)
  if mode=="beam" then return move(p,polar(b,a,.34)) end
  if t<q.active then return move(p,polar(b,a+q.dir*.9,.27)) end
  return move(p,polar(b,a+q.dir*1.03,.30))
 end
 for _,m in ipairs(s.dangers) do
  if m.key=="hammer" and m.target==p then
   if mode=="hammer" then return move(p,b) end
   return move(p,xy(.52,-.63))
  end
 end
 local aim=xy(.14,-.38)
 local dist
 for _,r in ipairs(s.rifts) do
  if r.own and not r.hole and r.mass>0 and mode~="rift" and (not dist or d(p,r)<dist) then aim,dist=r,d(p,r) end
 end
 for _,l in ipairs(s.threads) do
  if t>=l.active-.68 and t<l.ends and line(aim,l.a,l.b)<.08^2 then
   local a=ang(l.b,l.a)+pi/2
   local q=polar(aim,a,.135)
   aim=d(q,p)<d(p,polar(aim,a+pi,.135)) and q or polar(aim,a+pi,.135)
  end
 end
 for _,a in ipairs(s.adds) do
  if a.role=="shade" and a.hp>0 and a.target==p and d(p,a)<.24^2 then
   if mode=="shade" then return move(p,a) end
   local q=polar(p,ang(p,a),.23)
   aim=d(q,xy(0,0))>.77^2 and polar(p,ang(p,a)+pi/2,.27) or q
  end
 end
 for _,m in ipairs(s.dangers) do
  if m.key=="waves" and abs(diff(ang(aim,m),m.dir))<.84 then
   local l,r=polar(m,m.dir+.98,.31),polar(m,m.dir-.98,.31)
   aim=d(l,p)<d(r,p) and l or r
  end
  if m.key=="leap" and (d(aim,m)<.15^2 or d(p,m)<.15^2) and mode~="hammer" then
   local a=d(p,m)>.004^2 and ang(p,m) or 0
   aim=polar(m,a,.22)
  end
  if m.key=="discharge" and d(aim,m)<.25^2 then aim=xy(.06,-.26) end
 end
 for _,z in ipairs(s.zones) do
  if d(aim,z)<(z.r+.035)^2 then aim=polar(z,ang(aim,z)+.1,z.r+.065) end
 end
 return move(p,aim)
end
local function pull(seed,mode,chapter)
 local f=F.New(seed,chapter)
 local s=f.state
 local seen,prior={},nil
 while s.time<495 and not s.result do
  f:Advance(.10,tactics(s,mode))
  if mode~="dps" and s.time%2.1<1.78 then f:Damage() end
  local k=F.ActiveCast(s)
  if k and k.add then
   local a=k.add
   if a.role=="mage" then if mode~="blind" then f:Kick() end
   elseif mode=="stack" and #s.bursts>0 then f:Kick()
   elseif mode~="kick" and mode~="stack" and s.time>=a.kickAt and #s.bursts==0 then f:Kick() end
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
 local f=F.New(41,"final")
 local s=f.state
 local endAt=s.time+.01
 local m={key="mind",x=0,y=.5,r=.205,ends=endAt}
 s.dangers={m};s.mind=m;s.events={}
 s.player.x,s.player.y=0,-.8
 f:Advance(.02,{})
 assert(s.disorientedUntil and s.disorientedUntil-s.time>9.9,"a missed Mind Crush must apply 10 seconds of Shattered Mind")
 local x,y=s.player.x,s.player.y
 f:Advance(.20,{yaw=math.pi/2,forward=1})
 assert(math.abs(s.player.x-x)+math.abs(s.player.y-y)<1e-8 and not f:Damage(),"Shattered Mind must lock controls")
end
do
 local f=F.New(1);local s=f.state
 s.time=27.03
 for i,e in ipairs(s.events) do if e.key=="phantom" then s.index=i;break end end
 f:Advance(.02,{})
 local q=F.ActiveCast(s)
 assert(q and q.key=="phantom","scenario must give the player Devour Soul")
 assert(s.devourAbsorb and s.devourAbsorb>0,"Devour Soul must begin with a personal healing absorb")
 local health,absorb=s.health,s.devourAbsorb
 for i=1,11 do f:Advance(.10,{}) end
 assert(s.health<health and s.devourAbsorb<absorb,"active Devour Soul ticks and absorbs incoming healing")
 for i=1,35 do f:Advance(.10,{}) end
 assert(s.devourLink==q.add and s.devourAbsorb>0 and s.health<health-10,"ordinary healing must not clear a live channel after three seconds")
 s.bursts={{ends=s.time+2.25,next=s.time+1,ticks=3}}
 q.add.kickAt=s.time
 local wait,slot=F.KickWindow(s)
 assert(math.abs(wait-2.25)<.001 and slot==q.add.slot,"personal kick respects an ongoing raid burst")
 s.player.x,s.player.y=q.add.x,q.add.y
 assert(f:Kick(),"the linked target can stop Devour Soul")
 assert(s.devourAbsorb==0 and not s.devourLink and not F.ActiveCast(s),"interrupt clears the personal healing absorb")
end
do
 local f=F.New(1);local s=f.state
 s.time=40;s.events={};s.nextWhisper=60
 s.adds={{hp=1,x=s.player.x,y=s.player.y,role="phantom",target=s.player,castStart=39,ends=44}}
 s.bursts={{ends=42,next=40.5,ticks=3}}
 local hp=s.raidHP
 assert(f:Kick(),"overlap scenario must interrupt")
 assert(s.raidHP==hp and s.lastMistake.detail=="stacked","record early interrupt but do not add a fabricated instant hit")
 for i=1,12 do f:Advance(.1,{}) end
 assert(#s.bursts==2 and s.raidHP<hp,"overlapping bursts tick separately")
end
local modes={{"rift",nil,"unsoaked"},{"kick",nil,"missedKick"},{"stack",nil,"stacked"},{"blind","turalyon","blind"},
 {"dps","turalyon","deadline"},{"dps","arator","deadline"},{"beam","final","beam"},{"mind","final","missedSoak"},
 {"hammer","turalyon","healBoss"},{"shade",nil,"caught"}}
local times,wins,neg,failures={},0,0,0
for i=1,50 do
 local c=modes[i-40] or {}
 local mode=c[1] or "standard"
 local s,m=pull(8127+i*131,mode,c[2])
 local ok
 if i<=40 then
  ok=s.result=="won" and #s.history==4 and s.history[2].at>=126 and s.history[2].at<126.1
     and s.rallyCount==3 and s.memoriesSaved>=9 and s.riftsClosed>=24 and s.kicks>=2 and s.beamSweeps>=3 and s.mindSoaks>=2
  if ok then wins=wins+1;times[#times+1]=s.time end
 elseif c[3]=="deadline" then ok=s.failKey=="deadline" and s.bossHP>0
 else ok=m[c[3]]~=nil end
 if i>40 and ok then neg=neg+1 end
 if not ok then failures=failures+1 end
 local history={}
 for j,p in ipairs(s.history) do history[j]=(("%.1f / %.1f%%"):format(p.at,p.hp)) end
 local misses={}
 for k,n in pairs(m) do misses[#misses+1]=k..":"..n end
 table.sort(misses)
 print(("%02d %s %s %.1fs result=%s key=%s entries=%s rifts=%d/%d memories=%d rally=%d beam=%d soaks=%d kicks=%d mistakes=%s"):format(
   i,ok and "PASS" or "FAIL",mode,s.time,tostring(s.result),tostring(s.failKey),table.concat(history,", "),s.riftsClosed,
   s.blackHoles,s.memoriesSaved,s.rallyCount,s.beamSweeps,s.mindSoaks,s.kicks,table.concat(misses,",")))
end
table.sort(times)
print(("ORACLE 50 PULLS: %d full-pull KOs (%.1f-%.1fs), %d deliberate failure runs, %d test failures"):format(wins,times[1] or 0,times[#times] or 0,neg,failures))
os.exit(failures==0 and 0 or 1)

