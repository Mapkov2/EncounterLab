local _,EL=...
local UI=EL.UI
local P=EL.ArchaedasPuzzle
local groupReasons={
    group={"Join a WoW party or raid first.","Tritt zuerst einer WoW-Gruppe oder einem Raid bei."},
    leader={"Only the group leader can host.","Nur die Gruppenleitung kann hosten."},
    hostInstead={"As group leader, use Host.","Als Gruppenleitung klickst du Hosten."},
    needPlayers={"At least two players must join.","Mindestens zwei Spieler müssen dabei sein."},
    unavailable={"Group addon messaging is unavailable.","Addon-Nachrichten für Gruppen sind nicht verfügbar."},
    noHost={"No host found. Ask the group leader to open the drill.","Kein Host gefunden. Die Gruppenleitung muss den Drill öffnen."},
    hostLost={"Host connection lost. Rejoin to try again.","Verbindung zum Host verloren. Tritt erneut bei."},
    hostLeft={"The host left the drill.","Der Host hat den Drill verlassen."},
    full={"All ten seats are taken.","Alle zehn Plätze sind belegt."},
    roundStarted={"Round already running. Join after this attempt.","Die Runde läuft. Tritt nach diesem Versuch bei."},
    groupChanged={"Your WoW group changed.","Deine WoW-Gruppe hat sich geändert."},
    peerLeft={"A player left. Start again with the remaining group.","Ein Spieler ist raus. Startet mit der restlichen Gruppe neu."},
}
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
-- Original WoW Battle 01, addressed by the client FileDataID, not bundled.
local BATTLE_MUSIC=53225
local function arMusic(self,playing)
    local musicEnabled=C_CVar and C_CVar.GetCVarBool or GetCVarBool
    playing=playing and self.options.archaedasMusic and
        (not musicEnabled or (musicEnabled("Sound_EnableAllSound") and musicEnabled("Sound_EnableMusic")))
    if not playing then
        if self.arMusicPlaying then StopMusic() end
        self.arMusicPlaying,self.arMusicAttempted=nil,nil
    elseif not self.arMusicAttempted and type(PlayMusic)=="function" and type(StopMusic)=="function" then
        self.arMusicAttempted=true
        self.arMusicPlaying=PlayMusic(BATTLE_MUSIC)==true
    end
end
local function why(key)
    local pair=key and groupReasons[key]
    return pair and tr(pair[1],pair[2]) or nil
end
local function selected(self) return self.options.scenario=="archaedas" end
local learningReasons={
    ["Dark Lightning"]="Der Blitzkreis unter dir ist eingeschlagen. Geh aus der Markierung, bevor sie auslöst.",
    ["Malevolent Upload"]="Du standest beim Einschlag in der Landezone. Geh aus dem violetten Kreis und greif das Add erst nach der Landung an.",
    ["The Dark Eclipse"]="Du warst ohne Unauthorized Access im Dunkeln. Bleib vor der Wand auf der hellen Seite.",
    ["Lockdown"]="Ein Explosionskreis hat dich oder einen Mitspieler getroffen. Geh vor dem Ablauf der sechs Sekunden aus anderen Kreisen.",
    ["Lockdown Network timeout"]="Die Verbindungen haben sich beim Zeitablauf noch gekreuzt. Beweg dich, bis keine Linie eine andere schneidet.",
    ["Corrupted Mass overlap"]="Ein weiterer Mass ist gelandet, bevor der Heilungsabsorb weg war. Erst aus dem Kreis, dann auf Heilung warten und den nächsten ziehen.",
    ["Replication Circuit"]="Du standest beim Entladen auf einer blauen Bahn. Geh vor dem Entladen in ein freies Feld, auch mit Access in der Eclipse.",
    ["Directive: Eradicate"]="Eine Guardian-Bahn hat dich erwischt. Wechsel vor der Entladung in die Lücke zwischen den Linien.",
    ["Forging Strike"]="Du standest beim Tankschlag im Einschlagkreis. Mach dem Tank Platz und weich dann dem Fraktal aus.",
    ["Eclipsed Verdict"]="Der Tankschlag hat dich erwischt und Null Fracture hinterlassen. Bleib vor dem Einschlag außerhalb des Tankkreises.",
    ["Purging Protocol"]="Deine Gruppe hatte Access, aber du bist zu lange im Licht geblieben. Warte den letzten Wechselpuls ab und geh dann einmal in die Eclipse.",
    ["Extermination Beam"]="Der Strahl hat dich getroffen. Geh seitlich aus der markierten Bahn.",
    ["Darkened Cosmos"]="Ein Stern ist zu nah an dir eingeschlagen. Leg deinen Stern am freien Rand ab und bleib aus anderen Markierungen.",
    ["Umbral Constellation"]="Du bist in einer Verbindung zwischen Sternen gelandet. Nimm einen Weg um die Linie herum.",
    ["Directive: Whirlwind"]="Ein Guardian ist durch deine Bahn gelaufen. Weich seitlich in die nächste freie Spur aus.",
    ["Directive: Bulwark"]="Du hast eine Guardian-Barriere berührt. Lauf um das Ende der Barriere herum."
}
local function learningReason(name,detail)
    return tr(detail,learningReasons[name] or detail)
end
local function font(parent,size,text)
    local f=parent:CreateFontString(nil,"OVERLAY")
    EL.Theme.Font(f,size,true);f:SetText(text or "");return f
end
local function place(f,point,parent,x,y) f:SetPoint(point,parent,point,x,y) end
local function rect(parent,layer,r,g,b,a)
    local f=parent:CreateTexture(nil,layer);f:SetColorTexture(r,g,b,a);f:Hide();return f
end
local function seed(self,repeatRun)
    if repeatRun and self.arSeed then return self.arSeed end
    if self.azSeedOverride then
        self.azSeedOverride=nil
        return math.max(1,math.min(2147483646,math.floor(tonumber(self.seedBox:GetText()) or 1)))
    end
    self.arRng=((self.arRng or (math.floor(GetTime()*1000)+time())%2147483645+1)*48271)%2147483647
    self.seedBox:SetText(tostring(self.arRng))
    return self.arRng
