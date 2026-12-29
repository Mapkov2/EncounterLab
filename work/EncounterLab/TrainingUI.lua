local _,EL=...
local UI,L=EL.UI,EL.L
local names={tempest=L["Tempest"],wind=L["Wind"],combined=L["Combined"]}
local checkpoints={L["Preparation"],L["Wind 1"],L["Wind 2"],L["Wind 3"]}
local volleys={L["Start"],L["Middle"],L["Final"]}
local reasons={
    ["Vile Flood"]=L["Vile Flood"],
    ["Sanguine Storm"]=L["Sanguine Storm"],
    ["Congealed Gore"]=L["Congealed Gore"],
    ["Tempest tornado"]=L["Tempest tornado"],
    ["Fell off the platform"]=L["Fell off the platform"],
}
function UI:SelectedDrillName()
    return EL.F("Sszorak / %s / %s",L["Tempest"],volleys[self.options.sszorakCheckpoint])
end
function UI:VersionName(version)
    local drill,index=version:match("^sszorak%-%d+%-(%a+)%-(%d+)$")
    if not drill then return L["Sszorak"] end
    local c=drill=="tempest" and volleys or checkpoints
    return EL.F("Sszorak / %s / %s",names[drill] or drill,c[tonumber(index)] or "")
end
function UI:SelectDrill(index)
    if self.options.scenario=="sszorak" then
        self.options.sszorakDrill="tempest";self.options.sszorakCheckpoint=index
    else self.options.loop=index end
    self:SaveOptions()
end
local updateControls=UI.UpdateControls
function UI:UpdateControls()
    updateControls(self)
    if not self.encounterButton then return end
    local wind=self.options.scenario=="sszorak"
    self.encounterButton:SetText(wind and L["Sszorak"] or L["Rashok"])
    self.encounterSubtitle:SetText(wind and L["Tempest - tornado dodging"] or L["Lava waves"])
    self.encounterSubtitle:SetWidth(216)
    self.drillLabel:SetText(wind and L["Starting point"] or L["Starting loop"])
    for i=1,3 do
        self.loopButtons[i]:SetText(wind and volleys[i] or EL.F("Loop %d",i))
        self.loopButtons[i]:Selected(wind and self.options.sszorakCheckpoint==i or not wind and self.options.loop==i)
    end
    if self.drillOptionsButton then
        self.drillOptionsButton:SetShown(wind)
        self.highscoresButton:SetSize(wind and 105 or 216,26)
    end
end
local function trainingControls(self)
    local show=self.rehearsal~=nil
    if self.checkpointButton and self.trainingControlsShown~=show then
        self.trainingControlsShown=show
        self.checkpointButton:SetShown(show)
        self.replayButton:SetShown(show)
    end
end
function UI:SelectEncounter(id)
    if self.replay then self:EndReplay() end
    id=(id=="sszorak" or id=="sentinels" or id=="twinfangs" or id=="azhemoth" or id=="archaedas" or id=="kethrezar" or id=="eccutus" or id=="vixilath" or id=="gemellus" or id=="oracle" or id=="xalatath") and id or "rashok"
    if self.sim and (self.sim.state.scenario or "rashok")~=id then
        self:RecordAbandoned();self.sim:Destroy();self.sim=nil;self.rehearsal=nil
        self.lastRunOptions=nil;self.recorded=false
    end
    self.options.scenario=id
    trainingControls(self)
    self.selectingEncounter=false
    self.menuVisible=true
    self:SaveOptions();self:CloseModal();self:ApplyLayout()
    self.renderer:SetEncounter(id)
    self.preview.scenario=id
    self.preview.arenaRadius=id=="sszorak" and 42 or nil
    self.preview.tornadoes={}
    self.preview.raiders=nil
    self.preview.impacts=nil;self.preview.flood=nil;self.preview.beamActive=nil
    if id=="sentinels" then self.preview.arenaRadius=40 elseif id=="azhemoth" then self.preview.arenaRadius=EL.Azhemoth.radius end
    local p=self.preview.player
    p.x,p.y,p.yaw=id=="sszorak" and 0 or 24.32,id=="sszorak" and -8 or 14.44,id=="sszorak" and math.pi/2 or -math.pi*5/6
    if id=="azhemoth" then
        p.x,p.y,p.yaw,p.displayYaw=0,-21,math.pi/2,math.pi/2
        p.previousX,p.previousY,p.previousYaw,p.previousDisplayYaw=p.x,p.y,p.yaw,p.yaw
        self.preview.boss.x,self.preview.boss.y,self.preview.boss.z,self.preview.boss.radius=0,0,0,5
    end
    self.camera.yaw,self.camera.pitch,self.camera.distance=p.yaw,math.pi*.075,60
    if id=="azhemoth" then self.camera.pitch,self.camera.distance=.48,39 end
    self.renderer:ResetMotion()
    self.input:Acquire()
