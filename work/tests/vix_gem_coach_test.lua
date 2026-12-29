local root=(arg[1] or "EncounterLab").."/"
local EL={WorldcoreSoloSpecs={}}
local locale
function GetLocale() return locale end
for _,name in ipairs({"Simulation","WorldcoreMelee","VixilathFight","GemellusFight","VixilathUI","GemellusUI"}) do
 assert(loadfile(root..name..".lua"))("EncounterLab",EL)
end
local V,G=EL.VixilathFight,EL.GemellusFight
local vix,gem=EL.WorldcoreSoloSpecs.vixilath.coach,EL.WorldcoreSoloSpecs.gemellus.coach
local function untilAt(f,at)
 while f.state.time+1e-6<at do
  assert(not f.state.result)
  f:Advance(.10,{})
 end
end
local failures,checks=0,0
local function check(ok,label)
 checks=checks+1
 if not ok then failures=failures+1;print("FAIL "..locale.." "..label) end
end
local function has(s,en,de)
 return s:find(locale=="deDE" and de or en,1,true)
end
for _,lang in ipairs({"enUS","deDE"}) do
 locale=lang
 local f=V.New(1,"omega")
 local s=f.state
 s.melee=true
 local _,action=vix(s)
 check(has(action,"attack","Greif"),"melee opener")
 untilAt(f,20.6)
 local c=s.cannons[2]
 assert(c.ownRunner and c.cache and c.plan=="amp")
 local n,a,d=vix(s)
 check(n==V.names.prime and has(a,"cache","Kiste") and d:find(V.names.amp,1,true),"available cache")
 s.player.x,s.player.y=c.crate.x,c.crate.y
 n,a,d=vix(s,{["2"]=true})
 check(a:find(V.names.amp,1,true) and d:find("[1]",1,true) and not d:find("[2]",1,true)
  and d:find("[3]",1,true),"cache keys hide an existing binding")
 assert(f:Interact("get"))
 n,a=vix(s)
 check(n==V.names.amp and has(a,"Load","Laden"),"carry before empty-cache warning")
 untilAt(f,36.1)
 assert(c.mode=="primed" and not c.cache and not s.player.ammo and not f:Interact("get"))
 n,a,d=vix(s)
 check(has(a,"empty","leer") and has(d,"next","nächste"),"lost cargo cannot be replaced in this window")
 -- A gunner selects the loaded shell. Only Aegis accepts a ground target.
 c.mode,c.ownGunner,c.ownRunner,c.plan="loaded",true,false,"dome"
 n,a,d=vix(s)
 check(n==V.names.dome and has(d,"Aim","Ziel"),"aim Aegis")
 c.plan="amp"
 n,a,d=vix(s)
 check(n==V.names.amp and not has(d,"Aim","Ziel") and has(d,"Fire","Feuer") and d:find("50%",1,true),"fire Titanshell directly")

 local g=G.New(3)
 untilAt(g,15.5)
 s=g.state
 assert(#s.markers==5)
 for _,m in ipairs(s.markers) do assert(m.key=="rip" and m.from~=s.player) end
 n,a,d=gem(s)
 check(n==G.names.rip and has(a,"purple","violett") and has(d,"pool","Pfütze"),"foreign Rip is not Sear")
 local rip,sear=s.markers[1],{key="sear",from=s.raid[3]}
 for _,markers in ipairs({{rip,sear},{sear,rip}}) do
  s.markers=markers
  n,a,d=gem(s)
  check(n==G.names.rip and has(a,"purple","violett") and has(d,"blue","blau"),"overlapping foreign Rip and Sear")
 end
 s.markers={sear}
 n,a,d=gem(s)
 check(n==G.names.sear and has(a,"blue","blau"),"ordinary Sear")
 sear.from=s.player;s.markers={rip,sear}
 n,a,d=gem(s)
 check(n==G.names.sear and has(a,"YOUR SEAR","DEIN SEAR"),"own Sear takes priority")
 rip.from=s.player
 n,a,d=gem(s)
 check(n==G.names.rip and has(a,"YOUR RIP","DEIN RIP"),"own Rip takes priority")
 s.proliferate={final=true,ends=s.time+4}
 n,a,d=gem(s)
 check(n==G.names.stars and has(a,"Finish","Besieg"),"fourth cast stays a burn")
end
assert(failures==0,failures.." failed")
print("PASS "..checks.." Vixilath and Gemellus coach checks")