end
local function button(f,text,x,y,w,fn,point)
    local b=UI.CreateButton(f,text,w,27,fn)
    b:SetPoint(point or "BOTTOMLEFT",f,point or "BOTTOMLEFT",x,y)
    return b
end
local phaseNames={"Lockdown","Meltdown","Totality"}
local function make(self)
    local f=CreateFrame("Frame",nil,self.viewport)
    f:SetFrameLevel(self.input.frame:GetFrameLevel()+5)
    f:EnableMouse(false);f:SetClipsChildren(true)
    -- The world fills the viewport. HUD frames float over it and do not
    -- shrink the camera's projection canvas or take over mouse drags.
    local board=CreateFrame("Frame",nil,f)
    board:EnableMouse(false);board:SetAllPoints(f);board:SetClipsChildren(true)
    local fill=rect(board,"BACKGROUND",.026,.041,.052,1);fill:SetAllPoints(board);fill:Show()
    local h=CreateFrame("Frame",nil,f)
    h:SetAllPoints(f);h:EnableMouse(false);h:SetFrameLevel(f:GetFrameLevel()+32)
    local title=font(h,19);place(title,"TOP",h,0,-12)
    local status=font(h,12);place(status,"TOP",h,0,-39)
    local action=font(h,15);place(action,"BOTTOM",h,0,66)
    local detail=font(h,11);place(detail,"BOTTOM",h,0,46)
    local g={frame=f,hud=h,title=title,status=status,action=action,detail=detail,board=board}
    g.card=EL.MakeWorldcoreFightCard(self,h,{
        explain=function()
            local s=self.arFight and self.arFight.state
            if not s or s.result then return end
            self:Modal(g.card.title:GetText())
            self.modalBody:SetText(g.card.action:GetText().."\n\n"..g.card.situation:GetText().."\n\n"..g.card.next:GetText())
            self:ModalButton(tr("Back to fight","Zurück zum Kampf"),22,216,240,function() self:CloseModal() end)
        end,
        defend=function() if self.arFight and not self.arPaused then self.arFight:Defensive() end end,
        retry=function() self:Start(true) end})
    g.playerReadout=font(h,15);place(g.playerReadout,"TOP",h,0,-18)
    local cast=CreateFrame("Frame",nil,h)
    cast:SetSize(414,31);cast:SetPoint("TOP",g.card.panel,"BOTTOM",0,-7)
    cast:SetFrameLevel(h:GetFrameLevel()+3);cast:EnableMouse(false)
    EL.Theme.Panel(cast,EL.Theme.colors.shell)
    local castTrack=rect(cast,"BACKGROUND",.12,.16,.22,.85)
    castTrack:SetPoint("TOPLEFT",cast,"TOPLEFT",2,-2);castTrack:SetSize(410,27);castTrack:Show()
    local castFill=rect(cast,"ARTWORK",.28,.63,.94,.96)
    castFill:SetPoint("BOTTOMLEFT",cast,"BOTTOMLEFT",2,2);castFill:SetHeight(3)
    g.cast=cast;g.castFill=castFill
    g.castName=font(cast,13);place(g.castName,"TOPLEFT",cast,8,-4)
    g.castTime=font(cast,12);place(g.castTime,"TOPRIGHT",cast,-8,-4)
    cast:Hide()
    local pop=CreateFrame("Frame",nil,h)
    pop:SetFrameLevel(h:GetFrameLevel()+16);pop:SetSize(338,120);pop:SetPoint("CENTER",h,"CENTER",0,10)
    EL.Theme.Panel(pop,EL.Theme.colors.shell)
    pop:EnableMouse(true)
    g.question=font(pop,17);place(g.question,"TOP",pop,0,-16)
    g.result=font(pop,12);g.result:SetWidth(310);place(g.result,"TOP",pop,0,-43)
    g.redo=button(pop,tr("Redo puzzle","Puzzle wiederholen"),15,13,150,function() self:ArchaedasRedo() end)
    g.cont=button(pop,tr("Continue","Weiter"),173,13,150,function() self:ArchaedasContinue() end)
    g.practice=button(pop,tr("Practice last Lockdown","Letztes Lockdown üben"),15,45,308,function()
        local seed=self.arFight and self.arFight.state.lastNetworkSeed
        if not seed then return end
        self:SelectDrill(1)
        self.arSeed=seed
        self:Start(true)
    end)
    g.practice:Hide()
    g.popup=pop
    local dock=CreateFrame("Frame",nil,h)
    dock:SetHeight(33);dock:EnableMouse(false)
    g.dock=dock
    g.host=button(dock,tr("Host","Hosten"),16,9,92,function() self:ArchaedasLobby(true) end)
    g.join=button(dock,tr("Join","Beitreten"),112,9,110,function() self:ArchaedasLobby(false) end)
    g.launch=button(dock,tr("Start together","Gemeinsam starten"),226,9,168,function()
        if self.arGroup then
            local ok,reason=self.arGroup:Start(seed(self,false))
            self.arNotice=not ok and why(reason) or nil
            if ok and self.options.fullscreen then self:SetMenuVisible(false) end
        end
    end)
    g.leave=button(dock,tr("Leave","Verlassen"),398,9,90,function()
        if self.arGroup then self.arGroup:Leave();self.arGroup=nil end
    end)
    g.shot=button(dock,tr("Shoot / F","Schuss / F"),16,9,88,function() self:UseSelectedAbility() end)
    g.use=button(dock,"Kick [T]",108,9,112,function() self:ArchaedasKick() end)
    g.retry=button(dock,tr("Retry","Wiederholen"),224,9,86,function() self:Start(true) end)
    g.mainframe=button(dock,"Mainframe",-106,9,85,function() self:Start(false,"mainframe") end,"BOTTOMRIGHT")
    g.totality=button(dock,"Totality",-16,9,85,function() self:Start(false,"totality") end,"BOTTOMRIGHT")
    g.music=button(dock,"",-16,41,108,function()
        self.options.archaedasMusic=not self.options.archaedasMusic
        self:SaveOptions()
        if not self.options.archaedasMusic then arMusic(self,false) end
    end,"BOTTOMRIGHT")
    f:Hide()
    return g
