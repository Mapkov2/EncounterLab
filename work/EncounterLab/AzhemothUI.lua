local _,EL=...
local UI,L=EL.UI,EL.L
local Guide=EL.AzhemothGuide
local fanfares={
    "Interface\\AddOns\\BigWigs_FF\\sound\\ff1.ogg",
    "Interface\\AddOns\\DBM-Core\\sounds\\Victory\\SmoothMcGroove_Fanfare.ogg",
    "Interface\\AddOns\\BigWigs\\Media\\Sounds\\VictoryClassic.ogg",
    "Interface\\AddOns\\BigWigs\\Media\\Sounds\\Victory.ogg",
}
local function playVictory()
    if PlaySoundFile then
        for _,path in ipairs(fanfares) do
            if PlaySoundFile(path,"SFX") then return end
        end
    end
    local kit=SOUNDKIT and SOUNDKIT.UI_RAID_BOSS_DEFEATED
    if PlaySound and kit then PlaySound(kit,"SFX") end
end
EL.PlayEncounterVictory=playVictory
-- Native creature sounds repurposed as training alerts, not raid dialogue.
local trainingCueFiles={azhemothDescent=8509907,archaedasTotality=5194857}
function EL.WorldcoreTrainingCue(ui,s,key,token)
    if token==nil or s.lastTrainingSound==token then return end
    -- Consume even with sound disabled so enabling never replays an old cue.
    s.lastTrainingSound=token
    if ui.options.worldcoreTrainingSounds and type(PlaySoundFile)=="function" then
        local file=trainingCueFiles[key]
        if file then PlaySoundFile(file,"SFX") end
    end
end
local function german() return GetLocale and GetLocale()=="deDE" end
local function selected(self) return self.options.scenario=="azhemoth" end
-- Full simulation snapshots, not render poses. Preserve shared references (e.g.
-- the active soak or orb and its entry in the hazard list) and the RNG/clock.
local function cloneRun(value,seen)
    if type(value)~="table" then return value end
    seen=seen or {}
    if seen[value] then return seen[value] end
    local copy={};seen[value]=copy
    for k,v in pairs(value) do copy[cloneRun(k,seen)]=cloneRun(v,seen) end
    return setmetatable(copy,getmetatable(value))
end
function UI:WorldcorePoint(sim)
    return {at=sim.state.time,model=cloneRun(sim),yaw=self.camera.yaw}
