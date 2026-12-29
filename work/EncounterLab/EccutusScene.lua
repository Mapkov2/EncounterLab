local _,EL=...
local S={};S.__index=S;EL.EccutusScene=S
setmetatable(S,{__index=EL.Renderer})
local F,G=EL.EccutusFight,EL.WorldcoreProjection
local scale=F.scale
local pi,sin,cos=math.pi,math.sin,math.cos
local serial=0
local panelEdge={.68,.94,1,.84}
local constellate={.53,.81,1,.53}
local color={gold={1,.80,.34,.98},blue={.38,.83,1,.95},warn={.96,.28,.66,.97},beam={.68,.94,1,.92},
   purple={.73,.40,1,.94},cyan={.44,1,.91,.92},tank={1,.61,.29},ranged={.72,.84,1},healer={.61,1,.73}}
local function facets(self,x,y,z,r,c,kind)
 self.patchN=self.patchN+1
 local n=self.patchN
 local p=self.patches[n]
 if not p then p=G.surface(self.ground,"ArchaedasRune.tga");self.patches[n]=p end
 for _,t in ipairs({p.tex,p.split[1],p.split[2]}) do
  t:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..(kind or "ArchaedasRune.tga"));t:SetVertexColor(c[1],c[2],c[3],c[4])
 end
 G.groundPatch(self,p,(x-r)*scale,(y-r)*scale,(x+r)*scale,(y+r)*scale,z)
end
local function ring(self,x,y,r,c,width)
 self.ringN=self.ringN+1
 local n=self.ringN
 local p=self.rings[n]
 if not p then p=G.ringPool(self.ground);self.rings[n]=p end
 G.ring(self,p,x*scale,y*scale,r*scale,width,c)
end
local function line(self,x,y,z,u,v,w,c,thickness,ground)
 self.lineN=self.lineN+1
 local n=self.lineN
 local p=self.lines[n]
 if not p then p=G.line(self.overlay);self.lines[n]=p end
 G.wave(self,p,x*scale,y*scale,z,u*scale,v*scale,w,thickness,c[1],c[2],c[3],c[4])
end
local function spark(self,x,y,z,r,c,art)
 self.sparkN=self.sparkN+1
 local n=self.sparkN
 local p=self.sparks[n]
 if not p then p=G.quad(self.overlay,nil,"ADD");self.sparks[n]=p end
 p:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..(art or "AzhemothBloom.tga"))
 p:SetVertexColor(c[1],c[2],c[3],1);G.pin(self,p,x*scale,y*scale,z,r,c[4])
end
local function face(self,fx,art,...)
 fx:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\"..art)
 return G.projected(self,fx,...)
end
local function stackLabel(parent)
 local label=parent:CreateFontString(nil,"OVERLAY")
 EL.Theme.Font(label,14,true)
 label:Hide()
 return label
end
local function drawStacks(self,label,p,s)
 local stacks=F.BeamStacks(p,s.time)
 local active=false
 for _,lane in ipairs(s.forge and s.forge.lanes or {}) do
  if lane.soaker==p then active=true;break end
 end
 if stacks==0 and not active then label:Hide();return end
 local c=stacks>=F.beamSwapStacks and color.warn or active and color.cyan or color.beam
 local text=(active and "SOAKING  /  x%d" or "BEAM  /  x%d"):format(stacks)
 G.label(self,label,p.x*scale,p.y*scale,(p.z or 0)+4.2,text,c[1],c[2],c[3])
