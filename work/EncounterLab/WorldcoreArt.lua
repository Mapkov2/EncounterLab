-- Presentation only. All motion is measured in encounter time and world units.
local _,EL=...
local A={}
EL.WorldcoreArt=A
local sin,cos,sqrt,pi,min,max=math.sin,math.cos,math.sqrt,math.pi,math.min,math.max

-- Guards, paladins, priestesses, rangers and mages. These are client display
-- requests for training stand-ins. Only the local player's slot copies gear.
local outfits={111839,89211,114228,114231,52409,88492,52469,107299,89501,106320,52474,89502}
function A.Outfit(a,i)
    local ok,res=pcall(a.SetModelByCreatureDisplayID,a,outfits[i])
    if ok and res~=false then return ok,res end
    return pcall(a.SetModelByUnit,a,"player",true,true)
end

-- Keep the horizon steady at raid zoom. Follow large displacements and
-- retain one-to-one tracking over the shoulder.
function A.Lift(z,d)
    return z-min(1.4,max(0,z)*.58*min(1,max(0,(d-8)/19)))
end
function A.PlayerPose(s,moving,z)
    if z>.10 then return 38 end
    if moving then return 5 end
    if s and not s.result then
        local shot=s.shotAt or (s.practiceShot and s.practiceShot.time) or (s.lastShot and s.lastShot.time)
        if shot and s.time>=shot and s.time-shot<.21 then return s.melee and 17 or 53 end
    end
    return 0
end
function A.RaidPose(art,index,moving)
    if moving then return 5 end
    if art and art.combat and (art.time+index*.317)%2.65<.51 then
        if index<=2 or index==5 or index==6 then return 17 end
        return 53
    end
    return 0
end
local function live(q,t)
    return q and (not q.start or t>=q.start) and (not q.ends or t<q.ends)
end
local function recent(q,t)
    return q and t>=q.time and t-q.time<1 and q
end
local function impact(s,t)
    return recent(s.descentFX,t) or recent(s.stompFX,t) or recent(s.spikeFX,t)
end
function A.Cue(id,s)
    local t=s.time
    if s.result or s.defeated or s.puzzle then return false end
    if id=="azhemoth" then
        if impact(s,t) then return true,17 end
        return s.burnStart and t>=s.burnStart or false
    elseif id=="kethrezar" then
        if live(s.slam,t) then return true,17 end
        return s.player.inside or false
    elseif id=="eccutus" then
        local w=s.weapon
        if live(w,t) then return true,w.kind=="blade" and 17 or 125 end
        return s.forge and s.forge.enabled or false
    elseif id=="vixilath" then
        if live(s.beam,t) then return true,125 end
        return (s.ampUntil or 0)>t
    elseif id=="gemellus" then
        if live(s.proliferate,t) then return true,125 end
        return s.constellation and not s.constellation.shieldDown or false
    elseif id=="oracle" then
        if live(s.beam,t) then return true,53 end
        return s.phase==2 or s.phase==4
    elseif id=="archaedas" then
        if live(s.cosmos,t) then return true,125 end
        return s.phase==3 or (s.eclipse or -1)>0
    elseif id=="xalatath" then
        if live(s.crescent,t) then return true,125 end
        return s.player.subrealm or false
    end
end