end
local function resetViewing(self)
    self.camera.yaw,self.camera.pitch,self.camera.distance=math.pi/2,.48,40
    self.camera.renderYaw,self.camera.targetX,self.camera.targetY=nil,nil,nil
    self.arAvatar,self.arGroupAvatar=nil,nil
end
function UI:ArchaedasLobby(host)
    if InCombatLockdown() then return end
    local sync,reason=EL.ArchaedasSync.Get()
    if not sync then self.arNotice=reason or "Group messaging unavailable";return end
    self.arGroup=sync
    local ok,err
    if host then ok,err=sync:Host(seed(self,false)) else ok,err=sync:Join() end
    self.arNotice=not ok and (why(err) or err) or nil
    if ok then
        resetViewing(self)
        if self.options.fullscreen then self:SetMenuVisible(false) end
        self.input:Acquire()
    end
end
function UI:ArchaedasRedo()
    if self.arMode==2 and self.arGroup then
        local v=self.arGroup:View()
        self.arGroup:Redo(v.snapshot and v.snapshot.seed)
    elseif self.arMode==3 and self.arFight then
        if self.arFight.state.result then self:Start(true) end
    elseif self.arSeed then self.arAvatar=nil;self.arPuzzle=P.New(self.arSeed,5,1) end
    self.arDismiss=nil
end
function UI:ArchaedasContinue()
    if self.arMode==3 and self.arFight then
        if self.arFight.state.result then self.arDismiss=self.arFight.state end
    else
        local v=self.arGroup and self.arGroup:View()
        self.arDismiss=v and v.snapshot or self.arPuzzle and self.arPuzzle:Snapshot()
    end
end
local function clear(self)
    arMusic(self,false)
    if self.arGroup then self.arGroup:Leave();self.arGroup=nil end
    self.arPuzzle,self.arFight,self.arDismiss,self.arNotice,self.arPaused=nil,nil,nil,nil,nil
    self.arAvatar,self.arGroupAvatar,self.arGroupMoving=nil,nil,nil
end
local selectEncounter=UI.SelectEncounter
function UI:SelectEncounter(id)
    if id~="archaedas" then
        clear(self)
        if self.arBoard then
            if self.arBoard.scene then self.arBoard.scene:Hide() end
            self.arBoard.frame:Hide()
        end
    end
    if id=="archaedas" and not (self.arPuzzle or self.arGroup) then self.arMode=3 end
    return selectEncounter(self,id)
end
local selectDrill=UI.SelectDrill
function UI:SelectDrill(i)
    if not selected(self) then return selectDrill(self,i) end
    clear(self)
    self.arMode=i
    resetViewing(self)
    self:UpdateControls()
end
local controls=UI.UpdateControls
function UI:UpdateControls()
    controls(self)
    if not selected(self) or not self.encounterButton then
        if self.drillOptionsButton then self.drillOptionsButton:SetText(EL.L["Drill options"]) end
        return
    end
    if self.drillOptionsButton then
        self.drillOptionsButton:SetText(tr("Practice setup","Übungen"))
        self.drillOptionsButton:Show()
        self.highscoresButton:SetSize(105,26)
    end
    self.encounterButton:SetText("Echo of Archaedas")
    self.encounterSubtitle:SetText("The Worldcore / Heroic")
    self.drillLabel:SetText(tr("Rehearsal","Training"))
    for i,label in ipairs({tr("Solo puzzle","Solo-Puzzle"),tr("Group puzzle","Gruppen-Puzzle"),tr("Full pull","Ganzer Pull")}) do
        self.loopButtons[i]:SetText(label);self.loopButtons[i]:Show()
        self.loopButtons[i]:Selected((self.arMode or 3)==i)
    end
    self.pauseButton:SetText(tr("Pause","Pause"))
    self.reviveButton:SetText(tr("Restart","Neustart"))
    self.abilityButton:SetText(tr("Shoot / F","Schuss / F"))
end
function UI:ShowArchaedasPractice()
    if self.labRun then return self:LabSetup() end
    if not selected(self) or InCombatLockdown() then return end
    self:Modal(tr("Echo of Archaedas: Practice","Echo of Archaedas: Übung wählen"))
    self.modal:SetHeight(432);self.modalBody:SetHeight(72)
    self.modalBody:SetText(tr(
        "Pick a start. Walk over cores during Intermission. The optional 12-player solo drill models two links per marked player. The exact PTR links are uncertain.",
        "Wähle den Einstieg. Lauf in der Intermission über Kerne. Im 12er-Solotraining hat jeder Markierte zwei Linien. Die genaue Verteilung auf dem PTR ist offen."))
    local choices={
        {tr("Full pull","Ganzer Pull"),"pull"},
        {tr("Apparatus: interrupt and Eclipse","Apparat: Kick und Eclipse"),"apparatus"},
        {tr("Intermission: adds and console","Intermission: Adds und Konsole"),"mainframe"},
        {"Totality","totality"},
        {tr("Corrupted Mass: stagger landings","Corrupted Mass: Landungen staffeln"),"mass"},
        {tr("Solo Lockdown puzzle","Lockdown: Solo-Puzzle"),nil,1},
        {tr("Group Lockdown puzzle","Lockdown: Gruppen-Puzzle"),nil,2},
        {tr("12-player pull / 6-person ring","12er-Pull / Sechserring"),"ring"},
    }
    self:ModalButton(tr("Back to Worldcore bosses","Zurück zu den Worldcore-Bossen"),22,342,286,
        function() self:ShowEncounters("worldcore") end)
    for i,choice in ipairs(choices) do
        self:ModalButton(choice[1],22+((i-1)%2)*298,156+math.floor((i-1)/2)*41,286,function()
            self:SelectDrill(choice[3] or 3)
            if choice[3]==2 then
                self:CloseModal()
                if self.options.fullscreen then self:SetMenuVisible(false) end
            else self:Start(false,choice[2]) end
        end)
    end
