-- Separate Lua environments, from RegisterAddonMessagePrefix and UnitFullName
-- through the real transport and CHAT_MSG_ADDON, without a running client.
local base=arg[1] or "EncounterLab"
local function exercise(count,channel,loss)
 local participants,queue,time,maxBytes,dropped={},{},100,0,0
 local raid=channel=="RAID"
 local function player(i) return "Member"..i end
 local function realm(i) return i%2==1 and "First Realm" or "Other Realm" end
 local function address(i) return player(i).."-"..realm(i):gsub(" ","") end
 local function create(i)
  local p={registered={},sent=0,stopped=false,locked=false}
  local function unit(u)
   if u=="player" then return i end
   local n=tonumber(u:match("%d+"))
   if raid then return n end
   return n<i and n or n+1
  end
  local env=setmetatable({
   GetTime=function() return time end,
   LE_PARTY_CATEGORY_INSTANCE=2,
   InCombatLockdown=function() return p.stopped end,
   GetNormalizedRealmName=function() return realm(i):gsub(" ","") end,
   UnitFullName=function(u) local j=unit(u);return player(j),realm(j)~=realm(i) and realm(j) or "" end,
   UnitIsGroupLeader=function(u,category) return unit(u)==1 end,
   IsInGroup=function(c) return not c or channel=="INSTANCE_CHAT" end,
   IsInRaid=function() return raid end,
   GetNumSubgroupMembers=function() return count-1 end,
   GetNumGroupMembers=function() return count end,
   CreateFrame=function() return {
    RegisterEvent=function(_,name) p.registered[name]=true end,
    SetScript=function(_,name,cb) assert(name=="OnEvent");p.receive=cb end} end,
   Enum={RegisterAddonMessagePrefixResult={Success=0,DuplicatePrefix=1},
    SendAddonMessageResult={Success=0,AddonMessageThrottle=3,ChannelThrottle=8,AddOnMessageLockdown=11}},
   C_ChatInfo={
    RegisterAddonMessagePrefix=function(name) assert(#name<=16);p.prefix=name;return 0 end,
    -- Realm policy for tournament broadcasting may be true outside lockdown.
    AreOutgoingAddonChatMessagesRestricted=function() return true end,
    InChatMessagingLockdown=function() return p.locked end,
    SendAddonMessage=function(prefix,body,ch,target)
     assert(prefix==p.prefix and #body<=240 and not p.stopped and not p.locked)
     assert(ch==channel or (count==2 and ch=="WHISPER" and target==address(3-i)))
     maxBytes=math.max(maxBytes,#body)
     p.sent=p.sent+1
     if loss=="throttle" and i==1 and p.sent==1 then return 3 end
     if ch~="WHISPER" and (loss=="group" or loss=="outbound" and i==2 or loss=="inbound" and i==1) then return 0 end
     if loss=="first" and i==count and body:sub(1,2)=="P|" and dropped==0 then dropped=1;return 0 end
     local packet={i,prefix,body,ch,target}
     if loss=="jitter" then
      if p.sent%23==0 then dropped=dropped+1;return 0 end
      packet.due=time+(p.sent%31==0 and 1.5 or (p.sent+i)%4*.1)
     end
     queue[#queue+1]=packet
     return 0
    end}
  },{__index=_G})
  local EL={VERSION=loss=="version" and i==2 and "different" or "test"}
  for _,file in ipairs({"ArchaedasSync","WorldcoreCoop"}) do
   local chunk=assert(loadfile(base.."/"..file..".lua"))
   setfenv(chunk,env)("EncounterLab",EL)
  end
  p.W=EL.WorldcoreCoop
  p.c=assert(p.W.Get())
  assert(p.registered.CHAT_MSG_ADDON and p.registered.PLAYER_REGEN_DISABLED)
  return p
 end
 local function tick(n)
  for _=1,n do
   time=time+.1
   for _,p in ipairs(participants) do
    if loss=="jitter" and p.c.localState then p.c.localState.time=time-100 end
    p.c:Tick()
   end
   local items=queue;queue={}
   for _,packet in ipairs(items) do
    local i,prefix,body,ch,target=unpack(packet)
    if packet.due and packet.due>time then queue[#queue+1]=packet
    else for j,p in ipairs(participants) do
     if not target or target==address(j) then
      local sender=realm(i)==realm(j) and player(i) or address(i)
      p.receive(nil,"CHAT_MSG_ADDON",prefix,body,ch,sender,target or "",0,0,"",0,"Player-"..i)
     end
    end end
   end
  end
 end
 for i=1,count do participants[i]=create(i) end
 local host=participants[1].c
 assert(host:Host())
 for i=2,count do assert(participants[i].c:Join()) end
 tick(90)
 if loss=="version" then
  assert(not host.confirmed and participants[2].c.reason=="version" and not host:Start("oracle",52))
  print("PASS mismatched builds stop before pull")
  return
 end
 if not host.confirmed then
  error(("duo handshake failed, host=%s guest=%s wire sends=%d"):format(participants[1].W.Status(),participants[2].W.Status(),participants[1].sent+participants[2].sent))
 end
 for i=2,count do assert(participants[i].c.confirmed,"guest missing leader confirmation") end
 assert(#host.names==count and host:Start("oracle",52))
 local function sample(i)
  return {x=.10*i,y=-.02*i,z=0,yaw=i/2,moving=true,hp=100-i,raid=99,boss=88,time=7,
   damage=.5*i,mechanic=1,paused=false,outcome="p"}
 end
 host.localState=sample(1)
 tick(25)
 for i=2,count do
  local g=participants[i].c
  assert(g.boss=="oracle" and g.seed==52 and host.names[g.slot]==address(i):lower() and g.remote.boss==88)
  g.localState=sample(i)
 end
 tick(40)
 for i,p in ipairs(participants) do
  assert(#p.c.names==count)
  for j=1,count do if j~=i then
   local slot=participants[j].c.slot
   assert(p.c.names[slot]==address(j):lower())
   local r=assert(p.c:Remote(slot))
   assert(math.abs(r.x-j*.1)<.001 and r.hp==100-j)
  end end
 end
 local before=participants[1].sent
 tick(300)
 assert(participants[1].sent-before<=30,"steady-state rate above one message per second")
 if loss=="jitter" then
  tick(6000)
  assert(dropped>100 and host.phase=="running")
  for _,q in ipairs(participants) do
   assert(q.c.phase=="running" and #q.c.names==count and q.sent<660)
   if q.c~=host then assert(math.abs(q.c.remote.time-(time-100))<3) end
  end
  print(("PASS ten simulated minutes with %d losses and reordered packets"):format(dropped))
 end
 local p=participants[count]
 p.stopped=true
 p.receive(nil,"PLAYER_REGEN_DISABLED")
 local sent=p.sent
 tick(100)
 assert(p.sent==sent and p.c.role=="idle" and host.role=="idle","combat or disconnect did not stop group")
 p.stopped=false;p.locked=true
 assert(not p.c:Join() and p.sent==sent)
 print(("PASS %d clients %s %s, max packet %d bytes"):format(count,channel,loss,maxBytes))
end
exercise(2,"PARTY","normal")
exercise(2,"PARTY","group")
exercise(2,"PARTY","outbound")
exercise(2,"PARTY","inbound")
exercise(2,"PARTY","version")
exercise(2,"INSTANCE_CHAT","throttle")
exercise(5,"PARTY","first")
exercise(8,"RAID","first")
exercise(8,"RAID","jitter")
