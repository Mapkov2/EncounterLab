local _,EL=...
local S={};S.__index=S;EL.GemellusScene=S
setmetatable(S,{__index=EL.Renderer})
local F,G=EL.GemellusFight,EL.WorldcoreProjection
local scale=F.scale
local sin,cos,pi,sqrt,min,max=math.sin,math.cos,math.pi,math.sqrt,math.min,math.max
local serial=0
local largeSlots=8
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
-- Keep a blue-white core distinct from purple Rip circles at raid scale.
local function searBeam(self,m,own)
 local h=own and 7.9 or 6.8
 beam(self,m,m,{.18,.27,1,own and .58 or .40},own and 15 or 10,.20,h)
 beam(self,m,m,{.45,.64,1,.95},own and 5.2 or 3.7,.21,h)
 beam(self,m,m,{.79,.86,1,.94},own and 1.65 or 1.2,.22,h*.91)
end
local function sparkle(self,x,y,z,size,c,art)
 self.sparkN=self.sparkN+1
 local p=self.sparks[self.sparkN]
 if not p then p=G.quad(self.overlay,nil,"ADD");self.sparks[self.sparkN]=p end
 p:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..(art or "GemellusStar.tga"))
 p:SetBlendMode(art=="KethrezarVoidOrb.tga" and "BLEND" or "ADD")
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
 local self=setmetatable({board=board,ptr=G.displayStatus(),name="ELGEM_"..serial.."_",near=.1,diagnostics={},
  tiles={},bands={},rings={},discs={},sparks={},lines={},labels={},raid={},adds={}},S)
 self.floorLayer=G.layer(board,1);self.ground=G.layer(board,2)
 self.frame=G.layer(board,3,"ModelScene");self.overlay=G.layer(board,4)
 local f=self.frame
 f:SetCameraNearClip(.1);f:SetCameraFarClip(460);f:SetAllowOverlappedModels(true)
 f:SetLightAmbientColor(.53,.49,.79);f:SetLightDiffuseColor(.94,.74,.96)
 f:SetLightDirection(-.51,-.42,-.75);f:SetLightVisible(true)
 for y=0,7 do for x=0,7 do
  local t=G.surface(self.floorLayer,"GemellusFloor.tga")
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
 self.boss=G.actor(self,"Prime",{147714,13.2});self.player=G.actor(self,"Player",nil,true)
 for i=1,10 do self.raid[i]=G.actor(self,"Raid"..i,nil,true) end
 for i=1,20 do
  self.adds[i]={o=G.actor(self,"Minoris"..i,{130542,3.8})}
  if i<=largeSlots then self.adds[i].large=G.actor(self,"Gemellus"..i,{130546,7.3}) end
 end
 return self
end
function S:Hide()
 self.frame:Hide();self.floorLayer:Hide();self.ground:Hide();self.overlay:Hide();self.active=false
end
local function floor(self,s)
 local star=s.proliferate and s.proliferate.goals or s.constellation
 local c=star and {1,.79,1,1} or {.98,.93,1,1}
 for _,o in ipairs(self.tiles) do
  for _,p in ipairs({o.tex,o.split[1],o.split[2]}) do p:SetVertexColor(c[1],c[2],c[3],c[4]) end
  G.groundPatch(self,o,o.x,o.y,o.x+scale/4,o.y+scale/4,.01)
 end
 for i,q in ipairs(self.bands) do
  local a,b=(i-1)*pi/18,i*pi/18
  q.lip:SetColorTexture(.27,star and .11 or .16,.44,1)
  q.edge:SetVertexColor(.71,.49,.79,1)
  q.accent:SetColorTexture(1,star and .79 or .84,.96,1)
  G.band(self,q.lip,a,b,scale*.93,.035,scale*.978,.02)
  G.band(self,q.edge,a,b,scale*.962,.04,scale*.983,-2.62)
  G.band(self,q.accent,a+.014,b-.014,scale*.952,.068,scale*.967,.038)
  if i>=6 and i<=15 and (self.cx*cos((a+b)/2)+self.cy*sin((a+b)/2))<scale*.93 then
   q.wall:SetVertexColor(.30,.39,.62,1);G.band(self,q.wall,a,b,scale*1.13,11.1,scale*1.10,-2.1)
   q.skirting:SetVertexColor(.73,.52,.78,1)
   q.cornice:SetVertexColor(.83,.63,.89,1)
   q.inset:SetVertexColor(.23,.39,.59,1)
   G.band(self,q.skirting,a,b,scale*1.106,1.3,scale*1.09,-2.0)
   G.band(self,q.cornice,a,b,scale*1.124,8.35,scale*1.119,7.79)
   G.band(self,q.inset,a+.026,b-.026,scale*1.115,7.74,scale*1.105,2.38)
  else q.wall:Hide();q.skirting:Hide();q.cornice:Hide();q.inset:Hide() end
 end
