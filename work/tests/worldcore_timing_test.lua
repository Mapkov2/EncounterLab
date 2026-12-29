-- Casts, aura durations and first hits from the seven primary references in
-- docs/worldcore-heroic-rehearsal.md and comparison pulls in each boss guide.
-- Check both live simulation transitions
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
-- Hold the simulator's ordinary combat clock even after an intentional
-- positioning mistake. The reference clock never rewinds on a player death.
for _,anchor in ipairs({
 {25.3,"spikeCast",25.585},{49,"fire",56.009},{57.3,"spikeCast",57.622},
 {81,"fire",88.034},{89.3,"spikeCast",89.588},{97,"rebound",98.025},
 {105,"adds",109.040},{110,"deluge",122.293},{127,"deluge",142.144},
 {158,"burn",161.115},{194,"fire",200.130},{225,"fire",232.133},{258,"fire",264.136}
}) do
 while s.time<anchor[1] do
  if s.status=="wiped" then assert(a:Revive()) end
  local before=s.time
  a:Advance(.05,{})
  assert(s.time>before or s.status=="wiped","stalled before "..anchor[1])
 end
 assert(s.upcoming and s.upcoming.key==anchor[2],"unexpected forecast at "..s.time)
 check("Azhemoth "..anchor[2],s.upcoming.at,anchor[3])
end
local k=EL.KethrezarFight.New(17)
s=untilTime(k,12.1)
check("Domain",s.domain.start,11.99)
check("Domain impact",s.domain.impact,17)
check("Domain 2",s.nextDomain,52.05)
check("Echoes",s.nextEcho,85.01)
-- Both Keth'rezar kills have the same second Echo and 7s Assault spacing.
-- First Assault varies by almost 15s, so do not assert absolute pull time.
local echo=EL.KethrezarFight.New(17,"echo")
s=untilTime(echo,85.2)
check("Second Echo",s.nextEcho,185)
check("Post-Echo Domain",s.nextDomain,112)
local final=EL.KethrezarFight.New(17,"final")
s=untilTime(final,final.state.time+3)
local firstStart,firstEnd=s.slam.start,s.slam.ends
check("Assault cast",firstEnd-firstStart,6)
untilTime(final,firstEnd+1.3)
check("Assault cadence",s.slam.start-firstStart,7)
for i,chapter in ipairs({"pull","arrow","staff"}) do
 local f=EL.EccutusFight.New(17,chapter)
 local t=f.state.time
 if i==1 then check("Celestial Static",scheduled(f.state,"static",1),3) end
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
check("First Omega damage",s.beam.next,46.921)
check("Uninterrupted Spit",EL.VixilathFight.spitDuration,8.19)
local g=EL.GemellusFight.New(17)
for i,t in ipairs({99.016,201.263,303.495}) do
 check("Proliferate "..i,scheduled(g.state,"stars",i)+9,t)
end
local o=EL.OracleFight.New(17)
check("Invocation 1",scheduled(o.state,"phantom",1),27.037)
check("Invocation 2",scheduled(o.state,"phantom",2),87.031)
check("Calamity",scheduled(o.state,"calamity",1)+6,126.04)
s=EL.OracleFight.New(17,"final").state
check("Invocation after visions",scheduled(s,"phantom",1),292-244.26,.5)
check("Invocation after visions 2",scheduled(s,"phantom",2),362-244.26,.5)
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
-- Recreate the 15th core arrival at three different points. The clock
-- for Verdict must follow Totality, even when the raid needed 20s longer.
-- Consequence #24, Kalamazi #41 and GBwMJ9myW2YkqAVr #33, see docs/archaedas.md.
for _,pair in ipairs({{261.119,279.884},{281.309,300.070},{261.809,280.585}}) do
 local sim=EL.ArchaedasFight.New(17,"mainframe")
 local q=sim.state
 q.events={};q.console.counter,q.console.npcDeposits=14,14
 q.adds={{kind="custodian",status="throwing",x=.44,y=.5,born=q.time-1,arrives=pair[1]-2.52,hp=0}}
 untilTime(sim,pair[1]+.15)
 assert(q.phase==3 and q.console.counter==15)
 check("Core-triggered Totality",q.phaseAt,pair[1])
 local firstVerdict
 for _,e in ipairs(q.events) do
  if e.kind=="verdict" then firstVerdict=e.at;break end
 end
 check("First Verdict after variable intermission",firstVerdict,pair[2])
end
print(("PASS %d Heroic timeline checks on seven bosses including comparison pulls"):format(n))
