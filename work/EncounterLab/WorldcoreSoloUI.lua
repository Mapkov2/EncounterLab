local _,EL=...
local UI=EL.UI
local specs={};EL.WorldcoreSoloSpecs=specs
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function selected(self) return specs[self.options.scenario] end
local function make(self,cfg)
 local f=CreateFrame("Frame",nil,self.viewport)
 f:SetFrameLevel(self.input.frame:GetFrameLevel()+5);f:EnableMouse(false);f:SetClipsChildren(true)
 local board=CreateFrame("Frame",nil,f);board:SetAllPoints(f);board:EnableMouse(false);board:SetClipsChildren(true)
 local fill=board:CreateTexture(nil,"BACKGROUND");fill:SetAllPoints(board);fill:SetColorTexture(.025,.013,.055,1)
 local hud=CreateFrame("Frame",nil,f);hud:SetAllPoints(f);hud:EnableMouse(false);hud:SetFrameLevel(f:GetFrameLevel()+32)
 local read=hud:CreateFontString(nil,"OVERLAY");EL.Theme.Font(read,14,true);read:SetPoint("TOP",hud,"TOP",0,-14)
 local g={frame=f,hud=hud,read=read,scene=cfg.scene.New(board)}
 g.card=EL.MakeWorldcoreFightCard(self,hud,{
  explain=function()
   self:Modal(g.card.title:GetText())
   self.modalBody:SetText(g.card.action:GetText().."\n\n"..g.card.situation:GetText().."\n\n"..g.card.next:GetText())
   self:ModalButton(tr("Back to fight","Zurück zum Kampf"),22,216,240,function() self:CloseModal() end)
  end,
  defend=function() if self.wcSoloFight and not self.wcSoloPaused then self.wcSoloFight:Defensive() end end,
  retry=function() self:Start(true) end})
 g.shoot=UI.CreateButton(hud,tr("Shoot / F","Schuss / F"),105,28,function() self:UseSelectedAbility() end)
 g.shoot:SetPoint("BOTTOMLEFT",hud,"BOTTOMLEFT",12,16)
 g.practice=UI.CreateButton(hud,tr("Practice","Übungen"),105,28,function() self:ShowWorldcoreSoloPractice() end)
 g.practice:SetPoint("BOTTOMRIGHT",hud,"BOTTOMRIGHT",-12,16)
 if cfg.cast then
  local cast=CreateFrame("Frame",nil,hud);cast:SetSize(414,27);cast:SetPoint("TOP",g.card.panel,"BOTTOM",0,-5)
  EL.Theme.Panel(cast,EL.Theme.colors.shell)
  local txt=cast:CreateFontString(nil,"OVERLAY");EL.Theme.Font(txt,13,true);txt:SetPoint("CENTER",cast,"CENTER",0,0)
  local fill=cast:CreateTexture(nil,"ARTWORK");fill:SetPoint("BOTTOMLEFT",cast,"BOTTOMLEFT",2,2)
  fill:SetHeight(3);fill:SetColorTexture(.70,.44,.97,1);g.cast,g.castText,g.castFill=cast,txt,fill
  cast:Hide()
 end
 g.actions={}
 for i,o in ipairs(cfg.actions or {}) do
  local id=o[1]
  g.actions[i]=UI.CreateButton(hud,o[2](),84,26,function() self:WorldcoreSoloAction(id) end)
 end
 return g
