local base=(arg and arg[1]) or "EncounterLab/"
local EL={}
assert(loadfile(base.."ArchaedasPuzzle.lua"))("EncounterLab",EL)
assert(loadfile(base.."ArchaedasSync.lua"))("EncounterLab",EL)
local S=EL.ArchaedasSync
local checks=0
local function test(name,fn)
    fn()
    checks=checks+1
    print("PASS "..name)
end
local function rig(n)
    local f={time=0,leader="p1-realm",channel="RAID",members={},queue={},log={},sessions={},blocked={},devices={}}
    for i=1,n do
        local name="p"..i.."-realm"
        f.members[name]=true
        f.sessions[i]=S.New({
            now=function() return f.time end,
            blocked=function() return not not f.blocked[i] end,
            context=function()
                if not f.members[name] then return end
                return {name=name,leader=f.leader,channel=f.channel,roster=f.members}
            end,
            send=function(payload,channel)
                assert(not f.blocked[i],"combat send")
                assert(#payload<=240,"addon message too long")
                local m={payload,channel,name}
                f.queue[#f.queue+1]=m
                f.log[#f.log+1]=m
                return true
            end,
        })
    end
    function f:flush()
        while #self.queue>0 do
            local q=self.queue
            self.queue={}
            for _,m in ipairs(q) do
                for i,s in ipairs(self.sessions) do
                    if not self.devices[i] and not (self.drop and self.drop(i,m)) then s:Receive(unpack(m)) end
                end
            end
        end
    end
    function f:step(seconds)
        local stop=self.time+seconds
        while self.time<stop-1e-8 do
            local dt=math.min(.05,stop-self.time)
            self.time=self.time+dt
            for i,s in ipairs(self.sessions) do if not self.devices[i] then s:Tick(dt) end end
            self:flush()
        end
    end
    function f:join(n)
        local host=self.sessions[1]
        assert(host:Host(42))
        for i=2,n do assert(self.sessions[i]:Join()) end
        self:step(1.50)
        assert(host:View().joined==n)
        return host
    end
    return f
end
test("lobby is leader-only, opt-in, and needs two addon users",function()
    local f=rig(3)
    local host,client,guest=unpack(f.sessions)
    local ok,reason=client:Host(1)
    assert(not ok and reason=="leader")
    assert(host:Host(1))
    ok,reason=host:Start()
    assert(not ok and reason=="needPlayers")
    f:flush()
    assert(client:View().role=="idle" and guest:View().role=="idle")
    assert(client:Join())
    f:step(1.5)
    assert(host:Start())
    f:flush()
    assert(client:View().phase=="playing" and guest:View().snapshot==nil)
    assert(host:View().snapshot.humans==2 and #client:View().snapshot.nodes==5 and client:View().snapshot.nodes[3].bot)
end)
test("RAID syncs 10 human owners, 16 edges and movement with bounded packets",function()
    local f=rig(10)
    local host=f:join(10)
    assert(host:Start(782))
    f:step(.30)
    for i,s in ipairs(f.sessions) do
        local v=s:View()
        assert(v.slot==i and v.snapshot.count==10 and v.snapshot.seed==782 and #v.snapshot.edges==16)
        assert(not v.snapshot.nodes[i].bot and v.joined==10)
    end
    local h=host:View().snapshot
    local old=h.nodes[9].tx
    assert(f.sessions[10]:Move(3,-2))
    f:step(.55)
    local client=f.sessions[10]:View().snapshot
    assert(h.nodes[10].tx>.80 and h.nodes[10].ty<-.85 and h.nodes[9].tx==old)
    assert(math.abs(client.nodes[10].x-h.nodes[10].x)<.13 and math.abs(client.nodes[10].tx-h.nodes[10].tx)<=.011)
    assert(h.crossingCount==client.crossingCount and h.closeCount==client.closeCount)
end)
test("Group sync transfers authoritative result and waits for host to choose Redo",function()
    local f=rig(3)
    f.channel="PARTY"
    local host=f:join(3)
    local guest=f.sessions[2]
    assert(host:Start(184))
    f:step(.25)
    local s=host:View().snapshot
    f:step(6)
    assert(s.phase=="network")
    for i=1,3 do assert(f.sessions[i]:Move(s.nodes[i].goalX,s.nodes[i].goalY)) end
    f:step(13)
    assert(s.result=="solved",tostring(s.reason))
    assert(guest:View().phase=="result" and guest:View().snapshot.result=="solved")
    assert(guest:Redo())
    f:step(.1)
    assert(host:View().redoRequested and host:View().snapshot.seed==184)
    assert(host:Redo(185))
    f:step(.25)
    assert(not host:View().redoRequested and guest:View().snapshot.seed==185)
    assert(guest:View().snapshot.phase=="spread" and not guest:View().snapshot.result)
end)
test("Reject stale moves/snapshots, unjoined roster members, bad coordinates and wrong channels",function()
    local f=rig(3)
    local host=f:join(2)
    assert(host:Start())
    f:step(.25)
    local guest=f.sessions[2]
    local snap
    for _,m in ipairs(f.log) do if m[1]:sub(1,2)=="S|" then snap=m[1] end end
    assert(snap and not guest:Receive(snap,"RAID","p3-realm"))
    assert(not guest:Receive(snap,"PARTY","p1-realm"))
    local sequence=guest.accepted
    assert(not guest:Receive(snap,"RAID","p1-realm") and guest.accepted==sequence)
    local sid,round,token=host.sid,host.round,guest.token
    local function move(seq,x,y) return table.concat({"M",sid,round,token,seq,x,y},"|") end
    assert(not host:Receive(move(1,100,100),"RAID","p3-realm"))
    assert(not host:Receive(move(1,900,100),"RAID","p2-realm"))
    assert(not host:Receive(move(1,100,"-1"),"RAID","p2-realm"))
    assert(host:Receive(move(1,145,145),"RAID","p2-realm"))
    f:step(.15)
    assert(not host:Receive(move(1,25,25),"RAID","p2-realm"))
    assert(host:View().snapshot.nodes[2].tx==.45)
    assert(not f.sessions[2]:Move(0/0,0))
    assert(not f.sessions[2]:Receive(("a"):rep(241),"RAID","p1-realm"))
    assert(host:Redo(2))
    assert(not host:Receive(move(999,25,25),"RAID","p2-realm"))
end)
test("Departures and timeouts return remaining peers to lobby; leader departure closes",function()
    local f=rig(4)
    local host=f:join(4)
    assert(host:Start())
    f:step(.25)
    f.members["p2-realm"]=nil
    f:step(.30)
    local guest=f.sessions[3]
    assert(host:View().phase=="lobby" and host:View().reason=="peerLeft" and host:View().joined==3)
    assert(guest:View().phase=="lobby" and not guest:View().snapshot)
    assert(host:Start())
    f:step(.25)
    assert(guest:View().slot==2)
    f.devices[4]=true
    f:step(6.6)
    assert(host:View().phase=="lobby" and host:View().joined==2)
    f.leader="p3-realm"
    f:step(.10)
    assert(host:View().phase=="lost" and guest:View().phase=="lost")
end)
test("A pruned guest rejoins the next lobby even if it kept receiving offers",function()
    for _,playing in ipairs({true,false}) do
        local f=rig(2)
        local host=f:join(2)
        local guest=f.sessions[2]
        assert(host:Receive("Q",f.channel,"p2-realm"))
        if playing then assert(host:Start(80));f:step(.3) end
        local old=guest.seat
        f.drop=function(i,m) return i==1 and m[3]=="p2-realm" end
        f:step(6.6)
        assert(host.joined==1 and guest.phase=="lobby")
        f.drop=nil;f:step(3)
        assert(host.joined==2 and guest.seat~=old and guest.seat==host.peers[2].seat)
        assert(host:Start(81));f:step(.3)
        assert(guest.slot==2 and guest.snapshot.seed==81)
    end
end)
test("Lost seat ACK is recovered after start, while new peers wait for the next lobby",function()
    local f=rig(3)
    local host=f:join(1)
    local guest,late=f.sessions[2],f.sessions[3]
    local first
    f.drop=function(i,m)
        if i==2 and m[1]:sub(1,2)=="A|" and not first then first=true;return true end
    end
    assert(guest:Join())
    f:flush()
    for _=1,40 do if first then break end; f:step(.05) end
    assert(first and host:View().joined==2 and guest:View().phase=="waiting")
    assert(host:Start(782))
    assert(late:Join())
    f:step(1.6)
    assert(guest:View().slot==2 and guest:View().phase=="playing")
    assert(late:View().phase=="waiting" and not late:View().snapshot)
    guest:Leave()
    f:step(1.6)
    assert(host:View().phase=="lobby" and late:View().phase=="lobby")
    assert(host:Start(731))
    f:step(.3)
    assert(late:View().slot==2 and late:View().snapshot.seed==731)
end)
test("Combat and explicit leave send no forbidden movement; client notices missing host",function()
    local f=rig(2)
    local host=f:join(2)
    assert(host:Start())
    f:step(.2)
    local guest=f.sessions[2]
    f.blocked[2]=true
    assert(not guest:Move(0,0))
    f:step(.1)
    assert(guest:View().phase=="lost" and guest:View().reason=="combat")
    local ok,reason=guest:Join()
    assert(not ok and reason=="combat")
    f.blocked[2]=nil
    f.devices[1]=true
    assert(guest:Join())
    f:step(7.2)
    assert(guest:View().phase=="lost" and guest:View().reason=="noHost")
    f.devices[1]=nil
    host:Leave()
    assert(host:View().role=="idle")
end)
test("WoW adapter uses verified event layout and numeric success codes",function()
    local session,why=S.Get()
    assert(not session and why=="unavailable")
    local es,sent,clock={}, {}, 0
    local callbacks={}
    C_ChatInfo={
        RegisterAddonMessagePrefix=function(prefix) assert(prefix==S.prefix); return 0 end,
        SendAddonMessage=function(prefix,payload,channel)
            sent[#sent+1]={prefix,payload,channel}
            return 0
        end,
    }
    Enum={RegisterAddonMessagePrefixResult={Success=0,DuplicatePrefix=1},SendAddonMessageResult={Success=0}}
    CreateFrame=function()
        return {
            RegisterEvent=function(_,name) es[name]=true end,
            SetScript=function(_,name,fn) callbacks[name]=fn end,
        }
    end
    GetTime=function() return clock end
    InCombatLockdown=function() return false end
    IsInGroup=function() return true end
    IsInRaid=function() return false end
    GetNumGroupMembers=function() return 2 end
    GetNumSubgroupMembers=function() return 1 end
    GetNormalizedRealmName=function() return "HomeRealm" end
    UnitFullName=function(unit)
        if unit=="player" then return "Host",nil end
        if unit=="party1" then return "Guest","Other Realm" end
    end
    UnitIsGroupLeader=function(unit) return unit=="player" end
    session=assert(S.Get())
    assert(S.Get()==session and es.CHAT_MSG_ADDON and es.GROUP_ROSTER_UPDATE and es.PLAYER_REGEN_DISABLED)
    assert(session:Host(42))
    assert(sent[1][1]==S.prefix and sent[1][3]=="PARTY")
    local hostRoom=session.sid
    local f=assert(callbacks.OnEvent)
    f(nil,"CHAT_MSG_ADDON","ignored","J|"..hostRoom.."|44","PARTY","Guest-OtherRealm")
    assert(session:View().joined==1)
    f(nil,"CHAT_MSG_ADDON",S.prefix,"J|"..hostRoom.."|44","PARTY","Guest-OtherRealm")
    assert(session:View().joined==2)
    assert(sent[2][2]:find("guest%-otherrealm"))
    clock=.5
    assert(session:Start())
    f(nil,"PLAYER_REGEN_DISABLED")
    assert(session:View().phase=="lost" and session:View().reason=="combat")
end)
print(("ARCHAEDAS SYNC %d checks; 0 failed. Simulated transport; no live WoW proof."):format(checks))


