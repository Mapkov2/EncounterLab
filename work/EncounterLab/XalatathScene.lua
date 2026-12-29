local _,EL=...
local S={};S.__index=S;EL.XalatathScene=S
setmetatable(S,{__index=EL.Renderer})
local F,G=EL.XalatathFight,EL.WorldcoreProjection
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
 local self=setmetatable({board=board,ptr=G.displayStatus(),name="ELXAL_"..serial.."_",near=.1,diagnostics={},
  tiles={},bands={},sectors={},rings={},discs={},sparks={},lines={},labels={},raid={},adds={}},S)
 self.floorLayer=G.layer(board,1);self.ground=G.layer(board,2)
 self.frame=G.layer(board,3,"ModelScene");self.overlay=G.layer(board,4)
 local f=self.frame
 f:SetCameraNearClip(.1);f:SetCameraFarClip(460);f:SetAllowOverlappedModels(true)
 f:SetLightAmbientColor(.58,.62,.85);f:SetLightDiffuseColor(.71,.74,1)
 f:SetLightDirection(-.51,-.42,-.75);f:SetLightVisible(true)
 for y=0,7 do for x=0,7 do
  local t=G.surface(self.floorLayer,"XalatathFloor.tga")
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
 self.bosses={G.actor(self,"Harbinger",{147740,10.3}),G.actor(self,"Empress",{147740,14.4,fileID=8649657})}
 self.soul={}
 for i,id in ipairs({8200413,8200414,8200415,8200416}) do
  self.soul[i]=G.actor(self,"Worldsoul"..i,{nil,7.0,fileID=id})
 end
 self.nativeSpell={}
 for _,v in ipairs({{"torment",8465774,7},{"barrage",8559838,7},{"devour",8559839,10},{"heaven",8547013,13}}) do
  self.nativeSpell[v[1]]=G.actor(self,"FX_"..v[1],{nil,v[3],fileID=v[2]})
 end
 self.family={G.actor(self,"Turalyon",{141146,5.1}),G.actor(self,"Arator",{147070,5.2}),G.actor(self,"Alleria",{129430,4.9})}
 self.player=G.actor(self,"Player",nil,true)
 for i=1,F.raidSize-1 do self.raid[i]=G.actor(self,"Raid"..i,nil,true) end
 for i=1,16 do self.adds[i]=G.actor(self,"Recollection"..i,{147708,4.8}) end
 return self
end
function S:Hide()
 self.frame:Hide();self.floorLayer:Hide();self.ground:Hide();self.overlay:Hide();self.active=false
end
local function radial(p,a,r) return {x=p.x+r*cos(a),y=p.y+r*sin(a)} end
local function strobe(t,w) return (sin(t*w)+1)/2 end
local origin={x=0,y=0}
local function wedge(self,m,halfwidth,c)
 for i=0,6 do
  self.sectorN=self.sectorN+1
  local q=self.sectors[self.sectorN]
  if not q then q=G.quad(self.ground);self.sectors[self.sectorN]=q end
  local lo,hi=m.dir-halfwidth+i*2*halfwidth/7,m.dir-halfwidth+(i+1)*2*halfwidth/7
  local a,b=radial(m,lo,.026),radial(m,lo,m.r)
  local d,e=radial(m,hi,.026),radial(m,hi,m.r)
  q:SetColorTexture(c[1],c[2],c[3],c[4]*.31)
  G.projected(self,q,a.x*scale,a.y*scale,.06,b.x*scale,b.y*scale,.06,d.x*scale,d.y*scale,.06,e.x*scale,e.y*scale,.06)
 end
 beam(self,m,radial(m,m.dir-halfwidth,m.r),c,3.8,.12)
 beam(self,m,radial(m,m.dir+halfwidth,m.r),c,3.8,.12)
