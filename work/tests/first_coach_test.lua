local root=(arg[1] or "EncounterLab").."/"
local EL={UI={},WorldcoreSoloSpecs={}}
local locale
function GetLocale() return locale end
function InCombatLockdown() return false end
for _,name in ipairs({"Simulation","WorldcoreMelee","Azhemoth","AzhemothRaid","AzhemothGuide",
    "KethrezarFight","KethrezarUI","EccutusFight","EccutusUI"}) do
    assert(loadfile(root..name..".lua"))("EncounterLab",EL)
end

local failures={}
local function check(label,text,en,de)
    if not text:find(locale=="deDE" and de or en,1,true) then
        failures[#failures+1]=locale.." "..label.." -> "..text
    end
end

-- Read the actual Keth'rezar card without advancing the paused pull.
local function kethAction(fight)
    local action
    local function noop() end
    local widget=setmetatable({},{__index=function() return noop end})
    local widgets={__index=function() return widget end}
    local card=setmetatable({action={SetText=function(_,text) action=text end}},widgets)
    local board=setmetatable({card=card},widgets)
    local input={mouse={active=true}}
    function input:Clear() self.mouse.active=false end
    EL.UI.Update({options={scenario="kethrezar"},kethBoard=board,kethFight=fight,kethPaused=true,input=input},0)
    assert(not input.mouse.active,"paused coach retained mouse capture")
    return assert(action)
end

local function azAction(s)
    local G=EL.AzhemothGuide
    local _,action=G.Text((G.Resolve(s)))
    return action
end
local function eccAction(s)
    local _,action=EL.WorldcoreSoloSpecs.eccutus.coach(s)
    return action
end

for _,lang in ipairs({"enUS","deDE"}) do
    locale=lang
    local az=EL.Azhemoth.New({seed=17})
    local s=az.state
    s.melee,s.status,s.time,s.burnStart,s.phase=true,"running",2,1,"Burn: enter Crumbled Azerite"
    s.crust={{x=s.player.x,y=s.player.y,radius=4}}
    s.burnActive=EL.Azhemoth.GoldPool(s,s.player)~=nil
    local hit,reason=EL.Azhemoth.Shoot(az)
    assert(s.burnActive and not hit and reason=="range")
    check("Azhemoth distant gold",azAction(s),"out of reach","außer Reichweite")
    s.melee=nil
    check("Azhemoth ranged",azAction(s),"Keep attacking","Mach Schaden")
    s.melee=true
    s.boss.y=s.player.y+10
    assert(EL.Azhemoth.Shoot(az))
    check("Azhemoth close gold",azAction(s),"Keep attacking","Mach Schaden")

    local k=EL.KethrezarFight.New(17)
    s=k.state
    check("Keth'rezar ranged",kethAction(k),"Attack the boss","Greif den Boss")
    s.melee=true
    assert(not k:Damage())
    check("Keth'rezar pull",kethAction(k),"Close in","Geh näher")
    s.player.y=-.25
    assert(k:Damage())
    check("Keth'rezar close",kethAction(k),"Attack the boss","Greif den Boss")
    s.domain={active=true,group=1,ends=20}
    check("Keth'rezar outside",kethAction(k),"OUTER: stay out","OUTER: Bleib draußen")

    local e=EL.EccutusFight.New(17)
    s=e.state
    check("Eccutus ranged",eccAction(s),"Keep attacking","Greif")
    check("Eccutus help",EL.WorldcoreSoloSpecs.eccutus.help(),"F attacks","Mit F greifst du an")
    s.melee=true
    assert(not e:Damage())
    check("Eccutus pull",eccAction(s),"melee range","Nahkampfreichweite")
    s.player.y=-.5
    assert(e:Damage())
    check("Eccutus close",eccAction(s),"Keep attacking","Greif")

    e=EL.EccutusFight.New(17,"forge")
    s=e.state
    s.melee=true
    for i=1,7 do e:Advance(.10,{}) end
    local line=s.forge.cover
    s.player.x=line.a.x+(line.b.x-line.a.x)*.45
    s.player.y=line.a.y+(line.b.y-line.a.y)*.45
    for i=1,18 do e:Advance(.10,{}) end
    assert(s.playerBeam==1 and not e:Damage())
    check("Eccutus beam",eccAction(s),"block the amber beam","Blocke den goldenen Strahl")
    check("Eccutus beam priority",eccAction(s),"only in range","nur in Reichweite")
    s.melee=nil
    assert(e:Damage())
    check("Eccutus ranged beam",eccAction(s),"YOUR TURN","DEIN FENSTER")
end
assert(#failures==0,table.concat(failures,"\n"))
print("First three coaches OK (enUS, deDE)")
