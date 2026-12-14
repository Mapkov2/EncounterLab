local _,EL=...
local Coop={prefix="EL_WC_DUO1",order={"azhemoth","kethrezar","eccutus","vixilath","gemellus","oracle","archaedas","xalatath"}}
EL.WorldcoreCoop=Coop
Coop.controls=setmetatable({},{__mode="k"})
Coop.names={"Azhemoth","Keth'rezar","Forgewatcher Eccutus","Vixilath","Gemellus Prime","The Oracle","Echo of Archaedas","Xal'atath (Journal Preview)"}
Coop.index={}
for i,id in ipairs(Coop.order) do Coop.index[id]=i end

local min,max,floor=math.min,math.max,math.floor
local WAIT,INTERVAL,LIMIT=9,.27,2147483646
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
 if type(msg)~="string" or #msg>216 or msg:find("[%z\1-\31\127]") then return end
 local a={}
 for word in (msg.."|"):gmatch("(.-)|") do a[#a+1]=word;if #a>20 then return end end
 return a
end
local function decode(a,i)
 local x,y,z=number(a[i],-9000,9000),number(a[i+1],-9000,9000),number(a[i+2],0,1600)
 local yaw,moving=number(a[i+3],0,6284),bool(a[i+4])
 local hp=number(a[i+5],0,10000)
 if not (x and y and z and yaw and moving~=nil and hp) then return end
 return {x=x/100,y=y/100,z=z/100,yaw=yaw/1000,moving=moving,hp=hp/100}
end
local function encode(p)
 return quant(p.x,100,-90,90),quant(p.y,100,-90,90),quant(p.z,100,0,16),
  quant((p.yaw or 0)%(2*math.pi),1000,0,6.284),flag(p.moving),quant(p.hp,100,0,100)
end
local function same(self,c)
 return c and self.channel==c.channel and self.leader==c.leader and c.roster[c.name]
end
function Coop.New(env)
 return setmetatable({env=env,role="idle",phase="idle"},Session)
end
function Session:Route(target,...)
 if not self.channel or self.env.blocked() then return end
 local a={...}
 for i,v in ipairs(a) do a[i]=tostring(v) end
 local sent,why=self.env.send(table.concat(a,"|"),self.channel,target)
 if sent then self.sendProblem=nil else self.sendProblem=why or "sendFailed" end
 return sent
end
function Session:Send(...)
 return self:Route(self.direct and self.peer or nil,...)
end
function Session:Reset(reason)
 self.role,self.phase,self.reason="idle","idle",reason
 self.channel,self.leader,self.sid,self.token,self.peer=nil,nil,nil,nil,nil
 self.boss,self.seed,self.epoch,self.remote,self.localState,self.ackAfter=nil,nil,nil,nil,nil,nil
 self.sent,self.received,self.nextSend,self.lastSeen=0,0,0,0
 self.confirmed,self.joinBy,self.replyAfter,self.sendProblem=nil,nil,nil,nil
 self.direct,self.tryDirect,self.queryAfter=false,false,nil
end
function Session:TransportStopped(reason) self:Reset(reason) end
function Session:Leave()
 if self.role~="idle" and self.sid and self.token then self:Send("X",self.sid,self.token) end
 self:Reset()
end
function Session:Host()
 local c=self.env.context()
 if self.env.blocked() or not c or c.name~=c.leader then return false,"leader" end
 self:Leave()
 self.role,self.phase,self.channel,self.leader="host","lobby",c.channel,c.leader
 self.sid=nonce(self.env.now());self.epoch=0
 self:Tick()
 return true
end
function Session:Join()
 local c=self.env.context()
 if self.env.blocked() or not c or c.name==c.leader then return false,"group" end
 self:Leave()
 self.role,self.phase,self.channel,self.leader="guest","waiting",c.channel,c.leader
 self.token=nonce(self.env.now());self.lastSeen=self.env.now();self.joinBy=self.lastSeen+18
 self:Tick()
 return true
end
function Session:Start(id,seed)
 if self.role~="host" or not self.confirmed or not self.peer or not Coop.index[id] or self.epoch>=LIMIT or self.env.blocked()
  or not same(self,self.env.context()) then return false end
 self.epoch=self.epoch+1
 self.boss,self.seed,self.phase=id,seed or nonce(self.env.now()),"running"
 self.sent,self.received,self.nextSend=0,0,0
 self.remote,self.localState=nil,nil
 return true
end
function Session:Tick()
 if self.role=="idle" then return end
 local c=self.env.context()
 if self.env.blocked() or not same(self,c) then self:Reset("groupChanged");return end
 local now=self.env.now()
 if self.role=="guest" and self.phase=="waiting" and now>=self.joinBy then
  self:Reset(self.sid and "noConfirm" or "noHost");return
 end
 if self.peer and (not c.roster[self.peer] or now-self.lastSeen>WAIT) or self.role=="guest" and now-self.lastSeen>WAIT then
  self:Reset(self.sendProblem or (self.role=="guest" and not self.sid and "noHost" or "lost"));return
 end
 if now<self.nextSend then return end
 self.nextSend=now+(self.phase=="running" and INTERVAL or 1)
 local s=self.localState
 if self.role=="host" then
  if self.phase=="lobby" then self:Send("O",self.sid);return end
  if not s then return end
  self.sent=self.sent+1
  self:Send("S",self.sid,self.token,self.epoch,self.sent,Coop.index[self.boss],self.seed,
   quant(s.time,100,0,1800),s.mechanic,quant(s.boss,100,0,100),quant(s.raid,100,0,100),s.outcome or "p",flag(s.paused),encode(s))
 elseif not self.peer then
  local to=self.tryDirect and self.leader or nil
  self.tryDirect=not self.tryDirect
  if self.sid then self:Route(to,"J",self.sid,self.token) else self:Route(to,"Q") end
 elseif self.phase=="lobby" then self:Send("K",self.sid,self.token)
 elseif s then
  self.sent=self.sent+1
  self:Send("P",self.sid,self.token,self.epoch,self.sent,s.mechanic,quant(s.damage,1000,0,400),
   quant(s.raid,100,0,100),s.outcome=="f" and "f" or "p",flag(s.paused),encode(s))
 end
end
function Session:Receive(msg,channel,sender,direct)
 if self.role=="idle" or self.env.blocked() or channel~=self.channel then return end
 local c=self.env.context()
 if not same(self,c) or sender==c.name or not c.roster[sender] then return end
 local a=fields(msg)
 if not a then return end
 local op,sid,token=a[1],number(a[2],1,LIMIT),number(a[3],1,LIMIT)
 local now=self.env.now()
 if self.role=="host" then
  if op=="Q" and #a==1 and self.phase=="lobby" and not self.peer and now>=(self.queryAfter or 0) then
   self.queryAfter=now+.65;self:Route(direct and sender or nil,"O",self.sid);return
  end
  if sid~=self.sid then return end
  if op=="J" and #a==3 and token and self.phase=="lobby" then
   if self.peer and self.peer~=sender then
    if now>=(self.replyAfter or 0) then self.replyAfter=now+1;self:Send("B",sid,token) end
    return
   end
   if self.token~=token then self.confirmed=nil;self.ackAfter=nil end
   self.peer,self.token,self.lastSeen=sender,token,now
   if now>=(self.ackAfter or 0) then self.ackAfter=now+.65;self:Route(direct and sender or nil,"A",sid,token) end
   return true
  end
  if sender~=self.peer or token~=self.token then return end
  if op=="K" and #a==3 then self.lastSeen=now;self.confirmed=true;self.direct=self.direct or not not direct;return true end
  if op=="X" and #a==3 then self:Reset("left");return true end
  if op~="P" or #a~=16 or self.phase~="running" or number(a[4],1,LIMIT)~=self.epoch then return end
  local seq=number(a[5],1,LIMIT)
  local phase,damage,raid=number(a[6],1,32),number(a[7],0,400000),number(a[8],0,10000)
  local r=decode(a,11)
  local paused=bool(a[10])
  if not (seq and seq>self.received and phase and damage and raid and r and paused~=nil and (a[9]=="p" or a[9]=="f")) then return end
  local old=self.remote
  if old and damage<old.damage*1000-.5 then return end
  r.mechanic,r.damage,r.raid,r.outcome,r.paused,r.at=phase,damage/1000,raid/100,a[9],paused,now
  self.remote,self.received,self.lastSeen=r,seq,now
  return true
 end
 if sender~=self.leader then return end
 if op=="O" and #a==2 and sid and (not self.sid or self.sid==sid) then
  self.sid,self.lastSeen=sid,now
  if not self.peer and direct then self.tryDirect=true end
  return true
 end
 if sid~=self.sid or not sid or token~=self.token then return end
 if op=="B" and #a==3 and not self.peer then self:Reset("full");return true end
 if op=="A" and #a==3 and not self.peer then
  self.peer,self.phase,self.lastSeen=sender,"lobby",now;self.direct=self.direct or not not direct;self.nextSend=0;return true
 end
 if op=="X" and #a==3 then self:Reset("left");return true end
 if op~="S" or #a~=19 then return end
 local epoch,seq,boss,seed=number(a[4],1,LIMIT),number(a[5],1,LIMIT),number(a[6],1,#Coop.order),number(a[7],1,LIMIT)
 local t,phase,bossHP,raid=number(a[8],0,180000),number(a[9],1,32),number(a[10],0,10000),number(a[11],0,10000)
 local paused,outcome,r=bool(a[13]),a[12],decode(a,14)
 if not (epoch and seq and boss and seed and t and phase and bossHP and raid and paused~=nil and r
  and (outcome=="p" or outcome=="w" or outcome=="f")) then return end
 if self.epoch and (epoch<self.epoch or epoch==self.epoch and
  (seq<=self.received or Coop.order[boss]~=self.boss or seed~=self.seed)) then return end
 local changed=self.epoch~=epoch
 if changed then self.sent,self.localState=0,nil end
 r.time,r.mechanic,r.boss,r.raid,r.outcome,r.paused,r.at=t/100,phase,bossHP/100,raid/100,outcome,paused,now
 self.peer,self.phase,self.epoch,self.boss,self.seed=sender,"running",epoch,Coop.order[boss],seed
 self.remote,self.received,self.lastSeen=r,seq,now
 if changed then self.nextSend=0 end
 return true
end

function Coop.Status()
 local c=Coop.Get()
 if not c or not c.env.report then return EL.VERSION.." transport=unavailable" end
 local channel,d=c.env.report()
 return ("%s %s %s/%s reason=%s sent=%d failed=%d received=%d matched=%d alternate=%d unknown=%d"):format(
  EL.VERSION,channel,c.role,c.phase,c.reason or c.sendProblem or "-",d.sent,d.sendFail,d.received,d.accepted,d.alternate,d.unmatched)
end
function Coop.Get()
 if not Coop.instance then Coop.instance=EL.CreateTrainingPartyTransport(Coop.prefix,Coop.New,true) end
 return Coop.instance
end

-- Renderer-only substitution: keep the invisible AI seat available for
-- encounter scripts until those assignments are authored for two humans.
function Coop.Actor(s,a,i)
 if a and i==3 and s.coopActor then return s.coopActor end
 return a
end