end
-- Keep internal encounter IDs and slash commands unchanged. Only the
-- selector groups them; choosing a raid never changes an active drill.
local picker={
    worldcore={title="Worldcore", german="Worldcore", bosses={
        {id="azhemoth", name="Azhemoth - Worldcore"},
        {id="kethrezar", name="Keth'rezar - Heroic"},
        {id="eccutus", name="Forgewatcher Eccutus - Heroic"},
        {id="vixilath", name="Vixilath - Heroic"},
        {id="gemellus", name="Gemellus Prime - Heroic"},
        {id="oracle", name="The Oracle - Heroic"},
        {id="archaedas", name="Echo of Archaedas - Heroic"},
        {id="xalatath", name="Xal'atath - Journal Preview", german="Xal'atath - Journal-Vorschau"},
    }},
    past={title="Past Raids", german="Frühere Raids", bosses={
        {id="rashok", name="Rashok"}, {id="sszorak", name="Sszorak"},
        {id="sentinels", name="Entombed Sentinels - Mythic"},
        {id="twinfangs", name="Twin Fangs - Heroic"},
    }},
}
local function selectorText(en,de)
    return (GetLocale and GetLocale()=="deDE") and de or en
end
-- Original ranged callouts. Times refer to Maximum's review video, not pull timers.
local briefings={
    azhemoth={"37:48",
        {"Crystalline Sling",
         "Aim your crystal at a free spot on the wall. Leave the other lanes clear and sidestep on release.",
         "Ziel mit deinem Kristall auf ein freies Wandstück. Lass die anderen Bahnen frei und geh beim Abschuss zur Seite."},
        {"Shattering Descent",
         "Keep the big adds apart. Finish them together so everyone can get behind a husk before the landing.",
         "Haltet die großen Adds auseinander. Tötet sie gleichzeitig, damit alle vor der Landung hinter einer Hülle stehen."},
        {"Crumbled Azerite",
         "After impact, move into gold and use damage cooldowns. Follow the shrinking edge inward and watch your health.",
         "Nach dem Einschlag ins Gold und Schadens-CDs ziehen. Rück zur Mitte der schrumpfenden Fläche nach und behalte deine HP im Blick."}},
    kethrezar={"41:08",
        {"Domain",
         "Only enter on your team's turn. Outside, intercept your orb before it reaches the boss. Drop the pool at the edge.",
         "Geh nur mit deiner Gruppe rein. Fang draußen deinen Orb ab, bevor er den Boss erreicht. Leg die Pfütze am Rand ab."},
        {"Echoes",
         "Stand between your Echo and its neighbour. Hold your red line through that second Echo until the beams fire together.",
         "Stell dich zwischen dein Echo und seinen Nachbarn. Halte die rote Linie auf dem zweiten Echo, bis alle Strahlen gleichzeitig feuern."},
        {"30%",
         "Stay close to the split. Step fully onto the safe side for each swing. Short steps keep the middle usable.",
         "Bleib nah an der Trennlinie. Geh bei jedem Schlag ganz auf die sichere Seite. Mit kurzen Schritten bleibt die Mitte spielbar."}},
    eccutus={"49:35",
        {"Titanic Matrix",
         "Bring the warning circle to the group of matrices. As soon as it stops following you, step out. Swap beam soakers on cue.",
         "Bring den Warnkreis zu den anderen Matrizen. Sobald er dir nicht mehr folgt, geh raus. Wechselt euch beim Abfangen des Strahls ab."},
        {"Cynosure Staff",
         "The three marked players steer one circle together. Spread around it so it covers the matrices and misses all three of you.",
         "Drei Markierte lenken gemeinsam einen Kreis. Verteilt euch so um die Matrizen, dass sie im Kreis liegen und ihr alle drei draußen steht."},
        {"Forge Order",
         "An early dispel leaves the charge aimed at the old position. Clear that line and finish the remaining matrices before the sweep.",
         "Nach einem frühen Dispel geht der Ansturm zur alten Position. Raus aus der Bahn und vor dem Schwenk die übrigen Matrizen abräumen."}},
    vixilath={"57:15",
        {"Winged Horrors",
         "Stop the first volley of spits. Keep the ammunition route clear when placing pools.",
         "Unterbrecht die erste Salve der Winged Horrors. Legt die Pfützen abseits des Munitionswegs ab."},
        {"Aegis",
         "Set the dome beside the boss. If it covers the boss too, you reduce your own raid's damage.",
         "Setz die Kuppel neben den Boss. Steht er auch darin, schützt ihr ihn vor eurem eigenen Schaden."},
        {"Omega Beam",
         "Group under the dome before the beam starts and stay off the frontal line. Plan the next ammunition pickup before leaving.",
         "Sammelt euch vor dem Strahl unter der Kuppel und bleibt aus der Frontale. Klärt vor dem Rauslaufen, wer die nächste Munition holt."}},
    gemellus={"1:03:25",
        {"Mercurial",
         "Look across the room for the spawn. Interrupt to split the add, then bring the copies together at the boss.",
         "Achte auf den Spawn gegenüber. Kicke das Add, damit es sich teilt, und zieht die Kopien beim Boss zusammen."},
        {"Cleave",
         "All copies share health. Hit as many stacked copies as possible with each attack.",
         "Alle Kopien teilen sich einen Lebensbalken. Triff mit jedem Flächenangriff möglichst viele Kopien gleichzeitig."},
        {"Proliferate",
         "Agree on the next formation before stars appear. Avoid repeating a pattern and interrupt the small adds from isolated stars.",
         "Sprecht die nächste Formation vor den Sternen ab. Wiederholt kein Muster und kickt die kleinen Adds der einzelnen Sterne."}},
    oracle={"1:16:55",
        {"Devour Soul",
         "Follow your tether to your caster. Only you can stop it. Wait out the previous Burst before kicking so the raid damage does not stack.",
         "Folge deinem Band zum Zauberer. Nur du kannst ihn stoppen. Lass den vorigen Burst abklingen, damit sich der Raidschaden beim Kick nicht stapelt."},
        {"Rifts",
         "Cover separate rifts. Adding another player to an occupied rift will not close it faster.",
         "Verteilt euch auf verschiedene Risse. Ein zweiter Spieler im selben Riss beschleunigt das Schließen nicht."},
        {"Desolation",
         "Play the two visions in sequence. Watch the moving beam and keep an exit path clear near the tank group.",
         "Spielt die beiden Visionen nacheinander. Behalte den wandernden Strahl im Blick und lass dir bei der Tankgruppe einen Fluchtweg frei."}},
    xalatath={false,
        {"Psychic Torment",
         "At full energy, find your Nightmare. In this drill, turn until the line turns green and fire with F. You have 20 seconds.",
         "Such bei voller Energie deinen Albtraum. Dreh dich in der Übung, bis die Linie grün wird, und schieß mit F. Du hast 20 Sekunden."},
        {"Horizon’s Gates / Twilight Execution",
         "Take the bright gate and attack the shared health pool. Once outside, keep shooting for 30 seconds. The hammer repeats the damage.",
         "Nimm das helle Portal und greif die Erinnerungen mit geteilten HP an. Draußen 30 Sekunden durchschießen. Der Hammer wiederholt den Schaden."},
        {"Galaxy’s Cloak",
         "Spread 8 yards. After impact, pair Sun with Sun or Star with Star. Let the orbs touch within 16 seconds.",
         "Erst 8 Meter Abstand. Dann Sonne zu Sonne oder Stern zu Stern. Die Kugeln müssen sich innerhalb von 16 Sekunden berühren."},
        {"Devour / Maw of Infinity",
         "Reach the gold crescent, then aim Deliverance at the marching adds. Intercept incoming fragments outside the dark rim.",
         "Lauf in die goldene Sichel. Setz Deliverance auf die marschierenden Adds. Fang Fragmente vor dem dunklen Rand ab."}},
    archaedas={"1:23:49",
        {"Lockdown",
         "Spread, then untangle until every link is blue. Cross Eclipse one at a time. The 12-player drill uses a possible six-person layout.",
         "Erst verteilen, dann alle Linien blau machen. Geht einzeln durch die Eclipse. Das 12er-Training zeigt eine mögliche Sechserverteilung."},
        {"Mainframe",
         "Interrupt your assigned apparatus. During intermission, walk over dropped cores until the console has all 15.",
         "Kicke deinen zugewiesenen Apparat. Lauf in der Zwischenphase über die abgelegten Kerne, bis alle 15 in der Konsole sind."},
        {"Corrupted Mass",
         "Stagger the four landings. Leave time between hits for the raid to recover. The reference pull ended at 34%.",
         "Staffelt die vier Landungen. Lasst zwischen den Treffern Zeit zum Hochheilen. Die Referenzgruppe ist bei 34 % gewipet."}},
}
local function chooseBoss(ui,id)
    if InCombatLockdown() then ui:Hide(L["Combat started"]);return end
    ui:SelectEncounter(id)
    if id=="archaedas" then ui:ShowArchaedasPractice()
    elseif id=="kethrezar" then ui:ShowKethrezarPractice()
    elseif EL.WorldcoreSoloSpecs and EL.WorldcoreSoloSpecs[id] then ui:ShowWorldcoreSoloPractice() end
