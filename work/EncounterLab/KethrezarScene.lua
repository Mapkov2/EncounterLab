local _,EL=...
local K={}; K.__index=K; EL.KethrezarScene=K
setmetatable(K,{__index=EL.Renderer})
local G=EL.WorldcoreProjection
local F=EL.KethrezarFight
local scale=F.scale
local sin,cos,pi,sqrt,min,max=math.sin,math.cos,math.pi,math.sqrt,math.min,math.max
local serial=0
local tint={violet={.55,.29,.97,.90},bad={.95,.27,.68,.96},orb={.45,.64,1,.95},
    good={.53,.91,1,.93},gold={1,.84,.42,.90},tank={1,.55,.31},heal={.61,1,.80},other={.74,.81,1}}
local function mark(self,i,x,y,r,color,width)
    local o=self.marks[i]
    if not o then o=G.ringPool(self.drawLayer);self.marks[i]=o end
    G.ring(self,o,x*scale,y*scale,r*scale,width or 2,color)
end
local function flat(self,i,x,y,r,art,c)
    local o=self.flats[i]
    if not o then o=G.surface(self.drawLayer,art);self.flats[i]=o end
    for _,v in ipairs({o.tex,o.split[1],o.split[2]}) do
        v:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..art)
        v:SetVertexColor(c[1],c[2],c[3],c[4])
    end
    G.groundPatch(self,o,(x-r)*scale,(y-r)*scale,(x+r)*scale,(y+r)*scale,.074)
end
local function sprite(self,i,x,y,z,r,c,art)
    local o=self.sprites[i]
    if not o then o=G.quad(self.overlay,"ArchaedasVoid.tga","ADD");self.sprites[i]=o end
    if art~=o.art then
        o:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..art);o.art=art
        o:SetBlendMode(art=="KethrezarVoidOrb.tga" and "BLEND" or "ADD")
    end
    o:SetVertexColor(c[1],c[2],c[3],1)
    G.pin(self,o,x*scale,y*scale,z,r,c[4])
end
local function beam(self,i,x,y,z,u,v,w,c,width)
    local o=self.beams[i]
    if not o then o=G.line(self.overlay);self.beams[i]=o end
    G.wave(self,o,x*scale,y*scale,z,u*scale,v*scale,w,width,c[1],c[2],c[3],c[4])
end
local function floorCurtain(self,r,x,y,c,height)
    for i=1,40 do
        local o=self.curtain[i]
        if not o then o=G.quad(self.drawLayer,"ArchaedasCurtain.tga","ADD");self.curtain[i]=o end
        local a=(i-1)*pi/20
        local u,v=x+cos(a)*r,y+sin(a)*r
        local U,V=x+cos(a+pi/20)*r,y+sin(a+pi/20)*r
        local crest=height*(.84+.16*sin(a*7))
        o:SetVertexColor(c[1],c[2],c[3],c[4])
        G.projected(self,o,u*scale,v*scale,crest,u*scale,v*scale,.05,U*scale,V*scale,crest,U*scale,V*scale,.05)
    end
