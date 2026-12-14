-- Cast completions in seconds from the seven pull references in
-- docs/worldcore-heroic-rehearsal.md. Check both live simulation transitions
-- and future scheduled events. HP-dependent transitions vary by group DPS.
local EL={}
local base=arg[1] or "EncounterLab"
for _,file in ipairs({"Namespace","Simulation","Azhemoth","AzhemothRaid","AzhemothGuide",
 "KethrezarFight","EccutusFight","VixilathFight","GemellusFight","OracleFight","ArchaedasPuzzle","ArchaedasFight"}) do
 assert(loadfile(base.."/"..file..".lua"))("EncounterLab",EL)
end
local n=0
local function check(label,t,ref,tolerance)
 assert(t and math.abs(t-ref)<=(tolerance or .08),label.." expected "..ref.." got "..tostring(t))
 n=n+1
end
local function untilTime(f,t)
 local s=f.state
 while s.time<t do
  local before=s.time
  f:Advance(.1,{})
  assert(s.time>before,"stalled at "..before)
 end
 return s
end
local function scheduled(s,k,i)
 for _,e in ipairs(s.events) do
  if e.key==k then
   if i==1 then return e.at end
   i=i-1
  end
 end
end
local a=EL.Azhemoth.New({seed=17})
local s=untilTime(a,17)
assert(s.upcoming.key=="fire")
check("Sling",s.upcoming.at,24.035)
untilTime(a,24.1)
assert(s.upcoming.key=="tremor")
check("Sling impact",s.upcoming.at,25.135)
local k=EL.KethrezarFight.New(17)
s=untilTime(k,12.1)
check("Domain",s.domain.start,11.99)
check("Domain impact",s.domain.impact,17)
check("Domain 2",s.nextDomain,52.05)
check("Echoes",s.nextEcho,85.01)
for i,chapter in ipairs({"pull","arrow","staff"}) do
 local f=EL.EccutusFight.New(17,chapter)
 local t=f.state.time
 s=untilTime(f,t+10.2)
 check("Matrix "..i,s.matrixCast.ends,({18.03,168.45,320.97})[i])
 if i<3 then check("Forge Order "..i,scheduled(s,"forge",1),i==1 and 115.39 or 267.92) end
end
local v=EL.VixilathFight.New(17)
check("Omega 1",scheduled(v.state,"beam",1),46.415)
check("Omega 2",scheduled(v.state,"beam",2),215.477)
-- The third cast was interrupted by the kill. Only its warning is observed.
check("Omega 3 warning",scheduled(v.state,"beam",3)-8,376.351)
s=untilTime(v,46.6)
check("Omega active",s.beam.start,46.415)
local g=EL.GemellusFight.New(17)
for i,t in ipairs({99.016,201.263,303.495}) do
 check("Proliferate "..i,scheduled(g.state,"stars",i)+9,t)
end
local o=EL.OracleFight.New(17)
check("Invocation 1",scheduled(o.state,"phantom",1),27.037)
check("Invocation 2",scheduled(o.state,"phantom",2),87.031)
check("Calamity",scheduled(o.state,"calamity",1)+6,126.04)
s=EL.OracleFight.New(17,"final").state
for i,t in ipairs({277.77,347.8,417.78}) do
 check("Mind Crush relative to release "..i,scheduled(s,"mind",i)+6,t-244.26)
end
local ar=EL.ArchaedasFight.New(17)
s=untilTime(ar,6.2)
check("First network",s.lockdownEnds or s.npcLockdown.ends,12.04)
local timeline=EL.ArchaedasFight.Timeline
check("Second network",timeline.marks[2]+6,75.02)
check("Third network",timeline.marks[3]+6,138.02)
check("Totality",timeline.totality,261.12)
check("First verdict",timeline.verdicts[1],279.88)
check("Second verdict",timeline.verdicts[2],309.88)
print(("PASS %d Heroic timeline checks on seven reference pulls"):format(n))
