local root=(arg and arg[1] or "EncounterLab").."/"
local EL={WorldcoreSoloSpecs={},UI={}}
for _,name in ipairs({"Simulation","WorldcoreMelee","OracleFight","OracleUI","ArchaedasPuzzle","ArchaedasFight","ArchaedasCoach","ArchaedasUI"}) do
 assert(loadfile(root..name..".lua"))("EncounterLab",EL)
end
local O,A,C=EL.OracleFight,EL.ArchaedasFight,EL.ArchaedasCoach
local coach=EL.WorldcoreSoloSpecs.oracle.coach
local function tick(f,t)
 while f.state.time+1e-6<t do assert(not f.state.result);f:Advance(.1,{}) end
end
for _,de in ipairs({true,false}) do
 GetLocale=function() return de and "deDE" or "enUS" end
 for _,melee in ipairs({true,false}) do
  local f=O.New(1);local s=f.state;s.melee=melee
  for _,t in ipairs({.1,6.2,15.2}) do
   tick(f,t)
   for _,r in ipairs(s.rifts) do assert(not r.own) end
   local title,action,_,_,badge=coach(s)
   assert(title=="The Oracle" and not badge and not action:find(de and "DEINEM" or "YOUR"),"false rift at "..t)
  end
  f=O.New(2);s=f.state;s.melee=melee
  tick(f,6.2)
  local title,action,_,_,badge=coach(s)
  assert(s.rifts[1].own and title=="Riftshred" and action:find(de and "DEINEM" or "YOUR") and badge)
  tick(f,19.5)
  assert(s.lastMistake.key=="threads" and coach(s)=="Cosmic Threads","dodge before resuming the soak")
  tick(f,20.2)
  local r=s.rifts[1];r.mass=0
  assert(coach(s)=="Cosmic Threads")
  tick(f,22)
  assert(coach(s)=="The Oracle","closed rift must not trigger personal instruction")
 end
 local f=A.New(4,"mass");local s=f.state;s.melee=true
 tick(f,A.Timeline.verdict-2)
 assert(s.mechanic=="Eclipsed Verdict")
 local _,_,detail=C.Read(s,de)
 assert(not (detail or s.detail):find("Range%-DD"))
 local help
 EL.UI.ShowHelp({options={scenario="archaedas"},Modal=function() end,modalBody={SetText=function(_,text) help=text end}})
 assert(help:find(de and "Sechserring" or "six%-player ring") and not help:find(de and "Range%-DD" or "ranged DPS"),"Archaedas help")
 for _,key in ipairs({"Containment Apparatus","Malevolent Upload","Unauthorized Access","Totality"}) do
  local nextText=C.Next({mechanic=key,time=1,phase=key=="Malevolent Upload" and 2 or 3,
   access=22,eclipse=0,player={x=.2},melee=true},de)
  assert(nextText and not nextText:lower():find(de and "schie" or "shoot"),key)
 end
end
print("PASS Oracle Riftshred ownership and Threads priority, Archaedas role-neutral coaching in DE/EN")