end
function K.New(board)
    serial=serial+1
    local self=setmetatable({board=board,name="ELK3_"..serial.."_",ptr=G.displayStatus(),near=.1,
        diagnostics={},tiles={},trim={},marks={},flats={},sprites={},beams={},curtain={},edgeCurtain={},raid={},echoes={}},K)
    self.floorLayer=G.layer(board,1)
    self.drawLayer=G.layer(board,2)
    self.frame=G.layer(board,3,"ModelScene")
    self.overlay=G.layer(board,4)
    local f=self.frame
    f:SetCameraNearClip(.1);f:SetCameraFarClip(400);f:SetAllowOverlappedModels(true)
    f:SetLightAmbientColor(.64,.60,.83);f:SetLightDiffuseColor(.64,.63,.94)
    f:SetLightDirection(-.51,-.42,-.75);f:SetLightVisible(true)
    for row=0,7 do for col=0,7 do
        local o=G.surface(self.floorLayer,"KethrezarFloor.tga")
        o.u,o.u2,o.v,o.v2=col/8,(col+1)/8,1-(row+1)/8,1-row/8
        o.x,o.y=-scale+col*scale/4,-scale+row*scale/4
        self.tiles[#self.tiles+1]=o
    end end
    for i=1,32 do
        local o={deck=G.quad(self.floorLayer),wall=G.quad(self.floorLayer,"ArchaedasMetal.tga"),
            inlay=G.quad(self.floorLayer),shade=G.quad(self.drawLayer),edge=G.quad(self.drawLayer,"ArchaedasCurtain.tga","ADD")}
        o.deck:SetColorTexture(.058,.034,.105,1)
        o.wall:SetTexCoord(.006,.493,.006,.492);o.wall:SetVertexColor(.22,.15,.39,1)
        o.inlay:SetColorTexture(.47,.32,.49,1)
        self.trim[i]=o
    end
    self.boss=G.actor(self,"Boss",{147708,16.0})
    self.player=G.actor(self,"Player",nil,true)
    for i=1,10 do self.raid[i]=G.actor(self,"Raid"..i,nil,true) end
    for i=1,4 do self.echoes[i]=G.actor(self,"Echo"..i,{147708,7.6}) end
    self.note=self.overlay:CreateFontString(nil,"OVERLAY");EL.Theme.Font(self.note,12,true)
    return self
end
function K:Hide()
    self.frame:Hide();self.floorLayer:Hide();self.drawLayer:Hide();self.overlay:Hide()
    self.active=false
end
function K:Draw(s,camera,paused)
    if not s or self.board:GetWidth()<40 or self.board:GetHeight()<40 then self:Hide();return false end
    self.frame:Show()
    local p=s.player
    local cfg=self.cfg or {};self.cfg=cfg
    cfg.yaw=camera.renderYaw or camera.yaw or p.yaw;cfg.pitch=camera.pitch or .50;cfg.distance=camera.distance or 39
    cfg.targetX,cfg.targetY,cfg.targetZ=p.x*scale,p.y*scale,(p.z or 0)+1.2
    if not self:ConfigureCamera(cfg,{x=p.x*scale,y=p.y*scale,z=p.z or 0}) then self:Hide();return false end
    self.floorLayer:Show();self.drawLayer:Show();self.overlay:Show();self.active=true
    self.actorTime,self.actorPaused=s.time,paused
    if self.actorState~=s or s.time<(self.actorLast or 0) then self.actorEpoch=(self.actorEpoch or 0)+1 end
    self.actorState,self.actorLast=s,s.time
    local domain=s.domain
    for _,o in ipairs(self.tiles) do
        local ink=p.inside and .68 or 1
        for _,v in ipairs({o.tex,o.split[1],o.split[2]}) do v:SetVertexColor(ink,.94*ink,1,1) end
        G.groundPatch(self,o,o.x,o.y,o.x+scale/4,o.y+scale/4,.01)
    end
    for i,o in ipairs(self.trim) do
        local a,b=(i-1)*pi/16,i*pi/16
        local facing=(self.cx*cos((a+b)/2)+self.cy*sin((a+b)/2))<scale*.93
        G.band(self,o.deck,a,b,scale*.98,.02,scale*1.14,0)
        G.band(self,o.inlay,a,b,scale*.927,.055,scale*.935,.03)
        if facing then G.band(self,o.wall,a,b,scale*1.14,8.7,scale*1.14,.02) else o.wall:Hide() end
        local r=s.radius*scale
        if s.phase==2 then
            o.shade:SetColorTexture(.025,.009,.081,.88)
            G.band(self,o.shade,a,b,r,.055,scale*1.14,.055)
        else o.shade:Hide() end
        o.edge:SetVertexColor(.32,.23,.99,s.phase==2 and .65 or .37)
        G.band(self,o.edge,a,b,r,4.2,r,.04)
    end
    local m,flatn,n,g=0,0,0,0
    local function ring(x,y,r,c,width) m=m+1;mark(self,m,x,y,r,c,width) end
    local function patch(x,y,r,art,c) flatn=flatn+1;flat(self,flatn,x,y,r,art,c) end
    local function orb(x,y,z,r,c,art) n=n+1;sprite(self,n,x,y,z,r,c,art or "KethrezarVoidOrb.tga") end
    local function line(x,y,z,u,v,w,c,width) g=g+1;beam(self,g,x,y,z,u,v,w,c,width) end
    if s.phase==2 then ring(0,0,s.radius,{.26,.46,1,.52},7) end
    ring(0,0,s.radius,s.phase==2 and {.67,.86,1,.98} or {.42,.51,1,.97},s.phase==2 and 2.8 or 3)
    if domain then
        local c=domain.active and tint.violet or p.group==domain.group and tint.good or tint.gold
        ring(domain.x,domain.y,domain.r,c,domain.active and 2.5 or 4)
        patch(domain.x,domain.y,domain.r,"ArchaedasRune.tga",{.68,.22,.93,domain.active and .44 or .25})
        if domain.active then
            ring(domain.x,domain.y,domain.r,{.24,.39,1,.79},6.0)
            ring(domain.x,domain.y,domain.r,{.52,.68,1,.94},2.4)
            floorCurtain(self,domain.r,domain.x,domain.y,{.27,.23,.95,.48},3.6)
        else
            for _,o in ipairs(self.curtain) do o:Hide() end
            ring(domain.x,domain.y,domain.r*max(.06,(domain.impact-s.time)/5),c,2)
        end
    else for _,o in ipairs(self.curtain) do o:Hide() end end
    for _,o in ipairs(s.pools) do
        patch(o.x,o.y,o.r,"ArchaedasVoid.tga",{.39,.10,.70,.97})
        ring(o.x,o.y,o.full or o.r,{.59,.23,.90,.54},1.6)
    end
    if p.stacks>0 and p.dropAt then
        local footprint=F.PoolRadius(p.stacks)
        local remaining=max(0,min(1,(p.dropAt-s.time)/5))
        ring(p.x,p.y,footprint,tint.violet,3)
        ring(p.x,p.y,footprint*max(.04,remaining),tint.bad,1.8)
    end
    for _,portal in ipairs(domain and domain.portals or {}) do
        orb(portal.x,portal.y,1.85,4.5+sin(s.time*4+portal.x)*.20,{.82,.81,1,.88},"KethrezarRift.tga")
    end
    for _,o in ipairs(s.orbs) do
        local c=o.own and tint.good or tint.violet
        if not o.domainPortal then
            orb(o.portalX,o.portalY,1.85,4.5+sin(s.time*4+o.portalX)*.20,{.82,.81,1,.88},"KethrezarRift.tga")
        end
        orb(o.x,o.y,1.05,3.25,o.own and {.83,.95,1,1} or {.76,.79,1,1})
        ring(o.x,o.y,.050,c,2.4)
        line(o.x,o.y,1.02,o.x+(o.portalX-o.x)*.13,o.y+(o.portalY-o.y)*.13,.77,{.51,.35,1,.38},1.6)
    end
    local q=s.slam or s.impact
    self.note:Hide()
    if q and (s.slam or s.time<(q.ends or 0)) then
        local c=s.slam and tint.bad or tint.good
        ring(q.x,q.y,q.r,c,4)
        patch(q.x,q.y,q.r,"ArchaedasRune.tga",{.15,.42,1,.78})
        ring(q.x,q.y,q.r,{.65,.91,1,.98},2)
        local r=q.final and s.radius or domain and domain.r or .47
        local mid=q.final and 0 or domain and domain.y or -.15
        -- The bright split uses the same boundary as the hit test.
        local x0=F.SlamSplit(q)
        local dy=sqrt(max(0,r*r-x0*x0))
        line(x0,mid-dy,.10,x0,mid+dy,.10,{1,.46,.70,.94},3)
        if s.slam then
            local progress=min(1,(s.time-q.start)/(q.ends-q.start))
            for i=1,16 do
                local x=x0+(r-math.abs(x0))*i/17*q.side
                local dy=sqrt(max(0,r*r-x*x))
                line(x,mid-dy,.11,x,mid+dy,.11,{c[1],c[2],c[3],.24+.20*progress},5)
            end
        else
            local age=s.time-q.start
            local f=min(1,age/.65)
            ring(q.x,q.y,q.r*(1+f),{.28,.72,1,1-f},5)
            if age<.44 then
                line(q.x,q.y,.1,q.x,q.y,8*(1-age/.44),{.36,.74,1,.96},10)
                orb(q.x,q.y,1.3,6+f*5,{.66,.92,1,1-f},"KethrezarRift.tga")
            end
            -- Sequential bursts behind the impact show the hit travelling
            -- down the marked side. The dodge is judged at the cast impact.
            for i=1,7 do
                local x=x0+(r-math.abs(x0))*(.23+.085*(i%4))*q.side
                local y=q.y-(i-1)*r*.23
                local elapsed=age-(i-1)*.075
                if elapsed>=0 and elapsed<.38 and x*x+(y-mid)^2<r*r then
                    local a=1-elapsed/.38
                    patch(x,y,.072,"ArchaedasVoid.tga",{.66,.19,1,.65*a})
                    orb(x,y,1.8+a,3.8,{.87,.55,1,.90*a},"KethrezarRift.tga")
                end
            end
        end
        G.label(self,self.note,q.x*scale,q.y*scale,.8,s.slam and ("TANK %d"):format(q.tank) or "SLAM",1,.53,.74)
    end
    if s.echoWave then
        for i,e in ipairs(s.echoWave.echoes) do
            local w=s.echoWave
            local c=e.own and tint.bad or tint.violet
            local n=e.aim or e.target
            if (not w.fired or not e.dead or s.time-w.fire<.18) then
                local u,v=F.EchoEnd(s,e,n)
                line(e.x,e.y,3.7,u,v,3.7,{c[1],c[2],c[3],w.fired and .94 or .48},w.fired and 11 or 2.5)
                -- Dark violet aim lines in the reference; brighten only the firing core.
                line(e.x,e.y,3.75,u,v,3.75,w.fired and {.88,.75,1,.94} or e.own and {1,.16,.28,.96} or {.40,.24,1,.83},w.fired and 3.8 or 1.45)
                line(e.x,e.y,.16,u,v,.16,c,w.fired and 5 or 2)
            end
            if not e.dead then
                G.figure(self,self.echoes[i],e.x*scale,e.y*scale,0,-pi/2,false,c,e.own and "YOUR ECHO" or ("ECHO %d"):format(i),i)
                ring(e.x,e.y,.066,c,2)
                if e.own and not w.fired then
                    local x,y=F.EchoAim(w,i)
                    ring(x,y,.045,tint.good,2.4)
                    patch(x,y,.059,"ArchaedasRune.tga",{.30,.72,1,.85})
                end
            else G.hideActor(self.echoes[i]) end
        end
    else for _,o in ipairs(self.echoes) do G.hideActor(o) end end
    local b=s.boss
    if b.hidden then G.hideActor(self.boss)
    else
        G.figure(self,self.boss,b.x*scale,b.y*scale,0,-pi/2,b.moving,tint.violet,nil,"boss")
        ring(b.x,b.y,.118,tint.bad,2.3)
    end
    if s.shift then
        local age=s.time-s.phaseAt
        local x,y=age<.95 and 0 or b.x,age<.95 and 0 or b.y
        ring(x,y,.10+.19*min(1,age/.95),tint.violet,4)
        patch(x,y,.19,"ArchaedasVoid.tga",{.52,.23,1,.72})
        orb(x,y,2.3,7.6,{.63,.43,1,1},"KethrezarRift.tga")
    end
    if EL.WorldcoreCoop and EL.WorldcoreCoop.DrawRaid then EL.WorldcoreCoop.DrawRaid(self,s,scale,#s.raid) end
    for i,v in ipairs(s.raid) do
  v=EL.WorldcoreCoop and EL.WorldcoreCoop.Actor(s,v,i) or v
        local np=self.raid[i]
        local c=v.inside==p.inside and (tint[v.role] or tint.other) or {.50,.42,.65}
        local team=domain and v.group and EL.KethrezarFight.TeamLetter(v.group)
        if team and not domain.active then c=v.group==domain.group and tint.good or tint.gold end
        local label=v.coop and v.label or i<=2 and ("TANK %d"):format(i) or nil
        if team and (not domain.active or i<=2) then label=label and label.." / "..team or team end
        if s.phase==2 and i<=2 and (v.tankUntil or 0)>s.time then label=label.." / "..v.tankStacks end
        if v.dropAt and v.stacks>0 and v.dropAt-s.time<2.7 then
            ring(v.x,v.y,F.PoolRadius(v.stacks),{.57,.32,.94,.68},1.6)
        end
        G.figure(self,np,v.x*scale,v.y*scale,0,v.yaw,v.moving,c,label,i)
    end
    local you=domain and "YOU / "..EL.KethrezarFight.TeamLetter(p.group) or "YOU"
    G.figure(self,self.player,p.x*scale,p.y*scale,p.z or 0,p.displayYaw or p.yaw,p.moving,tint.gold,you,"player")
    ring(p.x,p.y,.052,p.tempered>s.time and tint.good or tint.gold,2.3)
    if not s.melee and s.shotAt and s.time-s.shotAt<.20 then
        line(p.x,p.y,1.6,b.x,b.y,6,tint.good,3)
    end
    for i=m+1,#self.marks do G.hideRing(self.marks[i]) end
    for i=flatn+1,#self.flats do G.hideSurface(self.flats[i]) end
    for i=n+1,#self.sprites do self.sprites[i]:Hide() end
    for i=g+1,#self.beams do self.beams[i]:Hide() end
    return true
end