end
local drillOptions=UI.ShowTrainingTools
function UI:ShowTrainingTools()
    if selected(self) then return self:ShowArchaedasPractice() end
    return drillOptions(self)
end
function UI:ArchaedasKick()
    if not selected(self) or not self.arFight or self.arPaused or InCombatLockdown()
        or not self.input:GameplayAllowed() or self.arFight.state.result then return end
    return self.arFight:Use()
end
local start=UI.Start
function UI:Start(repeatRun,checkpoint)
    if not selected(self) then return start(self,repeatRun) end
    if InCombatLockdown() then self:Hide();return end
    if self.selectingEncounter then self:ShowEncounters();return end
    self:CloseModal()
    self.seedBox:ClearFocus()
    self.arMode=self.arMode or 3
    if self.arMode==2 then return end
    if self.options.fullscreen then self:SetMenuVisible(false) end
    clear(self)
    resetViewing(self)
    self.arSeed=seed(self,repeatRun)
    if self.arMode==3 then
        self.arCheckpoint=checkpoint or (repeatRun and self.arCheckpoint) or "pull"
        self.arFight=EL.ArchaedasFight.New(self.arSeed,self.arCheckpoint)
        self.camera.yaw=self.arFight.state.player.yaw
    else self.arPuzzle=P.New(self.arSeed,5,1) end
    self.input:Acquire()
end
local onHide=UI.OnHide
function UI:OnHide()
    clear(self)
    if self.arBoard then
        if self.arBoard.scene then self.arBoard.scene:Hide() end
        self.arBoard.frame:Hide()
    end
    onHide(self)
end
local escape=UI.HandleEscape
function UI:HandleEscape()
    local running=self.arFight or self.arPuzzle or self.arGroup
    if selected(self) and running and self.options.fullscreen and not self.aiming and
        not self.selectingEncounter and not (self.modal and self.modal:IsShown()) then
        self:SetMenuVisible(not self.menuVisible)
    else escape(self) end
end
local pause=UI.TogglePause
function UI:TogglePause()
    if selected(self) then if self.arMode~=2 then self.input:Clear();self.arPaused=not self.arPaused end
    else pause(self) end
end
local revive=UI.Revive
function UI:Revive() if selected(self) then self:Start(true) else revive(self) end end
local ability=UI.UseSelectedAbility
function UI:UseSelectedAbility()
    if not selected(self) then return ability(self) end
    if self.arFight and not self.arPaused and not (self.modal and self.modal:IsShown()) then self.arFight:Damage() end
end
local help=UI.ShowHelp
function UI:ShowHelp()
    if not selected(self) then return help(self) end
    if self.labRun then return self:LabSetup() end
    self:Modal("Echo of Archaedas / Heroic")
    self.modalBody:SetText(tr(
        "Move, turn, jump, orbit and zoom as in Azhemoth. Spread the blue Lockdown circles. In a group of five, four links mean center and three mean corner. Form a square without crossings. In the 12-player solo drill, six marked players form a six-player ring with two links each.\n\nGroup puzzle. Open the same drill. The leader hosts and the others click Join. NPCs fill gaps. With 6–10 players you get two groups of five. These training layouts are provisional.\n\nFull pull. Attack with F in range. Interrupt the Apparatus. Run over Mainframe components.",
        "Bewegung und Kamera wie bei Azhemoth. Verteilt die blauen Lockdown-Kreise. Im Fünfernetz bedeuten vier Linien Mitte und drei Linien Ecke. Bildet ein Quadrat ohne Kreuzungen. Im 12er-Solotraining bilden sechs Markierte mit je zwei Linien einen Sechserring.\n\nGruppen-Puzzle. Öffnet denselben Drill. Die Gruppenleitung hostet, alle anderen klicken Beitreten. NPCs füllen Lücken. Mit 6–10 Spielern übt ihr in zwei Fünfernetzen. Diese Übungsvarianten sind vorläufig.\n\nGanzer Pull. Greif in Reichweite mit F an. Unterbrich den Apparat. Lauf über Mainframe-Komponenten."))
