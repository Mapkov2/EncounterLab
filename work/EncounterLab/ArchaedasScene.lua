local _,EL=...
local S={};S.__index=S;EL.ArchaedasScene=S
local min,max,sqrt,sin,cos,pi=math.min,math.max,math.sqrt,math.sin,math.cos,math.pi
local SIZE=28
S.scale=SIZE
local media="Interface\\AddOns\\EncounterLab\\Media\\"
local dims={boss={146141,14},warder={148453,7.8},apparatus={147393,4.4},guardian={148464,5.5},custodian={149699,5.8}}
local serial=0
local function limit(x,l,h) return min(h,max(l,x)) end
local function layer(parent,offset,kind)
    local f=CreateFrame(kind or "Frame",nil,parent)
    f:SetAllPoints(parent);f:EnableMouse(false);f:SetFrameLevel(parent:GetFrameLevel()+offset)
    if f.SetClipsChildren and not kind then f:SetClipsChildren(true) end
    return f
end
local function quad(f,art,mode)
    local t=f:CreateTexture(nil,"ARTWORK")
    t:SetSize(1,1);t:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT")
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false);t:SetTexelSnappingBias(0) end
    if mode then t:SetBlendMode(mode) end
    if art then t:SetTexture(media..art) end
    t:Hide()
    return t
end
local function line(f)
    local l=f:CreateLine(nil,"ARTWORK")
    l:SetThickness(2)
    if l.SetSnapToPixelGrid then l:SetSnapToPixelGrid(false);l:SetTexelSnappingBias(0) end
    l:Hide()
    return l
end
local function projected(self,t,x,y,z,u,v,w,X,Y,Z,U,V,W)
    local a,b=self:Project(x,y,z)
    local c,d=self:Project(u,v,w)
    local e,f=self:Project(X,Y,Z)
    local g,h=self:Project(U,V,W)
    if not(a and c and e and g) then t:Hide();return false end
    t:SetVertexOffset(1,a,b-1);t:SetVertexOffset(2,c,d)
    t:SetVertexOffset(3,e-1,f-1);t:SetVertexOffset(4,g-1,h);t:Show()
    return true
end
local function floor(self,t,x,y,u,v,z)
    z=z or 0
    return projected(self,t,x,v,z,x,y,z,u,v,z,u,y,z)
end
-- The over-the-shoulder camera can pass through platform quads. Clip in
-- world space, carrying UVs to the new vertices instead of dropping a tile.
local function vertex(p,x,y,u,v,d)
    p[1],p[2],p[3],p[4],p[5]=x,y,u,v,d
end
local function groundPatch(self,o,x,y,u,v,z)
    local ax,ay,bx,by=o.u or 0,o.v or 0,o.u2 or 1,o.v2 or 1
    local dz=(z-self.cz)*self.fz
    local left,right=(x-self.cx)*self.fx,(u-self.cx)*self.fx
    local top,bottom=(v-self.cy)*self.fy+dz,(y-self.cy)*self.fy+dz
    local da,db,dc,dd=left+top,left+bottom,right+top,right+bottom
    local near=1.5
    if da>=near and db>=near and dc>=near and dd>=near then
        if o.clipped then o.split[1]:Hide();o.split[2]:Hide();o.clipped=nil end
        if o.ua~=ax or o.va~=ay or o.ub~=bx or o.vb~=by then
            o.tex:SetTexCoord(ax,bx,ay,by)
            o.ua,o.va,o.ub,o.vb=ax,ay,bx,by
        end
        floor(self,o.tex,x,y,u,v,z)
        return
    end
    if da<near and db<near and dc<near and dd<near then
        o.tex:Hide()
        if o.clipped then o.split[1]:Hide();o.split[2]:Hide();o.clipped=nil end
        return
    end
    -- A quad clipped by one plane has at most five vertices. The next
    -- patch reuses both scratch buffers after these triangles are painted.
    o.ua,o.clipped=nil,true
    if not self.clipInput then self.clipInput={{},{},{},{}};self.clipOutput={{},{},{},{},{}} end
    local vin,poly=self.clipInput,self.clipOutput
    vertex(vin[1],x,v,ax,ay,da);vertex(vin[2],x,y,ax,by,db)
    vertex(vin[3],u,y,bx,by,dd);vertex(vin[4],u,v,bx,ay,dc)
    local a,n=vin[4],0
    for i=1,4 do
        local b=vin[i]
        if (a[5]>=near)~=(b[5]>=near) then
            local q=(near-a[5])/(b[5]-a[5])
            n=n+1
            vertex(poly[n],a[1]+(b[1]-a[1])*q,a[2]+(b[2]-a[2])*q,a[3]+(b[3]-a[3])*q,a[4]+(b[4]-a[4])*q)
        end
        if b[5]>=near then n=n+1;vertex(poly[n],b[1],b[2],b[3],b[4]) end
        a=b
    end
    for i=1,3 do
        local f=i==1 and o.tex or o.split[i-1]
        if i+2<=n then
            local a,b,c=poly[1],poly[i+1],poly[i+2]
            f:SetTexCoord(a[3],a[4],b[3],b[4],c[3],c[4],c[3],c[4])
            projected(self,f,a[1],a[2],z,b[1],b[2],z,c[1],c[2],z,c[1],c[2],z)
        else f:Hide() end
    end
end
local function surface(f,art)
    return {tex=quad(f,art),split={quad(f,art),quad(f,art)}}
end
local function hideSurface(o)
    o.tex:Hide();for _,t in ipairs(o.split) do t:Hide() end
end
local function pin(self,t,x,y,z,r,alpha)
    local u,v,d=self:Project(x,y,z)
    if not u or u< -80 or u>self.width+80 or v< -80 or v>self.height+80 then t:Hide();return end
    r=limit(math.abs(self.ky)*r/d,2,200)
    t:ClearAllPoints();t:SetPoint("CENTER",t:GetParent(),"BOTTOMLEFT",u,v);t:SetSize(r,r)
    t:SetAlpha(alpha or 1);t:Show()
end
local function label(self,f,x,y,z,text,r,g,b)
    local u,v=self:Project(x,y,z)
    if not u or u<16 or u>self.width-16 or v<4 or v>self.height-4 then f:Hide();return end
    f:ClearAllPoints();f:SetPoint("CENTER",f:GetParent(),"BOTTOMLEFT",u,v)
    f:SetText(text);f:SetTextColor(r,g,b,1);f:Show()
end
local function wave(self,l,x,y,z,u,v,w,width,r,g,b,a)
    l:SetThickness(width);l:SetColorTexture(r,g,b,a)
    self:DrawWorldLine(l,x,y,z,u,v,w)
end
local function linePool(f,n)
    local p={}
    for i=1,n do p[i]=line(f) end
    return p
end
local function hideLines(p)
    for _,l in ipairs(p) do l:Hide() end
end
local function ringPool(f)
    local p={sides=32,lines={}}
    for j=1,32 do p.lines[j]=line(f) end
    return p
end
local function hideRing(ring)
    if ring.active then
        for _,l in ipairs(ring.lines) do l:Hide() end
        ring.active=false
    end
end
local function ring(self,r,x,y,radius,thick,c)
    for _,l in ipairs(r.lines) do l:SetColorTexture(c[1],c[2],c[3],1);l:SetThickness(thick) end
    self:DrawRing(r,x,y,radius,c[4])
end
local function blockPool(f,count)
    local p={}
    for i=1,count do p[i]={}
        for j=1,5 do p[i][j]=quad(f) end
    end
    return p
end
local function hideBlocks(pool)
    for _,block in ipairs(pool) do for _,face in ipairs(block) do face:Hide() end end
end
-- Polygonal hololith fallback: never rely on a downloadable display for the boss.
local function block(self,p,x,y,z,w,d,h,shade)
    local w,d=w*.5,d*.5
    local x1,x2,y1,y2=x-w,x+w,y-d,y+d
    local top=z+h
    local function face(t,q,...)
        t:SetColorTexture(shade[1]*q,shade[2]*q,shade[3]*q,.94)
        projected(self,t,...)
    end
    face(p[1],.48,x1,y2,top,x1,y2,z,x2,y2,top,x2,y2,z)
    face(p[2],.54,x1,y2,top,x1,y2,z,x1,y1,top,x1,y1,z)
    face(p[3],.65,x2,y1,top,x2,y1,z,x2,y2,top,x2,y2,z)
    face(p[4],.77,x1,y1,top,x1,y1,z,x2,y1,top,x2,y1,z)
    face(p[5],1,x1,y2,top,x1,y1,top,x2,y2,top,x2,y1,top)
end
local function bossShape(self,x,y,verdict)
    local p=self.hololith
    local bronze={.55,.47,.33}
    local cyan=verdict and {.63,.32,.88} or {.33,.68,.85}
    local deep=verdict and {.35,.12,.57} or {.27,.46,.56}
    block(self,p[1],x-1.6,y-.05,0,1.8,2.1,5.5,bronze)
    block(self,p[2],x+1.6,y-.05,0,1.8,2.1,5.5,bronze)
    block(self,p[3],x,y+.05,4.7,5.7,2.8,6.2,deep)
    block(self,p[4],x-3.35,y-.08,6.0,1.9,2.4,4.8,cyan)
    block(self,p[5],x+3.35,y-.08,6.0,1.9,2.4,4.8,cyan)
    block(self,p[6],x,y,10.4,2.5,2.2,2.6,cyan)
    block(self,p[7],x,y-1.35,7,2.4,.37,1.7,cyan)