end
local function floor(self,s)
 local inside=s.player.subrealm or s.fear
 local star=s.phase==4
 for _,o in ipairs(self.tiles) do
  for _,p in ipairs({o.tex,o.split[1],o.split[2]}) do p:SetVertexColor(inside and .54 or star and 1 or .91,inside and .49 or .76,1,1) end
  G.groundPatch(self,o,o.x,o.y,o.x+scale/4,o.y+scale/4,.01)
 end
 for i,q in ipairs(self.bands) do
  local a,b=(i-1)*pi/18,i*pi/18
  q.lip:SetColorTexture(.15,.12,.26,1);q.edge:SetVertexColor(.36,.25,.58,1)
  q.accent:SetColorTexture(star and .59 or .31,.32,.71,.87)
  G.band(self,q.lip,a,b,scale*.943,.035,scale*.977,.045)
  G.band(self,q.edge,a,b,scale*.971,.04,scale*.987,-2.62)
  G.band(self,q.accent,a,b,scale*.951,.068,scale*.958,.038)
  if (self.cx*cos((a+b)/2)+self.cy*sin((a+b)/2))<scale*.68 then
   q.wall:SetVertexColor(inside and .16 or .25,.18,inside and .58 or .48,1);G.band(self,q.wall,a,b,scale*1.08,13.2,scale*1.035,-2.0)
   q.skirting:SetVertexColor(.29,.30,.49,1);G.band(self,q.skirting,a,b,scale*1.065,1.35,scale*1.057,-1.7)
   q.cornice:SetVertexColor(.53,.32,.66,1);G.band(self,q.cornice,a,b,scale*1.077,9.42,scale*1.073,8.78)
   q.inset:SetVertexColor(.36,.27,.54,1);G.band(self,q.inset,a+.019,b-.018,scale*1.071,8.42,scale*1.062,2.1)
   if i%7==3 or i%7==4 then
    local x,y=1.037*cos((a+b)/2),1.037*sin((a+b)/2)
    sparkle(self,x,y,4.2,9.8,{.54,.20,1,.61},"GemellusStar.tga")
   end
  else q.wall:Hide();q.skirting:Hide();q.cornice:Hide();q.inset:Hide() end
 end
end
local marker={cloak=C.gold,heaven=C.gold,plummet=C.violet,blade=C.warn,arm=C.warn}
local function eclipseBand(self,lo,hi,r0,r1,color,segments)
 for i=0,segments-1 do
  local a,b=lo+(hi-lo)*i/segments,lo+(hi-lo)*(i+1)/segments
  self.sectorN=self.sectorN+1
  local q=self.sectors[self.sectorN]
  if not q then q=G.quad(self.ground);self.sectors[self.sectorN]=q end
  q:SetColorTexture(color[1],color[2],color[3],color[4])
  G.band(self,q,a,b,scale*r0,.075,scale*r1,.075)
 end
end
local function nativeFX(self,key,p,owner,z)
 local a=self.nativeSpell[key]
 if not (p and a.requested) then G.hideActor(a);return end
 G.figure(self,a,p.x*scale,p.y*scale,z or 0,0,false,C.violet,nil,owner)
 -- Native data is decorative. The separate telegraph stays visible when loading fails.
 a.icon:Hide()
