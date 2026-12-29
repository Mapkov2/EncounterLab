-- Position and overlap regressions discovered in the two Heroic reviews.
local base=(arg[1] or "EncounterLab").."/"
local EL={WorldcoreSoloSpecs={}}
local locale="enUS"
function GetLocale() return locale end
for _,name in ipairs({"Simulation","WorldcoreMelee","EccutusFight","EccutusUI","VixilathFight","VixilathUI"}) do
 assert(loadfile(base..name..".lua"))("EncounterLab",EL)
end
local E,V=EL.EccutusFight,EL.VixilathFight
local function advance(f,t)
 while f.state.time+1e-7<t do
  assert(not f.state.result,"unexpected end of exercise")
  f:Advance(math.min(.1,t-f.state.time),{})
 end
end
local function step(f) f:Advance(1/60,{}) end
local n,failed=0,0
local function check(ok,label)
 n=n+1
 if not ok then failed=failed+1;print("FAIL "..label) end
end

for _,seed in ipairs({1,2}) do
 local f=E.New(seed,"forge")
 local s=f.state
 advance(f,E.forgeAt[1]+.1)
 local forge=s.forge
 local lane=forge.cover
 s.player.x=lane.a.x+(lane.b.x-lane.a.x)*.27
 s.player.y=lane.a.y+(lane.b.y-lane.a.y)*.27
 advance(f,forge.start+8.8)
 check(s.playerBeam==8,"eight opening player ticks, seed "..seed)
 local soakers={}
 for i,l in ipairs(forge.lanes) do soakers[i]=l.soaker end
 s.player.x,s.player.y=0,.6
 advance(f,forge.start+11)
 for i,l in ipairs(forge.lanes) do
  check(l.soaker and l.soaker~=soakers[i],"fresh blocker on lane "..i.." seed "..seed)
 end
 check(forge.helper==lane.soaker,"personal replacement matches blocker")
 advance(f,forge.start+26)
 for i,a in ipairs(s.raid) do
  check(E.BeamStacks(a,s.time)<=E.beamSwapStacks,"no permanent NPC soak "..i)
 end
 check(forge.charge<=3,"rotation did not leak beams")
end
do
 local f=E.New(2)
 local s=f.state
 s.events,s.nextPulse,s.raidHP={},.1,50
 local a=s.raid[5]
 a.stacks,a.beamUntil=8,15
 advance(f,.11)
 check(s.raidHP<50+4.4*.10,"outgoing NPC's beam stacks keep hurting the raid")
end
do
 local f=E.New(2,"arrow")
 local s=f.state
 advance(f,s.time+30.6)
 local flash=assert(s.flash)
 local x=flash.lines[2].a.x
 s.weapon=nil
 for _,a in ipairs(s.raid) do a.x=a.x+.1 end
 s.player.x=s.player.x+.1
 check(flash.lines[2].a.x==x,"resolved arrow does not slide after the impact")
end
do
 local f=E.New(1,"arrow")
 local s=f.state
 advance(f,s.time+21)
 local q=assert(s.weapon)
 assert(q.own==1 or q.own==3)
 local other=q.people[q.own==1 and 3 or 1].p
 s.player.x,s.player.y=other.x,other.y
 s.matrices,s.lastMistake,q.ends={},nil,s.time
 step(f)
 check(s.lastMistake and s.lastMistake.detail=="cross","marked player can clip an unrelated Arrow leg")
end
do
 local f=V.New(1)
 local s=f.state
 s.events={{key="soak",index=1,at=0}}
 advance(f,7.9)
 check(not s.soak.own and math.abs(s.soak.x)<.28 and math.abs(s.soak.y)<.52,
       "NPC soak stays off cargo lanes and inside stacking space")
 advance(f,8.2)
 check(s.pools[1].cap<=.14,"NPC team groups on Collision")
end
do
 local f=V.New(1)
 local s=f.state
 s.events={{key="beam",index=1,at=3}}
 s.dome={at=0,x=.1,y=.26,r=.225,stackAt=0,ends=14}
 s.player.x,s.player.y=0,.23
 advance(f,3.8)
 check(s.lastMistake and s.lastMistake.detail=="frontal","Aegis does not excuse a direct Omega hit")
 for _,lang in ipairs({"enUS","deDE"}) do
  locale=lang
  local _,_,_,_,badge=EL.WorldcoreSoloSpecs.vixilath.coach(s)
  check(badge==(lang=="enUS" and "FRONTAL" or "FRONTALE"),"frontal cue in "..lang)
 end
 for i,a in ipairs(s.raid) do
  check(V.AegisMultiplier(s,a)<1 and math.abs(a.x)>.105,"NPC "..i.." avoids Omega inside dome")
 end
 s.player.x=.17
 local _,_,_,_,badge=EL.WorldcoreSoloSpecs.vixilath.coach(s)
 check(badge=="IN AEGIS","safe side remains valid")
end
do
 local f=V.New(1)
 local s=f.state
 s.events={}
 s.adds={{kind="wing",cast="force",x=.44,y=-.8,hp=85,ends=0,target=s.player,aim={x=0,y=.1},selfKick=false}}
 step(f)
 check(#s.darkForce==1,"Dark Force launches even from a wing with a delegated interrupt")
end
do
 local f=V.New(1)
 local s=f.state
 s.events={}
 local wing={kind="wing",cast="spit",x=.44,y=-.8,hp=85,ends=1.5,target=s.player,selfKick=false}
 s.adds={wing}
 advance(f,.8)
 check(not wing.cast and not s.player.spitUntil and s.npcKicks==1,"a delegated Spit is visibly interrupted before impact")
 wing.cast,wing.ends,wing.target,wing.aim="force",s.time+1,s.player,{x=.12,y=.15}
 local cast=EL.WorldcoreSoloSpecs.vixilath.cast({},s)
 check(cast and cast:find("Dark Force"),"Dark Force stays visible independently of kick assignment")
 s.raidHP=50
 local a=s.raid[3]
 s.darkForce={{x=a.x,y=a.y,dx=0,dy=1,target=s.player,ends=s.time+1}}
 step(f)
 check(s.darkForceHits==1 and s.raidHP<50,"the raid pays for an NPC body block")
end
do
 local f=V.New(1)
 local s=f.state
 s.events={{key="crystal",index=1,at=0},{key="soak",index=3,at=0}}
 s.player.destabilize=12
 step(f)
 local coach=EL.WorldcoreSoloSpecs.vixilath.coach
 check(s.soak.own and coach(s)==V.names.crystal,"drop the earlier personal crystal before stacking")
 advance(f,5.6)
 check(coach(s)==V.names.soak,"bring the circle to the team before resuming cleanup")
end
do
 local f=V.New(1)
 local s=f.state
 s.events={}
 for i=1,4 do
  local a=s.raid[i]
  a.destabilize=12
  a.x,a.y=(i-2.5)*.24,.15
  s.crystals[i]={x=a.x,y=a.y+.22,r=.07,nextPulse=3}
 end
 advance(f,.7)
 check(s.shatters==4,"four clearers divide nearby crystals instead of chasing one")
end
assert(failed==0,failed.." failed checks of "..n)
print("PASS "..n.." forge and cannon fidelity checks")