end
function UI:ShowWorldcoreSoloPractice()
 if self.labRun then return self:LabSetup() end
 local cfg=assert(selected(self))
 self:Modal(cfg.short..tr(": Practice",": Übungen"))
 self.modal:SetHeight(185+41*#cfg.checkpoints);self.modalBody:SetHeight(72)
 self.modalBody:SetText(cfg.help())
 for i,o in ipairs(cfg.checkpoints) do self:ModalButton(o[2](),22,136+(i-1)*41,586,function() self:Start(false,o[1]) end) end
end
local function clear(self)
 if self.wcSoloBoard and self.wcSoloBoard.cfg and self.wcSoloBoard.cfg.worldAim==self.aiming then self.aiming=nil end
 self.wcSoloFight,self.wcSoloPaused,self.wcSoloPreview=nil,nil,nil
 if self.wcSoloBoard then self.wcSoloBoard.scene:Hide();self.wcSoloBoard.frame:Hide() end
end
local select=UI.SelectEncounter
function UI:SelectEncounter(id)
 if id~=self.options.scenario then self.wcSoloCheckpoint,self.wcSoloSeed=nil,nil end
 clear(self);select(self,id)
 if selected(self) then self.camera.yaw,self.camera.pitch,self.camera.distance=math.pi/2,.50,39 end
end
local start=UI.Start
function UI:Start(repeatRun,checkpoint)
 if not selected(self) then return start(self,repeatRun,checkpoint) end
 if InCombatLockdown() then self:Hide();return end
 if self.selectingEncounter then self:ShowEncounters();return end
 self:CloseModal();self.seedBox:ClearFocus()
 if not repeatRun or not self.wcSoloSeed then
  if self.azSeedOverride then self.azSeedOverride=nil;self.wcSoloSeed=tonumber(self.seedBox:GetText()) or 1
  else self.wcSoloSeed=((self.wcSoloSeed or math.floor(GetTime()*1000)+time())%2147483646+1)*48271%2147483647 end
  self.seedBox:SetText(tostring(self.wcSoloSeed))
 end
 self.wcSoloCheckpoint=checkpoint or (repeatRun and self.wcSoloCheckpoint) or "pull"
 self.wcSoloFight=selected(self).fight.New(self.wcSoloSeed,self.wcSoloCheckpoint)
 self.wcSoloPaused=nil
 self.camera.yaw,self.camera.pitch,self.camera.distance=math.pi/2,.50,39
 self.camera.renderYaw,self.camera.targetX,self.camera.targetY=nil,nil,nil
 self.renderer:ResetMotion()
 if self.options.fullscreen then self:SetMenuVisible(false) end
 self.input:Clear();self.input:Acquire()
end
local controls=UI.UpdateControls
function UI:UpdateControls()
 controls(self)
 if not selected(self) or not self.encounterButton then return end
 local cfg=selected(self)
 self.encounterButton:SetText(cfg.short)
 self.encounterSubtitle:SetText(tr("Heroic / Ranged DPS","Heroisch / Range-DD"))
 self.drillLabel:SetText(tr("Choose a rehearsal","Wähle eine Übung"))
 for i=1,3 do
  local q=cfg.checkpoints[i]
  self.loopButtons[i]:SetShown(q~=nil)
  if q then
   self.loopButtons[i]:SetText(q[3]())
   self.loopButtons[i]:Selected(q[1]==(self.wcSoloCheckpoint or "pull"))
  end
 end
 self.drillOptionsButton:SetText(tr("Practice","Übungen"));self.drillOptionsButton:Show()
 self.highscoresButton:SetSize(105,26)
end
local drill=UI.SelectDrill
function UI:SelectDrill(i)
 local cfg=selected(self)
 if not cfg then return drill(self,i) end
 if cfg.checkpoints[i] then self:Start(false,cfg.checkpoints[i][1]) end
end
local help,practice=UI.ShowHelp,UI.ShowTrainingTools
function UI:ShowHelp() if selected(self) then self:ShowWorldcoreSoloPractice() else help(self) end end
function UI:ShowTrainingTools() if selected(self) then self:ShowWorldcoreSoloPractice() else practice(self) end end
local pause=UI.TogglePause
function UI:TogglePause() if selected(self) then self.input:Clear();self.wcSoloPaused=not self.wcSoloPaused else pause(self) end end
local escape=UI.HandleEscape
function UI:HandleEscape()
 if selected(self) and self.wcSoloFight and self.options.fullscreen and not self.selectingEncounter
     and not self.aiming and not (self.modal and self.modal:IsShown()) then self:SetMenuVisible(not self.menuVisible)
 else escape(self) end
end
local revive=UI.Revive
function UI:Revive() if selected(self) then self:Start(true) else revive(self) end end
local ability=UI.UseSelectedAbility
function UI:UseSelectedAbility()
 if selected(self) then
  if self.wcSoloFight and not self.wcSoloPaused and not (self.modal and self.modal:IsShown()) then self.wcSoloFight:Damage() end
 else ability(self) end
end
function UI:WorldcoreSoloCanKick()
 local cfg=selected(self);return cfg and cfg.kick
end
function UI:WorldcoreSoloAction(id,x,y)
 local cfg=selected(self)
 if cfg and cfg.action and self.wcSoloFight and not self.wcSoloFight.state.result and not self.wcSoloPaused
  and not (self.modal and self.modal:IsShown()) and not InCombatLockdown() then
  cfg.action(self,id,x,y)
 end
end
function UI:WorldcoreSoloGroundPoint(...)
 local cfg=selected(self)
 local g=self.wcSoloBoard
 if cfg and cfg.worldAim and self.aiming==cfg.worldAim and g and g.scene then return g.scene:GetGroundPoint(...) end
 return self.renderer:GetGroundPoint(...)
end
local use=UI.UseAbility
function UI:UseAbility(name,x,y)
 local cfg=selected(self)
 if cfg and cfg.worldAim and cfg.worldAim==name then
  return self:WorldcoreSoloAction(cfg.aimAction,x,y)
 end
 return use(self,name,x,y)
end
local onHide=UI.OnHide
function UI:OnHide() clear(self);onHide(self) end
local update=UI.Update
function UI:Update(elapsed)
 local g=self.wcSoloBoard
 local cfg=selected(self)
 if not cfg or self.selectingEncounter then
  if g then g.scene:Hide();g.frame:Hide() end
  return update(self,elapsed)
 end
 if InCombatLockdown() then self:Hide();return end
 if self.azGuide then self.azGuide.panel:Hide();self.azGuide.boss:Hide();self.azGuide.feedback:Hide() end
 if not g or g.cfg~=cfg then
  if g then g.scene:Hide();g.frame:Hide() end
  self.wcSoloBoards=self.wcSoloBoards or {}
  g=self.wcSoloBoards[cfg.id] or make(self,cfg);g.cfg=cfg
  self.wcSoloBoards[cfg.id],self.wcSoloBoard=g,g
 end
 local inMenu=self.options.fullscreen and self.menuVisible
 g.frame:ClearAllPoints()
 g.frame:SetPoint("TOPLEFT",self.viewport,"TOPLEFT",inMenu and 280 or 0,0)
 g.frame:SetPoint("BOTTOMRIGHT",self.viewport,"BOTTOMRIGHT",0,0);g.frame:Show()
 local fight=self.wcSoloFight
 if not fight and not self.wcSoloPreview then self.wcSoloPreview=cfg.fight.New(17) end
 local s=(fight or self.wcSoloPreview).state
 local modal=self.modal and self.modal:IsShown()
 if fight and not s.result and not modal and not inMenu and not self.wcSoloPaused then
  local c,interrupted=self.input:Sample()
  if interrupted then return end
  c.strafe=(c.strafe or 0)*(g.scene.lateralInputSign or 1)
  local oldYaw=s.player.yaw
  self:KeepWorldcoreCheckpoint(fight)
  local prior=s.lastMistake
  fight.learningStops=true;fight:Advance(elapsed,c)
  if c.shoot and prior==s.lastMistake then fight:Damage() end
  if not self.input.buttons.LeftButton and not self.input.buttons.RightButton then
   self.camera.yaw=(self.camera.yaw+s.player.yaw-oldYaw)%(2*math.pi)
  end
 elseif self.input.mouse.active then self.input:Clear() end
 if fight and not modal and not inMenu then
  local miss=s.lastMistake
  if s.result=="failed" then self:ExplainWorldcoreFailure(fight,s,s.reason,cfg.why(s.failKey),true,9)
  elseif miss and not s.result then
   self:ExplainWorldcoreFailure(fight,miss,miss.name,cfg.why(miss.detail or miss.key),false,cfg.lookback and cfg.lookback(miss) or 8)
  end
  modal=self.modal and self.modal:IsShown()
 end
 s.playerAimPreview=cfg.worldAim and self.aiming==cfg.worldAim
 if s.playerAimPreview then
  local x,y=self:WorldcoreSoloGroundPoint(GetCursorPosition())
  if x then s.previewDomeAim={x=x/cfg.fight.scale,y=y/cfg.fight.scale} else s.previewDomeAim=nil end
 else s.previewDomeAim=nil end
 g.scene:Draw(s,self.camera,modal or inMenu or self.wcSoloPaused or s.coopFrozen or s.result or not fight)
 local card=g.card
 card.panel:SetShown(not modal);card.boss:SetShown(not modal)
 card.button:SetShown(fight~=nil and not s.result)
 card.personal:SetShown(fight~=nil and not s.result)
 card.retry:SetShown(s.result~=nil)
 local hp=cfg.healthValue and cfg.healthValue(s) or s.bossHP
 card.fill:SetWidth(math.max(1,326*hp/100));card.fill:SetShown(hp>0)
 card.fill:SetColorTexture(unpack(cfg.healthColor))
 card.hp:SetText(("%s  %.1f%%"):format(cfg.healthName and cfg.healthName(s) or cfg.short,hp))
 g.read:SetText(("%s %.0f%%  |  RAID %.0f%%"):format(tr("YOUR HP","DEINE HP"),s.health,s.raidHP))
 local n,a,d,nx,b=cfg.coach(s,self.input.boundKeys)
 card.title:SetText(fight and n or cfg.title)
 card.action:SetText(fight and a or tr("Choose a pull or a phase drill.","Wähle einen Pull oder eine Phase."))
 card.situation:SetText(fight and d or tr("Heroic from a ranged DPS perspective.","Heroisch aus Range-DD-Sicht."))
 card.next:SetText(fight and nx or "")
 local parts={cfg.phase(s)}
 if b then parts[#parts+1]=b end
 if cfg.badge then local v=cfg.badge(s);if v then parts[#parts+1]=v end end
 if self.wcSoloPaused then parts[#parts+1]=tr("Paused","Pausiert") end
 card.timer:SetText(table.concat(parts," / "));card.timer:SetTextColor(.79,.74,1)
 local cd=math.max(0,s.defensiveReady-s.time)
 card.personal:SetText(cd>0 and ("Personal / %ds"):format(math.ceil(cd)) or "Personal")
 card.feedback:Hide()
 local y=self.options.fullscreen and 82 or 0
 g.shoot:ClearAllPoints();g.shoot:SetPoint("BOTTOMLEFT",g.hud,"BOTTOMLEFT",12,y+10)
 g.practice:ClearAllPoints();g.practice:SetPoint("BOTTOMRIGHT",g.hud,"BOTTOMRIGHT",-12,y+10)
 g.shoot:SetShown(fight~=nil and not modal and not s.result);g.practice:SetShown(not modal)
 if g.melee~=s.melee then
  g.melee=s.melee
  g.shoot:SetText(s.melee and tr("Strike","Angriff") or tr("Shoot / F","Schuss / F"))
 end
 if g.cast then
  local spell,remaining,span=cfg.cast(self,s)
  g.cast:SetShown(not not (fight and not modal and not s.result and spell))
  if spell then
   g.castText:SetText(("%s  /  %.1fs"):format(spell,remaining))
   g.castFill:SetWidth(math.max(1,410*(1-math.min(1,remaining/span))))
  end
 end
 local stride=math.min(88,math.max(52,(g.frame:GetWidth()-18)/math.max(1,#g.actions)))
 for i,b in ipairs(g.actions) do
  b:SetSize(stride-4,26)
  b:ClearAllPoints();b:SetPoint("BOTTOM",g.hud,"BOTTOM",(i-(#g.actions+1)/2)*stride,y+43)
  b:SetShown(fight~=nil and not modal and not s.result)
 end
 if s.result=="won" and not s.victoryPlayed then
  s.victoryPlayed=true
  if EL.PlayEncounterVictory then EL.PlayEncounterVictory() end
 end
end
