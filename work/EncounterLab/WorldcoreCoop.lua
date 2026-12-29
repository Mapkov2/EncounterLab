local _,EL=...
local Coop={prefix="EL_WC_GROUP2",order={"azhemoth","kethrezar","eccutus","vixilath","gemellus","oracle","archaedas","xalatath"}}
EL.WorldcoreCoop=Coop
Coop.controls=setmetatable({},{__mode="k"})
Coop.names={"Azhemoth","Keth'rezar","Forgewatcher Eccutus","Vixilath","Gemellus Prime","The Oracle","Echo of Archaedas","Xal'atath (Journal Preview)"}
Coop.index={}
for i,id in ipairs(Coop.order) do Coop.index[id]=i end

local min,max,floor=math.min,math.max,math.floor
local WAIT,INTERVAL,LIMIT=9,1.05,2147483646
local sequence=0
local Session={};Session.__index=Session
local function number(v,lo,hi)
 if not v or not v:match("^%-?%d+$") then return end
 local n=tonumber(v)
 if n and n>=lo and n<=hi then return n end
end
local function bool(v) if v=="1" then return true elseif v=="0" then return false end end
local function flag(v) return v and 1 or 0 end
local function quant(n,scale,lo,hi) return floor(min(hi,max(lo,n or 0))*scale+.5) end
local function nonce(now)
 sequence=(sequence+1)%LIMIT
 return (floor(now*1000)+sequence*48271)%LIMIT+1
