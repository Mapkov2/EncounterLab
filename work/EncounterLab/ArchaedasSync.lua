local _,EL=...
local Sync={prefix="EL_ARC_LOCK1"}
EL.ArchaedasSync=Sync
local Session={}; Session.__index=Session
local min,max,floor=math.min,math.max,math.floor
local alphabet="0123456789abcdefghijklmnopqrstuvwxyz"
local limit=2147483646
local tag=0
local function int(x,lo,hi)
    return type(x)=="number" and x==floor(x) and x>=lo and x<=hi and x or nil
end
local function number(s,lo,hi)
    if type(s)~="string" or not s:match("^%d+$") then return nil end
    return int(tonumber(s),lo,hi)
end
local function clamp(x)
    if type(x)~="number" or x~=x or x==math.huge or x==-math.huge then return nil end
    return max(-1,min(1,x))
end
local function byte2(n)
    local p=floor(n/36)+1
    local q=n%36+1
    return alphabet:sub(p,p)..alphabet:sub(q,q)
end
local function read2(s,i)
    return tonumber(s:sub(i,i+1),36)
end
local function pos(n)
    return byte2(floor((n+1)*100+.5))
end
local function unpos(s,i)
    local n=read2(s,i)
    return int(n,0,200) and (n-100)/100
end
local function split(message)
    if type(message)~="string" or #message>240 or message:find("[%z\1-\31\127]") then return end
    local a={}
    for v in (message.."|"):gmatch("(.-)|") do
        a[#a+1]=v
        if #a>12 then return end
    end
    return a
end
local function fresh(env)
    tag=(tag+1)%limit
    local n=(floor(env.now()*1000)+tag*16807)%limit
    return n+1
end
local function packet(...)
    local pieces={...}
    for i=1,#pieces do pieces[i]=tostring(pieces[i]) end
    return table.concat(pieces,"|")
end
local function reset(self,reason)
    self.role="idle"; self.phase=reason and "lost" or "idle"; self.reason=reason
    self.snapshot=nil; self.sim=nil; self.slot=nil; self.joined=0
    self.sid=nil; self.host=nil; self.channel=nil; self.round=0; self.seq=0
    self.accepted=0; self.peers={}; self.byName={}; self.nextSeat=0
    self.token=nil; self.seat=nil; self.lastHost=nil
    self.outgoing=nil; self.redoRequested=false; self.nextRedo=0
    self.nextOffer,self.nextSnap,self.nextKeep,self.nextSend=0,0,0,0
end
function Sync.New(env)
    local self=setmetatable({env=env},Session)
    reset(self)
    return self
end
function Session:View()
    return {role=self.role,phase=self.phase,reason=self.reason,slot=self.slot,
        joined=self.joined,snapshot=self.snapshot,redoRequested=self.redoRequested}
end
function Session:Send(...)
    if self.env.blocked() or not self.channel then return false end
    local body=packet(...)
    if #body>240 then return false end
    return self.env.send(body,self.channel)
end
function Session:Host(seed)
    if self.env.blocked() then return false,"combat" end
    local c=self.env.context()
    if not c then return false,"group" end
    if c.leader~=c.name then return false,"leader" end
    if self.role~="idle" then self:Leave() end
    reset(self)
    self.role,self.phase,self.channel="host","lobby",c.channel
    self.host,self.sid=c.name,fresh(self.env)
    self.seed=int(seed,1,limit) or fresh(self.env)
    self.peers[1]={name=c.name,seat=1,ordinal=1,seen=self.env.now()}
    self.byName[c.name]=self.peers[1]
    self.nextSeat=1; self.joined=1; self.slot=1
    self:Offer()
    return true
end
function Session:Join()
    if self.env.blocked() then return false,"combat" end
    local c=self.env.context()
    if not c then return false,"group" end
    if c.leader==c.name then return false,"hostInstead" end
    if self.role~="idle" then self:Leave() end
    reset(self)
    self.role,self.phase,self.channel="client","waiting",c.channel
    self.host,self.token=c.leader,fresh(self.env)
    self.lastHost=self.env.now()
    self:Send("Q")
    return true
end
function Session:Leave()
    if self.role=="host" then self:Send("X",self.sid)
    elseif self.role=="client" and self.sid then self:Send("L",self.sid,self.token) end
    reset(self)
    return true
end
function Session:Offer()
    self.nextOffer=self.env.now()+1
    self:Send("O",self.sid,self.round,self.phase=="lobby" and "l" or self.phase=="result" and "r" or "p",#self.peers)
end
function Session:Lobby(reason)
    self.phase,self.reason="lobby",reason
    self.sim,self.snapshot=nil,nil
    self.round=self.round+1
    self.slot=1
    self.joined=#self.peers
    self.redoRequested=false
    self:Offer()
end
function Session:Remove(peer)
    local was=self.phase~="lobby"
    self.byName[peer.name]=nil
    table.remove(self.peers,peer.ordinal)
    for i,p in ipairs(self.peers) do p.ordinal=i end
    self.joined=#self.peers
    if was then self:Lobby("peerLeft") else self:Offer() end
end
function Session:Start(seed)
    if self.role~="host" then return false,"leader" end
    if self.env.blocked() then return false,"combat" end
    local c=self.env.context()
    if not c or self.host~=c.leader or self.channel~=c.channel then return false,"groupChanged" end
    self:Prune(c,self.env.now())
    if #self.peers<2 then return false,"needPlayers" end
    local count=#self.peers>5 and 10 or 5
    self.seed=int(seed,1,limit) or self.seed or fresh(self.env)
    self.sim=EL.ArchaedasPuzzle.New(self.seed,count,#self.peers)
    self.snapshot=self.sim:Snapshot()
    self.round=self.round+1
    self.seq=0; self.redoRequested=false
    for _,p in ipairs(self.peers) do p.sequence=0; p.nextMove=nil end
    self.phase,self.slot,self.reason="playing",1,nil
    self:Offer()
    self:Broadcast()
    return true
end
function Session:Redo(seed)
    if self.role=="host" then return self:Start(int(seed,1,limit) or (self.seed*16807)%2147483647) end
    if self.role=="client" and self.sid and self.phase=="result" then
        local now=self.env.now()
        if now<(self.nextRedo or 0) then return false,"wait" end
        self.nextRedo=now+1
        self:Send("R",self.sid,self.round,self.token)
        return true
    end
    return false,"notRunning"
end
function Session:Move(x,y)
    x,y=clamp(x),clamp(y)
    if not x or not y or self.phase~="playing" or self.env.blocked() then return false end
    if self.role=="host" and self.sim then
        self.sim:SetTarget(1,x,y)
        return true
    elseif self.role=="client" and self.slot then
        self.outgoing={x,y}
        return true
    end
    return false
end
function Session:Broadcast()
    local s=self.snapshot
    if not s then return end
    self.nextSnap=self.env.now()+.20
    self.seq=self.seq+1
    local cells,order={},{}
    for i,node in ipairs(s.nodes) do
        cells[i]=pos(node.x)..pos(node.y)..pos(node.tx or node.x)..pos(node.ty or node.y)
    end
    for i,p in ipairs(self.peers) do order[i]=byte2(p.seat) end
    local crossed=0
    for i,e in ipairs(s.edges) do if e.crossed then crossed=crossed+2^(i-1) end end
    local indicators=byte2(s.crossingCount)..byte2(s.closeCount)..("%04x"):format(crossed)
    local result=s.result=="solved" and "w" or s.result=="failed" and (s.reason=="overlap" and "o" or "f") or "p"
    self:Send("S",self.sid,self.round,self.seq,s.seed,s.count,table.concat(order),
        min(9999,max(0,floor(s.remaining*10+.5))),s.phase=="spread" and "s" or "n",
        result,table.concat(cells),indicators)
end
function Session:ReceiveState(a)
    if #a~=12 or not self.seat then return false end
    local round=number(a[3],1,limit)
    local seq=number(a[4],1,limit)
    local seed=number(a[5],1,limit)
    local count=number(a[6],5,10)
    local remaining=number(a[8],0,9999)
    local phase=a[9]=="s" and "spread" or a[9]=="n" and "network"
    local status=a[10]
    if not (round and seq and seed and remaining and phase and (count==5 or count==10)) then return false end
    if round<self.round or round==self.round and seq<=self.accepted then return false end
    if not (status=="p" or status=="f" or status=="o" or status=="w") then return false end
    local indicators=a[12]
    if #indicators~=8 or not indicators:match("^[0-9a-z]+$") then return false end
    local crossed,close,mask=read2(indicators,1),read2(indicators,3),tonumber(indicators:sub(5),16)
    if not (int(crossed,0,120) and int(close,0,45) and int(mask,0,count==5 and 255 or 65535)) then return false end
    local size=#a[7]/2
    if not int(size,2,10) or (size<=5 and count~=5) or (size>5 and count~=10) then return false end
    if #a[11]~=count*8 or not a[11]:match("^[0-9a-z]+$") or not a[7]:match("^[0-9a-z]+$") then return false end
    local slot,used=nil,{}
    for i=1,size do
        local seat=read2(a[7],i*2-1)
        if not int(seat,1,1295) or used[seat] then return false end
        used[seat]=true
        if seat==self.seat then slot=i end
    end
    if not slot then return false end
    local coords={}
    for i=1,count do
        local p=(i-1)*8+1
        local x,y,tx,ty=unpos(a[11],p),unpos(a[11],p+2),unpos(a[11],p+4),unpos(a[11],p+6)
        if not (x and y and tx and ty) then return false end
        coords[i]={x,y,tx,ty}
    end
    local s=self.snapshot
    local changed=round~=self.round or not s
    if changed then
        s=EL.ArchaedasPuzzle.New(seed,count,size):Snapshot()
    elseif s.seed~=seed or s.count~=count or s.humans~=size then return false end
    for i,p in ipairs(coords) do
        local n=s.nodes[i]
        n.x,n.y,n.tx,n.ty=p[1],p[2],p[3],p[4]
    end
    s.remaining,s.phase=remaining/10,phase
    s.result=status=="w" and "solved" or (status=="f" or status=="o") and "failed" or nil
    s.reason=status=="o" and "overlap" or status=="f" and "network" or nil
    s.elapsed=phase=="spread" and 6-s.remaining or 30-s.remaining
    -- Crossing flags describe the exact host state, before coordinate compression.
    s.crossingCount,s.closeCount=crossed,close
    for _,e in ipairs(s.edges) do e.crossed=mask%2==1; mask=floor(mask/2) end
    if changed then self.seq=0;self.outgoing=nil end
    self.snapshot,self.slot,self.joined=s,slot,size
    self.round,self.accepted,self.lastHost=round,seq,self.env.now()
    self.phase,self.reason=s.result and "result" or "playing",nil
    return true
end
function Session:Receive(message,channel,sender)
    if self.role=="idle" or self.env.blocked() or channel~=self.channel then return false end
    local c=self.env.context()
    if not c or c.channel~=channel or c.leader~=self.host or sender==c.name or not c.roster[sender] then return false end
    local a=split(message)
    if not a then return false end
    local kind=a[1]
    local sid=number(a[2],1,limit)
    local now=self.env.now()
    if self.role=="host" then
        if kind=="Q" and #a==1 then
            if now>=self.nextOffer-.50 then self:Offer() end
            return true
        end
        if sid~=self.sid then return false end
        local p=self.byName[sender]
        local nonce=number(a[3],1,limit)
        if kind=="J" and #a==3 and nonce then
            if not p then
                if self.phase~="lobby" or #self.peers>=10 then return false end
                -- Allocate room-local stable seat IDs, not user-supplied indices.
                self.nextSeat=self.nextSeat+1
                if self.nextSeat>1295 then return false end
                p={name=sender,seat=self.nextSeat,ordinal=#self.peers+1,token=nonce}
                self.peers[p.ordinal]=p
                self.byName[sender]=p
                self.joined=#self.peers
            elseif p.token~=nonce then
                if self.phase~="lobby" then return false end
                p.token=nonce
                p.ackAt=nil
            end
            p.seen=now
            if not p.ackAt or now>=p.ackAt+1 then
                p.ackAt=now
                self:Send("A",self.sid,nonce,p.seat,sender,#self.peers)
            end
            return true
        end
        if not p then
            if kind=="K" and #a==3 and nonce and self.phase=="lobby" then self:Send("N",sid,nonce,sender) end
            return false
        end
        if (kind=="K" or kind=="L") and #a==3 and nonce==p.token then
            p.seen=now
            if kind=="L" then self:Remove(p) end
            return true
        end
        local round=number(a[3],1,limit)
        local token=number(a[4],1,limit)
        if round~=self.round or token~=p.token then return false end
        if kind=="R" and #a==4 and self.phase=="result" then
            p.seen=now; self.redoRequested=true; return true
        elseif kind=="M" and #a==7 and self.phase=="playing" and self.sim then
            local seq=number(a[5],1,limit)
            local ux,uy=number(a[6],0,200),number(a[7],0,200)
            if not (seq and ux and uy) or seq<=p.sequence or (p.nextMove and now<p.nextMove) then return false end
            p.seen,p.sequence,p.nextMove=now,seq,now+.10
            self.sim:SetTarget(p.ordinal,(ux-100)/100,(uy-100)/100)
            return true
        end
    elseif sender==self.host then
        if kind=="O" and #a==5 and sid and (not self.sid or self.sid==sid) then
            local round=number(a[3],0,limit)
            local known=a[4]
            local joined=number(a[5],1,10)
            if not round or not joined or (known~="l" and known~="p" and known~="r") or round<self.round then return false end
            self.sid,self.joined,self.lastHost=sid,joined,now
            if known=="l" and (round>self.round or not self.snapshot) then
                self.snapshot=nil;self.slot=nil;self.round=round;self.accepted=0
                self.phase=self.seat and "lobby" or "waiting"
                self.reason=not self.seat and joined==10 and "full" or nil
            elseif not self.seat and self.phase=="waiting" then
                self.reason=joined==10 and "full" or "roundStarted"
            end
            if not self.seat and known=="l" and now>=self.nextKeep then
                self.nextKeep=now+1
                self:Send("J",self.sid,self.token)
            end
            return true
        end
        if not sid or sid~=self.sid then return false end
        if kind=="N" and #a==4 and a[4]==c.name and number(a[3],1,limit)==self.token and self.phase=="lobby" then
            self.seat,self.token,self.phase=nil,fresh(self.env),"waiting"
            return true
        elseif kind=="A" and #a==6 and a[5]==c.name and number(a[3],1,limit)==self.token then
            local seat,joined=number(a[4],1,1295),number(a[6],2,10)
            if not seat or not joined or self.seat and self.seat~=seat then return false end
            self.seat,self.joined,self.lastHost=seat,joined,now
            if self.phase=="waiting" then self.phase,self.reason="lobby",nil end
            return true
        elseif kind=="S" then return self:ReceiveState(a)
        elseif kind=="X" and #a==2 then reset(self,"hostLeft"); return true end
    end
    return false
end
function Session:Prune(c,now)
    for i=#self.peers,2,-1 do
        local p=self.peers[i]
        if not c.roster[p.name] or now-p.seen>6 then self:Remove(p) end
    end
end
function Session:Tick(dt)
    if self.role=="idle" then return end
    if self.env.blocked() then reset(self,"combat");return end
    local c=self.env.context()
    if not c or c.channel~=self.channel or c.leader~=self.host then reset(self,"groupChanged");return end
    local now=self.env.now()
    if self.role=="host" then
        self:Prune(c,now)
        if now>=self.nextOffer then self:Offer() end
        local freshResult=false
        if self.phase=="playing" and self.sim then
            self.sim:Advance(max(0,min(dt or 0,.25)))
            self.snapshot=self.sim:Snapshot()
            if self.snapshot.result then self.phase="result"; freshResult=true end
        end
        if self.snapshot and (freshResult or now>=self.nextSnap) then self:Broadcast() end
    else
        if now-self.lastHost>7 then reset(self,self.sid and "hostLost" or "noHost"); return end
        if now>=self.nextKeep then
            self.nextKeep=now+1
            if self.sid and self.seat then self:Send("K",self.sid,self.token)
            -- Also recovers a lost seat ACK during play.
            elseif self.sid then self:Send("J",self.sid,self.token)
            else self:Send("Q") end
        end
        if self.outgoing and self.phase=="playing" and now>=self.nextSend then
            local p=self.outgoing
            self.outgoing=nil
            self.seq=self.seq+1
            self.nextSend=now+.16
            local sent=self:Send("M",self.sid,self.round,self.token,self.seq,floor((p[1]+1)*100+.5),floor((p[2]+1)*100+.5))
            if sent==false then self.outgoing=p end
        end
    end
end

-- Gethe/wow-ui-source ptr2 12.2.0 (71371), d5933a2b90802685e49fa74054132dffa60c145b:
-- Blizzard_APIDocumentationGenerated.toc -> ChatInfoDocumentation.lua,
-- ChatConstantsDocumentation.lua and UnitDocumentation.lua (prefix, send,
-- event payload, return codes, UnitFullName and group leader).
-- Blizzard_CompactRaidFrames.toc -> Blizzard_CompactRaidFrameContainer.lua
-- (IsInRaid, GetNumGroupMembers, GetNumSubgroupMembers).
-- Blizzard_FrameXMLUtil.toc -> PartyUtil.lua (IsInGroup).
-- No positions, live encounter information, or public chat used.
local function isSecret(value)
    return type(issecretvalue)=="function" and issecretvalue(value)
end
local function normalized(name,realm)
    if isSecret(name) or isSecret(realm) or type(name)~="string" or name=="" or name:find("|",1,true) then return end
    if not name:find("-",1,true) then
        realm=type(realm)=="string" and realm~="" and realm or GetNormalizedRealmName()
        if isSecret(realm) or type(realm)~="string" or realm=="" then return end
        name=name.."-"..realm
    end
    local address=name:gsub("%s","")
    return address:lower(),address
end
local function readContext()
    local instanceCategory=LE_PARTY_CATEGORY_INSTANCE
    local inInstanceGroup=instanceCategory and IsInGroup(instanceCategory)
    if isSecret(inInstanceGroup) then return end
    local category=inInstanceGroup and instanceCategory or nil
    local grouped,raid=IsInGroup(category),IsInRaid(category)
    if isSecret(grouped) or isSecret(raid) or not grouped then return end
    local c={channel=inInstanceGroup and "INSTANCE_CHAT" or raid and "RAID" or "PARTY",roster={},addresses={}}
    local function add(unit)
        local name,realm=UnitFullName(unit)
        local n,address=normalized(name,realm)
        if n then
            c.roster[n]=true
            c.addresses[n]=address
            local leader=UnitIsGroupLeader(unit,category)
            if not isSecret(leader) and leader then c.leader=n end
        end
        return n
    end
    c.name=add("player")
    local size
    if raid then size=GetNumGroupMembers(category) else size=GetNumSubgroupMembers(category) end
    if isSecret(size) or not int(size,0,40) then return end
    for i=1,size do add((raid and "raid" or "party")..i) end
    if c.name and c.leader then return c end
end
function EL.CreateTrainingPartyTransport(prefixName, factory, allowDirect)
    local c=C_ChatInfo
    if not c or type(c.RegisterAddonMessagePrefix)~="function" or type(c.SendAddonMessage)~="function"
        or type(CreateFrame)~="function" or type(UnitFullName)~="function" or type(GetNormalizedRealmName)~="function"
        or type(InCombatLockdown)~="function" or type(IsInGroup)~="function" or type(IsInRaid)~="function"
        or type(UnitIsGroupLeader)~="function" or type(GetNumGroupMembers)~="function" or type(GetNumSubgroupMembers)~="function" then
        return nil,"unavailable"
    end
    local ok,result=pcall(c.RegisterAddonMessagePrefix,prefixName)
    local e=Enum and Enum.RegisterAddonMessagePrefixResult
    if not ok or result==nil or result==false or (type(result)=="number" and e and result~=e.Success and result~=e.DuplicatePrefix)
        or (type(result)=="number" and not e and result~=0 and result~=1) then return nil,"unavailable" end
    local nextRead,cache=0,nil
    local traffic={sent=0,sendFail=0,received=0,accepted=0,alternate=0,unmatched=0}
    local function context()
        local now=GetTime()
        if now>=nextRead then nextRead=now+.25; cache=readContext() end
        return cache
    end
    local function report()
        local group=context()
        return (group and group.channel or "no-group"),traffic
    end
    local function blocked()
        if InCombatLockdown() then return true,"combat" end
        -- Blizzard_Game/Mainline/EventImplementation.lua uses the realm flag
        -- for the tournament broadcaster. Ordinary chat uses current lockdown
        -- and the send result. Never send or receive through a lockdown.
        local check=c.InChatMessagingLockdown or c.AreOutgoingAddonChatMessagesRestricted
        if check then
            local restricted=check()
            if isSecret(restricted) or restricted then return true,"chatRestricted" end
        end
        return false
    end
    local instance=factory({now=GetTime,blocked=blocked,context=context,report=report,send=function(message,channel,target)
        local stop,reason=blocked()
        if stop then return false,reason end
        local group=context()
        if not group or group.channel~=channel or isSecret(message) or type(message)~="string" or #message>240 then return false,"sendFailed" end
        local address=target and group.addresses[target]
        if target and (not allowDirect or not address or target==group.name) then return false,"sendFailed" end
        local sent,code
        if address then sent,code=pcall(c.SendAddonMessage,prefixName,message,"WHISPER",address)
        else sent,code=pcall(c.SendAddonMessage,prefixName,message,channel) end
        local sendResult=Enum and Enum.SendAddonMessageResult
        if isSecret(code) then return false,"chatRestricted" end
        if sent and sendResult then
            if code==sendResult.AddOnMessageLockdown and code~=nil then return false,"chatRestricted" end
            if code~=nil and (code==sendResult.AddonMessageThrottle or code==sendResult.ChannelThrottle) then
                traffic.sendFail=traffic.sendFail+1
                return false,"throttle"
            end
        end
        local ok=sent and (code==true or type(code)=="number" and code==(sendResult and sendResult.Success or 0))
        -- Only return a numeric Blizzard result; never copy a raw client error into UI.
        local why=not ok and (sent and type(code)=="number" and ("send:"..code) or "sendFailed") or nil
        if ok then traffic.sent=traffic.sent+1 else traffic.sendFail=traffic.sendFail+1 end
        return ok,why
    end})
    local event=CreateFrame("Frame")
    event:RegisterEvent("CHAT_MSG_ADDON")
    event:RegisterEvent("GROUP_ROSTER_UPDATE")
    event:RegisterEvent("PLAYER_REGEN_DISABLED")
    event:RegisterEvent("PLAYER_LEAVING_WORLD")
    event:SetScript("OnEvent",function(_,ev,prefix,payload,channel,sender)
        if ev=="GROUP_ROSTER_UPDATE" then
            nextRead=0
            instance:Tick(0)
        elseif ev=="PLAYER_REGEN_DISABLED" or ev=="PLAYER_LEAVING_WORLD" then
            if instance.role~="idle" then instance:TransportStopped(ev=="PLAYER_REGEN_DISABLED" and "combat" or "groupChanged") end
            nextRead=0
        elseif not isSecret(prefix) and not isSecret(payload) and not isSecret(channel) and prefix==prefixName then
            if instance.role=="idle" or blocked() or isSecret(sender) then return end
            traffic.received=traffic.received+1
            local group=context()
            if not group or channel~=group.channel and not (allowDirect and channel=="WHISPER") then return end
            local n=normalized(sender)
            -- CHAT_MSG_ADDON's fifth field is the target, never the sender.
            if not n or not group.roster[n] then traffic.unmatched=traffic.unmatched+1;return end
            if n==group.name then return end
            if instance:Receive(payload,group.channel,n,channel=="WHISPER") then traffic.accepted=traffic.accepted+1 end
        end
    end)
    return instance
end
function Session:TransportStopped(reason) reset(self,reason) end
local instance
function Sync.Get()
    if not instance then instance=EL.CreateTrainingPartyTransport(Sync.prefix,Sync.New) end
    if not instance then return nil,"unavailable" end
    return instance
end

