local _,EL=...
local S={};S.__index=S;EL.OracleScene=S
setmetatable(S,{__index=EL.Renderer})
local F,G=EL.OracleFight,EL.WorldcoreProjection
local scale=F.scale
local sin,cos,pi,sqrt,min,max=math.sin,math.cos,math.pi,math.sqrt,math.min,math.max
local serial=0
local C={gold={1,.72,.35,.97},blue={.37,.72,1,.97},cyan={.47,.91,1,.98},violet={.62,.29,1,.96},
 warn={1,.37,.62,.97},green={.57,1,.82,.92},tank={1,.65,.38},healer={.60,.91,.72},ranged={.78,.83,.97}}
local function ring(self,x,y,r,c,width)
 self.ringN=self.ringN+1
 local n=self.ringN
 local p=self.rings[n]
 if not p then p=G.ringPool(self.ground);self.rings[n]=p end
 G.ring(self,p,x*scale,y*scale,r*scale,width,c)
end
local function disc(self,x,y,r,c,art)
 self.discN=self.discN+1
 local n=self.discN
 local o=self.discs[n]
 if not o then o=G.surface(self.ground,"ArchaedasRune.tga");self.discs[n]=o end
 for _,p in ipairs({o.tex,o.split[1],o.split[2]}) do
  p:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..(art or "ArchaedasRune.tga"));p:SetVertexColor(c[1],c[2],c[3],c[4])
 end
 G.groundPatch(self,o,(x-r)*scale,(y-r)*scale,(x+r)*scale,(y+r)*scale,.09)
end
local function beam(self,a,b,c,width,z,Z)
 self.lineN=self.lineN+1
 local l=self.lines[self.lineN]
 if not l then l=G.line(self.overlay);self.lines[self.lineN]=l end
 G.wave(self,l,a.x*scale,a.y*scale,z or .12,b.x*scale,b.y*scale,Z or z or .12,width,c[1],c[2],c[3],c[4])
end
local function sparkle(self,x,y,z,size,c,art)
 self.sparkN=self.sparkN+1
 local p=self.sparks[self.sparkN]
 if not p then p=G.quad(self.overlay,nil,"ADD");self.sparks[self.sparkN]=p end
 p:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..(art or "AzhemothBloom.tga"))
 p:SetVertexColor(c[1],c[2],c[3],1);G.pin(self,p,x*scale,y*scale,z,size,c[4])
end
local function words(self,i,x,y,z,str,c)
 local p=self.labels[i]
 if not p then
  p=self.overlay:CreateFontString(nil,"OVERLAY");EL.Theme.Font(p,12,true);self.labels[i]=p
 end
 G.label(self,p,x*scale,y*scale,z,str,c[1],c[2],c[3])