end
local function brief(ui,id,label)
    if InCombatLockdown() then ui:Hide(L["Combat started"]);return end
    local data=briefings[id]
    ui:Modal(label)
    ui.modal:SetHeight(446);ui.modalBody:SetHeight(283)
    local lines={data[1] and selectorText("Ranged DPS  /  Based on Maximum's review at ","Range-DD  /  Nach der Besprechung von Maximum ab ")..data[1]
        or selectorText("Dungeon Journal  /  Estimated arena and timeline","Dungeon-Journal  /  Arena und Zeitplan sind geschätzt")}
    for i=2,#data do
        local cue=data[i]
        lines[i]="|cffffcc70"..(i-1)..".  "..cue[1].."|r\n"..selectorText(cue[2],cue[3])
    end
    ui.modalBody:SetText(table.concat(lines,"\n\n"))
    ui:ModalButton(selectorText("Back to Worldcore","Zurück zu Worldcore"),22,354,286,function() ui:ShowEncounters("worldcore") end)
    ui:ModalButton(selectorText("Practice this boss","Diesen Boss üben"),320,354,286,function() chooseBoss(ui,id) end)
end
function UI:ShowEncounters(category)
    if InCombatLockdown() then self:Hide(L["Combat started"]);return end
    self:EndReplay()
    self.selectingEncounter=true
    self:ApplyLayout()
    local raid=picker[category]
    if not raid then
        self:Modal(L["Encounters"])
        self.modal:SetHeight(252);self.modalBody:SetHeight(48)
        self.modalBody:SetText(selectorText("Choose a raid category, then an encounter.",
            "Wähle zuerst eine Raid-Kategorie und dann einen Boss."))
        self:ModalButton(selectorText(picker.worldcore.title,picker.worldcore.german),22,116,586,
            function() self:ShowEncounters("worldcore") end)
        self:ModalButton(selectorText(picker.past.title,picker.past.german),22,155,586,
            function() self:ShowEncounters("past") end)
        return
    end
    self:Modal(selectorText(raid.title,raid.german))
    self.modal:SetHeight(172+#raid.bosses*40);self.modalBody:SetHeight(45)
    self.modalBody:SetText(category=="worldcore" and selectorText(
        "Solo lab offers melee, ranged, slow motion and rewind.\nXal'atath is a Journal preview. Timing and arena are not PTR-verified.",
        "Im Solo-Labor kannst du Nahkampf, Fernkampf, Zeitlupe und Rücksprünge wählen.\nXal'atath ist eine Journal-Vorschau. Timing und Arena sind nicht PTR-bestätigt.")
        or selectorText("Choose an encounter to see its drills and settings.",
        "Wähle einen Boss, um die Übungen und Einstellungen zu öffnen."))
    for i,entry in ipairs(raid.bosses) do
        local id,name=entry.id,entry.name
        local label=entry.german and selectorText(name,entry.german) or
            ((id=="archaedas" or id=="kethrezar" or (EL.WorldcoreSoloSpecs and EL.WorldcoreSoloSpecs[id])) and name or L[name])
        local y=109+(i-1)*40
        self:ModalButton(label,22,y,briefings[id] and 302 or 586,function() chooseBoss(self,id) end):Selected(self.options.scenario==id)
        if briefings[id] then
            local guide=id=="xalatath" and selectorText("Journal guide","Journal-Guide") or selectorText("Briefing","Kurz erklärt")
            self:ModalButton(guide,334,y,130,function() brief(self,id,label) end)
            self:ModalButton(selectorText("Solo lab","Solo-Labor"),474,y,134,function() self:ShowWorldcoreLab(id) end)
        end
    end
    if category=="worldcore" and self.ShowWorldcoreCoop then
        self:ModalButton(selectorText("Co-op beta","Koop-Beta"),162,114+#raid.bosses*40,332,
            function() self:ShowWorldcoreCoop() end)
    end
    self:ModalButton(selectorText("Back","Zurück"),22,114+#raid.bosses*40,116,
        function() self:ShowEncounters() end)
end
function UI:ShowTrainingTools()
    self:Modal(L["Sszorak - Tempest"])
    self.modalBody:SetText(L["Dodge the moving tornadoes while keeping Sszorak in view.\n\nChoose a starting point below. Each starting point has its own local leaderboard.\n\nA tornado hit ends the clean attempt. Revive to continue, review the mistake in replay or retry the latest checkpoint. Checkpoint retries are unranked."])
    for i,text in ipairs(volleys) do
        local index=i
        local b=self:ModalButton(text,22+(i-1)*198,260,188,function() self.options.sszorakCheckpoint=index;self:SaveOptions();self:ShowTrainingTools() end)
        b:Selected(i==self.options.sszorakCheckpoint)
    end
    self:ModalButton(L["Start training"],22,310,286,function() self.options.scenario="sszorak";self:SaveOptions();self:Start() end)
    self:ModalButton(L["Retry checkpoint"],320,310,286,function() self:RetryCheckpoint() end)
    self:ModalButton(L["Mistake replay"],22,350,286,function() self:BeginReplay() end)
    self:ModalButton(L["About this drill"],320,350,286,function()
        self:Modal(L["About this drill"])
        self.modalBody:SetText(L["Tempest-only solo practice with native WoW models.\n\nContact counts as a failed dodge; raid health, damage and stacking slows are not simulated.\n\nSszorak uses his actual boss model and Tempest cast effect. A native whirlwind represents each tornado. Paths and collision sizes are training values awaiting live calibration."])
    end)
end
local new=UI.New
function UI.New()
    local self=new()
    local function control(text,width,x,callback)
        local b=UI.CreateButton(self.bottom,text,width,26,callback)
        b:SetFrameLevel(self.bottom:GetFrameLevel()+1)
        b:SetPoint("BOTTOMLEFT",self.bottom,"TOPLEFT",x,6)
        return b
    end
    self.trainingButton=control(L["Encounters"],172,0,function() self:ShowEncounters() end)
    self.checkpointButton=control(L["Retry checkpoint"],172,178,function() self:RetryCheckpoint() end)
    self.replayButton=control(L["Mistake replay"],172,356,function() self:BeginReplay() end)
    self.replayBar=CreateFrame("Frame",nil,self.bottom)
    self.replayBar:SetSize(728,38);self.replayBar:SetPoint("BOTTOMLEFT",self.bottom,"TOPLEFT",0,6)
    self.replayBar:SetFrameLevel(self.bottom:GetFrameLevel()+5);EL.Theme.Panel(self.replayBar,EL.Theme.colors.shell)
    local function replayButton(text,x,w,callback)
        local b=UI.CreateButton(self.replayBar,text,w,26,callback);b:SetPoint("TOPLEFT",x,-6);return b
    end
    self.replayPlay=replayButton(L["Pause"],6,106,function() self.replayPlaying=not self.replayPlaying end)
    replayButton(L["-1 second"],118,90,function() self:SeekReplay(-1) end)
    replayButton(L["+1 second"],214,90,function() self:SeekReplay(1) end)
    self.replaySpeedButton=replayButton(L["Speed: 50%"],310,116,function()
        self.replaySpeed=self.replaySpeed==.5 and .25 or self.replaySpeed==.25 and 1 or .5
        self.replaySpeedButton:SetText(EL.F("Speed: %d%%",self.replaySpeed*100))
    end)
    replayButton(L["Return to training"],432,144,function() self:EndReplay() end)
    replayButton(L["Retry checkpoint"],582,140,function() self:RetryCheckpoint() end)
    self.replayBar:Hide();self.checkpointButton:Hide();self.replayButton:Hide()
    self.noticeText:ClearAllPoints()
    self.noticeText:SetPoint("BOTTOMLEFT",self.overlay,"BOTTOMLEFT",16,140)
    self.noticeText:SetPoint("BOTTOMRIGHT",self.overlay,"BOTTOMRIGHT",-16,140)
    return self
end
function UI:RetryCheckpoint()
    if InCombatLockdown() then self:Hide(L["Combat started"]);return end
    if not self.rehearsal then self:Notice(L["Start a Sszorak drill first."]);return end
    self:EndReplay();self:CloseModal()
    local nextSim=self.rehearsal:Retry()
    if not nextSim then return end
    self:RecordAbandoned();self.sim:Destroy();self.sim=nextSim;self.recorded=false
    self.rehearsal=EL.Rehearsal.New(nextSim)
    self.renderer:ResetMotion();self.input:Clear();self.menuResume=nil
    self:SetMenuVisible(false);self.input:Acquire()
    self:Notice(L["Checkpoint restored. This attempt is unranked."])
end
function UI:BeginReplay()
    if not self.rehearsal or not self.rehearsal.frozen then self:Notice(L["Replay becomes available after a mistake."]);return end
    if self.replay then return end
    self:CloseModal();self:SetMenuVisible(false)
    self.replayResume=self.sim.state.status=="running"
    if self.replayResume then self.sim:SetPaused(true) end
    self.savedReplayCamera=EL.Rehearsal.Copy(self.camera)
    self.replay=true;self.replayTime=self.rehearsal:Bounds();self.replaySpeed=.5;self.replayPlaying=true
    self.renderer.replayTrail=self.rehearsal;self.renderer:ResetMotion()
    self.aiming=nil;self.input:Clear();self.input:Acquire();self.replayBar:Show()
    self.replaySpeedButton:SetText(EL.F("Speed: %d%%",50))
end
function UI:EndReplay()
    if not self.replay then return end
    self.replay=nil;self.renderer.replayTrail=nil
    if self.savedReplayCamera then self.camera=EL.Rehearsal.Copy(self.savedReplayCamera,self.camera) end
    self.savedReplayCamera=nil
    if self.replayResume and self.sim and self.sim.state.status=="paused" then
        if self.modal and self.modal:IsShown() then self.modalResume=true
        elseif self.options.fullscreen and self.menuVisible then self.menuResume=true
        else self.sim:SetPaused(false) end
    end
    self.replayResume=nil;self.replayBar:Hide();self.renderer:ResetMotion();self.input:Clear()
end
function UI:SeekReplay(delta)
    if not self.replay then return end
    local lo,hi=self.rehearsal:Bounds()
    self.replayTime=EL.Clamp(self.replayTime+delta,lo,hi)
    self.renderer:ResetMotion()
end
local update=UI.Update
function UI:Update(elapsed)
    if self.selectingEncounter then
        if InCombatLockdown() then self:Hide(L["Combat started"]) end
        return
    end
    if self.replay then
        if InCombatLockdown() then self:Hide(L["Combat started"]);return end
        self.input:Sample()
        local lo,hi=self.rehearsal:Bounds()
        if self.replayPlaying and self:IsGameplayInputAllowed() and not (self.modal and self.modal:IsShown()) then
            self.replayTime=math.min(hi,self.replayTime+math.min(elapsed,.5)*self.replaySpeed)
            if self.replayTime>=hi then self.replayPlaying=false end
        end
        local s=self.rehearsal:Sample(self.replayTime)
        s.playbackSpeed=self.replayPlaying and self.replaySpeed or 0
        self.camera.targetX,self.camera.targetY,self.camera.targetZ=s.player.x,s.player.y,1
        self.camera.renderYaw,self.camera.playerFacingYaw=self.camera.yaw,nil
        self.renderer:Render(s,self.camera,1,elapsed)
        self.statusText:SetText(L["Mistake replay"])
        self.counterText:SetText(EL.F("Replay %.1f / %.1f s",self.replayTime-lo,hi-lo))
        self.centerText:SetText("");self.castFrame:Hide()
        self.footerText:SetText(reasons[self.rehearsal.failure.reason] or L["Mistake replay"])
        self.replayPlay:SetText(self.replayPlaying and L["Pause"] or L["Play"])
        return
    end
    update(self,elapsed)
    if self.rehearsal then self.rehearsal:Capture(self.sim) end
    trainingControls(self)
    self.trainingHudElapsed=(self.trainingHudElapsed or 0)+elapsed
    if self.trainingHudElapsed<.1 then return end
    self.trainingHudElapsed=0
    local s=self.sim and self.sim.state
    if s and s.scenario=="sszorak" then
        self.statusText:SetText(EL.F("Sszorak / %s / %s",names[s.drill],L[s.phase]))
        local active=0
        for _,h in ipairs(s.tornadoes) do if h.active then active=active+1 end end
        self.counterText:SetText(EL.F("%s / %d tornadoes / %.1f s",EL.FormatTime(s.time),active,math.max(0,s.phaseEnds-s.time)))
        if s.player.dead and s.status=="running" then
            self.centerText:SetText(EL.F("Hit!\n[%s] Revive\n%s",self.input:BindingLabel("revive"),reasons[s.lastHit] or ""))
        elseif s.status=="running" and not self.loadingScene then
            self.centerText:SetText("")
        end
    end
end
local start,pause,revive,escape,hide,help=UI.Start,UI.TogglePause,UI.Revive,UI.HandleEscape,UI.OnHide,UI.ShowHelp
function UI:Start(repeatRun)
    self:EndReplay();start(self,repeatRun)
    if self.rehearsal then self:Notice(L["Use Drill options for checkpoints and instructions."]) end
end
function UI:TogglePause()
    if self.replay then self.replayPlaying=not self.replayPlaying else pause(self) end
end
function UI:Revive()
    if self.replay then return end
    local wasDead=self.sim and self.sim.state.player.dead
    revive(self)
    if self.rehearsal and wasDead and not self.sim.state.player.dead then
        self.rehearsal:ResetBuffer();self:Notice(L["Revived at the center. Watch the active mechanics."])
    end
end
function UI:HandleEscape() if self.replay and not (self.modal and self.modal:IsShown()) then self:EndReplay() else escape(self) end end
function UI:OnHide() self:EndReplay();hide(self) end
function UI:ShowHelp() if self.options.scenario=="sszorak" then self:ShowTrainingTools() else help(self) end end
local ability,selected=UI.UseAbility,UI.UseSelectedAbility
function UI:UseAbility(...) if not self.replay then return ability(self,...) end end
function UI:UseSelectedAbility(...) if not self.replay then return selected(self,...) end end