end
-- Low bronze platform steps and repeated wall bays are real projected
-- geometry. They do not modify the fight's ground plane or collision.
local sectors=20
local style={
    base={.167,.215,.218},riser={.40,.33,.23},rim={.78,.57,.32},
    frame={.244,.312,.315},pillar={.286,.299,.267},panel={.176,.287,.292},
    top={.61,.49,.32},teal={.25,.42,.41},lamp={.67,.88,.76}
}
local slotUV={petrol={0,0},rib={.5,0},brass={0,.5},tread={.5,.5}}
local function metal(parent,kind)
    local f=quad(parent,"ArchaedasMetal.tga")
    local u,v=unpack(slotUV[kind])
    -- Leave a two-pixel atlas gutter, including at the quarter boundaries.
    f:SetTexCoord(u+.004,u+.496,v+.004,v+.496)
    return f
end
local function polar(a,r)
    return cos(a)*r,sin(a)*r
end
local function lit(t,c,strength,shade,a)
    local f=strength*(shade or 1)
    t:SetVertexColor(min(1,c[1]*f),min(1,c[2]*f),min(1,c[3]*f),a or 1)
end
local function band(self,t,lo,hi,r0,h0,r1,h1)
    local x,y=polar(lo,r0);local u,v=polar(lo,r1)
    local X,Y=polar(hi,r0);local U,V=polar(hi,r1)
    projected(self,t,x,y,h0,u,v,h1,X,Y,h0,U,V,h1)
end
local function room(self,edge,t)
    for i,b in ipairs(self.architecture) do
        local a=b.a
        local nx,ny=b.nx,b.ny
        -- Hide the back of near scenery when the chase camera moves outside
        -- the ring, the same solution used by cutaway room cameras.
        local outside=self.cx*nx+self.cy*ny
        local beam=nx*self.fx+ny*self.fy
        local visible=outside<41 and beam>-.67
        local dark=edge> -SIZE and 1-.82*limit((edge-b.x)/4.0,0,1) or 1
        local reflection=(i%5==1 or i%5==2) and .12 or 0
        local l=(1.03+.16*sin(a+1.6)+reflection)*dark
        local lo,hi=a-b.h,a+b.h
        -- The low apron must remain behind the player after the near wall
        -- is cut away, otherwise the foreground drops into a black void.
        lit(b.deck,style.base,l);band(self,b.deck,lo,hi,26.8,-.08,46,-.81)
        if visible then
            lit(b.step,style.riser,l,.82);band(self,b.step,lo,hi,38.2,-.55,38.2,.72)
            lit(b.railFace,style.riser,l,.89);band(self,b.railFace,lo,hi,38.2,.71,38.94,1.11)
            lit(b.trim,style.rim,l);band(self,b.trim,lo,hi,38.94,1.11,40.18,1.25)
            lit(b.trimBack,style.rim,l,.58);band(self,b.trimBack,lo,hi,40.18,1.25,40.47,1.45)
            lit(b.skirting,style.frame,l);band(self,b.skirting,lo,hi,40.42,1.42,41.87,3.82)
            lit(b.wall,style.frame,l,.82);band(self,b.wall,lo,hi,41.87,3.7,43.53,20.77)
            lit(b.cap,style.top,l,.90);band(self,b.cap,lo,hi,42.86,19.52,43.39,22.0)
            local gap=b.h*(b.door and .78 or .66)
            lit(b.jamb,style.teal,l,.78);band(self,b.jamb,a-gap-.018,a+gap+.016,41.65,4.05,43.02,18.73)
            lit(b.panel,style.panel,l,b.door and .54 or 1);band(self,b.panel,a-gap,a+gap,41.29,4.43,42.78,18.1)
            lit(b.sill,style.top,l,.73);band(self,b.sill,a-gap-.02,a+gap+.02,40.94,3.72,41.49,4.63)
            lit(b.lintel,style.top,l,.83);band(self,b.lintel,a-gap,a+gap,42.31,17.99,42.63,19.2)
            lit(b.shoulder,style.frame,l,.91);band(self,b.shoulder,lo,lo+b.h*.53,40.40,2.77,42.34,21.36)
            lit(b.post,style.pillar,l);band(self,b.post,lo+.005,lo+b.h*.35,40.06,1.56,41.74,21.42)
            lit(b.postEdge,style.rim,l,.78);band(self,b.postEdge,lo+b.h*.27,lo+b.h*.34,40.0,1.51,41.66,20.80)
            local ex,ey=polar(a-gap*.72,41.48)
            local ux,uy=polar(a-gap*.49,41.82)
            local vx,vy=polar(a-gap*.47,42.23)
            local X,Y=polar(a+gap*.65,42.54)
            wave(self,b.inlayA,ex,ey,5.1,ux,uy,7.85,1.4,.33,.31,.22,.52*dark)
            wave(self,b.inlayB,ux,uy,7.85,vx,vy,12.6,1.4,.33,.31,.22,.52*dark)
            wave(self,b.inlayC,vx,vy,12.6,X,Y,15.95,1.4,.33,.31,.22,.52*dark)
            local p1,q1=polar(lo+b.h*.33,40.49)
            local p2,q2=polar(lo+b.h*.33,41.32)
            local p3,q3=polar(lo+b.h*.33,42.04)
            wave(self,b.lamp,p1,q1,1.48,p2,q2,11.8,2.7,.32,.74,.72,.69*dark)
            wave(self,b.crown,p2,q2,12.0,p3,q3,19.9,1.8,.47,.86,.75,(.54+.07*sin(t*.71+i)) *dark)
        else
            for _,f in ipairs(b.faces) do f:Hide() end
            b.lamp:Hide();b.crown:Hide();b.inlayA:Hide();b.inlayB:Hide();b.inlayC:Hide()
        end
    end
    -- A low permanent hub responds to the Eclipse, with no collision or
    -- fake active objective before the actual Mainframe appears.
    for i,h in ipairs(self.hub) do
        local u,v=h.a,h.a+h.w
        local dark=edge> -SIZE and 1-.67*limit((edge-cos(u+h.w/2)*7.0)/3.4,0,1) or 1
        lit(h.outer,style.riser,dark,.93);band(self,h.outer,u,v,7.17,.23,7.72,.03)
        lit(h.deck,style.rim,dark,1.06);band(self,h.deck,u,v,6.28,.49,7.20,.23)
        lit(h.inner,style.rim,dark,.77);band(self,h.inner,u,v,5.94,.44,6.28,.49)
        lit(h.step,style.riser,dark,.81);band(self,h.step,u,v,5.58,.025,5.94,.44)
        lit(h.top,style.teal,dark,.83);band(self,h.top,u,v,2.03,.033,5.65,.026)

    end
end
local function displayStatus()
    if not GetBuildInfo then return false end
    local _,_,_,build=GetBuildInfo()
    return type(build)=="number" and build>=120200
end
local function actor(self,id,kind,readyUnit)
    local cfg=type(kind)=="table" and kind or dims[kind]
    local o={height=cfg and cfg[2] or 2.8,icon=quad(self.overlay,"AzhemothBloom.tga","ADD"),
        plate=self.overlay:CreateFontString(nil,"OVERLAY")}
    EL.Theme.Font(o.plate,11,true);o.plate:Hide()
    if not self.frame.CreateActor or not (readyUnit or self.ptr and cfg) then return o end
    local ok,a=pcall(self.frame.CreateActor,self.frame,self.name..id,"ModelSceneActorTemplate")
    if not ok or not a then return o end
    o.a=a
    a:Hide();o.visible=false;a:SetUseCenterForOrigin(true,true,false)
    local request,res
    o.raidIndex=readyUnit and tonumber(id:match("^Raid(%d+)$") or "")
    if o.raidIndex then request,res=EL.WorldcoreArt.Outfit(a,o.raidIndex)
    elseif readyUnit then request,res=pcall(a.SetModelByUnit,a,"player",true,true)
    elseif cfg.fileID then request,res=pcall(a.SetModelByFileID,a,cfg.fileID)
    else request,res=pcall(a.SetModelByCreatureDisplayID,a,cfg[1]) end
    o.requested=request and res~=false
    return o
end
local function showNative(o,visible)
    if o.a and visible~=o.visible then
        if visible then o.a:Show() else o.a:Hide() end
        o.visible=visible
    end
end
local function hideActor(o)
    showNative(o,false)
    if o.shadow then o.shadow:Hide() end
    if o.light then o.light:Hide() end
    o.track=nil;o.anim=nil;o.animRate=nil
    o.icon:Hide();o.plate:Hide()
    if o.energy then o.energy:Hide() end
end
local function trackActor(self,o,x,y,yaw,owner)
    local t=self.actorTime
    local reset=o.track~=owner or o.epoch~=self.actorEpoch or not o.time or t<o.time
    if reset then
        o.track,o.epoch=owner,self.actorEpoch
        o.x,o.y,o.yaw,o.time=x,y,yaw,t
        o.motion,o.fastFor,o.stillFor=false,0,0
        o.anim,o.animRate=nil,nil
        return yaw,false
    end
    local dt=t-o.time
    if dt<=1e-8 then return o.yaw,o.motion end
    local dx,dy=x-o.x,y-o.y
    local speed=sqrt(dx*dx+dy*dy)/dt
    local delta=(yaw-o.yaw+pi)%(2*pi)-pi
    -- Ignore micro-corrections in world positions and smooth genuine turns.
    -- Do not use a scripted nonzero facing delta as evidence of locomotion.
    if speed>=.85 then
        o.fastFor,o.stillFor=o.fastFor+dt,0
        if o.fastFor>=.04 or speed>=2 then o.motion=true end
    elseif speed<.47 then
        o.stillFor,o.fastFor=o.stillFor+dt,0
        if o.stillFor>=.085 then o.motion=false end
    else o.fastFor,o.stillFor=0,0 end
    o.x,o.y,o.yaw,o.time=x,y,o.yaw+limit(delta,-4.8*dt,4.8*dt),t
    return o.yaw,o.motion