end
local function special(self,s)
 local t,p,b=s.time,s.player,s.boss
 local label=false
 if s.phase==2 and not p.subrealm then
  for i,q in ipairs(s.gates) do
   local opening=t<s.gatesOpenAt
   local c=i==s.gateIndex and (opening and C.gold or C.cyan) or C.violet
   disc(self,q.x,q.y,.155,{c[1],c[2],c[3],.95},"ArchaedasVoid.tga")
   ring(self,q.x,q.y,.16,c,i==s.gateIndex and 4.9 or 2.4)
   sparkle(self,q.x,q.y,2.9,8.4,{c[1],c[2],c[3],.82},"AzhemothBloom.tga")
   local de=GetLocale and GetLocale()=="deDE"
   local name=de and (opening and "DEIN PORTAL / ÖFFNET" or "DEIN PORTAL") or (opening and "YOUR GATE / OPENING" or "YOUR GATE")
   words(self,i,q.x,q.y,5.3,i==s.gateIndex and name or (de and "ANDERE GRUPPE" or "OTHER GROUP"),c)
  end
  label=true
 elseif s.phase==3 then
  local h=6.1+max(0,s.entered+30-t)*.35
  sparkle(self,b.x,b.y,h,11.3,{1,.74,.34,.92},"GemellusStar.tga")
  beam(self,b,b,{.99,.74,.34,.74},4.6,h,0)
  disc(self,b.x,b.y,.23,{.93,.62,.44,.45},"AzhemothBurn.tga")
  words(self,1,b.x,b.y,8.25,("TWILIGHT EXECUTION / %.1fs"):format(max(0,s.entered+30-t)),C.gold)
  if self.labels[2] then self.labels[2]:Hide() end
  label=true
 end
 if not label then for i=1,2 do if self.labels[i] then self.labels[i]:Hide() end end end
 if s.crescent then
  local q=s.crescent
  local arc=F.crescentRules
  local lo,hi=q.dir-arc.halfArc,q.dir+arc.halfArc
  local fade=max(0,min(1,(t-q.start)/max(.01,q.ends-q.start)))
  local dark={.066,.022,.16,.28+.44*fade}
  -- The whole rest of the floor is unsafe, not just the visible direction of the beam.
  eclipseBand(self,hi,lo+2*pi,.004,arc.outer,dark,36)
  eclipseBand(self,lo,hi,.004,arc.inner,dark,12)
  eclipseBand(self,lo,hi,arc.inner,arc.outer,{1,.74,.24,.31+.24*fade},12)
  local tip=radial(b,q.dir+pi,1.05)
  beam(self,b,tip,{.43,.21,1,.58+.21*fade},24,4.4,1.0)
  beam(self,b,tip,{.67,.43,1,1},6,4.4,1.0)
  for i=0,11 do
   local a,j=lo+i*(hi-lo)/12,lo+(i+1)*(hi-lo)/12
   beam(self,radial(origin,a,arc.outer),radial(origin,j,arc.outer),C.gold,5.0,.13)
   beam(self,radial(origin,a,arc.inner),radial(origin,j,arc.inner),C.gold,3.8,.13)
  end
  for _,edge in ipairs({lo,hi}) do
   beam(self,radial(origin,edge,arc.inner),radial(origin,edge,arc.outer),C.gold,4.2,.13)
  end
  words(self,3,q.spot.x,q.spot.y,4.9,GetLocale and GetLocale()=="deDE" and "SICHERE SICHEL" or "SAFE CRESCENT",C.gold)
 elseif self.labels[3] then self.labels[3]:Hide() end
 if s.black then
  local q=s.black
  disc(self,q.x,q.y,q.r,{.54,.23,.90,1},"ArchaedasVoid.tga")
  ring(self,q.x,q.y,q.r,C.warn,4.4)
  ring(self,q.x,q.y,q.r+.035,C.violet,2.6)
  ring(self,q.x,q.y,q.r+.060+strobe(t,5)*.064,{.51,.18,1,.50},2.4)
  for i=0,23 do
   local spin=i*pi/12-t*(i%2==0 and 1.8 or 1.1)
   local r=q.r*(.82+.42*strobe(i*.73-t,2.1))
   local a,b=radial(q,spin,r),radial(q,spin+.19,r*.83)
   beam(self,a,b,{.49,.25,1,.58},2+.9*strobe(t+i,3),.25,.12)
  end
  sparkle(self,q.x,q.y,2.3,9.0,{.24,.08,1,.73},"AzhemothBloom.tga")
 end
 if s.delivery and s.delivery.ends>t then
  local q=s.delivery
  disc(self,q.x,q.y,.26,{.97,.83,.43,.75},"AzhemothBurn.tga")
  sparkle(self,q.x,q.y,4.5,12.5,{1,.81,.41,.88},"AzhemothBurst.tga")
  beam(self,q,q,{1,.82,.39,.87},18,.12,11.7)
 end
 if s.previewDomeAim then
  local q=s.previewDomeAim
  ring(self,q.x,q.y,.26,C.gold,3.9)
  disc(self,q.x,q.y,.26,{.93,.69,.32,.45},"ArchaedasRune.tga")
 end