-- Each key selects one transparent silhouette in the 4 x 2 atlas, a
-- normal and a phase light rig (ambient/diffuse), and a particle tint.
local looks={
    azhemoth={1,{.61,.53,.49,.98,.79,.55},{.57,.48,.54,1,.56,.27},{1,.67,.29}},
    kethrezar={2,{.55,.55,.72,.87,.79,1},{.45,.42,.68,.78,.62,1},{.69,.55,1}},
    eccutus={3,{.60,.63,.54,1,.86,.61},{.68,.56,.45,1,.71,.37},{1,.79,.46}},
    vixilath={4,{.58,.62,.69,.97,.81,.62},{.49,.62,.76,.62,.88,1},{.49,.88,1}},
    gemellus={5,{.51,.45,.69,1,.82,.99},{.62,.45,.70,.99,.67,.97},{1,.77,1}},
    oracle={6,{.54,.59,.78,.93,.87,1},{.48,.46,.74,.72,.70,1},{.73,.72,1}},
    archaedas={7,{.47,.60,.67,.97,.82,.61},{.42,.51,.63,.52,.86,1},{.52,.92,1}},
    xalatath={8,{.49,.46,.69,.83,.76,1},{.43,.34,.63,.99,.63,.95},{.82,.54,1}},
}
local function create(view,id,scale)
    local look=looks[id]
    local art={posts={},motes={},look=look,used=0,tip={}}
    local floor=view.floorLayer or view.floorFrame
    local cell=look[1]-1
    local u,v=cell%4*.25,math.floor(cell/4)*.5
    local radius=id=="azhemoth" and 65 or scale*1.27
    for i=1,12 do
        local tex=floor:CreateTexture(nil,"BACKGROUND",nil,2)
        tex:SetSize(1,1);tex:SetPoint("BOTTOMLEFT",floor,"BOTTOMLEFT")
        tex:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\WorldcoreSpire.tga")
        tex:SetTexCoord(u+.001,u+.249,v+.002,v+.498)
        local a=(i-.5)*pi/6
        local nx,ny=cos(a),sin(a)
        local r=radius*(1+(i%2)*.10)
        if id=="azhemoth" then r=EL.Azhemoth.Boundary(a)+13+i%2*4 end
        local x,y=nx*r,ny*r
        if id=="vixilath" then
            nx,ny,r=i%2==0 and 1 or -1,0,scale*.73
            x,y=nx*r,scale*(math.floor((i-1)/2)-2.5)*.44
        end
        local h=radius*(.54+.12*(i%3))
        art.posts[i]={tex=tex,x=x,y=y,nx=nx,ny=ny,r=r,h=h}
    end
    local tint=look[4]
    for i=1,12 do
        local tex=EL.WorldcoreProjection.quad(view.overlay,"AzhemothBloom.tga","ADD")
        tex:SetVertexColor(tint[1],tint[2],tint[3],1)
        art.motes[i]=tex
    end
    return art
end

-- The perimeter is behind the playable deck. Cull the near side so a
-- camera crossing the rail never looks through an opaque foreground post.
local function skyline(view,art,alt)
    local light=art.look[alt and 3 or 2]
    local changed=light~=art.light
    if changed then
        art.light=light
        view.frame:SetLightAmbientColor(light[1],light[2],light[3])
        view.frame:SetLightDiffuseColor(light[4],light[5],light[6])
    end
    -- Light changes affect alpha only. A fixed camera can reuse the entire
    -- perimeter, including after a pause. A new calibration means a resize.
    local moved=art.cx~=view.cx or art.cy~=view.cy or art.cz~=view.cz
        or art.fx~=view.fx or art.fy~=view.fy or art.fz~=view.fz or art.calibration~=view.calibration
    art.reproject=moved
    if not (changed or moved) then return end
    art.cx,art.cy,art.cz=view.cx,view.cy,view.cz
    art.fx,art.fy,art.fz,art.calibration=view.fx,view.fy,view.fz,view.calibration
    local project=EL.WorldcoreProjection.projected
    for _,q in ipairs(art.posts) do
        if changed then q.tex:SetAlpha(alt and .91 or .76) end
        local x,y,h=q.x,q.y,q.h
        if view.cx*q.nx+view.cy*q.ny<q.r*.87 and (x-view.cx)*view.fx+(y-view.cy)*view.fy>0 then
            local dx,dy=view.rx*h*.40,view.ry*h*.40
            project(view,q.tex,x-dx,y-dy,h*.8,x-dx,y-dy,-h*.20,x+dx,y+dy,h*.8,x+dx,y+dy,-h*.20)
        else q.tex:Hide() end
    end
