-- Lua 5.1 integration smoke. Explicit API allowlists: unknown methods remain nil.
local base=(arg and arg[1]) or 'EncounterLab/'
local frames,now,combat,keyboard,mouse={},2,false,{},{}
local cursorX,cursorY,focus,deltaReads=300,300,nil,0
local deltaCursorX,deltaCursorY=cursorX,cursorY
local cvars={enableMouseSpeed="0",mouseSpeed="0.7",cameraYawMoveSpeed="180",cameraPitchMoveSpeed="90",cameraYawSmoothSpeed="180",cameraPitchSmoothSpeed="90",mouseInvertYaw="0",mouseInvertPitch="0"}
C_CVar={}
function C_CVar.GetCVar(name) return cvars[name] end
function C_CVar.SetCVar(name,value) assert(cvars[name]~=nil,"unexpected CVar "..tostring(name));cvars[name]=tostring(value);return true end
function GetCVar(name) return C_CVar.GetCVar(name) end
function SetCVar(name,value) return C_CVar.SetCVar(name,value) end
function GetCVarBool(name) return cvars[name]=="1" end
local bindingReads,nativeBindings=0,{MOVEFORWARD={'W','UP'},MOVEBACKWARD={'S','DOWN'},STRAFELEFT={'Q'},STRAFERIGHT={'E'},TURNLEFT={'A','LEFT'},TURNRIGHT={'D','RIGHT'},JUMP={'SPACE'},TOGGLERUN={'NUMPADDIVIDE'}}
local common,scene,actor={},{},{}
local function noop() end
local function allow(t,names) for name in names:gmatch('%S+') do t[name]=noop end end
allow(common,'SetClampedToScreen SetMovable SetResizable EnableMouseWheel SetClipsChildren RegisterForDrag StartMoving StartSizing StopMovingOrSizing SetTextColor SetJustifyH SetJustifyV SetAutoFocus SetMaxLetters SetNumeric SetThickness SetVertexOffset SetShadowColor SetShadowOffset SetTexCoord SetBlendMode SetTextInsets SetWordWrap SetSnapToPixelGrid SetTexelSnappingBias')
allow(scene,'SetCameraNearClip SetCameraFarClip SetLightAmbientColor SetLightDiffuseColor SetLightDirection SetLightVisible SetAllowOverlappedModels')
allow(actor,'SetUseCenterForOrigin SetScale SetAnimation SetPosition SetYaw ClearModel')
local function object(kind,parent,name)
 local o={kind=kind,parent=parent,name=name,shown=true,width=900,height=650,points={},scripts={},events={},level=parent and parent.level+1 or 1,children={}}
 setmetatable(o,{__index=function(_,k) return (kind=='ModelScene' and scene[k]) or (kind=='Actor' and actor[k]) or common[k] end})
 if parent then parent.children[#parent.children+1]=o end
 if kind=='Frame' or kind=='ModelScene' or kind=='Button' or kind=='EditBox' then frames[#frames+1]=o end
 if name then _G[name]=o end
 return o
end
function common:GetParent() return self.parent end
function common:GetFrameLevel() return self.level end
function common:SetFrameLevel(n) local delta=n-self.level;self.level=n;for _,child in ipairs(self.children) do child:SetFrameLevel(child.level+delta) end end
function common:SetFrameStrata(strata) self.strata=strata end
function common:EnableMouse(enabled) self.mouseEnabled=enabled end
function common:SetFont(path,size,flags)
 assert(type(path)=='string' and type(size)=='number')
 assert(path:match('^Fonts\\'), 'Standalone client cannot load external font: '..path)
 self.font,self.fontSize,self.fontFlags=path,size,flags;return true
end
function common:GetFont() return self.font or STANDARD_TEXT_FONT,self.fontSize or 13,self.fontFlags or '' end
function common:SetTexture(path) assert(type(path)=='string' or type(path)=='number' or path==nil);self.texture=path;return true end
function common:SetVertexColor(...) self.vertexColor={...} end
function common:SetColorTexture(...) self.color={...} end
function common:CreateMaskTexture() return object('MaskTexture',self) end
function common:AddMaskTexture(mask) self.mask=mask end
function common:HookScript(k,v) local prior=self.scripts[k];self.scripts[k]=function(...) if prior then prior(...) end;return v(...) end end
function common:SetResizeBounds(...) self.resizeBounds={...} end
function common:SetScript(k,v) self.scripts[k]=v end
function common:GetScript(k) return self.scripts[k] end
function common:RegisterEvent(e) self.events[e]=true end
function common:UnregisterEvent(e) self.events[e]=nil end
function common:Show() local prior=self.shown;self.shown=true;if not prior and self.scripts.OnShow then self.scripts.OnShow(self) end end
function common:Hide() local prior=self.shown;self.shown=false;if prior and self.scripts.OnHide then self.scripts.OnHide(self) end end
function common:IsShown() return self.shown end
function common:SetShown(shown) if shown then self:Show() else self:Hide() end end
function common:SetSize(w,h) self.width,self.height=w,h;if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,w,h) end end
function common:GetSize() return self:GetWidth(),self:GetHeight() end
function common:GetWidth() return self.all and self.all:GetWidth() or self.width end
function common:GetHeight() return self.all and self.all:GetHeight() or self.height end
function common:SetWidth(w) self.width=w end
function common:SetHeight(h) self.height=h end
function common:GetEffectiveScale() return .75 end
function common:SetScale(scale) self.scale=scale end
function common:GetLeft() return 20 end
function common:GetBottom() return 30 end
function common:SetPoint(point,...) self.points[point]={...} end
function common:ClearAllPoints() self.points={};self.all=nil end
function common:SetAllPoints(p) self.all=p or self.parent end
function common:SetFontString(font) self.fontString=font end
function common:SetText(t) self.text=t;if self.fontString then self.fontString:SetText(t) end end
function common:GetText() return self.text or '' end
function common:SetAlpha(a) self.alpha=a end
function common:EnableKeyboard(on) assert(not combat,'keyboard method used in combat');self.keyboard=on end
function common:SetPropagateKeyboardInput(on) assert(not combat,'keyboard propagation changed in combat');self.propagate=on end
function common:ClearFocus() if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end end
function common:CreateTexture() return object('Texture',self) end
function common:CreateLine() return object('Line',self) end
function common:CreateFontString() return object('FontString',self) end
function common:GetRegions() return unpack(self.children) end
function common:SetStartPoint(a,p,x,y) assert(type(p)=='table' and type(x)=='number' and type(y)=='number') end
function common:SetEndPoint(a,p,x,y) assert(type(p)=='table' and type(x)=='number' and type(y)=='number') end
local actorTemplates={ModelSceneActorTemplate=true}
function scene:CreateActor(name,template)
 assert(type(name)=='string' and type(template)=='string')
 assert(actorTemplates[template], 'ModelScene:CreateActor(): Couldn\'t find inherited node "'..template..'"')
 return object('Actor',self)
end
function scene:GetCameraFieldOfView() return self.fov or math.pi/4 end
function scene:SetCameraFieldOfView(fov) assert(type(fov)=="number");self.fov=fov end
function scene:SetCameraPosition(x,y,z) self.cx,self.cy,self.cz=x,y,z end
function scene:SetCameraOrientationByAxisVectors(fx,fy,fz,rx,ry,rz,ux,uy,uz) self.f={fx,fy,fz};self.r={rx,ry,rz};self.u={ux,uy,uz} end
function scene:SetCameraOrientationByYawPitchRoll(yaw,pitch,roll)
 assert(roll==0,'practice camera must not roll')
 local cy,sy,cp,sp=math.cos(yaw),math.sin(yaw),math.cos(pitch),math.sin(pitch)
 self.f={cp*cy,cp*sy,-sp};self.r={sy,-cy,0};self.u={sp*cy,sp*sy,cp}
 self.cameraYaw,self.cameraPitch=yaw,pitch
end
function scene:Project3DPointTo2D(x,y,z)
 local vx,vy,vz=x-self.cx,y-self.cy,z-self.cz; local f,r,u=self.f,self.r,self.u
 local d=vx*f[1]+vy*f[2]+vz*f[3];if d<=.1 then return end
 return (self:GetWidth()/2+(self.projectionXSign or 1)*680*(vx*r[1]+vy*r[2]+vz*r[3])/d)*.75,(self:GetHeight()/2+680*(vx*u[1]+vy*u[2]+vz*u[3])/d)*.75,d
end
function actor:SetYaw(yaw) self.yaw=yaw end
function actor:IsLoaded() return true end
function actor:SetModelByFileID(fileID) assert(type(fileID)=="number" and fileID>0);self.fileID=fileID;return true end
function actor:GetActiveBoundingBox() return -13.88788,-13.88788,0,13.88788,13.88788,27.77576 end
function actor:SetModelByUnit() return true end
function actor:SetModelByCreatureDisplayID(id) self.displayID=id;return true end
function CreateFrame(kind,name,parent) return object(kind,parent,name) end
UIParent=object('Frame');UIParent:SetSize(1920,1080)
STANDARD_TEXT_FONT='Fonts\\FRIZQT__.TTF';SlashCmdList={};DEFAULT_CHAT_FRAME={AddMessage=noop}
function GetTime() return now end
function time() return 1788500000 end
function date() return '2026-09-04' end
function InCombatLockdown() return combat end
function GetCurrentKeyBoardFocus() return focus end
function IsKeyDown(k) return keyboard[k] end
function IsMouseButtonDown(k) return mouse[k] end
function GetCursorDelta()
 deltaReads=deltaReads+1
 local dx,dy=cursorX-deltaCursorX,deltaCursorY-cursorY
 return dx,dy
end
function GetCursorPosition() return cursorX,cursorY end
function ChatFrame_OpenChat() end
function EJ_GetCreatureInfo() return 1,'Rashok','description',12345 end
local clientInterface=120200
function GetBuildInfo() return clientInterface==120200 and '12.2.0' or '12.1.7','71269','Dec 03 2026',clientInterface end
function GetLocale() return 'enUS' end
function GetBindingKey(action) bindingReads=bindingReads+1;return unpack(nativeBindings[action] or {}) end
function SetBinding() error('training must never modify native bindings') end
function SaveBindings() error('training must never save native bindings') end
local EL={};for _,f in ipairs({'Namespace.lua','WorldcoreMelee.lua','Locale.lua','Theme.lua','MouseCapture.lua','Persistence.lua','Simulation.lua','Sszorak.lua','Sentinels.lua','TwinFangs.lua','Azhemoth.lua','AzhemothRaid.lua','AzhemothGuide.lua','Rehearsal.lua','SceneAssets.lua','WorldcoreArt.lua','ArenaRoom.lua','ViewMotion.lua','Renderer.lua','TempestRenderer.lua','TwinFangsRenderer.lua','AzhemothRenderer.lua','SentinelsRenderer.lua','SentinelsArena.lua','Input.lua','Interface.lua','TrainingUI.lua','SentinelsUI.lua','TwinFangsUI.lua','AzhemothUI.lua','ArchaedasPuzzle.lua','ArchaedasSync.lua','ArchaedasFight.lua','ArchaedasCoach.lua','ArchaedasScene.lua','ArchaedasUI.lua','KethrezarFight.lua','KethrezarScene.lua','KethrezarUI.lua','EccutusFight.lua','EccutusScene.lua','WorldcoreSoloUI.lua','EccutusUI.lua','VixilathFight.lua','VixilathScene.lua','VixilathUI.lua','GemellusFight.lua','GemellusScene.lua','GemellusUI.lua','OracleFight.lua','OracleScene.lua','OracleUI.lua','XalatathFight.lua','XalatathScene.lua','XalatathUI.lua','WorldcoreCoop.lua','WorldcorePings.lua','WorldcoreCoopUI.lua','WorldcoreLabUI.lua','Bootstrap.lua'}) do assert(loadfile(base..f))('EncounterLab',EL) end
local failures,checks=0,0
local function test(name,fn) checks=checks+1;local ok,err=pcall(fn);if ok then print('PASS '..name) else failures=failures+1;print('FAIL '..name..': '..tostring(err)) end end
local function fire(frame,event,...) assert(frame.scripts[event],'missing '..event);return frame.scripts[event](frame,...) end
local function clickText(ui,text)
 for _,b in ipairs(ui.modalWidgets or {}) do if b.caption.text==text then return fire(b,'OnClick') end end
 error('button missing '..text)
end
local events=frames[#frames];fire(events,'OnEvent','ADDON_LOADED','EncounterLab')
local ui,rawUIUpdate
test('standalone theme uses client fonts for headings, captions and edit boxes across locales',function()
 local original=STANDARD_TEXT_FONT
 for _,face in ipairs({'Fonts\\FRIZQT__.TTF','Fonts\\FRIZQT___CYR.TTF','Fonts\\2002.TTF','Fonts\\ARKai_T.ttf','Fonts\\blei00d.TTF'}) do
  STANDARD_TEXT_FONT=face
  for _,kind in ipairs({'FontString','EditBox'}) do
   local widget=object(kind)
   EL.Theme.Font(widget,21,true);assert(widget.font==face and widget.fontSize==21)
   EL.Theme.Font(widget,13,false);assert(widget.font==face and widget.fontSize==13)
  end
 end
 STANDARD_TEXT_FONT=nil
 local widget=object('FontString');EL.Theme.Font(widget,13)
 assert(widget.font=='Fonts\\FRIZQT__.TTF')
 STANDARD_TEXT_FONT=original
end)
local function openArena()
 ui:Show()
 if ui.selectingEncounter then ui:SelectEncounter(ui.options.scenario) end
end
test('bootstrap opens encounter selection without rendering or showing the arena',function()
 SlashCmdList.ENCOUNTERLAB('');ui=EL.instance;assert(ui and ui.frame:IsShown())
 rawUIUpdate=ui.Update
 function ui:Update(elapsed)
  local result=rawUIUpdate(self,elapsed)
  deltaCursorX,deltaCursorY=cursorX,cursorY
  return result
 end
 ui:Update(.1)
 assert(ui.selectingEncounter and ui.modal:IsShown() and ui.modalTitle.text=='Encounters')
 assert(not ui.viewport:IsShown() and not ui.menu:IsShown() and not ui.bottom:IsShown())
 assert(not ui.renderer.projectionValid and not ui.sim and not ui:IsGameplayInputAllowed())
 ui:Start();assert(not ui.sim,'start shortcut bypasses selection')
 ui:SelectEncounter('rashok');ui:Update(.1)
 assert(ui.renderer:GetDiagnostics().projection=='calibrated')
end)
test('first launch uses the full screen and keeps setup accessible',function()
 assert(ui.options.fullscreen==true and EL.Store.GetOptions().fullscreen==true)
 assert(ui.frame.scale==1 and ui.frame.all==UIParent,'fullscreen must use UIParent at scale 1')
 assert(ui.viewport.all==ui.frame,'arena does not cover the full window')
 assert(ui.menu:IsShown() and not ui:IsGameplayInputAllowed(),'setup must block scene input')
end)
test('fullscreen choice survives saved options reload',function()
 ui:SetFullscreen(false);assert(not ui.options.fullscreen and not EL.Store.GetOptions().fullscreen)
 assert(ui.frame.all==nil and ui.viewport.all==nil,'windowed mode retains full-screen anchors')
 assert(ui.side:IsShown() and ui.frame.scale<=1,'windowed controls or fit missing')
 local db=EL.Store.db;EL.Store.Initialize(db);assert(EL.Store.GetOptions().fullscreen==false)
 ui:ToggleFullscreen();assert(ui.options.fullscreen and EL.Store.GetOptions().fullscreen)
end)
test('menu and dock controls stay above the scene input capture',function()
 local capture=ui.input.frame:GetFrameLevel()
 assert(ui.menu:GetFrameLevel()>capture,'menu covered by scene input')
 assert(ui.top:GetFrameLevel()>capture and ui.side:GetFrameLevel()>capture,'menu children covered by scene input')
 assert(ui.bottom:GetFrameLevel()>capture,'dock covered by scene input')
 ui:ShowSettings();assert(ui.modal:GetFrameLevel()>capture and ui.modal:GetFrameLevel()>ui.menu:GetFrameLevel(),'modal covered by scene input or setup')
 assert(ui.modalBlocker:IsShown() and ui.modalBlocker.mouseEnabled and ui.modalBlocker.all==ui.frame,'modal must intercept clicks across the window')
 assert(ui.modalBlocker:GetFrameLevel()>ui.menu:GetFrameLevel() and ui.modalBlocker:GetFrameLevel()>ui.bottom:GetFrameLevel(),'underlying GUI escapes modal blocker')
 assert(ui.modal:GetFrameLevel()>ui.modalBlocker:GetFrameLevel(),'modal blocker covers its controls')
 ui:CloseModal();assert(not ui.modalBlocker:IsShown(),'closing modal leaves an invisible click blocker')
end)
test('start clears menu chrome and Escape opens and resumes training',function()
 ui:Start();assert(not ui.menu:IsShown() and ui:IsGameplayInputAllowed())
 keyboard.W=true;ui.input:KeyDown('W');ui.input.buttons.RightButton=true
 ui:HandleEscape();assert(ui.menu:IsShown() and ui.sim.state.status=='paused' and not ui:IsGameplayInputAllowed())
 assert(next(ui.input.keys)==nil and next(ui.input.buttons)==nil,'menu reopening leaves held input latched')
 local sample=ui.input:Sample();assert(sample.forward==0 and sample.strafe==0)
 ui:HandleEscape();assert(not ui.menu:IsShown() and ui.sim.state.status=='running' and ui:IsGameplayInputAllowed())
 keyboard={}
end)
test('closing setup preserves a pause the user made earlier',function()
 ui:Start();ui:TogglePause();ui:SetMenuVisible(true);ui:SetMenuVisible(false)
 assert(ui.sim.state.status=='paused','setup closing resumes a pre-existing user pause')
end)
test('modal opened from setup keeps training paused until setup closes',function()
 ui:Start();ui:SetMenuVisible(true);ui:ShowHelp();ui:ShowSettings();ui:CloseModal()
 assert(ui.menu:IsShown() and ui.sim.state.status=='paused' and not ui:IsGameplayInputAllowed())
 ui:SetMenuVisible(false);assert(ui.sim.state.status=='running')
end)
test('F11 from setup settings keeps training paused until modal closes',function()
 ui:Start();ui:SetMenuVisible(true);ui:ShowSettings();ui.input:KeyDown('F11')
 assert(not ui.options.fullscreen and ui.modal:IsShown() and ui.sim.state.status=='paused','F11 resumes beneath an open modal')
 assert(not ui.input:GameplayAllowed(),'windowed modal permits gameplay input')
 ui:CloseModal();assert(ui.sim.state.status=='running','modal did not inherit the setup pause')
 ui:SetFullscreen(true)
end)
test('closing setup under an open modal transfers its pause ownership',function()
 ui:Start();ui:SetMenuVisible(true);ui:ShowSettings();ui:SetMenuVisible(false)
 assert(not ui.menu:IsShown() and ui.modal:IsShown() and ui.sim.state.status=='paused','closing setup resumes beneath a modal')
 ui:CloseModal();assert(ui.sim.state.status=='running')
end)
test('fullscreen round trip with a modal retains the original resume intent',function()
 ui:Start();ui:SetMenuVisible(true);ui:ShowSettings();ui:SetFullscreen(false);ui:SetFullscreen(true)
 assert(ui.menu:IsShown() and ui.modal:IsShown() and ui.sim.state.status=='paused')
 ui:CloseModal();assert(ui.sim.state.status=='paused','modal closing resumes beneath fullscreen setup')
 ui:SetMenuVisible(false);assert(ui.sim.state.status=='running','fullscreen round trip lost the menu/modal pause owner')
 ui:TogglePause();ui:SetMenuVisible(true);ui:ShowSettings();ui:SetFullscreen(false);ui:SetFullscreen(true)
 ui:CloseModal();ui:SetMenuVisible(false);assert(ui.sim.state.status=='paused','fullscreen round trip resumes a pre-existing user pause')
end)
test('native movement bindings include alternate keys and walking',function()
 ui:Start();assert(bindingReads>0 and ui.input:Binding('forward')=='W')
 assert(ui.input:Matches('forward','UP') and ui.input:Binding('walk')=='NUMPADDIVIDE')
 keyboard.UP=true;ui.input:KeyDown('UP');assert(ui.input:Sample().forward==1)
 keyboard={};fire(ui.input.frame,'OnKeyUp','UP')
 local reads=bindingReads;for i=1,20 do ui.input:Sample() end;assert(bindingReads==reads,'physical sampling repeatedly scans bindings')
 ui:ShowSettings();local labels={}
 for _,control in ipairs(ui.modalWidgets) do labels[control.caption:GetText()]=true end
 assert(labels['Forward: W / UP'] and labels['Walk / run: NUMPADDIVIDE'],'controls must show imported aliases and walking binding')
 ui:CloseModal()
end)
test('strafe keys move toward the intended screen side for either native projection handedness',function()
 local preset,bindings=ui.options.bindingPreset,ui.options.bindings
 local problems={}
 for _,projectionSign in ipairs({1,-1}) do
  ui.renderer.frame.projectionXSign=projectionSign
  ui.renderer:Resize()
  for _,yaw in ipairs({0,math.pi/2,-2.6}) do
   for _,rightMouse in ipairs({false,true}) do
    local custom={};for action,key in pairs(EL.Input.DEFAULT_BINDINGS) do custom[action]=key end
    if not rightMouse then custom.left,custom.right,custom.turnLeft,custom.turnRight='A','D','Q','E' end
    ui.options.bindingPreset,ui.options.bindings='custom',custom
    for _,held in ipairs({'A','D','AD'}) do
     keyboard,mouse={},{}
     ui:Start()
     local player=ui.sim.state.player
     player.x,player.y,player.yaw=0,0,yaw
     player.previousX,player.previousY,player.previousYaw=0,0,yaw
     ui.camera.yaw,ui.camera.renderYaw=yaw,yaw
     ui:Update(0) -- Calibrate this native camera before accepting movement.
     for key in held:gmatch('.') do keyboard[key]=true;fire(ui.input.frame,'OnKeyDown',key) end
     if rightMouse then mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton') end
     ui:Update(.2)
     local origin=ui.renderer.frame:Project3DPointTo2D(0,0,0)
     local position=ui.renderer.frame:Project3DPointTo2D(player.x,player.y,0)
     local delta=position-origin
     local valid=held=='A' and delta<-.1 or held=='D' and delta>.1 or
      held=='AD' and math.abs(player.x)<1e-9 and math.abs(player.y)<1e-9
     if not valid then problems[#problems+1]=string.format('projection=%d yaw=%.2f RMB=%s keys=%s screen delta=%.3f',projectionSign,yaw,tostring(rightMouse),held,delta) end
    end
   end
  end
 end
 keyboard,mouse={},{}
 ui.renderer.frame.projectionXSign=nil
 ui.renderer:Resize()
 ui.options.bindingPreset,ui.options.bindings=preset,bindings
 ui:Start();ui:Update(0)
 assert(#problems==0,table.concat(problems,'; '))
end)

test('all modal entry points',function() for _,name in ipairs({'ShowScores','ShowHistory','ShowHelp','ShowSettings','ShowAbilities','ShowDiagnostics'}) do ui[name](ui);assert(ui.modal:IsShown());ui:CloseModal() end end)
test('modal text height resets',function() ui:ShowSettings();ui:ShowHelp();assert(ui.modalBody:GetHeight()>=350,'help retains short settings height '..ui.modalBody:GetHeight()) end)
test('modal text anchor resets',function() ui:ShowScores();ui:ShowHelp();local p=ui.modalBody.points.TOPLEFT;assert(p[#p]==-58,'help retains scores y='..tostring(p[#p])) end)
test('minimum window size contains the menu without overlapping its dock',function()
 ui:SetFullscreen(false)
 local top=ui.menu.points.TOPLEFT;local dock=ui.bottom.points.BOTTOM
 local menuBottom=-top[#top]+ui.menu:GetHeight()
 local dockTop=ui.frame.resizeBounds[2]-dock[#dock]-ui.bottom:GetHeight()
 assert(menuBottom<dockTop,'minimum window makes menu and dock overlap')
 local retry=ui.retryButton.points.TOPLEFT;local scores=ui.highscoresButton.points.TOPLEFT
 assert(-retry[#retry]+ui.retryButton:GetHeight()<-scores[#scores],'retry overlaps highscores')
 local sideTop,sideBottom=ui.side.points.TOPLEFT,ui.side.points.BOTTOMRIGHT
 local sideHeight=ui.menu:GetHeight()+sideTop[#sideTop]-sideBottom[#sideBottom]
 local last=ui.fullscreenButton.points.TOPLEFT
 assert(-last[#last]+ui.fullscreenButton:GetHeight()<sideHeight,'last menu action clips outside sidebar')
 ui:SetFullscreen(true)
end)
test('start and restart lifecycle',function() ui:Start();local old=ui.sim;ui:Start(true);assert(old._destroyed);assert(ui.sim~=old and ui.sim.state.status=='running' and not ui.recorded) end)
test('fresh camera follows initial facing',function() ui:Start();assert(ui.camera.yaw==ui.sim.state.player.yaw);ui:Update(.1);assert(ui.camera.targetX==ui.sim.state.player.x and ui.camera.targetY==ui.sim.state.player.y) end)
test('mouse capture retains held movement',function() ui.input:Acquire();keyboard.W=true;ui.input:KeyDown('W');mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton');assert(ui.input:Sample().forward==1,'mouse Acquire clears W');keyboard.W=nil end)
test('both mouse buttons move forward',function() ui.input:Acquire();mouse.LeftButton=true;mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','LeftButton');fire(ui.input.frame,'OnMouseDown','RightButton');assert(ui.input:Sample().forward==1,'second mouse Acquire clears first button');mouse={} end)
test('fresh RMB filters a stale frame delta without snapping camera or facing',function()
 keyboard,mouse={},{};cursorX,cursorY=300,300;ui:Start();ui:Update(0)
 local player=ui.sim.state.player
 player.yaw,player.displayYaw,player.previousYaw,player.previousDisplayYaw=0,0,0,0
 ui.camera.yaw,ui.camera.renderYaw=0,0
 deltaCursorX,deltaCursorY=cursorX-8,cursorY+3
 mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(0)
 assert(ui.camera.yaw==0 and player.yaw==0,'stale frame delta snapped fresh RMB')
 assert(ui.camera.playerFacingYaw==nil,'stale frame delta falsely aligned RMB facing')
 mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton');ui.input:Acquire()
end)
test('free orbit remains steady and RMB only aligns facing when the cursor moves',function()
 keyboard,mouse={},{};cursorX,cursorY=300,300;ui:Start()
 local player=ui.sim.state.player
 player.x,player.y,player.yaw,player.displayYaw=0,0,0,0
 player.previousX,player.previousY,player.previousYaw,player.previousDisplayYaw=0,0,0,0
 ui.camera.yaw,ui.camera.renderYaw=0,0;ui:Update(0)
 mouse.LeftButton=true;fire(ui.input.frame,'OnMouseDown','LeftButton');ui:Update(0)
 cursorX=cursorX-40;ui:Update(.02)
 local orbit=ui.camera.yaw
 assert(math.abs(orbit)>.001,'drag did not orbit the scene camera')
 assert(math.abs(player.yaw)<1e-9,'LMB changed player facing')
 for i=1,10 do ui:Update(.01) end
 assert(math.abs(ui.camera.yaw-orbit)<1e-9,'holding a stationary cursor drifts the camera')
 mouse.LeftButton=nil;fire(ui.input.frame,'OnMouseUp','LeftButton')
 mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(0)
 assert(math.abs(player.yaw)<1e-9,'RMB press snaps player facing after a free orbit')
 assert(math.abs(ui.camera.yaw-orbit)<1e-9,'RMB press snaps the orbit camera')
 local time,x,y=ui.sim.state.time,player.x,player.y
 cursorX=cursorX+2;ui:Update(1/240)
 local delta=(player.yaw-ui.camera.yaw+math.pi)%(2*math.pi)-math.pi
 assert(math.abs(delta)<1e-9,'RMB cursor movement does not align player with the camera')
 assert(math.abs(ui.sim.state.time-time-1/240)<1e-9 and player.x==x and player.y==y,'stationary RMB input must advance time without translating')
 assert(math.abs((ui.renderer.playerActor.yaw-ui.camera.renderYaw+math.pi)%(2*math.pi)-math.pi)<1e-9,'stationary actor did not align in the same rendered sample')
 keyboard,mouse={},{};fire(ui.input.frame,'OnMouseUp','RightButton');ui.input:Acquire()
end)

test('240 FPS mouse movement survives quiet frames before fixed simulation ticks',function()
 keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start()
 local p=ui.sim.state.player
 p.x,p.y,p.yaw,p.displayYaw=0,0,0,0
 p.previousX,p.previousY,p.previousYaw,p.previousDisplayYaw=0,0,0,0
 ui.camera.yaw,ui.camera.renderYaw=0,0;ui:Update(0)
 mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
 keyboard.W=true;fire(ui.input.frame,'OnKeyDown','W')
 for frame=1,12 do
  if frame%2==1 then cursorX=cursorX+1 end
  ui:Update(1/240)
  if frame%4==0 then
   local error=(p.yaw-ui.camera.yaw+math.pi)%(2*math.pi)-math.pi
   assert(math.abs(error)<1e-9,'fixed tick lost mouse facing sampled on an earlier render frame')
   local dx,dy=p.x-p.previousX,p.y-p.previousY
   local c,s=math.cos(ui.camera.yaw),math.sin(ui.camera.yaw)
   assert(dx*c+dy*s>0 and math.abs(dx*s-dy*c)<1e-9,'W kept the old heading after the camera turned')
  end
 end
 keyboard,mouse={},{};fire(ui.input.frame,'OnMouseUp','RightButton');ui.input:Acquire()
end)

test('144 FPS straight mouse movement applies facing and translation on every render',function()
 local function angle(value) return (value+math.pi)%(2*math.pi)-math.pi end
 for _,key in ipairs({'W','S'}) do
  keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start()
  ui:Update(0)
  keyboard[key]=true;fire(ui.input.frame,'OnKeyDown',key)
  mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
  local lastBody,lastCamera,movedFrames=nil,nil,0
  for frame=1,48 do
   local time,x,y=ui.sim.state.time,ui.sim.state.player.x,ui.sim.state.player.y
   cursorX=cursorX+1;ui:Update(1/144)
   local player=ui.sim.state.player
   assert(math.abs(ui.sim.state.time-time-1/144)<1e-9,'movement did not consume this input frame')
   if math.abs(player.x-x)+math.abs(player.y-y)>1e-9 then movedFrames=movedFrames+1 end
   assert(math.abs(ui.renderer.sourcePlayer.x-player.x)<1e-9 and math.abs(ui.renderer.sourcePlayer.y-player.y)<1e-9,'presentation received stale simulation input')
   assert(math.abs(angle(player.yaw-ui.camera.yaw))<1e-9,key..': logical facing trails the current RMB camera')
   if frame>8 then
    local body,camera=ui.renderer.playerActor.yaw,ui.renderer.renderCamera.renderYaw
    assert(math.abs(angle(body-camera))<1e-9,key..': player body trails the live mouse camera')
    if lastBody then
     assert(math.abs(angle(body-lastBody)-angle(camera-lastCamera))<1e-9,key..': body rotation speed varies against a steady camera')
    end
    lastBody,lastCamera=body,camera
   end
  end
  assert(movedFrames==48,'some movement frames still wait for a mechanics tick')
  keyboard,mouse={},{};fire(ui.input.frame,'OnMouseUp','RightButton');ui.input:Acquire()
 end
end)

test('moving RMB strafe preserves body offsets at 60, 144 and 240 FPS, including fast turns',function()
 local function angle(value) return (value+math.pi)%(2*math.pi)-math.pi end
 local profiles={{'Q',math.pi/2},{'E',-math.pi/2},{'WQ',math.pi/4},{'WE',-math.pi/4},{'SQ',-math.pi/4},{'SE',math.pi/4}}
 for _,fps in ipairs({60,144,240}) do
  for _,speed in ipairs({-20,20}) do
   for _,profile in ipairs(profiles) do
    keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
    for key in profile[1]:gmatch('.') do keyboard[key]=true;fire(ui.input.frame,'OnKeyDown',key) end
    mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(0)
    cursorX=cursorX+.01
    for frame=1,math.ceil(fps*.3) do ui:Update(1/fps) end
    local lastBody,lastCamera
    for frame=1,math.ceil(fps*.4) do
     local time,px,py=ui.sim.state.time,ui.sim.state.player.x,ui.sim.state.player.y
     cursorX=cursorX-speed/(fps*.054);ui:Update(1/fps)
     local p=ui.sim.state.player
     if time==ui.sim.state.time then assert(p.x==px and p.y==py,'render-sampled facing changed fixed movement') end
     assert(math.abs(angle(p.yaw-ui.camera.yaw))<1e-9,'logical facing trails RMB during strafe')
     local body,camera=ui.renderer.playerActor.yaw,ui.renderer.renderCamera.renderYaw
     assert(math.abs(angle(body-camera-profile[2]))<1e-7,profile[1]..' body offset drifts during mouse turn at '..fps..' FPS')
     if lastBody then assert(math.abs(angle(body-lastBody)-angle(camera-lastCamera))<1e-7,'body reverses or catches up against a steady camera') end
     assert(math.abs(ui.renderer.renderCamera.targetX-ui.renderer.renderPlayer.x)<1e-9 and math.abs(ui.renderer.renderCamera.targetY-ui.renderer.renderPlayer.y)<1e-9,'camera translation diverges from rendered player')
     lastBody,lastCamera=body,camera
    end
    keyboard,mouse={},{};fire(ui.input.frame,'OnMouseUp','RightButton');ui.input:Acquire()
   end
  end
 end
end)

test('stationary and airborne RMB facing follows the camera in the same render',function()
 local function begin()
  keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
  keyboard.W=true;fire(ui.input.frame,'OnKeyDown','W')
  mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(0)
  cursorX=cursorX+1;ui:Update(1/60)
  assert(ui.camera.playerFacingYaw~=nil,'straight grounded mouse facing is unavailable')
 end

 begin()
 keyboard.W=nil;fire(ui.input.frame,'OnKeyUp','W');ui:Update(0)
 local player=ui.sim.state.player
 local yaw,time,x,y=player.yaw,ui.sim.state.time,player.x,player.y
 cursorX=cursorX+2;ui:Update(1/240)
 assert(player.yaw~=yaw,'stationary RMB delta did not update logical facing')
 assert(math.abs(ui.sim.state.time-time-1/240)<1e-9 and player.x==x and player.y==y,'stationary RMB input must advance time without translating')
 assert(math.abs((ui.renderer.playerActor.yaw-ui.camera.renderYaw+math.pi)%(2*math.pi)-math.pi)<1e-9,'stationary RMB actor trails the camera')

 begin()
 keyboard.SPACE=true;fire(ui.input.frame,'OnKeyDown','SPACE');ui:Update(1/60)
 player=ui.sim.state.player
 assert(player.z>0,'airborne RMB fixture did not jump')
 yaw=player.yaw
 cursorX=cursorX+2;ui:Update(1/240)
 assert(player.yaw~=yaw,'airborne RMB delta did not update logical facing')
 assert(ui.camera.playerFacingYaw~=nil,'airborne RMB facing was rejected')
 assert(math.abs((ui.renderer.playerActor.yaw-ui.renderer.renderCamera.playerFacingYaw+math.pi)%(2*math.pi)-math.pi)<1e-9,'airborne actor trails the presented RMB camera')
 keyboard,mouse={},{};fire(ui.input.frame,'OnMouseUp','RightButton');ui.input:Acquire()
end)

test('forced movement, death and inactive controls reject RMB facing',function()
 local function begin()
  keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
  mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(0)
  cursorX=cursorX+1;ui:Update(1/60)
  assert(ui.camera.playerFacingYaw~=nil,'RMB facing fixture did not align')
 end
 local cases={
  {'roll',function() assert(ui.sim:UseAbility('roll')) end},
  {'leap',function() assert(ui.sim:UseAbility('leap')) end},
  {'death',function() ui.sim:_kill('test') end},
 }
 for _,case in ipairs(cases) do
  begin();case[2]()
  local yaw=ui.sim.state.player.yaw
  cursorX=cursorX+2;ui:Update(1/240)
  assert(ui.sim.state.player.yaw==yaw,case[1]..' accepted RMB facing')
  assert(ui.camera.playerFacingYaw==nil,case[1]..' exposed rejected mouse-facing presentation')
 end

 begin();local yaw=ui.sim.state.player.yaw;ui:TogglePause();cursorX=cursorX+2;ui:Update(1/240)
 assert(ui.sim.state.player.yaw==yaw and ui.camera.playerFacingYaw==nil,'paused session accepted RMB facing')
 begin();yaw=ui.sim.state.player.yaw;mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton');cursorX=cursorX+2;ui:Update(1/240)
 assert(ui.sim.state.player.yaw==yaw and ui.camera.playerFacingYaw==nil,'released RMB continued facing')
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('both buttons align and move immediately; partial release preserves the remaining role',function()
 keyboard,mouse={},{};ui:Start()
 local originalEnabled,originalSpeed=cvars.enableMouseSpeed,cvars.mouseSpeed
 local player=ui.sim.state.player
 player.x,player.y,player.yaw,player.displayYaw=0,0,0,0
 player.previousX,player.previousY,player.previousYaw,player.previousDisplayYaw=0,0,0,0
 ui.camera.yaw,ui.camera.renderYaw=.75,.75
 mouse.LeftButton=true;fire(ui.input.frame,'OnMouseDown','LeftButton')
 ui:Update(0)
 assert(player.yaw==0,'LMB-only press changed player facing')
 mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
 local time=ui.sim.state.time
 ui:Update(1/240)
 assert(math.abs(ui.sim.state.time-time-1/240)<1e-9,'both-button movement must consume the current frame')
 assert(math.abs(player.yaw-.75)<1e-9,'both-button press did not align logical facing immediately')
 assert(math.abs((ui.renderer.playerActor.yaw-.75+math.pi)%(2*math.pi)-math.pi)<1e-9,'both-button press did not align actor immediately')
 assert(ui.input:Sample().forward==1,'both buttons do not report forward movement')
 keyboard.S=true;fire(ui.input.frame,'OnKeyDown','S')
 assert(ui.input:Sample().forward==0,'both buttons override a held backward key')
 assert(ui.input.mouse.active,'drag does not capture relative mouse input')
 assert(cvars.enableMouseSpeed=='1' and tonumber(cvars.mouseSpeed)==.1,'drag must retain its temporary cursor settings')
 keyboard.S=nil;fire(ui.input.frame,'OnKeyUp','S')
 local x,y=player.x,player.y
 ui:Update(1/60)
 local dx,dy=player.x-x,player.y-y
 assert(dx*math.cos(.75)+dy*math.sin(.75)>0,'both-button forward did not use aligned facing')
 mouse.LeftButton=nil;fire(ui.input.frame,'OnMouseUp','LeftButton')
 assert(ui.input.mouse.active,'partial release drops the remaining mouse capture')
 local rightOnly=ui.input:Sample()
 assert(rightOnly.forward==0 and rightOnly.lockFacing and rightOnly.yaw==ui.camera.yaw,'LMB release did not retain RMB-only role')
 assert(cvars.enableMouseSpeed=='1' and tonumber(cvars.mouseSpeed)==.1,'partial release must retain the cursor lease')
 mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton')
 assert(not ui.input.mouse.active,'final release retains mouse capture')
 assert(cvars.enableMouseSpeed==originalEnabled and cvars.mouseSpeed==originalSpeed,'final release changed mouse settings')
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('Both-to-RMB applies post-release residual to camera and facing without a relative reread',function()
 local function angle(value) return (value+math.pi)%(2*math.pi)-math.pi end
 keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
 local originalEnabled,originalSpeed=cvars.enableMouseSpeed,cvars.mouseSpeed
 local player=ui.sim.state.player
 player.yaw,player.displayYaw,player.previousYaw,player.previousDisplayYaw=0,0,0,0
 ui.camera.yaw,ui.camera.renderYaw,ui.camera.pitch=0,0,.5
 mouse.LeftButton,mouse.RightButton=true,true
 fire(ui.input.frame,'OnMouseDown','LeftButton');fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(0)
 local reads=deltaReads
 cursorX,cursorY=cursorX+2,cursorY+1
 mouse.LeftButton=nil;fire(ui.input.frame,'OnMouseUp','LeftButton')
 local releaseYaw,releasePitch=ui.camera.yaw,ui.camera.pitch
 assert(deltaReads==reads,'Both-to-RMB mouse-up reread relative delta')
 cursorX,cursorY=cursorX+1,cursorY+.5
 ui:Update(1/240)
 local yaw,pitch=ui.camera.yaw,ui.camera.pitch
 assert(deltaReads==reads,'Both-to-RMB cached sample reread relative delta')
 assert(math.abs(angle(yaw-releaseYaw))>.001 and pitch<releasePitch,'Both-to-RMB lost post-release yaw or pitch residual')
 assert(math.abs(angle(player.yaw-yaw))<1e-9,'remaining RMB did not face final camera yaw')
 assert(math.abs(angle(ui.renderer.playerActor.yaw-yaw))<1e-9,'remaining RMB actor did not face final camera yaw')
 assert(ui.input.buttons.RightButton and not ui.input.buttons.LeftButton,'Both-to-RMB lost remaining button role')
 ui:Update(1/240)
 assert(math.abs(angle(ui.camera.yaw-yaw))<1e-9 and math.abs(ui.camera.pitch-pitch)<1e-9,'Both-to-RMB residual replayed')
 assert(math.abs(angle(player.yaw-yaw))<1e-9 and math.abs(angle(ui.renderer.playerActor.yaw-yaw))<1e-9,'Both-to-RMB facing drifted after residual')
 mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton')
 assert(cvars.enableMouseSpeed==originalEnabled and cvars.mouseSpeed==originalSpeed,'Both-to-RMB changed mouse CVars')
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('Both-to-LMB applies post-release residual to camera while preserving last RMB facing',function()
 local function angle(value) return (value+math.pi)%(2*math.pi)-math.pi end
 keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
 local originalEnabled,originalSpeed=cvars.enableMouseSpeed,cvars.mouseSpeed
 local player=ui.sim.state.player
 player.yaw,player.displayYaw,player.previousYaw,player.previousDisplayYaw=0,0,0,0
 ui.camera.yaw,ui.camera.renderYaw,ui.camera.pitch=0,0,.5
 mouse.LeftButton,mouse.RightButton=true,true
 fire(ui.input.frame,'OnMouseDown','LeftButton');fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(0)
 local reads=deltaReads
 cursorX,cursorY=cursorX+2,cursorY+1
 mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton')
 local releaseYaw,releasePitch=ui.camera.yaw,ui.camera.pitch
 assert(deltaReads==reads,'Both-to-LMB mouse-up reread relative delta')
 cursorX,cursorY=cursorX+1,cursorY+.5
 ui:Update(1/240)
 local yaw,pitch=ui.camera.yaw,ui.camera.pitch
 assert(deltaReads==reads,'Both-to-LMB cached sample reread relative delta')
 assert(math.abs(angle(yaw-releaseYaw))>.001 and pitch<releasePitch,'Both-to-LMB lost camera-only yaw or pitch residual')
 assert(math.abs(angle(player.yaw-releaseYaw))<1e-9,'Both-to-LMB changed logical facing after RMB release')
 assert(math.abs(angle(ui.renderer.playerActor.yaw-releaseYaw))<1e-9,'Both-to-LMB actor followed LMB-only orbit')
 assert(ui.input.buttons.LeftButton and not ui.input.buttons.RightButton,'Both-to-LMB lost remaining button role')
 ui:Update(1/240)
 assert(math.abs(angle(ui.camera.yaw-yaw))<1e-9 and math.abs(ui.camera.pitch-pitch)<1e-9,'Both-to-LMB residual replayed')
 assert(math.abs(angle(player.yaw-releaseYaw))<1e-9 and math.abs(angle(ui.renderer.playerActor.yaw-releaseYaw))<1e-9,'Both-to-LMB last RMB facing drifted')
 mouse.LeftButton=nil;fire(ui.input.frame,'OnMouseUp','LeftButton')
 assert(cvars.enableMouseSpeed==originalEnabled and cvars.mouseSpeed==originalSpeed,'Both-to-LMB changed mouse CVars')
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('quick RMB delta before the first sample survives mouse-up once at 60, 144 and 240 FPS',function()
 local function angle(value) return (value+math.pi)%(2*math.pi)-math.pi end
 for _,fps in ipairs({60,144,240}) do
  keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
  local player=ui.sim.state.player
  player.yaw,player.displayYaw,player.previousYaw,player.previousDisplayYaw=0,0,0,0
  ui.camera.yaw,ui.camera.renderYaw=0,0
  local startPitch=ui.camera.pitch
  mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
  cursorX,cursorY=cursorX+2,cursorY+1
  local reads=deltaReads
  mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton')
  assert(deltaReads==reads,'quick mouse-up read frame-wide relative delta at '..fps..' FPS')
  ui:Update(1/fps)
  local yaw,pitch=ui.camera.yaw,ui.camera.pitch
  assert(math.abs(yaw)>.001,'final RMB delta was dropped at '..fps..' FPS')
  assert(pitch<startPitch,'quick absolute residual used relative pitch direction at '..fps..' FPS')
  assert(math.abs(angle(player.yaw-yaw))<1e-9,'final RMB facing did not reach logical orientation at '..fps..' FPS')
  assert(math.abs(angle(ui.renderer.playerActor.yaw-yaw))<1e-9,'final RMB facing did not reach actor at '..fps..' FPS')
  for frame=1,math.ceil(fps/60)+2 do ui:Update(1/fps) end
  assert(math.abs(angle(ui.camera.yaw-yaw))<1e-9,'released RMB delta turned camera twice at '..fps..' FPS')
  assert(math.abs(ui.camera.pitch-pitch)<1e-9,'released RMB delta changed pitch twice at '..fps..' FPS')
  assert(math.abs(angle(player.yaw-yaw))<1e-9,'released RMB facing did not persist through a fixed tick at '..fps..' FPS')
  assert(math.abs(angle(ui.renderer.playerActor.yaw-yaw))<1e-9,'released RMB actor facing drifted after a fixed tick at '..fps..' FPS')
 end
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('cursor sample followed by mouse-up in the same frame applies yaw and pitch once',function()
 keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
 local player=ui.sim.state.player
 player.yaw,player.displayYaw,player.previousYaw,player.previousDisplayYaw=0,0,0,0
 ui.camera.yaw,ui.camera.renderYaw,ui.camera.pitch=0,0,.5
 mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(0)
 cursorX,cursorY=cursorX+2,cursorY-1
 rawUIUpdate(ui,1/240)
 local yaw,pitch,reads=ui.camera.yaw,ui.camera.pitch,deltaReads
 assert(math.abs(yaw)>.001 and pitch>.5,'relative sample did not apply yaw and pitch')
 assert(math.abs((player.yaw-yaw+math.pi)%(2*math.pi)-math.pi)<1e-9,'relative sample did not align logical facing')
 mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton')
 assert(deltaReads==reads,'same-frame mouse-up reread frame-wide relative delta')
 assert(ui.camera.yaw==yaw and ui.camera.pitch==pitch,'same-frame mouse-up applied the cursor delta twice')
 deltaCursorX,deltaCursorY=cursorX,cursorY
 ui:Update(1/240)
 assert(ui.camera.yaw==yaw and ui.camera.pitch==pitch,'post-release frame replayed sampled cursor delta')
 assert(math.abs((player.yaw-yaw+math.pi)%(2*math.pi)-math.pi)<1e-9,'sampled facing changed after release')
 assert(math.abs((ui.renderer.playerActor.yaw-yaw+math.pi)%(2*math.pi)-math.pi)<1e-9,'sampled actor facing changed after release')
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('every UI exit releases dragging and restores the original mouse settings',function()
 local originalEnabled,originalSpeed=cvars.enableMouseSpeed,cvars.mouseSpeed
 local exits={
  {'menu',function() ui:SetMenuVisible(true) end},
  {'modal',function() ui:ShowHelp() end},
  {'hide',function() ui:Hide() end},
  {'focus',function() focus={};ui:Update(.01);focus=nil end},
  {'combat',function() combat=true;fire(events,'OnEvent','PLAYER_REGEN_DISABLED');combat=false end},
  {'error',function()
   local render=ui.renderer.Render;ui.renderer.Render=function() error('deliberate drag render failure') end
   fire(ui.frame,'OnUpdate',.01);ui.renderer.Render=render
  end},
  {'logout',function()
   for _,frame in ipairs(frames) do if frame.events.PLAYER_LOGOUT and frame.scripts.OnEvent then fire(frame,'OnEvent','PLAYER_LOGOUT') end end
  end},
 }
 for _,exit in ipairs(exits) do
  keyboard,mouse={},{};openArena();ui:Start()
  mouse.LeftButton=true;fire(ui.input.frame,'OnMouseDown','LeftButton')
   assert(ui.input.mouse.active,exit[1]..': drag capture did not start')
   assert(cvars.enableMouseSpeed=='1' and tonumber(cvars.mouseSpeed)==.1,exit[1]..': drag has no cursor lease')
  exit[2]()
   assert(not ui.input.mouse.active,exit[1]..': mouse capture was not released')
   assert(cvars.enableMouseSpeed==originalEnabled and cvars.mouseSpeed==originalSpeed,exit[1]..': exit changed mouse settings')
 end
 keyboard,mouse={},{};openArena();ui:Start()
end)

test('RMB plus every WASD direction follows the sampled camera while sweeping at 60, 144 and 240 FPS',function()
 local cases={{'W',1,0},{'S',-1,0},{'A',0,1},{'D',0,-1},
              {'WA',1,1},{'WD',1,-1},{'SA',-1,1},{'SD',-1,-1}}
 for _,fps in ipairs({60,144,240}) do
  for _,case in ipairs(cases) do
   keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
   local p=ui.sim.state.player
   p.x,p.y,p.previousX,p.previousY=0,0,0,0
   p.yaw,p.displayYaw,p.previousYaw,p.previousDisplayYaw=0,0,0,0
   ui.camera.yaw,ui.camera.renderYaw,ui.camera.pitch=0,0,.5
   for key in case[1]:gmatch('.') do keyboard[key]=true;fire(ui.input.frame,'OnKeyDown',key) end
   mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
   for frame=1,fps/2 do
    local x,y,time=p.x,p.y,ui.sim.state.time
    cursorX=cursorX+20/fps
    ui:Update(1/fps)
    local yaw=ui.camera.yaw
    assert(math.abs((p.yaw-yaw+math.pi)%(2*math.pi)-math.pi)<1e-9,'RMB heading trails mouse for '..case[1])
    if ui.sim.state.time>time then
     local dx,dy=p.x-x,p.y-y
     local forward=dx*math.cos(yaw)+dy*math.sin(yaw)
     local strafe=(-dx*math.sin(yaw)+dy*math.cos(yaw))*(ui.renderer.lateralInputSign or 1)
     local distance=math.sqrt(dx*dx+dy*dy)
     local norm=math.sqrt(case[2]^2+case[3]^2)
     assert(distance>0,'WASD did not move for '..case[1])
     assert(math.abs(forward/distance-case[2]/norm)<1e-8,'forward movement used old camera heading for '..case[1])
     assert(math.abs(strafe/distance-case[3]/norm)<1e-8,'strafe movement used old camera heading for '..case[1])
    end
   end
   local yaw,pitch=ui.camera.yaw,ui.camera.pitch
   mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton')
   assert(ui.camera.yaw==yaw and ui.camera.pitch==pitch,'WASD/RMB release changes camera angle')
  end
 end
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('small RMB pitch changes reach both scene cameras directly in fullscreen and windowed mode',function()
 local yawSpeed,pitchSpeed=cvars.cameraYawMoveSpeed,cvars.cameraPitchMoveSpeed
 local wasFullscreen=ui.options.fullscreen
 cvars.cameraYawMoveSpeed,cvars.cameraPitchMoveSpeed='270','45'
 for _,fullscreen in ipairs({true,false}) do
  for _,fps in ipairs({60,144,240}) do
   keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:SetFullscreen(fullscreen);ui:Start();ui:Update(0)
   ui.camera.pitch=.5
   local expected=.5
   mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
   for i=1,48 do
    local dy=i<=24 and .125 or -.125
    cursorY=cursorY+dy
    expected=expected-dy*.054*(45/180)
    ui:Update(1/fps)
    assert(math.abs(ui.camera.pitch-expected)<1e-9,'vertical input uses horizontal speed or loses fractional motion')
    assert(math.abs(ui.renderer.frame.cameraPitch-ui.renderer.renderCamera.pitch)<1e-9,'character scene and presented view disagree')
    local floorScene=ui.renderer.assets.floor[1].actor.parent
    assert(floorScene==ui.renderer.frame and math.abs(floorScene.cameraPitch-ui.renderer.renderCamera.pitch)<1e-9,'floor and character must use the same presented camera')
   end
   assert(math.abs(ui.camera.pitch-.5)<1e-9,'vertical direction reversal does not return to the starting angle')
   mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton')
   local pitch=ui.camera.pitch;ui:Update(1/fps)
   assert(ui.camera.pitch==pitch,'release adds a vertical camera jump')
  end
 end
 cvars.cameraYawMoveSpeed,cvars.cameraPitchMoveSpeed=yawSpeed,pitchSpeed
 keyboard,mouse={},{};ui:SetFullscreen(wasFullscreen);ui.input:Acquire()
end)

test('RMB strafe reaches the drawn camera immediately, including taps shorter than a mechanics step',function()
 for _,fps in ipairs({144,240}) do
  keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
  local p=ui.sim.state.player
  p.x,p.y,p.previousX,p.previousY=20,0,20,0
  p.yaw,p.previousYaw,p.displayYaw,p.previousDisplayYaw=math.pi,math.pi,math.pi,math.pi
  ui.camera.yaw=math.pi
  mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
  local x,y=p.x,p.y
  keyboard.A=true;fire(ui.input.frame,'OnKeyDown','A')
  ui:Update(1/fps)
  local sign=ui.renderer.lateralInputSign or 1
  assert(math.abs(p.y-(y-7/fps*sign))<1e-9,'short strafe input waits for a mechanics tick')
  assert(math.abs(ui.renderer.renderPlayer.y-p.y)<1e-9,'drawn player uses an older position than the camera heading')
  assert(math.abs(ui.camera.targetY-p.y)<1e-9,'camera follows a delayed strafe position')
  keyboard.A=nil;fire(ui.input.frame,'OnKeyUp','A');keyboard.D=true;fire(ui.input.frame,'OnKeyDown','D')
  ui:Update(1/fps)
  assert(math.abs(p.x-x)<1e-9 and math.abs(p.y-y)<1e-9,'opposite short strafe taps have unequal displacement')
  keyboard.D=nil;fire(ui.input.frame,'OnKeyUp','D');ui:Update(1/fps)
  assert(math.abs(p.y-y)<1e-9,'releasing strafe leaves a simulation movement tail')
  for i=1,math.ceil(EL.ViewMotion.WINDOW*fps)+1 do ui:Update(1/fps) end
  assert(math.abs(ui.renderer.renderPlayer.y-y)<1e-9,'stopped presentation exceeds its bounded window')
 end
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('circle strafing holds a fixed target at the same screen position through direction changes',function()
 local function angle(value) return (value+math.pi)%(2*math.pi)-math.pi end
 local worstScreen,worstPosition,cases=0,0,0
 for _,fullscreen in ipairs({true,false}) do
  for _,intervals in ipairs({{1/60},{1/144},{1/240},{1/75,1/165,1/90,1/240}}) do
   keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:SetFullscreen(fullscreen);ui:Start();ui:Update(0)
   ui.sim._queue,ui.sim._queueIndex={},1
   ui.sim.state.pools,ui.sim.state.waves={},{}
   local p=ui.sim.state.player
   p.x,p.y,p.previousX,p.previousY=28,0,28,0
   p.yaw,p.previousYaw,p.displayYaw,p.previousDisplayYaw=math.pi,math.pi,math.pi,math.pi
   ui.sim.state.boss.x,ui.sim.state.boss.y,ui.sim.state.boss.z=0,0,0
   ui.camera.yaw,ui.camera.pitch=math.pi,.35
   mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
   local expectedX,expectedY,elapsed,index=28,0,0,0
   while elapsed<1.5-1e-9 do
    index=index+1
    local dt=math.min(intervals[(index-1)%#intervals+1],1.5-elapsed)
    local left=math.floor(elapsed/.25)%2==0
    keyboard.A,keyboard.D=left or nil,not left or nil
    fire(ui.input.frame,left and 'OnKeyDown' or 'OnKeyUp','A')
    fire(ui.input.frame,left and 'OnKeyUp' or 'OnKeyDown','D')
    local sign=(left and 1 or -1)*(ui.renderer.lateralInputSign or 1)
    local radius=math.sqrt(expectedX^2+expectedY^2)
    local theta=math.atan2(expectedY,expectedX)-sign*math.asin(7*dt/radius)
    local nextRadius=math.sqrt(radius^2-(7*dt)^2)
    expectedX,expectedY=nextRadius*math.cos(theta),nextRadius*math.sin(theta)
    local yaw=angle(theta+math.pi)
    local gain=.054*(tonumber(cvars.cameraYawMoveSpeed)/180)*(ui.options.mouseSensitivity/.006)
    cursorX=cursorX-angle(yaw-ui.camera.yaw)/gain
    ui:Update(dt)
    local sx=ui.renderer:Project(0,0,0)
    assert(sx,'fixed target left the camera')
    worstScreen=math.max(worstScreen,math.abs(sx-ui.renderer.ox))
    worstPosition=math.max(worstPosition,math.sqrt((p.x-expectedX)^2+(p.y-expectedY)^2))
    assert(math.abs(ui.renderer.renderCamera.targetX-ui.renderer.renderPlayer.x)<1e-9 and math.abs(ui.renderer.renderCamera.targetY-ui.renderer.renderPlayer.y)<1e-9,'camera/player use different translation times')
    elapsed=elapsed+dt
   end
   cases=cases+1
  end
 end
 print(string.format('Circle strafe: %d cases, max target displacement %.9f UI units, max trajectory error %.9f yards',cases,worstScreen,worstPosition))
 -- Averaging a short curved pose introduces a subpixel geometric remainder;
 -- retain a 0.0001 UI-unit bound and the original simulation accuracy bound.
 assert(worstScreen<1e-4 and worstPosition<1e-7,'target tracking mixes unrelated camera/player poses or changes the trajectory')
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('recorded input retains accepted sensitivity while the coherent view settles within 24 ms',function()
 local savedYaw,savedPitch=cvars.cameraYawMoveSpeed,cvars.cameraPitchMoveSpeed
 cvars.cameraYawMoveSpeed,cvars.cameraPitchMoveSpeed='180','90'
 keyboard,mouse={},{};cursorX,cursorY=300,300;openArena();ui:Start();ui:Update(0)
 ui.sim._queue,ui.sim._queueIndex={},1
 ui.sim.state.pools,ui.sim.state.waves={},{}
 ui.sim.state.player.x,ui.sim.state.player.y=0,0
 ui.camera.yaw,ui.camera.pitch=0,.6
 keyboard.A=true;fire(ui.input.frame,'OnKeyDown','A')
 mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
 local fixture=assert(loadfile('tests/recorded_mouse_fixture.lua'))()
 local worstYaw,worstPitch,oldWorst=0,0,0
 local shownYaw,shownPitch,maxShownYaw,maxShownPitch=nil,nil,0,0
 local rawVelocity,viewVelocity,rawJitter,viewJitter={0,0},{0,0},{0,0},{0,0}
 local expectedYaw,expectedPitch=0,.6
 for _,row in ipairs(fixture) do
  local yaw,pitch=ui.camera.yaw,ui.camera.pitch
  cursorX,cursorY=cursorX+row[2],cursorY+row[3]
  ui:Update(row[1])
  local shown=ui.renderer.renderCamera
  if shownYaw then
   maxShownYaw=math.max(maxShownYaw,math.abs((shown.yaw-shownYaw+math.pi)%(2*math.pi)-math.pi))
   maxShownPitch=math.max(maxShownPitch,math.abs(shown.pitch-shownPitch))
   local raw={((ui.camera.yaw-yaw+math.pi)%(2*math.pi)-math.pi)/row[1],(ui.camera.pitch-pitch)/row[1]}
   local view={((shown.yaw-shownYaw+math.pi)%(2*math.pi)-math.pi)/row[1],(shown.pitch-shownPitch)/row[1]}
   for axis=1,2 do
    rawJitter[axis]=rawJitter[axis]+(raw[axis]-rawVelocity[axis])^2
    viewJitter[axis]=viewJitter[axis]+(view[axis]-viewVelocity[axis])^2
    rawVelocity[axis],viewVelocity[axis]=raw[axis],view[axis]
   end
  end
  shownYaw,shownPitch=shown.yaw,shown.pitch
  expectedYaw=(expectedYaw-row[2]*.054+math.pi)%(2*math.pi)-math.pi
  expectedPitch=math.max(0,math.min(math.pi*.49,expectedPitch-row[3]*.027))
  assert(math.abs((ui.camera.yaw-expectedYaw+math.pi)%(2*math.pi)-math.pi)<1e-9,'accepted yaw response changed')
  assert(math.abs(ui.camera.pitch-expectedPitch)<1e-9,'accepted pitch response changed')
  local turn=math.abs((ui.camera.yaw-yaw+math.pi)%(2*math.pi)-math.pi)
  worstYaw=math.max(worstYaw,turn)
  worstPitch=math.max(worstPitch,math.abs(ui.camera.pitch-pitch))
  oldWorst=math.max(oldWorst,math.abs(row[2])*.054)
  if row[2]==0 then assert(turn<1e-9,'quiet X sample must not extrapolate a camera turn') end
  if row[3]==0 then assert(ui.camera.pitch==pitch,'quiet Y sample must not extrapolate pitch') end
 end
 assert(oldWorst>math.rad(1.6),'fixture must reproduce the reported coarse input')
 assert(math.abs(worstYaw-oldWorst)<1e-9,'accepted angular gain changed')
 assert(cvars.mouseSpeed=='0.1','accepted physical cursor setting changed')
 local yaw,pitch=ui.camera.yaw,ui.camera.pitch
 keyboard.A=nil;fire(ui.input.frame,'OnKeyUp','A')
 mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton');ui:Update(1/240)
 assert(ui.camera.yaw==yaw and ui.camera.pitch==pitch,'release leaves a camera correction tail')
 print(string.format('Recorded mouse: %d transitions retain input sensitivity; view max yaw %.6f -> %.6f, pitch %.6f -> %.6f degrees (offline replay)',#fixture,math.deg(worstYaw),math.deg(maxShownYaw),math.deg(worstPitch),math.deg(maxShownPitch)))
 print(string.format('Recorded angular velocity change RMS ratio: yaw %.6f, pitch %.6f',math.sqrt(viewJitter[1]/rawJitter[1]),math.sqrt(viewJitter[2]/rawJitter[2])))
 -- Variable frame duration and consecutive cursor counts can increase the
 -- largest individual displayed step. Compare the velocity discontinuities
 -- across the complete recording, keeping raw angle equality above as a gate.
 -- 0.6.7 measured RMS ratios .134984/.132700 on this exact recording.
 -- Require the segment integral to improve both axes, alongside unchanged
 -- raw input and the independent variable-cadence analytic regression.
 for axis=1,2 do assert(viewJitter[axis]<rawJitter[axis]*.0121,'segment presentation regresses to the 0.6.7 velocity discontinuities') end
 for i=1,6 do ui:Update(1/240) end
 local shown=ui.renderer.renderCamera
 assert(math.abs((shown.yaw-yaw+math.pi)%(2*math.pi)-math.pi)<1e-9 and math.abs(shown.pitch-pitch)<1e-9,'presented view has a release tail beyond 24 ms')
 cvars.cameraYawMoveSpeed,cvars.cameraPitchMoveSpeed=savedYaw,savedPitch
 keyboard,mouse={},{};ui.input:Acquire()
end)

test('jump is a single edge',function() ui:Start();keyboard.SPACE=true;ui.input:KeyDown('SPACE');assert(ui.input:Sample().jump);ui.input:KeyDown('SPACE');assert(not ui.input:Sample().jump);keyboard.SPACE=nil;fire(ui.input.frame,'OnKeyUp','SPACE');ui.input:KeyDown('SPACE');assert(ui.input:Sample().jump);keyboard={} end)
test('binding reset updates label and storage',function() ui:ShowSettings();ui.input:BeginBinding('ability');ui.input:KeyDown('G');assert(ui.input:Binding('ability')=='G');ui:ShowSettings();clickText(ui,'Reset custom bindings');assert(ui.input:Binding('ability')=='F' and EL.Store.GetOptions().bindings.ability=='F') end)
test('teleport setup works from abilities modal',function() ui:Start();ui:ShowAbilities();clickText(ui,'Place teleport point');assert(ui.sim.state.abilities.teleport,'opening modal paused run so setup always fails') end)
test('gateway setup works from abilities modal',function() ui:Start();ui:ShowAbilities();clickText(ui,'Place gateway');assert(ui.sim.state.abilities.gateway,'opening modal paused run so setup always fails') end)
test('paused leap does not arm unusable aim',function() ui:Start();ui:TogglePause();ui.options.selectedAbility='leap';ui:UseSelectedAbility();assert(not ui.aiming,'paused leap arms target then fails on click') end)
test('combat releases capture without protected reconfiguration',function() ui:Start();ui:ShowHelp();combat=true;fire(events,'OnEvent','PLAYER_REGEN_DISABLED');assert(not ui.frame:IsShown() and not ui.input.active and not ui.input.frame:IsShown());assert(not ui.modalBlocker:IsShown(),'combat hide leaves modal click blocker');assert(ui.sim.state.interrupted);assert(not ui.frame.scripts.OnUpdate);combat=false;openArena() end)
test('simulation renderer hazard contracts',function() ui:Start();ui.sim:Advance(.5,{});ui.sim:Advance(.5,{});assert(ui.sim.state.slam and ui.sim.state.slam.ends);ui:Update(.1);for i=1,14 do ui.sim:Advance(.5,{}) end;for _,p in ipairs(ui.sim.state.pools) do assert(p.radius==10) end;for _,w in ipairs(ui.sim.state.waves) do assert(w.radius==3.875) end;ui:Update(.1) end)
test('frontal center warning is visible without hints and clears after the cast',function()
 ui.options.hints=false;ui:Start();ui.renderer:SetHints(false)
 ui.sim.state.frontal={x=0,y=0,yaw=0,starts=0,ends=5,width=math.pi/2}
 ui:Update(.1)
 assert(ui.centerText.text=='Frontal - move out of its path','active frontal has no center warning with hints off')
 ui.sim.state.frontal=nil;ui:Update(.1)
 assert(ui.centerText.text=='','finished frontal leaves a stale center warning')
end)

test('cast countdown follows active mechanic',function()
 ui:Start();ui.sim:Advance(.5,{});ui.sim:Advance(.5,{});ui:Update(.1);assert(ui.castFrame:IsShown() and ui.castText.text:find('Slam'));assert(ui.castFill:GetWidth()>1);ui.sim.state.slam=nil;ui.sim.state.frontal={x=0,y=0,yaw=0,starts=ui.sim.state.time,ends=ui.sim.state.time+5};ui:Update(.1);assert(ui.castText.text:find('Frontal'));ui.sim.state.frontal=nil;ui:Update(.1);assert(not ui.castFrame:IsShown())
end)
test('completed results record once and survive reload',function()
 if ui.sim then ui.sim:Destroy();ui.sim=nil end;EL.Store.Initialize(nil);ui:Start();while ui.sim.state.status=='running' do ui.sim:Advance(.5,{}) end;ui:Update(.1);local history=EL.Store.GetHistory();assert(#history==1 and history[1].completed);assert(ui.lastRecord.saved);ui:Update(.1);assert(#EL.Store.GetHistory()==1);local old=EL.Store.db;EL.Store.Initialize(old);assert(#EL.Store.GetHistory()==1 and #EL.Store.GetBoard('reference',1)==1)
end)
test('completed HUD keeps final score visible',function() ui.recorded=false;ui:Update(.1);local summary=ui.centerText.text;ui:Update(.1);assert(ui.centerText.text==summary,'next HUD update erases final score') end)
test('assisted scores stay out of normal board',function() local before=#EL.Store.GetBoard('reference',1);ui:Start();ui:TogglePause();ui:TogglePause();while ui.sim.state.status=='running' do ui.sim:Advance(.5,{}) end;ui:Update(.1);assert(#EL.Store.GetBoard('reference',1)==before);assert(#EL.Store.GetBoard('assisted',1)==1) end)
test('pause key repeat remains paused until release',function() ui:Start();keyboard.P=true;ui.input:KeyDown('P');assert(ui.sim.state.status=='paused');ui.input:KeyDown('P');assert(ui.sim.state.status=='paused','Clear removes pause key edge latch');keyboard.P=nil;fire(ui.input.frame,'OnKeyUp','P') end)
test('modal close preserves existing user pause',function() ui:Start();ui:TogglePause();ui:ShowHelp();ui:ShowSettings();ui:CloseModal();assert(ui.sim.state.status=='paused') end)
test('modal nesting returns running state',function() ui:Start();ui:ShowHelp();ui:ShowSettings();ui:CloseModal();assert(ui.sim.state.status=='running' and ui.sim.state.assisted) end)
test('abandoned run enters history without a leaderboard result',function()
 ui:Start();ui.sim:Advance(.5,{});local before=#EL.Store.GetHistory();ui:Start(true);local h=EL.Store.GetHistory();assert(#h==before+1 and h[1].interrupted and not h[1].highscoreEligible and not h[1].completed)
end)
test('unloaded models do not advance invisible hazards',function()
 ui:Start();ui.renderer.diagnostics.playerModel='loading';ui:Update(.1);assert(ui.sim.state.elapsed==0);ui.renderer.diagnostics.playerModel='ready';ui.renderer.diagnostics.bossModel='ready';ui:Update(.1);assert(ui.sim.state.elapsed>0)
end)
test('render overflow pauses and invalidates the result',function()
 ui:Start();for i=1,513 do ui.sim.state.waves[i]={id=i,x=20,y=0,previousX=20,previousY=0,dx=0,dy=0,radius=3.875,alpha=1} end;ui:Update(.1);assert(ui.sim.state.status=='paused' and ui.sim.state.interrupted and ui.renderFailure)
end)
test('runtime drawing error releases all inputs',function()
 ui:Start();local render=ui.renderer.Render;ui.renderer.Render=function() error('deliberate render failure') end;fire(ui.frame,'OnUpdate',.1);assert(not ui.frame:IsShown() and not ui.input.active and not ui.frame.scripts.OnUpdate);ui.renderer.Render=render;openArena()
end)
test('Sszorak selection exposes only Tempest starting points',function()
 keyboard,mouse={},{};openArena();ui:ShowEncounters();clickText(ui,"Past Raids");clickText(ui,"Sszorak")
 assert(ui.options.scenario=='sszorak' and not ui.modal:IsShown() and ui.menuVisible)
 assert(ui.drillOptionsButton:IsShown() and ui.trainingButton.caption.text=='Encounters')
 ui:ShowTrainingTools()
 clickText(ui,'Middle')
 assert(ui.options.sszorakDrill=='tempest' and EL.Store.GetOptions().sszorakCheckpoint==2)
 clickText(ui,'Start training');ui:Update(0);ui:Update(.1)
 assert(ui.sim.state.scenario=='sszorak' and ui.sim.state.time>16 and not ui.loadingScene)
 assert(ui.renderer.encounter=='sszorak' and ui.renderer.bossActor:IsShown() and ui.renderer.bossActor.displayID==142788)
 assert(ui.renderer.bossLabel.text=='Sszorak' and ui.renderer.tempestRenderer)
 assert(ui.renderer.assets.floor[1].radius==42)
 assert(ui.checkpointButton:IsShown() and ui.replayButton:IsShown())
end)
test('Sszorak renderer reuses geometry and clears old encounter effects',function()
 ui.options.sszorakDrill='combined';ui.options.sszorakCheckpoint=2;ui:SaveOptions();ui:Start();ui:Update(0)
 local count=#frames;local tornado=ui.renderer.tempestRenderer.tornadoes[1]
 for i=1,20 do ui:Update(.1) end
 assert(#frames==count and ui.renderer.tempestRenderer.tornadoes[1]==tornado)
 assert(tornado.actor:IsShown() and tornado.actor.fileID==2529592,'active tornado has no native model')
 ui.options.scenario='rashok';ui:SaveOptions();ui:Start();now=now+1;ui:Update(.1)
 assert(not tornado.actor:IsShown() and ui.renderer.assets.floor[1].radius==100)
 assert(ui.renderer.encounter=='rashok' and not ui.rehearsal)
 assert(not ui.checkpointButton:IsShown())
end)
test('mistake replay freezes live state and abilities while allowing camera orbit',function()
 ui.options.scenario='sszorak';ui.options.sszorakDrill='tempest';ui.options.sszorakCheckpoint=1;ui:SaveOptions();ui:Start();ui:Update(0)
 ui.sim._checkHazards=function() end
 for i=1,60 do ui:Update(1/60) end
 ui.sim.state.failureSerial=1;ui.sim.state.failure={serial=1,reason='Tempest tornado',time=ui.sim.state.time,x=0,y=-8}
 ui.sim:_kill('Tempest tornado');ui:Update(0)
 assert(ui.rehearsal.frozen);local time=ui.sim.state.time;local yaw,pitch=ui.camera.yaw,ui.camera.pitch
 ui:BeginReplay();assert(ui.replay and ui.sim.state.status=='paused' and ui.replayBar:IsShown())
 mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton');ui:Update(1/60)
 cursorX,cursorY=cursorX+5,cursorY+3;ui:Update(1/60)
 assert(ui.camera.yaw~=yaw and ui.sim.state.time==time)
 ui:UseAbility('blink');ui:Revive();assert(ui.sim.state.player.dead and not ui.sim.state.abilities.cooldowns.blink)
 ui:SeekReplay(-1);ui:Update(.1);assert(ui.sim.state.time==time)
 mouse.RightButton=nil;fire(ui.input.frame,'OnMouseUp','RightButton')
 ui:EndReplay();assert(not ui.replay and not ui.replayBar:IsShown() and ui.sim.state.status=='running')
 assert(ui.camera.yaw==yaw and ui.camera.pitch==pitch)
end)
test('checkpoint retry exits replay and restores seed, mechanics and unranked status',function()
 local seed=ui.sim.options.seed;ui:BeginReplay();ui:RetryCheckpoint()
 assert(not ui.replay and ui.sim.rewound and ui.sim.state.status=='running' and ui.sim.state.assisted)
 assert(ui.sim.options.seed==seed and not ui.sim.state.player.dead and not ui.rehearsal.frozen)
 assert(ui.renderer.replayTrail==nil and not ui.replayBar:IsShown())
 ui.sim._checkHazards=function() end;ui.sim._moveWaves=function() end
 while ui.sim.state.status=='running' do ui.sim:Advance(.5,{}) end
 ui:Update(.1);assert(ui.lastRecord.saved and not ui.lastRecord.entry.highscoreEligible)
 assert(ui.lastRecord.entry.version==ui.sim.version)
end)
test('leaving replay transfers pause ownership to open menus and modals',function()
 ui:SetFullscreen(true);ui:Start();ui.sim.state.failureSerial=1;ui.sim.state.failure={serial=1,reason='Tempest tornado',time=ui.sim.state.time,x=0,y=-8}
 ui.sim:_kill('Tempest tornado');ui:Update(0);ui:BeginReplay()
 ui:SetMenuVisible(true);ui:EndReplay()
 assert(ui.sim.state.status=='paused' and ui.menuResume)
 ui:SetMenuVisible(false);assert(ui.sim.state.status=='running')
 ui:BeginReplay();ui:ShowSettings();ui:EndReplay()
 assert(ui.sim.state.status=='paused' and ui.modalResume)
 ui:CloseModal();assert(ui.sim.state.status=='running')
end)
test('Sszorak scores use selected drill version and restart repeats the original drill',function()
 ui.options.sszorakDrill='tempest';ui.options.sszorakCheckpoint=3;ui:SaveOptions();ui:Start()
 local version=ui.sim.version
 ui.options.sszorakCheckpoint=1;ui:SaveOptions();ui:Start(true)
 assert(ui.sim.version==version and ui.sim.drill=='tempest')
 ui:ShowScores();assert(ui.modalTitle.text:find('Tempest'))
 ui:ShowHistory();assert(ui.modalBody.text:find('Sszorak'))
 ui:CloseModal()
end)
test('replay hide releases camera input and never resumes hidden gameplay',function()
 ui:Start();ui.sim.state.failureSerial=1;ui.sim.state.failure={serial=1,reason='Tempest tornado',time=ui.sim.state.time,x=0,y=-8}
 ui.sim:_kill('Tempest tornado');ui:Update(0);ui:BeginReplay()
 mouse.RightButton=true;fire(ui.input.frame,'OnMouseDown','RightButton')
 ui:Hide();assert(not ui.replay and not ui.input.active and ui.sim.state.status=='paused')
 assert(not ui.replayBar:IsShown() and ui.renderer.replayTrail==nil)
 mouse,keyboard={},{};ui.options.scenario='rashok';ui:SaveOptions();openArena();ui:Start()
end)
test('selector hides an existing run in both layouts and cancellation never reveals it',function()
 for _,fullscreen in ipairs({true,false}) do
  ui:SetFullscreen(fullscreen);ui:Start();local before=ui.sim.state.elapsed
  ui:ShowEncounters();ui:Update(.2)
  assert(ui.sim.state.elapsed==before and not ui.viewport:IsShown() and not ui.bottom:IsShown())
  assert(not ui.menu:IsShown() and not ui:IsGameplayInputAllowed())
  ui:ToggleFullscreen()
  assert(not ui.viewport:IsShown() and not ui.menu:IsShown())
  ui:HandleEscape();assert(not ui.frame:IsShown() and not ui.input.active)
  ui:Show();assert(ui.selectingEncounter and not ui.viewport:IsShown())
  ui:SelectEncounter('sszorak');assert(ui.viewport:IsShown() and ui.menu:IsShown())
  assert(ui.preview.scenario=='sszorak' and ui.renderer.encounter=='sszorak')
 end
end)
test('custom button captions survive resizing, hover and layout switches',function()
 for _,fullscreen in ipairs({true,false}) do
  ui:SetFullscreen(fullscreen)
  for _,scenario in ipairs({'rashok','sszorak','sentinels'}) do
   ui:SelectEncounter(scenario);ui:UpdateControls()
   for _,b in ipairs({ui.normalButton,ui.practiceButton,ui.hintsButton,ui.speedButton,ui.fullscreenButton}) do
    local caption=b:GetText();assert(caption and caption~='' and not b.fontString)
    assert(b.caption.points.CENTER and b.caption:GetWidth()==b:GetWidth()-12 and b.caption:GetHeight()==b:GetHeight()-4)
    fire(b,'OnEnter');fire(b,'OnLeave');assert(b:GetText()==caption and b.caption:IsShown())
    local w,h=b:GetSize();b:SetSize(w+17,h+4)
    assert(b.caption:GetWidth()==w+5 and b.caption:GetHeight()==h)
    b:SetSize(w,h);assert(b:GetText()==caption)
   end
  end
 end
 assert(ui.normalButton:GetText()=='Normal' and ui.practiceButton:GetText()=='Practice')
 local small=EL.UI.CreateButton(ui.menu,'X',26,24,function()end)
 assert(small:GetText()=='X' and small.caption:GetWidth()==14 and small.caption:GetHeight()==20)
end)
test('Sentinels preview renders before Start in both layouts without a live raid state',function()
 for _,fullscreen in ipairs({true,false}) do
  ui:CloseModal();ui:SelectEncounter('rashok');ui:SetFullscreen(fullscreen)
  ui:Show();ui:SelectEncounter('sentinels')
  assert(not ui.sim and not ui.preview.groups and not ui.preview.raiders)
  local frameCount=#frames
  for i=1,120 do ui:Update(1/60) end
  assert(not ui.renderFailure,tostring(ui.renderFailure))
  assert(ui.frame:IsShown() and ui.viewport:IsShown() and ui.menu:IsShown())
  assert(ui.preview.status=='ready' and ui.preview.time==0 and not ui.sim)
  assert(#frames==frameCount,'preview allocated frames during drawing')
  local rr=ui.renderer.sentinelsRenderer
  assert(rr.bosses[1].actor:IsShown() and rr.bosses[2].actor:IsShown())
  assert(not rr.center:IsShown(),'preview invented a player-side assignment')
  for _,slot in ipairs(rr.raiders) do assert(not slot.actor:IsShown() and not slot.marker:IsShown() and not slot.ping:IsShown()) end
 end
end)

test('Sentinels selection, role options and native model rendering use the existing scene',function()
 ui:CloseModal();ui:ShowEncounters();ui:SelectEncounter('sentinels')
 assert(ui.options.scenario=='sentinels' and ui.encounterButton:GetText()=='Entombed Sentinels')
 assert(not ui.loopButtons[1]:IsShown() and ui.randomNumberLabel:IsShown() and ui.drillOptionsButton:IsShown())
 ui:SelectDrill(3);ui:Start();ui:Update(.1)
 assert(ui.sim.state.scenario=='sentinels' and ui.lastRunOptions.sentinelsNumber==0)
 assert(ui.renderer.sentinelsRenderer.renderer.frame==ui.renderer.frame)
 local own=ui.sim.state.raiders[ui.sim.state.playerIndex]
 assert(own.stacks>=1 and own.stacks<=3 and ui.rehearsal==nil)
 local rr=ui.renderer.sentinelsRenderer
 assert(rr.bosses[1].actor:IsShown() and rr.bosses[2].actor:IsShown())
 assert(rr.bosses[1].actor.displayID==143437 and rr.bosses[2].actor.displayID==143436)
 assert(not ui.renderer.bossActor:IsShown())
 local frameCount=#frames
 for i=1,120 do ui:Update(1/60) end
 assert(#frames==frameCount,'Sentinels allocated frames during gameplay')
end)
test('Sentinels reveals colored orbs briefly and routes the ability action into simulated pings',function()
 ui:Start();while ui.sim.state.playerNumber~=1 do ui:Start() end;for i=1,200 do ui:Update(1/60) end
 local s=ui.sim.state;local own=s.raiders[s.playerIndex];local rr=ui.renderer.sentinelsRenderer
 assert(s.applied and not own.pingUntil)
 local marker=rr.raiders[s.playerIndex].marker
 assert(marker.visibleStacks==1 and marker:IsShown())
 assert(not rr.raiders[s.playerIndex].label:GetText():match('^[123]$'))
 ui:UseSelectedAbility();assert(not own.pingUntil, 'generic ability action pinged')
 assert(ui.sentinelsPingButton:IsShown() and not ui.abilityButton:IsShown())
 fire(ui.sentinelsPingButton,'OnClick');assert(own.pingUntil>s.time)
 ui:Update(.1);assert(rr.raiders[s.playerIndex].ping:GetText():find('Ping_Marker_Icon_OnMyWay',1,true))
 for i=1,120 do ui:Update(1/60) end
 for i,r in ipairs(s.raiders) do
  if not r.isPlayer and r.stacks>0 then
   assert(not rr.raiders[i].label:GetText():match('^[123]$'))
   if rr.raiders[i].marker:IsShown() then assert(rr.raiders[i].marker.visibleStacks==0) end
  end
 end
 assert(ui.sentinelsPingButton:GetText()=='PING YOURSELF')
end)
test('one dedicated ping click and a manual jump allow a simulated 3 to clear the player',function()
 ui:Start();while ui.sim.state.playerNumber~=1 do ui:Start() end
 while ui.sim.state.time<3.1 do ui:Update(1/60) end
 fire(ui.sentinelsPingButton,'OnClick')
 local own=ui.sim.state.raiders[ui.sim.state.playerIndex];local firstPing=own.pingAt
 keyboard.SPACE=true;fire(ui.input.frame,'OnKeyDown','SPACE');ui:Update(1/60)
 keyboard.SPACE=nil;fire(ui.input.frame,'OnKeyUp','SPACE')
 while ui.sim.state.status=='running' do ui:Update(1/60) end
 assert(own.jumpedAt,'the real jump binding must satisfy the requirement')
 assert(firstPing and own.pingAt==firstPing and ui.sim.state.matchTime and not ui.sim.state.player.dead)
end)
test('Sentinels restart keeps original role, help and scores have encounter-owned content',function()
 ui.options.sentinelsNumber=1;ui:SaveOptions();ui:Start(true)
 assert(ui.sim.state.raiders[ui.sim.state.playerIndex].stacks==1)
 ui:ShowTrainingTools();assert(ui.modalBody:GetText():find('2: move to the center',1,true));ui:CloseModal()
 ui:ShowScores();assert(ui.modalTitle:GetText():find('Sentinels',1,true));ui:CloseModal()
 ui:ShowAbilities();assert(ui.modalTitle:GetText():find('Sentinels',1,true));ui:CloseModal()
 local oldSeed=ui.lastRunOptions.seed;ui:Revive();assert(ui.sim.state.elapsed==0 and ui.lastRunOptions.seed~=oldSeed)
end)
test('new attempts draw fresh seeds and hidden roles; explicit repeat is reproducible',function()
 local roles,camps={},{}
 for i=1,24 do
  local old=ui.lastRunOptions.seed;ui:Start();assert(ui.lastRunOptions.seed~=old)
  local state=ui.sim.state;roles[state.playerNumber]=true;camps[state.raiders[state.playerIndex].group]=true
  ui:Update(.1);assert(ui.footerText:GetText()=='Your number appears with Helical Toxins')
 end
 assert(roles[1] and roles[2] and roles[3] and camps[1] and camps[2])
 local state=ui.sim.state;local seed,role,index=ui.lastRunOptions.seed,state.playerNumber,state.playerIndex
 ui:Start(true);assert(ui.lastRunOptions.seed==seed and ui.sim.state.playerNumber==role and ui.sim.state.playerIndex==index)
 ui:Update(.1);assert(ui.sentinelsPingButton:IsShown())
 fire(ui.sentinelsPingButton,'OnClick');assert(not ui.sim.state.raiders[index].pingAt)
end)
test('leaving Sentinels hides every actor and label and returns to normal abilities',function()
 local rr=ui.renderer.sentinelsRenderer
 ui:SelectEncounter('rashok')
 assert(not ui.sentinelsPingButton:IsShown() and ui.abilityButton:IsShown() and ui.loopButtons[1]:IsShown())
 for _,slot in ipairs(rr.raiders) do assert(not slot.actor:IsShown() and not slot.label:IsShown() and not slot.ping:IsShown() and not slot.marker:IsShown()) end
 for _,slot in ipairs(rr.bosses) do assert(not slot.actor:IsShown() and not slot.label:IsShown()) end
 ui:Start();ui:Update(.1);assert(ui.sim.state.scenario~='sentinels')
 assert(not ui.abilityButton:GetText():find('Ping yourself',1,true))
end)

test('Sentinels underflow shows the raid wipe reason and cannot record a ranked clear',function()
 ui:SelectEncounter('sentinels');ui:Start();ui:Update(.1);ui:Update(.1)
 local s=ui.sim.state;local own=s.raiders[s.playerIndex];local other=s.raiders[s.playerIndex==1 and 2 or 1]
 for _,r in ipairs(s.raiders) do r.stacks=0 end
 own.stacks,other.stacks=1,2
 own.x,own.y,own.previousX,own.previousY=0,0,0,0
 other.x,other.y,other.previousX,other.previousY=.5,0,.5,0
 s.player.x,s.player.y=0,0;s.applied=true;s.time=6
 ui.sim:_checkHazards();ui:Update(.2)
 assert(ui.centerText:GetText():find('RAID WIPE',1,true) and ui.centerText:GetText():find('Contact did not total 4',1,true))
 assert(not ui.sim:GetResult().highscoreEligible)
end)
test('Twin Fangs selection works before Start in fullscreen and windowed modes',function()
 ui:ShowEncounters();assert(ui.selectingEncounter)
 clickText(ui,"Past Raids");clickText(ui,"Twin Fangs - Heroic");assert(ui.options.scenario=='twinfangs' and not ui.sim)
 for _,full in ipairs({true,false}) do
  ui.options.fullscreen=full;ui:ApplyLayout();ui:Update(.2)
  assert(ui.encounterButton:GetText()=='The Twin Fangs')
  assert(ui.encounterSubtitle:GetText()=='Heroic - Flood and Storm')
  assert(ui.fangsLabel:IsShown() and ui.drillOptionsButton:IsShown())
  assert(not ui.loopButtons[1]:IsShown() and not ui.sentinelsPingButton:IsShown())
  assert(ui.counterText:GetText()=='' and ui.centerText:GetText()=='Start training to rehearse the intermission')
  assert(ui.renderer.twinFangsRenderer.vexhul.label:GetText()=='Vexhul')
 end
 ui:ShowHelp();assert(ui.modalBody:GetText():find('4-second cast',1,true));ui:CloseModal()
end)
test('Twin Fangs starts, repeats the seed, replays a failure and retries unranked',function()
 ui:Start();ui:Update(.1);ui:Update(.1)
 assert(ui.sim.state.scenario=='twinfangs' and ui.rehearsal and not ui.loadingScene)
 local seed=ui.sim.options.seed;local heading=ui.sim.state.beamStart
 ui:Start(true);assert(ui.sim.options.seed==seed and ui.sim.state.beamStart==heading)
 ui:Update(.2);ui.sim.state.player.x=50;ui.sim:_checkHazards();ui:Update(.2)
 assert(ui.centerText:GetText():find('Dodge failed',1,true) and ui.rehearsal.frozen)
 ui:BeginReplay();ui:Update(.1);assert(ui.replay and ui.statusText:GetText()=='Mistake replay')
 ui:SeekReplay(-1);ui:Update(.1);ui:EndReplay()
 ui:RetryCheckpoint();assert(ui.sim.rewound and ui.sim.state.assisted and ui.sim.state.scenario=='twinfangs')
 ui:ShowScores();assert(ui.modalBody:GetText():find('No completed ranked runs yet.',1,true));ui:CloseModal()
end)
test('Twin Fangs actors keep animation state, allocate nothing in Draw and retain model fallbacks',function()
 ui:Start(true);ui:Update(.1)
 local fx=ui.renderer.twinFangsRenderer;local s=ui.sim.state
 local count=#ui.renderer.frame.children;local calls=0
 local old=fx.vexhul.actor.SetAnimation
 fx.vexhul.actor.SetAnimation=function(...) calls=calls+1;return old(...) end
 fx.vexhul.animation=nil
 for i=1,100 do fx:Draw(ui.renderer,s) end
 assert(calls==1 and #ui.renderer.frame.children==count)
 fx.vexhul.actor.SetAnimation=old
 for _,slot in ipairs(fx.actors) do slot.loaded=false;slot.requested=false end
 fx:Draw(ui.renderer,s)
 assert(not fx.vexhul.actor:IsShown() and fx.impacts[1].ring.active)
 ui:Update(.1);assert(not ui.loadingScene)
 for _,slot in ipairs(fx.actors) do slot.requested=true end
 fx.nextCheck=0;fx:Check(now)
end)
test('Twin Fangs switch hides every owned visual and retains existing encounter controls',function()
 local fx=ui.renderer.twinFangsRenderer
 ui:SelectEncounter('rashok');ui:Update(.2)
 for _,slot in ipairs(fx.actors) do assert(not slot.actor:IsShown()) end
 for _,slot in ipairs(fx.impacts) do assert(not slot.fill:IsShown());for _,l in ipairs(slot.ring.lines) do assert(not l:IsShown()) end end
 assert(not ui.fangsLabel:IsShown() and ui.loopButtons[1]:IsShown())
 ui:SelectEncounter('sentinels');ui:Update(.2);assert(ui.sentinelsPingButton:IsShown() and not ui.fangsLabel:IsShown())
 ui:SelectEncounter('sszorak');ui:Start();ui:Update(.2);assert(ui.sim.state.scenario=='sszorak' and ui.rehearsal)
end)
test('Twin Fangs native beam and gore follow channel, pause, replay and destruction',function()
 ui:SelectEncounter('twinfangs');ui:Start();ui:Update(.1)
 ui.sim._checkHazards=function() end
 for i=1,260 do ui:Update(1/60) end
 local fx=ui.renderer.twinFangsRenderer
 assert(fx.beam.actor:IsShown() and fx.impacts[1].actor:IsShown())
 assert(fx.beam.speed==1 and fx.vexhul.animation==125)
 ui.sim:SetPaused(true);ui:Update(.1);assert(fx.beam.speed==0 and fx.impacts[1].speed==0)
 ui.sim:SetPaused(false);ui:Update(.1);assert(fx.beam.speed==1)
 local s=ui.sim.state;s.playbackSpeed=.25
 fx:Draw(ui.renderer,s,true);assert(fx.beam.speed==.25)
 s.playbackSpeed=nil
 for i=1,1200 do ui:Update(1/60) end
 assert(ui.sim.state.status=='finished' and not fx.beam.actor:IsShown())
 for _,slot in ipairs(fx.impacts) do assert(not slot.actor:IsShown() and not slot.fill:IsShown()) end
 local cleared=0
 for _,slot in ipairs(fx.actors) do slot.actor.ClearModel=function() cleared=cleared+1 end end
 fx:Destroy();assert(cleared==#fx.actors and fx.dead)
end)
test("Worldcore briefings cover seven tested encounters in English and German and open the correct drill",function()
 local old=GetLocale
 local stamps={"37:48","41:08","49:35","57:15","1:03:25","1:16:55","1:23:49"}
 local bosses={"azhemoth","kethrezar","eccutus","vixilath","gemellus","oracle","archaedas"}
 local ok,err=pcall(function()
  for _,locale in ipairs({"enUS","deDE"}) do
   GetLocale=function() return locale end
   local de=locale=="deDE"
   ui:Show();ui:ShowEncounters("worldcore")
   for i,stamp in ipairs(stamps) do
    local buttons={}
    for _,b in ipairs(ui.modalWidgets) do
     if b.caption.text==(de and "Kurz erklärt" or "Briefing") then buttons[#buttons+1]=b end
    end
    assert(#buttons==7)
    local original=ui.options.scenario
    fire(buttons[i],"OnClick")
    local body=ui.modalBody:GetText()
    assert(body:find(stamp,1,true) and body:find("Maximum") and body:find(de and "Range-DD" or "Ranged DPS",1,true))
    assert(body:find("3.  ",1,true) and ui.options.scenario==original)
    clickText(ui,de and "Zurück zu Worldcore" or "Back to Worldcore")
    assert(ui.options.scenario==original)
    fire(buttons[i],"OnClick")
    clickText(ui,de and "Diesen Boss üben" or "Practice this boss")
    assert(ui.options.scenario==bosses[i])
    ui:ShowEncounters("worldcore")
   end
  end
 end)
 GetLocale=old
 assert(ok,err)
 ui:SelectEncounter("rashok")
end)
test("Worldcore lab launches all eight melee fights and keeps normal practice separate",function()
 local prior=ui.options.azhemothDrill
 ui.options.azhemothDrill="sling"
 SlashCmdList.ENCOUNTERLAB("lab")
 local function labButton(index)
  for _,button in ipairs(ui.modalWidgets) do
   if button:GetText()=="Solo lab" then
    index=index-1
    if index==0 then return fire(button,"OnClick") end
   end
  end
  error("missing solo lab")
 end
 for i,id in ipairs(EL.WorldcoreCoop.order) do
  labButton(i)
  assert(ui.modalBody.text:find("Whispyr") and (i==8 or ui.modalBody.text:find("Maximum")))
   if i<8 then
    clickText(ui,"PTR pull")
    assert(ui.modalPage=="labReference" and ui.modalBody.text:find("Heroic") and ui.modalBody.text:find("Warcraft Logs"))
    if i==7 then assert(ui.modalBody.text:find("Wipe") and ui.modalBody.text:find("8:02")) end
    clickText(ui,"Back to setup")
    assert(ui.modalPage=="labSetup")
   else
    for _,button in ipairs(ui.modalWidgets) do assert(button:GetText()~="PTR pull") end
   end
  clickText(ui,"Full pull")
  local d=assert(ui.labRun)
  assert(d.id==id and d.model.state.melee and d.model.state.lab and not ui.wcDuo)
  assert(d.model.state.assisted)
  ui:Update(.05);ui:Update(.05)
  assert(ui.labHud:IsShown() and ui.labHud.info:GetText()~="")
  assert(ui.reachFX and #ui.reachFX==14,id.." missing range indicator")
  local pool=ui.reachFX
  ui:Update(.1);assert(pool==ui.reachFX,id.." duplicated melee lines")
  if id=="archaedas" then
   local s=d.model.state
   s.player.x,s.player.y=s.boss.x,s.boss.y
   ui:TogglePause()
   local before=s.nextCast
   fire(ui.arBoard.shot,"OnClick");ui:UseSelectedAbility()
   assert(s.nextCast==before,"paused Archaedas accepted an attack")
   ui:TogglePause()
   fire(ui.arBoard.shot,"OnClick");ui:Update(.03)
   assert(s.nextCast>before and pool.swing,"melee swing missing")
   SlashCmdList.ENCOUNTERLAB("archaedas")
   assert(not ui.labRun and not ui.arFight and not ui.reachFX)
   for _,line in ipairs(pool) do assert(not line:IsShown()) end
  end
  assert(ui.options.azhemothDrill=="sling")
  ui:ShowEncounters("worldcore")
 end
 ui.options.azhemothDrill=prior
 clickText(ui,"Keth'rezar - Heroic");clickText(ui,"Full pull")
 assert(not ui.labRun and not ui.kethFight.state.melee)
 ui:Update(.1);assert(not ui.labHud:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Worldcore lab rewinds the same simulation, discards future events and respects a timed drill",function()
 ui:ShowEncounters("worldcore");ui:ShowWorldcoreLab("eccutus")
 clickText(ui,"Ranged DPS");clickText(ui,"Continuous");clickText(ui,"65%")
 clickText(ui,"Arrow")
 ui:Update(.1)
 local d=assert(ui.labRun)
 local sim=d.model
 local s=sim.state
 assert(not s.melee and s.lab.continuous and s.phase==2 and ui.wcSoloCheckpoint=="arrow")
 local t=s.time
 ui:Update(.1);assert(s.time>t+.04 and s.time<t+.09)
 fire(ui.labHud.mark,"OnClick")
 local mark=assert(d.mark);local x=s.player.x
 for i=1,16 do ui:Update(.1) end
 s.player.x=.57
 local token={time=s.time}
 ui:ExplainWorldcoreFailure(sim,token,"Sweep","Clear the row.",false,8)
 ui:ExplainWorldcoreFailure(sim,token,"Sweep","Clear the row.",false,8)
 assert(not ui.modal:IsShown() and s.lab.mistakes==1 and #d.events==1)
 fire(ui.labHud.review,"OnClick")
 assert(ui.modal:IsShown() and ui.modalBody.text:find("Sweep"))
 ui:Update(.1);assert(s.time==token.time)
 clickText(ui,"Return to mark")
 assert(ui.labRun.model==sim and sim.state.time==mark.at and sim.state.player.x==x)
 assert(sim.state.lab.mistakes==0 and #d.events==0 and not ui.modal:IsShown())
 ui:Update(.1);assert(sim.state.time>mark.at)
 sim.state.result="won";ui:Update(.1)
 assert(ui.modalPage=="labDebrief")
 clickText(ui,"Repeat pull")
 assert(ui.wcSoloCheckpoint=="arrow" and ui.labRun.model~=sim and not ui.labRun.model.state.melee)
 ui:SelectEncounter("rashok");assert(not ui.labRun and not ui.labPlan)
end)
test("Worldcore lab opens all 44 starts in both languages and both roles",function()
 local old=GetLocale
 local ok,err=pcall(function()
  local counts={1,6,7,6,4,6,6,8}
  local variants={kethrezar="orbPressure",eccutus="fourTethers",vixilath="operator",oracle="paired"}
  local rows={"Attacks","Your soaks","Matrices cleared","Your cannon shots","Interrupts","Rifts closed","Networks solved","Nightmares cleared"}
  for _,locale in ipairs({"deDE","enUS"}) do
   GetLocale=function() return locale end
   local de=locale=="deDE"
   for _,melee in ipairs({true,false}) do
    local total=0
    for i,id in ipairs(EL.WorldcoreCoop.order) do
     for chapter=1,counts[i] do
      ui:ShowEncounters("worldcore");ui:ShowWorldcoreLab(id)
      assert(#ui.modalWidgets==(id=="xalatath" and 7 or 8)+counts[i],id.." wrong drill count")
      if not melee then clickText(ui,de and "Fernkampf" or "Ranged DPS") end
      if chapter==1 and id~="xalatath" then
       clickText(ui,de and "PTR-Pull" or "PTR pull")
       assert(ui.modalBody.text:find(de and "Zeiten ab Pull" or "Times from one pull",1,true))
       clickText(ui,de and "Zurück zur Auswahl" or "Back to setup")
      end
      fire(ui.modalWidgets[6+chapter],"OnClick")
      local d=assert(ui.labRun)
      assert(d.id==id and (not not d.model.state.melee)==melee)
       if variants[id] and chapter==counts[i] then
        local s=d.model.state
        assert(s.time==0 and s.phase==1 and s[variants[id]] and s.bossHP==100,id.." variant must start at pull")
        ui:Start(true)
        d=assert(ui.labRun)
        assert(d.model.state.seed==s.seed and d.model.state[variants[id]],"lost full-pull variant on retry")
       elseif id=="kethrezar" and chapter==5 then
        assert(ui.kethCheckpoint=="final8" and d.model.state.phase==2)
        for i=1,21 do ui:Update(.20) end
        assert(d.model.state.orbCount==8)
       elseif id=="oracle" and chapter==5 then
        assert(d.model.state.chapter=="pairs")
        for i=1,14 do ui:Update(.20) end
        assert(d.model.state.devourLink.wave)
       elseif id=="archaedas" then
        assert(d.model.state.six==(chapter==1))
        assert(#d.model.state.raid==(chapter==1 and 11 or 9))
       end
      ui:Update(.05)
      ui:ReviewWorldcoreLab()
      assert(ui.modalBody.text:find(de and "Rücksprünge" or "Rewinds",1,true))
      if not de then assert(ui.modalBody.text:find(rows[i],1,true),id.." missing encounter metrics") end
      clickText(ui,de and "Übung wechseln" or "Change drill")
      assert(ui.modalPage=="labSetup" and ui.labRun==d)
      total=total+1
     end
    end
    assert(total==44)
   end
  end
 end)
 GetLocale=old
 ui:SelectEncounter("rashok")
 assert(ok,err)
end)
test("Azhemoth lab handles repeated wipes after revival and rewinds a recorded mistake",function()
 ui:Show();ui:ShowEncounters("worldcore");ui:ShowWorldcoreLab("azhemoth");clickText(ui,"Full pull")
 local d=ui.labRun
 for i=1,2 do
  local s=d.model.state
  for j=1,7 do ui:Update(.12) end
  s.failure={time=s.time,reason="Shattering Descent: no cover"};s.lastHit=s.failure.reason
  s.status="wiped";s.player.dead=true
  ui:Update(.1)
  assert(ui.modalPage=="labDebrief" and ui.modal:IsShown() and #d.events==i,"wipe "..i)
  if i==1 then ui:CloseModal();ui:Revive();assert(not s.player.dead)
  else
   fire(ui.modalWidgets[1],"OnClick")
   assert(not d.model.state.player.dead and d.model.state.time<s.time and d.retries==1)
  end
 end
 ui:SelectEncounter("rashok")
end)
test("Azhemoth loads from /el, changes drill, draws Sling and preserves replay",function()
 ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore");clickText(ui,"Azhemoth - Worldcore")
 assert(ui.options.scenario=="azhemoth" and ui.encounterButton:GetText()=="Azhemoth - Worldcore")
 assert(ui.loopButtons[1]:IsShown() and ui.loopButtons[2]:IsShown() and not ui.loopButtons[3]:IsShown())
 ui:SelectDrill(1);ui:Start()
 for i=1,23 do now=now+.1;ui:Update(.1) end
 local s=ui.sim.state
 assert(not ui.loadingScene and s.scenario=="azhemoth" and #s.lines==4 and ui.rehearsal)
 assert(ui.azGuide.panel:IsShown() and ui.azGuide.key=="aim")
 assert(ui.azGuide.action:GetText():find("red tether",1,true))
 fire(ui.azGuide.button,"OnClick")
 assert(ui.modal:IsShown() and s.status=="paused")
 assert(ui.modalTitle:GetText():find("Crystalline Sling",1,true))
 fire(ui.modalWidgets[1],"OnClick");assert(not ui.modal:IsShown() and s.status=="running")
 assert(ui.renderer.azhemothRenderer.beams[1].outer:IsShown())
 local ar=ui.renderer.azhemothRenderer
 assert(ar.boss.actor.displayID==144594 and ar.adds[1].actor.displayID==143126 and ar.pursuers[1].actor.displayID==83052)
 assert(ar.boss.actor:IsShown() and ui.renderer.diagnostics.azhemothNative)
 assert(ar.cliffs[1].tex and #ar.walls>=36)
 local h=s.shots[1]
 s.player.x,s.player.y=math.cos(h.angle)*24,math.sin(h.angle)*24
 local x,y=EL.Azhemoth.WallTarget(h.x,h.y,s.player.x,s.player.y,h.angle)
 s.wallCrystals={{x=x,y=y}}
 now=now+.04;ui:Update(.04)
 assert(ui.azGuide.key=="wall" and ui.azGuide.action:GetText():find("Occupied wall",1,true))
 local rr=ui.renderer
 rr:ConfigureCamera({pitch=.65,distance=45,renderYaw=math.atan2(y-s.player.y,x-s.player.x)},s.player)
 ar:Draw(rr,s)
 assert(ar.aimCross[1]:IsShown() and ar.shards[1].occupied:IsShown())
 assert(ar.shards[1].beacon:IsShown() and not ar.shards[1].native.actor:IsShown())
 local parked=ar.shards[1]
 local saved=s.lines
 s.lines={};ar:Draw(rr,s)
 assert(parked.occupied:IsShown() and parked.beacon:IsShown())
 s.lines=saved;ar:Draw(rr,s)
 assert(parked.occupied:IsShown() and parked.beacon:IsShown())
 s.wallCrystals={};ar:Draw(rr,s)
 assert(not parked.occupied:IsShown() and not parked.beacon:IsShown())
 for i=1,38 do now=now+.1;ui:Update(.1) end
 assert(ui.rehearsal.frozen and s.player.dead and ui.azGuide.retry:IsShown())
 ui:BeginReplay();assert(ui.replay);ui:EndReplay()
 ui:RetryCheckpoint();assert(ui.sim.rewound and ui.sim.state.assisted)
 ui:SelectDrill(2);ui:Start();assert(ui.sim.duration==EL.Azhemoth.flowDuration)
 for _=1,10 do now=now+.10;ui:Update(.10) end
 local hp=ui.sim.state.bossHealth
 assert(ui.abilityButton:GetText():find("Shot",1,true))
 assert(ui.azGuide.boss:IsShown() and ui.azGuide.hp:GetText():find("Azhemoth",1,true))
 assert(ui.azGuide.panel.points.TOP and not ui.azGuide.panel.points.TOPRIGHT)
 local fill=ui.azGuide.fill:GetWidth()
 fire(ui.abilityButton,"OnClick");now=now+.10;ui:Update(.10)
 assert(ui.sim.state.bossHealth<hp and ui.sim.state.practiceShot and ui.azGuide.fill:GetWidth()<fill)
 local shots=ui.sim.state.shotCount
 keyboard.F=true;ui.input:KeyDown("F")
 for _=1,9 do now=now+.10;ui:Update(.10) end
 keyboard.F=nil;ui.input.keys.F=nil;ui.input.presses.F=nil
 assert(ui.sim.state.shotCount>shots)
 fire(ui.azGuide.personal,"OnClick")
 assert(ui.sim.state.defensiveUntil>ui.sim.state.time)
 local st=ui.sim.state
 st.aerial=true;st.airAnchor=0;st.airStart=0
 st.descentPath={starts=9,ends=10}
 st.orbs={{x=0,y=0,dx=1,dy=0}}
 st.cover={{x=0,y=0,cx=0,cy=7,length=15,slot=1,starts=st.time}}
 local rr=ui.renderer
 rr:ConfigureCamera({pitch=.65,distance=45,renderYaw=math.pi/2},st.player)
 ar:Draw(rr,st)
 assert(ar.orbFootprints[1]:IsShown() and ar.orbTrails[1]:IsShown() and ar.orbHalos[1]:IsShown() and ar.landingMarker:IsShown() and ar.crustBurst[1]:IsShown())
 st.wallImpact={{x=0,y=0,time=st.time-.25}};ar:Draw(rr,st)
 assert(ar.tremors[1][1].active and ar.tremors[1][2].active)
 local ring=ar.tremors[1][1]
 local function visibleWave()
   local count=0
   for _,edge in ipairs(ring.lines) do if edge:IsShown() then count=count+1 end end
   return count
 end
 assert(visibleWave()>0)
 -- Put the centre behind a low camera and retain the part of its arc ahead of it.
 rr:ConfigureCamera({pitch=.22,distance=6,renderYaw=math.pi/2},st.player)
 st.wallImpact={{x=0,y=st.player.y-8,time=st.time-.72}}
 st.reboundPulseFX={x=0,y=0,time=st.time-.25};ar:Draw(rr,st)
 assert(visibleWave()>0 and ar.reboundRings[1].active)
 st.reboundPulseFX=nil
 rr:ConfigureCamera({pitch=.65,distance=45,renderYaw=math.pi/2},st.player)
 st.wallImpact=nil
 assert(ar.coverBorders[1][1]:IsShown() and ar.coverBorders[1][2]:IsShown())
 st.descentFX={x=0,y=0,time=st.time-.25};ar:Draw(rr,st)
 assert(ar.descentWave[1]:IsShown() and ar.descentWave[2]:IsShown())
 st.descentFX=nil
 st.aerial=false;st.cover={};st.orbs={};st.descentPath=nil
 st.criticalOverlap={markAt=st.time+2.5,returnAt=st.time+8,dropAt=st.time+8.1,ends=st.time+12}
 ui:Update(0);assert(ui.azGuide.timer:GetText():find("CRITICAL OVERLAP",1,true))
 assert(ui.azGuide.next:GetText():find("Drop in",1,true) and ui.azGuide.next:GetText():find("Return in",1,true))
 fire(ui.azGuide.button,"OnClick")
 assert(ui.modalTitle:GetText()=="CRITICAL OVERLAP")
 local explain=ui.modalBody:GetText()
 assert(explain:find("Personal",1,true) and not explain:find("%[%s*%]") and not explain:find("→",1,true))
 ui:CloseModal();st.criticalOverlap=nil
 ui:ShowScores();assert(ui.modalTitle:GetText():find("Heroic PTR: Ranged DPS",1,true));ui:CloseModal()
 ui:SelectEncounter("rashok")
 assert(not ar.boss.actor:IsShown() and not ar.cliffs[1].tex:IsShown() and ui.loopButtons[3]:IsShown())
end)
test("Azhemoth rolls new full pulls and reuses explicit/retry seeds",function()
 ui:Show();ui:SelectEncounter("azhemoth");ui:SelectDrill(2)
 ui:Start()
 local seed=ui.sim.options.seed
 local p=ui.sim.state.assignments
 local old=table.concat(p.sling,",")..table.concat(p.shardlings[1],",")
 ui:Start(true)
 p=ui.sim.state.assignments
 assert(ui.sim.options.seed==seed and table.concat(p.sling,",")..table.concat(p.shardlings[1],",")==old)
 ui:Start();assert(ui.sim.options.seed~=seed)
 ui.seedBox:SetText("7123");fire(ui.seedBox,"OnTextChanged",true)
 ui:Start();assert(ui.sim.options.seed==7123)
 ui:Start(true);assert(ui.sim.options.seed==7123)
end)
test("Azhemoth kill plays one installed fanfare or Blizzard fallback, never on a wipe or drill",function()
 local oldFile,oldSound,oldKit=PlaySoundFile,PlaySound,SOUNDKIT
 local available,played,defaultCue=nil,{},0
 PlaySoundFile=function(path,channel)
   assert(channel=="SFX")
   if available and path:find(available,1,true) then played[#played+1]=path;return true end
   return false
 end
 SOUNDKIT={UI_RAID_BOSS_DEFEATED=123}
 PlaySound=function(id,channel) assert(id==123 and channel=="SFX");defaultCue=defaultCue+1 end
 local function tick() now=now+.10;ui:Update(.10) end
 ui:SelectDrill(2);ui:Start()
 ui.sim.state.player.dead=true
 tick();assert(#played==0 and defaultCue==0)
 for _,media in ipairs({"SmoothMcGroove_Fanfare.ogg","VictoryClassic.ogg","ff1.ogg"}) do
   ui:Start();available=media
   ui.sim.state.defeated=true
   local count=#played
   tick();tick();assert(#played==count+1 and played[#played]:find(media,1,true) and defaultCue==0)
 end
 available=nil;ui:Start();ui.sim.state.defeated=true
 tick();tick();assert(defaultCue==1)
 ui:SelectDrill(1);ui:Start();ui.sim.state.defeated=true
 tick();assert(defaultCue==1)
 PlaySoundFile,PlaySound,SOUNDKIT=oldFile,oldSound,oldKit
end)
test("Retail Azhemoth never requests PTR-only assets and projects the authored floor",function()
 clientInterface=120107
 local retail=EL.UI.New()
 retail:Show();retail:SelectEncounter("azhemoth");retail:Start()
 for i=1,8 do now=now+.10;retail:Update(.10) end
 local r=retail.renderer
 local az=r.azhemothRenderer
 assert(not r.nativeFloor and r.room.active.projectedFloor and r:GetDiagnostics().projectedGround)
 local visibleFloor=0
 for _,tile in ipairs(r.floor) do if tile:IsShown() then visibleFloor=visibleFloor+1 end end
 assert(visibleFloor>24)
 assert(#az.cliffs==3*#EL.Azhemoth.contour and #az.walls==74)
 local cliffs=0
 for i,v in ipairs(az.cliffs) do
   if v.tex:IsShown() then cliffs=cliffs+1 end
   if i%3~=0 then
     assert(v.a==az.cliffs[i+1].b and v.c==az.cliffs[i+1].d,"gaps between cavern strata")
   end
 end
 assert(cliffs>12)
 for _,tile in ipairs(r.floor) do
   assert(tile.texture:find("AzhemothRoomFloor.tga",1,true))
 end
 for i=1,6 do
   local centre=az.walls[(i-1)*8+3]
   local a=math.atan2(centre.y,centre.x)
   assert(math.sqrt(centre.x^2+centre.y^2)>EL.Azhemoth.Boundary(a))
 end
 assert(r.diagnostics.azhemothArt=="Retail-safe" and not r.diagnostics.azhemothNative)
 assert(az.boss.actor.displayID==83052 and az.boss.actor:IsShown())
 assert(az.adds[1].actor.displayID==83052 and az.pursuers[1].actor.displayID==83052)
 for _,x in ipairs(az.shards) do assert(x.native==nil and x.impact==nil) end
 for _,x in ipairs(az.walls) do assert(x.crystal==nil) end
 retail:Hide()
 clientInterface=120200
end)
test("Archaedas uses the same native movement and camera through 3D solo and full Lockdown",function()
 ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore");clickText(ui,"Echo of Archaedas - Heroic")
 assert(ui.modal:IsShown() and ui.modalTitle:GetText()=="Echo of Archaedas: Practice")
 clickText(ui,"Intermission: adds and console")
 assert(ui.arFight and ui.arFight.state.checkpoint=="mainframe" and ui.arFight.state.console.goal==15)
 ui:ShowTrainingTools()
 clickText(ui,"Full pull")
 assert(ui.options.scenario=="archaedas" and ui.encounterButton:GetText()=="Echo of Archaedas")
 ui:Start()
 assert(ui.arMode==3 and ui.arFight and not ui.arPuzzle,"encounter defaults to full fight")
 local function advance(n,dt) for _=1,n do now=now+dt;ui:Update(dt) end end
 local function press(key,on)
   if on then keyboard[key]=true;fire(ui.input.frame,"OnKeyDown",key)
   else keyboard[key]=nil;fire(ui.input.frame,"OnKeyUp",key) end
 end
 local function current(t) return ui.input:Binding(t) end
 ui:SelectDrill(1);ui:Start()
 local p=ui.arPuzzle
 local setup=p:Snapshot()
 assert(setup.phase=="spread" and #setup.nodes==5)
 advance(61,.1)
 local g=ui.arBoard
 assert(g.frame:IsShown() and g.title:GetText()=="Lockdown Network" and g.inScene)
 assert(g.board.mouseEnabled==false and g.board.scripts.OnClick==nil and #g.scene.tiles==64)
 local n=setup.nodes[1]
 local x,y=n.x,n.y
 press(current("forward"),true);advance(7,1/60);press(current("forward"),false)
 assert((n.x-x)^2+(n.y-y)^2>.00001,"solo keyboard movement was ignored")
 advance(1,1/60)
 x,y=n.x,n.y
 advance(7,1/60)
 assert(math.abs(n.x-x)+math.abs(n.y-y)<.000001,"avatar kept chasing a target after release")
 -- Use the same key-capture frame Azhemoth uses, including RMB facing and wheel.
 local previousYaw=ui.camera.yaw
 mouse.RightButton=true;fire(ui.input.frame,"OnMouseDown","RightButton")
 cursorX=cursorX+24;advance(2,1/60)
 assert(math.abs(math.sin((n.yaw-previousYaw)*.5))>.0001,"right drag did not turn the character")
 mouse.RightButton=nil;fire(ui.input.frame,"OnMouseUp","RightButton")
 local distance=ui.camera.distance
 fire(ui.input.frame,"OnMouseWheel",1);advance(1,1/60)
 assert(ui.camera.distance<distance)
 press(current("jump"),true);advance(3,1/60);press(current("jump"),false)
 assert(n.z and n.z>0,"jump did not use the shared avatar")
 -- Exercise the same scene under a solved puzzle and restart from the popup.
 for i=1,5 do local a=setup.nodes[i];a.x,a.y,a.tx,a.ty=a.goalX,a.goalY,a.goalX,a.goalY end
 setup.nodes[1].z=0;ui.arAvatar=EL.Simulation.NewAvatar()
 advance(12,.05);assert(setup.result=="solved" and g.popup:IsShown() and g.inScene)
 assert(g.question:GetText()=="Want to redo the puzzle?")
 fire(g.redo,"OnClick")
 assert(ui.arPuzzle~=p and ui.arPuzzle:Snapshot().seed==setup.seed)
 advance(1,.1);assert(not g.popup:IsShown())
 ui:SelectDrill(2);advance(1,.1)
 assert(g.host:IsShown() and g.join:IsShown() and g.inScene)
 local group=EL.ArchaedasPuzzle.New(7,5,2):Snapshot()
 local forwarded
 ui.arGroup={View=function() return {snapshot=group,slot=1,role="host",phase="playing",joined=2} end,
    Tick=function() end,Move=function(_,x,y) forwarded={x=x,y=y} end,Leave=function() end}
 advance(1,.1)
 press(current("forward"),true);advance(6,1/60);press(current("forward"),false)
 assert(forwarded and (forwarded.x-group.nodes[1].x)^2+(forwarded.y-group.nodes[1].y)^2>.0001 and g.inScene,
     "group movement was not forwarded from shared input")
 ui:SelectDrill(3);ui:Start()
 assert(ui.arFight and not ui.arPuzzle)
 advance(1,.1)
 local f=ui.arFight
 local a=f.state.player
 assert(g.shot:IsShown() and g.inScene and g.scene.active)
 assert(g.mainframe:IsShown() and g.totality:IsShown())
 local card,az=g.card,ui.azGuide
 assert(card.panel:IsShown() and card.boss:IsShown() and g.playerReadout:IsShown())
 assert(not az.panel:IsShown() and not az.boss:IsShown(),"Azhemoth's live card overlaps Archaedas")
 for _,key in ipairs({"panel","boss","timer","title","action","situation","next","button","personal"}) do
   local arBox,azBox=card[key],az[key]
   assert(arBox:GetWidth()==azBox:GetWidth() and arBox:GetHeight()==azBox:GetHeight(),"different shared card box: "..key)
   for anchor,point in pairs(azBox.points) do
     local arPoint=arBox.points[anchor]
     assert(arPoint and arPoint[2]==point[2] and arPoint[3]==point[3] and arPoint[4]==point[4],
       "different shared card anchor: "..key)
   end
 end
 assert(card.next:GetText():find("Lockdown",1,true) and card.hp:GetText():find("Echo of Archaedas",1,true))
 assert(card.situation:GetText()~="" and card.action:GetText()~="")
 assert(g.board.all==g.frame,"arena does not fill the entire viewport")
 fire(card.personal,"OnClick");advance(1,.1)
 assert(f.state.defensiveUntil>f.state.time and card.personal:GetText():find("Personal /",1,true))
 assert(not g.action:IsShown() and not g.title:IsShown(),"duplicate HUD covers the scene")
 local yy=a.y
 press(current("forward"),true);advance(12,1/60);press(current("forward"),false)
 assert(a.y>yy+.02)
 local xx=a.x
 press(current("left"),true);advance(9,1/60);press(current("left"),false)
 assert(a.x<xx-.015)
 local facing=a.yaw
 mouse.LeftButton=true;fire(ui.input.frame,"OnMouseDown","LeftButton")
 cursorX=cursorX+19;advance(2,1/60)
 assert(math.abs(a.yaw-facing)<.001 and math.abs(math.sin((ui.camera.yaw-facing)*.5))>.0001,
     "left-drag should only orbit")
 mouse.LeftButton=nil;fire(ui.input.frame,"OnMouseUp","LeftButton")
 local previousPhase=g.scene
 -- Force a known owned opening, wait for the real fight-to-puzzle transition.
 f.state.assignments.lockdown[1]=true
 a.x,a.y=.91,-.91
 advance(122,.1)
 assert(f.state.liveNetwork and g.scene==previousPhase and g.inScene,"full Lockdown left the native room")
 assert(not g.popup:IsShown() and card.panel:IsShown() and card.button:IsShown())
 assert(card.title:GetText()=="Lockdown Network" and card.next:GetText():find("Access",1,true))
 local before=f.state.player.yaw
 local time=f.state.time
 press(current("turnLeft"),true);advance(7,1/60);press(current("turnLeft"),false)
 assert(math.abs(f.state.player.yaw-before)>.05,"in-fight Lockdown did not turn the 3D character")
 assert(f.state.time>time+.09,"the pull clock paused during Lockdown")
 local coord=f.state.liveNetwork.nodes[1]
 a.x,a.y=coord.goalX,coord.goalY
 for _=1,50 do
   advance(1,.1)
   if f.state.access then break end
 end
 assert(f.state.networkClears==1 and f.state.access and not g.popup:IsShown(),"solve required extra interaction")
 assert(card.feedback:IsShown() and card.feedback:GetText():find("Network solved",1,true))
 fire(card.button,"OnClick")
 assert(ui.modal:IsShown() and ui.modalBody:GetText():find("Eclipse",1,true)
     and ui.modalBody:GetText():find("Next:",1,true))
 local explainAt=f.state.time
 advance(2,.1);assert(f.state.time==explainAt and not card.panel:IsShown())
 ui:CloseModal();advance(1,.1);assert(f.state.time>explainAt)
 local lockSeed=f.state.lastNetworkSeed
 f.state.result,f.state.reason="failed","Lockdown Network"
 advance(1,.1)
 assert(g.popup:IsShown() and g.practice:IsShown())
 fire(g.practice,"OnClick");advance(1,.1)
 assert(ui.arMode==1 and ui.arPuzzle:Snapshot().seed==lockSeed and not ui.arFight)
 ui:SelectDrill(3);ui:Start()
 fire(g.mainframe,"OnClick");advance(1,.1)
 local s=ui.arFight.state
 assert(s.checkpoint=="mainframe" and s.phase==2 and s.console and s.console.goal==15)
 assert(card.timer:GetText():find("0/15",1,true) and card.hp:GetText():find("Offline",1,true))
 assert(g.mainframe.selected and not g.totality.selected)
 local mainframeSeed=s.seed
 fire(g.retry,"OnClick");assert(ui.arFight.state.phase==2 and ui.arFight.state.seed==mainframeSeed)
 fire(g.totality,"OnClick");advance(1,.1)
 assert(ui.arFight.state.phase==3 and ui.arFight.state.checkpoint=="totality" and g.inScene)
 ui:SelectEncounter("rashok")
 assert(not g.frame:IsShown() and not g.scene.active and ui.arFight==nil and ui.arPuzzle==nil)
end)
test("Worldcore training sounds fire once per warning and remain independent of music",function()
 local old=PlaySoundFile
 local heard={}
 PlaySoundFile=function(id,channel)
   assert(channel=="SFX");heard[#heard+1]=id;return true
 end
 local function tick() now=now+.10;ui:Update(.10) end
 ui:Show();ui:SelectEncounter("azhemoth");ui:SelectDrill(2);ui:Start()
 local s=ui.sim.state
 assert(s.ranged and ui.options.worldcoreTrainingSounds)
 s.descentPath={starts=s.time+4,ends=s.time+5}
 tick();tick();assert(#heard==1 and heard[1]==8509907)
 s.descentPath={starts=s.time+4,ends=s.time+5}
 tick();assert(#heard==2 and heard[2]==8509907)
 ui:ShowSettings()
 local toggle
 for _,b in ipairs(ui.modalWidgets) do
    if b:GetText():find("Worldcore training sounds",1,true) then toggle=b;break end
 end
 assert(toggle);toggle:GetScript("OnClick")(toggle)
 assert(EL.Store.GetOptions().worldcoreTrainingSounds==false)
 ui:CloseModal()
 s.descentPath={starts=s.time+4,ends=s.time+5};tick();assert(#heard==2)
 ui.options.worldcoreTrainingSounds=true;ui:SaveOptions();tick()
 assert(#heard==2,"turning on must not replay old cues")
 ui:SelectEncounter("archaedas");ui:Start(false,"totality");tick();tick()
 assert(#heard==3 and heard[3]==5194857)
 ui:Start(false,"mass");tick();assert(#heard==3)
 ui:SelectEncounter("rashok")
 PlaySoundFile=old
end)
test("Archaedas loops client Battle 01 only during a live practice pull",function()
 local oldPlay,oldStop=PlayMusic,StopMusic
 local oldAll,oldMusic=cvars.Sound_EnableAllSound,cvars.Sound_EnableMusic
 cvars.Sound_EnableAllSound,cvars.Sound_EnableMusic="1","1"
 local played,stopped=0,0
 PlayMusic=function(id) assert(id==53225);played=played+1;return true end
 StopMusic=function() stopped=stopped+1 end
 local function tick() now=now+.10;ui:Update(.10) end
 ui:Show();ui:SelectEncounter("archaedas");ui:Start()
 tick();tick();assert(played==1 and stopped==0)
 local music=ui.arBoard.music
 assert(music:IsShown() and music:GetText()=="Music: on")
 music:GetScript("OnClick")(music);tick()
 assert(played==1 and stopped==1 and EL.Store.GetOptions().archaedasMusic==false)
 music:GetScript("OnClick")(music);tick()
 assert(played==2 and EL.Store.GetOptions().archaedasMusic==true)
 ui:TogglePause();tick();tick();assert(stopped==2)
 ui:TogglePause();tick();assert(played==3)
 ui:Start(true);tick();assert(played==4 and stopped==3)
 ui.arFight.state.result="failed";tick();tick();assert(played==4 and stopped==4)
 ui:Start();tick();assert(played==5)
 ui:SelectDrill(1);ui:Start();tick()
 assert(played==5 and stopped==5 and not music:IsShown())
 ui:SelectDrill(3);cvars.Sound_EnableMusic="0";ui:Start(false,"totality");tick()
 assert(played==5 and cvars.Sound_EnableMusic=="0")
 cvars.Sound_EnableMusic="1";tick();assert(played==6)
 ui:SelectEncounter("rashok");tick();assert(stopped==6)
 ui:SelectEncounter("archaedas");ui:Start();tick();assert(played==7)
 ui:Hide();assert(stopped==7)
 PlayMusic,StopMusic=oldPlay,oldStop
 cvars.Sound_EnableAllSound,cvars.Sound_EnableMusic=oldAll,oldMusic
 ui:Show();ui:SelectEncounter("rashok")
end)
test("Archaedas practice and dedicated Kick route through menu and key capture",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:ShowTrainingTools()
 clickText(ui,"Apparatus: interrupt and Eclipse")
 assert(ui.arFight and ui.arFight.state.checkpoint=="apparatus" and not ui.modal:IsShown())
 assert(ui.input:Binding("kick")=="T")
 local n=0;local f=ui.arFight
 local use=f.Use
 f.Use=function(self) n=n+1;return use(self) end
 keyboard.T=true;fire(ui.input.frame,"OnKeyDown","T");fire(ui.input.frame,"OnKeyDown","T")
 keyboard.T=nil;fire(ui.input.frame,"OnKeyUp","T")
 assert(n==1,"Kick must fire once on keydown")
 now=now+.10;ui:Update(.10)
 local g=ui.arBoard
 assert(g.use:GetText()=="Kick [T]")
 fire(g.use,"OnClick");assert(n==2,"click must use the same Kick action")
 assert(f.state.interruptFeedback.result=="no_cast")
 local cast
 for _=1,60 do
    local fs=f.state
    fs.player.x=fs.eclipse-.08
    for _,a in ipairs(fs.adds) do if a.own and a.kind=="apparatus" then fs.player.y=a.y;break end end
    now=now+.10;ui:Update(.10)
    cast=f:InterruptCast()
    if cast and cast.assigned and cast.inRange then break end
 end
 assert(cast and cast.assigned and cast.inRange and g.cast:IsShown()
    and g.castName:GetText():find("Extermination Beam",1,true)
    and g.castTime:GetText():find("Kick [T]",1,true))
 keyboard.T=true;fire(ui.input.frame,"OnKeyDown","T")
 keyboard.T=nil;fire(ui.input.frame,"OnKeyUp","T")
 assert(f.state.interruptFeedback.result=="interrupted" and f.state.interruptFeedback.redirect=="into_eclipse")
 now=now+.10;ui:Update(.10)
 assert(g.card.feedback:IsShown() and g.card.feedback:GetText():find("Tether is yours",1,true))
 assert(g.scene.tetherCount>=1 and cast.target.tetherOwner=="player")
 local pool=g.scene.tethers
 if ui.options.fullscreen then
    ui:HandleEscape();assert(ui.menuVisible and ui.arFight==f)
 end
 ui:ShowTrainingTools()
 clickText(ui,"Corrupted Mass: stagger landings")
 assert(ui.arFight.state.checkpoint=="mass" and ui.arFight.state.phase==3)
 now=now+.10;ui:Update(.10)
 assert(g.scene.tetherCount==0 and g.scene.tethers==pool)
 for _,l in ipairs(pool) do assert(not l:IsShown()) end
 if ui.options.fullscreen then ui:HandleEscape() end
 ui:ShowTrainingTools()
 clickText(ui,"12-player pull / 6-person ring")
 assert(ui.arFight.state.six and #ui.arFight.state.raid==11)
 assert(#g.scene.raid==11 and #g.scene.purgingRays==12)
 ui:Revive()
 assert(ui.arFight.state.checkpoint=="ring")
 ui:SelectEncounter("rashok")
end)
local function clickReview(label)
 for _,b in ipairs(ui.modalWidgets) do
    if b:GetText()==label then b:GetScript("OnClick")(b);return true end
 end
 return false
end
test("Archaedas learning stop explains a real hit and continues without resetting",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start(false,"totality")
 local f=ui.arFight
 local s=f.state
 local function tick() now=now+.10;ui:Update(.10) end
 -- Raid-wide damage on its own must not trigger a learning stop.
 s.events={{kind="whispers",at=s.time+.02}}
 tick()
 assert(not ui.modal:IsShown() and s.health<100)
 s.player.x=.8;s.player.y=-.72;s.health=1
 s.marks={{kind="lightning",x=.8,y=-.72,radius=.15,ends=s.time+.02}}
 tick()
 assert(s.recoveries==1 and not s.result and ui.modal:IsShown() and ui.arFight==f)
 assert(ui.modalTitle:GetText():find("Dark Lightning",1,true))
 assert(ui.modalBody:GetText():find("Leave the marked ground",1,true))
 local after=s.time
 tick();tick();assert(s.time==after)
 assert(clickReview("Continue pull"));tick()
 assert(s.time>after and ui.arFight==f and f.state==s and not ui.modal:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Archaedas rewind restores the same evolving pull and allows only retry after a wipe",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start(false,"totality")
 local f=ui.arFight
 local s=f.state
 local phase,seed=s.phase,s.seed
 local function tick() now=now+.25;ui:Update(.25) end
 s.events={}
 s.snapshotAlias=s.raid[3]
 for _=1,36 do tick() end
 s.player.x=.8;s.player.y=-.72
 s.marks={{kind="lightning",x=.8,y=-.72,radius=.15,ends=s.time+.02}}
 tick()
 assert(ui.modal:IsShown())
 local failedAt=s.time
 assert(clickReview("Retry from here"))
 s=f.state
 assert(ui.arFight==f and s.phase==phase and s.seed==seed and math.abs(s.time-(failedAt-8))<=.55)
 assert(s.snapshotAlias==s.raid[3] and s.health>90 and not s.lastMistake and f.rewound)
 tick();assert(not ui.modal:IsShown())
 s.result="failed";s.reason="The Dark Eclipse";s.reasonDetail="The arena is fully eclipsed."
 tick();assert(ui.modal:IsShown() and not clickReview("Continue pull"))
 assert(clickReview("Retry from here") and not f.state.result and f.state.phase==phase)
 ui:SelectEncounter("rashok")
end)
test("Azhemoth pauses, explains the failure and rewinds without rerolling",function()
 ui:Show();ui:SelectEncounter("azhemoth");ui:SelectDrill(2);ui:Start()
 local sim=ui.sim
 local s=sim.state
 local function tick() now=now+.25;ui:Update(.25) end
 local assignment=s.assignments.sling[1]
 for _=1,16 do tick() end
 s.coachError={reason="Spikes: overlapping pool",time=s.time}
 tick();assert(ui.modal:IsShown() and s.status=="paused")
 assert(ui.modalBody:GetText():find("Puddles overlapped",1,true))
 local frozen=s.time;tick();assert(s.time==frozen)
 assert(clickReview("Continue pull"));tick()
 assert(s.time>frozen and not ui.modal:IsShown() and ui.sim==sim)
 s.failure={time=s.time,reason="Shattering Descent: no cover"};s.lastHit=s.failure.reason
 s.status="wiped";s.player.dead=true
 tick();assert(ui.modal:IsShown() and not clickReview("Continue pull"))
 local discarded=ui.rehearsal
 assert(clickReview("Retry from here"))
 assert(ui.sim==sim and not sim.state.player.dead and sim.state.time<frozen and sim.rewound)
 local first,last=ui.rehearsal:Bounds()
 assert(ui.rehearsal~=discarded and not ui.rehearsal.frozen and first==sim.state.time and last==first)
 assert(sim.state.assignments.sling[1]==assignment)
 ui:SelectEncounter("rashok")
end)
test("Archaedas tints the actual floor texture and splits its UVs at the Eclipse",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start()
 now=now+.10;ui:Update(.10)
 local scene=ui.arBoard.scene
 local cam={yaw=math.pi/2,distance=40,pitch=.61}
 local s={phase=2,time=40,player={x=0,y=-.44,z=0},eclipse=.35}
 assert(scene:Draw(s,cam))
 local y=4
 local strip=scene.darkStrips[y]
 local tile=scene.tiles[(y-1)*8+6]
 assert(scene.tiles[(y-1)*8+5].tex.vertexColor[1]<.35)
 assert(not tile.dark and tile.tex.vertexColor[1]==1 and tile.u==5/8)
 assert(strip.tex.texture==tile.tex.texture and strip.u==tile.u)
 assert(math.abs(strip.u2-.675)<.00001 and strip.tex.vertexColor[1]<.35)
 for _,f in ipairs(strip.split) do assert(f.vertexColor[3]==.16) end
 assert(scene.veils[1].texture and scene.raid[1])
 s.eclipse=.5
 assert(scene:Draw(s,cam) and tile.dark)
 assert(not strip.tex:IsShown())
 s.eclipse=-1
 assert(scene:Draw(s,cam) and not tile.dark and tile.tex.vertexColor[1]==1)
 for _,f in ipairs(strip.split) do assert(not f:IsShown()) end
 ui:SelectEncounter("rashok")
end)
test("Archaedas renders the growing circuit, lit-side Purging and Warder energy",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start()
 now=now+.10;ui:Update(.10)
 local scene=ui.arBoard.scene
 local warder={x=.12,y=.15,kind="warder",hp=100,energy=88,absorb=12,plating=true,resonanceAt=39.8}
 local s={phase=1,time=40,player={x=0,y=-.44,z=0},access=50,eclipse=-.65,adds={warder},
    boss={x=.20,y=.18},
    lanes={{x=-.4,y=.13,x2=.43,y2=.13,width=.05,shows=39.8,start=41,ends=43,kind="circuit"}}}
 local cam={yaw=math.pi/2,distance=40,pitch=.61}
 assert(scene:Draw(s,cam) and scene.purgingRays[1].core:IsShown() and scene.lanes[1].chargeFloor.tex:IsShown())
 s.accessCrossBy=46
 assert(scene:Draw(s,cam) and not scene.purgingRays[1].core:IsShown())
 s.accessCrossBy=nil
 assert(scene.units.warder[1].resFill:IsShown() and scene.units.warder[1].plate:GetText():find("88/100",1,true))
 local model=scene.units.warder[1]
 assert(model.plating:IsShown() and model.shell:IsShown() and model.resPulse:IsShown())
 warder.plating=false;s.time=40.65;s.eclipse=.15
 assert(scene:Draw(s,cam) and model.plate:GetText():find("88/100 %-"))
 assert(not model.plating:IsShown() and model.shell:IsShown() and not model.resPulse:IsShown())
 s.access=nil;warder.hp=0;s.time=43
 assert(scene:Draw(s,cam) and not scene.purgingRays[1].core:IsShown()
    and not scene.lanes[1].chargeFloor.tex:IsShown() and not scene.units.warder[1].resFill:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Archaedas Continue pull resumes through repeated Purging ticks",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start(false,"apparatus")
 local f=assert(ui.arFight);local s=f.state
 s.events,s.adds,s.lanes,s.marks={},{},{},{}
 s.accessCrossBy=nil;s.purging=3;s.nextEclipseTick=s.time+.05
 s.player.x,s.player.y=s.eclipse+.25,-.68
 local function tick() now=now+.10;ui:Update(.10) end
 tick()
 assert(ui.modal:IsShown() and ui.modalTitle:GetText()=="Learning stop: Purging Protocol")
 local stopped=s.time
 clickText(ui,"Continue pull")
 for _=1,55 do tick() end
 assert(ui.arFight==f and s.time>stopped+5 and not ui.modal:IsShown())
 assert(s.lastDamage.name=="Purging Protocol")
 ui:SelectEncounter("rashok")
end)
test("Archaedas solved links fade while the next in-arena action remains visible",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start()
 now=now+.10;ui:Update(.10)
 local scene=ui.arBoard.scene
 local net=EL.ArchaedasPuzzle.New(41,5,1):Snapshot()
 for _,n in ipairs(net.nodes) do n.x,n.y=n.goalX,n.goalY end
 net.clearedAt=39.9;net.playerOwned=true;net.playerZ=.4
 local s={phase=1,time=40,player={x=0,y=-.44,z=0},eclipse=-.65,networkFade=net,access=117.9}
 local cam={yaw=math.pi/2,distance=40,pitch=.61}
 assert(scene:Draw(s,cam) and scene.puzzleBeams[1].core:IsShown())
 s.time=40.35
 assert(scene:Draw(s,cam) and not scene.puzzleBeams[1].core:IsShown() and s.access>s.time)
 ui:SelectEncounter("rashok")
end)
test("Archaedas Mainframe shows the raised hub, fill and arrival and hides outside Meltdown",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start(false,"mainframe")
 now=now+.10;ui:Update(.10)
 local g=ui.arBoard
 local scene=g.scene
 local s={phase=2,time=220,player={x=0,y=-.44,z=0},console={x=0,y=0,counter=0,goal=15},eclipse=.05}
 local cam={yaw=math.pi/2,distance=40,pitch=.61}
 assert(scene:Draw(s,cam))
 assert(scene.mainframe[1].wall:IsShown() and scene.consoleName:GetText()=="Mainframe Components")
 assert(scene.consoleLabel:IsShown() and scene.consoleLabel:GetText()=="0 / 15"
    and scene.consoleBar:IsShown() and not scene.consoleBarFill:IsShown())
 s.console.counter=5;s.console.lastArrival=219.9
 assert(scene:Draw(s,cam))
 assert(scene.consoleLabel:GetText()=="5 / 15" and scene.consoleBarFill:IsShown() and scene.consoleSpark:IsShown())
 s.time=221
 assert(scene:Draw(s,cam) and not scene.consoleSpark:IsShown())
 s.phase=3
 assert(scene:Draw(s,cam) and not scene.mainframe[1].wall:IsShown()
    and not scene.consoleLabel:IsShown() and not scene.consoleBarFill:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Archaedas telegraphs distinguish warning lanes, active effects and personal marks",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start()
 now=now+.10;ui:Update(.10)
 local scene=ui.arBoard.scene
 local player={x=0,y=-.44,z=0}
 local mass={x=.18,y=.17,radius=.13,born=39,progress=.45,order=2}
 local s={phase=3,time=40,player=player,eclipse=-.65,marks={{x=-.23,y=.1,radius=.16,kind="upload",ends=41}},
    lanes={{x=-.4,y=.13,x2=.43,y2=.13,width=.05,start=41,ends=43,kind="eradicate"}},
    masses={mass},nextMass=mass,cosmos={own=true,ends=41.5},
    stars={{x=.44,y=.25}},impacts={{x=.35,y=.16,radius=.13,kind="lightning",time=39.8}}}
 local cam={yaw=math.pi/2,distance=40,pitch=.61}
 assert(scene:Draw(s,cam))
 assert(scene.ownMark:IsShown() and scene.ownMark:GetText()=="COSMOS")
 assert(scene.circles[1].disc.tex:IsShown(),"filled upload radius is not visible")
 assert(scene.lanes[1].chargeFloor.tex:IsShown() and not scene.lanes[1].chargeWake.tex:IsShown()
    and not scene.lanes[1].left:IsShown() and not scene.lanes[1].sparks[1]:IsShown())
 assert(scene.impacts[1].column:IsShown() and scene.masses[1].orb:IsShown()
    and scene.masses[1].order:GetText()=="2" and scene.stars[1].orb:IsShown())
 assert(scene.masses[1].fall[1]:IsShown(),"falling Mass has no footprint tether")
 s.massRisk="star";s.soakStatus="avoid";mass.eta=2.5
 s.time=41.4
 assert(scene:Draw(s,cam))
 assert(scene.masses[1].order:GetText():find("HOLD OFF",1,true))
 assert(scene.lanes[1].chargeWake.tex:IsShown() and not scene.lanes[1].sparks[1]:IsShown()
    and not scene.impacts[1].column:IsShown())
 s.cosmos=nil;s.masses={};s.marks={};s.stars={};s.lanes={}
 assert(scene:Draw(s,cam))
 assert(not scene.ownMark:IsShown() and not scene.lanes[1].chargeFloor.tex:IsShown()
    and not scene.lanes[1].chargeWake.tex:IsShown() and not scene.masses[1].order:IsShown()
    and not scene.stars[1].orb:IsShown() and not scene.circles[2].disc.tex:IsShown()
    and not scene.masses[1].fall[1]:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Archaedas actors keep stable idle, motion and ownership through draw and pause",function()
 ui:Show();ui:SelectEncounter("archaedas");ui:Start()
 now=now+.10;ui:Update(.10)
 local scene=ui.arBoard.scene
 local boss,npc={x=.12,y=.15,yaw=math.pi-.04,moving=true},{x=.23,y=.48,yaw=0,moving=true,role="dps"}
 local a1,a2={kind="warder",x=-.14,y=.5,hp=100},{kind="warder",x=-.06,y=.31,hp=100}
 local s={phase=1,time=40,player={x=0,y=-.44,z=0},boss=boss,eclipse=-.65,raid={npc},adds={a1,a2}}
 local cam={yaw=math.pi/2,distance=40,pitch=.61}
 local changes,shows=0,0
 local actor=scene.boss.a
 assert(actor and scene.raid[1].a)
 local set,show=actor.SetAnimation,actor.Show
 actor.SetAnimation=function(self,...) changes=changes+1;return set(self,...) end
 actor.Show=function(self) shows=shows+1;return show(self) end
 local function draw(dt,paused)
   s.time=s.time+dt;now=now+dt;assert(scene:Draw(s,cam,1,paused))
 end
 draw(.1)
 local angle=scene.boss.yaw
 local kept=scene.units.warder[2]
 assert(scene.boss.anim==0 and kept.key==a2)
 for i=1,8 do
   boss.x=boss.x+(i%2==0 and -.0001 or .0001)
   boss.yaw=i%2==0 and -math.pi+.04 or math.pi-.04
   npc.x=npc.x+.00012
   draw(.02)
   assert(scene.boss.anim==0 and scene.raid[1].anim==0)
 end
 assert(changes==1 and shows==0)
 assert(math.abs(scene.boss.yaw-angle)<.20,"yaw wrapped around the long way")
 boss.x=boss.x+.015;npc.x=npc.x+.016
 draw(.05)
 assert(scene.boss.anim==5 and scene.raid[1].anim==5 and changes==2)
 a1.hp=0;s.adds={a2}
 local keptAnim=kept.anim
 draw(.04,true)
 assert(scene.boss.animRate==0 and kept.key==a2 and kept.anim==keptAnim and kept.a:IsShown())
 draw(.10)
 assert(scene.boss.anim==0 and scene.raid[1].anim==0 and scene.boss.animRate==1)
 assert(shows==0 and not scene.units.warder[1].a:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Archaedas coaches an assigned star before soak and late Eclipse before the next Mass",function()
 local C=EL.ArchaedasCoach
 local s={phase=3,time=310,player={x=.78,y=.1},eclipse=.69,masses={{progress=.91}},cosmos={own=true,ends=312},lanes={}}
 assert(C.Overlap(s)=="ownStarMass")
 local name,action=C.Read(s,true)
 assert(name:find("Cosmos",1,true) and action:find("Dein Stern zuerst",1,true))
 s.cosmos.own=false
 assert(C.Overlap(s)=="eclipseMass")
 s.lanes={{start=311,ends=314}}
 assert(C.Overlap(s)=="lightningMass")
 s.lanes={};s.eclipse=.20
 assert(C.Overlap(s)=="starMass")
 s.result="failed";assert(C.Overlap(s)==nil)
end)
test("Kethrezar menu, chase camera, F and phases use the full 3D shell",function()
 ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore");clickText(ui,"Keth'rezar - Heroic")
 assert(ui.options.scenario=="kethrezar" and ui.modalTitle:GetText()=="Keth'rezar: Practice")
 clickText(ui,"Full pull")
 local f=assert(ui.kethFight);local s=f.state
 local function tick() now=now+.10;ui:Update(.10) end
 tick()
 local g=assert(ui.kethBoard)
 assert(g.scene.active and g.scene.frame:IsShown() and g.scene.boss.a.displayID==147708)
 assert(g.card.hp:GetText():find("Keth'rezar",1,true))
 assert(not ui.azGuide.panel:IsShown())
 local row=s.player.y;local ch=g.scene.cy
 keyboard.W=true;fire(ui.input.frame,"OnKeyDown","W");for _=1,10 do tick() end
 keyboard.W=nil;fire(ui.input.frame,"OnKeyUp","W")
 assert(s.player.y>row+.12 and g.scene.cy>ch+.12)
 local hp=s.bossHP
 keyboard.F=true;fire(ui.input.frame,"OnKeyDown","F");tick()
 keyboard.F=nil;fire(ui.input.frame,"OnKeyUp","F")
 assert(s.bossHP<hp and s.playerShots>0)
 s.bossHP,s.nextShot=30.03,0
 s.player.x,s.player.y=.91,0
 s.domain={x=0,y=-.15,r=.47,group=1,active=true,hits=1,impact=s.time-1,ends=s.time+4}
 s.orbs={{x=0,y=.02,slot=5,speed=.08,own=true}}
 keyboard.F=true;fire(ui.input.frame,"OnKeyDown","F");tick()
 keyboard.F=nil;fire(ui.input.frame,"OnKeyUp","F")
 assert(s.phase==2 and not s.domain and #s.orbs==0 and not s.player.boundUntil)
 assert(not g.domainTag:IsShown() and g.card.title:GetText()=="End of Oblivion")
 assert(g.card.timer:GetText():find("30% HP",1,true))
 for _=1,5 do tick() end
 assert(s.boss.hidden and not g.scene.boss.visible,"transition hides the native boss at the center")
 for _=1,9 do tick() end
 assert(not s.boss.hidden and g.scene.boss.visible and s.boss.y>.43,"boss reappears on far side")
 assert(not (ui.modal and ui.modal:IsShown()),"hard push must not raise an old-phase learning stop")
 ui:ShowTrainingTools();clickText(ui,"A/B soaks")
 assert(ui.kethFight.state.time==6 and ui.kethCheckpoint=="domain")
 ui:ShowTrainingTools();clickText(ui,"Phantasmal Echoes")
 assert(ui.kethFight.state.time==76)
 ui:ShowTrainingTools();clickText(ui,"End of Oblivion (30%)")
 assert(ui.kethFight.state.phase==2 and ui.kethFight.state.bossHP==30)
 tick()
 assert(g.scene.trim[4].shade:IsShown() or g.scene.trim[20].shade:IsShown())
 ui:SelectEncounter("archaedas");ui:Start(false,"totality");tick()
 assert(not g.frame:IsShown() and ui.arFight.state.phase==3)
 ui:SelectEncounter("rashok")
end)
test("Kethrezar shows fixed teams and changing Inner or Outer independently of orb coaching",function()
 ui:Show();ui:SelectEncounter("kethrezar")
 ui.seedBox:SetText("2");ui.azSeedOverride=true;ui:Start()
 local s=assert(ui.kethFight).state
 ui.kethPaused=true
 local function tick() now=now+.10;ui:Update(.10) end
 tick()
 local g=assert(ui.kethBoard)
 assert(s.player.group==1 and g.domainRole:GetText():find("YOU: A  |  NEXT: SOAK A  |  INNER",1,true))
 s.domain={group=1,x=0,y=-.15,r=.47,start=12,impact=17,ends=36.5,hits=0};s.domainCount=1;s.time=13
 tick();assert(g.domainRole:GetText():find("SOAK A  |  INNER: step in",1,true))
 s.domain.active=true;s.player.inside=true;s.pairSoaks=1;s.time=18
 tick();assert(g.domainRole:GetText():find("INNER: stay in  |  1/1",1,true))
 s.domain={group=2,x=0,y=-.15,r=.47,start=52,impact=57,ends=76.5,hits=0};s.domainCount=2
 s.player.inside=nil;s.player.tempered=107;s.time=53
 tick();assert(g.domainRole:GetText():find("SOAK B  |  OUTER: stay out",1,true))
 s.domain.active=true;s.time=58
 s.orbs={{x=.2,y=-.69,portalX=.2,portalY=-.90,own=true,born=56}}
 tick()
 assert(g.card.title:GetText()=="Writhing Madness" and g.card.timer:GetText():find("YOUR ORB",1,true))
 assert(g.domainTag:IsShown() and g.domainRole:GetText():find("OUTER: stay out  |  1/1",1,true))
 g.card.button:GetScript("OnClick")(g.card.button)
 assert(ui.modalBody:GetText():find("A enters on the first Abyssal Domain, B on the second",1,true))
 ui:CloseModal()
 ui:Start(false,"final");tick();assert(not g.domainTag:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Kethrezar missed assigned real Domain pauses, continues and rewinds the same pull",function()
 ui:Show();ui:SelectEncounter("kethrezar")
 ui.seedBox:SetText("2");ui.azSeedOverride=true;ui:Start()
 local f=assert(ui.kethFight)
 local function tick() now=now+.25;ui:Update(.25) end
 for _=1,75 do if ui.modal:IsShown() then break end;tick() end
 local s=f.state
 assert(s.lastMistake.key=="domain" and s.lastMistake.detail=="missed")
 assert(ui.modalTitle:GetText():find("Abyssal Domain",1,true))
 local after=s.time
 tick();assert(s.time==after)
 assert(clickReview("Retry from here"));assert(f.state~=s and f.state.seed==2 and ui.kethFight==f)
 assert(f.state.time<after and f.rewound and not ui.modal:IsShown())
 for _=1,45 do if ui.modal:IsShown() then break end;tick() end
 local again=f.state
 assert(again.lastMistake.key=="domain" and ui.modal:IsShown() and math.abs(again.time-after)<.03)
 assert(clickReview("Continue pull"));tick();assert(f.state==again and again.time>after and not ui.modal:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Eccutus opens the native forge room and all four training entry points",function()
 ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore");clickText(ui,"Forgewatcher Eccutus - Heroic")
 assert(ui.options.scenario=="eccutus" and ui.modalTitle:GetText()=="Forgewatcher Eccutus: Practice")
 clickText(ui,"Full pull")
 local function tick() now=now+.10;ui:Update(.10) end
 tick()
 local f=assert(ui.wcSoloFight);local g=assert(ui.wcSoloBoard)
 assert(g.scene.active and g.scene.boss.a.displayID==147749)
 assert(g.card.hp:GetText():find("Forgewatcher Eccutus",1,true))
 local p=f.state.player
 local y=p.y
 keyboard.W=true;fire(ui.input.frame,"OnKeyDown","W");for _=1,10 do tick() end
 keyboard.W=nil;fire(ui.input.frame,"OnKeyUp","W")
 assert(p.y>y+.10)
 keyboard.F=true;fire(ui.input.frame,"OnKeyDown","F");tick()
 keyboard.F=nil;fire(ui.input.frame,"OnKeyUp","F")
 assert(f.state.playerShots>0)
 ui:ShowTrainingTools();clickText(ui,"Forge Order: beam swap");assert(ui.wcSoloFight.state.time>114)
 ui:ShowTrainingTools();clickText(ui,"Constellating Arrow");assert(ui.wcSoloFight.state.phase==2)
 ui:ShowTrainingTools();clickText(ui,"Cynosure Staff");assert(ui.wcSoloFight.state.phase==3)
 ui:SelectEncounter("kethrezar");ui:Start(false,"final");tick()
 assert(not g.frame:IsShown() and ui.kethFight.state.phase==2)
 ui:SelectEncounter("rashok")
end)
test("Eccutus draws three Containment panels and only one Lens Flare curtain",function()
 ui:Show();ui:SelectEncounter("eccutus");ui:Start()
 now=now+.10;ui:Update(.10)
 local g=assert(ui.wcSoloBoard);local scene=g.scene
 local fight=EL.EccutusFight.New(41)
 while fight.state.time<56.5 do fight:Advance(.10,{}) end
 assert(scene:Draw(fight.state,ui.camera,true))
 for i=1,3 do assert(scene.walls.wall[i]:IsShown(),"missing visible wall panel "..i) end
 while fight.state.time<106.75 do fight:Advance(.10,{}) end
 assert(scene:Draw(fight.state,ui.camera,true))
 for i=1,3 do assert(not scene.walls.wall[i]:IsShown()) end
 assert(#scene.walls.lens==1 and scene.walls.lens[1]:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Eccutus shows beam stacks on the player and exact NPC, then clears expired labels",function()
 ui:Show();ui:SelectEncounter("eccutus");ui:Start(false,"forge")
 now=now+.10;ui:Update(.10)
 local s=assert(ui.wcSoloFight).state;local g=assert(ui.wcSoloBoard);local scene=g.scene
 local p,n=s.player,s.raid[7]
 n.x,n.y=p.x+.09,p.y+.13
 p.stacks,p.beamUntil=8,s.time+15
 n.stacks,n.beamUntil=3,s.time+15
 s.forge={enabled=true,charge=0,lanes={{a={x=0,y=.4},b=p,soaker=p}},own=1,helper=n,swapAt=s.time+4}
 assert(scene:Draw(s,ui.camera,true))
 assert(scene.playerBeamStack:GetText()=="SOAKING  /  x8" and scene.playerBeamStack:IsShown())
 assert(scene.npcBeamStacks[7]:GetText()=="BEAM  /  x3" and scene.npcBeamStacks[7]:IsShown())
 assert(not scene.npcBeamStacks[1]:IsShown())
 local _,_,detail=EL.WorldcoreSoloSpecs.eccutus.coach(s)
 assert(detail:find("You: x8",1,true) and detail:find("Backup: x3",1,true))
 s.forge=nil
 p.beamUntil=s.time
 assert(scene:Draw(s,ui.camera,true))
 assert(not scene.playerBeamStack:IsShown() and scene.npcBeamStacks[7]:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Eccutus reviews a real misplaced matrix and rewinds without rerolling",function()
 ui:Show();ui:SelectEncounter("eccutus")
 ui.seedBox:SetText("2");ui.azSeedOverride=true;ui:Start()
 local f=assert(ui.wcSoloFight)
 local function tick() now=now+.25;ui:Update(.25) end
 for _=1,100 do if ui.modal:IsShown() then break end;tick() end
 local s=f.state
 assert(s.lastMistake.key=="matrix" and s.lastMistake.detail=="drop")
 assert(ui.modalTitle:GetText():find("Titanic Matrices",1,true))
 local after=s.time
 tick();assert(s.time==after)
 assert(clickReview("Retry from here"));assert(f.state~=s and f.state.seed==2 and ui.wcSoloFight==f)
 for _=1,45 do if ui.modal:IsShown() then break end;tick() end
 local again=f.state
 assert(again.lastMistake.key=="matrix" and ui.modal:IsShown())
 assert(clickReview("Continue pull"));tick();assert(f.state==again and again.time>after and not ui.modal:IsShown())
 ui:SelectEncounter("rashok")
end)
test("Vixilath connects the native bridge, ground-aimed Aegis, cargo and Kick",function()
 ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore");clickText(ui,"Vixilath - Heroic")
 assert(ui.options.scenario=="vixilath" and ui.modalTitle:GetText()=="Vixilath: Practice")
 clickText(ui,"First Omega Beam")
 local function tick() now=now+.25;ui:Update(.25) end
 for _=1,13 do tick() end
 local f=assert(ui.wcSoloFight);local s=f.state;local p=s.player
 local g=assert(ui.wcSoloBoard)
 assert(g.scene.active and g.scene.boss.a.displayID==145383 and s.cycle==1)
 local c=s.cannons[1]
 p.x,p.y=c.crate.x,c.crate.y
 g.actions[1]:GetScript("OnClick")(g.actions[1]);assert(p.ammo and p.ammo.cannon==1)
 p.x,p.y=c.x,c.y
 g.actions[2]:GetScript("OnClick")(g.actions[2]);assert(c.mode=="loaded" and not p.ammo and p.sick>s.time)
 p.sick=0
 -- This board is reused by later co-op pulls. Aim through its real camera.
 local oldX,oldY=cursorX,cursorY
 local sx,sy=g.scene:Project(.12*39,.24*39,0)
 cursorX=(sx+g.scene.frame:GetLeft())*g.scene.scale
 cursorY=(sy+g.scene.frame:GetBottom())*g.scene.scale
 g.actions[3]:GetScript("OnClick")(g.actions[3]);assert(ui.aiming=="vixDome")
 fire(ui.input.frame,"OnMouseDown","LeftButton")
 cursorX,cursorY=oldX,oldY
 assert(not ui.aiming and c.mode=="spent" and s.dome and math.abs(s.dome.y-.24)<.0001)
 s.adds={{x=p.x+.05,y=p.y,kind="wing",hp=80,ends=s.time+3,aim={x=p.x,y=p.y},next=s.time+1}}
 keyboard.T=true;fire(ui.input.frame,"OnKeyDown","T")
 keyboard.T=nil;fire(ui.input.frame,"OnKeyUp","T")
 assert(s.playerKicks==1 and not s.adds[1].ends)
 ui:SelectEncounter("eccutus");ui:Start(false,"staff");tick()
 assert(not g.frame:IsShown() and ui.wcSoloFight.state.phase==3)
 ui:SelectEncounter("rashok")
end)
test("Vixilath connects unbound 1/2/3 only to an active cache, never to firing",function()
 ui:Show();ui:SelectEncounter("vixilath");ui:Start(false,"operator")
 for i=1,7 do now=now+.10;ui:Update(.1) end
 local f=assert(ui.wcSoloFight);local s=f.state;local c=s.cannons[1]
 local p,input=s.player,ui.input
 local function key(k)
  fire(input.frame,"OnKeyDown",k);fire(input.frame,"OnKeyUp",k)
 end
 assert(c.cache and c.ownRunner and c.previous=="amp")
 key("1");assert(not p.ammo and c.cache,"cannot repeat the previous round")
 local prev,mode=ui.options.bindings,ui.options.bindingPreset
 ui.options.bindingPreset,ui.options.bindings="custom",{forward="3"}
 input:RefreshBindings()
 key("3");assert(not p.ammo and c.cache,"movement bindings win")
 ui.options.bindings,ui.options.bindingPreset=prev,mode
 input:RefreshBindings()
 ui.wcSoloPaused=true;key("3");ui.wcSoloPaused=false
 assert(not p.ammo and c.cache,"no selection during pause")
 p.x=0;key("3");assert(not p.ammo and c.cache,"no pickup from across the bridge")
 p.x,p.y=c.crate.x,c.crate.y
 c.previous=nil
 for k,kind in ipairs({"amp","clear","dome"}) do
  c.cache,p.ammo=true,nil
  key(tostring(k))
  assert(p.ammo and p.ammo.kind==kind and p.ammo.cannon==1 and not c.cache,"wrong pickup "..kind)
 end
 p.x,p.y=c.x,c.y
 assert(f:Interact("load"));p.sick=0
 key("3");assert(c.mode=="loaded" and not s.dome,"number key fired the cannon")
 ui:SelectEncounter("rashok")
end)
test("Vixilath reviews a real fall and continues the exact recovered state",function()
 ui:Show();ui:SelectEncounter("vixilath");ui:Start()
 local f=ui.wcSoloFight
 now=now+.25;ui:Update(.25)
 local s=f.state
 s.player.x=.58
 now=now+.25;ui:Update(.25)
 assert(s.lastMistake.key=="fall" and ui.modalTitle:GetText():find("Bridge Fall",1,true))
 local t=s.time
 now=now+.25;ui:Update(.25);assert(s.time==t)
 assert(clickReview("Continue pull"))
 now=now+.25;ui:Update(.25);assert(f.state==s and s.time>t)
 ui:SelectEncounter("rashok")
end)
test("Gemellus shows the native platform, all three constellations and a health-conserving kick",function()
 ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore");clickText(ui,"Gemellus Prime - Heroic")
 assert(ui.options.scenario=="gemellus" and ui.modalTitle:GetText()=="Gemellus Prime: Practice")
 clickText(ui,"First Proliferate: spread")
 local function tick() now=now+.25;ui:Update(.25) end
 for _=1,13 do tick() end
 local f=assert(ui.wcSoloFight);local s=f.state;local g=assert(ui.wcSoloBoard);local p=s.player
 assert(g.scene.active and g.scene.boss.a.displayID==147714 and s.proliferate)
 assert(g.cast:IsShown() and g.castText:GetText():find("Proliferate",1,true))
 g.actions[3]:GetScript("OnClick")(g.actions[3])
 assert(s.plan=="pair" and EL.GemellusFight.Classify(s.proliferate.goals)=="pair")
 local pool={hp=82,max=82,members={}}
 local first={x=p.x+.06,y=p.y,role="mercurial",gen=0,hp=82,id=1,ends=s.time+3,pool=pool}
 pool.members[1]=first
 s.adds={first};s.addSeq=1
 keyboard.T=true;fire(ui.input.frame,"OnKeyDown","T")
 keyboard.T=nil;fire(ui.input.frame,"OnKeyUp","T")
 assert(s.splits==1 and #s.adds==3 and s.adds[1].hp==0)
 assert(s.adds[2].pool==pool and s.adds[3].pool==pool and pool.hp==82 and s.adds[2].hp==82 and s.adds[3].hp==82)
 assert(f:Damage() and pool.hp==70 and s.adds[2].hp==70 and s.adds[3].hp==70)
 ui:ShowTrainingTools();clickText(ui,"Leader of the Swarm");assert(ui.wcSoloFight.state.shattered.invaders and ui.wcSoloFight.state.plan=="swarm")
 ui:ShowTrainingTools();clickText(ui,"Two From One");assert(ui.wcSoloFight.state.shattered.swarm and ui.wcSoloFight.state.plan=="pair")
 ui:SelectEncounter("vixilath");ui:Start(false,"omega");tick()
 assert(not g.frame:IsShown() and ui.wcSoloFight.state.chapter~="pair")
 ui:SelectEncounter("rashok")
end)
test("Gemellus rejects an actual invalid formation and rewinds that same cast",function()
 ui:Show();ui:SelectEncounter("gemellus")
 ui.seedBox:SetText("2");ui.azSeedOverride=true;ui:Start(false,"stars")
 local f=assert(ui.wcSoloFight)
 assert(f:SetPlan("pair"))
 local function tick() now=now+.25;ui:Update(.25) end
 for _=1,55 do if ui.modal:IsShown() then break end;tick() end
 local s=f.state
 assert(s.lastMistake.key=="stars" and s.lastMistake.detail=="invalid" and s.enraged)
 assert(ui.modalTitle:GetText():find("Proliferate",1,true) and ui.modalBody:GetText():find("valid constellation",1,true))
 local after=s.time
 tick();assert(s.time==after)
 assert(clickReview("Retry from here"));assert(f.state~=s and f.state.seed==2 and ui.wcSoloFight==f)
 local rewound=f.state
 assert(not rewound.enraged and rewound.time<after and rewound.plan=="pair")
 ui:SelectEncounter("rashok")
end)
test("Oracle opens all independent 3D vision drills with native boss models",function()
 ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore");clickText(ui,"The Oracle - Heroic")
 assert(ui.options.scenario=="oracle" and ui.modalTitle:GetText()=="The Oracle: Practice")
 clickText(ui,"Vision: Turalyon")
 local function tick() now=now+.25;ui:Update(.25) end
 tick()
 local f=assert(ui.wcSoloFight);local s=f.state;local g=assert(ui.wcSoloBoard);local p=s.player
 assert(s.phase==2 and g.scene.active and g.scene.bosses[2].a.displayID==141146)
 assert(g.card.hp:GetText():find("Turalyon",1,true) and g.card.timer:GetText():find("ENERGY",1,true))
 local o=s.adds
 o[1]={x=p.x+.09,y=p.y,role="mage",hp=48,max=48,id=1,castStart=s.time-1,ends=s.time+4,assigned=true}
 tick()
 assert(g.cast:IsShown() and g.castText:GetText():find("Blinding Light",1,true))
 keyboard.T=true;fire(ui.input.frame,"OnKeyDown","T")
 keyboard.T=nil;fire(ui.input.frame,"OnKeyUp","T")
 assert(s.kicks==1 and o[1].kicked and not o[1].ends)
 ui:ShowTrainingTools();clickText(ui,"Vision: Arator");tick()
 assert(ui.wcSoloFight.state.phase==3 and g.scene.bosses[3].a.displayID==147070)
 ui:ShowTrainingTools();clickText(ui,"Final phase: Desolation");tick()
 assert(ui.wcSoloFight.state.phase==4 and g.scene.bosses[4].a.displayID==146703)
 ui:SelectEncounter("rashok")
end)
test("Oracle tank soak reviews the actual missed soak and continues without restarting",function()
 ui:Show();ui:SelectEncounter("oracle");ui:Start(false,"final")
 local function tick() now=now+.25;ui:Update(.25) end
 tick()
 local f=assert(ui.wcSoloFight);local s=f.state
 s.beam=nil
 s.dangers[1]={key="mind",x=0,y=.85,r=.18,ends=s.time+.40}
 for _=1,4 do if ui.modal:IsShown() then break end;tick() end
 assert(s.lastMistake.key=="mind" and s.lastMistake.detail=="missedSoak")
 local t=s.time
 assert(ui.modalTitle:GetText():find("Mind Crush",1,true))
 tick();assert(s.time==t)
 assert(clickReview("Continue pull"));tick();assert(f.state==s and s.time>t)
 ui:SelectEncounter("rashok")
end)


test("Xal'atath guide distinguishes the Journal and draws each new practice entry in both languages",function()
 local old=GetLocale
 local ok,err=pcall(function()
  for _,locale in ipairs({"enUS","deDE"}) do
   GetLocale=function() return locale end
   local de=locale=="deDE"
   for _,entry in ipairs({{"torment",4.2},{"orbits",6.6},{"light",4.2},{"infinity",3.3}}) do
    ui:Show();ui:ShowEncounters("worldcore")
    clickText(ui,de and "Journal-Guide" or "Journal guide")
    local guide=ui.modalBody:GetText()
    assert(guide:find("Journal",1,true) and not guide:find("Maximum") and guide:find("Maw of Infinity"))
    clickText(ui,de and "Diesen Boss üben" or "Practice this boss")
    local button
    for _,v in ipairs(EL.WorldcoreSoloSpecs.xalatath.checkpoints) do if v[1]==entry[1] then button=v[2]() end end
    clickText(ui,button)
    now=now+.10;ui:Update(.10)
    local f=ui.wcSoloFight;local s=f.state;local scene=ui.wcSoloBoard.scene
    assert(s.chapter==entry[1] and #scene.raid==11)
    for i=1,math.floor(entry[2]*10) do f:Advance(.10,{}) end
    for _,yaw in ipairs({0,1.2,3.8}) do assert(scene:Draw(s,{yaw=yaw,pitch=.55,distance=42},true)) end
    if s.fear then
     local cfg=EL.WorldcoreSoloSpecs.xalatath
     assert(cfg.healthName(s)==(de and "Albtraum" or "Nightmare"))
     s.player.yaw=math.atan2(s.fear.y-s.player.y,s.fear.x-s.player.x)
     local p=s.player
     local px,py,yaw=p.x,p.y,p.yaw
     local function aimCue(word,plate)
      local _,action=cfg.coach(s)
      assert(action:find(word,1,true),action)
      assert(scene:Draw(s,{yaw=yaw,pitch=.55,distance=42},true))
      local tag=scene.adds[1].plate
      assert(tag:IsShown() and tag:GetText()==plate,"Nightmare plate: "..tag:GetText())
     end
     s.melee=true
     aimCue(de and "Geh näher" or "Move closer",de and "NÄHER RAN" or "MOVE CLOSER")
     assert(not f:Damage())
     p.x,p.y=s.fear.x-.13*math.cos(yaw),s.fear.y-.13*math.sin(yaw)
     p.yaw=yaw+math.pi
     aimCue(de and "drehen" or "Turn",de and "UMDREHEN" or "TURN TO FACE")
     assert(not f:Damage())
     p.yaw=yaw
     aimCue(de and "angreifen" or "Attack",de and "F / ANGRIFF" or "F / ATTACK")
     assert(f:Damage() and f.state.shotTarget==s.fear)
     p.x,p.y=px,py;s.melee=nil
     f:Advance(.25,{});f:Advance(.25,{})
     local _,action=cfg.coach(s)
     assert(action:find("F",1,true) and f:Damage() and cfg.healthValue(s)<100)
    elseif s.orbitOwn then
     assert(scene.labels[4]:GetText():find(de and "S" or "MATCH",1,true))
    else assert(s.black or s.crescent) end
    ui:SelectEncounter("rashok")
   end
  end
 end)
 GetLocale=old;assert(ok,err)
end)
test("Xal'atath labels provisional practice and loads the native display and shared recollection health",function()
 ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore")
 assert(ui.modalBody:GetText():find("not PTR-verified",1,true))
 clickText(ui,"Xal'atath - Journal Preview")
 assert(ui.options.scenario=="xalatath" and ui.modalTitle:GetText()=="Xal'atath: Practice")
 clickText(ui,"Descent: Horizon's Gates")
 local function tick() now=now+.2;ui:Update(.2) end
 tick()
 local f=assert(ui.wcSoloFight);local s=f.state;local g=assert(ui.wcSoloBoard);local p=s.player
 assert(s.phase==2 and g.scene.active and g.scene.bosses[1].a.displayID==147740)
 assert(g.card.timer:GetText():find("Journal preview",1,true))
 local o=s.gates[s.gateIndex];p.x,p.y=o.x,o.y
 tick();assert(not p.subrealm and g.castText:GetText():find("One With the Worldsoul",1,true))
 for _=1,16 do tick() end
 assert(p.subrealm and g.card.hp:GetText():find("Dark Recollections",1,true))
 local hp=s.memoryHP
 ui:UseSelectedAbility();assert(s.memoryHP<hp)
 for _=1,7 do tick() end
 assert(s.dilation>=1 and g.card.timer:GetText():find("Dilation ",1,true))
 ui:UseSelectedAbility();assert(s.nextShot-s.time<.48)
 s.memoryHP=.1;tick()
 assert(s.releaseAt and p.subrealm and g.card.title:GetText():find("Recollections defeated",1,true))
 assert(g.card.next:GetText():find("Twilight Execution",1,true) and not f:Damage())
 for _=1,12 do tick() end
 assert(s.phase==3 and not p.subrealm and g.cast:IsShown() and g.castText:GetText():find("Twilight Execution",1,true))
 assert(s.cast.ends-s.cast.start==30)
 ui:SelectEncounter("rashok")
end)
test("Xal'atath Twilight counts accepted co-op damage once and repeats it in the hammer",function()
 local f=EL.XalatathFight.New(8,"hammer");local s=f.state
 EL.WorldcoreCoop.ApplyDamage(s,"xalatath",7)
 assert(s.bossHP==62 and s.burstDamage==7)
 for i=1,301 do f:Advance(.10,{}) end
 assert(s.breaks==1 and s.phase==4 and math.abs(s.bossHP-46)<.02)
end)
test("Xal'atath Deliverance uses a real ground point and explains a real miss",function()
 ui:Show();ui:SelectEncounter("xalatath");ui:Start(false,"empress")
 local function tick() now=now+.20;ui:Update(.20) end
 tick()
 local f=assert(ui.wcSoloFight);local s=f.state;local g=assert(ui.wcSoloBoard)
 assert(s.phase==4 and g.scene.bosses[2].a.fileID==8649657 and g.scene.bosses[2].visible)
 assert(g.scene.soul[1].a.fileID==8200413 and g.scene.soul[1].visible)
 local scale=EL.XalatathFight.scale
 s.crescent={start=s.time,ends=s.time+.05,dir=0,spot={x=.79,y=0}}
 s.player.x,s.player.y=.79,0
 tick()
 assert(s.worldsoulMight==1 and s.emPower==1 and s.crest==1)
 assert(g.card.timer:GetText():find("Might 1",1,true))
 assert(not g.scene.soul[1].visible and g.scene.soul[2].visible and g.scene.soul[2].a.fileID==8200414)
 s.charge=1
 s.adds[1]={x=.12,y=.15,key="march",born=s.time,ends=s.time+6,id=1,aim={x=.34,y=.56}}
 g.actions[1]:GetScript("OnClick")(g.actions[1])
 assert(ui.aiming=="xalDeliver")
 ui:UseAbility("xalDeliver",.12*scale,.15*scale)
 assert(s.charge==0 and s.evaporated==1 and s.adds[1].deadAt and not ui.aiming)
 s.charge=1
 g.actions[1]:GetScript("OnClick")(g.actions[1])
 ui:UseAbility("xalDeliver",.86*scale,.30*scale)
 tick()
 assert(s.lastMistake.detail=="empty" and ui.modalTitle:GetText():find("Deliverance",1,true))
 local t=s.time
 tick();assert(s.time==t)
 assert(clickReview("Continue pull"));tick();assert(f.state==s and s.time>t)
 ui:SelectEncounter("rashok")
end)

test("Xal'atath shows the German preview label and keeps an Empress fallback while the asset loads",function()
 local old=GetLocale
 GetLocale=function() return "deDE" end
 local ok,err=pcall(function()
  ui:Show();ui:ShowEncounters();clickText(ui,"Worldcore")
  assert(ui.modalBody:GetText():find("nicht PTR-bestätigt",1,true))
  clickText(ui,"Xal'atath - Journal-Vorschau")
 end)
 GetLocale=old
 assert(ok,err)
 ui:Start(false,"empress")
 local g=assert(ui.wcSoloBoard);local scene=g.scene
 local boss=scene.bosses[2]
 local load=boss.a.IsLoaded
 boss.scale=nil;boss.check=0;boss.a.IsLoaded=function() return false end
 now=now+.2;ui:Update(.2)
 assert(scene.bosses[1].visible and not boss.visible)
 boss.a.IsLoaded=load
 now=now+.4;ui:Update(.4)
 assert(boss.visible and not scene.bosses[1].visible)
 ui:SelectEncounter("rashok")
end)

test("Xal'atath resolves the final Plummet before opening the Eyes and announces actionable overlaps",function()
 local F=EL.XalatathFight
 local f=F.New(411,"pull")
 local s=f.state
 s.time=107; s.nextEvent=#s.events; s.nextPulse=108; s.nextStrike=108
 for _=1,15 do f:Advance(.1,{}) end
 assert(s.time>108 and s.phase==1 and #s.marks==2)
 for _=1,40 do f:Advance(.1,{}) end
 assert(s.phase==2 and #s.marks==0 and s.gatesOpenAt>s.time)
 assert(s.history[2].at>=112 and s.cast.key=="gateWindup")
 local final=F.New(411,"empress")
 local st=final.state
 for _=1,310 do final:Advance(.1,{}) end
 assert(st.energy>90 and st.energy<100 and not st.crescent)
 for _=1,12 do final:Advance(.1,{}) end
 assert(st.energy==100 and st.crescent)
 local t=st.time
 local orbit={untilAt=t+3}
 st.orbitOwn={orbit=orbit,tone="sun"}
 local key,_,own,second=F.Focus(st)
 assert(key=="crescent" and own and second=="cloak")
 local _,_,_,nextText=EL.WorldcoreSoloSpecs.xalatath.coach(st)
 assert(nextText:find("Also active:",1,true) and nextText:find("Galaxy's Cloak",1,true))
end)

test("Xal'atath layers native Devour art without replacing the exact safe Crescent",function()
 ui:Show();ui:SelectEncounter("xalatath");ui:Start(false,"empress")
 local function tick() now=now+.2;ui:Update(.2) end
 tick()
 local f,g=assert(ui.wcSoloFight),assert(ui.wcSoloBoard)
 local s,scene=f.state,g.scene
 local raw=EL.XalatathFight.crescentRules
 s.crescent={start=s.time,ends=s.time+4,dir=0,spot={x=.79,y=0}}
 assert(EL.XalatathFight.InCrescent(s.crescent,{x=(raw.inner+raw.outer)/2,y=0}))
 assert(not EL.XalatathFight.InCrescent(s.crescent,{x=.3,y=0}))
 assert(not EL.XalatathFight.InCrescent(s.crescent,{x=-.79,y=0}))
 tick()
 assert(scene.nativeSpell.devour.a.fileID==8559839 and scene.nativeSpell.devour.visible and scene.sectorN==60)
 s.crescent=nil;tick()
 assert(not scene.nativeSpell.devour.visible and scene.sectorN==0)
 ui:SelectEncounter("rashok")
end)

local function testSavedWorldcoreStartup(scenario)
 local priorInstance,priorOptions,namedFrame=EL.instance,EL.Store.GetOptions(),EncounterLabWindow
 EL.instance=nil
 EL.Store.SaveOptions({scenario=scenario})
 local ok,err=pcall(function()
  SlashCmdList.ENCOUNTERLAB('')
  local cold=assert(EL.instance)
  assert(cold.options.scenario==scenario and cold.frame:IsShown() and cold.selectingEncounter)
  cold:SelectEncounter(scenario)
  assert(cold.drillOptionsButton:IsShown() and cold.drillOptionsButton.caption:GetText()=="Practice")
  fire(cold.drillOptionsButton,'OnClick')
  assert(cold.modal:IsShown() and cold.modalTitle:GetText():find(": Practice",1,true))
 end)
 if EL.instance then EL.instance:Hide() end
 EL.instance,EncounterLabWindow=priorInstance,namedFrame
 EL.Store.SaveOptions(priorOptions)
 assert(ok,err)
end
for _,scenario in ipairs({"kethrezar","eccutus","vixilath","gemellus","oracle","xalatath"}) do
 test("/el cold start with saved "..scenario,function() testSavedWorldcoreStartup(scenario) end)
end

test("Chat, Alt and keyboard focus stop all eight labs on the input frame",function()
 ui:Show()
 for _,id in ipairs(EL.WorldcoreCoop.order) do
  ui:ShowEncounters("worldcore");ui:ShowWorldcoreLab(id)
  clickText(ui,"Full pull")
  local s=assert(ui.labRun).model.state
  for k=1,10 do now=now+.10;ui:Update(.1) end
  for _,key in ipairs({"ENTER","LALT","text"}) do
   local before=s.time
   if key=="text" then focus={};ui:Update(.1);focus=nil else ui.input:KeyDown(key) end
   ui:Update(.2)
   assert(not ui.input.active and s.time==before,id.." ran during "..key)
   ui.input:Acquire();ui:TogglePause();ui:Update(.1)
   assert(s.time>before,id.." did not resume")
  end
 end
 ui:Hide()
end)
test("Focus pauses the replay and its source, slash navigation closes playback",function()
 ui:Show();ui:SelectEncounter("sszorak");ui:Start()
 for n=1,16 do ui:Update(.1) end
 ui.sim.state.failureSerial=1
 ui.sim.state.failure={serial=1,reason="Tempest tornado",time=ui.sim.state.time,x=0,y=-8}
 ui.sim:_kill("Tempest tornado");ui:Update(0);ui:BeginReplay();assert(ui.replay)
 local before=ui.replayTime
 ui.input:KeyDown("ENTER");ui:Update(.25)
 assert(not ui.replayPlaying and ui.replayTime==before)
 ui:EndReplay();assert(ui.sim.state.status=="paused")
 ui:BeginReplay();ui.input:KeyDown("SLASH")
 SlashCmdList.ENCOUNTERLAB("oracle")
 assert(not ui.replay and not ui.rehearsal and not ui.replayBar:IsShown() and not ui.renderer.replayTrail)
 ui:SeekReplay(1);ui:Hide()
end)
test("Xal'atath applies co-op hits to the shield before boss health",function()
 local w=EL.WorldcoreCoop
 local f=EL.XalatathFight.New(8,"empress")
 local s=f.state
 local hp=s.bossHP
 s.shield=1.9
 w.ApplyDamage(s,"xalatath",.04)
 assert(s.bossHP==hp and math.abs(s.shield-1.86)<.00001)
 w.ApplyDamage(s,"xalatath",2)
 assert(math.abs(s.bossHP-hp+.14)<.00001 and s.shield==0)
 w.Attach(s,"xalatath",1,2)
 local d={id="xalatath",players=2,out="p",damage=0}
 w.controls[s]=d
 s.shield=.3;hp=s.bossHP
 assert(f:Damage() and s.bossHP==hp)
 local share=.072*(1+s.emPower)/2
 assert(math.abs(s.shield-.3+share)<.00001 and math.abs(d.damage-share)<.00001)
 w.controls[s]=nil
end)
test("Worldcore co-op beta: both clients can start all bosses, move, pause and share boss damage",function()
 local lead=ui
 local guest=EL.UI.New()
 guest:Show()
 local named=EncounterLabWindow
 local w=EL.WorldcoreCoop
 local queue,roster={},{lead=true,mate=true}
 local function session(name)
  return w.New({now=GetTime,blocked=InCombatLockdown,context=function()
   return {name=name,leader="lead",channel="PARTY",roster=roster}
  end,send=function(m,c) queue[#queue+1]={m,c,name};return true end})
 end
 local h,g=session("lead"),session("mate")
 local function frames(n)
  for _=1,n do
   now=now+.10
   lead:Update(.10);guest:Update(.10)
   while #queue>0 do local p=table.remove(queue,1);h:Receive(unpack(p));g:Receive(unpack(p)) end
  end
 end
 local prior=w.Get
 local ok,err=pcall(function()
  keyboard,mouse={},{}
  w.Get=function() return h end
  SLASH_ENCOUNTERLAB1="/el"
  lead:Show();lead:ShowEncounters("worldcore");lead:ShowWorldcoreLab("eccutus")
  clickText(lead,"65%");clickText(lead,"Full pull");frames(2)
  assert(lead.labRun and lead.labRun.slow)
  SlashCmdList.ENCOUNTERLAB("coop");clickText(lead,"Host")
  assert(not lead.labPlan and not lead.labRun and not lead.reachFX and not lead.labHud:IsShown())
  w.Get=function() return g end
  guest:ShowWorldcoreCoop();clickText(guest,"Join")
  frames(30)
  assert(h.peer=="mate" and g.phase=="lobby","could not host/join")
  for i,id in ipairs(w.order) do
   lead:ShowWorldcoreCoop()
   clickText(lead,w.names[i]);frames(24)
   local a,b=lead.wcDuoRun,guest.wcDuoRun
   assert(a.id==id and b.id==id and a.epoch==b.epoch,id.." start did not sync")
   local sa,sb=a.model.state,b.model.state
   assert(sa.time>.4 and sb.time>.4 and sa.coopActor and sb.coopActor,id.." did not advance")
   assert(math.abs(sa.time-sb.time)<.7,id.." drifted")
   if id=="azhemoth" then
    guest:PauseForFocus("Simulated ALT or chat focus");frames(12)
    local t=sa.time;frames(6);assert(sa.time==t,"focus pause did not freeze host")
    guest:TogglePause();frames(12)
    assert(sa.time>t and sb.status=="running","focus pause could not resume after one click")
    for _,s in ipairs({sa,sb}) do
     s.burnStart=s.time;s.crust={{x=sb.player.x,y=sb.player.y,radius=2}}
    end
    frames(3)
    assert(sb.burnActive and not sa.burnActive and EL.Azhemoth.Shoot(b.model))
    frames(17)
    assert(h.remote.mechanic==3 and g.remote.mechanic==3 and b.healthPacket.mechanic==3 and a.applied>0,
     "a personal gold buff split the group's phase")
   end
   if id=="kethrezar" then assert(sa.player.group~=sb.player.group,"expected opposite Domain teams") end
   if id=="oracle" then
    for _,s in ipairs({sa,sb}) do
     s.events={{key="phantom",at=s.time+.1,n=1}};s.index=1
    end
    frames(4)
    local left,right=assert(sa.devourLink),assert(sb.devourLink)
    assert(left.linkSlot==1 and right.linkSlot==2 and left.wave==right.wave)
    sb.player.x,sb.player.y=right.x,right.y
    assert(b.model:Kick() and not sb.devourLink)
    frames(13)
    assert(sa.adds[right.slot].hp==0 and sa.devourLink==left and #sa.bursts==1,"partner kick was not shared")
    sa.player.x,sa.player.y=left.x,left.y
    assert(a.model:Kick())
    frames(13)
    assert(sb.adds[left.slot].hp==0 and #sb.bursts==2,"host kick not received or counted twice")
   elseif id=="vixilath" then
    for _,s in ipairs({sa,sb}) do s.events={{key="wing",index=2,at=s.time+.05}} end
    frames(3)
    local other=sb.adds[1]
    sb.player.x,sb.player.y=other.x,other.y
    assert(b.model:Damage() and sb.shotTarget==other)
    frames(14)
    assert(sa.team.received[2][102]==1300 and math.abs(sa.adds[1].hp-other.hp)<2,"wing damage not shared")
   end
   if id=="eccutus" then
    local x=sb.player.x;sb.player.x=x+.14;frames(9)
    assert(math.abs(sa.coopActor.x-sb.player.x)<.09,"mate position was not shared")
    guest:UseSelectedAbility();frames(7)
    assert(b.damage>0 and a.applied>0,"mate boss damage did not reach host")
    guest:TogglePause();frames(12)
    local t=sa.time;frames(6);assert(sa.time==t,"mate pause did not freeze host")
    guest:TogglePause();frames(12);assert(sa.time>t,"mate resume did not resume host")
    sb.result="failed";frames(12)
    assert(a.out=="f" and b.out=="f","mate wipe did not end both attempts")
   end
  end
   local function swap(id)
    lead:ShowWorldcoreCoop()
    clickText(lead,w.names[w.index[id]])
    frames(31)
    local a,b=lead.wcDuoRun,guest.wcDuoRun
    assert(a.id==id and b.id==id and a.epoch==b.epoch)
    return a,b,a.model.state,b.model.state
   end
   guest:ShowWorldcoreCoop();frames(16)
   local a,b,sa,sb=swap("oracle")
   assert(guest.modal:IsShown() and guest.modalPage=="wcDuo" and a.blocked and b.blocked
      and sa.time==0 and sb.time==0,"boss change must preserve the guest's menu hold")
   clickText(guest,"Back to pull");frames(24)
   assert(sa.time>0 and sb.time>0)
   guest:ShowSettings();frames(16)
   a,b,sa,sb=swap("eccutus")
   assert(guest.modalPage=="settings" and guest.modal:IsShown() and a.blocked and b.blocked
      and sa.time==0 and sb.time==0,"closed the guest's controls during a boss change")
   guest:CloseModal();frames(24)
   assert(sa.time>0 and sb.time>0)
   guest:PauseForFocus("keyboard");frames(15)
   a,b,sa,sb=swap("kethrezar")
   assert(a.blocked and b.focusPause and sa.time==0 and sb.time==0,"focus pause lost on restart")
   guest:TogglePause();frames(25)
   assert(not a.blocked and not b.blocked and sb.time>0)
   sa.bossHP=30.09
   assert(a.model:Damage() and sa.phase==1 and math.abs(sa.bossHP-30.038)<.00001,"threshold crossed before splitting damage")
   w.ApplyDamage(sa,"kethrezar",.052)
   assert(sa.phase==2 and sa.bossHP==30)
   a,b,sa,sb=swap("vixilath")
   for _,s in ipairs({sa,sb}) do
    s.assignment=0;s.events={{key="soak",index=1,at=s.time+.1}}
   end
   sa.player.x,sb.player.x=-.19,.19
   frames(17)
   assert(sa.soak.own and not sb.soak.own and math.abs(sa.soak.x-sb.soak.x)<.01,"two different Collision carriers")
   sa.player.x=.03
   frames(16)
   assert(math.abs(sa.soak.x-sb.soak.x)<.01,"Collision must follow its carrier")
 end)
 w.Get=prior
 guest:Hide();lead:Hide()
 EncounterLabWindow=lead.frame
 assert(ok,err)
end)

test("Worldcore group: three independent clients across all eight fights and a shared pause and wipe",function()
 local w=EL.WorldcoreCoop
 local prior=w.Get
 local clients,sessions,packets={ui,EL.UI.New(),EL.UI.New()},{},{}
 local names={"lead","one","two"}
 local roster={lead=true,one=true,two=true}
 local function create(name)
  return w.New({now=GetTime,blocked=InCombatLockdown,context=function()
   return {name=name,leader="lead",channel="PARTY",roster=roster}
  end,send=function(msg,ch) packets[#packets+1]={msg,ch,name};return true end})
 end
 local function advance(n)
  for step=1,n do
   now=now+.10
   for _,client in ipairs(clients) do client:Update(.1) end
   local batch=packets;packets={}
   for _,packet in ipairs(batch) do
    for _,c in ipairs(sessions) do c:Receive(unpack(packet)) end
   end
  end
 end
 local ok,err=pcall(function()
  keyboard,mouse={},{}
  for i,client in ipairs(clients) do
   local c=create(names[i]);sessions[i]=c
   w.Get=function() return c end
   client:Show();client:ShowWorldcoreCoop()
   clickText(client,i==1 and "Host" or "Join")
  end
  advance(35)
  local host=sessions[1]
 assert(host.confirmed and #host.names==3 and clients[1].modalBody:GetText():find("3/30",1,true))
  for _,id in ipairs(w.order) do
   ui:ShowWorldcoreCoop()
   clickText(ui,w.names[w.index[id]])
   advance(34)
   local lead=ui.wcDuoRun
   for i,client in ipairs(clients) do
    local run=assert(client.wcDuoRun)
    local s=run.model.state
    assert(run.epoch==host.epoch and run.id==id and sessions[i].seed==host.seed,id.." seed mismatch")
    assert((s.seed or run.model.options and run.model.options.seed)==host.seed,id.." local simulation used a different seed")
    assert(s.time>.35 and math.abs(s.time-lead.model.state.time)<.45,id.." time mismatch")
    assert(s.coopActors[3] and s.coopActors[4] and s.coopActors[3].label~=s.coopActors[4].label,id.." missing teammate")
    assert(w.Actor(s,s.raid[1],1)==s.raid[1] and w.Actor(s,s.raid[2],2)==s.raid[2])
   end
   if id=="kethrezar" then
    assert(lead.model.state.coopActors[3].group==clients[2].wcDuoRun.model.state.player.group)
   elseif id=="oracle" or id=="xalatath" then
    local boss=id=="oracle" and EL.OracleFight or EL.XalatathFight
    boss.FollowPhase(lead.model.state,3)
    advance(18)
    for i=2,3 do assert(clients[i].wcDuoRun.model.state.phase==3,id.." phase lag") end
    if id=="xalatath" then
     for _,client in ipairs(clients) do client:UseSelectedAbility() end
     advance(24)
     local main=lead.model.state
     assert(math.abs(main.burstDamage-.15*(main.time-main.entered)-.16)<.005,"hammer damage scaling")
     boss.FollowPhase(main,4)
     advance(16)
     for i=2,3 do assert(clients[i].wcDuoRun.model.state.phase==4) end
    end
   elseif id=="eccutus" then
    clients[2]:UseSelectedAbility();clients[3]:UseSelectedAbility();advance(14)
    assert(lead.appliedBy[2]>0 and lead.appliedBy[3]>0)
    assert(math.abs(lead.applied-.087*2/3)<.001,"three-player damage scaling")
    local total=lead.applied
    advance(12);assert(lead.applied==total,"guest damage counted twice")
    clients[3]:TogglePause();advance(12)
    local t=lead.model.state.time
    local other=clients[2].wcDuoRun.model.state
    local before=other.time
    advance(8)
    assert(lead.model.state.time==t and other.time==before,"third client pause not propagated")
    clients[3]:TogglePause();advance(14)
    assert(lead.model.state.time>t and other.time>before,"group stuck after resume")
    clients[3].wcDuoRun.model.state.result="failed";advance(13)
    for _,client in ipairs(clients) do assert(client.wcDuoRun.out=="f","group wipe not propagated") end
   end
  end
 end)
 w.Get=prior
 for _,client in ipairs(clients) do client:Hide() end
 EncounterLabWindow=ui.frame
 assert(ok,err)
end)

test("Worldcore raid: 30 sessions, all eight boards, pooled markers, pause and cleanup",function()
 local w=EL.WorldcoreCoop
 local original=w.Get
 local participants,names,roster,packets={},{},{},{}
 for i=1,30 do
  local name="trainer"..i.."-realm"
  names[i]=name;roster[name]=true
 end
 local function session(name)
  local group={channel="RAID",name=name,leader=names[1],roster=roster}
  return w.New({now=GetTime,blocked=InCombatLockdown,context=function() return group end,
   send=function(msg,channel) packets[#packets+1]={msg,channel,name};return true end})
 end
 for i,name in ipairs(names) do participants[i]=session(name) end
 local host=participants[1]
 local lastClient=EL.UI.New()
 local oldX,oldY,oldShift=cursorX,cursorY,IsShiftKeyDown
 nativeBindings.TOGGLEPINGLISTENER={"G","BUTTON4"}
 nativeBindings.PINGATTACK={"V"}
 nativeBindings.PINGONMYWAY={"MOUSEWHEELUP"}
 local function advance(n)
  for _=1,n do
   now=now+.10
   ui:Update(.1)
   for i=2,29 do
    local guest=participants[i]
    if guest.phase=="running" and not guest.localState then
     local p=ui.wcDuoRun.model.state.player
     guest.localState={x=p.x+.09*math.cos(i),y=p.y+.09*math.sin(i),z=0,yaw=2,area=guest.boss=="kethrezar" and 1 or 0,
      moving=true,hp=100,mechanic=1,damage=0,raid=99,paused=false}
    end
    guest:Tick()
   end
   lastClient:Update(.1)
   local batch=packets;packets={}
   for _,packet in ipairs(batch) do for _,c in ipairs(participants) do c:Receive(unpack(packet)) end end
  end
 end
 local function scene(id)
  if id=="azhemoth" then return ui.renderer.azhemothRenderer
  elseif id=="archaedas" then return ui.arBoard.scene
  elseif id=="kethrezar" then return ui.kethBoard.scene
  else return ui.wcSoloBoard.scene end
 end
 local ok,err=pcall(function()
  keyboard,mouse={},{}
  w.Get=function() return host end
  ui:Show();ui:ShowWorldcoreCoop()
  clickText(ui,"Host")
  for i=2,29 do assert(participants[i]:Join()) end
  w.Get=function() return participants[30] end
  lastClient:Show();lastClient:ShowWorldcoreCoop();clickText(lastClient,"Join")
  advance(35)
  assert(host.confirmed and #host.names==30 and ui.modalBody:GetText():find("30/30",1,true))
  assert(participants[30].slot==30 and lastClient.modalBody:GetText():find("P30",1,true))
  assert(ui.modal:GetHeight()<=570 and ui.wcRosterLabels[30]:GetText():find("P30  trainer30",1,true))
  local first
  for _,id in ipairs(w.order) do
   ui:ShowWorldcoreCoop();clickText(ui,w.names[w.index[id]])
   advance(36)
   local run=assert(ui.wcDuoRun)
   local s=run.model.state
   assert(s.coopLast==31 and s.time>.4 and not run.blocked,id.." did not advance")
   local peer=assert(lastClient.wcDuoRun)
   local remote=peer.model.state
   assert(peer.id==id and peer.epoch==run.epoch and math.abs(remote.time-s.time)<.45,id.." P30 time")
   assert(remote.coopActors[3].label=="P1" and remote.coopActors[31].label=="P29",id.." P30 view")
   assert(w.Actor(s,s.raid[1],1)==s.raid[1] and w.Actor(s,s.raid[2],2)==s.raid[2])
   for i=2,30 do
    assert(participants[i].epoch==host.epoch and participants[i].boss==id,id.." epoch")
    assert(s.coopActors[i+1] and s.coopActors[i+1].label=="P"..i,id.." missing P"..i)
   end
   local board=scene(id)
   local pool=assert(board.coopMarkers,id.." has no marker pool")
   local last=assert(pool[31],id.." missing P30 marker")
   assert(last:IsShown() and last.text:GetText():find("P30",1,true),id.." P30 visibility")
   local count=0
   for _,f in pairs(pool) do if f:IsShown() then count=count+1 end end
   assert(count==31-#s.raid,id.." incorrect overflow count "..count)
   assert(ui.wcDuoHud.hold:IsShown() and not lastClient.wcDuoHud.hold:IsShown())
   assert(ui.wcDuoHud.hold:GetText()=="Pause raid" and not next(host.pings),id.." stale pause/ping")
   local function tap(client,key)
    local f=client.input.frame
    keyboard[key]=true;fire(f,"OnKeyDown",key)
    keyboard[key]=nil;fire(f,"OnKeyUp",key)
   end
   local function aim(client)
    local r=assert(client.pingScene)
    local x,y=r:Project(1.25,-2.5,0)
    assert(x and y and x>0 and y>0 and x<r.width and y<r.height,id.." outside camera")
    cursorX,cursorY=(x+r.frame:GetLeft())*r.scale,(y+r.frame:GetBottom())*r.scale
   end
   if id=="azhemoth" then tap(ui,"P") else fire(ui.wcDuoHud.hold,"OnClick") end
   advance(13)
   local ht,gt=s.time,remote.time
   assert(run.blocked and peer.blocked and ui.wcDuoHud.hold:GetText()=="Resume raid",id.." host pause")
   for i=2,30 do assert(participants[i].remote.leadPaused and participants[i].remote.paused,id.." missing leader pause") end
   tap(lastClient,"P")
   assert(not peer.pause,"guest cannot latch or clear the leader's pause")
   lastClient.camera.yaw=lastClient.camera.yaw+.4
   advance(2)
   aim(ui)
   tap(ui,"G")
   advance(14)
   for i=1,30 do
    local ping=assert(participants[i].pings[1],id.." missing host ping")
    assert(ping.kind==1 and ping.x==1.25 and ping.y==-2.5,id.." wrong floor coordinates")
   end
   local mark=assert(lastClient.pingScene.pingMarkers[1])
   assert(mark:IsShown() and mark.banner.text:GetText()=="P1  Here",id.." missing P1 marker")
   local px,py=lastClient.pingScene:Project(1.25,-2.5,.05)
   assert(math.abs(mark.points.CENTER[3]-px)<.01 and math.abs(mark.points.CENTER[4]-py)<.01,id.." marker not projected locally")
   aim(lastClient)
   fire(lastClient.input.frame,"OnMouseDown","Button4")
   fire(lastClient.input.frame,"OnMouseUp","Button4")
   advance(14)
   for i=1,30 do assert(participants[i].pings[30].kind==1,id.." missing guest ping") end
   if id=="eccutus" then
    local f=lastClient.input.frame
    aim(lastClient)
    keyboard.G=true;fire(f,"OnKeyDown","G");advance(3)
    assert(lastClient.input.pingWheel:IsShown())
    cursorX=cursorX+64
    keyboard.G=nil;fire(f,"OnKeyUp","G");advance(14)
    assert(not lastClient.input.pingWheel:IsShown() and host.pings[30].kind==3,"drag warning")
    aim(lastClient)
    local distance=lastClient.camera.distance
    fire(f,"OnMouseWheel",1);advance(14)
    assert(lastClient.camera.distance==distance and host.pings[30].kind==4,"wheel shortcut changed camera")
    nativeBindings.PINGASSIST={"SHIFT-BUTTON3"}
    fire(f,"OnEvent","UPDATE_BINDINGS")
    IsShiftKeyDown=function() return true end
    fire(f,"OnMouseDown","MiddleButton");fire(f,"OnMouseUp","MiddleButton")
    IsShiftKeyDown=nil;advance(14)
    assert(host.pings[30].kind==5,"modifier mouse binding")
    tap(lastClient,"V");advance(14)
    assert(host.pings[30].kind==2,"attack binding")
    fire(lastClient.wcDuoHud.ping,"OnClick")
    fire(f,"OnMouseDown","LeftButton")
    assert(not lastClient.input.buttons.LeftButton and not lastClient.input.pingArmed)
    advance(14)
    assert(host.pings[30].kind==1,"HUD fallback")
    advance(53)
    for _,marker in ipairs(ui.pingScene.pingMarkers) do assert(not marker:IsShown(),"ping did not expire while paused") end
   end
   assert(ht==s.time and gt==remote.time and peer.blocked and run.blocked,id.." pause drifted")
   if id=="azhemoth" then fire(ui.wcDuoHud.hold,"OnClick") else tap(ui,"P") end
   advance(15)
   assert(not run.blocked and not peer.blocked and s.time>ht and remote.time>gt,id.." leader resume")
   for i=2,30 do assert(not participants[i].remote.paused,id.." missing resume") end
   if id=="azhemoth" then first=last end
   if id=="eccutus" then
    lastClient:TogglePause();advance(15)
    assert(run.blocked and run.waiting==30,"P30 pause")
    lastClient:TogglePause();advance(16)
    assert(not run.blocked,"P30 resume")
   end
   advance(2)
   assert(pool[31]==last,id.." allocated a new marker")
   w.DrawRaid(board,nil,1,0)
   assert(not last:IsShown(),id.." left a stale marker")
  end
  ui:ShowWorldcoreCoop();clickText(ui,w.names[1]);advance(35)
  assert(first==scene("azhemoth").coopMarkers[31] and first:IsShown(),"repeat did not reuse markers")
  ui:ShowWorldcoreCoop();clickText(ui,"Leave co-op")
  assert(not ui.wcDuoRun and not ui.wcRosterLabels[30]:IsShown())
  ui:CloseModal();ui:SelectEncounter("sszorak");ui:Start(true)
  assert(ui.sim.state.scenario=="sszorak","repeat after co-op resurrected the previous boss")
 end)
 w.Get=original
 cursorX,cursorY,IsShiftKeyDown=oldX,oldY,oldShift
 nativeBindings.TOGGLEPINGLISTENER,nativeBindings.PINGATTACK,nativeBindings.PINGONMYWAY,nativeBindings.PINGASSIST=nil,nil,nil,nil
 lastClient:Hide();ui:Hide()
 EncounterLabWindow=ui.frame
 assert(ok,err)
end)

local function restartArena(id)
 ui:Hide();ui:Show();ui:SelectEncounter(id);ui:Start()
 now=now+.10;ui:Update(.10)
end
test("Solo pause releases drag and discards buffered jumps across all Worldcore fights",function()
 for _,id in ipairs(EL.WorldcoreCoop.order) do
  restartArena(id)
  local f=ui.input.frame
  local function tap(k) fire(f,"OnKeyDown",k);fire(f,"OnKeyUp",k) end
  mouse.RightButton=true;fire(f,"OnMouseDown","RightButton")
  assert(ui.input.mouse.active,id)
  tap("P");mouse.RightButton=nil
  assert(not ui.input.mouse.active,id.." retained mouse")
  if id~="azhemoth" then
   mouse.RightButton=true;fire(f,"OnMouseDown","RightButton");mouse.RightButton=nil
   assert(not ui.input.mouse.active,id.." started another drag while paused")
  end
  tap("SPACE");tap("P");now=now+.1;ui:Update(.1)
  assert(ui:WorldcoreModel(id).state.player.z==0,id.." buffered a jump")
 end
end)
test("Repeat preserves only checkpoints belonging to the selected fight",function()
 restartArena("eccutus");ui:Start(false,"staff");ui:Start(true)
 assert(ui.wcSoloCheckpoint=="staff" and ui.wcSoloFight.state.phase==3)
 ui:SelectEncounter("oracle");ui:Start(true)
 assert(ui.wcSoloCheckpoint=="pull" and ui.wcSoloFight.state.chapter=="pull")
end)
test("Restart stores the abandoned run with its original settings",function()
 restartArena("rashok")
 ui.seedBox:SetText("111");ui.options.mode="reference";ui.options.loop=1;ui:Start()
 for i=1,7 do now=now+.1;ui:Update(.1) end
 ui.seedBox:SetText("222");ui.options.mode="practice";ui.options.loop=3;ui:Start()
 local h=EL.Store.GetHistory()[1]
 assert(h.interrupted and h.seed==111 and h.mode=="reference" and h.loop==1)
end)
test("A finished fight releases a drag even if the mouse-up event is lost",function()
 for _,id in ipairs(EL.WorldcoreCoop.order) do
  if id~="azhemoth" then
   restartArena(id)
   mouse.RightButton=true;fire(ui.input.frame,"OnMouseDown","RightButton")
   assert(ui.input.mouse.active)
   ui:WorldcoreModel(id).state.result="won"
   mouse.RightButton=nil;now=now+.10;ui:Update(.10)
   assert(not ui.input.mouse.active and not EncounterLabDB.mouseRecovery,id)
  end
 end
end)
test("Interrupted Sentinels history reports its own elapsed time",function()
 restartArena("sentinels");now=now+.5;ui:Update(.5);ui:SelectEncounter("rashok");ui:ShowHistory()
 local h=EL.Store.GetHistory()[1]
 local body=ui.modalBody:GetText()
 assert(h.interrupted and body:find(("Sentinels / %.2f s"):format(h.elapsed),1,true) and not body:find("Rashok: Sentinels",1,true))
 ui:CloseModal()
end)
test("Standalone fights clear replay controls left by the preceding encounter",function()
 restartArena("sszorak");assert(ui.checkpointButton:IsShown())
 ui:SelectEncounter("oracle");ui:Start();now=now+.1;ui:Update(.1)
 assert(not ui.checkpointButton:IsShown() and not ui.replayButton:IsShown())
 ui:ShowScores();assert(ui.modalTitle:GetText():find("Rashok",1,true));ui:CloseModal()
end)
test("Reopening Archaedas preserves an active puzzle or party and the correct controls",function()
 restartArena("archaedas");ui:SelectDrill(1);ui:Start();local puzzle=ui.arPuzzle
 SlashCmdList.ENCOUNTERLAB("archaedas")
 assert(ui.arMode==1 and ui.arPuzzle==puzzle and puzzle)
 ui:SelectDrill(2)
 local ticks=0
 ui.arGroup={Tick=function() ticks=ticks+1 end,Leave=function() end,View=function() return {role="client",phase="lobby",joined=2} end}
 ui:ShowEncounters();ui:Update(.1)
 assert(ticks==1,"the selector stopped party synchronization")
 SlashCmdList.ENCOUNTERLAB("archaedas");ui:Update(.1)
 assert(ui.arMode==2 and ui.arBoard.leave:IsShown() and not ui.arBoard.shot:IsShown())
 ui:Hide()
end)
test("Changing pages cancels a pending key assignment",function()
 restartArena("rashok");ui:ShowSettings();ui.input:BeginBinding("ability")
 local before=ui.input:Binding("ability")
 ui:ShowDiagnostics();ui.input:KeyDown("M")
 assert(not ui.input.bindAction and ui.input:Binding("ability")==before)
 ui:CloseModal()
end)
test("Combat end restores only pending mouse settings still owned by the addon",function()
 restartArena("rashok")
 local write=C_CVar.SetCVar
 mouse.RightButton=true;fire(ui.input.frame,"OnMouseDown","RightButton")
 assert(ui.input.mouse.active)
 C_CVar.SetCVar=function() return false end
 combat=true;fire(events,"OnEvent","PLAYER_REGEN_DISABLED")
 combat=false;mouse.RightButton=nil;C_CVar.SetCVar=write
 assert(EncounterLabDB.mouseRecovery and events.events.PLAYER_REGEN_ENABLED)
 cvars.mouseSpeed="0.85"
 fire(events,"OnEvent","PLAYER_REGEN_ENABLED")
 assert(not EncounterLabDB.mouseRecovery and not events.events.PLAYER_REGEN_ENABLED)
 assert(cvars.enableMouseSpeed=="0" and cvars.mouseSpeed=="0.85")
end)
test("Worldcore scenic layers, distinct stand-ins and effects survive pause, resize and reset",function()
 local A=EL.WorldcoreArt
 local example={
  azhemoth={descentFX={time=.5,x=0,y=0}},
  kethrezar={orbs={{x=.03,y=.12,portalX=.13,portalY=.40}},slam={ends=3}},
  eccutus={weapon={kind="staff",center={x=0,y=0},people={{x=.04,y=.10}},ends=3}},
  vixilath={beam={x=.05,ends=3}},
  gemellus={stars={{x=.10,y=0},{x=.20,y=.25}},starUntil=4,proliferate={ends=3}},
  oracle={beam={base=1.2,dir=1,active=.4,ends=3}},
  archaedas={phase=1,eclipse=.17,cosmos={ends=3}},
  xalatath={crescent={dir=.1,start=.1,ends=3}},
 }
 for _,id in ipairs(EL.WorldcoreCoop.order) do
  restartArena(id)
  local az=id=="azhemoth"
  local scene=az and ui.renderer.azhemothRenderer or id=="archaedas" and ui.arBoard.scene
      or id=="kethrezar" and ui.kethBoard.scene or ui.wcSoloBoard.scene
  local view=az and ui.renderer or scene
  local state=ui:WorldcoreModel(id).state
  local art=assert(scene.art,id)
  local native=scene.boss or scene.bosses[1]
  assert(native.light and native.shadow,id.." missing boss lighting")
  local player=az and scene or scene.player
  assert(player.shadow and player.shadow:IsShown(),id.." player contact")
  local seen={}
  for _,o in ipairs(scene.raid or scene.raiders) do
   local display=assert((o.a or o.actor).displayID,id.." missing outfit")
   assert(not seen[display],id.." duplicate outfit")
   seen[display]=true
  end
  local scale=az and 1 or id=="archaedas" and 28 or EL[id:sub(1,1):upper()..id:sub(2).."Fight"].scale
  local s=assert(example[id])
  s.time,s.boss,s.player=1,{x=0,y=0},{x=0,y=0}
  local function render() A.Update(scene,id,s,scale,view) end
  local n=#frames
  render()
  assert(art.used>0 and art.cast,id.." cue missing")
  local first=art.motes[1]
  local visible=first:IsShown()
  local pos=first.points.CENTER
  local x,y=pos and pos[3],pos and pos[4]
  local light=art.light
  render()
  assert(first:IsShown()==visible and (not visible or first.points.CENTER[3]==x and first.points.CENTER[4]==y),id.." effect drift")
  assert(not art.reproject and light==art.light and #frames==n,id.." recreated resources")
  local prior=view.calibration
  view.calibration={}
  render()
  assert(art.reproject,id.." stale viewport")
  view.calibration=prior
  s.result="won";render()
  assert(art.used==0 and not first:IsShown() and not art.cast,id.." residue")
  s.result=nil;s.time=0;render()
  assert(art.used==0,id.." rewind")
  if az then
   state.boss.x=4;state.boss.y=1
   local function draw()
    state.time=state.time+.1
    scene:Draw(view,state)
   end
   draw();draw()
   assert(scene.boss.anim==0,"stationary boss ran in place")
   state.boss.x=4.5;draw();assert(scene.boss.anim==5)
   scene:Hide()
   assert(not player.shadow:IsShown() and not native.shadow:IsShown() and not native.light:IsShown())
   for _,post in ipairs(art.posts) do assert(not post.tex:IsShown()) end
   draw();assert(art.reproject and player.shadow:IsShown())
  else
   local cam={distance=6,pitch=.38,yaw=.64}
   if id=="archaedas" then assert(scene:Draw(state,cam,1,true))
   else assert(scene:Draw(state,cam,true)) end
   assert(scene.clipInput and scene.player.animRate==0,id.." near view")
   EL.WorldcoreProjection.hideActor(native)
   assert(not native.shadow:IsShown() and not native.light:IsShown(),id.." hidden boss")
  end
 end
end)
test("Worldcore clipped surfaces restore full UVs after a split, cull and eclipse seam",function()
 local G=EL.WorldcoreProjection
 local o=G.surface(UIParent,"ArchaedasFloor.tga")
 local v={cx=0,cy=0,cz=0,fx=1,fy=1,fz=0,Project=function(_,x,y) return x*25,y*25 end}
 local uv
 function o.tex:SetTexCoord(...) uv={...} end
 local function draw() G.groundPatch(v,o,0,0,2,2,0) end
 draw()
 assert(#uv==8 and o.split[2]:IsShown(),"five-vertex clip")
 local scratch=v.clipOutput
 v.cx=1;draw();assert(#uv==8 and not o.split[1]:IsShown(),"three-vertex clip")
 v.cx=10;draw();assert(not o.tex:IsShown() and not o.split[2]:IsShown(),"fully behind")
 v.cx=-4;draw();assert(#uv==4 and uv[1]==0 and uv[2]==1 and uv[3]==0 and uv[4]==1)
 o.u=.32;draw();assert(uv[1]==.32)
 o.u=0;draw();assert(uv[1]==0 and v.clipOutput==scratch)
end)
print(string.format('INTEGRATION %d checks; %d failed. Mock/static proof only; no live WoW proof.',checks,failures))
os.exit(failures==0 and 0 or 1)
