local _,EL=...
local S={};S.__index=S;EL.VixilathScene=S
setmetatable(S,{__index=EL.Renderer})
local F,G=EL.VixilathFight,EL.WorldcoreProjection
local scale=F.scale
local sin,cos,pi,sqrt,min,max=math.sin,math.cos,math.pi,math.sqrt,math.min,math.max
local serial=0
local shade={blue={.35,.69,1,.95},gold={1,.73,.31,.93},purple={.57,.20,.95,.98},
 danger={1,.31,.50,1},green={.46,1,.78,.94},tank={1,.65,.37},healer={.55,.93,.69},ranged={.75,.82,.97}}
local function quad(self,i,x,y,z,u,v,w,X,Y,Z,U,V,W,c,art)
 local t=self.geom[i]
 if not t then t=G.quad(self.ground);self.geom[i]=t end
 if art then
  t:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..art)
  if art=="ArchaedasMetal.tga" then
   local v=c[1]>c[3] and .50 or 0
   t:SetTexCoord(.006,.493,v+.006,v+.493)
  else t:SetTexCoord(0,1,0,1) end
  t:SetVertexColor(c[1],c[2],c[3],c[4] or 1)
 else
  t:SetColorTexture(c[1],c[2],c[3],c[4] or 1);t:SetVertexColor(1,1,1,1)
 end
 return G.projected(self,t,x*scale,y*scale,z,u*scale,v*scale,w,X*scale,Y*scale,Z,U*scale,V*scale,W)
end
local function box(self,x,y,w,d,h,base,c)
 local a,b,u,v=x-w/2,x+w/2,y-d/2,y+d/2
 -- Coordinates precede the per-face color; never expose a new ModelScene.
 local function q(f,x,y,z,X,Y,Z,u,v,w,U,V,W)
  self.geomN=self.geomN+1
  quad(self,self.geomN,x,y,z,X,Y,Z,u,v,w,U,V,W,{c[1]*f,c[2]*f,c[3]*f,c[4] or 1})
 end
 q(.64,a,v,h,a,v,base,b,v,h,b,v,base)
 q(.72,a,u,h,a,u,base,a,v,h,a,v,base)
 q(.74,b,v,h,b,v,base,b,u,h,b,u,base)
 q(.86,b,u,h,b,u,base,a,u,h,a,u,base)
 q(1,a,v,h,a,u,h,b,v,h,b,u,h)
end
local function lathe(self,x,y,from,to,r0,r1,c,vertical)
 for j=1,12 do
  local a,b=(j-1)*pi/6,j*pi/6
  local light=.71+.26*cos(a+.25)
  self.geomN=self.geomN+1
  local color={light*c[1],light*c[2],light*c[3],1}
  if vertical then
   quad(self,self.geomN,x+cos(a)*r1,y+sin(a)*r1,to,
    x+cos(a)*r0,y+sin(a)*r0,from,x+cos(b)*r1,y+sin(b)*r1,to,
    x+cos(b)*r0,y+sin(b)*r0,from,color,"ArchaedasMetal.tga")
  else
   quad(self,self.geomN,x+cos(a)*r1/scale,y+to,3.0+sin(a)*r1,
    x+cos(a)*r0/scale,y+from,3.0+sin(a)*r0,
    x+cos(b)*r1/scale,y+to,3.0+sin(b)*r1,
    x+cos(b)*r0/scale,y+from,3.0+sin(b)*r0,color,"ArchaedasMetal.tga")
  end
 end
end
local function line(self,a,b,c,w,z,Z)
 self.lineN=self.lineN+1
 local o=self.lines[self.lineN]
 if not o then o=G.line(self.overlay);self.lines[self.lineN]=o end
 G.wave(self,o,a.x*scale,a.y*scale,z or .14,b.x*scale,b.y*scale,Z or z or .14,w,c[1],c[2],c[3],c[4])
end
local function ring(self,x,y,r,c,w)
 self.ringN=self.ringN+1
 local o=self.rings[self.ringN]
 if not o then o=G.ringPool(self.ground);self.rings[self.ringN]=o end
 G.ring(self,o,x*scale,y*scale,r*scale,w,c)