end
local function isAddVisible(a)
    return a.status=="component" or ((a.hp or 0)>0 and a.status~="deposited" and a.status~="throwing")
end
local function claimActor(self,pool,key)
    for _,o in ipairs(pool) do
        if o.key==key then o.seen=self.drawSerial;return o end
    end
    for _,o in ipairs(pool) do
        if o.seen~=self.drawSerial and not self.actorKeys[o.key] then
            if o.key~=nil then hideActor(o) end
            o.key,o.seen=key,self.drawSerial
            return o
        end
    end
end
local function figure(self,o,x,y,z,yaw,moving,tint,name,owner)
    local boss=o==self.boss or owner=="boss"
    if boss and self.art then EL.WorldcoreArt.Backlight(self,o,self.art,x,y,z,o.height) end
    if boss or o==self.player or o.raidIndex then
        EL.WorldcoreArt.Shadow(self,o,x,y,z,boss and o.height*.38 or 1.65)
    end
    local a=o.a
    if o.requested and not o.scale and (GetTime and GetTime() or 0)>=(o.check or 0) then
        o.check=(GetTime and GetTime() or 0)+.35
        if a:IsLoaded() then
            local _,_,base,_,_,top=EL.SceneAssets.ReadBounds(a)
            if base and top and top>base then o.scale=o.height/(top-base);o.base=-base;a:SetScale(o.scale) end
        end
    end
    if o.scale then
        local rate
        if o~=self.player then
            yaw,moving=trackActor(self,o,x,y,yaw,owner or o)
            rate=moving and .82 or 1
        else rate=1 end
        a:SetPosition(x/o.scale,y/o.scale,z/o.scale+o.base);a:SetYaw(yaw)
        local anim
        if o==self.player then anim=EL.WorldcoreArt.PlayerPose(self.actorState or self.lastActorState,moving,z)
        elseif o.raidIndex then anim=EL.WorldcoreArt.RaidPose(self.art,o.raidIndex,moving)
        elseif z>.10 then anim=0
        elseif moving then anim=5
        else anim=boss and self.art and self.art.cast or 0 end
        if self.actorPaused then rate=0 end
        if o.anim~=anim or o.animRate~=rate then
            a:SetAnimation(anim,0,rate);o.anim,o.animRate=anim,rate
        end
        showNative(o,true);o.icon:Hide()
    else
        showNative(o,false)
        o.icon:SetVertexColor(tint[1],tint[2],tint[3],1)
        pin(self,o.icon,x,y,z+o.height*.48,o.height*(o==self.boss and 2.0 or 1.72),o==self.boss and .60 or .92)
    end
    if name then label(self,o.plate,x,y,z+o.height+.5,name,tint[1],tint[2],tint[3]) else o.plate:Hide() end
