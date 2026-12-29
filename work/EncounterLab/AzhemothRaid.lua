-- Azhemoth solo raid director. Positions are encounter state (including in a
-- replay/checkpoint), not camera-relative decoration or live WoW unit data.
local _,EL=...
local R={};EL.AzhemothRaid=R
local sin,cos,pi,sqrt,atan2=math.sin,math.cos,math.pi,math.sqrt,math.atan2
local max,min=math.max,math.min
local function d2(x,y,u,v) return (x-u)^2+(y-v)^2 end
local function mix(a,b,t) return a+(b-a)*t end
local function segDistSq(x,y,ax,ay,bx,by)
    local dx,dy=bx-ax,by-ay
    local den=dx*dx+dy*dy
    local t=den>.001 and min(1,max(0,((x-ax)*dx+(y-ay)*dy)/den)) or 0
    return d2(x,y,ax+dx*t,ay+dy*t)
end
R.SegmentDistanceSquared=segDistSq
local function norm(x,y)
    local n=sqrt(x*x+y*y)
    if n<.01 then return 0,1 end
    return x/n,y/n
end
local function boundary(x,y)
    local a=atan2(y,x)
    local d=sqrt(x*x+y*y)
    local lim=max(1,EL.Azhemoth.Boundary(a)-2.4)
    if d>lim then return x*lim/d,y*lim/d end
    return x,y
end
function R.New(s)
    s.raid={}
    for i=1,9 do
        local angle=(s.startAngle or 0)+i*2*pi/9
        local role=s.ranged and (i<=2 and "tank" or i<=4 and "healer" or i<=6 and "melee" or "ranged")
            or (i==1 and "tank" or i<=3 and "healer" or i<=6 and "melee" or "ranged")
        local r=role=="tank" and 7 or role=="melee" and 8 or 13+i%3*2
        local x,y=cos(angle)*r,sin(angle)*r
        s.raid[i]={x=x,y=y,previousX=x,previousY=y,angle=angle,yaw=angle+pi,vx=0,vy=0,role=role,
            speed=8.1+i%3*.45,moving=false,task="formation"}
    end
end

-- Reserve the player's default outbound sector and leave already occupied
-- stretches of wall alone. A later bad player aim does not steer the NPCs.
local function conflictsWithLane(h,x,y,k)
    return segDistSq(k.x,k.y,h.x,h.y,x,y)<2.3^2
        or segDistSq(0,0,h.x-k.x,h.y-k.y,x-k.ex,y-k.ey)<3^2
        or d2(x,y,k.ex,k.ey)<4.4^2
end
local function wallScore(s,h,x,y,planned)
    local penalty=0
    for _,k in ipairs(s.wallCrystals) do
        if segDistSq(k.x,k.y,h.x,h.y,x,y)<3.4^2 then penalty=penalty+100 end
    end
    for _,k in ipairs(planned) do
        if conflictsWithLane(h,x,y,k) then penalty=penalty+100 end
    end
    for _,k in ipairs(s.shots) do
        if k~=h and segDistSq(k.x,k.y,h.x,h.y,x,y)<2.3^2 then penalty=penalty+100 end
    end
    return penalty
end
local function crystalPosition(s,h)
    local best,cost
    for i=0,8 do
        local f=.50+(i==0 and 0 or (i%2==0 and 1 or -1)*math.ceil(i/2)*.08)
        local x,y=mix(h.x,h.ex,f),mix(h.y,h.ey,f)
        local score=i
        for _,k in ipairs(s.crust) do
            if d2(x,y,k.x,k.y)<(k.radius+1.3)^2 then score=score+90 end
        end
        if not cost or score<cost then best,cost={x,y},score end
    end
    return best[1],best[2]