end
local function fields(msg)
 if type(msg)~="string" or #msg>240 or msg:find("[%z\1-\31\127]") then return end
 local a={}
 for word in (msg.."|"):gmatch("(.-)|") do a[#a+1]=word;if #a>22 then return end end
 return a
end
local function decode(a,i)
 local x,y,z=number(a[i],-9000,9000),number(a[i+1],-9000,9000),number(a[i+2],0,1600)
 local yaw,moving=number(a[i+3],0,6284),bool(a[i+4])
 local hp,area=number(a[i+5],0,10000),number(a[i+6],0,4)
 if not (x and y and z and yaw and moving~=nil and hp and area) then return end
 local board=a[i+8] and Coop.Unpack(a[i+8])
 if a[i+8] and not board then return end
 return {x=x/100,y=y/100,z=z/100,yaw=yaw/1000,moving=moving,hp=hp/100,area=area,board=board}
end
local function encode(p,ping)
 local board=p.team and Coop.Pack(p.team,p.time)
 return quant(p.x,100,-90,90),quant(p.y,100,-90,90),quant(p.z,100,0,16),
  quant((p.yaw or 0)%(2*math.pi),1000,0,6.284),flag(p.moving),quant(p.hp,100,0,100),p.area or 0,ping or board and "",board
end
local function same(self,c)
 return c and self.channel==c.channel and self.leader==c.leader and c.roster[c.name]
end
-- Lobby checksum plus six characters per guest (index and 30-bit join
-- token). Only the confirmed roster revision travels with the pull.
Coop.limit=30
local build=EL.VERSION or "dev"
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local values={}
for i=1,64 do values[alphabet:byte(i)]=i-1 end
local function pack(n,digits)
 local s=""
 for i=1,digits do
  local index=n%64+1
  s=alphabet:sub(index,index)..s
  n=floor(n/64)
 end
 return s
end
local function hash(s)
 local n=17
 for i=1,#s do n=(n*131+s:byte(i))%4294967296 end
 return n
end
local function key(s) return ("%08x"):format(hash(s)) end
-- Sort by bytes so clients with different locales agree.
local function before(a,b)
 for i=1,min(#a,#b) do
  local x,y=a:byte(i),b:byte(i)
  if x~=y then return x<y end
 end
 return #a<#b
end
local function ordered(group)
 local list,idx={},{}
 for name in pairs(group.roster) do list[#list+1]=name end
 table.sort(list,before)
 for i,name in ipairs(list) do idx[name]=i end
 return list,idx,key(table.concat(list,"|"))
end
local function rosterString(c,group)
 local _,idx,checksum=ordered(group)
 local out={checksum}
 for i=2,#c.names do
  local name=c.names[i]
  if not idx[name] or idx[name]>40 then return end
  out[i]=pack(idx[name],1)..pack(c.members[name].token,5)
 end
 return table.concat(out)
end
local function rosterRead(c,vector,group)
 if not vector or #vector<14 or (#vector-8)%6~=0 or #vector>8+6*(Coop.limit-1) then return end
 local lookup,_,checksum=ordered(group)
 if vector:sub(1,8)~=checksum then return end
 local list,members,slot={group.leader},{}
 for i=9,#vector,6 do
  local name=lookup[values[vector:byte(i)]]
  if not name or name==group.leader or members[name] then return end
  local token=0
  for j=i+1,i+5 do
   local digit=values[vector:byte(j)]
   if not digit then return end
   token=token*64+digit
  end
  if token==0 then return end
  list[#list+1]=name
  members[name]={token=token,received=0,slot=#list}
  if name==group.name and token==c.token then slot=#list end
 end
 return list,members,slot
end
local function refresh(self)
 self.confirmed=#self.names>=2
 self.peer=self.names[2]
 for i=2,#self.names do
  local m=self.members[self.names[i]]
  m.slot=i
  if m.ready~=self.revision then self.confirmed=false end
 end
end
local function revise(self,vector)
 self.revision=self.revision+1
 self.vector=vector
 self.nextSend=0
 refresh(self)
end
function Coop.New(env)
 local self=setmetatable({env=env,credit=8,refill=env.now()},Session)
 self:Reset()
 return self
end
function Session:Route(target,...)
 if not self.channel or self.env.blocked() then return end
 local now=self.env.now()
 self.credit=min(8,self.credit+max(0,now-self.refill));self.refill=now
 if now<(self.backoff or 0) then return false end
 if self.credit<1 then self.backoff=now+1-self.credit;return false end
 local a={...}
 for i,v in ipairs(a) do a[i]=tostring(v) end
 local payload=table.concat(a,"|")
 if #payload>240 then return false end
 self.credit=self.credit-1
 local sent,why=self.env.send(payload,self.channel,target)
 if sent then self.sendProblem=nil
 else
  self.sendProblem=why or "sendFailed"
  if why=="throttle" then self.backoff=now+2 end
  if why=="chatRestricted" then self:Reset(why) end
 end
 return sent
end
function Session:Send(...)
 return self:Route(self.direct and self.peer or nil,...)
end
-- Carry the latest ping on heartbeats. Its serial prevents retries
-- from extending the marker's lifetime.
Coop.pingLifetime=5
local function resetPings(self)
 self.pings,self.pingSent={},nil
end
local function receivePing(self,slot,wire,now)
 if not slot or not wire or #wire>28 then return end
 local serial,kind,x,y=wire:match("^(%d+),([1-5]),(%-?%d+),(%-?%d+)$")
 serial,x,y=number(serial,1,LIMIT),number(x,-12000,12000),number(y,-12000,12000)
 local old=self.pings[slot]
 if not (serial and x and y) or old and serial<=old.serial then return end
 self.pings[slot]={serial=serial,kind=tonumber(kind),x=x/100,y=y/100,at=now,slot=slot}
end
function Session:Ping(kind,x,y)
 if self.phase~="running" or self.env.blocked() or not self.slot or
    not self.localState or (self.localState.outcome or "p")~="p" then return false end
 if type(kind)~="number" or kind<1 or kind>5 or kind~=floor(kind)
  or type(x)~="number" or type(y)~="number" or not (math.abs(x)<=120 and math.abs(y)<=120) then return false end
 local group=self.env.context()
 if not same(self,group) then return false end
 local now=self.env.now()
 local old=self.pings[self.slot]
 if old and now-old.at<.75 then return false end
 local serial=old and old.serial+1 or 1
 local wire=table.concat({serial,kind,quant(x,100,-120,120),quant(y,100,-120,120)},",")
 receivePing(self,self.slot,wire,now)
 self.pings[self.slot].wire=wire
 return true
end
function Session:Reset(reason)
 resetPings(self)
 self.role,self.phase,self.reason="idle","idle",reason
 self.channel,self.leader,self.sid,self.token,self.peer=nil,nil,nil,nil,nil
 self.boss,self.seed,self.epoch,self.remote,self.localState=nil,nil,nil,nil,nil
 self.sent,self.received,self.nextSend,self.lastSeen=0,0,0,0
 self.confirmed,self.joinBy,self.sendProblem=nil,nil,nil
 self.direct,self.tryDirect,self.queryAfter=false,false,nil
 self.names,self.members,self.slot,self.revision,self.vector={},{},nil,0,nil
 self.lastFlags,self.started,self.joinTries,self.rejectAfter,self.rejoin=nil,nil,0,nil,nil
end
function Session:TransportStopped(reason) self:Reset(reason) end
function Session:Leave()
 if self.role~="idle" and self.sid then self:Send("X",self.sid,self.token or 0) end
 self:Reset()
end
function Session:Host()
 local stop,why=self.env.blocked()
 if stop then return false,why or "combat" end
 local c=self.env.context()
 if not c or c.name~=c.leader then return false,"leader" end
 self:Leave()
 self.role,self.phase,self.channel,self.leader="host","lobby",c.channel,c.leader
 self.sid=nonce(self.env.now());self.epoch=0
 self.names[1],self.slot=c.name,1
 self:Tick()
 return self.role=="host",self.reason
end
function Session:Join()
 local stop,why=self.env.blocked()
 if stop then return false,why or "combat" end
 local c=self.env.context()
 if not c or c.name==c.leader then return false,"group" end
 self:Leave()
 self.role,self.phase,self.channel,self.leader="guest","waiting",c.channel,c.leader
 self.token=nonce(self.env.now())%1073741823+1;self.lastSeen=self.env.now();self.joinBy=self.lastSeen+18
 self:Tick()
 return self.role=="guest",self.reason
end
function Session:Start(id,seed)
 if self.role~="host" or not self.confirmed or not Coop.index[id] or self.epoch>=LIMIT or self.env.blocked() then return false end
 local c=self.env.context()
 if not same(self,c) then return false end
 if self.phase=="lobby" and (not self.vector or rosterString(self,c)~=self.vector) then return false end
 local now=self.env.now()
 for name,m in pairs(self.members) do
  if not c.roster[name] or m.ready~=self.revision or now-m.seen>WAIT then return false end
 end
 self.epoch=self.epoch+1
 resetPings(self)
 self.boss,self.seed,self.phase=id,seed or nonce(now),"running"
 self.sent,self.received,self.nextSend=0,0,0
 self.remote,self.localState,self.lastFlags=nil,nil,nil
 self.started=now
 for _,m in pairs(self.members) do m.remote=nil;m.received=0;m.allowance=nil end
 return true
end
function Session:Remote(i)
 if i==self.slot then return end
 if i==1 then return self.remote end
 local m=self.members[self.names[i]]
 return m and m.remote
end
function Session:Remove(index)
 local name=table.remove(self.names,index)
 self.members[name]=nil
 revise(self,nil)
 if #self.names==1 then self.direct=false end
end
function Session:Tick()
 if self.role=="idle" then return end
 local stop,reason=self.env.blocked()
 if stop then self:Reset(reason or "combat");return end
 local c=self.env.context()
 if not same(self,c) then self:Reset("groupChanged");return end
 local now=self.env.now()
 if self.role=="guest" then
  if self.phase~="running" and not self.confirmed and now>=self.joinBy then
   self:Reset(self.sendProblem or (self.sid and "noConfirm" or "noHost"));return
  end
  if self.phase~="waiting" and now-self.lastSeen>WAIT then self:Reset(self.sendProblem or "lost");return end
 else
  for i=#self.names,2,-1 do
   local name=self.names[i];local m=self.members[name]
   if not c.roster[name] or now-m.seen>WAIT or (self.phase=="running" and not m.remote and now-self.started>WAIT) then
    if self.phase=="running" then self:Send("X",self.sid,0);self:Reset("lost");return end
    self:Remove(i)
   end
  end
 end
 local s=self.localState
 if now<(self.backoff or 0) then return end
 local pause=s and (self.role=="host" and s.leadPaused and 2 or flag(s.paused))
 local flags=s and ((s.outcome or "p")..pause)
 local ping=s and self.pings[self.slot]
 local wire=ping and now-ping.at<=2.6 and ping.wire or nil
 -- Prioritize pause transitions over pings when send credit runs low.
 local prompt=wire and wire~=self.pingSent and self.credit+now-self.refill>=2
 if now<self.nextSend and not prompt and (not flags or flags==self.lastFlags and s.mechanic==self.lastPhase) then return end
 self.nextSend=now+INTERVAL
 if self.role=="host" and self.phase=="lobby" then
  if self.peer then
   local vector=rosterString(self,c)
   if not vector then return end
   if self.vector and self.vector~=vector then revise(self,vector);self.nextSend=now+INTERVAL end
   self.vector=vector
   self:Send("A",self.sid,build,self.revision,vector,flag(self.confirmed))
  else self:Send("O",self.sid,build) end
 elseif self.role=="guest" and self.phase~="running" and (not self.peer or self.rejoin) then
  local to=(self.direct or (self.tryDirect and (not self.sid or self.joinTries>=2))) and self.leader or nil
  self.tryDirect=not self.tryDirect
  if self.sid then self.joinTries=self.joinTries+1;self:Route(to,"J",self.sid,self.token,build) else self:Route(to,"Q") end
 elseif self.phase=="lobby" then self:Send("K",self.sid,self.token,self.revision)
 elseif s then
  self.sent=self.sent+1
  local sent
  if self.role=="host" then
   sent=self:Send("S",self.sid,self.revision,self.epoch,self.sent,Coop.index[self.boss],self.seed,
    quant(s.time,100,0,1800),s.mechanic,quant(s.boss,100,0,100),quant(s.raid,100,0,100),s.outcome or "p",pause,encode(s,wire))
  else
   -- Spread periodic updates after the first ready signal in large raids.
   if self.sent==1 and #self.names>8 then self.nextSend=self.nextSend+(self.slot-2)*.025 end
   sent=self:Send("P",self.sid,self.token,self.epoch,self.sent,s.mechanic,quant(s.damage,1000,0,400),
    quant(s.raid,100,0,100),s.outcome=="f" and "f" or "p",pause,encode(s,wire))
  end
  if sent then self.lastFlags,self.lastPhase,self.pingSent=flags,s.mechanic,wire end
 end
end
local function participant(self,a,m,now)
 if (#a<17 or #a>19) or self.phase~="running" or number(a[4],1,LIMIT)~=self.epoch then return end
 local seq=number(a[5],1,LIMIT)
 local phase,damage,raid=number(a[6],1,32),number(a[7],0,400000),number(a[8],0,10000)
 local r=decode(a,11)
 local paused=bool(a[10])
 if not (seq and seq>m.received and phase and damage and raid and r and paused~=nil and (a[9]=="p" or a[9]=="f")) then return end
 -- Budget delayed hits per sender and pull.
 local previous=m.remote
 local delta=damage/1000-(previous and previous.damage or 0)
 local allowance=min(16,(m.allowance or 4)+2*max(0,now-(previous and previous.at or self.started)))
 if delta<0 or delta>allowance then return end
 m.allowance=allowance-delta
 r.mechanic,r.damage,r.raid,r.outcome,r.paused,r.at=phase,damage/1000,raid/100,a[9],paused,now
 m.remote,m.received,m.seen=r,seq,now
 receivePing(self,m.slot,a[18],now)
 return true
end
function Session:Receive(msg,channel,sender,direct)
 if self.role=="idle" or self.env.blocked() or channel~=self.channel then return end
 local c=self.env.context()
 if not same(self,c) or sender==c.name or not c.roster[sender] then return end
 local a=fields(msg)
 if not a then return end
 local op,sid,token=a[1],number(a[2],1,LIMIT),number(a[3],1,LIMIT)
 local now=self.env.now()
 if op=="Q" and self.role=="host" and self.phase=="lobby" and #a==1 and direct and not self.peer and now>=(self.queryAfter or 0) then
  self.queryAfter=now+2;self:Route(sender,"O",self.sid,build);return true
 end
 if self.role=="guest" and sender==self.leader and self.phase~="running" and sid and (not self.peer or self.sid==sid)
  and (op=="O" and #a==3 or op=="A" and #a==6 and bool(a[6])~=nil) then
  if a[3]~=build then self:Reset("version");return end
  if self.sid~=sid then
   self.sid,self.nextSend,self.direct,self.joinTries,self.revision=sid,0,not not direct,0,0
  end
  -- The leader may have aged us out after missing our acknowledgements.
  if op=="O" and self.peer then self.rejoin=true end
  if op=="A" then
   local rev=number(a[4],1,LIMIT)
   if not rev or rev<self.revision then return end
   if self.revision~=rev then
    local names,members,slot=rosterRead(self,a[5],c)
    if not names then return end
    if not slot then
     if self.peer then
      self.confirmed,self.peer,self.phase,self.joinBy=false,nil,"waiting",now+18
      self.names,self.members,self.slot,self.vector,self.revision={},{},nil,nil,rev
      self.nextSend,self.joinTries=0,0
     end
     return
    end
    self.nextSend,self.joinBy,self.confirmed=0,now+18,false
    self.revision,self.vector,self.names,self.members,self.slot=rev,a[5],names,members,slot
   elseif self.vector~=a[5] then return end
   self.rejoin=nil
   if bool(a[6]) then self.confirmed=true end
   self.peer,self.phase,self.direct=sender,"lobby",not not direct
  end
  if op=="A" or not self.peer then self.lastSeen=now end
  return true
 end
 if sid~=self.sid or not sid then return end
 if self.role=="host" and op=="J" and #a==4 and token and token<1073741824 and a[4]==build and self.phase=="lobby" then
  local m=self.members[sender]
  if not m then
   if #self.names>=Coop.limit or self.peer and (self.direct or direct) then
    if now>=(self.rejectAfter or 0) then self.rejectAfter=now+1;self:Route(direct and sender or nil,"B",sid,token,key(sender)) end
    return
   end
   self.names[#self.names+1]=sender;self.direct=not not direct
  end
  if not m or token~=m.token then
   self.members[sender]={token=token,seen=now,received=0}
   revise(self,nil)
  else
   m.seen=now
   if direct and not m.ready and #self.names==2 then self.direct=true end
  end
  return true
 end
 local m=self.members[sender]
 if m and m.token==token then
  if op=="P" and participant(self,a,m,now) then
   if self.role=="host" and sender==self.peer then self.remote=m.remote end
   return true
  end
  if self.role=="host" then
   if op=="K" and #a==4 and self.phase=="lobby" then
    local rev=number(a[4],1,self.revision)
    if not rev then return end
    -- Older ACKs prove presence, not readiness for the latest roster.
    m.seen=now
    if not self.vector or rev~=self.revision then return end
    if m.ready~=self.revision then m.ready=self.revision;refresh(self) end
    return true
   end
   if op=="X" and #a==3 then
    if self.phase=="running" then self:Send("X",sid,0);self:Reset("left")
    else for i=2,#self.names do if self.names[i]==sender then self:Remove(i);break end end end
    return true
   end
  end
 end
 if self.role~="guest" or sender~=self.leader then return end
 if op=="B" and #a==4 and token==self.token and a[4]==key(c.name) and not self.peer then self:Reset("full");return true end
 if op=="X" and #a==3 and a[3]=="0" then self:Reset("left");return true end
 if op~="S" or #a<20 or #a>22 or not self.peer or token~=self.revision then return end
 local epoch,seq,boss,seed=number(a[4],1,LIMIT),number(a[5],1,LIMIT),number(a[6],1,#Coop.order),number(a[7],1,LIMIT)
 local t,phase,bossHP,raid=number(a[8],0,180000),number(a[9],1,32),number(a[10],0,10000),number(a[11],0,10000)
 local paused,outcome,r=a[13]=="2" or bool(a[13]),a[12],decode(a,14)
 if not (epoch and seq and boss and seed and t and phase and bossHP and raid and paused~=nil and r
  and (outcome=="p" or outcome=="w" or outcome=="f")) then return end
 if self.epoch and (epoch<self.epoch or epoch==self.epoch and
  (seq<=self.received or Coop.order[boss]~=self.boss or seed~=self.seed)) then return end
 if self.epoch~=epoch then
  resetPings(self)
  for _,m in pairs(self.members) do m.remote=nil;m.received=0;m.allowance=nil end
  self.sent,self.localState,self.nextSend,self.lastFlags=0,nil,0,nil
  self.confirmed,self.started=true,now
 end
 r.time,r.mechanic,r.boss,r.raid,r.outcome,r.paused,r.at=t/100,phase,bossHP/100,raid/100,outcome,paused,now
 r.leadPaused=a[13]=="2"
 receivePing(self,1,a[21],now)
 self.peer,self.phase,self.epoch,self.boss,self.seed=sender,"running",epoch,Coop.order[boss],seed
 self.remote,self.received,self.lastSeen=r,seq,now
 return true
end

function Coop.Status()
 local c=Coop.Get()
 if not c or not c.env.report then return EL.VERSION.." transport=unavailable" end
 local channel,d=c.env.report()
 local stop,why=c.env.blocked()
 return ("%s %s %s/%s players=%d reason=%s sent=%d failed=%d received=%d matched=%d unknown=%d"):format(
  EL.VERSION,c.direct and "WHISPER" or channel,c.role,c.phase,#c.names,stop and why or c.reason or c.sendProblem or "-",
  d.sent,d.sendFail,d.received,d.accepted,d.unmatched)
end
function Coop.Get()
 if not Coop.instance then Coop.instance=EL.CreateTrainingPartyTransport(Coop.prefix,Coop.New,true) end
 return Coop.instance
end

-- Team checks use measured positions before render interpolation.
function Coop.Attach(s,id,slot,count)
 local fight=({azhemoth=EL.Azhemoth,kethrezar=EL.KethrezarFight,eccutus=EL.EccutusFight,
  vixilath=EL.VixilathFight,gemellus=EL.GemellusFight,oracle=EL.OracleFight,
  archaedas=EL.ArchaedasFight,xalatath=EL.XalatathFight})[id]
 s.team={fight=fight,slot=slot,count=count,peers={},sent={},recent={},received={},read={}}
end
-- Piggyback four cumulative hit totals and the newest ground effect.
function Coop.Strike(s,id,amount)
 local team=s.team
 local n=team.sent[id]
 if not n then n={key=id,total=0};team.sent[id]=n end
 n.total=n.total+math.floor(amount*100+.5)
 n.at=s.time
 local list=team.recent
 for i=1,#list do if list[i]==n then table.remove(list,i);break end end
 table.insert(list,1,n)
 list[5]=nil
end
function Coop.Drop(s,x,y,r,index)
 local team=s.team
 team.serial=index or (team.serial or 0)+1
 team.drop={at=s.time,wire=("%d,%d,%d,%d,%d"):format(team.serial,quant(s.time,100,0,1800),
  quant(x,1000,-1.1,1.1),quant(y,1000,-1.1,1.1),quant(r,1000,0,1))}
end
function Coop.Pack(team,t)
 local wire=""
 for _,n in ipairs(team.recent) do
  if t-n.at<=5 then wire=wire..n.key..","..n.total..";" end
 end
 local drop=team.drop
 if drop and t-drop.at<=5 then return wire.."/"..drop.wire end
 if wire~="" then return wire.."/" end
end
function Coop.Unpack(wire)
 if #wire>72 then return end
 local actions,drop=wire:match("^([%d,;]*)/([%d,%-]*)$")
 if not actions then return end
 local board={}
 local pos=1
 while pos<=#actions do
  local first,last,key,value=actions:find("(%d+),(%d+);",pos)
  key,value=number(key,1,999),number(value,1,50000)
  if not key or not value or first~=pos or #board>=4 then return end
  board[#board+1]={key=key,total=value}
  pos=last+1
 end
 if drop~="" then
  local seq,t,x,y,r=drop:match("^(%d+),(%d+),(%-?%d+),(%-?%d+),(%d+)$")
  seq,t,x,y,r=number(seq,1,999),number(t,0,180000),number(x,-1100,1100),number(y,-1100,1100),number(r,1,1000)
  if not (seq and t and x and y and r) then return end
  board.drop={seq=seq,at=t/100,x=x/1000,y=y/1000,r=r/1000}
 end
 return board
end
function Coop.ApplyBoard(s,slot,board)
 local team=s.team
 local seen=team.received[slot]
 if not seen then seen={};team.received[slot]=seen end
 local f=team.fight
 if f.TeamHit then
  for _,n in ipairs(board) do
   local delta=n.total-(seen[n.key] or 0)
   if delta>0 and delta<=12800 and f.TeamHit(s,n.key,delta/100,slot) then seen[n.key]=n.total end
  end
 end
 local o=board.drop
 if o and f.TeamDrop and o.seq>(seen.drop or 0) and math.abs(s.time-o.at)<6 and f.TeamDrop(s,o,slot) then seen.drop=o.seq end
end
function Coop.UpdateTeam(c,s,now)
 local team=s.team
 for i=1,team.count do
  if i~=team.slot then
   local r=c:Remote(i)
   if r and not r.paused and r.hp>0 and now-r.at<1.7 then
    team.peers[i]=r
    if r.board and team.read[i]~=r then
     Coop.ApplyBoard(s,i,r.board)
     team.read[i]=r
    end
   else team.peers[i]=nil end
  end
 end
end
function Coop.Count(s,o,r)
 local n=0
 for _,p in pairs(s.team.peers) do
  if (p.x-o.x)^2+(p.y-o.y)^2<=r*r then n=n+1 end
 end
 return n
end

-- Keep both NPC tank slots. Participant markers use smoothed positions.
function Coop.Actor(s,a,i)
 if a and s.coopActors and s.coopActors[i] then return s.coopActors[i] end
 return a
end
