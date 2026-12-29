local root=(arg and arg[1]) or "work/EncounterLab"
local EL={}
assert(loadfile(root.."/WorldcoreCoop.lua"))("EncounterLab",EL)
local W=EL.WorldcoreCoop
local now=100;local queue={}
local roster={lead=true,mate=true,other=true}
local c={channel="PARTY",leader="lead",roster=roster}
local function make(name)
 return W.New({context=function() return {name=name,channel=c.channel,leader=c.leader,roster=roster} end,
  now=function() return now end,blocked=function() return false end,
  send=function(m,ch) queue[#queue+1]={m,ch,name};return true end})
end
local h,g=make("lead"),make("mate")
local function pump()
 while #queue>0 do
  local item=table.remove(queue,1)
  if not item[5] or item[5]=="lead" then h:Receive(item[1],item[2],item[3],item[4]) end
  if not item[5] or item[5]=="mate" then g:Receive(item[1],item[2],item[3],item[4]) end
 end
end
local function tick()
 now=now+.30;h:Tick();g:Tick();pump()
end
assert(h:Host() and g:Join());for i=1,8 do tick() end
assert(h.peer=="mate" and g.phase=="lobby")
assert(not h:Receive("J|"..h.sid.."|44","PARTY","other"),"old protocol must not join")
for _,id in ipairs(W.order) do
 assert(h:Start(id,700))
 h.localState={x=1.5,y=-2,z=0,yaw=2,moving=true,hp=90,time=1,mechanic=1,boss=99,raid=95}
 now=now+1;tick();assert(g.boss==id and g.seed==700 and g.remote.boss==99 and g.remote.moving)
 g.localState={x=1,y=4,z=3,yaw=1,moving=false,hp=70,mechanic=1,damage=.095,raid=75,paused=true}
 now=now+1;tick();assert(h.remote and h.remote.paused and h.remote.damage==.095 and h.remote.y==4)
 local function inject(sender,epoch,seq,damage)
  return h:Receive(table.concat({"P",h.sid,g.token,epoch,seq,1,damage,0,"f",0,0,0,0,0,0,0,0},"|"),"PARTY",sender)
 end
 assert(not inject("other",h.epoch,999,95))
 assert(not inject("mate",h.epoch-1,999,95))
 assert(not inject("mate",h.epoch,g.sent,95))
 assert(not inject("mate",h.epoch,999,94))
 assert(not inject("mate",h.epoch,999,400000))
 assert(h.remote.outcome=="p" and h.remote.damage==.095)
 do
  local host,guest=h.localState,g.localState
  for _,s in ipairs({host,guest}) do
   s.time=1
   W.Attach(s,id,s==host and 1 or 2,2)
   for i=1,4 do W.Strike(s,800+i,100) end
   W.Drop(s,-.802,.668,.095,9)
  end
  now=now+1;tick()
  for _,s in ipairs({h.remote,g.remote}) do
   assert(s.board and #s.board==4 and s.board[1].key==804 and s.board.drop.seq==9 and s.board.drop.x==-.802)
  end
  host.team,guest.team=nil,nil
 end
 local function ping(epoch,seq,who,token,wire,pause)
  seq=seq+g.sent-1
  return h:Receive(table.concat({"P",h.sid,token,epoch,seq,1,95,7500,"p",pause or 0,0,0,0,0,0,100,0,wire},"|"),"PARTY",who)
 end
 assert(not next(h.pings),"previous pull ping survived")
 assert(not ping(h.epoch-1,2,"mate",g.token,"1,1,0,0"))
 assert(not ping(h.epoch,2,"other",g.token,"1,1,0,0"))
 assert(not ping(h.epoch,2,"mate",g.token+1,"1,1,0,0"))
 assert(not ping(h.epoch,2,"mate",g.token,"1,1,0,0",2),"guest claimed a leader pause")
 assert(ping(h.epoch,2,"mate",g.token,"1,3,20000,0") and not next(h.pings))
 assert(ping(h.epoch,3,"mate",g.token,"1,3,125,-50"))
 local first=assert(h.pings[2])
 assert(first.kind==3 and first.x==1.25 and first.y==-.5)
 assert(ping(h.epoch,4,"mate",g.token,"1,3,100,0") and h.pings[2]==first)
 assert(not ping(h.epoch,3,"mate",g.token,"2,1,400,0") and h.pings[2]==first)
 h.localState.outcome="w";now=now+1;tick();assert(g.remote.outcome=="w")
end
roster.mate=nil;tick();assert(h.phase=="idle" and h.reason=="lost")
-- A lost join ACK must not let the leader start before the guest confirms.
roster.mate=true
now=now+10
h,g=make("lead"),make("mate")
local send=h.env.send
local dropped=false
h.env.send=function(m,ch)
 if m:sub(1,2)=="A|" and not dropped then dropped=true;return true end
 return send(m,ch)
end
assert(h:Host() and g:Join())
for i=1,16 do
 tick()
 if h.peer and not h.confirmed then assert(not h:Start("azhemoth",700),"host launched before guest confirmation") end
 if h.confirmed then break end
end
assert(dropped and h.confirmed and g.phase=="lobby","lost ACK not recovered")
assert(h:Start("azhemoth",700))
-- Receiving recurring offers is not enough to wait forever on a failed join.
h,g=make("lead"),make("mate")
h.env.send=function(m,ch)
 if m:sub(1,2)=="A|" then return true end
 queue[#queue+1]={m,ch,"lead"};return true
end
assert(h:Host() and g:Join())
for i=1,65 do tick() end
assert(g.phase=="idle" and g.reason=="noConfirm","unacknowledged lobby did not explain timeout")
-- WoW can accept a send while the group packet never reaches the mate.
h,g=make("lead"),make("mate")
for _,p in ipairs({{h,"lead"},{g,"mate"}}) do
 p[1].env.send=function(m,ch,to)
  if to then queue[#queue+1]={m,ch,p[2],true,to} end
  return true
 end
end
assert(h:Host() and g:Join())
for i=1,28 do tick();if h.confirmed then break end end
assert(h.confirmed and h.direct and g.direct,"silent group route could not recover via the opted-in mate")
assert(h:Start("azhemoth",700))
h.localState={x=0,y=0,z=0,yaw=2,moving=false,hp=100,time=1,mechanic=1,boss=99,raid=100}
tick();assert(g.remote and g.remote.boss==99,"direct route was lost after lobby")
assert(loadfile(root.."/ArchaedasSync.lua"))("EncounterLab",EL)
local output,recv={},{}
local restricted=false
local callback
GetTime=function() return 800 end
InCombatLockdown=function() return false end
LE_PARTY_CATEGORY_INSTANCE=2
IsInGroup=function(category) return category==2 end
IsInRaid=function(category) assert(category==2);return false end
GetNumGroupMembers=function() return 2 end
GetNumSubgroupMembers=function(category) assert(category==2);return 1 end
GetNormalizedRealmName=function() return "TestRealm" end
UnitFullName=function(unit)
 if unit=="player" then return "Leader" end
 if unit=="party1" then return "Mate","Other Realm" end
end
UnitIsGroupLeader=function(unit) return unit=="player" end
CreateFrame=function()
 return {RegisterEvent=function() end,SetScript=function(_,_,cb) callback=cb end}
end
Enum={RegisterAddonMessagePrefixResult={Success=0,DuplicatePrefix=1},SendAddonMessageResult={Success=0}}
C_ChatInfo={
 RegisterAddonMessagePrefix=function() return 0 end,
 AreOutgoingAddonChatMessagesRestricted=function() return restricted end,
 SendAddonMessage=function(...) output[#output+1]={...};return 0 end,
}
local env
assert(EL.CreateTrainingPartyTransport("EL_TEST",function(a)
 env=a
 return {role="host",Receive=function(_,...) recv[#recv+1]={...};return true end}
end,true))
assert(env.context().channel=="INSTANCE_CHAT")
assert(env.send("Q","INSTANCE_CHAT"))
assert(output[1][3]=="INSTANCE_CHAT")
assert(env.send("O|123","INSTANCE_CHAT","mate-otherrealm"))
assert(output[2][3]=="WHISPER" and output[2][4]=="Mate-OtherRealm")
assert(not env.send("O|123","INSTANCE_CHAT","intruder-testrealm"))
callback(nil,"CHAT_MSG_ADDON","EL_TEST","Q","WHISPER","Intruder-TestRealm")
callback(nil,"CHAT_MSG_ADDON","EL_TEST","Q","WHISPER","Mate-OtherRealm")
assert(#recv==1 and recv[1][2]=="INSTANCE_CHAT" and recv[1][3]=="mate-otherrealm" and recv[1][4])
-- PTR 12.2 documents field five as target. Never impersonate the target.
callback(nil,"CHAT_MSG_ADDON","EL_TEST","Q","INSTANCE_CHAT","Leader","Mate-OtherRealm")
assert(#recv==1,"the receiving player was attributed to the target")
callback(nil,"CHAT_MSG_ADDON","EL_TEST","Q","INSTANCE_CHAT","Mate-OtherRealm","Leader")
assert(#recv==2 and recv[2][3]=="mate-otherrealm")
callback(nil,"CHAT_MSG_ADDON","EL_TEST","Q","INSTANCE_CHAT","NoMatch-OtherRealm","Mate-OtherRealm")
callback(nil,"CHAT_MSG_ADDON","EL_TEST","Q","WHISPER","Leader","Mate-OtherRealm")
assert(#recv==2,"attributed a whisper or unexpected qualified sender to its target")
local _,traffic=env.report()
assert(traffic.alternate==0 and traffic.accepted==2)
restricted=true
local accepted,reason=env.send("O|123","INSTANCE_CHAT","mate-otherrealm")
assert(not accepted and reason=="chatRestricted" and #output==2)
local locked=true
C_ChatInfo.InChatMessagingLockdown=function() return locked end
assert(env.blocked() and not env.send("Q","INSTANCE_CHAT"))
locked=false
InCombatLockdown=function() return true end
assert(not env.send("Q","INSTANCE_CHAT","mate-otherrealm") and #output==2)
InCombatLockdown=function() return false end
issecretvalue=function(v) return v=="Secret" end
callback(nil,"CHAT_MSG_ADDON","EL_TEST","Q","INSTANCE_CHAT","Secret","Mate-OtherRealm")
assert(#recv==2)
Enum.SendAddonMessageResult.AddOnMessageLockdown=11
Enum.SendAddonMessageResult.ChannelThrottle=8
C_ChatInfo.SendAddonMessage=function() return 11 end
assert(select(2,env.send("Q","INSTANCE_CHAT"))=="chatRestricted")
C_ChatInfo.SendAddonMessage=function() return 8 end
assert(select(2,env.send("Q","INSTANCE_CHAT"))=="throttle")
print("Worldcore co-op protocol: eight bosses and recovery from lost ACK and silent group delivery passed")