end
function R.AssignSling(s)
    local used={}
    local own=s.shots[1].own
    local planned=own and {s.shots[1]} or {}
    for i=own and 2 or 1,#s.shots do
        local h=s.shots[i]
        local best,cost
        for n=0,20 do
            local yaw=h.angle+(n%2==0 and 1 or -1)*math.ceil(n/2)*.105
            local x,y=EL.Azhemoth.WallTarget(h.x,h.y,h.x+cos(yaw)*45,h.y+sin(yaw)*45,yaw)
            local score=wallScore(s,h,x,y,planned)+n*.7
            if not cost or score<cost then best,cost={x,y},score end
            if score==0 then break end
        end
        h.ex,h.ey=best[1],best[2]
        planned[#planned+1]=h
        h.gx,h.gy=crystalPosition(s,h)
        local n,walk
        for k,b in ipairs(s.raid) do
            if not used[k] and b.role~="tank" then
                local test=d2(b.x,b.y,h.gx,h.gy)
                if not walk or test<walk then n,walk=k,test end
            end
        end
        h.raider=n
        if n then used[n]=true end
    end
end

function R.AssignSpikes(s)
    local used,plans={},{}
    for i,h in ipairs(s.spike.others) do
        local best,cost
        local phase=atan2(h.y,h.x)
        for j=0,27 do
            local a=phase+j*2*pi/28
            local r=EL.Azhemoth.Boundary(a)-7.2
            local x,y=cos(a)*r,sin(a)*r
            local risk=0
            for _,p in ipairs(s.crust) do
                if d2(p.x,p.y,x,y)<(p.radius+7.5)^2 then risk=risk+180 end
            end
            for _,p in ipairs(plans) do
                if d2(p.x,p.y,x,y)<17^2 then risk=risk+230 end
            end
            if s.upcoming and s.upcoming.key=="recall" then
                for _,p in ipairs(s.wallCrystals) do
                    local d=segDistSq(x,y,p.x,p.y,p.ox,p.oy)
                    if d<25 then risk=risk+120 end
                end
            end
            for n,b in ipairs(s.raid) do
                if not used[n] and b.role~="tank" then
                    local distance=sqrt(d2(b.x,b.y,x,y))
                    local score=risk+distance*.8+max(0,distance-38)^2*.08
                    if not cost or score<cost then best,cost={x=x,y=y,raider=n},score end
                end
            end
        end
        if best then
            h.x,h.y,h.raider=best.x,best.y,best.raider
            plans[i]=best;used[best.raider]=true
        end
    end
end

local function laneGoal(s,b,pushToEdge)
    -- Prefer the nearest open wedge, not a universal "stand centre" marker.
    local a=atan2(b.y,b.x)
    local best,cost
    for i=0,19 do
        local side=i%2==0 and 1 or -1
        local yaw=a+side*math.ceil(i/2)*pi/14
        local r=pushToEdge and EL.Azhemoth.Boundary(yaw)*.74 or 21+(i%3)*1.25
        local x,y=cos(yaw)*r,sin(yaw)*r
        local score=d2(x,y,b.x,b.y)*.035+math.abs(i)*.07
        for _,h in ipairs(s.wallCrystals) do
            local d=segDistSq(x,y,h.x,h.y,h.ox,h.oy)
            if d<25 then score=score+(25-d)*2 end
        end
        for _,h in ipairs(s.crust) do
            local d=d2(x,y,h.x,h.y)
            if d<(h.radius+2)^2 then score=score+90 end
        end
        if not cost or score<cost then best,cost={x,y},score end
    end
    return best[1],best[2]
end
local function routeAround(s,b,x,y)
    if s.burnStart then return x,y end
    -- React to the first pool occupying the destination or blocking the direct
    -- route. Re-evaluating the detour each step allows newly dropped pools.
    for _,h in ipairs(s.crust) do
        local r=h.radius+1.6
        if d2(x,y,h.x,h.y)<r*r then
            local vx,vy=norm(x-h.x,y-h.y)
            x,y=h.x+vx*(r+1),h.y+vy*(r+1)
        elseif d2(b.x,b.y,h.x,h.y)>r*r and segDistSq(h.x,h.y,b.x,b.y,x,y)<r*r then
            local vx,vy=norm(x-b.x,y-b.y)
            local ax,ay=h.x-vy*(r+2),h.y+vx*(r+2)
            local bx,by=h.x+vy*(r+2),h.y-vx*(r+2)
            if d2(b.x,b.y,ax,ay)+d2(x,y,ax,ay) <= d2(b.x,b.y,bx,by)+d2(x,y,bx,by) then return ax,ay end
            return bx,by
        end
    end
    return x,y
end
local function groundFormation(s,b,i)
    local boss=s.boss
    if b.role=="tank" then
        local vx,vy=norm(boss.x,boss.y)
        if d2(boss.x,boss.y,0,0)<4 then
            vx,vy=cos(s.startAngle+pi),sin(s.startAngle+pi)
        end
        local active=i==s.tank
        local side=active and 0 or 4
        return boss.x+vx*5.2-vy*side,boss.y+vy*5.2+vx*side,active and "tank boss" or "off tank"
    end
    local atEdge=d2(boss.x,boss.y,0,0)>17^2
    local a=b.angle
    if b.role=="melee" then
        if atEdge then
            local ux,uy=norm(-boss.x,-boss.y)
            return boss.x+ux*(8+i%2)-uy*(i-5)*2,boss.y+uy*(8+i%2)+ux*(i-5)*2,"follow boss"
        end
        return boss.x+cos(a)*(5.7+i%2),boss.y+sin(a)*(5.7+i%2),"follow boss"
    end
    local range=b.role=="healer" and 13 or 17
    return cos(a)*range+boss.x*.28,sin(a)*range+boss.y*.28,"formation"
end

local function goal(s,b,i,shot,spike)
    local t,ph=s.time,s.phase
    if ph=="Crystalline Rebound: leave the lines" or ph=="Crystalline Rebound: dodge" then
        if not b.lane or b.laneCycle~=s.cycle then
            local x,y
            if spike then
                x,y=spike.x,spike.y
                for _,h in ipairs(s.wallCrystals) do
                    if segDistSq(x,y,h.x,h.y,h.ox,h.oy)<4^2 then
                        x,y=laneGoal(s,b,true)
                        break
                    end
                end
            else x,y=laneGoal(s,b,false) end
            b.lane={x,y};b.laneCycle=s.cycle
        end
        return b.lane[1],b.lane[2],"clear rebound"
    end
    if shot then
        if ph=="Crystalline Sling: move clear" then
            local dx,dy=norm(shot.ex-shot.x,shot.ey-shot.y)
            local side=i%2==0 and -1 or 1
            return shot.gx-dy*5.2*side,shot.gy+dx*5.2*side,"dodge shot"
        end
        return shot.gx,shot.gy,"aim crystal"
    end
    if spike then return spike.x,spike.y,"drop spikes" end
    if (#s.shots>0 or ph=="Crystalline Tremor") and b.role~="tank" then
        local a,r=b.angle,6+i%3*1.1
        return s.boss.x+cos(a)*r,s.boss.y+sin(a)*r,"stack inside"
    end
    if s.spike and b.role~="tank" then
        return cos(b.angle)*12,sin(b.angle)*12,"clear spikes"
    end
    if s.aerial then
        local cover=#s.cover>=2 and s.cover[1+i%2] or s.descentPath and s.cover[1]
        if cover then
            local dx,dy=norm(cover.cx-cover.x,cover.cy-cover.y)
            local jitter=(i%3-1)*1.5
            return cover.cx-dy*jitter,cover.cy+dx*jitter,"take cover"
        end
        for _,chaser in ipairs(s.shardlings) do
            if chaser.raider==i then
                local a=atan2(b.y,b.x)
                local left,right=a+.42,a-.42
                local function point(yaw)
                    local rad=min(EL.Azhemoth.Boundary(yaw)-3,31)
                    local x,y=cos(yaw)*rad,sin(yaw)*rad
                    local score=d2(chaser.x,chaser.y,x,y)
                    for n,f in ipairs(s.raid) do if n~=i and d2(f.x,f.y,x,y)<6^2 then score=score-100 end end
                    return {x,y},score
                end
                local l,ls=point(left)
                local r,rs=point(right)
                local pos=ls + (b.kiteSide==1 and 75 or 0)>=rs+(b.kiteSide==-1 and 75 or 0) and l or r
                b.kiteSide=pos==l and 1 or -1
                return pos[1],pos[2],"kite own fixate"
            end
        end
        local h=s.adds[1+i%2]
        if h and h.broken then h=s.adds[2-i%2] end
        if h and not h.broken then
            local vx,vy=cos(h.angle),sin(h.angle)
            local nx,ny=-vy,vx
            local along,side=-5-(i%3)*1.1,(i%3-1)*3.2
            if b.role=="tank" then along,side=5,i==1 and 1.3 or -1.3 end
            if b.role=="healer" or b.role=="ranged" then along,side=-9,side*1.6 end
            return h.x+vx*along+nx*side,h.y+vy*along+ny*side,(b.role=="tank" and "hold add" or "spread on adds")
        end
    end
    if s.burnStart and s.burnAnchor and b.role=="tank" then
        local h=s.burnAnchor
        local d=i==s.tank and .19 or -.13
        return s.boss.x+h.x*d,s.boss.y+h.y*d,"lead boss to burn pools"
    end
    if s.burnStart and t-s.burnStart<10 and #s.crust>0 then
        local best,dist
        local melee=b.role=="melee"
        local goal=s.bossPath or s.boss
        for _,h in ipairs(s.crust) do
            local v=d2(b.x,b.y,h.x,h.y)
            if (not dist or v<dist) and (not melee or
                d2(goal.x,goal.y,h.x,h.y)<=(s.boss.radius+5+EL.Azhemoth.PoolRadius(s,h)*.6)^2) then
                best,dist=h,v
            end
        end
        if not best then return groundFormation(s,b,i) end
        if melee then
            local dx,dy=norm(goal.x-best.x,goal.y-best.y)
            local r=EL.Azhemoth.PoolRadius(s,best)*.60
            return best.x+dx*r,best.y+dy*r,"take burn buff"
        end
        local inset=math.min(.95,EL.Azhemoth.PoolRadius(s,best)*.60)
        return best.x+cos(b.angle)*inset,best.y+sin(b.angle)*inset,"take burn buff"
    end
    return groundFormation(s,b,i)
end

function R.Update(s,dt)
    if not s.raid then return end
    local assigned,marked={},{}
    for _,h in ipairs(s.shots) do if h.raider then assigned[h.raider]=h end end
    for _,h in ipairs(s.spike and s.spike.others or {}) do if h.raider then marked[h.raider]=h end end
    for i,b in ipairs(s.raid) do
        b.previousX,b.previousY=b.x,b.y
        if not s.defeated and dt>0 then
            local x,y,task=goal(s,b,i,assigned[i],marked[i])
            if s.aerial and task~="take cover" then
                for _,o in ipairs(s.orbs) do
                    local ox,oy=o.x+o.dx*8.3,o.y+o.dy*8.3
                    local tx,ty=b.x+b.vx*.48,b.y+b.vy*.48
                    if segDistSq(tx,ty,o.x,o.y,ox,oy)<(EL.Azhemoth.orbRadius+1)^2 then
                        local side=(tx-o.x)*-o.dy+(ty-o.y)*o.dx
                        side=side>=0 and 1 or -1
                        x,y=b.x-o.dy*side*6.2,b.y+o.dx*side*6.2
                        if task~="kite own fixate" then task="dodge orb" end
                        break
                    end
                end
            end
            if task~="aim crystal" and task~="dodge shot" and task~="take burn buff" then x,y=routeAround(s,b,x,y) end
            x,y=boundary(x,y)
            local dx,dy=x-b.x,y-b.y
            local dist=sqrt(dx*dx+dy*dy)
            local vx,vy=0,0
            if dist>.035 then
                local speed=min(b.speed,dist*4.5)
                vx,vy=dx/dist*speed,dy/dist*speed
            end
            local ease=min(1,dt*11)
            b.vx,b.vy=mix(b.vx,vx,ease),mix(b.vy,vy,ease)
            b.x,b.y=boundary(b.x+b.vx*dt,b.y+b.vy*dt)
            b.moving=(b.vx*b.vx+b.vy*b.vy)>.19
            local fx,fy=b.moving and b.vx or s.boss.x-b.x,b.moving and b.vy or s.boss.y-b.y
            if fx*fx+fy*fy>.01 then
                local aim=atan2(fy,fx)
                local delta=(aim-b.yaw+pi)%(2*pi)-pi
                b.yaw=b.yaw+delta*min(1,dt*9)
            end
            b.task=task
        else
            b.moving=false;b.vx,b.vy=0,0
        end
    end
end