end
local function patch(self,x,y,r,c,art)
 self.patchN=self.patchN+1
 local o=self.patches[self.patchN]
 if not o then o=G.surface(self.ground,"ArchaedasRune.tga");self.patches[self.patchN]=o end
 for _,p in ipairs({o.tex,o.split[1],o.split[2]}) do
  p:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..(art or "ArchaedasRune.tga"));p:SetVertexColor(c[1],c[2],c[3],c[4])
 end
 G.groundPatch(self,o,(x-r)*scale,(y-r)*scale,(x+r)*scale,(y+r)*scale,.09)
end
local function label(self,i,x,y,z,text,c)
 local o=self.labels[i]
 if not o then
  o=self.overlay:CreateFontString(nil,"OVERLAY");EL.Theme.Font(o,12,true);self.labels[i]=o
 end
 G.label(self,o,x*scale,y*scale,z,text,c[1],c[2],c[3])
end
local function sprite(self,x,y,z,size,c,art)
 self.sparkN=self.sparkN+1
 local o=self.sparks[self.sparkN]
 if not o then o=G.quad(self.overlay,nil,"ADD");self.sparks[self.sparkN]=o end
 o:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..(art or "AzhemothBloom.tga"))
 o:SetVertexColor(c[1],c[2],c[3],1);G.pin(self,o,x*scale,y*scale,z,size,c[4])
