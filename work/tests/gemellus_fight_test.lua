io.stdout:setvbuf("no")
local EL={}
assert(loadfile("EncounterLab/Simulation.lua"))("EncounterLab",EL)
assert(loadfile("EncounterLab/GemellusFight.lua"))("EncounterLab",EL)
local F=EL.GemellusFight
local sqrt,abs,cos,sin,pi=math.sqrt,math.abs,math.cos,math.sin,math.pi
local function near(a,b,r) return (a.x-b.x)^2+(a.y-b.y)^2<r*r end
local function move(p,x,y)
 local d=sqrt((p.x-x)^2+(p.y-y)^2)
 return {yaw=math.atan2(y-p.y,x-p.x),forward=d>.016 and math.min(1,d/.026) or 0}
end
local combos={{"invaders","swarm","pair"},{"invaders","pair","swarm"},{"swarm","invaders","pair"},{"swarm","pair","invaders"},{"pair","invaders","swarm"},{"pair","swarm","invaders"}}
local function quiet(s)
 for _,z in ipairs(s.zones) do if z.ends>s.time and near(s.player,z,.18) then return false end end
 return true
end
local function tactics(s,mode)
 local p=s.player
 if s.proliferate and s.proliferate.goal then
  local q=s.proliferate
  if mode=="stars" then return move(p,.08,-.09) end
  return move(p,q.goal.x,q.goal.y)
 end
 if mode=="edge" and #s.pulses>0 then return move(p,0,-1.2) end
 if mode~="rip" then
  for _,m in ipairs(s.markers) do
   if m.key=="rip" and m.from==p then return move(p,m.drop.x,m.drop.y) end
  end
 end
 local x,y=.12,-.32
 for _,m in ipairs(s.markers) do
  if m.key=="sear" and m.from~=p and near(p,m,.158) then
   if mode=="sear" then return move(p,m.x,m.y) end
   x,y=-.28,-.35;break
  end
 end
 if #s.pulses>0 then x,y=.11,-.23 end
 if not quiet(s) then x,y=-.31,-.23 end
 return move(p,x,y)
end
local function pull(seed,mode,layout)
 local f=F.New(seed)
 local s=f.state
 local prior,seen,lastPlan=nil,{},nil
 while s.time<425 and not s.result do
  if not s.proliferate and not s.constellation and not s.enraged and s.shatterCount<3 and lastPlan~=s.shatterCount then
   f:SetPlan(layout[s.shatterCount+1]);lastPlan=s.shatterCount
  end
  f:Advance(.10,tactics(s,mode))
  if mode~="low-dps" and s.time%1.8<1.38 then f:Damage() end
  if mode~="silence" then f:Kick() end
  if s.health<45 then f:Defensive() end
  if s.lastMistake~=prior then
   local m=s.lastMistake
   if m then seen[m.key]=(seen[m.key] or 0)+1 end
   prior=m
  end
 end
 return f,seen
end
local function check(n,b) assert(b,n);print("PASS "..n) end
local function isolated(k)
 local sim=F.New(2)
 local s=sim.state
 s.events=k and {{key=k,at=0}} or {}
 s.nextDust=100
 return sim,s