end
local function draw(self,g,p,s,slot,view)
    local W,H=g.board:GetWidth(),g.board:GetHeight()
    if W<40 or H<40 then return end
    if not g.scene then g.scene=EL.ArchaedasScene.New(g.board) end
    local native=s
    if not native then
        local own=p and p.nodes[slot]
        local avatar=own
        if own and self.arGroupAvatar then
            local a=self.arGroupAvatar
            avatar={x=own.x,y=own.y,yaw=a.yaw,displayYaw=a.displayYaw,z=a.z,moving=a.moving}
        end
        native={player=avatar or {x=0,y=-.20,z=0,yaw=math.pi/2},puzzle=p,eclipse=-1,time=GetTime()}
    end
    local kickCast=s and self.arFight:InterruptCast()
    g.inScene=g.scene:Draw(native,self.camera,slot,self.arPaused or native.coopFrozen or self.modal and self.modal:IsShown()
        or self.options.fullscreen and self.menuVisible or s and s.result or p and p.result,kickCast)
    if not g.inScene then g.scene:Hide() end
    local showFlow=self.arMode==3 and s~=nil
    local card=g.card
    local modal=self.modal and self.modal:IsShown()
    g.cast:Hide()
    local showCard=showFlow and not modal
    g.title:SetShown(not showFlow);g.action:SetShown(not showFlow);g.detail:SetShown(not showFlow)
    g.status:SetShown(not showFlow)
    card.panel:SetShown(showCard);card.boss:SetShown(showCard)
    g.playerReadout:SetShown(showCard)
    card.feedback:Hide()
    card.button:SetShown(showCard and not s.result)
    card.personal:SetShown(showCard and not s.result)
    card.retry:SetShown(showCard and s.result=="failed")
    if showFlow then
        local hp=math.max(0,math.min(100,s.bossHealth or 100))
        card.fill:SetWidth(math.max(1,326*hp/100));card.fill:SetShown(hp>0)
        if s.bossHidden then card.fill:SetColorTexture(.16,.42,.71,.98)
        else card.fill:SetColorTexture(.71,.22,.11,.98) end
        card.hp:SetText(("Echo of Archaedas  %.1f%%"):format(hp)..(s.bossHidden and tr("  /  Offline","  /  Offline") or ""))
        g.playerReadout:SetText(("%s  |  %d%% HP"):format(tr("Your HP","Deine HP"),math.ceil(s.health or 100)))
        local cd=math.max(0,(s.defensiveReady or 0)-s.time)
        card.personal:SetText(cd>0 and ("Personal / %ds"):format(math.ceil(cd)) or "Personal")
        local key=self.input:BindingLabel("kick")
        g.use:SetText(("Kick [%s]"):format(key))
        local spell=not s.result and kickCast
        if not spell and not s.result then
            local telegraph=s.forging or s.verdictTarget
            if telegraph and telegraph.ends>s.time then
                local forging=s.forging~=nil
                spell={name=forging and "Forging Strike" or "Eclipsed Verdict",
                    start=telegraph.ends-(forging and 2.58 or 3.52),ends=telegraph.ends,
                    remaining=telegraph.ends-s.time,boss=true,inRange=true}
            end
        end
        if spell and showCard then
            local progress=math.max(0,math.min(1,(s.time-spell.start)/math.max(.001,spell.ends-spell.start)))
            g.castFill:SetWidth(math.max(1,410*progress));g.castFill:Show()
            local kickCD=math.max(0,(s.nextUse or 0)-s.time)
            local ready=spell.inRange and spell.interruptible and kickCD<=0
            g.castFill:SetColorTexture(ready and .93 or .31,ready and .60 or .48,ready and .26 or .66,1)
            g.castName:SetText(spell.name..(spell.assigned and tr("  /  YOUR KICK","  /  DEIN KICK") or ""))
            local hint=not spell.inRange and tr("Out of range","Außer Reichweite")
                or not spell.interruptible and tr("Not interruptible","Nicht kickbar")
                or kickCD>0 and ("Kick %.1fs"):format(kickCD) or ("Kick [%s]"):format(key)
            g.castTime:SetText(("%.1fs  /  %s"):format(spell.remaining,hint))
            g.cast:Show()
        end
    end
    local title,status,action,detail="Echo of Archaedas",tr("Choose a drill, then start.","Drill auswählen und starten."),"",""
    local pop,summary=nil,nil
    if p then
        local own=p.nodes[slot]
        title=p.phase=="spread" and "Lockdown" or "Lockdown Network"
        status=tr("Time","Zeit")..(" %.1fs  /  "):format(p.remaining)
            ..(p.phase=="spread" and tr("Spread the marks","Kreise auseinander") or (p.crossingCount or 0)..tr(" crossings"," Kreuzungen"))
        if own then status=status..(" | %s %d"):format(tr("You","Du"),slot) end
        if p.count==10 and own then
            status=status..(" | %s %d/2"):format(tr("Network","Netz"),own.wheel)
        end
        if p.phase=="spread" then
            action=tr("You are marked. Spread your circle before the blast.","Du bist markiert. Trag deinen Kreis von den anderen weg.")
            detail=tr("6 seconds / 8-yard knockback. No overlapping circles at detonation.","6 Sekunden / 8 Meter Rückstoß. Keine Kreise überlappen lassen.")
        elseif own then
            local hub=own.degree==4
            action=hub and tr("Four beams: move to the middle.","Vier Linien: Geh in die Mitte.")
                or tr("Three beams: take an outside corner.","Drei Linien: Such deine Ecke außen.")
            if not p.result and EL.ArchaedasPuzzle.PersonalCrossings(p,slot)==0 then
                action=tr("Your links are clear. Give the others room.","Deine Linien sind frei. Gib den anderen Platz.")
            end
            local rim={}
            for _,e in ipairs(p.edges or {}) do
                local other=e.a==slot and e.b or e.b==slot and e.a
                if other and p.nodes[other].degree==3 then rim[#rim+1]=other end
            end
            if not hub and #rim==2 then
                detail=tr("Your corner neighbours: %d and %d. Pink = crossing.","Deine Eck-Nachbarn: %d und %d. Pink = Kreuzung."):format(rim[1],rim[2])
            else
                detail=tr("Blue is clear. Pink crosses another beam. Every crossing must disappear.","Blau ist frei. Pink kreuzt eine andere Linie. Löse alle Kreuzungen.")
            end
        end
        local result=p.result
        if result and p~=self.arDismiss then
            pop=tr("Want to redo the puzzle?","Puzzle nochmal üben?")
            local overlap=p.reason=="overlap"
            summary=result=="solved" and tr("Network dissolved. Unauthorized Access.","Netz gelöst. Unauthorized Access.")
                or overlap and tr("The circles overlapped at detonation.","Die Kreise überlappten bei der Explosion.")
                or tr("The network still has crossed beams.","Im Netz kreuzen sich noch Linien.")
        end
    elseif s then
        title="Echo of Archaedas / "..tostring(s.mechanic or "Heroic")
        action,detail=s.action or "",s.detail or ""
        local coach=EL.ArchaedasCoach
        local de=GetLocale and GetLocale()=="deDE"
        local cname,ca,cd,risk=coach.Read(s,de)
        title=cname or s.mechanic or "Echo of Archaedas"
        action,detail=ca or action,cd or detail
        if not risk and s.mechanic=="Corrupted Mass" then
            local n=s.recommendedMass and s.recommendedMass.order or s.soakIndex
            if s.soakStatus=="holding" then
                action=tr("STAY IN: you are pulling Mass %d down faster.","DRINBLEIBEN: Du ziehst Mass %d schneller runter."):format(n)
                detail=tr("Step out after impact. Let healers clear Corruption before pulling the next one.",
                    "Nach dem Einschlag raus. Warte vor dem nächsten Mass, bis Corruption weggeheilt ist.")
            elseif s.soakStatus=="wrong_order" or s.soakStatus=="overlap" then
                action=tr("STEP OUT: leave the other Masses alone.","RAUS: Lass die anderen Massen in Ruhe.")
                detail=tr("If Corruption is still up, the next landing does triple damage to the raid.",
                    "Solange Corruption aktiv ist, trifft der nächste Einschlag den Raid dreifach.")
            elseif s.soakStatus=="wait" or s.soakStatus=="landed" then
                action=tr("WAIT OUTSIDE: heal off Corruption first.","DRAUSSEN WARTEN: Erst Corruption wegheilen lassen.")
                detail=tr("Standing in another circle now speeds it up. Wait for the next circle to light up.",
                    "Im nächsten Kreis würdest du die Landung beschleunigen. Warte, bis er wieder aufleuchtet.")
            elseif s.soakStatus=="eclipsed" then
                action=tr("Stay in the light. Don't chase this Mass inside.","Bleib im Hellen. Lauf diesem Mass nicht in die Eclipse hinterher.")
            elseif s.soakStatus=="out" and n and n<=4 then
                action=tr("SOAK NOW: step into circle %d only.","JETZT SOAKEN: Lauf nur in Kreis %d."):format(n)
                detail=tr("Under it = falls faster. Leave the other Masses high so the raid can recover between hits.",
                    "Darunter = fällt schneller. Lass die anderen oben, damit der Raid sich zwischen Treffern erholt.")
            end
        end
        if not risk and not s.result and not s.liveNetwork and not s.lockdownEnds and not s.crossAdvice then
            if kickCast and kickCast.shield and (kickCast.assigned or kickCast.onPlayer)
                and s.mechanic~="Extermination Beam" and s.mechanic~="Forging Strike / Replication Circuit" then
                title=kickCast.onPlayer and tr("Containment / tether on you","Containment / Tether auf dir") or "Containment Apparatus"
                action=s.protected and tr("Get in range and kick from the dark side to pull the orb.",
                    "Geh in Reichweite und kick von der dunklen Seite, um den Orb zu ziehen.") or
                    tr("Stay on your side. A player with Access should kick from inside.",
                    "Bleib auf deiner Seite. Ein Spieler mit Access kickt von drinnen.")
                detail=tr("The orb follows the kicker. Crossing into the Eclipse removes its shield.",
                    "Der Orb folgt dem Kicker. Erst in der Eclipse verliert er seinen Schild.")
            elseif s.mechanic=="The Titans' Will" or s.mechanic=="Reverberating Slams" then
                for _,a in ipairs(s.adds) do
                    if a.kind=="warder" and a.hp>0 then
                        title="Worldcore Warder / Titanic Resonance"
                        action=tr("Hit the Warder once the off-tank pulls it away from the boss.",
                            "Greif den Warder an, sobald der Offtank ihn vom Boss wegzieht.")
                        detail=tr("Light raises energy, dark lowers it. The off-tank avoids 0 (explosion) and 100 (enrage).",
                            "Licht erhöht die Energie, Dunkel senkt sie. Offtank vermeidet 0 (Explosion) und 100 (Enrage).")
                        break
                    end
                end
            end
        end
        local badge=s.lockdownEnds and tr("ON YOU","AUF DIR")
            or s.liveNetwork and s.liveNetwork.ring and tr("SIX-PLAYER RING","SECHSERRING")
            or s.liveNetwork and tr("YOUR NETWORK","DEIN NETZ")
            or s.cosmos and s.cosmos.own and tr("ON YOU","AUF DIR")
            or (s.mechanic=="Forging Strike" or s.mechanic=="Eclipsed Verdict") and tr("ON TANK","AUF TANK")
            or (s.npcLockdown or s.cosmos and not s.cosmos.own) and tr("ON ALLIES","AUF MITSPIELERN")
            or nil
        local timer=phaseNames[s.phase] or phaseNames[1]
        if s.phase==2 and s.console then timer=timer..(" %d/%d"):format(s.console.counter,s.console.goal) end
        if risk then timer=timer.."  /  "..tr("CRITICAL OVERLAP","KRITISCHE ÜBERLAPPUNG")
        elseif badge then timer=timer.."  /  "..badge end
        if not s.result and s.mechanicEnds and s.mechanicEnds>s.time and s.mechanicEnds-s.time<27 then
            timer=timer..("  /  %.1f s"):format(s.mechanicEnds-s.time)
        end
        if s.practiceTail then timer=timer.."  /  "..tr("Practice finish","Trainingsende") end
        if self.arPaused then timer=timer.."  /  "..tr("Paused","Pausiert") end
        local next=not s.result and coach.Next(s,de)
        local defensive=not s.result and (s.defensiveReady or 0)<=s.time
            and ((s.phase==2 and (s.reforming or s.console and s.console.counter>=13))
                or risk and (s.health<65 or risk=="eclipseMass"))
        if defensive then detail=detail.." "..tr("Personal is ready.","Personal ist bereit.") end
        card.timer:SetText(timer)
        card.timer:SetTextColor(risk and 1 or badge and 1 or .60,risk and .39 or badge and .70 or .84,risk and .31 or badge and .38 or 1)
        card.title:SetText(title)
        card.action:SetText(action)
        local mistake=s.lastMistake
        local recent=mistake and s.time-mistake.time<4
        if recent and not s.result and not risk and not de then detail=mistake.detail end
        card.situation:SetHeight(s.result and 66 or 40)
        card.situation:SetText(not g.inScene and tr("3D view unavailable. Close and reopen training.","3D-Ansicht nicht verfügbar. Öffne das Training neu.") or detail)
        card.next:SetText(next and (tr("Next: ","Danach: ")..next) or "")
        if risk then card.next:SetTextColor(1,.66,.42) else card.next:SetTextColor(.65,.82,1) end
        if showCard and not s.result then
            local feedback
            local kick=s.interruptFeedback
            local failedKick
            if recent then
                feedback=(mistake.recovered and tr("Recovery: %s. Keep going.","Gerettet: %s. Weiterspielen.")
                    or tr("Missed: %s. Keep going.","Fehler: %s. Weiterspielen.")):format(mistake.name)
                failedKick=true
            elseif kick and s.time-kick.time<2.1 then
                local hints={
                    interrupted=tr("Interrupted / Apparatus follows you","Unterbrochen / Apparat folgt dir"),
                    no_cast=tr("Nothing to interrupt yet","Noch kein Cast zum Kicken"),
                    out_of_range=tr("Move closer to the Apparatus","Geh näher an den Apparat"),
                    immune=tr("Apparatus is immune right now","Der Apparat ist gerade immun"),
                    cooldown=tr("Kick is on cooldown","Kick ist noch auf Abklingzeit"),
                    stunned=tr("You are stunned","Du bist betäubt"),
                }
                feedback=hints[kick.result];failedKick=kick.result~="interrupted"
                if kick.redirect=="stays_in_light" then
                    feedback=tr("Interrupted, but the shield stays. Kick from the dark side.","Unterbrochen, aber der Schild bleibt. Kick von der dunklen Seite.")
                    failedKick=true
                elseif kick.redirect=="into_eclipse" then
                    feedback=tr("Tether is yours. Stay dark until the shield drops.",
                        "Tether auf dir. Bleib dunkel, bis der Schild fällt.")
                elseif kick.result=="interrupted" then
                    feedback=tr("Interrupted / Barrage stopped","Unterbrochen / Barrage gestoppt")
                end
            elseif s.crossOverlap and s.time-s.crossOverlap.time<2.1 then
                feedback=tr("VOID CONVULSIONS: %d close crossings","VOID CONVULSIONS: %d Übertritte kurz nacheinander"):format(s.crossOverlap.burst)
                failedKick=true
            elseif s.phase==3 and s.massWaiting then
                feedback=tr("CORRUPTION / Heal absorb: %.1f s","CORRUPTION / Heilungsabsorb: %.1f s"):format(s.massHealRemaining)
                failedKick=true
            elseif s.soakStatus=="holding" and s.playerSoak then
                feedback=tr("SOAKING / Landing in ~%.1f s","SOAK AKTIV / Landung in ca. %.1f s"):format(s.playerSoak.eta or 0)
            elseif s.networkClearedAt and s.time-s.networkClearedAt<4 then feedback=tr("Network solved / Unauthorized Access","Netz gelöst / Unauthorized Access")
            else
                for _,trip in ipairs(s.componentThrows or {}) do
                    if trip.own and s.time-trip.time<1.6 then
                        feedback=tr("Core sent to the Mainframe","Kern an den Mainframe geschickt")
                        break
                    end
                end
            end
            if feedback then
                card.feedback:SetText(feedback)
                if failedKick then card.feedback:SetTextColor(1,.70,.38) else card.feedback:SetTextColor(.57,.95,.73) end
                card.feedback:Show()
            end
        end
        if s.result and s~=self.arDismiss then
            local won=s.result=="won"
            pop=won and tr("Pull complete","Pull geschafft") or tr("Raid wipe","Raid-Wipe")
            summary=(s.reason and (s.reason.."\n"..(s.reasonDetail or "")) or action)
            if (s.recoveries or 0)>0 then
                summary=summary.."\n"..tr("Training recoveries: %d","Rettungen im Training: %d"):format(s.recoveries)
            end
            if won and not s.victoryPlayed then
                s.victoryPlayed=true
                if EL.PlayEncounterVictory then EL.PlayEncounterVictory() end
            end
        end
    elseif view then
        status=(view.role=="host" and tr("Host","Host") or tr("Group","Gruppe"))..("  /  %d"):format(view.joined or 0)
        action=self.arNotice or why(view.reason) or (view.phase=="lobby" and tr("Waiting for players to join.","Warte auf Mitspieler.") or tr("Open the drill on all clients.","Öffnet den Drill auf allen Clients."))
        detail=view.redoRequested and tr("A player requested a redo.","Ein Mitspieler möchte wiederholen.") or
            tr("The leader starts the synchronized round.","Die Gruppenleitung startet die gemeinsame Runde.")
    elseif self.arMode==2 then
        action=tr("Group leader: Host. Everyone else: Join.","Gruppenleitung: Hosten. Alle anderen: Beitreten.")
        detail=self.arNotice or tr("2–10 players. NPCs fill gaps.","2–10 Spieler. NPCs füllen freie Plätze.")
    end
    if self.arPaused then status=status.." | "..tr("Paused","Pausiert") end
    if not g.inScene then detail=tr("3D view unavailable. Close and reopen training.","3D-Ansicht nicht verfügbar. Öffne das Training neu.") end
    g.title:SetText(title);g.status:SetText(status)
    g.action:SetText(action);g.detail:SetText(detail)
    local hudWidth=math.max(140,math.min(510,g.frame:GetWidth()-38))
    g.action:SetWidth(hudWidth);g.detail:SetWidth(hudWidth)
    g.dock:ClearAllPoints()
    local bottom=self.options.fullscreen and 82 or 0
    g.dock:SetPoint("BOTTOMLEFT",g.hud,"BOTTOMLEFT",0,bottom)
    g.dock:SetPoint("BOTTOMRIGHT",g.hud,"BOTTOMRIGHT",0,bottom)
    card.feedback:ClearAllPoints();place(card.feedback,"BOTTOM",g.hud,0,bottom+56)
    g.action:ClearAllPoints();place(g.action,"BOTTOM",g.hud,0,bottom+69)
    g.detail:ClearAllPoints();place(g.detail,"BOTTOM",g.hud,0,bottom+47)
    local recap=not p and s and s.result
    local retryNetwork=recap and s.lastNetworkSeed and pop
    g.popup:SetHeight(retryNetwork and 186 or recap and 160 or 120)
    g.practice:SetShown(not not retryNetwork)
    g.popup:SetShown(not not pop)
    g.question:SetText(pop or "");g.result:SetText(summary or "")
    g.redo:SetText(not p and s and s.result and tr("Retry segment","Abschnitt wiederholen") or tr("Redo puzzle","Puzzle wiederholen"))
    local group=self.arMode==2
    g.host:SetShown(group and (not view or view.phase=="idle" or view.phase=="lost"))
    g.join:SetShown(group and (not view or view.phase=="idle" or view.phase=="lost"))
    g.launch:SetShown(group and view and view.role=="host" and view.phase=="lobby")
    g.leave:SetShown(group and view and view.phase~="idle")
    local full=self.arMode==3
    g.shot:SetShown(full);g.use:SetShown(full);g.retry:SetShown(full)
    if full and g.melee~=(s and s.melee) then
        g.melee=s and s.melee
        g.shot:SetText(g.melee and tr("Strike","Angriff") or tr("Shoot / F","Schuss / F"))
    end
    g.mainframe:SetShown(full);g.totality:SetShown(full)
    g.music:SetShown(full)
    g.music:Selected(self.options.archaedasMusic)
    g.music:SetText(self.options.archaedasMusic and tr("Music: on","Musik: an") or tr("Music: off","Musik: aus"))
    g.mainframe:Selected(full and self.arCheckpoint=="mainframe")
    g.totality:Selected(full and self.arCheckpoint=="totality")
end
local update=UI.Update
function UI:Update(dt)
    if not selected(self) or self.selectingEncounter then
        if self.arGroup then self.arGroup:Tick(dt) end
        arMusic(self,false)
        if self.arBoard then
            if self.arBoard.scene then self.arBoard.scene:Hide() end
            self.arBoard.frame:Hide()
        end
        return update(self,dt)
    end
    if InCombatLockdown() then self:Hide();return end
    -- This update bypasses the Azhemoth overlay cleanup.
    if self.azGuide and (self.azGuide.panel:IsShown() or self.azGuide.boss:IsShown()) then
        self.azGuide.panel:Hide();self.azGuide.boss:Hide();self.azGuide.feedback:Hide()
    end
    local g=self.arBoard
    if not g then g=make(self);self.arBoard=g end
    g.frame:ClearAllPoints()
    g.frame:SetPoint("TOPLEFT",self.viewport,"TOPLEFT",self.options.fullscreen and self.menuVisible and 280 or 0,0)
    g.frame:SetPoint("BOTTOMRIGHT",self.viewport,"BOTTOMRIGHT",0,0)
    g.frame:Show()
    local s=self.arFight and self.arFight.state
    local v=self.arGroup and self.arGroup:View()
    local p=v and v.snapshot or self.arPuzzle and self.arPuzzle:Snapshot()
    local slot=v and v.slot or 1
    local modal=self.modal and self.modal:IsShown()
    local inMenu=self.options.fullscreen and self.menuVisible
    if not modal and not self.arPaused and not inMenu then
        local node=s and s.player or p and p.nodes[slot]
        local running=node and not (p and p.result or s and s.result)
        if running then
            local controls,interrupted=self.input:Sample()
            if interrupted then return end
            controls.strafe=(controls.strafe or 0)*(g.scene and g.scene.lateralInputSign or 1)
            local cameraActor=node
            if self.arGroup then
                self.arGroupAvatar=self.arGroupAvatar or {x=node.x,y=node.y,yaw=math.pi/2}
                cameraActor=self.arGroupAvatar
            end
            local oldYaw=cameraActor.yaw or math.pi/2
            if self.arFight then
                self:KeepWorldcoreCheckpoint(self.arFight)
                local prior=s.lastMistake
                self.arFight.learningStops=true
                self.arFight:Advance(dt,controls)
                if controls.shoot and prior==s.lastMistake then self.arFight:Damage() end
            else
                self.arAvatar=self.arAvatar or EL.Simulation.NewAvatar()
                if controls.jump then self.arAvatar._jumpQueued=true end
                local step=math.min(dt,.25)
                local a=cameraActor
                if self.arGroup then a.x,a.y=node.x,node.y end
                local vx,vy
                while step>1e-8 do
                    local slice=math.min(1/60,step)
                    vx,vy=EL.Simulation.MoveAvatar(self.arAvatar,a,controls,slice,7/.59,GetTime(),p.phase=="network" and .40 or 1,.94)
                    step=step-slice
                end
                if self.arGroup and vx then
                    local moving=math.abs(vx)+math.abs(vy)>1e-8
                    if moving or self.arGroupMoving then self.arGroup:Move(node.x+vx*.26,node.y+vy*.26) end
                    self.arGroupMoving=moving
                elseif self.arPuzzle then
                    self.arPuzzle:Advance(dt)
                end
            end
            if not self.input.buttons.LeftButton and not self.input.buttons.RightButton then
                local delta=((cameraActor.yaw or oldYaw)-oldYaw+math.pi)%(2*math.pi)-math.pi
                self.camera.yaw=(self.camera.yaw+delta)%(2*math.pi)
            end
        elseif self.input.mouse.active then self.input:Clear() end
    end
    if self.arGroup then
        self.arGroup:Tick(dt)
        v=self.arGroup:View()
    end
    p=v and v.snapshot or self.arPuzzle and self.arPuzzle:Snapshot()
    if s and not modal and not inMenu then
        local miss=s.lastMistake
        if s.result=="failed" then
            self:ExplainWorldcoreFailure(self.arFight,s,s.reason or tr("Raid wipe","Raid-Wipe"),
                s.reasonDetail or tr("The raid can no longer continue this attempt.","Die Gruppe kann diesen Versuch nicht fortsetzen."),true,9)
        elseif miss and miss.mechanical then
            self:ExplainWorldcoreFailure(self.arFight,miss,miss.name,learningReason(miss.name,miss.detail),false,
                miss.name=="Lockdown Network timeout" and 32 or 8)
        end
        modal=self.modal and self.modal:IsShown()
    end
    local live=s and not s.result and not self.arPaused and not modal and not inMenu
    if live and s.phase==3 and s.cue=="totality" and s.time-s.phaseAt<.6 and self.frame:IsShown() then
        EL.WorldcoreTrainingCue(self,s,"archaedasTotality",s.phaseAt)
    end
    arMusic(self,live)
    draw(self,g,p,s,v and v.slot or 1,v)
end