end
function S.New(board)
 serial=serial+1
 local self=setmetatable({board=board,name="ELECC_"..serial.."_",ptr=G.displayStatus(),near=.1,diagnostics={},
   tiles={},architecture={},rings={},lines={},patches={},sparks={},raid={},echoes={},walls={},containmentFootprints={}},S)
 self.floorLayer=G.layer(board,1)
 self.ground=G.layer(board,2)
 self.frame=G.layer(board,3,"ModelScene")
 self.overlay=G.layer(board,4)
 local f=self.frame
 f:SetCameraNearClip(.1);f:SetCameraFarClip(400);f:SetAllowOverlappedModels(true)
 f:SetLightAmbientColor(.69,.73,.60);f:SetLightDiffuseColor(1,.84,.53)
 f:SetLightDirection(-.51,-.42,-.75);f:SetLightVisible(true)
 for y=0,7 do for x=0,7 do
  local o=G.surface(self.floorLayer,"EccutusFloor.tga")
  o.u,o.u2,o.v,o.v2=x/8,(x+1)/8,1-(y+1)/8,1-y/8
  o.x,o.y=-scale+x*scale/4,-scale+y*scale/4
  self.tiles[#self.tiles+1]=o
 end end
 for i=1,28 do
  self.architecture[i]={wall=G.quad(self.floorLayer,"ArchaedasMetal.tga"),plinth=G.quad(self.floorLayer),
      trim=G.quad(self.floorLayer),deck=G.quad(self.floorLayer)}
 end
 self.forgeFace=G.quad(self.ground,"EccutusForge.tga","ADD")
 self.forgeTop=G.quad(self.ground,"ArchaedasMetal.tga")
 self.forgeName=self.overlay:CreateFontString(nil,"OVERLAY");EL.Theme.Font(self.forgeName,13,true)
 self.boss=G.actor(self,"Boss",{147749,14.4})
 self.player=G.actor(self,"Player",nil,true)
 self.playerBeamStack=stackLabel(self.overlay)
 self.npcBeamStacks={}
 for i=1,F.raidSize do
  self.raid[i]=G.actor(self,"Raid"..i,nil,true)
  self.npcBeamStacks[i]=stackLabel(self.overlay)
 end
 for i=1,3 do self.echoes[i]=G.actor(self,"Hologram"..i,{147749,6.6}) end
 return self
end
function S:Hide()
 self.frame:Hide();self.floorLayer:Hide();self.ground:Hide();self.overlay:Hide();self.active=false
end
local function architecture(self)
 for i,o in ipairs(self.architecture) do
  local a,b=(i-1)*pi/14,i*pi/14
  o.deck:SetColorTexture(.069,.076,.064,1);G.band(self,o.deck,a,b,scale*.92,-.03,scale*1.17,-.05)
  o.trim:SetColorTexture(.53,.44,.24,1);G.band(self,o.trim,a,b,scale*.982,.09,scale*.996,.03)
  if (self.cx*cos((a+b)/2)+self.cy*sin((a+b)/2))<scale*.94 then
   o.wall:SetTexCoord(.006,.493,.50,.993);o.wall:SetVertexColor(.54,.44,.37,1)
   o.plinth:SetColorTexture(.24,.22,.15,1);G.band(self,o.plinth,a,b,scale*1.12,2.1,scale*1.07,0)
   G.band(self,o.wall,a,b,scale*1.15,10.6,scale*1.12,2.0)
   if i%7==3 or i%7==4 then
    local m=(a+b)/2
    spark(self,cos(m)*1.12,sin(m)*1.12,4.6,11.0,{1,.62,.22,.52},"AzhemothBloom.tga")
   end
  else o.wall:Hide();o.plinth:Hide() end
 end
 local z=2.15
 local g=self.forgeTop
 g:SetTexCoord(.008,.492,.506,.985);g:SetVertexColor(.91,.70,.38,1)
 G.projected(self,g,-5,25,z,-5,18,z,5,25,z,5,18,z)
 self.forgeFace:SetVertexColor(1,.69,.14,.80)
 G.projected(self,self.forgeFace,-5,24,11.8,-5,24,1.8,5,24,11.8,5,24,1.8)
end
local matrixEdge={.68,.90,1,.96}
local matrixHit={.30,1,.83,1}
local function lattice(self,o,t)
 local c=o.marked and matrixHit or matrixEdge
 local x,y=o.x,o.y
 local r=.051
 local nodes={}
 local turn=t*1.15+o.id*.73
 for j=1,6 do
  local a=(j-1)*pi/3+turn
  nodes[j]={x=x+cos(a)*r,y=y+sin(a)*r,z=2.0+.45*sin(a)}
 end
 local function draw(a,b,w,col) line(self,a.x,a.y,a.z,b.x,b.y,b.z,col,w) end
 for j=1,6 do
  draw(nodes[j],nodes[j%6+1],2.2,c)
  draw(nodes[j],{x=x,y=y,z=j%2==0 and 3.25 or .80},1.6,c)
 end
 ring(self,x,y,.051,c,o.marked and 3.2 or 1.8)
 spark(self,x,y,.25,3.8,{.13,.54,1,.74})
 spark(self,x,y,2,4.0,o.marked and matrixHit or {.12,.54,1,.61})
end
function S:Draw(s,camera,paused)
 if not s or self.board:GetWidth()<40 or self.board:GetHeight()<40 then self:Hide();return false end
 self.frame:Show()
 local p=s.player
 local cfg=self.cfg or {};self.cfg=cfg
 cfg.yaw=camera.renderYaw or camera.yaw or p.yaw;cfg.pitch=camera.pitch or .50;cfg.distance=camera.distance or 39
 cfg.targetX,cfg.targetY,cfg.targetZ=p.x*scale,p.y*scale,(p.z or 0)+1.2
 if not self:ConfigureCamera(cfg,{x=p.x*scale,y=p.y*scale,z=p.z or 0}) then self:Hide();return false end
 self.floorLayer:Show();self.ground:Show();self.overlay:Show();self.active=true
 self.actorTime,self.actorPaused=s.time,paused
 if self.actorState~=s or s.time<(self.actorLast or 0) then self.actorEpoch=(self.actorEpoch or 0)+1 end
 self.actorState,self.actorLast=s,s.time
 self.patchN,self.ringN,self.lineN,self.sparkN=0,0,0,0
 for _,o in ipairs(self.tiles) do G.groundPatch(self,o,o.x,o.y,o.x+scale/4,o.y+scale/4,.01) end
 architecture(self)
 ring(self,0,0,s.radius,{.81,.65,.26,.85},3.0)
 ring(self,0,.70,.175,color.gold,3.8)
 facets(self,0,.70,.185,.07,{1,.62,.18,.80})
 local f=s.forge
 if f then
  G.label(self,self.forgeName,0,.75*scale,5,f.enabled and ("FORGE  /  CHARGE %d"):format(f.charge) or "FINAL FORGE",1,.77,.34)
  spark(self,0,.82,6,9,{1,.68,.23,.82})
  for i,q in ipairs(f.enabled and f.lanes or {}) do
   local c=color.beam
   local b=q.soaker or q.b
   line(self,q.a.x,q.a.y,2.7,b.x,b.y,1.2,{.31,.69,1,.46},9)
   line(self,q.a.x,q.a.y,2.7,b.x,b.y,1.2,{.85,.98,1,.96},3.8)
   line(self,q.a.x,q.a.y,.12,b.x,b.y,.12,i==f.own and color.gold or {.44,.80,1,.58},i==f.own and 3.2 or 2.2)
   spark(self,q.a.x,q.a.y,2.55,3.5,c)
   if q.soaker then
    spark(self,b.x,b.y,1.95,3.6,c)
    if F.BeamStacks(b,s.time)>=F.beamSwapStacks then ring(self,b.x,b.y,.062,color.warn,3) end
   end
  end
 else self.forgeName:Hide() end
 for _,m in ipairs(s.matrices) do
  if m.alive then lattice(self,m,s.time)
  elseif m.deadAt and s.time-m.deadAt<.45 then
   local a=1-(s.time-m.deadAt)/.45
   spark(self,m.x,m.y,1.3,6+3*(1-a),{.66,.47,1,a},"AzhemothBurst.tga")
  end
 end

 local marks=s.matrixCast
 if marks then
  for i,arr in ipairs(marks.cells) do
   for j=1,3 do
    local x,y,carrier=F.MatrixPosition(marks,i,j)
    ring(self,x,y,.095,carrier and color.cyan or color.blue,2.9)
    facets(self,x,y,.076,.065,{.28,.65,.95,.50},"ArchaedasVoid.tga")
    spark(self,x,y,.72+sin(s.time*6+j)*.10,2.5,{.40,.82,1,.85},"AzhemothBloom.tga")
    if carrier then
     local progress=math.max(0,(marks.ends-s.time)/(marks.ends-marks.start))
     ring(self,x,y,.079*progress,color.cyan,1.5)
    end
   end
   local a=arr[3]
   if i==marks.own then
    ring(self,a.x,a.y,.094,color.gold,2.8)
    line(self,p.x,p.y,.08,a.x,a.y,.08,color.gold,1.7)
   end
  end
 end
 local q=s.weapon
 for i,a in ipairs(self.echoes) do
  local at=q and (q.kind=="blade" and q.people[i].from or i==1 and q.origin)
  if at then G.figure(self,a,at.x*scale,at.y*scale,0,pi/2,false,color.blue,nil,i)
  else G.hideActor(a) end
 end
 if q and q.kind=="staff" and q.center then
  local a=q.center
  local c=q.locked and color.warn or {.98,.12,.76,.95}
  ring(self,a.x,a.y,q.r,c,4.6)
  facets(self,a.x,a.y,q.r,.08,{c[1],c[2],c[3],.76})
  for _,p in ipairs(q.people) do line(self,p.x,p.y,1.8,a.x,a.y,.32,c,2.5) end
 elseif q then
  if q.decoy then
   ring(self,q.decoy.x,q.decoy.y,.052,color.cyan,2)
   spark(self,q.decoy.x,q.decoy.y,1.35,3.8,color.cyan)
  end
  for i,l in ipairs(q.lines) do
   local assigned=q.own==i or q.kind=="arrow" and q.own==i-1
   local c=assigned and color.gold or color.beam
   line(self,l.a.x,l.a.y,1.14,l.b.x,l.b.y,.95,c,assigned and 4 or 2.5)
  end
 elseif s.flash and s.time<s.flash.ends then
  for _,l in ipairs(s.flash.lines) do line(self,l.a.x,l.a.y,1.20,l.b.x,l.b.y,1.10,color.gold,7) end
 elseif s.impact and s.time<s.impact.ends then
  local o=s.impact
  local fade=(o.ends-s.time)/(o.ends-o.at)
  ring(self,o.x,o.y,o.r,{1,.31,.89,fade},5)
  spark(self,o.x,o.y,.65,9,{.84,.50,1,fade},"AzhemothBurst.tga")
 end
 if q and q.own and q.goal and not q.locked then
  ring(self,q.goal.x,q.goal.y,.051,color.gold,2.8)
  facets(self,q.goal.x,q.goal.y,.06,.08,{.93,.74,.34,.79})
 end
 local h=s.hammer
 if h then
  local b=s.boss
  for j=-4,4 do
   local a=h.yaw+j*.08
   line(self,b.x,b.y,.11,b.x+cos(a)*.64,b.y+sin(a)*.64,.11,color.warn,j%4==0 and 4 or 2)
  end
 end
 if s.lens then ring(self,s.player.x,s.player.y,F.lensRadius,color.gold,2) end
 for _,k in ipairs({"wall","lens"}) do
  local sweep=s[k]
  local panels=self.walls[k]
  if not panels then panels={};self.walls[k]=panels end
  local n=sweep and (sweep.segments and #sweep.segments or 1) or 0
  local blue=k=="wall"
  local c,height=blue and color.blue or color.gold,blue and 4.8 or 11
  for i=1,n do
   local a=panels[i]
   if not a then a=G.quad(self.ground,"ArchaedasCurtain.tga","ADD");panels[i]=a end
   local left,right,y=F.WallSpan(s,sweep,i)
   if left then
    a:SetVertexColor(c[1],c[2],c[3],blue and .52 or .88)
    local ax,bx,py=left*scale,right*scale,y*scale
    G.projected(self,a,ax,py,height,ax,py,.11,bx,py,height,bx,py,.11)
    line(self,left,y,.17,right,y,.17,c,5)
    if blue then
     local strip=self.containmentFootprints[i]
     if not strip then strip=G.surface(self.ground,"ArchaedasRune.tga");self.containmentFootprints[i]=strip end
     strip.left,strip.right,strip.near,strip.far=left,right,y-sweep.r,y+sweep.r
     for _,t in ipairs({strip.tex,strip.split[1],strip.split[2]}) do t:SetVertexColor(.22,.62,1,.83) end
     G.groundPatch(self,strip,ax,strip.near*scale,bx,strip.far*scale,.19)
     line(self,left,y,.20,left,y,1.7,panelEdge,2.8)
     line(self,right,y,.20,right,y,1.7,panelEdge,2.8)
     local px,pz
     for j=1,5 do
      local x=left+(right-left)*j/6
      local z=1.1+((j*7+i*2)%5)*.51+sin(s.time*3+j)*.12
      if px then line(self,px,y,pz,x,y,z,constellate,1.3) end
      spark(self,x,y,z,j%2==0 and 1.65 or 1.05,panelEdge)
      px,pz=x,z
     end
    end
   else
    a:Hide()
    local strip=blue and self.containmentFootprints[i]
    if strip then G.hideSurface(strip) end
   end
  end
  for i=n+1,#panels do
   panels[i]:Hide()
   if blue and self.containmentFootprints[i] then G.hideSurface(self.containmentFootprints[i]) end
  end
 end
 local b=s.boss
 G.figure(self,self.boss,b.x*scale,b.y*scale,0,s.hammer and s.hammer.yaw or -pi/2,b.moving,color.gold,nil,"boss")
 ring(self,b.x,b.y,.104,color.warn,2.7)
 if not s.melee and s.shotAt and s.time-s.shotAt<.20 then line(self,p.x,p.y,1.8,b.x,b.y,5,color.cyan,4) end
 if EL.WorldcoreCoop and EL.WorldcoreCoop.DrawRaid then EL.WorldcoreCoop.DrawRaid(self,s,scale,#s.raid) end
 for i,u in ipairs(s.raid) do
  u=EL.WorldcoreCoop and EL.WorldcoreCoop.Actor(s,u,i) or u
  local c=color[u.role]
  G.figure(self,self.raid[i],u.x*scale,u.y*scale,0,u.yaw,u.moving,c,u.coop and u.label or i<=2 and ("TANK %d"):format(i) or nil,i)
  if u.coop then self.npcBeamStacks[i]:Hide() else drawStacks(self,self.npcBeamStacks[i],u,s) end
 end
 G.figure(self,self.player,p.x*scale,p.y*scale,p.z or 0,p.displayYaw or p.yaw,p.moving,color.gold,"YOU","player")
 drawStacks(self,self.playerBeamStack,p,s)
 ring(self,p.x,p.y,.048,color.gold,2.7)
 for i=self.ringN+1,#self.rings do G.hideRing(self.rings[i]) end
 for i=self.patchN+1,#self.patches do G.hideSurface(self.patches[i]) end
 for i=self.sparkN+1,#self.sparks do self.sparks[i]:Hide() end
 for i=self.lineN+1,#self.lines do self.lines[i]:Hide() end
 return true
end