end
local function constellation(self,s)
 local p=s.player
 local z=s.proliferate
 if z and z.goal then
  local points={p}
  for _,a in ipairs(s.raid) do points[#points+1]=a end
  local k,groups=F.Classify(points)
  local color=k==s.plan and C.green or C.gold
  for _,g in ipairs(groups) do
   local c=g.size>=4 and C.cyan or g.size==1 and C.blue or C.warn
   ring(self,g.x,g.y,g.size>=4 and .105 or .054,c,2.4)
   sparkle(self,g.x,g.y,g.size>=4 and 4 or 3,g.size>=4 and 6.0 or 3.8,c)
  end
  ring(self,z.goal.x,z.goal.y,.084,color,3.5)
  disc(self,z.goal.x,z.goal.y,.085,{color[1],color[2],color[3],.65})
  beam(self,p,z.goal,color,2.3)
  words(self,1,z.goal.x,z.goal.y,.47,"YOU / STAR",color)
 elseif s.stars and s.starUntil>s.time then
  local alpha=(s.starUntil-s.time)/6
  for i,g in ipairs(s.stars) do
   local size=g.size>=4 and 8.6 or 4.1
   sparkle(self,g.x,g.y,4.0,size*1.35,{.14,.47,1,alpha*.67},"AzhemothBloom.tga")
   sparkle(self,g.x,g.y,4.0,size,{.72,.92,1,alpha},"KethrezarVoidOrb.tga")
   if #s.stars>2 or #s.stars==2 and i==1 then
    local next=s.stars[i%#s.stars+1]
    beam(self,g,next,{.43,.74,1,alpha*.88},3.5,4.0,4.0)
   end
  end
  if self.labels[1] then self.labels[1]:Hide() end
 elseif self.labels[1] then self.labels[1]:Hide() end
end
function S:Draw(s,camera,paused)
 if not s or self.board:GetWidth()<40 or self.board:GetHeight()<40 then self:Hide();return false end
 self.frame:Show()
 local p=s.player
 local cfg=self.cfg or {};self.cfg=cfg
 cfg.yaw=camera.renderYaw or camera.yaw or p.yaw;cfg.pitch=camera.pitch or .50;cfg.distance=camera.distance or 42
 cfg.targetX,cfg.targetY,cfg.targetZ=p.x*scale,p.y*scale,(p.z or 0)+1.2
 if not self:ConfigureCamera(cfg,{x=p.x*scale,y=p.y*scale,z=p.z or 0}) then self:Hide();return false end
 self.floorLayer:Show();self.ground:Show();self.overlay:Show();self.active=true
 self.actorTime,self.actorPaused=s.time,paused
 if self.actorState~=s or s.time<(self.actorLast or 0) then self.actorEpoch=(self.actorEpoch or 0)+1 end
 self.actorState,self.actorLast=s,s.time
 self.discN,self.ringN,self.sparkN,self.lineN=0,0,0,0
 floor(self,s);constellation(self,s)
 for _,z in ipairs(s.zones) do
  if z.ends>s.time then
   disc(self,z.x,z.y,z.r,{1,1,1,.98},"GemellusNull.tga")
   ring(self,z.x,z.y,z.r,{.23,.39,1,.71},1.55)
   if s.time-z.at<1.35 then sparkle(self,z.x,z.y,1.35,4.6,{.32,.37,1,.68},"AzhemothBloom.tga") end
  end
 end
 for _,m in ipairs(s.markers) do
  local c=m.key=="rip" and (m.from==p and C.warn or C.violet) or C.blue
  ring(self,m.x,m.y,m.r,c,m.from==p and 3.9 or 2.4)
  disc(self,m.x,m.y,m.r,{c[1],c[2],c[3],.63})
  if m.key=="sear" then
   searBeam(self,m,m.from==p)
   if m.from==p then
    for _,a in ipairs(s.raid) do
     if (a.x-p.x)^2+(a.y-p.y)^2<m.r*m.r then ring(self,a.x,a.y,.042,C.warn,3) end
    end
   end
  end
  if m.key=="rip" and m.from==p and m.drop then ring(self,m.drop.x,m.drop.y,.054,C.green,2.6) end
 end
 for _,g in ipairs(s.pulses) do
  local pr=1-max(0,g.next-s.time)/(g.push==0 and .5 or .68)
  local c=g.empowered and C.violet or C.blue
  if g.push<3 then
   ring(self,g.x,g.y,.09+pr*.69,{c[1],c[2],c[3],1-pr*.7},g.empowered and 5 or 3)
  end
 end
 if s.blast then
  local a=s.blast.target
  ring(self,a.x,a.y,.063,C.warn,3.3)
  beam(self,s.boss,a,C.warn,3,4,1.8)
 end
 local b=s.boss
 if s.constellation and not s.constellation.shieldDown then
  ring(self,b.x,b.y,.17,C.cyan,5.1)
  sparkle(self,b.x,b.y,6,12,{.42,.62,1,.53},"AzhemothBloom.tga")
 end
 G.figure(self,self.boss,b.x*scale,b.y*scale,0,-pi/2,false,C.warn,nil,"boss")
 ring(self,b.x,b.y,.127,C.warn,2.4)
 if EL.WorldcoreCoop and EL.WorldcoreCoop.DrawRaid then EL.WorldcoreCoop.DrawRaid(self,s,scale,#s.raid) end
 for i,a in ipairs(s.raid) do
  a=EL.WorldcoreCoop and EL.WorldcoreCoop.Actor(s,a,i) or a
  G.figure(self,self.raid[i],a.x*scale,a.y*scale,0,a.yaw,a.moving,C[a.role],a.coop and a.label or i<=2 and ("TANK %d"):format(i) or nil,i) end
 G.figure(self,self.player,p.x*scale,p.y*scale,p.z or 0,p.displayYaw or p.yaw,p.moving,C.gold,"YOU","player")
 ring(self,p.x,p.y,.052,C.gold,2.4)
 if s.cinderTargets then
  for _,a in ipairs(s.cinderTargets) do sparkle(self,a.x,a.y,2.78,4.0,C.violet) end
 end
 if s.wrack>0 and s.wrackHealer then
  local a=s.raid[s.wrackHealer];sparkle(self,a.x,a.y,2.8,5.1,C.violet)
 end
 self.drawTag=(self.drawTag or 0)+1
 local n,large=0,0
 for _,a in ipairs(s.adds) do
  if a.hp>0 and n<#self.adds then
   n=n+1
   local o=self.adds[n].o
   if a.role~="minor" then
    large=large+1
    if large<=largeSlots then o=self.adds[large].large end
   end
   o.tag=self.drawTag
   local c=a.role=="mercurial" and C.violet or a.role=="major" and C.blue or C.cyan
   G.figure(self,o,a.x*scale,a.y*scale,0,a.moving and a.yaw or -pi/2,a.moving or false,c,a.role=="mercurial" and "MERCURIAL" or a.role=="major" and "GEMELLUS" or nil,a.id)
   ring(self,a.x,a.y,a.role=="minor" and .042 or .071,c,a.ends and 4 or 2.2)
   if a.ends then sparkle(self,a.x,a.y,5.2,3.95,C.warn) end
  elseif a.deadAt and s.time-a.deadAt<.45 then sparkle(self,a.x,a.y,1.3,5.6,{.52,.38,1,.89},"AzhemothBurst.tga") end
 end
 -- Reuse idle Gemellus actors for the fleeting empowered Rip copies.
 for i=#s.zones,1,-1 do
  local z=s.zones[i]
  if large>=largeSlots or not z.remote and s.time-z.at>.85 then break end
  if z.split and z~=s.ripStop then
   large=large+1
   local o=self.adds[large].large
   o.tag=self.drawTag
   G.figure(self,o,z.x*scale,z.y*scale,0,-pi/2,false,C.violet,nil,"rip"..i)
  end
 end
 for _,o in ipairs(self.adds) do
  if o.o.tag~=self.drawTag then G.hideActor(o.o) end
  if o.large and o.large.tag~=self.drawTag then G.hideActor(o.large) end
 end
 if not s.melee and s.shotAt and s.time-s.shotAt<.18 then beam(self,p,s.shotTarget or b,C.cyan,4.3,1.8,4.7) end
 for i=self.ringN+1,#self.rings do G.hideRing(self.rings[i]) end
 for i=self.discN+1,#self.discs do G.hideSurface(self.discs[i]) end
 for i=self.sparkN+1,#self.sparks do self.sparks[i]:Hide() end
 for i=self.lineN+1,#self.lines do self.lines[i]:Hide() end
 return true
end
