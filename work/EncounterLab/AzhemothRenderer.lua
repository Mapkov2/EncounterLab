-- Azhemoth, Heroic PTR. Native client display IDs are from JournalEncounterCreature
-- (12.2.0.71269, encounter 2902), not from name guesses or the journal portrait file.
local _,EL=...
local R={};R.__index=R;EL.AzhemothRenderer=R
local A=EL.Azhemoth
local cos,sin,pi,abs,min,max=math.cos,math.sin,math.pi,math.abs,math.min,math.max
local media="Interface\\AddOns\\EncounterLab\\Media\\"
local serial=0
local gold={{.65,.31,.06},{1,.63,.13},{1,.87,.40},{.97,.49,.09},{.77,.41,.075},{1,.72,.26}}
local blue={{.025,.16,.53},{.06,.40,.80},{.21,.68,.98},{.055,.33,.79},{.10,.23,.57},{.26,.52,.86}}
local cyan={{.025,.32,.49},{.06,.57,.79},{.21,.81,.97},{.12,.60,.83},{.09,.46,.66},{.32,.81,.94}}
local rock={{.09,.069,.061},{.19,.15,.13},{.26,.204,.155},{.11,.095,.08},{.20,.17,.13},{.17,.145,.12}}
R.display={boss=144594,unbound=143126,shardling=83052}
R.file={boss=7765999,unbound=7577198,shardling=1859601}
-- 12.1.7 Live DB2: display 83052 -> model 1859601, texture variation 1866044.
-- IsLoaded can report an M2 as ready while its material still renders as a checkerboard.
-- Do not ask the Live client for PTR materials, not even briefly while loading.
R.retailDisplay=83052
function R.SupportsWorldcoreAssets()
    if type(GetBuildInfo)~="function" then return false end
    local _,_,_,interface=GetBuildInfo()
    return type(interface)=="number" and interface>=120200
end
local function quad(parent,layer,art)
    local f=parent:CreateTexture(nil,layer or "ARTWORK")
    f:SetSnapToPixelGrid(false);f:SetTexelSnappingBias(0)
    if art then f:SetTexture(media..art) else f:SetColorTexture(1,1,1,1) end
    f:SetSize(1,1);f:SetPoint("BOTTOMLEFT",parent,"BOTTOMLEFT",0,0);f:Hide()
    return f
end
local function marker(parent,file)
    local f=parent:CreateTexture(nil,"OVERLAY")
    f:SetTexture(media..file);f:SetSize(1,1);f:Hide();return f
end
local function line(parent,width)
    local f=parent:CreateLine(nil,"OVERLAY")
    f:SetThickness(width);f:SetSnapToPixelGrid(false);f:SetTexelSnappingBias(0);f:Hide()
    return f
end
local function setQuad(f,a,b,c,d)
    f:SetVertexOffset(1,a[1],a[2]-1); f:SetVertexOffset(2,b[1],b[2])
    f:SetVertexOffset(3,c[1]-1,c[2]-1);f:SetVertexOffset(4,d[1]-1,d[2]);f:Show()
end
local function project(r,x,y,z)
    local a,b,c=r:Project(x,y,z); if a then return {a,b,c or 0} end
end
local function pin(r,f,x,y,z,worldSize,alpha)
    local a,b,d=r:Project(x,y,z)
    if not a or a< -180 or a>r.width+180 or b< -180 or b>r.height+180 then f:Hide();return end
    local h=min(680,max(3,abs(r.ky or 630)*worldSize/max(1,d or 30)))
    f:ClearAllPoints();f:SetPoint("CENTER",f:GetParent(),"BOTTOMLEFT",a,b)
    f:SetSize(h,h);f:SetAlpha(alpha or 1);f:Show()
end
local function floor(r,f,x,y,rad,alpha)
    r:DrawHazardFill(f,x,y,rad,alpha)