end
function A.Shadow(view,o,x,y,z,r)
    local G=EL.WorldcoreProjection
    if not o.shadow then o.shadow=G.quad(view.floorLayer or view.floorFrame,"WorldcoreShadow.tga") end
    local tex=o.shadow
    local lift=max(0,z)
    if o.shadowZ~=lift then
        tex:SetAlpha(.78/(1+lift*.36));o.shadowZ=lift
    end
    local l=r*.84
    G.projected(view,tex,x-r,y+l,.026,x-r,y-l,.026,x+r,y+l,.026,x+r,y-l,.026)
end
-- Put the glow on the scenery layer behind the silhouette and all warnings.
-- The anchor follows the actual fitted model, including flying phases.
function A.Backlight(view,o,art,x,y,z,height)
    local G=EL.WorldcoreProjection
    if not o.light then
        local c=art.look[4]
        o.light=G.quad(view.floorLayer or view.floorFrame,"AzhemothBloom.tga","ADD")
        o.light:SetVertexColor(c[1],c[2],c[3],1)
    end
    local cast=art.cast
    local flare=cast and .41+.075*sin(art.time*7) or .18
    G.pin(view,o.light,x,y,z+height*.62,height*(cast and 1.64 or 1.34),flare)
end
function A.Hide(scene)
    local art=scene.art
    if not art then return end
    for _,q in ipairs(art.posts) do q.tex:Hide() end
    for i=1,art.used do art.motes[i]:Hide() end
    art.used,art.light,art.cx=0,nil,nil
end

local function mote(view,art,x,y,z,size,alpha)
    local i=art.used+1
    local tex=art.motes[i]
    if not tex then return end
    art.used=i
    EL.WorldcoreProjection.pin(view,tex,x,y,z,size,alpha)
end
local function flow(view,art,scale,a,b,z1,z2,f)
    mote(view,art,(a.x+(b.x-a.x)*f)*scale,(a.y+(b.y-a.y)*f)*scale,z1+(z2-z1)*f,1.9,.85)