end
function S:Draw(s,camera,paused)
 if not s or self.board:GetWidth()<40 or self.board:GetHeight()<40 then self:Hide();return false end
 self.frame:Show()
 local p,b,t=s.player,s.boss,s.time
 local cfg=self.cfg or {};self.cfg=cfg
 cfg.yaw=camera.renderYaw or camera.yaw or p.yaw;cfg.pitch=camera.pitch or .50;cfg.distance=camera.distance or 42
 cfg.targetX,cfg.targetY,cfg.targetZ=p.x*scale,p.y*scale,(p.z or 0)+1.2
 if not self:ConfigureCamera(cfg,{x=p.x*scale,y=p.y*scale,z=p.z or 0}) then self:Hide();return false end
 self.floorLayer:Show();self.ground:Show();self.overlay:Show();self.active=true
 self.actorTime,self.actorPaused=t,paused
 if self.actorState~=s or t<(self.actorLast or 0) then self.actorEpoch=(self.actorEpoch or 0)+1 end
 self.actorState,self.actorLast=s,t
 self.discN,self.ringN,self.sparkN,self.lineN,self.sectorN=0,0,0,0,0
 floor(self,s);special(self,s)
 local heaven
 for _,m in ipairs(s.marks) do if m.key=="heaven" then heaven=m;break end end
 nativeFX(self,"torment",s.fear,s.fear)
 nativeFX(self,"barrage",s.barrage and b,s.barrage,2)
 nativeFX(self,"devour",s.crescent and b,s.crescent)
 nativeFX(self,"heaven",heaven,heaven)
 for _,z in ipairs(s.zones) do
  beam(self,z.a,z.b,{.44,.14,1,.49},18,.11)
  beam(self,z.a,z.b,{.60,.23,1,.83},4,.16)
 end
 for _,m in ipairs(s.marks) do
  if m.key=="cone" then
   local c=m.real and C.warn or {.38,.62,.81,.47}
   wedge(self,m,m.width,c)
   sparkle(self,m.x,m.y,3.3,5.0,c,"AzhemothBloom.tga")
  elseif m.a then
   beam(self,m.a,m.b,{.47,.15,1,.65},m.key=="swarm" and 24 or 17,.14)
   beam(self,m.a,m.b,{.75,.48,1,.88},4,.17)
   for i=1,3 do
    local v=i/4;local x,y=m.a.x+(m.b.x-m.a.x)*v,m.a.y+(m.b.y-m.a.y)*v
    sparkle(self,x,y,.75,2.8,{.66,.25,1,.75},"AzhemothBurst.tga")
   end
  elseif m.key=="arm" or m.key=="blade" then
   -- Tank-only hit. A red floor circle would falsely teach nearby DPS to move.
   beam(self,b,m,C.gold,3.8,4,2)
   sparkle(self,m.x,m.y,3.5,3.7,C.gold,"AzhemothMark.tga")
  else
   local c=marker[m.key] or C.warn
   if m.key=="cloak" and m.target~=p then
    c=(m.x-p.x)^2+(m.y-p.y)^2<=m.r^2 and C.warn or {.58,.66,.85,.40}
   end
   ring(self,m.x,m.y,m.r,c,m.target==p and 4.5 or 2.8)
   if m.key~="cloak" or m.target==p or c==C.warn then
    disc(self,m.x,m.y,m.r,{c[1],c[2],c[3],.57},"ArchaedasRune.tga")
   end
   if m.key=="plummet" or m.key=="heaven" then beam(self,m,m,{c[1],c[2],c[3],.68},6,.11,11.1) end
  end
 end
 for _,o in ipairs(s.orbits) do
  if not o.done then
   local q=F.OrbitXY(o,t)
   local c=o.tone=="sun" and C.gold or C.cyan
   sparkle(self,q.x,q.y,1.82,5.5,c,o.tone=="sun" and "AzhemothOrb.tga" or "GemellusStar.tga")
   beam(self,q,o.target,{c[1],c[2],c[3],.53},2.4,1.4)
   if o.target==p then ring(self,o.target.x,o.target.y,.090,c,3.0) end
  end
 end
 local de=GetLocale and GetLocale()=="deDE"
 if s.spread then
  local spot=s.spread.spot
  ring(self,spot.x,spot.y,.065,C.green,3)
  words(self,4,spot.x,spot.y,3.8,de and "ABSTAND / 8 M" or "SPREAD / 8 YD",C.green)
 elseif s.orbitOwn then
  local q=s.orbitOwn
  local c=q.tone=="sun" and C.gold or C.cyan
  ring(self,q.match.x,q.match.y,.12,c,3.2)
  ring(self,q.goal.x,q.goal.y,.056,c,3.5)
  beam(self,p,q.goal,{c[1],c[2],c[3],.82},2.4,.15)
  local name=q.tone=="sun" and (de and "SONNE" or "MATCH SUN") or (de and "STERN" or "MATCH STAR")
  words(self,4,q.match.x,q.match.y,5.0,("%s / %.1fs"):format(name,max(0,q.orbit.untilAt-t)),c)
 elseif self.labels[4] then self.labels[4]:Hide() end
 if s.dissent and s.dissent.marked then
  beam(self,p,s.dissent.rival,{1,.30,.61,.86},3.5,1.6)
  ring(self,s.dissent.rival.x,s.dissent.rival.y,.12,C.warn,3.7)
 end
 local actor=s.phase==4 and self.bosses[2] or self.bosses[1]
 local other=s.phase==4 and self.bosses[1] or self.bosses[2]
 if p.subrealm or s.fear then
  G.hideActor(actor);G.hideActor(other)
 else
  G.figure(self,actor,b.x*scale,b.y*scale,b.z or 0,b.yaw,b.moving,C.violet,"XAL'ATATH","boss")
  if s.phase==4 and not actor.scale and other.requested then
   G.hideActor(actor)
   G.figure(self,other,b.x*scale,b.y*scale,b.z or 0,b.yaw,b.moving,C.violet,"XAL'ATATH","boss")
  else G.hideActor(other) end
  ring(self,b.x,b.y,.116,s.shield>0 and C.cyan or C.warn,3.6)
  local shift=.25+strobe(t,2.2)*.08
  for i=-1,1,2 do
   local q=radial(b,t*.2+i*pi/2,shift)
   sparkle(self,q.x,q.y,7.4,6.4,C.violet,"OracleRift.tga")
  end
 end
 for i,o in ipairs(self.soul) do
  if s.phase==4 and i==min(4,1+s.worldsoulMight) then
   G.figure(self,o,0,scale*.54,11.8,-pi/2,false,C.gold,nil,"worldsoul")
   if s.crescent then
    beam(self,{x=0,y=.54},b,{.68,.37,1,.65},6,15.2,6)
   end
  else G.hideActor(o) end
 end
 if s.phase==3 then
  local arator=radial(b,pi,.27)
  for i,o in ipairs(self.family) do
   local q=radial(b,i*pi/2,.27)
   local goal=i==2 and b or arator
   local hue=i==3 and C.violet or C.gold
   G.figure(self,o,q.x*scale,q.y*scale,0,math.atan2(goal.y-q.y,goal.x-q.x),false,hue,i==2 and "ARATOR" or nil,i+300)
   beam(self,q,goal,hue,i==2 and 5.2 or 3.8,2.7,i==2 and 4.3 or 3.6)
  end
 else for _,o in ipairs(self.family) do G.hideActor(o) end end
 if EL.WorldcoreCoop and EL.WorldcoreCoop.DrawRaid then EL.WorldcoreCoop.DrawRaid(self,s,scale,#s.raid) end
 for i,a in ipairs(s.raid) do
  a=EL.WorldcoreCoop and EL.WorldcoreCoop.Actor(s,a,i) or a
  if a.coop and a.gateIndex~=(p.subrealm and s.gateIndex or 0)
   or not a.coop and p.subrealm and a.gateIndex~=s.gateIndex then G.hideActor(self.raid[i])
  else
   local label=a.coop and a.label
    if not a.coop and a.catchAt then
     label=de and "ABFANGEN" or "INTERCEPT"
     beam(self,a,a.catchAt,C.violet,1.8,.15)
    elseif not a.coop and a.shredTick then
     label=("SHRED x%d / %.1f"):format(a.shredStacks,a.shredUntil-t)
    end
   if i<=2 and not a.coop then
    label=("TANK %d"):format(i)
    if a==s.activeTank and (s.phase==1 or s.phase==4) then label="> "..label end
    if a.woundUntil and t<a.woundUntil then
     label=label..(" / %ds"):format(math.ceil(a.woundUntil-t))
    elseif a.heavenUntil and t<a.heavenUntil then
     label=label..(" / x6 %ds"):format(math.ceil(a.heavenUntil-t))
    end
    if a.asteroidAt and t-a.asteroidAt<.36 then
     local h=(t-a.asteroidAt)/.36
     sparkle(self,a.x,a.y,1+9*(1-h),3.8,C.gold,"AzhemothBurst.tga")
    end
   end
   G.figure(self,self.raid[i],a.x*scale,a.y*scale,0,a.yaw,a.moving,C[a.role],label,i)
  end
 end
 G.figure(self,self.player,p.x*scale,p.y*scale,p.z or 0,p.displayYaw or p.yaw,p.moving,C.gold,"YOU","player")
 ring(self,p.x,p.y,.052,C.gold,2.4)
 self.drawTag=(self.drawTag or 0)+1
 local n=0
 for _,a in ipairs(s.adds) do
  if not a.deadAt then
   if a.key=="shred" then
    local c=a.own and C.cyan or C.violet
    sparkle(self,a.x,a.y,1.26,4.4,c,"GemellusStar.tga")
    beam(self,a,a.aim,{c[1],c[2],c[3],.36},2.3,.32)
   elseif n<#self.adds and (a.key~="memory" or p.subrealm and a.side==s.gateIndex) then
    n=n+1
    local o=self.adds[n];o.tag=self.drawTag
    local name=a.key=="memory" and F.memories[a.idName] or nil
    local c=C.violet
    if a.key=="nightmare" then
     local ready,_,approach=F.NightmareAim(s)
     c=ready and C.green or approach and C.gold or C.warn
     name=ready and (de and "F / ANGRIFF" or "F / ATTACK")
      or approach and (de and "NÄHER RAN" or "MOVE CLOSER") or (de and "UMDREHEN" or "TURN TO FACE")
     beam(self,p,a,c,2.4,.15)
    end
    G.figure(self,o,a.x*scale,a.y*scale,0,a.yaw,a.moving,c,name,a.id)
    ring(self,a.x,a.y,.057,c,3.0)
   end
  elseif t-a.deadAt<.46 then
   sparkle(self,a.x,a.y,.92,6.1,{.68,.46,1,.79},"AzhemothBurst.tga")
  end
 end
 for _,o in ipairs(self.adds) do if o.tag~=self.drawTag then G.hideActor(o) end end
 if not s.melee and s.shotAt and t-s.shotAt<.17 then beam(self,p,s.shotTarget or b,C.cyan,3.5,1.9,3.7) end
 for i=self.ringN+1,#self.rings do G.hideRing(self.rings[i]) end
 for i=self.discN+1,#self.discs do G.hideSurface(self.discs[i]) end
 for i=self.sparkN+1,#self.sparks do self.sparks[i]:Hide() end
 for i=self.lineN+1,#self.lines do self.lines[i]:Hide() end
 for i=self.sectorN+1,#self.sectors do self.sectors[i]:Hide() end
 return true
end