end
local function slot(self,name,display,file,h,player)
    local a=self.renderer.frame:CreateActor(self.prefix..name,"ModelSceneActorTemplate")
    a:Hide();a:SetUseCenterForOrigin(true,true,false)
    local ok,result
    if type(player)=="number" then ok,result=EL.WorldcoreArt.Outfit(a,player)
    elseif player then ok,result=pcall(a.SetModelByUnit,a,"player",true,true)
    elseif display then ok,result=pcall(a.SetModelByCreatureDisplayID,a,display)
    elseif file then ok,result=pcall(a.SetModelByFileID,a,file) end
    local s={actor=a,requested=ok and result~=false,display=display,desired=h,scale=1,z=0}
    self.actors[#self.actors+1]=s
    return s
end
local function pose(slot,x,y,z,yaw,anim,speed)
    if not slot.ready then slot.actor:Hide();return false end
    local a=slot.actor
    a:SetPosition(x/slot.scale,y/slot.scale,z/slot.scale+slot.z);a:SetYaw(yaw or 0)
    if slot.anim~=anim or slot.speed~=speed then a:SetAnimation(anim,0,speed);slot.anim,slot.speed=anim,speed end
    a:Show();return true
end
local function mesh(parent)
    local fs={}
    for i=1,16 do fs[i]=quad(parent) end
    return fs
end
local function hidemesh(m) for _,v in ipairs(m) do v:Hide() end end
-- Solid, deliberately asymmetric gemstones. Project each face into the same
-- calibrated camera as the native actors. Sort visible facets back-to-front.
local function prism(r,faces,x,y,z,rad,h,yaw,palette,lean)
    local top=project(r,x+lean*cos(yaw),y+lean*sin(yaw),z+h)
    if not top then hidemesh(faces);return end
    local bottom,middle,polys={},{},{}
    for i=1,6 do
        local a=yaw+i*pi/3
        bottom[i]=project(r,x+cos(a)*rad*.52,y+sin(a)*rad*.52,z)
        middle[i]=project(r,x+cos(a)*rad,y+sin(a)*rad,z+h*(i%2==0 and .59 or .69))
    end
    for i=1,6 do
        local k=i%6+1
        local a,b,c,d=middle[i],bottom[i],middle[k],bottom[k]
        local shade=palette[i]
        if a and b and c and d then polys[#polys+1]={a,b,c,d,shade,.72,(a[3]+b[3]+c[3]+d[3])*.25} end
        if a and c then polys[#polys+1]={top,a,c,c,shade,1.08,(top[3]+a[3]+c[3])/3} end
    end
    table.sort(polys,function(a,b) return a[7]>b[7] end)
    for i,f in ipairs(faces) do
        local q=polys[i]
        if q then
            local c,v=q[5],q[6]
            f:SetColorTexture(min(c[1]*v,1),min(c[2]*v,1),min(c[3]*v,1),1)
            setQuad(f,q[1],q[2],q[3],q[4])
        else f:Hide() end
    end
end
local function strip(r, f, x,y,z,ex,ey,ez,width,tip)
    local dx,dy=ex-x,ey-y
    local m=max(.001,math.sqrt(dx*dx+dy*dy));dx,dy=-dy/m*width,dx/m*width
    local t=tip or 1
    local a,b,c,d=project(r,x-dx*t,y-dy*t,z),project(r,x+dx*t,y+dy*t,z),project(r,ex-dx,ey-dy,ez),project(r,ex+dx,ey+dy,ez)
    if a and b and c and d then setQuad(f,a,b,c,d) else f:Hide() end
end
local function shockRing(parent,width,r,g,b)
    local wave={sides=32,lines={}}
    for j=1,wave.sides do
        local edge=line(parent,width)
        edge:SetColorTexture(r,g,b,1)
        wave.lines[j]=edge
    end
    return wave
end
local function hideShock(wave)
    if not wave.active then return end
    for _,edge in ipairs(wave.lines) do edge:Hide() end
    wave.active=false
end
local function drawShock(r,front,echo,hit,t,atWall)
    local age=hit and t-hit.time
    if not age or age<0 or age>=1.55 then
        hideShock(front);hideShock(echo);return
    end
    local yaw=atWall and math.atan2(-hit.y,-hit.x)
    local spread=atWall and pi*.94
    -- Segment projection clips against the camera instead of dropping a whole ground quad.
    r:DrawRing(front,hit.x,hit.y,3+age*35,min(1,(1.55-age)*1.6),yaw,spread)
    if age>=.12 then
        r:DrawRing(echo,hit.x,hit.y,3+(age-.12)*33,min(.82,(1.55-age)*1.18),yaw,spread)
    else hideShock(echo) end
end
local function hideBeam(b)
    b.outer:Hide();b.core:Hide()
    for _,l in ipairs(b.marks) do l:Hide() end
    for _,l in ipairs(b.edges) do l:Hide() end
end
local function drawBeam(r,b,l,s)
    local aim=not l.reverse and s.phase=="Crystalline Sling: aim at a free wall"
    local warning=l.reverse and s.phase~="Crystalline Rebound: dodge"
    local pr,pg,pb=1,.63,.24
    if l.reverse then pr,pg,pb=.26,.73,1
    elseif l.own then
        pr,pg,pb=1,.25,.16
        if aim and s.slingConflict then pr,pg,pb=1,.05,.27 end
    end
    local own=l.own
    local x,y,ex,ey=l.x,l.y,l.ex,l.ey
    -- The crystal has already swept the floor behind it.
    if not aim and not warning then x,y=l.mx,l.my end
    local dx,dy=ex-x,ey-y
    local length=math.sqrt(dx*dx+dy*dy)
    if length<.1 then hideBeam(b);return end
    local ux,uy=dx/length,dy/length
    if aim then
        local raid=s.raid or {}
        local actor=own and s.player or raid[l.raider]
        local tx,ty=actor and actor.x or x,actor and actor.y or y
        local tz=actor and actor.z or 0
        b.outer:SetThickness(own and 9 or 4)
        b.core:SetThickness(own and 3.2 or 1.65)
        b.outer:SetColorTexture(pr*.60,pg*.50,pb*.52,own and .75 or .32)
        b.core:SetColorTexture(pr,pg,pb,own and 1 or .59)
        r:DrawWorldLine(b.outer,x,y,2.55,tx,ty,tz+1.23)
        r:DrawWorldLine(b.core,x,y,2.55,tx,ty,tz+1.23)
        local from=max(0,min(.96,((tx-x)*ux+(ty-y)*uy)/length))
        for i,k in ipairs(b.marks) do
            if own then
                local step=(1-from)/#b.marks
                local a,c=from+(i-1)*step,from+(i-.48)*step
                k:SetColorTexture(s.slingConflict and 1 or .62,s.slingConflict and .18 or .94,s.slingConflict and .27 or 1,.95)
                r:DrawWorldLine(k,x+dx*a,y+dy*a,.20,x+dx*c,y+dy*c,.20)
            else k:Hide() end
        end
        for _,e in ipairs(b.edges) do e:Hide() end
        return
    end
    -- Return warnings are dotted blue. An active lane has a bright centre
    -- and narrow edges at the same half-width as the projectile collision.
    b.outer:SetThickness(warning and 5 or own and 12 or 9)
    b.core:SetThickness(warning and 2 or own and 4 or 3)
    b.outer:SetColorTexture(pr*.61,pg*.64,pb*.71,warning and .64 or .62)
    b.core:SetColorTexture(l.reverse and .72 or 1,l.reverse and .93 or own and .67 or .88,l.reverse and 1 or own and .55 or .57,warning and .58 or .97)
    if warning then
        b.outer:Hide();b.core:Hide()
    else
        r:DrawWorldLine(b.outer,x,y,.13,ex,ey,.13)
        r:DrawWorldLine(b.core,x,y,.15,ex,ey,.15)
    end
    for i,k in ipairs(b.marks) do
        local f=.09+math.floor((i-1)/2)*.22
        local v=(i%2==1 and -1 or 1)
        local cx,cy=x+dx*f,y+dy*f
        local reach=warning and 1.0 or 1.35
        k:SetColorTexture(l.reverse and .61 or 1,l.reverse and .87 or .78,l.reverse and 1 or .55,warning and .72 or .93)
        r:DrawWorldLine(k,cx-ux*reach-uy*v*.85,cy-uy*reach+ux*v*.85,.19,cx+ux*reach*.4,cy+uy*reach*.4,.19)
    end
    for i,e in ipairs(b.edges) do
        if warning then e:Hide()
        else
            local side=(i==1 and -1 or 1)*1.35
            e:SetColorTexture(pr,pg,pb,own and .78 or .54)
            r:DrawWorldLine(e,x-uy*side,y+ux*side,.10,ex-uy*side,ey+ux*side,.10)
        end
    end
end
function R.New(renderer)
    serial=serial+1
    local self=setmetatable({renderer=renderer,prefix="EncounterLabAzhemoth"..serial.."_",actors={},walls={},shards={},
        orbs={},pools={},covers={},coverVeils={},cliffs={},beams={},raiders={},adds={},pursuers={},fx={},marked={},pursuit={},nextCheck=0},R)
    local ground,floorLayer,overlay=renderer.ground,renderer.floorFrame,renderer.overlay
    local ptr=R.SupportsWorldcoreAssets()
    self.worldcoreAssets=ptr
    self.boss=slot(self,"Boss",ptr and R.display.boss or R.retailDisplay,nil,ptr and 19.5 or 15.5)
    for i=1,2 do self.adds[i]=slot(self,"Add"..i,ptr and R.display.unbound or R.retailDisplay,nil,8.5) end
    for i=1,3 do self.pursuers[i]=slot(self,"Pursuer"..i,R.display.shardling,nil,3.8) end
    for i=1,9 do self.raiders[i]=slot(self,"Raid"..i,nil,nil,2.65,i) end
    local function formation(x,y,yaw,w,h,kind)
        local m={faces=mesh(floorLayer),x=x,y=y,t=yaw,w=w,height=h,palette=kind and gold or rock}
        self.walls[#self.walls+1]=m
        if ptr and kind then
            -- Both client-owned Worldcore Azerite formations are located in the PTR room tile.
            m.crystal=slot(self,"CaveAzerite"..#self.walls,nil,kind==1 and 7390226 or 7390222,h)
        end
    end
    -- Grouped banks of tall crystal spires, alternating with dark, bare rock.
    local banks={{346,309,25},{432,305,34},{412,272,18},{415,345,24},{379,357,16},{357,344,12}}
    for j,key in ipairs(banks) do
        local x,y=(key[1]-386)*1.161,(306-key[2])*1.161
        local a=math.atan2(y,x)
        for k=-2,2 do
            local yaw=a+k*.095
            local rad=A.Boundary(yaw)+(k%2==0 and 2.7 or -.6)
            formation(cos(yaw)*rad,sin(yaw)*rad,yaw+.25*k,3.8+1.3*(2-abs(k)),
                key[3]*(1-abs(k)*.23)+2*(k%2),1+(j+k)%2)
        end
        for k=-1,1 do
            local yaw=a+k*.107
            local rad=A.Boundary(yaw)-3.4
            formation(cos(yaw)*rad,sin(yaw)*rad,yaw+.31,1.1+k*.17,1.3+((j+k)%3)*.65,1+(j+k)%2)
        end
    end
    for i=1,26 do
        local a=2*pi*(i+.33)/26
        local rad=A.Boundary(a)+((i*7)%5)*.8
        formation(cos(a)*rad,sin(a)*rad,a-.4,2.4+(i*3%7)*.53,2.1+(i*7%11)*.72)
    end
    local points={}
    for i,q in ipairs(A.contour) do
        -- A shared corner at every band keeps wall segments attached when orbiting.
        local a=math.atan2(q[2],q[1])
        local ux,uy=cos(a),sin(a)
        local neck=i<=2 or (i>=11 and i<=13)
        local out=neck and 8 or 2.1+(i*7)%5
        points[i]={{q[1]+ux*.4,q[2]+uy*.4,-.14},
            {q[1]+ux*out,q[2]+uy*out,neck and 12 or 9+(i*9)%10},
            {q[1]+ux*(out-3),q[2]+uy*(out-3),neck and 27 or 23+(i*13)%14},
            {q[1]+ux*(out-8),q[2]+uy*(out-8),neck and 36 or 35+(i*17)%16}}
    end
    for i,a in ipairs(points) do
        local b=points[i%#points+1]
        for j=1,3 do
            local tex=quad(floorLayer,"ARTWORK","AzhemothCave.tga")
            local sx=(i%3)*.10
            tex:SetTexCoord(sx,1-(i%2)*.10,1-j/3,1-(j-1)/3)
            local shade=({.80,.93,.62})[j]*(.8+(i*7%6)*.035)
            tex:SetVertexColor(shade*1.04,shade,shade*.95,1)
            self.cliffs[#self.cliffs+1]={tex=tex,a=a[j+1],b=a[j],c=b[j+1],d=b[j]}
        end
    end
    self.tremors={}
    for i=1,6 do
        self.tremors[i]={shockRing(ground,7.2,1,.75,.30),shockRing(ground,3.8,.97,.94,.68)}
    end
    self.reboundRings={shockRing(ground,6.2,.46,.74,1),shockRing(ground,3.8,.67,.91,1)}
    for i=1,21 do
        self.shards[i]={body=mesh(ground),bloom=marker(ground,"AzhemothBloom.tga"),
            native=ptr and slot(self,"SlingCrystal"..i,nil,7390226,6.6) or nil,
            impact=ptr and slot(self,"CrystallineTremor"..i,nil,7658835,4.6) or nil,
            flash=marker(ground,"AzhemothBloom.tga"),
            occupied=quad(ground,"ARTWORK","AzhemothMark.tga"),
            beacon=marker(overlay,"AzhemothMark.tga")}
        local beam={outer=line(ground,8),core=line(ground,2.2),marks={},edges={line(ground,1.8),line(ground,1.8)}}
        for j=1,8 do beam.marks[j]=line(ground,2.2) end
        self.beams[i]=beam
    end
    for i=1,20 do
        self.pools[i]={danger=quad(ground,"BACKGROUND","AzhemothFissure.tga"),burn=quad(ground,"BACKGROUND","AzhemothBurn.tga")}
    end
    self.orbFootprints,self.orbTrails,self.orbHalos={},{},{}
    for i=1,25 do
        self.orbHalos[i]=marker(ground,"AzhemothBloom.tga")
        self.orbHalos[i]:SetBlendMode("ADD")
        self.orbHalos[i]:SetVertexColor(.65,.86,1)
        self.orbs[i]=marker(ground,"AzhemothOrb.tga")
        self.orbTrails[i]=line(ground,4.2)
        local ring=quad(ground,"ARTWORK","AzhemothMark.tga")
        ring:SetVertexColor(.35,.76,1,1);self.orbFootprints[i]=ring
    end
    self.orbBurst=marker(ground,"AzhemothBloom.tga")
    self.burnGlow=marker(ground,"AzhemothBloom.tga")
    self.burnGlow:SetBlendMode("ADD")
    self.burnGlow:SetVertexColor(1,.77,.24)
    self.landingMarker=quad(ground,"ARTWORK","AzhemothMark.tga")
    self.landingMarker:SetVertexColor(1,.72,.26,1)
    self.crustBurst,self.coverBorders,self.descentWave={},{},{}
    for i=1,2 do
        self.descentWave[i]=quad(ground,"OVERLAY","AzhemothMark.tga")
        self.descentWave[i]:SetVertexColor(i==1 and .57 or .84,i==1 and .82 or .49,1,1)
        self.coverBorders[i]={line(ground,3.8),line(ground,3.8),line(ground,3),line(ground,3)}
        self.covers[i]=mesh(ground)
        self.coverVeils[i]=quad(ground,"ARTWORK","AzhemothVeil.tga")
        self.crustBurst[i]=quad(ground,"OVERLAY","AzhemothBurst.tga")
        self.crustBurst[i]:SetVertexColor(.38,.77,1,1)

    end
    for i=1,3 do self.pursuit[i]=line(ground,1.7) end
    for i=1,4 do self.marked[i]=quad(ground,"ARTWORK","AzhemothMark.tga") end
    for i=1,3 do self.fx[i]=quad(ground,"ARTWORK","AzhemothBurst.tga") end
    self.fallback={}
    for i=1,9 do self.fallback[i]=mesh(ground) end
    self.bossGlow=marker(ground,"AzhemothBloom.tga")
    self.playerCue=marker(overlay,"AzhemothMark.tga")
    self.playerCue:SetVertexColor(1,.26,.18,1)
    self.aimPoint=quad(ground,"ARTWORK","AzhemothMark.tga")
    self.aimCross={line(ground,4),line(ground,4)}
    self.practiceTracer=line(ground,3.8)
    self.practiceGlow=marker(ground,"AzhemothBloom.tga")
    self.playerLabels={}
    self.addHealth={}
    for i=1,2 do
        self.addHealth[i]=overlay:CreateFontString(nil,"OVERLAY")
        EL.Theme.Font(self.addHealth[i],12,true);self.addHealth[i]:Hide()
    end
    return self
end
function R:Check(now)
    if now<self.nextCheck then return end
    self.nextCheck=now+.65
    for _,s in ipairs(self.actors) do
        if not s.ready and s.requested and s.actor:IsLoaded() then
            local _,_,bz,_,_,tz=EL.SceneAssets.ReadBounds(s.actor)
            if bz and tz and tz>bz then
                s.scale=s.desired/(tz-bz);s.z=-bz;s.actor:SetScale(s.scale);s.ready=true
            end
        end
    end
end
function R:Hide()
    if EL.WorldcoreCoop and EL.WorldcoreCoop.HideRaid then EL.WorldcoreCoop.HideRaid(self) end
    self.burnGlow:Hide()
    EL.WorldcoreArt.Hide(self)
    if self.shadow then self.shadow:Hide() end
    self.bossTime,self.bossState=nil,nil
    for _,s in ipairs(self.actors) do
        s.actor:Hide()
        if s.shadow then s.shadow:Hide() end
        if s.light then s.light:Hide() end
    end
    for _,s in ipairs(self.walls) do hidemesh(s.faces) end
    for _,v in ipairs(self.cliffs) do v.tex:Hide() end
    for _,v in ipairs(self.pursuit) do v:Hide() end
    for _,s in ipairs(self.shards) do hidemesh(s.body);s.bloom:Hide();s.flash:Hide();s.occupied:Hide();s.beacon:Hide() end
    for _,s in ipairs(self.beams) do hideBeam(s) end
    for _,rings in ipairs(self.tremors) do hideShock(rings[1]);hideShock(rings[2]) end
    hideShock(self.reboundRings[1]);hideShock(self.reboundRings[2])
    for _,s in ipairs(self.pools) do s.danger:Hide();s.burn:Hide() end
    for _,group in ipairs({self.orbs,self.orbFootprints,self.orbTrails,self.orbHalos,self.coverVeils,self.crustBurst,self.descentWave,self.fx,self.marked}) do
        for _,f in ipairs(group) do f:Hide() end
    end
    for _,group in ipairs(self.coverBorders) do for _,f in ipairs(group) do f:Hide() end end
    for _,group in ipairs({self.covers,self.fallback}) do for _,m in ipairs(group) do hidemesh(m) end end
    self.bossGlow:Hide();self.orbBurst:Hide();self.landingMarker:Hide();self.playerCue:Hide();self.aimPoint:Hide()
    for _,l in ipairs(self.aimCross) do l:Hide() end
    for _,h in ipairs(self.addHealth) do h:Hide() end
    for _,h in pairs(self.playerLabels) do h:Hide() end
    self.practiceTracer:Hide();self.practiceGlow:Hide()
end
function R:Destroy()
    self:Hide()
    for _,s in ipairs(self.actors) do s.actor:ClearModel() end
end
function R:Draw(r,s,playerPose,bossPose)
    self:Check(GetTime())
    local t=s.time or 0
    local paused=s.coopFrozen or s.status~="running"
    local speed=paused and 0 or s.playbackSpeed or s.speed or 1
    local p, b=s.player,s.boss
    local art=EL.WorldcoreArt.Update(self,"azhemoth",s,1,r)
    local center=playerPose or p
    EL.WorldcoreArt.Shadow(r,self,center.x,center.y,center.z or 0,1.65)
    local w=s.wallCrystals or {}
    local lines=s.lines or {}
    local active=s.status~="ready" and not s.defeated
    r.diagnostics.azhemothBossDisplay=self.boss.display
    r.diagnostics.azhemothNative=self.worldcoreAssets and self.boss.ready or false
    r.diagnostics.azhemothArt=self.worldcoreAssets and "12.2 PTR" or "Retail-safe"
    if art.reproject then
        local draw=EL.WorldcoreProjection.projected
        for _,v in ipairs(self.cliffs) do
            local a,b,c,d=v.a,v.b,v.c,v.d
            draw(r,v.tex,a[1],a[2],a[3],b[1],b[2],b[3],c[1],c[2],c[3],d[1],d[2],d[3])
        end
    end
    for _,m in ipairs(self.walls) do
        if m.crystal and pose(m.crystal,m.x,m.y,-.25,m.t+.25,0,1) then hidemesh(m.faces)
        else prism(r,m.faces,m.x,m.y,-.35,m.w,m.height,m.t+.25,m.palette,-2.1) end
    end
    local returning=s.phase=="Crystalline Rebound: dodge"
    local rebound=lines[1] and lines[1].reverse
    local fresh=s.wallImpact or {}
    for i,cr in ipairs(self.shards) do
        -- Landed crystals own the first slots until Rebound; new shots never move those slots.
        local old=w[i]
        local live=not old and not rebound and lines[i-#w]
        local moving=returning and lines[i]
        local h=moving or live or old
        local x,y,z
        if h then
            x,y,z=h.mx or h.x,h.my or h.y,moving and 1.2 or .05
            local yaw=pi*.21+i*.44
            local latest=false
            if old and not moving then
                for _,impact in ipairs(fresh) do
                    if impact.x==old.x and impact.y==old.y then latest=true;break end
                end
            end
            if old then
                if cr.native then cr.native.actor:Hide() end
                -- Landed protrusions keep their gold bodies between waves.
                -- Cyan bloom and the occupied marker distinguish older rounds.
                prism(r,cr.body,x,y,z,latest and 2.45 or 2.25,latest and 8.8 or 8.2,yaw,gold,latest and .38 or .29)
            elseif cr.native and pose(cr.native,x,y,z,yaw,0,speed) then hidemesh(cr.body)
            else prism(r,cr.body,x,y,z,2.16,7.3,yaw,gold,.42) end
            local warm=latest or not old
            cr.bloom:SetVertexColor(warm and 1 or .59,warm and .79 or .92,warm and .36 or 1)
            pin(r,cr.bloom,x,y,z+(warm and .65 or 1.6),warm and 7.8 or 6,warm and .72 or .42)
        else
            hidemesh(cr.body);cr.bloom:Hide()
            if cr.native then cr.native.actor:Hide() end
        end
        if old and not returning then
            local bad=s.conflictX==old.x and s.conflictY==old.y
            local red,green,blue=bad and 1 or .42,bad and .15 or .79,bad and .19 or 1
            cr.occupied:SetVertexColor(red,green,blue,1)
            cr.beacon:SetVertexColor(red,green,blue,1)
            floor(r,cr.occupied,old.x,old.y,2.8,bad and 1 or .82)
            pin(r,cr.beacon,old.x,old.y,8.9,1.75,1)
        else
            cr.occupied:Hide();cr.occupied.drawn=false;cr.beacon:Hide()
        end
        local impact=(s.wallImpact or {})[i]
        local age=impact and t-impact.time
        local rings=self.tremors[i]
        if rings then drawShock(r,rings[1],rings[2],impact,t,true) end
        if age and age>=0 and age<1.6 then
            local shown=false
            if cr.impact then
                if cr.impact.token~=impact.time then
                    cr.impact.token=impact.time
                    cr.impact.anim=nil
                end
                shown=pose(cr.impact,impact.x,impact.y,.03,0,0,speed)
            end
            if not shown then pin(r,cr.flash,impact.x,impact.y,.8,8,math.max(0,1-(t-impact.time)/1.6))
            else cr.flash:Hide() end
        else
            if cr.impact then cr.impact.actor:Hide() end
            cr.flash:Hide()
        end
        local beam,l=self.beams[i],lines[i]
        if l then drawBeam(r,beam,l,s) else hideBeam(beam) end
    end
    drawShock(r,self.reboundRings[1],self.reboundRings[2],s.reboundPulseFX,t,false)
    for i,e in ipairs(self.pools) do
        local h=(s.crust or {})[i]
        if h and s.burnStart then
            e.danger:Hide();e.danger.drawn=false
            floor(r,e.burn,h.x,h.y,A.PoolRadius(s,h),.85)
        elseif h then
            e.burn:Hide();e.burn.drawn=false;floor(r,e.danger,h.x,h.y,h.radius,.94)
        else e.danger:Hide();e.burn:Hide();e.danger.drawn=false;e.burn.drawn=false end
    end
    if s.burnActive then
        pin(r,self.burnGlow,p.x,p.y,1.35,4.2+.25*sin(t*6),.74)
    else self.burnGlow:Hide() end
    for i,o in ipairs(self.orbs) do
        local h=(s.orbs or {})[i]
        local footprint,trail,halo=self.orbFootprints[i],self.orbTrails[i],self.orbHalos[i]
        if h then
            local shimmer=.5+.5*sin(t*12+(h.dx+h.dy)*9)
            trail:SetColorTexture(.63+.15*shimmer,.82,.99,.32)
            r:DrawWorldLine(trail,h.x-h.dx*2.35,h.y-h.dy*2.35,1.72,h.x,h.y,1.78)
            pin(r,halo,h.x,h.y,1.78,6.9+shimmer*.95,.52+shimmer*.17)
            pin(r,o,h.x,h.y,1.78,2*A.orbRadius/.769,1)
            floor(r,footprint,h.x,h.y,A.orbRadius,.54)
        else o:Hide();footprint:Hide();trail:Hide();halo:Hide() end
    end
    local hit=s.orbImpact
    if hit and t-hit.time<.35 then pin(r,self.orbBurst,hit.x,hit.y,1.18,6,.86*(1-(t-hit.time)/.35))
    else self.orbBurst:Hide() end
    if s.descentPath then floor(r,self.landingMarker,0,0,6,.96)
    else self.landingMarker:Hide() end
    for i,slot in ipairs(self.adds) do
        local h=(s.adds or {})[i]
        local c
        for j,k in ipairs(s.cover or {}) do if (k.slot or j)==i then c=k;break end end
        local label,burst,borders=self.addHealth[i],self.crustBurst[i],self.coverBorders[i]
        label:Hide();burst:Hide()
        if not c then for _,f in ipairs(borders) do f:Hide() end end
        if h and not h.broken then
            if not pose(slot,h.x,h.y,0,h.angle,0,speed) then prism(r,self.covers[i],h.x,h.y,0,2.3,8.5,h.angle,blue,1.0)
            else hidemesh(self.covers[i]) end
            if h.nextBlast-t<2 then
                self.coverVeils[i]:SetVertexColor(.96,.41,.13,.8)
                local dx,dy=cos(h.angle)*A.blastLength,sin(h.angle)*A.blastLength
                local x,y=h.x+dx,h.y+dy
                strip(r,self.coverVeils[i],h.x,h.y,.05,x,y,.05,A.blastLength*A.blastSlope,0)
                for j=1,2 do
                    local side=j==1 and A.blastSlope or -A.blastSlope
                    borders[j]:SetColorTexture(1,.58,.21,.9)
                    r:DrawWorldLine(borders[j],h.x,h.y,.1,x-dy*side,y+dx*side,.1)
                end
            else self.coverVeils[i]:Hide() end
            local x,y=r:Project(h.x,h.y,9.3)
            if x and x>=0 and x<=r.width and y>=0 and y<=r.height then
                label:ClearAllPoints();label:SetPoint("BOTTOM",r.overlay,"BOTTOMLEFT",x,y)
                label:SetText(("Unbound Azerite %d%%"):format(math.ceil((h.health or 1)*100)));label:Show()
            end
        elseif c then
            local dx,dy,length=A.ShelterGeometry(c)
            local a=math.atan2(dy,dx)
            local age=max(0,t-(c.starts or t-1))
            local collapse=max(0,1-age/.65)
            if collapse>0 then
                pose(slot,c.x,c.y,-6.8*(1-collapse),a,0,speed)
                floor(r,burst,c.x,c.y,3.4+age*7,collapse)
            else slot.actor:Hide() end
            prism(r,self.covers[i],c.x,c.y,0,2.4,6.6-3.6*collapse,a,cyan,1)
            local safe=A.InShelter(p.x,p.y,c)
            self.coverVeils[i]:SetVertexColor(.76,.49,1,.98)
            local start=A.shelterStart
            local ax,ay,bx,by=c.x+dx*start,c.y+dy*start,c.x+dx*length,c.y+dy*length
            strip(r,self.coverVeils[i],ax,ay,.16,bx,by,.16,A.shelterHalf)
            for j=1,2 do
                local side=j==1 and A.shelterHalf or -A.shelterHalf
                local sx,sy=-dy*side,dx*side
                borders[j]:SetColorTexture(safe and .37 or .77,safe and 1 or .49,1,.94)
                r:DrawWorldLine(borders[j],ax+sx,ay+sy,.22,bx+sx,by+sy,.22)
                local rx,ry=ax+dx*1.1+sx*.48,ay+dy*1.1+sy*.48
                borders[j+2]:SetColorTexture(safe and .37 or .84,safe and 1 or .65,1,.94)
                r:DrawWorldLine(borders[j+2],rx,ry,.25,ax+dx*3.4,ay+dy*3.4,.25)
            end
            local x,y=r:Project(c.cx,c.cy,1.4)
            if x and x>=0 and x<=r.width and y>=0 and y<=r.height then
                label:ClearAllPoints();label:SetPoint("BOTTOM",r.overlay,"BOTTOMLEFT",x,y)
                local german=GetLocale and GetLocale()=="deDE"
                label:SetText(safe and (german and "GESCHÜTZT" or "IN COVER") or (german and "SCHUTZSTREIFEN" or "SHELTER"))
                label:Show()
            end
        else slot.actor:Hide();hidemesh(self.covers[i]);self.coverVeils[i]:Hide() end
    end
    for i,slot in ipairs(self.pursuers) do
        local h=(s.shardlings or {})[i]
        if h then
            local target=h.raider and (s.raid or {})[h.raider] or p
            local a=math.atan2(target.y-h.y,target.x-h.x)
            self.pursuit[i]:SetColorTexture(.98,.28,.84,h.raider and .40 or .84)
            r:DrawWorldLine(self.pursuit[i],h.x,h.y,1.45,target.x,target.y,1.25)
            if not pose(slot,h.x,h.y,0,a,5,speed) then prism(r,self.fallback[i+6],h.x,h.y,0,.7,2.6,a,cyan,.3)
            else hidemesh(self.fallback[i+6]) end
        else slot.actor:Hide();hidemesh(self.fallback[i+6]);self.pursuit[i]:Hide() end
    end
    if EL.WorldcoreCoop and EL.WorldcoreCoop.DrawRaid then
        EL.WorldcoreCoop.DrawRaid(self,active and s or nil,1,math.min(#self.raiders,#(s.raid or {})),r)
    end
    for i,n in ipairs(self.raiders) do
        local bot=(s.raid or {})[i]
        if EL.WorldcoreCoop then bot=EL.WorldcoreCoop.Actor(s,bot,i) end
        local label=self.playerLabels[i]
        if label then label:Hide() end
        if active and bot and bot.coop then
            local x,y=r:Project(bot.x,bot.y,(bot.z or 0)+3.3)
            if x and x>=0 and x<=r.width and y>=0 and y<=r.height then
                if not label then
                    label=r.overlay:CreateFontString(nil,"OVERLAY")
                    EL.Theme.Font(label,12,true);self.playerLabels[i]=label
                end
                label:ClearAllPoints();label:SetPoint("BOTTOM",r.overlay,"BOTTOMLEFT",x,y)
                label:SetText(bot.label);label:Show()
            end
        end
        if active and bot then
            EL.WorldcoreArt.Shadow(r,n,bot.x,bot.y,bot.z or 0,1.55)
            pose(n,bot.x,bot.y,bot.z or 0,bot.yaw,EL.WorldcoreArt.RaidPose(art,i,bot.moving),speed)
        else
            n.actor:Hide()
            if n.shadow then n.shadow:Hide() end
        end
    end
    if b and not s.defeated then
        local body=bossPose or b
        local bx,by,bz=body.x or 0,body.y or 0,body.z or 0
        local tank=s.ranged and s.raid and s.raid[s.tank] or p
        local byaw=math.atan2(tank.y-by,tank.x-bx)
        EL.WorldcoreArt.Shadow(r,self.boss,bx,by,bz,self.boss.desired*.38)
        EL.WorldcoreArt.Backlight(r,self.boss,art,bx,by,bz,self.boss.desired)
        if self.bossState~=s or not self.bossTime or t<self.bossTime then
            self.walking=false
        elseif t>self.bossTime then
            local dx,dy,dt=bx-self.bossX,by-self.bossY,t-self.bossTime
            self.walking=dx*dx+dy*dy>(dt*.82)^2
        end
        self.bossX,self.bossY,self.bossTime,self.bossState=bx,by,t,s
        local move=self.walking and 5 or art.cast or 0
        if s.aerial then move=0 elseif s.phase=="Crystalline Sling: aim at a free wall" then move=125 end
        if pose(self.boss,bx,by,bz,byaw,move,speed) then
            for i=1,6 do hidemesh(self.fallback[i]) end
        else
            prism(r,self.fallback[1],bx,by,bz+.1,3.0,12.5,byaw,rock,.95)
            for i=2,6 do
                local a=byaw+i*2*pi/5
                prism(r,self.fallback[i],bx+cos(a)*1.8,by+sin(a)*1.8,bz+4.0,1.4,8+i*.77,a,blue,cos(a)*1.7)
            end
        end
        pin(r,self.bossGlow,bx,by,bz+8,15.2,s.aerial and .78 or .26)
    else
        self.bossTime=nil
        if self.boss.shadow then self.boss.shadow:Hide() end
        if self.boss.light then self.boss.light:Hide() end
        self.boss.actor:Hide();self.bossGlow:Hide()
        for i=1,6 do hidemesh(self.fallback[i]) end
    end
    for i,f in ipairs(self.marked) do
        local key=s.spike
        local own=key and key.own
        local assignment=key and key.others and key.others[own and i-1 or i]
        local h=key and (own and i==1 and p or assignment and (s.raid or {})[assignment.raider])
        if h then
            if own and i==1 then
                local placement=A.SpikePlacement(s)
                if placement=="overlap" then f:SetVertexColor(1,.24,.14,1)
                elseif placement=="inside" then f:SetVertexColor(1,.72,.24,1)
                else f:SetVertexColor(.38,1,.63,1) end
            else f:SetVertexColor(.35,.68,1,1) end
            floor(r,f,h.x,h.y,key.radius or 8,.78)
        else f:Hide();f.drawn=false end
    end
    local aim=lines[1] and lines[1].own and s.phase=="Crystalline Sling: aim at a free wall"
    if aim then
        pin(r,self.playerCue,p.x,p.y,(p.z or 0)+3.6,.9,.82)
        local bad=s.slingConflict~=nil
        local x,y=lines[1].ex,lines[1].ey
        self.aimPoint:SetVertexColor(bad and 1 or .4,bad and .18 or 1,bad and .22 or .63,1)
        floor(r,self.aimPoint,x,y,2.65,.96)
        if bad then
            x,y=s.conflictX or x,s.conflictY or y
            for i,l in ipairs(self.aimCross) do
                local d=i==1 and 2.4 or -2.4
                l:SetColorTexture(1,.16,.22,1)
                r:DrawWorldLine(l,x-2.4,y-d,.24,x+2.4,y+d,.24)
            end
        else for _,l in ipairs(self.aimCross) do l:Hide() end end
    else
        self.playerCue:Hide();self.aimPoint:Hide();self.aimPoint.drawn=false
        for _,l in ipairs(self.aimCross) do l:Hide() end
    end
    local shot=s.practiceShot
    local age=shot and t-shot.time
    if not s.melee and age and age>=0 and age<.30 then
        local f=min(1,age/.14)
        local a=max(0,f-.48)
        local dx,dy,dz=shot.ex-shot.x,shot.ey-shot.y,shot.ez-shot.z
        local u,v,w=shot.x+dx*f,shot.y+dy*f,shot.z+dz*f
        self.practiceTracer:SetColorTexture(shot.buff and 1 or .42,shot.buff and .77 or .83,shot.buff and .27 or 1,1-age/.30)
        r:DrawWorldLine(self.practiceTracer,shot.x+dx*a,shot.y+dy*a,shot.z+dz*a,u,v,w)
        pin(r,self.practiceGlow,u,v,w,shot.buff and 3.6 or 2.4,.84*(1-age/.30))
    else self.practiceTracer:Hide();self.practiceGlow:Hide() end
    for i,f in ipairs(self.descentWave) do
        local h=s.descentFX
        local age=h and t-h.time-(i-1)*.18
        if age and age>=0 and age<1 then
            floor(r,f,h.x,h.y,4+age*(i==1 and 55 or 42),.9*(1-age))
        else f:Hide() end
    end
    for i,f in ipairs(self.fx) do
        local h=({s.stompFX,s.spikeFX,s.descentFX})[i]
        local age=h and t-h.time or 4
        if h and age>=0 and age<1 then
            f:SetVertexColor(i==3 and .54 or 1,i==3 and .78 or .68,i==3 and 1 or .17,1)
            floor(r,f,h.x,h.y,(i==3 and 20 or 9)*(.28+age),.85*(1-age))
        else f:Hide();f.drawn=false end
    end
end
