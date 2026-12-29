local base=arg[1] or "EncounterLab"
local EL={}
for _,file in ipairs({"Namespace","WorldcoreMelee","Simulation","ArchaedasPuzzle","ArchaedasFight","VixilathFight","WorldcoreCoop"}) do
 assert(loadfile(base.."/"..file..".lua"))("EncounterLab",EL)
end
local W=EL.WorldcoreCoop
local failures,tests=0,0
local function check(label,case)
 tests=tests+1
 local ok,err=pcall(case)
 if not ok then failures=failures+1 end
 print((ok and "PASS " or "FAIL ")..label..(ok and "" or " "..tostring(err)))
end
local function link()
 local time,queue,clients=100,{},{}
 local group={lead=true,mate=true,third=true}
 local function create(name)
  local c=W.New({now=function() return time end,blocked=function() return false end,
   context=function() return {channel="PARTY",leader="lead",name=name,roster=group} end,
   send=function(body,channel,target)
    queue[#queue+1]={body=body,from=name,to=target}
    return true
   end})
  clients[name]=c
  return c
 end
 local h,g=create("lead"),create("mate")
 local function frames(n,filter)
  for _=1,n do
   time=time+.1
   for _,name in ipairs({"lead","mate","third"}) do if clients[name] then clients[name]:Tick() end end
   local batch=queue
   queue={}
   for _,p in ipairs(batch) do
    for name,c in pairs(clients) do
     if p.from~=name and (not p.to or p.to==name) and (not filter or filter(p,name)) then
      c:Receive(p.body,"PARTY",p.from,p.to~=nil)
     end
    end
   end
  end
 end
 assert(h:Host() and g:Join())
 return h,g,frames,create,group
end
local function sample()
 return {x=.10,y=-.02,z=0,yaw=0,moving=true,hp=100,raid=99,boss=88,time=7,
  damage=.10,mechanic=1,paused=false,outcome="p"}
end
check("a delayed join from a previous connection cannot strand a rejoining guest",function()
 local h,g,frames=link()
 local first
 frames(32,function(p)
  if p.body:sub(1,2)=="J|" then first=p.body end
  return true
 end)
 assert(first and g.confirmed and h.confirmed)
 g:Leave()
 assert(g:Join())
 frames(34)
 assert(h.confirmed and g.confirmed and h.members.mate.token==g.token)
 h:Receive(first,"PARTY","mate")
 frames(45)
 assert(h.confirmed and g.confirmed and h.members.mate.token==g.token and h:Start("oracle",91),"rejoin replaced by a delayed packet")
end)
check("a lost lobby leave plus delayed roster does not bind a new join to a closed lobby",function()
 local h,g,frames=link()
 local early
 frames(32,function(p)
  if p.body:sub(1,2)=="A|" then early=p.body end
  return true
 end)
 assert(early and h.confirmed and g.confirmed)
 g:Leave();h:Leave()
 assert(h:Host() and g:Join())
 g:Receive(early,"PARTY","lead")
 frames(50,function(p) return p.body:sub(1,2)~="X|" end)
 assert(h.confirmed and g.confirmed and g.sid==h.sid,"stuck in the old lobby")
end)
check("guest recovers when its roster slot is removed during a temporary one-way interruption",function()
 local h,g,frames,create=link()
 local p=create("third")
 assert(p:Join())
 frames(50);assert(h.confirmed and g.confirmed and p.confirmed)
 frames(96,function(msg,dst) return not (msg.from=="mate" and dst=="lead") end)
 assert(#h.names==2 and not h.members.mate and not g.confirmed,"removed slot still shown as confirmed")
 frames(54)
 assert(h.confirmed and g.confirmed and #h.names==3 and #g.names==3,"guest never reclaimed its slot")
end)
check("a duo can recover after a missed guest acknowledgement window",function()
 local h,g,frames=link()
 frames(45)
 assert(h.confirmed and g.confirmed)
 frames(93,function(msg) return msg.from~="mate" end)
 assert(#h.names==1)
 frames(48)
 assert(h.confirmed and g.confirmed and h:Start("oracle",91),"duo did not recover")
end)
check("explicit hits on a plated warder keep movement and pause packets readable",function()
 local h,g,frames=link()
 frames(35);assert(h:Start("archaedas",4))
 h.localState=sample();frames(14)
 local a,b=EL.ArchaedasFight.New(4),EL.ArchaedasFight.New(4)
 for i,f in ipairs({a,b}) do
  local s=f.state
  W.Attach(s,"archaedas",i,2)
  s.player.x,s.player.y=s.boss.x,s.boss.y
  s.bossInRange=true
  s.adds={{kind="warder",wave=2,x=s.boss.x,y=s.boss.y,born=0,hp=100,health=100,plating=true}}
 end
 local s=b.state
 g.localState=sample();g.localState.team=s.team
 for i=1,33 do
  assert(h.phase=="running" and g.phase=="running","valid hits disconnected the party")
  s.time=i*.8;g.localState.time=s.time
  assert(b:Damage(s.adds[1]))
  frames(8)
  if h.remote and h.remote.board then W.ApplyBoard(a.state,2,h.remote.board) end
 end
 assert(h.phase=="running" and g.phase=="running","valid hits disconnected the party")
 g.localState.paused=true;frames(14)
 assert(h.remote.paused and h.remote.board,"pause was dropped")
 W.ApplyBoard(a.state,2,h.remote.board)
 assert(math.abs(a.state.adds[1].hp-s.adds[1].hp)<.001)
end)
check("delayed Archaedas hits apply once even if five strikes arrive together",function()
 local s=EL.ArchaedasFight.New(4).state
 s.adds={{kind="warder",wave=2,x=s.boss.x,y=s.boss.y,born=0,hp=100,health=100}}
 W.Attach(s,"archaedas",1,2)
 local f=EL.ArchaedasFight.New(4)
 local p=f.state
 p.player.x,p.player.y=p.boss.x,p.boss.y
 p.adds={{kind="warder",wave=2,x=p.boss.x,y=p.boss.y,born=0,hp=100,health=100}}
 W.Attach(p,"archaedas",2,2)
 for i=1,5 do p.time=i*.8;assert(f:Damage(p.adds[1])) end
 local msg=assert(W.Unpack(W.Pack(p.team,p.time)))
 W.ApplyBoard(s,2,msg);W.ApplyBoard(s,2,msg)
 assert(math.abs(s.adds[1].hp-92.75)<.001,"five-hit batch lost")
end)
print(("CO-OP TRANSITIONS %d checks, %d failed"):format(tests,failures))
assert(failures==0)