end
function S.New(board)
 serial=serial+1
 local self=setmetatable({board=board,ptr=G.displayStatus(),name="ELORC_"..serial.."_",near=.1,diagnostics={},
  tiles={},bands={},sectors={},rings={},discs={},sparks={},lines={},labels={},raid={},adds={}},S)
 self.floorLayer=G.layer(board,1);self.ground=G.layer(board,2)
 self.frame=G.layer(board,3,"ModelScene");self.overlay=G.layer(board,4)
 local f=self.frame
 f:SetCameraNearClip(.1);f:SetCameraFarClip(460);f:SetAllowOverlappedModels(true)
 f:SetLightAmbientColor(.58,.62,.85);f:SetLightDiffuseColor(.71,.74,1)
 f:SetLightDirection(-.51,-.42,-.75);f:SetLightVisible(true)
 for y=0,7 do for x=0,7 do
  local t=G.surface(self.floorLayer,"OracleFloor.tga")
  t.u,t.u2,t.v,t.v2=x/8,(x+1)/8,1-(y+1)/8,1-y/8
  t.x,t.y=(-1+x/4)*scale,(-1+y/4)*scale
  self.tiles[#self.tiles+1]=t
 end end
 for i=1,36 do
  local a={lip=G.quad(self.floorLayer),edge=G.quad(self.floorLayer,"ArchaedasMetal.tga"),
           wall=G.quad(self.floorLayer,"ArchaedasMetal.tga"),accent=G.quad(self.floorLayer),
           skirting=G.quad(self.floorLayer,"ArchaedasMetal.tga"),cornice=G.quad(self.floorLayer,"ArchaedasMetal.tga"),
           inset=G.quad(self.floorLayer,"ArchaedasMetal.tga")}
  a.edge:SetTexCoord(.006,.493,.506,.993);a.wall:SetTexCoord(.006,.493,.006,.492)
  a.skirting:SetTexCoord(.006,.493,.506,.993);a.cornice:SetTexCoord(.006,.493,.506,.993)
  a.inset:SetTexCoord(.506,.993,.006,.493)
  self.bands[i]=a
 end
 self.bosses={G.actor(self,"Contained",{146703,14.7}),G.actor(self,"Turalyon",{141146,7.9}),G.actor(self,"Arator",{147070,7.5}),G.actor(self,"Released",{146703,14.7})}
 self.player=G.actor(self,"Player",nil,true)
 for i=1,10 do self.raid[i]=G.actor(self,"Raid"..i,nil,true) end
 for i=1,20 do
  self.adds[i]={void=G.actor(self,"Shade"..i,{147708,4.0}),unit=G.actor(self,"Unit"..i,nil,true)}
 end
 return self
end
function S:Hide()
 self.frame:Hide();self.floorLayer:Hide();self.ground:Hide();self.overlay:Hide();self.active=false
end
local function radial(p,a,r) return {x=p.x+r*cos(a),y=p.y+r*sin(a)} end
local function beamEnd(b,a)
 local x,y=cos(a),sin(a)
 local along=b.x*x+b.y*y
 local len=sqrt(along*along+.943^2-b.x*b.x-b.y*b.y)-along
 return {x=b.x+len*x,y=b.y+len*y}
end
local function hammerLight(self,z)
 -- Visible dome and descending rays are bounded to the existing hammer footprint.
 -- The scene does not create a new gameplay effect.
 local apex=z.r*scale*.72
 for i=0,5 do
  local a=i*pi/3
  local edge=radial(z,a,z.r*.93)
  local top=radial(z,a,z.r*.35)
  local mid=radial(z,a,z.r*.73)
  beam(self,edge,mid,{1,.68,.26,.52},2.1,.19,apex*.59)
  beam(self,mid,top,{1,.84,.48,.66},2.5,apex*.59,apex*.92)
  beam(self,top,z,{1,.90,.65,.76},2.3,apex*.92,apex)
 end
 beam(self,z,z,{.39,.66,1,.68},8.0,apex*.88,apex+6.6)
 beam(self,z,z,{.88,.97,1,.96},2.8,apex*.88,apex+6.6)
end
local function sectorEdge(m,a)
 return m.key=="waves" and beamEnd(m,a) or radial(m,a,m.r)
end
local function sector(self,m,w,c)
 local a=m.dir
 local tail=.003
 for i=0,5 do
  self.sectorN=self.sectorN+1
  local q=self.sectors[self.sectorN]
  if not q then q=G.quad(self.ground);self.sectors[self.sectorN]=q end
  local lo,hi=a-w+2*w*i/6,a-w+2*w*(i+1)/6
  local p0,p1=radial(m,lo,tail),sectorEdge(m,lo)
  local p2,p3=radial(m,hi,tail),sectorEdge(m,hi)
  q:SetColorTexture(c[1],c[2],c[3],.28)
  G.projected(self,q,p0.x*scale,p0.y*scale,.06,p1.x*scale,p1.y*scale,.06,p2.x*scale,p2.y*scale,.06,p3.x*scale,p3.y*scale,.06)
 end
 beam(self,radial(m,a-w,tail),sectorEdge(m,a-w),c,3.8,.12)
 beam(self,radial(m,a+w,tail),sectorEdge(m,a+w),c,3.8,.12)
end
local keys={mind=C.cyan,atone=C.gold,waves=C.gold,hammer=C.gold,discharge=C.violet,leap=C.warn}
local phaseLabels={"THE ORACLE","HIGH EXARCH TURALYON","ARATOR","THE ORACLE"}
local function floor(self,s)
 local vision=s.phase==2 or s.phase==3
 for _,o in ipairs(self.tiles) do
  for _,p in ipairs({o.tex,o.split[1],o.split[2]}) do p:SetVertexColor(vision and 1 or .95,vision and .96 or .92,1,1) end
  G.groundPatch(self,o,o.x,o.y,o.x+scale/4,o.y+scale/4,.01)
 end
 for i,q in ipairs(self.bands) do
  local a,b=(i-1)*pi/18,i*pi/18
  q.lip:SetColorTexture(.16,.25,.33,1)
  q.edge:SetVertexColor(.32,.43,.63,1)
  q.accent:SetColorTexture(.60,.37,.31,1)
  G.band(self,q.lip,a,b,scale*.943,.035,scale*.977,.045)
  G.band(self,q.edge,a,b,scale*.971,.04,scale*.987,-2.62)
  G.band(self,q.accent,a,b,scale*.953,.068,scale*.960,.038)
  if (self.cx*cos((a+b)/2)+self.cy*sin((a+b)/2))<scale*.68 then
   q.wall:SetVertexColor(.18,.28,.46,1);G.band(self,q.wall,a,b,scale*1.08,13.2,scale*1.035,-2.0)
   q.skirting:SetVertexColor(.43,.58,.72,1);G.band(self,q.skirting,a,b,scale*1.065,1.35,scale*1.057,-1.7)
   q.cornice:SetVertexColor(.33,.45,.68,1);G.band(self,q.cornice,a,b,scale*1.077,9.42,scale*1.073,8.78)
   q.inset:SetVertexColor(.22,.41,.69,1);G.band(self,q.inset,a+.018,b-.014,scale*1.071,8.42,scale*1.062,2.1)
   if (i%9==2 or i%9==3) and not vision then
    local x,y=1.041*cos((a+b)/2),1.041*sin((a+b)/2)
    sparkle(self,x,y,3.5,10.5,{.19,.39,1,.59},"AzhemothBloom.tga")
    sparkle(self,x,y,5.1,5.7,{.22,.47,1,.80},"KethrezarRift.tga")
   end
  else q.wall:Hide();q.skirting:Hide();q.cornice:Hide();q.inset:Hide() end
 end
end
function S:Draw(s,camera,paused)
 if not s or self.board:GetWidth()<40 or self.board:GetHeight()<40 then self:Hide();return false end
 self.frame:Show()
 local p,b=s.player,s.boss
 local cfg=self.cfg or {};self.cfg=cfg
 cfg.yaw=camera.renderYaw or camera.yaw or p.yaw;cfg.pitch=camera.pitch or .50;cfg.distance=camera.distance or 42
 cfg.targetX,cfg.targetY,cfg.targetZ=p.x*scale,p.y*scale,(p.z or 0)+1.2
 if not self:ConfigureCamera(cfg,{x=p.x*scale,y=p.y*scale,z=p.z or 0}) then self:Hide();return false end
 self.floorLayer:Show();self.ground:Show();self.overlay:Show();self.active=true
 self.actorTime,self.actorPaused=s.time,paused
 if self.actorState~=s or s.time<(self.actorLast or 0) then self.actorEpoch=(self.actorEpoch or 0)+1 end
 self.actorState,self.actorLast=s,s.time
 self.discN,self.ringN,self.sparkN,self.lineN,self.sectorN=0,0,0,0,0
 floor(self,s)
 for _,z in ipairs(s.zones) do
  if z.key=="hammer" then
   disc(self,z.x,z.y,z.r,{1,1,1,.98},"OracleHammer.tga")
   ring(self,z.x,z.y,z.r,{1,.72,.28,.84},2.3)
   hammerLight(self,z)
   local a=s.time*2.7
   for i=0,2 do
    local h=radial(z,a+i*2*pi/3,z.r*.58)
    sparkle(self,h.x,h.y,.50,2.7,{1,.79,.34,.67},"AzhemothBloom.tga")
   end
  else
   disc(self,z.x,z.y,z.r,{1,1,1,.98},"OracleMist.tga")
   ring(self,z.x,z.y,z.r,{.27,.28,1,.52},1.6)
  end
 end
 local rlabel
 for _,r in ipairs(s.rifts) do
  if r.mass>0 then
   local c=r.hole and C.violet or {1,1,1,r.active>s.time and .60 or .97}
   disc(self,r.x,r.y,r.r,c,r.hole and "ArchaedasVoid.tga" or "OracleRift.tga")
   if r.hole then
    local h=.8+r.mass*4.4
    beam(self,r,r,{.38,.40,1,.42},9,.24,h)
    sparkle(self,r.x,r.y,.24,2.0+r.mass*4.4,{.31,.45,1,.63},"AzhemothBloom.tga")
   else
    -- Four glints pick out the corners of the square soak check. The
    -- column recedes as the rift closes, even with multiple players soaking.
    local radius=r.r*.85
    for i=0,3 do
     sparkle(self,r.x+(i%2==0 and radius or -radius),r.y+(i<2 and radius or -radius),
      .24,1.08,{.56,.86,1,r.own and .98 or .61},"GemellusStar.tga")
    end
    beam(self,r,r,{.38,.67,1,r.own and .76 or .38},r.own and 5 or 3,.15,.45+r.mass*4.2)
    if r.own then rlabel=r end
   end
  end
 end
 if rlabel then words(self,1,rlabel.x,rlabel.y,2.3,("YOUR RIFT / %d%%"):format(math.ceil(rlabel.mass*100)),C.cyan)
 elseif self.labels[1] then self.labels[1]:Hide() end
 for _,l in ipairs(s.threads) do if s.time<l.ends then
  local active=s.time>=l.active
  beam(self,l.a,l.b,{.44,.32,1,active and .45 or .31},active and 16 or 4,.24)
  beam(self,l.a,l.b,{.47,.79,1,active and .97 or .71},active and 5 or 2,.30)
  if active then beam(self,l.a,l.b,{.89,.98,1,.97},2.4,.31) end
 end end
 for _,m in ipairs(s.dangers) do
  local c=keys[m.key] or C.warn
  if m.key=="mind" then
   -- The bright double ring and vertical marker distinguish the raid stack from Riftshred.
   ring(self,m.x,m.y,m.r,{.88,.97,1,.97},4.2)
   ring(self,m.x,m.y,m.r*.79,{.66,.88,1,.82},2.4)
   disc(self,m.x,m.y,m.r,{.65,.85,1,.54},"ArchaedasRune.tga")
   beam(self,m,m,{.18,.56,1,.66},13,2.4,8.2)
   beam(self,m,m,{.68,.95,1,.95},4.0,2.4,8.2)
  elseif m.key=="waves" or m.key=="atone" then sector(self,m,m.width or .51,c)
  else
   ring(self,m.x,m.y,m.r,c,m.target==p and 4.0 or 2.3)
   disc(self,m.x,m.y,m.r,{c[1],c[2],c[3],.42},"ArchaedasRune.tga")
  end
 end
 if s.beam then
  local q=s.beam
  local a=F.BeamAngle(q,s.time)
  local tip=beamEnd(b,a)
  local active=s.time>=q.active
  beam(self,b,tip,{.23,.12,1,active and .66 or .41},active and 37 or 12,5.35,1.20)
  beam(self,b,tip,{.47,.43,1,active and .93 or .58},active and 19 or 5,5.32,1.17)
  beam(self,b,tip,{.81,.80,1,active and 1 or .66},active and 6 or 2,5.32,1.19)
  beam(self,b,tip,{.44,.33,1,active and .95 or .55},6,.10,.10)
  beam(self,b,beamEnd(b,a-F.beamHalfAngle),C.violet,1.8,.11)
  beam(self,b,beamEnd(b,a+F.beamHalfAngle),C.violet,1.8,.11)
  -- Indicate sweep direction during the wind-up as well as the moving stack.
  local edge=a+q.dir*F.beamHalfAngle
  local tail=radial(b,edge,.43)
  local head=radial(b,edge+q.dir*.31,.43)
  beam(self,tail,head,C.cyan,2.6,.15)
  for i=-1,1,2 do beam(self,head,radial(b,edge+q.dir*.20,.43+i*.045),C.cyan,2.6,.15) end
  sparkle(self,b.x,b.y,5.35,8.9,{.44,.43,1,.8},"AzhemothBloom.tga")
 end
 for i,o in ipairs(self.bosses) do if i~=s.phase then G.hideActor(o) end end
 local c=(s.phase==2 or s.phase==3) and C.gold or C.violet
 local tag=(s.phase==2 or s.phase==3) and (phaseLabels[s.phase]..(" / %d ENERGY"):format(math.floor(s.energy))) or phaseLabels[s.phase]
 G.figure(self,self.bosses[s.phase],b.x*scale,b.y*scale,b.z or 0,b.yaw,b.moving,c,tag,"boss")
 ring(self,b.x,b.y,.127,s.phase==1 and C.violet or C.warn,3.6)
 if s.phase==1 then
  sparkle(self,b.x,b.y,5.4,15.2,{.25,.25,1,.50},"AzhemothBloom.tga")
  ring(self,b.x,b.y,.21,C.violet,4.2)
  for i=-1,1,2 do
   local wall={x=i*.34,y=.99}
   beam(self,b,wall,C.violet,7,5.4,8.5)
   beam(self,b,wall,C.cyan,2,5.4,8.5)
  end
 end
 if EL.WorldcoreCoop and EL.WorldcoreCoop.DrawRaid then EL.WorldcoreCoop.DrawRaid(self,s,scale,#s.raid) end
 for i,a in ipairs(s.raid) do
  a=EL.WorldcoreCoop and EL.WorldcoreCoop.Actor(s,a,i) or a
  G.figure(self,self.raid[i],a.x*scale,a.y*scale,0,a.yaw,a.moving,C[a.role],a.coop and a.label or i<=2 and ("TANK %d"):format(i) or nil,i) end
 G.figure(self,self.player,p.x*scale,p.y*scale,p.z or 0,p.displayYaw or p.yaw,p.moving,C.gold,"YOU","player")
 ring(self,p.x,p.y,.052,C.gold,2.4)
 self.drawTag=(self.drawTag or 0)+1
 local n=0
 for _,a in ipairs(s.adds) do
  if a.hp>0 and n<#self.adds then
   n=n+1
   local o=self.adds[n][(a.role=="phantom" or a.role=="shade") and "void" or "unit"]
   o.tag=self.drawTag
   local own=a.target==p or a.assigned and a.ends and a.ends>s.time
   local c=a.role=="memory" and C.green or a.role=="mage" and C.gold or own and C.warn or C.violet
   local name=a.role=="phantom" and (own and "YOUR KICK" or (a.wave and "2+2 / %d" or "KICK %d"):format(a.wave or a.slot))
    or a.role=="memory" and ("HEAL / %.0f%%"):format(a.hp)
    or a.role=="mage" and (own and "YOUR KICK" or "BATTLEMAGE") or a.role=="shade" and (own and "FIXATED ON YOU" or "SHADE") or "WARRIOR"
   G.figure(self,o,a.x*scale,a.y*scale,0,a.yaw,a.moving,c,name,a.id)
   ring(self,a.x,a.y,.047,c,own and 4.2 or 2.1)
   if a.healer and a.role=="memory" then beam(self,a.healer,a,{.55,1,.65,.76},3.0,2.1,1.6) end
   if a.target and (a.role=="phantom" or a.role=="shade") then
    if a.role=="phantom" then
     local linked=a.linkSlot and s.team and s.team.peers[a.linkSlot] or a.target
     beam(self,a,linked,{.14,.11,.46,own and .98 or .81},own and 7 or 5,1.2,1.6)
     beam(self,a,linked,{.22,.42,1,own and .98 or .71},own and 2.7 or 1.6,1.2,1.6)
    else beam(self,a,a.target,{c[1],c[2],c[3],own and 1 or .40},own and 4.2 or 2,1.2,1.6) end
   end
  elseif a.deadAt and s.time-a.deadAt<.5 then
   sparkle(self,a.x,a.y,1.0,5.0,{.53,.39,1,.85},"AzhemothBurst.tga")
  end
 end
 for _,a in ipairs(self.adds) do for _,o in pairs(a) do if o.tag~=self.drawTag then G.hideActor(o) end end end
 if not s.melee and s.shotAt and s.time-s.shotAt<.16 then beam(self,p,s.shotTarget or b,C.cyan,3.8,1.8,3.7) end
 for i=self.ringN+1,#self.rings do G.hideRing(self.rings[i]) end
 for i=self.discN+1,#self.discs do G.hideSurface(self.discs[i]) end
 for i=self.sparkN+1,#self.sparks do self.sparks[i]:Hide() end
 for i=self.lineN+1,#self.lines do self.lines[i]:Hide() end
 for i=self.sectorN+1,#self.sectors do self.sectors[i]:Hide() end
 return true
end