end
-- Extra detail follows the same endpoints as the painted mechanic. No new
-- warning circles, independent timers, or distance tests are introduced.
local function accents(v,art,id,s,k)
    local t=art.time
    if id=="azhemoth" then
        local q=impact(s,t)
        if q then
            local dt=t-q.time
            for i=1,12 do
                local a,r=i*2.4,dt*(5+i%5*2)
                mote(v,art,q.x+cos(a)*r,q.y+sin(a)*r,.3+dt*(13+i%4-13*dt),1.6,1-dt)
            end
        end
    elseif id=="kethrezar" then
        for i,q in ipairs(s.orbs) do
            local f=(t*1.6+i*.31)%1*.13
            mote(v,art,(q.x+(q.portalX-q.x)*f)*k,(q.y+(q.portalY-q.y)*f)*k,1.02-1.92*f,1.22,.74)
        end
    elseif id=="eccutus" then
        local q=s.weapon
        if q and q.kind=="staff" and q.center then
            for i,p in ipairs(q.people) do flow(v,art,k,p,q.center,1.8,.32,(t+i*.18)%1) end
        elseif s.forge and s.forge.enabled then
            for i,l in ipairs(s.forge.lanes) do
                flow(v,art,k,l.a,l.soaker or l.b,2.7,1.2,(t*1.32+i*.19)%1)
            end
        end
    elseif id=="vixilath" then
        if s.beam then
            local rear=EL.VixilathFight.bridge.rear
            for i=1,8 do
                local f=(t*1.2+i/8)%1
                mote(v,art,s.beam.x*k,(s.boss.y+(rear-s.boss.y)*f)*k,6.4-6.18*f,2.9,.84)
            end
        else
            for _,c in ipairs(s.cannons) do
                if c.mode=="primed" or c.mode=="loaded" then
                    for i=1,3 do
                        local a=t*3+i*2*pi/3
                        mote(v,art,c.x*k+cos(a),c.y*k+sin(a),2.6+.52*sin(a*2),1.3,.77)
                    end
                end
            end
        end
    elseif id=="gemellus" then
        if s.stars and s.starUntil>t and #s.stars>1 then
            for i,g in ipairs(s.stars) do flow(v,art,k,g,s.stars[i%#s.stars+1],4,4,(t*.81+i*.17)%1) end
        elseif s.proliferate and s.proliferate.goal then
            local p=s.proliferate.goal
            for i=1,5 do
                local a=t*2+i*2*pi/5
                mote(v,art,p.x*k+.85*cos(a),p.y*k+.85*sin(a),1.6+.33*sin(a*2),1.2,.7)
            end
        end
    elseif id=="oracle" and s.beam and t>=s.beam.active then
        local tip=v.BeamEnd(s.boss,EL.OracleFight.BeamAngle(s.beam,t),art.tip)
        for i=1,7 do flow(v,art,k,s.boss,tip,5.32,1.19,(t*1.66+i/7)%1) end
    elseif id=="archaedas" and s.phase==1 and s.eclipse and math.abs(s.eclipse)<1 then
        local x=s.eclipse*k
        local l=sqrt(k*k-x*x)
        for i=1,10 do
            local f=(t*.13+i*.1)%1
            mote(v,art,x,(2*f-1)*l,.20+.25*sin(f*pi),1.65,.53)
        end
    elseif id=="xalatath" and s.crescent then
        local rule=EL.XalatathFight.crescentRules
        for i=1,12 do
            local a=s.crescent.dir+(i%2==0 and 1 or -1)*(rule.halfArc+.048)
            local f=(math.floor((i-1)/2)/6-t*.43)%1
            local r=(rule.inner+(rule.outer-rule.inner)*f)*k
            mote(v,art,r*cos(a),r*sin(a),.31+.25*f,1.24,.61)
        end
    end
end
function A.Update(scene,id,s,scale,view)
    view=view or scene
    local art=scene.art or create(view,id,scale)
    scene.art=art
    local alt,cast=A.Cue(id,s)
    art.time,art.cast=s.time or 0,cast
    art.combat=not s.result and not s.defeated and not s.puzzle and art.time>0 and s.status~="ready"
    skyline(view,art,alt)
    local last=art.used
    art.used=0
    if art.combat then accents(view,art,id,s,scale) end
    for i=art.used+1,last do art.motes[i]:Hide() end
    return art
end

function A.Begin(view,id,s,camera,paused,scale)
    if not s or not s.player or view.board:GetWidth()<40 or view.board:GetHeight()<40 then
        view:Hide();return false
    end
    local p=s.player
    local cfg=view.cfg or {};view.cfg=cfg
    local bridge=id=="vixilath"
    cfg.yaw=camera.renderYaw or camera.yaw or p.yaw
    cfg.pitch=camera.pitch or (bridge and .54 or .50)
    cfg.distance=camera.distance or (bridge and 43 or (id=="eccutus" or id=="kethrezar") and 39 or 42)
    cfg.targetX,cfg.targetY=p.x*scale,p.y*scale
    cfg.targetZ=A.Lift(p.z or 0,cfg.distance)+(bridge and 1.4 or 1.2)
    if not view.active then view.frame:Show() end
    if not view:ConfigureCamera(cfg,p) then view:Hide();return false end
    if not view.active then
        view.floorLayer:Show()
        local layer=view.ground or view.drawLayer
        layer:Show();view.overlay:Show();view.active=true
    end
    view.actorTime,view.actorPaused=s.time,paused
    if view.actorState~=s or s.time<(view.actorLast or 0) then view.actorEpoch=(view.actorEpoch or 0)+1 end
    view.actorState,view.actorLast=s,s.time
    A.Update(view,id,s,scale)
    return true
end
function A.Floor(view,scale,r,g,b)
    local paint=view.deckR~=r or view.deckG~=g or view.deckB~=b
    view.deckR,view.deckG,view.deckB=r,g,b
    local patch=EL.WorldcoreProjection.groundPatch
    for _,o in ipairs(view.tiles) do
        if paint then
            o.tex:SetVertexColor(r,g,b,1)
            o.split[1]:SetVertexColor(r,g,b,1)
            o.split[2]:SetVertexColor(r,g,b,1)
        end
        patch(view,o,o.x,o.y,o.x+scale/4,o.y+scale/4,.01)
    end
end
