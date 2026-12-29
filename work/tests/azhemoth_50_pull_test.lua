io.stdout:setvbuf("no")
local EL={}
for _,file in ipairs({"Namespace.lua","WorldcoreMelee.lua","Simulation.lua","Azhemoth.lua","AzhemothRaid.lua","AzhemothGuide.lua","Rehearsal.lua","Persistence.lua"}) do
 assert(loadfile("EncounterLab/"..file))("EncounterLab",EL)
end
local A=EL.Azhemoth
local sin,cos,pi,sqrt,abs,min,max=math.sin,math.cos,math.pi,math.sqrt,math.abs,math.min,math.max
local function xy(x,y) return {x=x,y=y} end
local center=xy(0,0)
local function at(a,r,b) b=b or center;return xy(b.x+cos(a)*r,b.y+sin(a)*r) end
local function ang(a,b) b=b or center;return math.atan2(a.y-b.y,a.x-b.x) end
local boundaries={}
for i=0,1439 do boundaries[i]=A.Boundary(i*pi/720) end
local function boundary(a) return boundaries[math.floor(a*720/pi+.5)%1440] end
local function d(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
local function near(a,b,r) return d(a,b)<r*r end
local function line(p,a,b)
 local x,y=b.x-a.x,b.y-a.y
 local l=x*x+y*y
 if l<.0001 then return d(p,a) end
 local k=max(0,min(1,((p.x-a.x)*x+(p.y-a.y)*y)/l))
 return d(p,xy(a.x+x*k,a.y+y*k))
end
local function choose(p,points,score)
 local result,best
 for _,q in ipairs(points) do
  local a=score(q)+d(p,q)*.009
  if not best or a<best then best,result=a,q end
 end
 return result
end
local function safe(s,q,withCrystals)
 local n=0
 for _,h in ipairs(s.crust) do
  if near(h,q,(s.burnStart and .25 or 1)*h.radius+2) then n=n+104 end
 end
 if withCrystals then
  local b=s.boss
  for _,h in ipairs(s.wallCrystals) do
   if line(q,h,b)<3.8^2 then n=n+280 end
  end
 end
 for _,h in ipairs(s.spike and s.spike.others or {}) do
  local v=s.raid[h.raider]
  if near(h,q,10) or v and near(v,q,10) then n=n+280 end
 end
 local front=s.bossPath
 if front and near(front,q,13) then n=n+160 end
 return n
end
local function wallAim(s,h)
 local p=s.player
 local options={}
 for i=0,30 do
  local t=h.angle+(i%2==0 and 1 or -1)*math.ceil(i/2)*pi/35
  for _,r in ipairs({19,28}) do
   local q=at(t,r,h)
   if near(q,center,boundary(ang(q))-7) then options[#options+1]=q end
  end
 end
 table.sort(options,function(a,b)
  return d(a,p)+(safe(s,a,false)*50) < d(b,p)+(safe(s,b,false)*50)
 end)
 local candidate
 for _,q in ipairs(options) do
  local x,y=A.WallTarget(h.x,h.y,q.x,q.y,h.angle)
  if not A.SlingConflict(s,x,y) then candidate=q;break end
 end
 return candidate
end
local function drive(p,q,step)
 local l=sqrt(d(p,q))
 return {yaw=ang(q,p),forward=l>.10 and min(1,l/(step*7.5)) or 0,shoot=true}
end
local function tactic(s,bot,mode)
 local p,t=s.player,s.time
 local first=s.shots[1]
 if first and first.own and not first.locked then
  if bot.volley~=first then bot.volley=first;bot.aim=nil;bot.recalc=0;bot.dodge=nil end
  if mode=="wall" and #s.wallCrystals>0 then
   local h=s.wallCrystals[1]
   if near(h,center,A.Boundary(ang(h))-3.2) then return xy(h.x,h.y) end
  end
  if t>=bot.recalc and (not bot.aim or s.phaseEnds-t>1.3 and s.phaseEnds-t<5.0) then
   bot.recalc=t+.55
   if bot.aim then
    local x,y=A.WallTarget(first.x,first.y,bot.aim.x,bot.aim.y,first.angle)
    if A.SlingConflict(s,x,y) then bot.aim=nil end
   end
   bot.aim=bot.aim or wallAim(s,first)
  end
  return bot.aim or at(first.angle,18,first)
 end
 if first and first.locked then
  local list={}
  for j=0,11 do list[#list+1]=at(j*pi/6,7,p) end
  if not bot.dodge then
   bot.dodge=choose(p,list,function(q)
    local n=safe(s,q,false)
    for _,h in ipairs(s.shots) do
     if line(q,h,xy(h.ex,h.ey))<4.2^2 then n=n+200 end
    end
    return n+d(q,center)*.004
   end)
  end
  return bot.dodge
 end
 if s.aerial then
  local land=s.cycle==1 and 161.115 or 359
  if mode=="cover" and land-t<4.2 then return center end
  if mode~="cover" and #s.cover>0 and land-t<6 then
   local cover=choose(p,s.cover,function(a) return d(p,xy(a.cx,a.cy)) end)
   return xy(cover.cx,cover.cy)
  end
  local dt=.91
  local a=ang(p)
  local r=sqrt(d(p,center))
  local speed=bot.flightDirection or ((math.floor(s.startAngle*100)%2==0) and 1 or -1)
  local q=at(a+speed*.185,max(26,min(34,r+3.0)))
  local list={q,p}
  for j=0,23 do list[#list+1]=at(j*pi/12,7*dt,p) end
  return choose(p,list,function(v)
   local n=d(v,q)*.28
   local r2=sqrt(d(v,center))
   if r2>boundary(ang(v))-2 then n=n+250 end
   if r2>41 then n=n+30+(r2-41)^2 end
   for _,o in ipairs(s.orbs) do
    local start=xy(p.x-o.x,p.y-o.y)
    local after=xy(v.x-o.x-o.dx*13*dt,v.y-o.y-o.dy*13*dt)
    local x=line(center,start,after)
    if x<5^2 then n=n+max(0,5-sqrt(x))^2*33 end
   end
   for _,o in ipairs(s.shardlings) do
    if not o.raider and near(v,o,8) then n=n+9*(8-sqrt(d(v,o)))^2 end
   end
   for _,o in ipairs(s.adds) do
    if not o.broken and o.nextBlast-t<5.0 then
     local dx,dy=v.x-o.x,v.y-o.y
     local front=dx*cos(o.angle)+dy*sin(o.angle)
     local side=dx*-sin(o.angle)+dy*cos(o.angle)
     if front>-1.5 and front<18 and abs(side)<front*.62+3.1 then 
      n=n+1250+(5-(o.nextBlast-t))*220
     end
    end
   end
   return n
  end)
 end
 local returnSoon=s.criticalOverlap and t>=s.criticalOverlap.returnAt-2.6 and t<=s.criticalOverlap.ends
 if s.spike and s.spike.own then
  if mode=="spike" then return xy(0,-12) end
  if bot.spike~=s.spike then bot.spike=s.spike;bot.drop=nil end
  if not bot.drop or returnSoon and not bot.retuned then
   local options={}
   for j=0,41 do local a=j*2*pi/42;options[#options+1]=at(a,boundary(a)*.79) end
   bot.drop=choose(p,options,function(q) return safe(s,q,returnSoon) end)
   bot.retuned=returnSoon
  end
  return bot.drop
 end
 bot.spike,bot.drop,bot.retuned=nil,nil,nil
 local default=at(-pi*.47+s.startAngle*.12,s.melee and 9 or 21,s.melee and s.boss)
 local options={default}
 for j=0,17 do 
  local a=j*2*pi/18
  options[#options+1]=at(a,21);options[#options+1]=at(a,s.melee and 9 or 13,s.melee and s.boss);options[#options+1]=at(a,27)
 end
 local aim=choose(p,options,function(q)
  return safe(s,q,returnSoon)+d(q,default)*.013
 end)
 if s.burnStart and s.time-s.burnStart<9 and #s.crust>0 then
  local h=choose(p,s.crust,function(q) return d(p,q)*.04 end)
  if h then aim=h end
 end
 return aim
end
local function pull(seed,mode)
 local f=A.New({seed=seed});local s=f.state
 if mode=="melee" then s.melee=true end
 local flags,bot,prior={}, {},nil
 while s.time<419 and s.status=="running" do
  local c=drive(s.player,tactic(s,bot,mode),.1)
  if (s.health<47 or s.aerial and s.health<73 and #s.orbs>8) or s.criticalOverlap and s.time>s.criticalOverlap.returnAt-.9 and s.time<s.criticalOverlap.ends then A.Defend(f) end
  f:Advance(.10,c)
  if s.coachError and s.coachError~=prior then flags[s.coachError.reason]=true;prior=s.coachError end
  if s.aerial then flags[s.cycle]=true end
 end
 return s,flags
end
if not (arg and arg[1]) then
 local s,flags=pull(7268,"melee")
 assert(s.defeated and flags[1] and flags[2] and s.shotCount>100 and not s.player.dead,"melee full pull failed")
 print("PASS Azhemoth melee: both flights, cover and return to melee")
end
local last=tonumber(arg and arg[1]) or 50
local first=tonumber(arg and arg[2]) or 1
local cases={}
if arg and arg[3] then
 for x in arg[3]:gmatch("%d+") do cases[#cases+1]=tonumber(x) end
else
 for i=first,last do cases[#cases+1]=i end
end
local n=#cases
local wins,neg,bad,earliest,latest=0,0,0,math.huge,0
local modes={"cover","wall","spike","cover","wall","spike","cover","wall","spike","cover"}
for _,i in ipairs(cases) do
 local seed=7137+i*131
 local mode=modes[i-40] or "standard"
 local s,f=pull(seed,mode)
 local ok
 if i<=40 then
  ok=s.defeated and s.bossHealth==0 and f[1] and f[2] and s.time>=403 and not s.player.dead
  if ok then wins=wins+1;earliest=min(earliest,s.time);latest=max(latest,s.time) end
 else
  if mode=="cover" then ok=s.lastHit=="Shattering Descent: no cover"
  elseif mode=="wall" then ok=s.lastHit=="Sling hit a crystal at the wall"
  else ok=f["Spikes: dropped inside"] end
  if ok then neg=neg+1 end
 end
 if not ok then bad=bad+1 end
 print(("%02d %s %d %s %.2fs %s last=%s health=%.1f boss=%.2f cycle=%d phase=%s"):format(
   i,ok and "PASS" or "FAIL",seed,mode,s.time,s.status,tostring(s.lastHit),s.health,s.bossHealth,s.cycle,s.phase))
end
print(("AZHEMOTH %d PULLS: %d full-pull KOs (%.1f-%.1fs), %d deliberate failure runs, %d test failures"):format(n,wins,earliest,latest,neg,bad))
os.exit(bad==0 and 0 or 1)