end
do
 local sim,s=isolated()
 s.time=F.proliferate[4]-9.05
 s.events={{key="stars",at=s.time+.05,i=4}}
 s.nextDust=s.time+2
 s.shattered={invaders=true,swarm=true,pair=true}
 s.shatterCount=3
 sim:Advance(.10,{})
 local z=assert(s.proliferate)
 check("fourth Proliferate has no false formation or assigned star",not z.goal and not z.goals and not s.plan and not sim:SetPlan("pair"))
 check("fourth Proliferate keeps the boss attackable until the cast ends",z.ends==F.proliferate[4] and F.MeleeTarget(s)==s.boss and sim:Damage())
 EL.WorldcoreSoloSpecs={}
 assert(loadfile("EncounterLab/GemellusUI.lua"))("EncounterLab",EL)
 local coach=EL.WorldcoreSoloSpecs.gemellus.coach
 local _,action,detail,_,badge=coach(s)
 check("fourth Proliferate calls for damage instead of another spread",action:find("Gemellus") and detail:find("No constellation") and badge=="FINAL CAST")
 for i=1,90 do sim:Advance(.10,{}) end
 check("fourth Proliferate enrages without spawning another constellation",not s.proliferate and s.enraged and s.lastMistake.detail=="fourth" and #s.stars==0 and not s.constellation)
 check("fourth Proliferate enrage explains why no marker was offered",select(3,coach(s)):find("fourth"))
end
do
 local sim,s=isolated("blast")
 sim:Advance(.10,{})
 local a=s.blast.target
 s.player.x,s.player.y=a.x,a.y
 local x,y=a.x,a.y
 for i=1,9 do sim:Advance(.10,{}) end
 sim:Advance(.05,{})
 check("Galactic Blast displaces the tank, not a nearby unmarked DPS",not near(a,{x=x,y=y},.1) and near(s.player,{x=x,y=y},.001) and s.health==100)
 s.blast={target=a,ends=s.time+.01}
 x,y=a.x,a.y
 sim:Advance(.02,{})
 check("repeat Blast doubles knockback while the debuff is active",a.blastStacks==2 and not near(a,{x=x,y=y},.22))
end
do
 local sim,s=isolated("cinders")
 s.shattered.invaders=true
 for i=1,43 do sim:Advance(.10,{}) end
 check("Wrack waits for the actual dispel",s.wrack==0 and s.dispelAt>s.time)
 s.raidHP=60
 for i=1,11 do sim:Advance(.10,{}) end
 check("Wrack consumes healing on the dispeller",s.wrack>0 and s.wrackHealer and s.raid[s.wrackHealer].role=="healer" and s.dispelAt==0)
 local hp,w=s.raidHP,s.wrack
 sim:Advance(.20,{})
 check("absorbed healing cannot also refill raid HP",abs(s.raidHP-hp+w-s.wrack-.76)<.002)
end
do
 local sim,s=isolated("rip")
 s.shattered.pair=true
 sim:Advance(.1,{})
 check("empowered Rip has split impacts at the seven-yard boundary",#s.markers>5 and s.markers[1].split and abs(s.markers[1].r*F.scale-7)<.001)
 s.events={};s.markers={{key="rip",x=.16,y=-.40,at=.11,r=7/F.scale},{key="rip",x=-.12,y=-.40,at=.11,r=7/F.scale}}
 sim:Advance(.1,{})
 check("two overlapping Rips apply two stacks",s.ripStacks==2)
 local sear,blue=isolated("sear")
 sear:Advance(.1,{})
 check("Sear uses six yards",abs(blue.markers[1].r*F.scale-6)<.001)
end
do
 local sim,s=isolated("gravity")
 s.shattered.swarm=true
 local d={}
 for i=1,20 do
  local y=s.player.y;sim:Advance(.10,{})
  if math.abs(s.player.y-y)>.03 then d[#d+1]=math.abs(s.player.y-y) end
 end
 check("empowered Gravity grows through the channel",#d==3 and d[3]>d[2] and d[2]>d[1])
end
check("isolated stars form Cosmic Invaders",F.Classify({{x=-.4,y=0},{x=0,y=.4},{x=.4,y=0}})=="invaders")
local stack={{x=-.4,y=.03},{x=-.44,y=0},{x=-.4,y=-.03},{x=-.36,y=0}}
local other={{x=.4,y=.03},{x=.44,y=0},{x=.4,y=-.03},{x=.36,y=0}}
check("one big star with a small star forms Leader of the Swarm",F.Classify({stack[1],stack[2],stack[3],stack[4],{x=.30,y=.2}})=="swarm")
check("two separately stacked groups form Two From One",F.Classify({stack[1],stack[2],stack[3],stack[4],other[1],other[2],other[3],other[4]})=="pair")
check("an ambiguous two-person cluster is not accepted as a stack",F.Classify({stack[1],stack[2],{x=.3,y=.2}})==nil)
local f=F.New(2,"stars")
do
 local sim=F.New(2,"swarm")
 local s=sim.state
 for i=1,30 do sim:Advance(.10) end
 local z=assert(s.proliferate)
 s.player.x,s.player.y=z.goal.x,z.goal.y
 for i=1,82 do sim:Advance(.10) end
 local minors,major=0,0
 for _,a in ipairs(s.adds) do
  if a.role=="minor" then
   minors=minors+1
   assert(abs(a.next-206.523)<.03,"Minoris cast should start before the observed 210.523 completion")
  elseif a.role=="major" then major=major+1 end
 end
 check("one add per real star, including the sixth and seventh solo stars",#s.stars==8 and minors==7 and major==1)
end
for i=1,30 do f:Advance(.10) end
check("Proliferate checkpoint enters a live nine-second cast",f.state.proliferate and abs(f.state.proliferate.ends-99.016)<.002)
do
 local f=F.New(411);local s=f.state
 local m={key="sear",from=s.player,x=0,y=-.44,r=.114,at=.01,ends=6.01}
 s.markers={m};s.player.x,s.player.y=0,-.83;s.events={}
 f:Advance(.10,{})
 check("Sear remains active and its circle follows the marked player",s.markers[1]==m and near(s.player,m,.002))
 for i=1,61 do f:Advance(.10,{}) end
 local found=false
 for _,a in ipairs(s.markers) do if a==m then found=true end end
 check("Sear expires without creating a pool",not found and #s.zones==0)
end
do
 local f=F.New(2);local s=f.state
 s.boss.x,s.boss.y=.14,.15
 s.time=34.99;f:Advance(.02,{})
 local a=s.adds[1]
 check("Mercurial spawn is opposite the boss across arena center",a and a.x*s.boss.x+a.y*s.boss.y<0 and
  abs(a.x*s.boss.y-a.y*s.boss.x)<1e-8)
 s.player.x,s.player.y=a.x,a.y
 a.ends=s.time+2
 local remaining=a.hp
 check("Mercurial cast can be kicked",f:Kick())
 local one,two=s.adds[2],s.adds[3]
 check("Split preserves the original health pool",one.hp==remaining and two.hp==remaining and one.pool==two.pool)
 check("Direct damage reaches the split pack",f:Damage())
 check("Damage to one copy lowers both bars",one.hp==remaining-12 and two.hp==one.hp)
 local x1,y1,x2,y2=one.x,one.y,two.x,two.y
 one.x,one.y=s.boss.x+.045,s.boss.y
 two.x,two.y=s.boss.x-.045,s.boss.y
 s.player.x,s.player.y=one.x,one.y
 s.nextShot=0
 local before=one.hp
 check("A player cleaving the stacked copies hits the shared pool harder",
  f:Damage() and abs(one.hp-(before-12*1.36))<.001 and two.hp==one.hp)
 one.x,one.y,two.x,two.y=x1,y1,x2,y2
 for i=1,44 do f:Advance(.1,{}) end
 check("Raid assists early chained kicks toward eight shared-health copies",s.splits==7)
 local last=s.adds[#s.adds]
 last.ends=s.time+1;s.player.x,s.player.y=last.x,last.y
 check("A follow-up cast on cooldown is not a personal kick prompt",not F.FindCast(s))
 s.nextKick=0
 check("a third-generation pack cannot be split past eight copies",f:Kick() and s.splits==7)
 for i=1,100 do f:Advance(.1,{}) end
 for _,a in ipairs(s.adds) do check("The shared pack dies together",a.hp==0) end
end
local modes={"stars","stars","silence","silence","edge","edge","rip","sear","low-dps","low-dps"}
local wins,fails=0,0
local first,last=math.huge,0
for i=1,50 do
 local mode=i<=40 and "standard" or modes[i-40]
 local f,h=pull(5317+i*131,mode,combos[(i-1)%6+1])
 local s=f.state
 local ok
 if mode=="standard" then
  ok=s.result=="won" and s.shatterCount==3 and s.splits>=1 and s.kicks>=1
  if ok then wins=wins+1;first=math.min(first,s.time);last=math.max(last,s.time) end
 elseif mode=="low-dps" then ok=s.result=="failed" and s.failKey=="enrage" and s.bossHP>0
 elseif mode=="stars" then ok=(h.stars or 0)>0 and s.result=="failed"
 elseif mode=="edge" then ok=(h.edge or 0)>0 or (h.gravity or 0)>0
 else ok=(h[mode] or 0)>0 end
 if not ok then fails=fails+1 end
 print(("%02d %s %s %.1fs HP %.1f%% shatters %d kicks %d splits %d mistakes %d reason %s"):format(
  i,mode,ok and "PASS" or "FAIL",s.time,s.bossHP,s.shatterCount,s.kicks,s.splits,s.mistakes,tostring(s.failKey)))
end
print(("GEMELLUS 50 PULLS: %d full-pull KOs (%.1f–%.1fs), ten deliberate failure runs, %d test failures"):format(wins,first,last,fails))
assert(fails==0,"Gemellus 50-pull gate failed")