end
function S.New(board)
 serial=serial+1
 local self=setmetatable({board=board,ptr=G.displayStatus(),name="ELVIX_"..serial.."_",near=.1,diagnostics={},
  tiles={},geom={},lines={},rings={},sparks={},labels={},patches={},raid={}},S)
 self.floorLayer=G.layer(board,1);self.ground=G.layer(board,2)
 self.frame=G.layer(board,3,"ModelScene");self.overlay=G.layer(board,4)
 local f=self.frame
 f:SetCameraNearClip(.1);f:SetCameraFarClip(500);f:SetAllowOverlappedModels(true)
 f:SetLightAmbientColor(.66,.67,.73);f:SetLightDiffuseColor(.93,.79,.54)
 f:SetLightDirection(-.51,-.42,-.75);f:SetLightVisible(true)
 for j=0,11 do for i=0,5 do
  local p=G.surface(self.floorLayer,"VixilathBridge.tga")
  p.u,p.u2,p.v,p.v2=i/6,(i+1)/6,1-(j+1)/12,1-j/12
  p.x,p.y=-.53*scale+i*1.06*scale/6,-1.08*scale+j*2.03*scale/12
  self.tiles[#self.tiles+1]=p
 end end
 self.boss=G.actor(self,"Boss",{145383,18.8})
 self.player=G.actor(self,"Player",nil,true)
 for i=1,10 do self.raid[i]=G.actor(self,"Raid"..i,nil,true) end
 return self
end
function S:Hide()
 self.frame:Hide();self.floorLayer:Hide();self.ground:Hide();self.overlay:Hide();self.active=false
end
local function structure(self,s)
 for _,p in ipairs(self.tiles) do G.groundPatch(self,p,p.x,p.y,p.x+1.06*scale/6,p.y+2.03*scale/12,.01) end
 for j=1,2 do
  local side=j==1 and -1 or 1
  for i=1,10 do
   local y=-.99+(i-1)*.19
   box(self,.527*side,y,.045,.17,.29,-.3,{.62,.47,.27})
   if i%2==0 then
    lathe(self,.60*side,y,-1.4,1.3,.072,.053,{.85,.69,.49},true)
    lathe(self,.60*side,y,1.3,8.6,.053,.041,{.53,.70,.80},true)
    lathe(self,.60*side,y,8.6,9.2,.041,.053,{.84,.68,.44},true)
   end
  end
  local c=s.cannons[j]
  local hot=c.mode=="primed" and {1,.48,.10,.9} or c.mode=="loaded" and shade.green or {.64,.47,.31,.85}
  -- Large, round armored deck plates, with inset warm-white emitter segments.
  lathe(self,c.x,c.y,.025,.13,.177,.169,{.82,.60,.29},true)
  lathe(self,c.x,c.y,.13,.32,.161,.135,{.48,.33,.23},true)
  for n=1,8 do
   local a=n*pi/4
   sprite(self,c.x+cos(a)*.143,c.y+sin(a)*.143,.30,.87,{1,.77,.30,.83})
  end
  lathe(self,c.x,c.y,.29,.88,.112,.087,{.90,.69,.43},true)
  lathe(self,c.x,c.y,.74,1.13,.087,.064,{.88,.71,.43},true)
  lathe(self,c.x,c.y,1.13,2.63,.060,.042,{.98,.72,.43},true)
  lathe(self,c.x,c.y,-.052,.098,1.93,1.41,{.93,.74,.51},false)
  lathe(self,c.x,c.y,.098,.157,1.41,1.79,{.96,.72,.43},false)
  lathe(self,c.x,c.y,.154,.172,1.79,1.55,{.70,.52,.33},false)
  sprite(self,c.x,c.y+.174,2.99,2.4,{1,.79,.35,.95})
  ring(self,c.x,c.y,.10,hot,3.0)
  sprite(self,c.x,c.y+.145,3.04,3.2,hot)
  label(self,j,c.x,c.y,4.25,("CANNON %d / %s"):format(j,c.mode:upper()),hot)
  box(self,c.crate.x,c.crate.y,.135,.11,1.57,.02,{.51,.36,.20})
  box(self,c.crate.x,c.crate.y,.148,.118,1.91,1.49,{.77,.58,.31})
  if c.cache then
   ring(self,c.crate.x,c.crate.y,.105,shade.blue,3.2)
   sprite(self,c.crate.x,c.crate.y,2.2,4.7,shade.blue)
   label(self,j+2,c.crate.x,c.crate.y,3.6,"MUNITIONS",shade.blue)
  elseif self.labels[j+2] then self.labels[j+2]:Hide() end
  if c.flash and s.time-c.flash<1.0 then
   if c.previous=="amp" then
    local fade=1-(s.time-c.flash)
    line(self,c,s.boss,{.31,.67,1,.54*fade},12,3,4)
    line(self,c,s.boss,{.91,.98,1,fade},4,3,4)
   end
   sprite(self,c.x,c.y+.14,3.3,6.5,hot,"AzhemothBurst.tga")
  end
 end
end
-- Umbral Formations are fans of narrow dark blades. The footprint stays on the
-- exact touch radius; the low outward blades do not extend beyond the blue ring.
local bladeShape={
 {angle=.28, reach=.55, spread=.31, height=6.4},
 {angle=2.12,reach=.78, spread=.24, height=4.8},
 {angle=4.21,reach=.70, spread=.22, height=3.65},
}
local function crystal(self,o,t)
 local facing=o.at*.13
 local glow=.65+.26*(.5+.5*sin((t-o.at)*7+o.at))
 for i,blade in ipairs(bladeShape) do
  local a=facing+blade.angle
  local dx,dy=cos(a),sin(a)
  local reach=o.r*blade.reach
  local wing=o.r*blade.spread
  local tip={x=o.x+dx*reach,y=o.y+dy*reach}
  local left={x=o.x-dy*wing,y=o.y+dx*wing}
  local right={x=o.x+dy*wing,y=o.y-dx*wing}
  local heel={x=o.x-dx*o.r*.22,y=o.y-dy*o.r*.22}
  local middle={x=o.x+dx*reach*.33,y=o.y+dy*reach*.33}
  self.geomN=self.geomN+1
  quad(self,self.geomN,tip.x,tip.y,blade.height,right.x,right.y,.10,
   middle.x,middle.y,blade.height*.27,heel.x,heel.y,.10,{.015,.043,.115,1})
  self.geomN=self.geomN+1
  quad(self,self.geomN,tip.x,tip.y,blade.height,heel.x,heel.y,.10,
   middle.x,middle.y,blade.height*.27,left.x,left.y,.10,{.027,.082,.24,1})
  line(self,tip,left,{.17,.73,1,glow},1.7,blade.height,.10)
  line(self,tip,middle,{.46,.86,1,glow},1.5,blade.height,blade.height*.27)
  if i==1 then sprite(self,tip.x,tip.y,blade.height,1.3,{.22,.75,1,glow*.52}) end
 end
 local pulse=(t-o.at)%3/3
 ring(self,o.x,o.y,o.r,{.17,.60,1,.96},3)
 ring(self,o.x,o.y,o.r+.017*pulse,{.20,.69,1,.52*(1-pulse)},1.6)
end
local function domeShape(self,o,outer)
 ring(self,o.x,o.y,o.r,outer and shade.gold or {1,.65,.18,.66},outer and 4 or 2)
 patch(self,o.x,o.y,o.r,{1,.67,.22,outer and .57 or .31})
 if outer then
  -- Rounded translucent shell, not a hollow frustum. The footprint still
  -- matches the simulation's soak radius exactly.
  for row=1,3 do
   local lo=(row-1)*pi/6
   local hi=min(pi/2-.012,row*pi/6)
   local r0,r1=cos(lo)*o.r,cos(hi)*o.r
   local z0,z1=.10+sin(lo)*7.5,.10+sin(hi)*7.5
   for i=1,24 do
    local a,b=(i-1)*pi/12,i*pi/12
    self.geomN=self.geomN+1
    quad(self,self.geomN,o.x+cos(a)*r1,o.y+sin(a)*r1,z1,o.x+cos(a)*r0,o.y+sin(a)*r0,z0,
         o.x+cos(b)*r1,o.y+sin(b)*r1,z1,o.x+cos(b)*r0,o.y+sin(b)*r0,z0,{1,.75,.30,.10+row*.023})
   end
  end
 end
end
function S:Draw(s,camera,paused)
 if not s or self.board:GetWidth()<40 or self.board:GetHeight()<40 then self:Hide();return false end
 self.frame:Show()
 local p=s.player
 local cfg=self.cfg or {};self.cfg=cfg
 cfg.yaw=camera.renderYaw or camera.yaw or p.yaw;cfg.pitch=camera.pitch or .54;cfg.distance=camera.distance or 43
 cfg.targetX,cfg.targetY,cfg.targetZ=p.x*scale,p.y*scale,(p.z or 0)+1.4
 if not self:ConfigureCamera(cfg,{x=p.x*scale,y=p.y*scale,z=p.z or 0}) then self:Hide();return false end
 self.floorLayer:Show();self.ground:Show();self.overlay:Show();self.active=true
 self.actorTime,self.actorPaused=s.time,paused
 if self.actorState~=s or s.time<(self.actorLast or 0) then self.actorEpoch=(self.actorEpoch or 0)+1 end
 self.actorState,self.actorLast=s,s.time
 self.geomN,self.lineN,self.ringN,self.patchN,self.sparkN=0,0,0,0,0
 structure(self,s)
 for _,o in ipairs(s.crystals) do
  if not o.dead then crystal(self,o,s.time)
  elseif s.time-o.shatter<.49 then sprite(self,o.x,o.y,1.75,6,shade.purple,"AzhemothBurst.tga") end
 end
 for _,o in ipairs(s.pools) do
  patch(self,o.x,o.y,o.r,{.26,.12,.87,.96},"ArchaedasVoid.tga")
  ring(self,o.x,o.y,o.r,{.31,.30,1,.82},3.3)
 end
 for _,m in ipairs(s.marks) do
  local a=m.target
  ring(self,a.x,a.y,F.eruptionRadius,m.own and shade.gold or shade.purple,m.own and 4 or 2)
  if m.own then ring(self,m.spot.x,m.spot.y,.05,shade.green,2.8) end
 end
 if s.tankSlam and s.time<s.tankSlam.ends then ring(self,s.tankSlam.x,s.tankSlam.y,.11,shade.danger,4) end
 if s.soak then
  ring(self,s.soak.x,s.soak.y,s.soak.r,shade.blue,4)
  patch(self,s.soak.x,s.soak.y,s.soak.r,{.26,.62,1,.58})
  sprite(self,s.soak.x,s.soak.y,4+max(0,s.soak.ends-s.time),5,shade.blue,"KethrezarOrb.tga")
 end
 if s.dome then domeShape(self,s.dome,true) end
 if s.playerAimPreview then local aim=s.previewDomeAim or s.domeAim;domeShape(self,{x=aim.x,y=aim.y,r=.225},false) end
 local warn
 for _,e in ipairs(s.events) do if e.key=="beam" and e.at-s.time<=8 and e.at>s.time then warn=true end end
 if s.beam or warn then
  local x=s.beam and s.beam.x or s.boss.x
  local left,right=x-F.omegaHalf,x+F.omegaHalf
  local a,b={x=left,y=s.boss.y},{x=left,y=F.bridge.rear}
  local C,D={x=right,y=s.boss.y},{x=right,y=F.bridge.rear}
  line(self,a,b,shade.blue,5);line(self,C,D,shade.blue,5)
  if s.beam then
   self.geomN=self.geomN+1
   quad(self,self.geomN,left,s.boss.y,6.4,left,b.y,.22,right,s.boss.y,6.4,right,b.y,.22,
    {.37,.65,1,.90},"ArchaedasCharge.tga")
   for j=-3,3 do line(self,{x=x,y=s.boss.y},{x=x+j*.020,y=-1.07},{.14,.55,1,.60},10,7,.5) end
   line(self,{x=x,y=s.boss.y},{x=x,y=-1.07},{.27,.85,1,.96},15,7,.5)
   line(self,{x=x,y=s.boss.y},{x=x,y=-1.07},{.86,.99,1,.99},6.0,7,.5)
   sprite(self,x,s.boss.y,7.1,11,{.45,.88,1,1})
   sprite(self,x,s.boss.y,7.1,5,{.85,.98,1,1})
  end
 end
 for _,a in ipairs(s.adds) do
  if a.hp>0 then
   local c=a.kind=="wing" and shade.purple or shade.blue
   sprite(self,a.x,a.y,a.z+.98,a.kind=="wing" and 5.0 or 2.5,c,"KethrezarRift.tga")
   if a.ends and a.aim then
    local leap=a.cast=="leap"
    local aimed=(leap or a.cast=="spit") and a.target or a.aim
    local owned=leap and a.selfControl or a.cast=="force" and a.target==p or a.cast=="spit" and a.selfKick
    local color=leap and shade.gold or a.cast=="spit" and shade.green or shade.purple
    line(self,a,aimed,color,owned and 4 or 2,leap and .28 or 3,.24)
    if owned then ring(self,aimed.x,aimed.y,.07,color,2.1) end
   end
  end
 end
 local b=s.boss
 G.figure(self,self.boss,b.x*scale,b.y*scale,0,-pi/2,false,shade.blue,nil,"boss")
 ring(self,b.x,b.y,.14,shade.danger,2.2)
 for _,o in ipairs(s.darkForce) do
  sprite(self,o.x,o.y,.65,2.9,{.65,.24,.99,.97},"KethrezarVoidOrb.tga")
  line(self,{x=o.x-o.dx*.085,y=o.y-o.dy*.085},o,shade.purple,3,.65,.65)
 end
 if not s.melee and s.shotAt and s.time-s.shotAt<.19 then
  line(self,p,s.shotTarget or b,shade.blue,4,1.7,s.shotTarget~=b and 3 or 5.4)
 end
 if s.ampUntil>s.time then sprite(self,b.x,b.y,6.4,8.4,{1,.70,.23,.48}) end
 if EL.WorldcoreCoop and EL.WorldcoreCoop.DrawRaid then EL.WorldcoreCoop.DrawRaid(self,s,scale,#s.raid) end
 for i,a in ipairs(s.raid) do
  a=EL.WorldcoreCoop and EL.WorldcoreCoop.Actor(s,a,i) or a
  local c=shade[a.role]
  G.figure(self,self.raid[i],a.x*scale,a.y*scale,a.z or 0,a.yaw,a.moving,c,a.coop and a.label or i<=2 and ("TANK %d"):format(i) or nil,i)
  if a.ammo then sprite(self,a.x,a.y,2.2,3.2,shade.gold,"KethrezarOrb.tga") end
 end
 G.figure(self,self.player,p.x*scale,p.y*scale,p.z or 0,p.displayYaw or p.yaw,p.moving,shade.gold,"YOU","player")
 ring(self,p.x,p.y,.056,F.InFrontal(s,p) and shade.danger or p.destabilize>s.time and shade.green or shade.gold,2.3)
 if p.ammo then sprite(self,p.x,p.y,2.35,4,shade.gold,"KethrezarOrb.tga") end
 for i=self.geomN+1,#self.geom do self.geom[i]:Hide() end
 for i=self.lineN+1,#self.lines do self.lines[i]:Hide() end
 for i=self.ringN+1,#self.rings do G.hideRing(self.rings[i]) end
 for i=self.patchN+1,#self.patches do G.hideSurface(self.patches[i]) end
 for i=self.sparkN+1,#self.sparks do self.sparks[i]:Hide() end
 return true
end
