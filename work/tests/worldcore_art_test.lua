-- Client-free contracts for the render-only helpers.
local root=(arg[1] or "EncounterLab").."/"
local EL={}
assert(loadfile(root.."WorldcoreArt.lua"))("EncounterLab",EL)
local A=EL.WorldcoreArt
local count=0
local function check(ok,msg) assert(ok,msg);count=count+1 end
local ids={}
local model={SetModelByUnit=function(_,u) assert(u=="player");return true end,
    SetModelByCreatureDisplayID=function(_,id) assert(not ids[id]);ids[id]=true;return true end}
for i=1,12 do
    local ok,accepted=A.Outfit(model,i)
    check(ok and accepted,"outfit "..i)
end
local used=false
model.SetModelByUnit=function(_,u) used=u;return true end
model.SetModelByCreatureDisplayID=function() return false end
A.Outfit(model,2)
check(used=="player","unavailable display must keep a usable participant")
check(A.Lift(0,39)==0 and A.Lift(2,39)>0 and A.Lift(2,39)<2,"jump damping")
check(A.Lift(2,7)==2,"close camera must not lose player")
check(A.Lift(15,39)>12,"keep large vertical motion in view")
local cues={
    azhemoth={descentFX={time=1,x=2,y=5}},kethrezar={slam={ends=3}},
    eccutus={weapon={kind="staff",ends=3}},vixilath={beam={ends=3}},
    gemellus={proliferate={ends=3}},oracle={beam={ends=3}},
    archaedas={cosmos={ends=3}},xalatath={crescent={ends=3}},
}
for id,state in pairs(cues) do
    state.time=1.1;state.player={};state.phase=1
    local _,cast=A.Cue(id,state)
    check(cast~=nil,id.." active effect")
    state.time=45
    local _,done=A.Cue(id,state)
    check(done==nil,id.." stale cast")
    state.time=1.1;state.result="won"
    local _,ended=A.Cue(id,state)
    check(ended==nil,id.." cast after victory")
end
local p={shotAt=5,time=5.1}
check(A.PlayerPose(p,false,0)==53,"ranged cast")
p.melee=true
check(A.PlayerPose(p,false,0)==17,"melee swing")
check(A.PlayerPose(p,true,0)==5 and A.PlayerPose(p,true,2)==38,"movement wins")
p.time=4.9
check(A.PlayerPose(p,false,0)==0,"rewind does not replay a future shot")
print(("Worldcore art: %d checks passed"):format(count))
