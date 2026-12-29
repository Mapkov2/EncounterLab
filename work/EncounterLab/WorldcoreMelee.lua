local _,EL=...
local M={}
EL.WorldcoreLab=M

-- Each encounter owns target priority and reach in its own coordinate system.
function EL.InMelee(s,target,reach)
    if not target then return false end
    local dx,dy=s.player.x-target.x,s.player.y-target.y
    return dx*dx+dy*dy<=reach*reach
end

function M.Begin(s,melee,continuous)
    s.melee=melee or nil
    s.assisted=true
    s.lab={start=s.time,last=s.time,continuous=continuous,available=0,contact=0,
        add=0,gap=0,longest=0,mistakes=0}
end

-- Sample the simulation clock, never wall time. These counters rewind along
-- with the player. Interruptions with no attackable target break the streak.
function M.Sample(s,resolve)
    local m=s.lab
    if not s.melee then return end
    local dt=s.time-m.last
    if dt<=0 then return resolve(s) end
    m.last=s.time
    local target,reach=resolve(s)
    if not target then m.gap=0;return end
    m.available=m.available+dt
    if EL.InMelee(s,target,reach) then
        m.contact=m.contact+dt
        if target~=s.boss then m.add=m.add+dt end
        m.gap=0
    else
        m.gap=m.gap+dt
        if m.gap>m.longest then m.longest,m.gapAt=m.gap,s.time-m.gap end
    end
    return target,reach
end