end
function UI:KeepWorldcoreCheckpoint(sim)
    if EL.WorldcoreCoop and EL.WorldcoreCoop.controls[sim.state] then return end
    local history=self.worldcoreHistory
    if not history or history.owner~=sim then
        history={owner=sim};self.worldcoreHistory=history
    end
    local t=sim.state.time
    local latest=history[#history]
    if latest and t-latest.at<.5 then return end
    history[#history+1]=self:WorldcorePoint(sim)
    while #history>1 and t-history[1].at>36 do table.remove(history,1) end
end
function UI:RestoreWorldcorePoint(sim,point)
    local history=self.worldcoreHistory
    if not history or history.owner~=sim or InCombatLockdown() then return end
    self:CloseModal()
    local fresh=cloneRun(point.model)
    for k in pairs(sim) do if fresh[k]==nil then sim[k]=nil end end
    for k,v in pairs(fresh) do sim[k]=v end
    sim.rewound=true;sim.state.assisted=true
    if self.sim==sim and self.rehearsal then self.rehearsal=EL.Rehearsal.New(sim) end
    history.seen=sim.state.failure or sim.state.coachError or sim.state.lastMistake
    history.lastName,history.lastTime=nil,nil
    while #history>0 and history[#history].at>=point.at do history[#history]=nil end
    history[#history+1]=point
    self.recorded=false
    self.arDismiss=nil
    self.camera.yaw=point.yaw or sim.state.player.yaw
    self.renderer:ResetMotion()
    self.input:Clear()
    self.input:Acquire()
    if sim.state.lab then self:LabRewound(sim) end
end
function UI:ExplainWorldcoreFailure(sim,token,name,detail,wipe,lookback)
    local history=self.worldcoreHistory
    if not history or history.owner~=sim or history.seen==token or (self.modal and self.modal:IsShown()) then return end
    history.seen=token
    local t=token.time or sim.state.time
    if not wipe and history.lastName==name and t-history.lastTime<2.6 then
        history.lastTime=t
        return
    end
    history.lastName,history.lastTime=name,t
    local retry
    for i,point in ipairs(history) do
        if point.at<t-.001 and (not retry or point.at<=t-lookback) then retry=i end
    end
    local point=retry and history[retry]
    if sim.state.lab and self:RecordLabMistake(sim,t,name,detail,wipe,point) then return end
    self:Modal(german() and "Lernstopp: "..name or "Learning stop: "..name)
    self.modalPage="worldcoreReview"
    self.modal:SetHeight(300);self.modalBody:SetHeight(130)
    local prefix=wipe and (german() and "Der Pull ist hier gescheitert." or "The pull ended here.")
        or (german() and "Der Pull ist pausiert." or "The pull is paused.")
    local where=point and (german() and "Zurück zu %s, der Rest des Pulls läuft normal weiter."
        or "Rewind to %s, then play the rest of the pull."):format(EL.FormatTime(point.at)) or nil
    self.modalBody:SetText(prefix.."\n\n"..detail..(where and "\n\n"..where or ""))
    if point then
        self:ModalButton(german() and "Ab hier wiederholen" or "Retry from here",22,212,286,function()
            if self.worldcoreHistory~=history then return end
            self:RestoreWorldcorePoint(sim,point)
        end)
    end
    if not wipe then
        self:ModalButton(german() and "Weiterspielen" or "Continue pull",320,212,286,function() self:CloseModal() end)
    end
end
local onHide=UI.OnHide
function UI:OnHide()
    self.worldcoreHistory=nil
    onHide(self)
end
local controls=UI.UpdateControls
function UI:UpdateControls()
    controls(self)
    if not selected(self) or not self.encounterButton then return end
    self.encounterButton:SetText(L["Azhemoth - Worldcore"])
    self.encounterSubtitle:SetText(self.options.azhemothDrill=="sling" and L["Crystalline Sling drill"] or (german() and "Heroisch / Range-DD" or "Heroic / Ranged DPS"))
    self.drillLabel:SetText(L["Choose a rehearsal"])
    self.loopButtons[1]:SetText(L["Sling"])
    self.loopButtons[2]:SetText(L["Full pull"])
    self.loopButtons[1]:Selected(self.options.azhemothDrill=="sling")
    self.loopButtons[2]:Selected(self.options.azhemothDrill~="sling")
    self.loopButtons[3]:Hide()
    if self.drillOptionsButton then self.drillOptionsButton:Show();self.highscoresButton:SetSize(105,26) end
end
local drill=UI.SelectDrill
function UI:SelectDrill(index)
    if not selected(self) then return drill(self,index) end
    self.options.azhemothDrill=index==1 and "sling" or "flow"
    self:SaveOptions()
end
local help,training=UI.ShowHelp,UI.ShowTrainingTools
function UI:ShowAzhemothHelp()
    if self.labRun then return self:LabSetup() end
    self:Modal(L["Azhemoth - Worldcore"])
    self.modalBody:SetText(german()
        and "Kompletter Pull aus Range-DD-Sicht: Wurf, Spikes und Rückruf, dann Adds, Fixate, Kugeln, Schutz und Burn. Zwei Flugphasen, danach die Sechs-Kristall-Phase. Die Ansagen folgen deiner Markierung. Neue Pulls würfeln; derselbe Seed wiederholt die Zuteilungen. Die beiden NPC-Tanks übernehmen den Boss. Drück die Fähigkeitstaste für einen Schuss.\n\nBeim Sling: Zielring auf freie Wand, nie auf einen alten Kristall. Bei Spikes: getrennt am Rand ablegen, nie alte Pfützen vergrößern. Der Sling-Button übt nur den Wurf.\n\nDas Training basiert auf einem Heroic-PTR-Video und Cast-Log; die Raid-KI und das Ende sind nachgestellt."
        or "Full pull from Ranged DPS POV: Sling, Spikes and Rebound, then adds, fixate, orbs, shelter and burn. Two air phases followed by the six-crystal section. The callouts follow your assignments. New pulls roll assignments; the same seed repeats them. Both tanks are NPCs. Tap the ability key to fire a shot.\n\nSling: aim at empty wall, not at an old crystal. Spikes: drop apart on clean ground, never on a puddle. The Sling button drills the shot by itself.\n\nHeroic PTR video and cast log reconstruction; raid AI and the ending are scripted.")
    self:ModalButton(L["Start training"],22,420,286,function() self:Start() end)
end
function UI:ShowHelp() if selected(self) then self:ShowAzhemothHelp() else help(self) end end
function UI:ShowTrainingTools() if selected(self) then self:ShowAzhemothHelp() else training(self) end end
function UI:ShowAzhemothMechanic()
    if not selected(self) or self.selectingEncounter then return end
    local s=self.sim and self.sim.state
    local title,step,detail,badge=Guide.Text((Guide.Resolve(s)))
    local feedback=Guide.Feedback(s)
    local critical=Guide.Critical(s)
    if s and s.player.dead then
        self:Modal(german() and "Warum der Versuch fehlgeschlagen ist" or "Why the attempt failed")
        self.modalBody:SetText((feedback or s.lastHit or ""):gsub("%[[ \t]*%]",""))
    else
        self:Modal(critical or title)
        local body=(critical and title.."\n" or "")..badge.."\n"..step.."\n\n"..detail..(feedback and "\n\n"..feedback or "")
        self.modalBody:SetText((body:gsub("%[[ \t]*%]","")))
    end
    self:ModalButton(german() and "Zur Übung zurück" or "Back to rehearsal",22,216,240,function() self:CloseModal() end)
end
-- Both Worldcore bosses use these exact anchors, sizes and controls.
local function makeGuide(self,parent,handlers)
    parent=parent or self.viewport
    local level=handlers and parent:GetFrameLevel()+2 or self.input.frame:GetFrameLevel()+3
    local panel=CreateFrame("Frame",nil,parent)
    panel:SetSize(414,184);panel:SetPoint("TOP",parent,"TOP",0,-72)
    panel:SetFrameLevel(level)
    EL.Theme.Panel(panel,EL.Theme.colors.shell)
    local function label(size,y,height)
        local f=panel:CreateFontString(nil,"OVERLAY")
        EL.Theme.Font(f,size,false);f:SetPoint("TOPLEFT",panel,"TOPLEFT",12,-y)
        f:SetWidth(390);f:SetHeight(height);f:SetJustifyH("LEFT");f:SetJustifyV("TOP")
        return f
    end
    local timer=label(12,9,16)
    local title=label(15,27,17)
    local action=label(14,48,35)
    local situation=label(12,85,40)
    local next=label(12,129,16)
    next:SetTextColor(.65,.82,1)
    local button=UI.CreateButton(panel,german() and "Mechanik erklären" or "Explain mechanic",158,23,handlers and handlers.explain or function() self:ShowAzhemothMechanic() end)
    button:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-12,9)
    local retry=UI.CreateButton(panel,german() and "Mechanik wiederholen" or "Retry mechanic",161,23,handlers and handlers.retry or function() self:RetryCheckpoint() end)
    retry:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",12,9);retry:Hide()
    local personal=UI.CreateButton(panel,"Personal",161,23,handlers and handlers.defend or function()
        if self.sim then EL.Azhemoth.Defend(self.sim) end
    end)
    personal:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",12,9);personal:Hide()
    local feedback=parent:CreateFontString(nil,"OVERLAY")
    EL.Theme.Font(feedback,15,true)
    feedback:SetPoint("BOTTOM",parent,"BOTTOM",0,56)
    feedback:SetWidth(470)
    feedback:SetJustifyH("CENTER")
    local boss=CreateFrame("Frame",nil,parent)
    boss:SetSize(330,25);boss:SetPoint("TOP",parent,"TOP",0,-37)
    boss:SetFrameLevel(panel:GetFrameLevel())
    EL.Theme.Panel(boss,EL.Theme.colors.shell)
    local fill=boss:CreateTexture(nil,"ARTWORK")
    fill:SetPoint("TOPLEFT",boss,"TOPLEFT",2,-2);fill:SetHeight(21)
    local hp=boss:CreateFontString(nil,"OVERLAY")
    EL.Theme.Font(hp,15,true);hp:SetPoint("CENTER",boss,"CENTER",0,0)
    panel:Hide();feedback:Hide();boss:Hide()
    return {panel=panel,title=title,action=action,situation=situation,timer=timer,next=next,button=button,
        retry=retry,personal=personal,feedback=feedback,boss=boss,fill=fill,hp=hp}
end
EL.MakeWorldcoreFightCard=makeGuide
local new=UI.New
function UI.New()
    local self=new()
    self.azGuide=makeGuide(self)
    return self
end
local function refreshGuide(self,s)
    local g=self.azGuide
    if not g then return end
    local visible=selected(self) and not self.selectingEncounter and not self.replay and not (self.modal and self.modal:IsShown())
    g.panel:SetShown(not not visible)
    g.boss:SetShown(not not (visible and s))
    if not visible then g.feedback:Hide();return end
    if s then
        local hp=math.max(0,math.min(1,s.bossHealth or 1))
        g.fill:SetWidth(math.max(1,326*hp));g.fill:SetShown(hp>0)
        if s.aerial then g.fill:SetColorTexture(.16,.42,.71,.98)
        else g.fill:SetColorTexture(.71,.22,.11,.98) end
        local shield=s.aerial and (german() and "  /  Luftschild" or "  /  Aerial Aegis") or ""
        local hit=s.practiceShot
        local loss=hit and hit.bossDamage and s.time-hit.time<.72
        local change=loss and ((s.aerial and "  /  -%.3f%%" or "  /  -%.2f%%"):format(hit.bossDamage*100)) or ""
        g.hp:SetText(("Azhemoth  %.1f%%%s%s"):format(hp*100,shield,change))
    end
    local key,deadline=Guide.Resolve(s)
    local title,action,detail,badge=Guide.Text(key)
    local dead=s and s.player.dead
    if g.key~=key or g.lastAction~=action or g.state~=s then
        g.key,g.lastAction,g.state=key,action,s
        g.title:SetText(title);g.action:SetText(action);g.situation:SetText(detail)
    end
    local time=deadline and key~="done" and key~="reset" and not dead and ("  /  %.1f s"):format(math.max(0,deadline-s.time)) or ""
    local segment=s and s.cycle>0 and (s.aerial and (german() and "Flug " or "Air ") or (german() and "Boden " or "Ground "))..s.cycle.."  /  " or ""
    if s and s.landings then segment=segment..(german() and "Schaden durch Boss +" or "Damage from boss +")..(s.landings*10).."%  /  " end
    local critical,window=Guide.Critical(s)
    g.timer:SetText(critical and (critical.." / "..badge) or (segment..badge..time))
    if critical then
        g.timer:SetTextColor(1,.39,.31)
    elseif key=="aim" or key=="blocked" or key=="wall" or key=="spikes" or key=="spikeBad" or key=="kite" or key=="delugeKite" or key=="combined" or key=="combinedBad" then
        g.timer:SetTextColor(1,.70,.38)
    else g.timer:SetTextColor(.60,.84,1) end
    local defensive=Guide.Personal(s)
    g.next:SetText(window or defensive or Guide.Next(s))
    if critical then g.next:SetTextColor(1,.66,.42)
    elseif defensive then g.next:SetTextColor(1,.73,.39) else g.next:SetTextColor(.65,.82,1) end
    g.personal:SetShown(not not (s and s.ranged and not dead and not s.defeated and key~="collision"))
    if s then
        local cd=math.max(0,(s.defensiveReady or 0)-s.time)
        g.personal:SetText(cd>0 and ("Personal / %ds"):format(math.ceil(cd)) or "Personal")
    end
    g.retry:SetShown(not not (dead and self.rehearsal))
    local message,good=Guide.Feedback(s)
    if dead then
        g.title:SetText(german() and "Versuch fehlgeschlagen" or "Attempt failed")
        local reason=s.lastHit
        g.action:SetText(reason=="Shattering Descent: no cover" and "Shattering Descent" or L[reason or ""])
        g.situation:SetHeight(66)
        g.situation:SetText(message or "")
        g.lastAction=nil
    else g.situation:SetHeight(40) end
    g.feedback:SetText(message or "")
    if good then g.feedback:SetTextColor(.53,1,.65) else g.feedback:SetTextColor(1,.64,.48) end
    g.feedback:SetShown(message~=nil and not dead)
end
local use=UI.UseSelectedAbility
function UI:UseSelectedAbility()
    if not selected(self) or not self.sim or not self.sim.state.ranged then return use(self) end
    if self.replay or (self.modal and self.modal:IsShown()) then return end
    local _,reason=EL.Azhemoth.Shoot(self.sim)
    if reason=="range" then self:Notice(german() and "Ziel außer Reichweite" or "Target out of range") end
end
local update=UI.Update
function UI:Update(elapsed)
    local az=self.sim
    if selected(self) and az and az.state.ranged and not self.replay and not self.selectingEncounter
        and az.state.status=="running" then self:KeepWorldcoreCheckpoint(az) end
    update(self,elapsed)
    local s=self.sim and self.sim.state
    refreshGuide(self,s)
    if not selected(self) or self.selectingEncounter or self.replay then return end
    self.statusText:SetText(s and ("%s  |  %d%% HP"):format(german() and "Deine HP" or "Your HP",math.ceil(s.health or 100)) or L["Azhemoth - Worldcore"])
    self.castFrame:Hide()
    if s and s.ranged and self.frame:IsShown() then
        local failure=s.player.dead and s.failure
        local error=s.coachError
        if error and error.reason=="Crumbled Azerite: missed buff" then error=nil end
        local miss=failure or error
        if miss then
            local why=Guide.Feedback(s) or miss.reason
            self:ExplainWorldcoreFailure(self.sim,miss,miss.reason,why,not not failure,s.collision and 16 or 8)
        end
    end
    if s and s.ranged and s.status=="running" and not s.player.dead and s.descentPath and self.frame:IsShown() then
        EL.WorldcoreTrainingCue(self,s,"azhemothDescent",s.descentPath)
    end
    if s and s.defeated and s.ranged and not s.victoryPlayed then
        s.victoryPlayed=true
        playVictory()
    end
    if not s then
        self.counterText:SetText("");self.centerText:SetText(L["Choose Sling or Full rehearsal, then start training."]);return
    end
    if s.ranged then
        local bind=self.input:BindingLabel("ability"):match("^%s*(.-)%s*$")
        local keyPrefix=bind~="" and bind~=L["Unbound"] and bind..": " or ""
        local cooldown=math.max(0,(s.shotReady or 0)-s.time)
        local attack=s.melee and (german() and "Angriff" or "Strike") or (german() and "Schuss" or "Shot")
        self.abilityButton:SetText(("%s%s%s"):format(keyPrefix,attack,
            cooldown>0 and (" / %.1f s"):format(cooldown) or ""))
        local h,kind=EL.Azhemoth.Target(s)
        local target=kind=="boss" and "Azhemoth" or kind=="add" and "Unbound Azerite" or kind=="shardling" and "Azerite Shardling"
        if h and not s.defeated and not s.player.dead then
            self.footerText:SetText(("%s%s  /  %s %d%%%s"):format(keyPrefix,german() and "Halten oder tippen" or "Hold or tap",
                target,math.ceil((kind=="boss" and s.bossHealth or h.health)*100),
                s.burnActive and (german() and "  /  2x Schaden / Heilung / Feuerschaden" or "  /  2x damage / healing / fire ticks") or ""))
        elseif s.melee then self.footerText:SetText("") end
    end
    self.counterText:SetText(("%02d:%02d / %02d:%02d"):format(math.floor(s.time/60),math.floor(s.time%60),
        math.floor(self.sim.duration/60),math.floor(self.sim.duration%60)))
    if s.player.dead and not self.loadingScene then
        self.centerText:SetText(german() and "Mechanik fehlgeschlagen" or "Mechanic failed")
    elseif s.status=="running" and not self.loadingScene then
        self.centerText:SetText("")
    end
end
