local base=(arg[1] or "EncounterLab").."/"
local EL={}
assert(loadfile(base.."Namespace.lua"))("EncounterLab",EL)
assert(loadfile(base.."WorldcoreMelee.lua"))("EncounterLab",EL)
local M=EL.WorldcoreLab
local function target(s) return s.enemy,5 end
local b={x=3,y=4}
local s={time=76,player={x=0,y=0},boss=b,enemy=b}
assert(EL.InMelee(s,b,5) and not EL.InMelee(s,b,4.99) and not EL.InMelee(s,nil,5))
M.Begin(s,true,true)
assert(s.melee and s.assisted and s.lab.start==76)
M.Sample(s,target)
s.time=78;M.Sample(s,target)
s.time=79;s.player.x=-1;M.Sample(s,target)
M.Sample(s,target)
assert(s.lab.available==3 and s.lab.contact==2 and s.lab.gap==1)
s.time=81;s.enemy=nil;M.Sample(s,target)
assert(s.lab.available==3 and s.lab.gap==0 and s.lab.longest==1)
s.time=83;s.enemy={x=0,y=0};M.Sample(s,target)
assert(s.lab.add==2 and s.lab.contact==4 and s.lab.available==5)
s.time=84;s.enemy=b;M.Sample(s,target)
s.time=86;M.Sample(s,target)
assert(s.lab.longest==3 and s.lab.gapAt==83)
local ranged={time=0}
M.Begin(ranged,false,false)
assert(not ranged.melee and not ranged.lab.continuous)
M.Sample(ranged,nil)
assert(ranged.lab.available==0)
print("Worldcore lab: contact, add switches, downtime, pauses, role isolation passed")