end
function S.New(board)
    serial=serial+1
    local self=setmetatable({name="ELA3_"..serial.."_",ptr=displayStatus(),board=board,
        near=.1,diagnostics={},tiles={},darkStrips={},veils={},wisps={},ripples={},circles={},lanes={},stars={},masses={},units={},raid={}},S)
    self.floorLayer=layer(board,1)
    self.frame=layer(board,2,"ModelScene")
    self.overlay=layer(board,3)
    local frame=self.frame
    frame:SetCameraNearClip(.1);frame:SetCameraFarClip(400)
    frame:SetLightAmbientColor(.54,.65,.76);frame:SetLightDiffuseColor(.73,.65,.49)
    frame:SetLightDirection(-.51,-.42,-.75);frame:SetLightVisible(true);frame:SetAllowOverlappedModels(true)
    self.architecture={}
    for i=1,sectors do
        local a=(i-.5)*2*pi/sectors
        local nx,ny=cos(a),sin(a)
        local b={a=a,h=pi/sectors+.001,nx=nx,ny=ny,x=40*nx,faces={},door=i==5 or i==15}
        b.deck=metal(self.floorLayer,"tread")
        self.architecture[i]=b
    end
    for y=0,7 do for x=0,7 do
        local t=surface(self.floorLayer,"ArchaedasFloor.tga")
        t.u,t.u2,t.v,t.v2=x/8,(x+1)/8,1-(y+1)/8,1-y/8
        t.x,t.y=-SIZE+x*SIZE/4,-SIZE+y*SIZE/4
        t.yIndex=y+1
        self.tiles[#self.tiles+1]=t
    end
        self.darkStrips[y+1]=surface(self.floorLayer,"ArchaedasFloor.tga")
    end
    local roomFaces={{"step","rib"},{"railFace","brass"},{"trim","brass"},{"trimBack","brass"},
        {"skirting","tread"},{"wall","rib"},{"cap","brass"},{"jamb","rib"},{"panel","petrol"},
        {"sill","brass"},{"lintel","brass"},{"shoulder","rib"},{"post","rib"},{"postEdge","brass"}}
    for _,b in ipairs(self.architecture) do
        for _,v in ipairs(roomFaces) do
            local id,kind=v[1],v[2]
            b[id]=metal(self.floorLayer,kind);b.faces[#b.faces+1]=b[id]
        end
        b.lamp=line(self.floorLayer);b.crown=line(self.floorLayer)
        b.inlayA=line(self.floorLayer);b.inlayB=line(self.floorLayer);b.inlayC=line(self.floorLayer)
    end
    self.hub={}
    for i=1,16 do
        local floor=self.floorLayer
        self.hub[i]={a=(i-1)*pi/8,w=pi/8,outer=metal(floor,"brass"),deck=metal(floor,"brass"),
            inner=metal(floor,"brass"),step=metal(floor,"rib"),top=metal(floor,"tread")}
    end
    self.border=ringPool(self.floorLayer)
    self.eclipseShade={}
    for i=1,16 do
        local u,v=(i-1)/16,i/16
        self.eclipseShade[i]=quad(self.overlay,"ArchaedasCurtain.tga")
        self.eclipseShade[i]:SetTexCoord(u,v,0,1)
        self.veils[i]=quad(self.overlay,"ArchaedasCurtain.tga","ADD")
        self.veils[i]:SetTexCoord(u,v,0,1)
    end
    for i=1,27 do self.wisps[i]=line(self.overlay) end
    for i=1,3 do self.ripples[i]=line(self.overlay) end
    for i=1,30 do
        local disc=surface(self.overlay,"ArchaedasRune.tga")
        disc.u,disc.v,disc.u2,disc.v2=0,1,1,0
        self.circles[i]={halo=quad(self.overlay,"AzhemothMark.tga","ADD"),disc=disc,line=ringPool(self.overlay)}
    end
    for i=1,32 do
        local outline=surface(self.overlay,"ArchaedasCharge.tga")
        local wake=surface(self.overlay,"ArchaedasCharge.tga")
        outline.u,outline.u2=.003,.496
        wake.u,wake.u2=.504,.997
        wake.tex:SetBlendMode("ADD")
        for _,q in ipairs(wake.split) do q:SetBlendMode("ADD") end
        self.lanes[i]={ribbon=quad(self.overlay),outer=line(self.overlay),center=line(self.overlay),
            left=line(self.overlay),right=line(self.overlay),sparks={line(self.overlay),line(self.overlay),line(self.overlay)},
            chargeFloor=outline,chargeWake=wake}
    end
    self.purgingRays={}
    for i=1,12 do self.purgingRays[i]={halo=line(self.overlay),core=line(self.overlay)} end
    self.impacts={}
    for i=1,16 do
        self.impacts[i]={burst=quad(self.overlay,"AzhemothBurst.tga","ADD"),ring=ringPool(self.overlay),
            column=line(self.overlay),columnHalo=line(self.overlay),branches=linePool(self.overlay,3),
            shadow=quad(self.overlay,"ArchaedasRune.tga"),mist=quad(self.overlay,"AzhemothBloom.tga","ADD")}
    end
    self.hololith=blockPool(self.overlay,7)
    self.bossAura=quad(self.overlay,"AzhemothBloom.tga","ADD")
    self.boss=actor(self,"Boss","boss")
    self.player=actor(self,"Player",nil,true)
    self.ownMark=self.overlay:CreateFontString(nil,"OVERLAY")
    EL.Theme.Font(self.ownMark,13,true);self.ownMark:Hide()
    self.puzzleNodes,self.puzzleBeams={},{}
    for i=1,10 do self.puzzleNodes[i]=actor(self,"Puzzle"..i,nil,true) end
    for i=1,16 do
        self.puzzleBeams[i]={aura=line(self.overlay),core=line(self.overlay),energy=line(self.overlay),branches=linePool(self.overlay,4)}
    end
    for i=1,11 do self.raid[i]=actor(self,"Raid"..i,nil,true) end
    for kind in pairs(dims) do if kind~="boss" then
        self.units[kind]={}
        for i=1,kind=="custodian" and 12 or kind=="guardian" and 12 or kind=="warder" and 3 or 6 do
            local model=actor(self,kind..i,kind)
            if kind=="apparatus" or kind=="custodian" then model.energy=quad(self.overlay,"AzhemothBloom.tga","ADD") end
            if kind=="custodian" then
                model.footprint=quad(self.overlay,"ArchaedasRune.tga")
                model.facets=linePool(self.overlay,6)
            end
            if kind=="warder" then
                model.resBG=quad(self.overlay);model.resFill=quad(self.overlay)
                model.plating=line(self.overlay)
                model.shell=quad(self.overlay,"ArchaedasRune.tga","ADD")
                model.resPulse=quad(self.overlay,"AzhemothBloom.tga","ADD")
            end
            self.units[kind][i]=model
        end
    end end
    for i=1,14 do
        self.stars[i]={orb=quad(self.overlay,"ArchaedasVoid.tga"),glow=quad(self.overlay,"AzhemothBloom.tga","ADD"),
            pool=quad(self.overlay,"ArchaedasRune.tga"),corona=linePool(self.overlay,8)}
    end
    for i=1,8 do
        self.masses[i]={orb=quad(self.overlay,"ArchaedasVoid.tga"),glow=quad(self.overlay,"AzhemothBloom.tga","ADD"),
            ray=line(self.overlay),fall=linePool(self.overlay,3),order=self.overlay:CreateFontString(nil,"OVERLAY"),
            orbit={quad(self.overlay,"AzhemothBloom.tga","ADD"),quad(self.overlay,"AzhemothBloom.tga","ADD"),
                quad(self.overlay,"AzhemothBloom.tga","ADD")}}
        EL.Theme.Font(self.masses[i].order,17,true);self.masses[i].order:Hide()
    end
    -- Low round titan pedestal with a recessed violet/cyan receptacle.
    -- Separate from the floor so the Eclipse veil doesn't erase the objective.
    self.mainframe={}
    for i=1,16 do
        self.mainframe[i]={base=metal(self.overlay,"rib"),step=metal(self.overlay,"brass"),
            wall=metal(self.overlay,"rib"),lip=metal(self.overlay,"brass"),
            top=metal(self.overlay,"petrol"),well=metal(self.overlay,"rib")}
    end
    self.console=quad(self.overlay,"AzhemothBloom.tga","ADD")
    self.consoleRay,self.consoleRayCore=line(self.overlay),line(self.overlay)
    self.consoleVapor=quad(self.overlay,"AzhemothBloom.tga","ADD")
    self.consoleLens=quad(self.overlay,"ArchaedasVoid.tga")
    self.consoleRim=ringPool(self.overlay)
    self.consoleName=self.overlay:CreateFontString(nil,"OVERLAY")
    EL.Theme.Font(self.consoleName,12,true);self.consoleName:Hide()
    self.consoleBar=quad(self.overlay)
    self.consoleBarFill=quad(self.overlay)
    self.consoleSpark=quad(self.overlay,"AzhemothBloom.tga","ADD")
    self.consoleLabel=self.overlay:CreateFontString(nil,"OVERLAY")
    EL.Theme.Font(self.consoleLabel,14,true);self.consoleLabel:Hide()
    self.tethers=linePool(self.overlay,4);self.tetherCount=0
    self.discharge=ringPool(self.overlay)
    self.shot=line(self.overlay);self.coreFlights={}
    for i=1,10 do self.coreFlights[i]={trail=line(self.overlay),orb=quad(self.overlay,"AzhemothBloom.tga","ADD")} end
    self.throw,self.throwOrb=self.coreFlights[1].trail,self.coreFlights[1].orb
    self.statics={boss={.66,.86,1},bossTotality={.82,.52,1},player={1,.80,.34},tank={.98,.65,.41},raid={.46,.73,.96},
        core={.52,.88,1},npc={.77,.57,1},warder={.51,.92,1},
        mark={1,.34,.64,.92},upload={.40,.27,1,.99},lightning={.51,.83,1,.99},
        verdict={1,.34,.14,.98},lock={.18,.69,1,1},ownLock={.56,.90,1,1},cosmos={.78,.44,1,1},
        next={.45,.89,1,1},mass={.54,.39,.94,.87},boundary={.67,.43,.22,.52},
        steel={.88,.75,.49,.86},own={1,.74,.25,.96},slow={.69,.42,.99,.67}}
    self:Hide()
    return self
end
function S:Hide()
    self.active=false;self.lastActorState=nil
    self.floorLayer:Hide();self.frame:Hide();self.overlay:Hide()
end
local function tintGround(patch,dark)
    if patch.dark==dark then return end
    patch.dark=dark
    local r,g,b=1,1,1
    if dark then r,g,b=.075,.095,.16 end
    patch.tex:SetVertexColor(r,g,b,1)
    for _,f in ipairs(patch.split) do f:SetVertexColor(r,g,b,1) end
end
local function roomFloor(self,edge)
    local side=SIZE/4
    local used={}
    for _,tile in ipairs(self.tiles) do
        local x,y=tile.x,tile.y
        if edge>x and edge<x+side then
            -- Split the actual stone/brass texture at the moving wall and
            -- share the UV along the seam, regardless of UI draw order.
            local old=tile.u
            local split=old+(tile.u2-old)*(edge-x)/side
            local shade=self.darkStrips[tile.yIndex]
            shade.u,shade.u2,shade.v,shade.v2=old,split,tile.v,tile.v2
            tintGround(shade,true)
            groundPatch(self,shade,x,y,edge,y+side,0)
            used[tile.yIndex]=true
            tile.u=split
            tintGround(tile,false)
            groundPatch(self,tile,edge,y,x+side,y+side,0)
            tile.u=old
        else
            tintGround(tile,edge>=x+side)
            groundPatch(self,tile,x,y,x+side,y+side,0)
        end
    end
    for i,strip in ipairs(self.darkStrips) do if not used[i] then hideSurface(strip) end end
end
local function eclipse(self,edge,t)
    if edge<=-SIZE then
        for _,l in ipairs(self.veils) do l:Hide() end
        for _,l in ipairs(self.eclipseShade) do l:Hide() end
        for _,l in ipairs(self.wisps) do l:Hide() end
        for _,l in ipairs(self.ripples) do l:Hide() end
        return
    end
    for i,veil in ipairs(self.veils) do
        local y=-SIZE+(i-1)*SIZE*2/#self.veils
        local u=y+SIZE*2/#self.veils
        local a=(i-1)*.92
        local h=4.0+1.00*sin(a+t*3.1)+.70*cos(a*.73-t*4.6)
        local nextH=4.0+1.00*sin(a+.92+t*3.1)+.70*cos((a+.92)*.73-t*4.6)
        local x=edge+.60*sin(a-t*2.7)
        local nextX=edge+.60*sin(a+.92-t*2.7)
        -- Back the uneven emissive seam with translucent navy, not a second
        -- bright grid. Its lower edge stays at the true Eclipse boundary.
        local shade=self.eclipseShade[i]
        shade:SetVertexColor(.095,.19,.44,.74)
        projected(self,shade,x-.18,y,h*1.14,edge,y,.04,nextX-.18,u,nextH*1.14,edge,u,.04)
        veil:SetVertexColor(.26+.09*sin(a+t),.64+.13*cos(a*.89+t),1,.74+.11*sin(a+t*3))
        projected(self,veil,x,y,h,edge,y,.05,nextX,u,nextH,edge,u,.05)
    end
    for i,l in ipairs(self.wisps) do
        local y=-SIZE+(i-.5)*SIZE*2/#self.wisps
        local flicker=(.5+.5*sin(i*1.88+t*3.1))^3
        local h=.55+6.05*flicker
        local x=edge+.30*sin(i*.87+t*6)
        wave(self,l,x,y,.15,x+.72*sin(i-t),y+.61*sin(i*.51+t*2),h,1.1+2.8*flicker,.19,.76,1,.10+.48*flicker)
    end
    for i,l in ipairs(self.ripples) do
        wave(self,l,edge+.12*(i-1),-SIZE,.095+i*.07,edge+.12*(i-1),SIZE,.095+i*.07,
            i==1 and 10 or i==2 and 4 or 1.5,.24,.72,1,.12+i*.18)
    end
end
local function updateMass(self,o,m,state)
    local t=state.time
    if not m or m.landed or (m.born and t<m.born) then
        o.glow:Hide();o.orb:Hide();o.ray:Hide();o.order:Hide()
        hideLines(o.fall)
        for _,fx in ipairs(o.orbit) do fx:Hide() end
        return
    end
    local x,y=m.x*SIZE,m.y*SIZE
    local z=2.2+16*(1-limit(m.progress or 0,0,1))
    local bright=m==(state.recommendedMass or (not state.soakStatus and state.nextMass))
    local holding=m.playerSoaking and bright
    o.glow:SetVertexColor(.30,.39,1,1)
    pin(self,o.glow,x,y,z,8.9,holding and .83 or bright and .66 or .44)
    o.orb:SetVertexColor(bright and .54 or .49,bright and .82 or .53,1,1)
    pin(self,o.orb,x,y,z,5.6,1)
    for i,fx in ipairs(o.orbit) do
        local spin=t*2.7+i*2*pi/3+(m.order or 0)
        fx:SetVertexColor(.23,.72,1,1)
        pin(self,fx,x+2.10*cos(spin),y+2.10*sin(spin),z+.85*sin(spin*1.35),1.35,bright and .9 or .57)
        -- Converging strands tie the descending orb to its true footprint,
        -- even when the next wave appears behind it at a low camera angle.
        local a=i*2*pi/3+(m.order or 0)
        local r=(m.radius or .14)*SIZE
        wave(self,o.fall[i],x+r*cos(a),y+r*sin(a),.12,x+.72*cos(a),y+.72*sin(a),z,
            bright and 2.3 or 1.4,.42,.73,1,bright and .78 or .31)
    end
    wave(self,o.ray,x,y,.09,x,y,z-1.6,bright and 3.4 or 1.8,.47,.70,1,bright and .85 or .40)
    local de=GetLocale and GetLocale()=="deDE"
    local status=m.playerSoaking and (de and "ZIEHT RUNTER" or "PULLING")
        or bright and (de and "JETZT" or "SOAK NOW")
        or m.eta and (de and "WARTEN" or "HOLD OFF")
    if m.playerSoaking and (state.massWaiting or not bright or state.soakStatus=="overlap") then status=de and "RAUS" or "STEP OUT" end
    local title=tostring(m.order or "")..(m.eta and status and ("  |  "..status) or "")
    label(self,o.order,x,y,1.12,title,bright and .86 or .77,bright and .96 or .70,1)
end
local function hideStripe(o)
    if o then o.tex:Hide();for _,r in ipairs(o.split) do r:Hide() end end
end
local function hideAngularLane(o)
    o.ribbon:Hide();o.outer:Hide();o.center:Hide();o.left:Hide();o.right:Hide()
    for _,l in ipairs(o.sparks) do l:Hide() end
end
local function hideLane(o)
    hideAngularLane(o);hideStripe(o.chargeFloor);hideStripe(o.chargeWake)
end
-- Oriented ground strip, clipped with its UVs at the camera's near plane.
-- Native line thickness is screen-space; the textured ribbon instead uses
-- the same world-space half-width as the actual collision.
local function chargeStrip(self,o,x,y,u,v,a,b,z,red,green,blue,alpha)
    local lu,hu,lv,hv=o.u,o.u2,.004,.996
    local xa,ya,xb,yb=x+a,y+b,x-a,y-b
    local xc,yc,xd,yd=u+a,v+b,u-a,v-b
    local function depth(px,py) return (px-self.cx)*self.fx+(py-self.cy)*self.fy+(z-self.cz)*self.fz end
    local da,db,dc,dd=depth(xa,ya),depth(xb,yb),depth(xc,yc),depth(xd,yd)
    local near=1.5
    if da>=near and db>=near and dc>=near and dd>=near then
        o.tex:SetTexCoord(lu,lv,lu,hv,hu,lv,hu,hv)
        o.tex:SetVertexColor(red,green,blue,alpha)
        projected(self,o.tex,xa,ya,z,xb,yb,z,xc,yc,z,xd,yd,z)
        for _,q in ipairs(o.split) do q:Hide() end
        return
    elseif da<near and db<near and dc<near and dd<near then hideStripe(o);return end
    local src={{xa,ya,lu,lv,da},{xb,yb,lu,hv,db},{xd,yd,hu,hv,dd},{xc,yc,hu,lv,dc}}
    local poly={}
    local prev=src[4]
    for _,cur in ipairs(src) do
        if (prev[5]>=near)~=(cur[5]>=near) then
            local q=(near-prev[5])/(cur[5]-prev[5])
            poly[#poly+1]={prev[1]+(cur[1]-prev[1])*q,prev[2]+(cur[2]-prev[2])*q,
                prev[3]+(cur[3]-prev[3])*q,prev[4]+(cur[4]-prev[4])*q}
        end
        if cur[5]>=near then poly[#poly+1]=cur end
        prev=cur
    end
    local patches={o.tex,o.split[1],o.split[2]}
    for i,tex in ipairs(patches) do
        local p,q,r=poly[1],poly[i+1],poly[i+2]
        if p and q and r then
            tex:SetTexCoord(p[3],p[4],q[3],q[4],r[3],r[4],r[3],r[4])
            tex:SetVertexColor(red,green,blue,alpha)
            projected(self,tex,p[1],p[2],z,q[1],q[2],z,r[1],r[2],z,r[1],r[2],z)
        else tex:Hide() end
    end
end
local function guardianLane(self,o,l,t,x,y,u,v,dx,dy,n,a,b,active)
    hideAngularLane(o)
    local blue=l.kind=="whirlwind"
    local untilStart=max(0,(l.start or t)-t)
    local alert=limit(1-untilStart/1.1,0,1)
    local red,green=blue and .34 or .21,blue and .81 or .70
    -- The full path remains hazardous for the whole active window. The
    -- moving bright part is explicitly only a wake from the actor.
    chargeStrip(self,o.chargeFloor,x,y,u,v,a,b,.083,red,green,1,active and .90 or .39+.41*alert)
    local progress=active and limit((t-l.start)/max(.01,l.ends-l.start),0,1) or 0
    if progress>.012 then
        local tail=max(0,progress-min(.33,(blue and 10.2 or 13.4)/n))
        local fade=limit((progress-tail)*n/3.3,0,1)
        chargeStrip(self,o.chargeWake,x+dx*tail,y+dy*tail,x+dx*progress,y+dy*progress,
            a*.87,b*.87,.145,blue and .79 or .29,blue and .94 or .82,1,.96*fade)
        if not blue then
            local x0,y0=x+dx*tail,y+dy*tail
            local x1,y1=x+dx*progress,y+dy*progress
            wave(self,o.outer,x0,y0,.42,x1,y1,.55,13,.08,.56,1,.82*fade)
            wave(self,o.center,x0,y0,.43,x1,y1,.56,4.5,.51,.91,1,.97*fade)
        end
    else hideStripe(o.chargeWake) end
end
local function hazardLane(self,o,l,t)
    if not l or t<(l.shows or t) or t>=(l.ends or t) then hideLane(o);return end
    local x,y,u,v=l.x*SIZE,l.y*SIZE,l.x2*SIZE,l.y2*SIZE
    local dx,dy=u-x,v-y
    local n=sqrt(dx*dx+dy*dy)
    if n<.01 then hideLane(o);return end
    local w=(l.width or .042)*SIZE
    local a,b=-dy*w/n,dx*w/n
    local active=t>=(l.start or 0)
    if l.kind=="whirlwind" or l.kind=="eradicate" then
        guardianLane(self,o,l,t,x,y,u,v,dx,dy,n,a,b,active)
        return
    end
    if l.kind=="circuit" then
        hideAngularLane(o)
        local spread=limit((t-l.shows)/.31,0,1)
        if spread>.002 then
            local X,Y=x+dx*spread,y+dy*spread
            -- A solid blue footprint plus a thin energy core keeps the
            -- rectangular gaps readable even over the Eclipse veil.
            local ignition=active and max(0,1-(t-l.start)/.52) or 0
            o.ribbon:SetColorTexture(.035,.38+.16*ignition,.84,active and .96 or .75)
            projected(self,o.ribbon,x+a,y+b,.074,x-a,y-b,.074,X+a,Y+b,.074,X-a,Y-b,.074)
            chargeStrip(self,o.chargeFloor,x,y,X,Y,a,b,.085,.23,.70,1,active and 1 or .73)
            chargeStrip(self,o.chargeWake,x,y,X,Y,a*.78,b*.78,.10,.34,.82,1,active and .88 or .25)
            -- Overhead discharges in the reference have a narrow hot core.
            -- One at the far end of each branch follows its existing strike,
            -- without widening the ground collision or lighting safe squares.
            if ignition>0 then
                local z=6.8+1.4*sin(u*3.7+v*1.6)
                wave(self,o.outer,X,Y,.12,X+.51,Y+.23,z,9.5,.12,.58,1,.69*ignition)
                wave(self,o.center,X,Y,.14,X+.51,Y+.23,z,3.8,.56,.94,1,.94*ignition)
                wave(self,o.sparks[1],X+a*.70,Y+b*.70,.14,X-a*.70,Y-b*.70,.14,4.3,.51,.93,1,.92*ignition)
            end
        else hideStripe(o.chargeFloor);hideStripe(o.chargeWake) end
        return
    end
    hideStripe(o.chargeFloor);hideStripe(o.chargeWake)
    local star=l.kind=="star" or l.kind=="cosmos" or l.kind=="constellation"
    local r,g,q
    if star then r,g,q=.22,.59,1
    elseif l.kind=="bulwark" then r,g,q=1,.64,.20
    elseif l.kind=="extermination" then r,g,q=1,.28,.13
    else r,g,q=.48,.77,1 end
    local urgent=not active and limit(1-((l.start or t)-t)/1.1,0,1) or 1
    local h=star and .75 or l.kind=="extermination" and 1.2 or .22
    o.ribbon:SetColorTexture(r*.72,g*.72,q*.72,active and .31 or .12+.12*urgent)
    projected(self,o.ribbon,x+a,y+b,.06,x-a,y-b,.06,u+a,v+b,.06,u-a,v-b,.06)
    -- Edges match the whole collision strip; moving energy is decorative.
    wave(self,o.left,x+a,y+b,.10,u+a,v+b,.10,2.1,r,g,q,.50+.42*urgent)
    wave(self,o.right,x-a,y-b,.10,u-a,v-b,.10,2.1,r,g,q,.50+.42*urgent)
    wave(self,o.outer,x,y,h,u,v,h,active and (star and 5.3 or 10) or 3,r,g,q,active and .58 or .25+.16*urgent)
    wave(self,o.center,x,y,h+.08,u,v,h+.08,active and (star and 1.8 or 3) or 1.45,
        star and .71 or .53+.43*r,star and .94 or .47+.51*g,.54+.46*q,active and 1 or .57)
    for i,spark in ipairs(o.sparks) do
        if active then
            local f=((t-(l.start or t))*1.07+i/3)%1
            local f2=min(1,f+.10)
            local kick=.49*sin(t*16+i*2.1)
            wave(self,spark,x+dx*f+a*kick,y+dy*f+b*kick,h+.25,
                x+dx*f2-a*kick,y+dy*f2-b*kick,h+.42,2.7,.76+.24*r,.77+.23*g,1,.94)
        else spark:Hide() end
    end
end
local function puzzleLine(self,o,e,a,b,az,bz,t,own,alpha)
    if not e or not a or not b then
        o.aura:Hide();o.core:Hide();o.energy:Hide();hideLines(o.branches);return
    end
    local x,y,u,v=a.x*SIZE,a.y*SIZE,b.x*SIZE,b.y*SIZE
    local z,w=1.79+(az or 0),1.79+(bz or 0)
    local dx,dy,dz=u-x,v-y,w-z
    local len=max(.01,sqrt(dx*dx+dy*dy))
    alpha=alpha or 1
    local r,g,q=e.crossed and 1 or .25,e.crossed and .28 or .78,e.crossed and .55 or 1
    wave(self,o.aura,x,y,z,u,v,w,own and 8.5 or 5.7,r,g,q,(own and .58 or .43)*alpha)
    wave(self,o.core,x,y,z,u,v,w,own and 2.4 or 1.65,e.crossed and 1 or .75,e.crossed and .84 or .95,.99,
        (own and .98 or .87)*alpha)
    local f=(1.9*t+e.a*.21+e.b*.07)%1
    local f2=min(1,f+.09)
    wave(self,o.energy,x+dx*f,y+dy*f,z+dz*f,x+dx*f2,y+dy*f2,z+dz*f2,own and 2.65 or 1.8,1,.95,1,.89*alpha)
    if len<.15 then hideLines(o.branches);return end
    for i,l in ipairs(o.branches) do
        local d=(f+i*.21)%1
        local e2=min(1,d+min(.048,.83/len))
        local spread=(i%2==0 and 1 or -1)*(.08+.27*(.5+.5*sin(t*12+i*2.7)))
        wave(self,l,x+dx*d,y+dy*d,z+dz*d,
            x+dx*e2-dy/len*spread,y+dy*e2+dx/len*spread,z+dz*e2+.13,1.1,r,.42+.45*g,1,.62*alpha)
    end
end
local function markColor(g,key)
    if key=="apparatusBreak" or key=="warderSlam" then return g.lightning
    elseif key=="crossing" then return g.cosmos
    elseif key=="npcLockdown" then return g.lock
    elseif key=="lure" then return g.steel
    elseif key=="lightning" then return g.lightning
    elseif key=="upload" then return g.upload
    elseif key=="tankVerdict" or key=="forging" then return g.verdict
    elseif key=="otherStar" then return g.cosmos
    elseif key=="mass" then return g.mass end
    return g.mark
end
local function updateImpacts(self,s,puzzle,t)
    for i,o in ipairs(self.impacts) do
        local a=not puzzle and s.impacts and s.impacts[#s.impacts-i+1]
        local age=a and t-a.time
        if a and age>=0 and age<.64 then
            local x,y=a.x*SIZE,a.y*SIZE
            local r,g,b=unpack(markColor(self.statics,a.kind))
            local f=1-age/.64
            o.burst:SetVertexColor(r,g,b,1)
            pin(self,o.burst,x,y,.45,max(1.0,a.radius*SIZE*(.95+age*2.2)),.67*f)
            ring(self,o.ring,x,y,a.radius*SIZE*(.86+.15*(age/.64)),1.6+3*f,{r,g,b,.85*f})
            if a.kind=="lightning" or a.kind=="upload" or a.kind=="forging" or a.kind=="mass" then
                local forging=a.kind=="forging"
                local h=(forging and 14 or 9.5)+3.6*f
                local lean=.28*sin(t*13+i*2.4)
                local opening=forging and 16 or 11
                o.shadow:SetVertexColor(.08,.15,.41,.82*f)
                local rad=a.radius*SIZE
                floor(self,o.shadow,x-rad,y-rad,x+rad,y+rad,.092)
                o.mist:SetVertexColor(.26,.64,1,1)
                pin(self,o.mist,x,y,.55,rad*(1.9+age*2.1),.68*f)
                wave(self,o.columnHalo,x,y,.15,x+lean,y-.24,h,opening*f+2,.16,.51,1,.64*f)
                wave(self,o.column,x,y,.24,x+lean,y-.24,h,opening*.31*f+1,.74,.96,1,.98*f)
                for j,l in ipairs(o.branches) do
                    local angle=j*2*pi/3+i*.93
                    local offset=(.62+.42*sin(t*17+j))*f
                    wave(self,l,x+cos(angle)*offset,y+sin(angle)*offset,.5+(j%2)*.44,
                        x+lean*.52+cos(angle)*offset*.39,y+sin(angle)*offset*.42,h*(.46+j*.14),
                        1.3+2.1*f,.29,.78,1,.76*f)
                end
            else
                o.column:Hide();o.columnHalo:Hide();o.shadow:Hide();o.mist:Hide();hideLines(o.branches)
            end
        else
            o.burst:Hide();hideRing(o.ring);o.column:Hide();o.columnHalo:Hide()
            o.shadow:Hide();o.mist:Hide();hideLines(o.branches)
        end
    end
end
function S:Draw(s,camera,slot,paused,kickCast)
    if not s or not s.player then self:Hide();return false end
    if self.board:GetWidth()<40 or self.board:GetHeight()<40 then self:Hide();return false end
    if not self.active then self.frame:Show() end
    local p=s.player
    local puzzle=s.puzzle
    slot=slot or s.puzzleSlot or 1
    camera=camera or {}
    local cfg=self.camera or {};self.camera=cfg
    cfg.yaw=camera.renderYaw or camera.yaw or p.displayYaw or p.yaw or pi/2
    cfg.pitch=camera.pitch or .48
    cfg.distance=camera.distance or 34
    cfg.targetX,cfg.targetY,cfg.targetZ=p.x*SIZE,p.y*SIZE,EL.WorldcoreArt.Lift(p.z or 0,cfg.distance)+1.2
    if not self:ConfigureCamera(cfg,p) then self:Hide();return false end
    if not self.active then self.floorLayer:Show();self.overlay:Show() end
    self.active=true
    local t=s.time or 0
    self.actorTime,self.actorPaused=t,not not paused
    if self.lastActorState~=s or t<(self.lastActorTime or 0) then
        -- Standalone drill wrappers are rebuilt on every draw; their
        -- underlying puzzle is stable for the round.
        local identity=s.puzzle or s
        if self.actorIdentity~=identity or not self.lastActorState or t<(self.lastActorTime or 0) then
            self.actorEpoch=(self.actorEpoch or 0)+1
        end
        self.actorIdentity=identity
    end
    self.lastActorState,self.lastActorTime=s,t
    self.drawSerial=(self.drawSerial or 0)+1
    local shadowEdge=limit(s.eclipse or -1,-1,1)*SIZE
    EL.WorldcoreArt.Update(self,"archaedas",s,SIZE)
    roomFloor(self,shadowEdge)
    ring(self,self.border,0,0,SIZE*.99,1.4,self.statics.boundary)
    room(self,shadowEdge,t)
    eclipse(self,shadowEdge,t)
    local n=0
    local function drawMark(p,r,c,w,filled)
        if not p or not r then return end
        n=n+1
        local m=self.circles[n]
        if not m then return end
        local x,y,rad=p.x*SIZE,p.y*SIZE,r*SIZE
        m.halo:SetVertexColor(c[1],c[2],c[3],c[4]*.42)
        floor(self,m.halo,x-rad,y-rad,x+rad,y+rad,.083)
        if filled then
            m.disc.tex:SetVertexColor(c[1],c[2],c[3],filled)
            for _,tile in ipairs(m.disc.split) do tile:SetVertexColor(c[1],c[2],c[3],filled) end
            groundPatch(self,m.disc,x-rad,y-rad,x+rad,y+rad,.075)
        else hideSurface(m.disc) end
        ring(self,m.line,x,y,rad,w or 2,c)
    end
    for _,model in ipairs(self.units.warder) do
        model.resBG:Hide();model.resFill:Hide();model.plating:Hide();model.shell:Hide();model.resPulse:Hide()
    end
    for i,o in ipairs(self.purgingRays) do
        local a=i==1 and p or (s.raid or {})[i-1]
        local access=i==1 and s.access or i>1 and a and a.lockAccess
        if not puzzle and s.phase==1 and a and access and access>t and a.x>=s.eclipse
            and (i~=1 or t>=(s.accessCrossBy or 0)) then
            local x,y=a.x*SIZE,a.y*SIZE
            local z=(a.z or 0)+.72
            local pulse=.72+.20*sin(t*16+i)
            wave(self,o.halo,x,y,z,x-.55,y,25,11,.17,.62,1,.54*pulse)
            wave(self,o.core,x,y,z,x-.55,y,25,3.8,.58,.94,1,.98*pulse)
        else o.halo:Hide();o.core:Hide() end
    end
    local live=s.result~="won"
    if s.boss and not s.bossHidden and live then
        local x,y=s.boss.x*SIZE,s.boss.y*SIZE
        local verdict=s.phase==3
        local tint=verdict and self.statics.bossTotality or self.statics.boss
        figure(self,self.boss,x,y,s.boss.z or 0,s.boss.displayYaw or s.boss.yaw or 3.8,s.boss.moving,tint,"Echo of Archaedas",s.boss)
        if self.boss.scale then hideBlocks(self.hololith) else bossShape(self,x,y,verdict) end
        self.bossAura:SetVertexColor(verdict and .68 or .28,verdict and .11 or .57,1,1)
        pin(self,self.bossAura,x,y,verdict and 5.2 or 3.6,verdict and 22 or 13,verdict and .54 or .24)
        drawMark(s.boss,.16,self.statics.verdict,2.5)
    else hideActor(self.boss);hideBlocks(self.hololith);self.bossAura:Hide() end
    if EL.WorldcoreCoop and EL.WorldcoreCoop.DrawRaid then
        EL.WorldcoreCoop.DrawRaid(self,not puzzle and s or nil,SIZE,min(#self.raid,#(s.raid or {})))
    end
    for i,o in ipairs(self.raid) do
        local h=not puzzle and (s.raid or {})[i]
        if EL.WorldcoreCoop then h=EL.WorldcoreCoop.Actor(s,h,i) end
        if h then
            local yaw=math.atan2((s.boss and s.boss.y or .1)-h.y,(s.boss and s.boss.x or .5)-h.x)
            figure(self,o,h.x*SIZE,h.y*SIZE,0,h.moving and h.yaw or yaw,h.moving,h.role=="tank" and self.statics.tank or self.statics.raid,h.coop and h.label or nil,h)
        else hideActor(o) end
    end
    for _,model in ipairs(self.units.custodian) do
        model.footprint:Hide();hideLines(model.facets)
    end
    self.actorKeys={}
    if not puzzle then
        for _,a in ipairs(s.adds or {}) do if isAddVisible(a) then self.actorKeys[a]=true end end
        for _,l in ipairs(s.lanes or {}) do
            if l.kind=="whirlwind" or l.kind=="eradicate" or l.kind=="bulwark" then self.actorKeys[l]=true end
        end
    end
    for _,a in ipairs(s.adds or {}) do
        local pool=self.units[a.kind]
        if pool and not puzzle then
            local component=a.status=="component"
            if isAddVisible(a) then
                local model=claimActor(self,pool,a)
                if model then
                    local x,y=a.x*SIZE,a.y*SIZE
                    if component then
                        hideActor(model)
                        local chosen=a==s.nextComponent
                        model.icon:SetVertexColor(chosen and .55 or .31,.77,1,1)
                        pin(self,model.icon,x,y,1.2+.22*sin(t*6),chosen and 4.7 or 3.7,1)
                        label(self,model.plate,x,y,2.6,chosen and ((GetLocale and GetLocale()=="deDE") and "DEIN KERN" or "YOUR CORE") or "CORE",.67,.91,1)
                    else
                        local z=a.status=="landing" and max(0,((a.born or t)-t)*4) or 0
                        local warder=a.kind=="warder"
                        local e=a.energy or 0
                        local down=a.x<s.eclipse
                        local de=GetLocale and GetLocale()=="deDE"
                        local status=a.enraged and (de and "WUT" or "ENRAGED")
                            or a.plating and (de and "BOSSPANZER" or "BOSS PLATING")
                            or (a.absorb or 0)>0 and (de and "SCHILD BRECHEN" or "BREAK SHIELD")
                            or down and (de and "DUNKEL" or "DARK") or (de and "HELL" or "LIGHT")
                        local hint=warder and (("WARDER %d%%  |  %d/100 %s %s"):format(
                            math.ceil(a.hp),e,down and "-" or "+",status))
                            or a.shield and "Shield"
                            or a.kind=="apparatus" and ("ORB  %d%%"):format(math.ceil(a.hp))
                            or a.own and "Your target" or nil
                        figure(self,model,x,y,z,a.moving and a.yaw or math.atan2(p.y-a.y,p.x-a.x),a.moving,
                            a.kind=="warder" and self.statics.warder or self.statics.npc,hint,a)
                        if warder and model.plate:IsShown() then
                            local bg,fill=model.resBG,model.resFill
                            bg:ClearAllPoints();bg:SetPoint("TOP",model.plate,"BOTTOM",0,-2)
                            bg:SetSize(112,8);bg:SetColorTexture(.025,.05,.09,.96);bg:Show()
                            fill:ClearAllPoints();fill:SetPoint("LEFT",bg,"LEFT",2,0)
                            fill:SetSize(max(1,108*e/100),5)
                            local warning=e<=15 or e>=85 or a.enraged
                            fill:SetColorTexture(warning and 1 or down and .53 or .21,
                                warning and .36 or down and .49 or .76,warning and .20 or 1,1);fill:Show()
                        end
                        if warder then
                            if a.plating and s.boss then
                                wave(self,model.plating,s.boss.x*SIZE,s.boss.y*SIZE,8,x,y,4.7,3.8,.46,.77,1,.75)
                            end
                            if (a.absorb or 0)>0 then
                                model.shell:SetVertexColor(.66,.84,1,1)
                                pin(self,model.shell,x,y,3.1,8,.50+.14*sin(t*8))
                            end
                            local age=t-(a.resonanceAt or -100)
                            if age>=0 and age<.55 then
                                model.resPulse:SetVertexColor(down and .58 or .25,.58,1,1)
                                pin(self,model.resPulse,x,y,down and 5-6*age or 1+7*age,4.6,.68*(1-age/.55))
                            end
                        end
                        if model.facets then
                            local rad=.105*SIZE
                            model.footprint:SetVertexColor(.12,.23,.55,.72)
                            floor(self,model.footprint,x-rad,y-rad,x+rad,y+rad,.088)
                            local hz=z+2.05+.28*sin(t*4+(a.born or 0))
                            for j,l in ipairs(model.facets) do
                                local angle=t*.84+j*pi/3+(a.born or 0)*.24
                                local k=j%2==0 and .48 or 1.04
                                local kk=j%2==0 and 1.04 or .48
                                local n=angle+pi/3
                                wave(self,l,x+k*cos(angle),y+k*sin(angle),hz+.18*k,
                                    x+kk*cos(n),y+kk*sin(n),hz+.18*kk,1.6,.39,.86,1,.84)
                            end
                        end
                        if model.energy then
                            local blue=a.kind=="custodian" or a.shield
                            model.energy:SetVertexColor(blue and .27 or .49,blue and .69 or .40,1,1)
                            pin(self,model.energy,x,y,z+1.6,blue and 6.7 or 4,.44+.12*sin(t*5+(a.born or 0)))
                        end
                    end
                end
            end
        end
    end
    local guardians=self.units.guardian
    for _,l in ipairs(not puzzle and (s.lanes or {}) or {}) do
        if l.kind=="whirlwind" or l.kind=="eradicate" or l.kind=="bulwark" then
            local model=claimActor(self,guardians,l)
            if model then
                local a=limit((t-l.start)/max(.01,l.ends-l.start),0,1)
                if l.kind=="bulwark" then a=.40 end
                local dx,dy=l.x2-l.x,l.y2-l.y
                figure(self,model,(l.x+dx*a)*SIZE,(l.y+dy*a)*SIZE,0,math.atan2(dy,dx),
                    a>0 and l.kind~="bulwark",self.statics.warder,nil,l)
            end
        end
    end
    for _,list in pairs(self.units) do
        for _,o in ipairs(list) do
            if o.seen~=self.drawSerial then hideActor(o);o.key=nil end
        end
    end
    if kickCast and not puzzle and not s.result then
        local tone=kickCast.inRange and kickCast.interruptible and self.statics.lightning or self.statics.steel
        drawMark(kickCast,.080,tone,3.8)
    end
    local count=0
    if not puzzle and s.adds then
        for _,a in ipairs(s.adds) do
            if a.kind=="apparatus" and a.shield and a.hp>0 then
                local mine=a.tetherOwner=="player"
                local owner=mine and p or s.raid[a.tetherOwner]
                count=count+1
                local l=self.tethers[count]
                if not l then l=line(self.overlay);self.tethers[count]=l end
                wave(self,l,owner.x*SIZE,owner.y*SIZE,1.28+(owner.z or 0),a.x*SIZE,a.y*SIZE,2.1,
                    mine and 4 or 1.8,1,.46,.30,mine and .97 or .51)
            end
        end
    end
    for i=count+1,self.tetherCount do self.tethers[i]:Hide() end
    self.tetherCount=count
    local c=s.console
    local active=c and not puzzle and s.phase==2 and not s.result
    local rebuilding=active and not c.discharge
    if active then
        local x,y=c.x*SIZE,c.y*SIZE
        for i,k in ipairs(self.mainframe) do
            local u,v=(i-1)*pi/8,i*pi/8
            local tone=.79+.23*cos(u-.7)
            lit(k.base,{.50,.43,.33},tone);band(self,k.base,u,v,3.54,.18,3.27,.68)
            lit(k.step,{.79,.65,.40},tone);band(self,k.step,u,v,3.27,.68,2.93,.84)
            lit(k.wall,{.31,.39,.45},tone);band(self,k.wall,u,v,2.93,.84,2.60,1.67)
            lit(k.lip,{.91,.73,.47},tone);band(self,k.lip,u,v,2.60,1.67,2.41,1.86)
            lit(k.top,{.40,.54,.56},tone);band(self,k.top,u,v,2.41,1.86,1.12,1.86)
            lit(k.well,{.29,.21,.53},tone);band(self,k.well,u,v,1.12,1.86,.68,1.50)
        end
        self.console:SetVertexColor(rebuilding and .58 or .25,rebuilding and .34 or .74,1,1)
        pin(self,self.console,x,y,2.06,5.9,.70+.10*sin(t*4))
        self.consoleLens:SetVertexColor(.65,.65,1,1)
        pin(self,self.consoleLens,x,y,2.04,2.35,.90)
        local ascent=4.8+.28*sin(t*4.3)
        wave(self,self.consoleRay,x,y,1.95,x,y,ascent+1.7,18,.48,.19,1,rebuilding and .48 or .60)
        wave(self,self.consoleRayCore,x,y,2.06,x,y,ascent,4,.43,.83,1,.86)
        self.consoleVapor:SetVertexColor(.57,.34,1,1)
        pin(self,self.consoleVapor,x,y,3.8,4.2,.37+.09*sin(t*5))
        ring(self,self.consoleRim,x,y,3.58,2.15,{.51,.76,1,.53})
        local arrival=c.lastArrival and t-c.lastArrival
        if arrival and arrival<.70 then
            self.consoleSpark:SetVertexColor(.43,.88,1,1)
            pin(self,self.consoleSpark,x,y,2.12,4.0+arrival*5,1-arrival/.70)
        else self.consoleSpark:Hide() end
        local sx,sy=self:Project(x,y,5.75)
        if sx and sx>=84 and sx<=self.width-84 and sy>=30 and sy<=self.height-27 then
            local function place(widget,dy)
                widget:ClearAllPoints()
                widget:SetPoint("CENTER",self.overlay,"BOTTOMLEFT",sx,sy+dy)
                widget:Show()
            end
            local de=GetLocale and GetLocale()=="deDE"
            self.consoleName:SetText(de and "Mainframe-Komponenten" or "Mainframe Components")
            self.consoleName:SetTextColor(.76,.91,1,1);place(self.consoleName,12)
            self.consoleBar:SetSize(152,17);self.consoleBar:SetColorTexture(.025,.056,.10,.95);place(self.consoleBar,-3)
            local progress=(c.counter or 0)/(c.goal or 15)
            if progress>0 then
                self.consoleBarFill:ClearAllPoints()
                self.consoleBarFill:SetPoint("LEFT",self.consoleBar,"LEFT",2,0)
                self.consoleBarFill:SetSize(148*progress,13)
                self.consoleBarFill:SetColorTexture(.13,.41,.62,.94);self.consoleBarFill:Show()
            else self.consoleBarFill:Hide() end
            self.consoleLabel:SetText(("%d / %d"):format(c.counter or 0,c.goal or 15))
            self.consoleLabel:SetTextColor(.92,.98,1,1);place(self.consoleLabel,-3)
        else
            self.consoleName:Hide();self.consoleBar:Hide();self.consoleBarFill:Hide();self.consoleLabel:Hide()
        end
    else
        for _,k in ipairs(self.mainframe) do for _,f in pairs(k) do f:Hide() end end
        self.console:Hide();self.consoleLens:Hide();self.consoleSpark:Hide();hideRing(self.consoleRim)
        self.consoleRay:Hide();self.consoleRayCore:Hide();self.consoleVapor:Hide()
        self.consoleName:Hide();self.consoleBar:Hide();self.consoleBarFill:Hide();self.consoleLabel:Hide()
    end
    hideRing(self.discharge)
    if c and c.discharge and not puzzle and t-c.discharge<1.10 then
        local spread=(t-c.discharge)/1.10
        ring(self,self.discharge,c.x*SIZE,c.y*SIZE,(.12+spread*.88)*SIZE,5.6*(1-spread)+1,
            {.38,.70,1,1-spread})
    end
    for _,a in ipairs(not puzzle and (s.marks or {}) or {}) do
        local color=markColor(self.statics,a.kind)
        local urgency=a.ends and 1-limit((a.ends-t)/2,0,1) or 0
        drawMark(a,a.radius or .13,color,2.4+1.8*urgency,.56+.42*urgency)
    end
    if not puzzle and s.lockdownEnds then
        drawMark(p,.17,self.statics.ownLock,4.0,.76)
        label(self,self.ownMark,p.x*SIZE,p.y*SIZE,(p.z or 0)+4.9,"LOCKDOWN",.64,.93,1)
    elseif not puzzle and s.cosmos and s.cosmos.ends and s.cosmos.own then
        drawMark(p,.14,self.statics.cosmos,4.0,.82)
        label(self,self.ownMark,p.x*SIZE,p.y*SIZE,(p.z or 0)+4.9,"COSMOS",.88,.67,1)
    else self.ownMark:Hide() end
    for i,o in ipairs(self.stars) do
        local a=not puzzle and (s.stars or {})[i]
        if a then
            local x,y=a.x*SIZE,a.y*SIZE
            local rad=2.15
            o.pool:SetVertexColor(.47,.13,.69,.76)
            floor(self,o.pool,x-rad,y-rad,x+rad,y+rad,.090)
            o.glow:SetVertexColor(.13,.47,1,1);pin(self,o.glow,x,y,1.55,5.6,.58+.1*sin(t*5+i))
            o.orb:SetVertexColor(.34,.44,.78,1);pin(self,o.orb,x,y,1.48,4.15,1)
            for j,l in ipairs(o.corona) do
                local angle=j*pi/4+i*.73
                local spark=.5+.5*sin(t*15+j*2.3+i)
                local r=1.0+.36*spark
                local nextAngle=angle+.52+.22*spark
                wave(self,l,x+cos(angle)*r,y+sin(angle)*r,1.80+.35*sin(angle+t*.83),
                    x+1.97*cos(nextAngle),y+1.97*sin(nextAngle),1.55+.88*spark,
                    1.25+.8*spark,.37+.19*spark,.74+.21*spark,1,.75+.20*spark)
            end
        else o.orb:Hide();o.glow:Hide();o.pool:Hide();hideLines(o.corona) end
    end
    updateImpacts(self,s,puzzle,t)
    for i,m in ipairs(self.masses) do
        local a=not puzzle and (s.masses or {})[i]
        if a and not a.landed and t>=(a.born or t) then
            local next=a==(s.recommendedMass or (not s.soakStatus and s.nextMass))
            local caution=a.playerSoaking and (not next or s.soakStatus=="wait" or s.soakStatus=="overlap")
            local tone=caution and self.statics.verdict or next and self.statics.next or self.statics.mass
            drawMark(a,a.radius or .14,tone,caution and 4.4 or next and 4.0 or 2.7,next and .78 or .26)
        end
        updateMass(self,m,a,s)
    end
    for i,o in ipairs(self.lanes) do hazardLane(self,o,not puzzle and (s.lanes or {})[i],t) end
    local nodes=puzzle and puzzle.nodes
    local own=nodes and nodes[slot]
    for i,o in ipairs(self.puzzleNodes) do
        local node=nodes and nodes[i]
        if node then
            local mine=i==slot
            local spread=puzzle.phase=="spread"
            local rad=spread and (puzzle.spreadRadius or (puzzle.count==10 and .105 or .19)) or (mine and .067 or .047)
            drawMark(node,rad,mine and (spread and self.statics.lock or self.statics.own) or self.statics.lock,mine and 3.2 or 1.8)
            if not mine then
                local tx,ty=node.tx or node.x,node.ty or node.y
                local walking=(tx-node.x)^2+(ty-node.y)^2>.00025
                local yaw=walking and math.atan2(ty-node.y,tx-node.x) or math.atan2(p.y-node.y,p.x-node.x)
                figure(self,o,node.x*SIZE,node.y*SIZE,node.z or 0,yaw,walking,self.statics.raid,tostring(i),node)
            else hideActor(o) end
        else hideActor(o) end
    end
    for i,o in ipairs(self.puzzleBeams) do
        local network=puzzle and puzzle.phase=="network" and puzzle or s.liveNetwork or s.npcNetwork
    local fade=not network and not puzzle and s.networkFade
    local alpha=fade and 1-(t-fade.clearedAt)/.42 or 1
    if fade and alpha>0 then network=fade end
        local e=network and (network.edges or {})[i]
        local a,b=e and network.nodes[e.a],e and network.nodes[e.b]
        local controlled=(puzzle or s.liveNetwork or fade and fade.playerOwned) and e and (e.a==slot or e.b==slot)
        local pz=fade and fade.playerZ or p.z
        puzzleLine(self,o,e,a,b,controlled and e.a==slot and pz,controlled and e.b==slot and pz,t,controlled,alpha)
    end
    if s.liveNetwork then
        for i,node in ipairs(s.liveNetwork.nodes) do
            drawMark(node,i==1 and .067 or .047,i==1 and self.statics.own or self.statics.lock,i==1 and 3.2 or 1.8)
        end
    end
    if not own and not s.liveNetwork then drawMark(p,.061,self.statics.own,2.8) end
    for i=n+1,#self.circles do local mark=self.circles[i];mark.halo:Hide();hideSurface(mark.disc);hideRing(mark.line) end
    local moving=p.moving
    if moving==nil then moving=p.tx and p.ty and (p.tx-p.x)^2+(p.ty-p.y)^2>.00025 end
    local yaw=p.displayYaw or p.yaw or (moving and p.tx and p.ty and math.atan2(p.ty-p.y,p.tx-p.x))
        or math.atan2((s.boss and s.boss.y or .1)-p.y,(s.boss and s.boss.x or .5)-p.x)
    figure(self,self.player,p.x*SIZE,p.y*SIZE,p.z or 0,yaw,moving,self.statics.player,
        (GetLocale and GetLocale()=="deDE") and "DU" or "YOU")
    local shot=s.lastShot
    if not s.melee and not puzzle and shot and shot.x and t-shot.time<.23 then
        wave(self,self.shot,p.x*SIZE,p.y*SIZE,1.8,shot.x*SIZE,shot.y*SIZE,2.9,3,.54,.83,1,.98)
    else self.shot:Hide() end
    for i,fx in ipairs(self.coreFlights) do
        local c
        if not puzzle then
            local flights=s.componentThrows
            c=flights and flights[#flights-i+1] or i==1 and s.componentThrow
        end
        local elapsed=c and t-c.time
        if c and elapsed>=0 and elapsed<.57 then
            local f=limit(elapsed/.51,0,1)
            local x,y=(c.x+(c.ex-c.x)*f)*SIZE,(c.y+(c.ey-c.y)*f)*SIZE
            local u,v=(c.x+(c.ex-c.x)*max(0,f-.24))*SIZE,(c.y+(c.ey-c.y)*max(0,f-.24))*SIZE
            local z=1.3+.74*f+sin(f*pi)*5
            wave(self,fx.trail,u,v,z-.7,x,y,z,c.own and 5 or 3.4,.32,.76,1,c.own and .92 or .66)
            fx.orb:SetVertexColor(.52,.87,1,1);pin(self,fx.orb,x,y,z,c.own and 5 or 3.6,1)
        else fx.trail:Hide();fx.orb:Hide() end
    end
    return true
end
-- Borrow projection and near-plane clipping, not the shared encounter scene.
setmetatable(S,{__index=EL.Renderer})


-- Low-level projection and native actor helpers shared by Worldcore rooms.
EL.WorldcoreProjection={layer=layer,quad=quad,line=line,projected=projected,surface=surface,groundPatch=groundPatch,hideSurface=hideSurface,pin=pin,label=label,wave=wave,ringPool=ringPool,ring=ring,hideRing=hideRing,actor=actor,figure=figure,hideActor=hideActor,displayStatus=displayStatus,band=band}
