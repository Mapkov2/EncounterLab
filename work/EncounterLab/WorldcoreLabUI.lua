local _,EL=...
local UI,M,W=EL.UI,EL.WorldcoreLab,EL.WorldcoreCoop
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function role(melee) return melee and tr("Melee DPS","Nahkampf") or tr("Ranged DPS","Fernkampf") end
local function name(id)
    return id=="xalatath" and tr("Xal'atath · Journal preview","Xal'atath · Journal-Vorschau") or W.names[W.index[id]]
end

-- Original movement cues. Times refer to the reviews, not the pull clock.
local cues={
    azhemoth={"37:48","06:14",
        "Leave a gap for returning crystals. Split the two large adds, take cover, then follow the boss into the gold for double damage.",
        "Lass eine Lücke für die Rückkehr der Kristalle. Trenn die großen Adds, such Deckung und folge dem Boss ins Gold für doppelten Schaden."},
    kethrezar={"41:08","11:07",
        "Intercept orbs opposite the tank. Leave the boss before your stacks expire. Keep the inside lane clear for the next side swap.",
        "Fang Orbs gegenüber vom Tank ab. Trag die Stapel vor Ablauf vom Boss weg. Lass innen Platz für den nächsten Seitenwechsel."},
    eccutus={"49:35","16:58",
        "Clear matrices before the sweep. Rotate beam duty. Steer the staff circle over the cluster while staying outside it yourself.",
        "Räum die Matrizen vor der Wand. Wechselt euch am Strahl ab. Lenkt den Stabkreis über die Gruppe von Matrizen und bleibt selbst draußen."},
    vixilath={"57:15","23:12",
        "Leave a lane to the cannons. Rotate ammo, interrupt Spit, stun Leap and step inside Aegis for Omega. Return for Titanshell.",
        "Lass den Weg zu den Kanonen frei. Wechsle Munition, kicke Spit, betäube bei Leap und geh für Omega in die Kuppel. Nutze danach Titanshell."},
    gemellus={"1:03:25","28:23",
        "Bait zones away from the return path. Kick to split the add, fight the copies near the boss and start well inside before the empowered knockback.",
        "Leg Flächen abseits des Rückwegs ab. Teile das Add per Kick, bekämpfe die Kopien am Boss und geh vor dem verstärkten Rückstoß weit nach innen."},
    oracle={"1:16:55","35:51",
        "Soak rifts first. Stagger your own soul interrupt. Take healing zones away from the adds and stay ahead of the rotating beam.",
        "Soake zuerst die Risse. Staffel deinen Seelen-Kick mit dem Raid. Trag Heilflächen von den Adds weg und bleib vor dem rotierenden Strahl."},
    archaedas={"1:23:49","42:46",
        "Full pull: 12 players, six per ring. Untangle, cross, then kick the Apparatus. Gather 15 cores and stagger the landings. The ending is estimated.",
        "Ganzer Pull: 12 Spieler, sechs pro Ring. Entwirren, wechseln, Apparat kicken. Sammelt 15 Kerne und staffelt die Landungen. Das Ende ist geschätzt."},
    xalatath={nil,"51:07",
        "Journal preview. Face your Nightmare, match Sun with Sun or Star with Star, then intercept fragments before the Maw. Positions and timing are estimates.",
        "Journal-Vorschau. Dreh dich zum Albtraum, paare Sonne mit Sonne oder Stern mit Stern und fang Fragmente vor dem Schlund ab. Orte und Zeiten sind geschätzt."}
}
-- Counters may be prefilled by a phase start. Report only this attempt.
local objectives={
    azhemoth={"shotCount","volley","Attacks %d   ·   Crystal volleys %d","Angriffe %d   ·   Kristallsalven %d"},
    kethrezar={"playerSoaks","leaks","Your soaks %d   ·   Orbs through %d","Deine Soaks %d   ·   Durchgelassene Orbs %d"},
    eccutus={"cleared","detonated","Matrices cleared %d   ·   Detonated %d","Matrizen geräumt %d   ·   Explodiert %d"},
    vixilath={"playerShotsByCannon","playerKicks","Your cannon shots %d   ·   Interrupts %d","Deine Kanonenschüsse %d   ·   Kicks %d"},
    gemellus={"kicks","shatterCount","Interrupts %d   ·   Constellations %d","Kicks %d   ·   Sternbilder %d"},
    oracle={"riftsClosed","blackHoles","Rifts closed %d   ·   Black holes %d","Risse geschlossen %d   ·   Schwarze Löcher %d"},
    archaedas={"networkClears","massSetsCleared","Networks solved %d   ·   Mass sets %d","Netze gelöst %d   ·   Mass-Serien %d"},
    xalatath={"clearedFears","intercepts","Nightmares cleared %d   ·   Intercepts %d","Albträume besiegt %d   ·   Fragmente abgefangen %d"}
}
-- Rounded event times from the recorded Heroic pulls. Never drive the fight
-- from a kill time. Raid DPS and the player can change the transitions.
local logs={
    azhemoth={"26GPx4n7ChL9K8Tp","12","Kill  6:06","Crystalline Sling   0:24   0:56   1:28\nDescent   2:41   5:44"},
    kethrezar={"68RWBjHrAbczP3VY","18","Kill  5:23","Domain   0:12   0:52   1:52   2:32   3:32\nPhantasmal Echoes   1:25   3:05"},
    eccutus={"26GPx4n7ChL9K8Tp","25","Kill  6:56","Titanic Matrices   0:18   2:48   5:21\nForge Order   1:55   4:28"},
    vixilath={"68RWBjHrAbczP3VY","33","Kill  6:23","Omega Beam   0:46   3:35\nRealmbreaker   1:59   4:42"},
    gemellus={"mzYRfPraFW94Xh2N","10","Kill  6:35","Proliferate   1:39   3:21   5:03\nCosmic Invaders  >  Leader of the Swarm  >  Two From One"},
    oracle={"mzYRfPraFW94Xh2N","21","Kill  7:08","Phantasmal Invocation   0:27   1:27   4:52   6:02\nCalamity   2:06"},
    archaedas={"wBr8V1pgPQd9y3Zk","24","Wipe  8:02  (34%)","Lockdown   0:12   1:15   2:18\nTotality   4:21      Eclipsed Verdict   4:40   5:10"}
}
local function drills(id)
    local spec=EL.WorldcoreSoloSpecs[id]
    if spec then return spec.checkpoints end
    local out={{"pull"}}
    if id=="kethrezar" then
        out[2]={"domain","A/B"};out[3]={"echo","Phantasmal Echoes"};out[4]={"final","30%"}
        out[5]={"final8",tr("30% / Eight-orb waves","30 % / Acht Orbs pro Welle")}
    elseif id=="archaedas" then
        out[1]={"ring"}
        out[2]={"apparatus",tr("Apparatus","Apparat")};out[3]={"mainframe",tr("Intermission","Zwischenphase")}
        out[4]={"totality","Totality"};out[5]={"mass","Corrupted Mass"};out[6]={"pull",tr("10 players / 5-person network","10 Spieler / Fünfernetz")}
    end
    return out
end
local variants={
    kethrezar={"pull8","Pull / 8 orbs","Pull / 8 Orbs"},
    eccutus={"pull4","Pull / 4 tethers","Pull / 4 Verbindungen"},
    vixilath={"pullOperator","Pull / Load and fire","Pull / Laden und feuern"},
    oracle={"pullPairs","Pull / Kick 2 + 2","Pull / Kick 2 + 2"},
}
local function launch(ui,plan,chapter)
    if InCombatLockdown() then ui:Hide();return end
    ui:SelectEncounter(plan.id)
    ui.labPlan=plan
    ui:Start(false,chapter)
end
function UI:ShowWorldcoreLab(id,plan)
    if InCombatLockdown() then self:Hide();return end
    if self.wcDuo then return self:ShowWorldcoreCoop() end
    local cue=cues[id]
    plan=plan or {id=id,melee=true}
    self:Modal(name(id).."  /  "..tr("Solo lab","Solo-Labor"))
    self.modalPage="labSetup"
    local refs=(cue[1] and "Maximum  "..cue[1].."     ·     " or "").."Whispyr  "..cue[2]
    self.modalBody:SetHeight(130)
    self.modalBody:SetText("|cffffcd73"..refs.."|r\n\n"..tr(cue[3],cue[4]).."\n\n"..
        tr("Hold your attack key. Melee needs contact with the boss or an add. Continuous mode saves mistakes for review without pausing.",
           "Halte die Angriffstaste. Im Nahkampf musst du Boss oder Add erreichen. Im Durchlauf werden Fehler für die Analyse vorgemerkt, ohne zu pausieren."))
    local function option(key,value,text,x,y,w)
        self:ModalButton(text,x,y,w,function()
            plan[key]=value
            self:ShowWorldcoreLab(id,plan)
        end):Selected((plan[key] or false)==value)
    end
    option("melee",true,role(true),22,197,158)
    option("melee",false,role(false),187,197,158)
    option("slow",true,"65%",357,197,122)
    option("slow",false,"100%",486,197,122)
    option("continuous",false,tr("Pause on mistakes","Lernstopps"),22,235,289)
    option("continuous",true,tr("Continuous","Durchlauf"),319,235,289)
    local entries=drills(id)
    local variant=variants[id]
    for i,entry in ipairs(entries) do
        local chapter=entry[1]
        local text=i==1 and tr("Full pull","Ganzer Pull") or entry[3] and entry[3]() or entry[2]
        local x=i==1 and 22 or 22+((i-2)%2)*297
        local y=i==1 and 286 or 324+math.floor((i-2)/2)*38
        self:ModalButton(text,x,y,i==1 and not variant and 586 or 289,function() launch(self,plan,chapter) end)
    end
    if variant then
        self:ModalButton(tr(variant[2],variant[3]),319,286,289,function() launch(self,plan,variant[1]) end)
    end
    local bottom=330+math.ceil((#entries-1)/2)*38
    self.modal:SetHeight(bottom+54)
    self:ModalButton(tr("Back to Worldcore","Zurück zu Worldcore"),22,bottom,238,function() self:ShowEncounters("worldcore") end)
    local log=logs[id]
    if log then
        self:ModalButton(tr("PTR pull","PTR-Pull"),319,bottom,289,function()
            self:Modal(name(id).."  /  PTR")
            self.modalPage="labReference"
            self.modal:SetHeight(310)
            self.modalBody:SetHeight(184)
            self.modalBody:SetText("Warcraft Logs   ·   Heroic   ·   "..log[1].."  #"..log[2].."\n\n|cffffcd73"..log[3]..
                "|r\n"..log[4].."\n\n"..tr("Times from one pull. Your phase changes and ending can differ.",
                "Zeiten ab Pull aus einem Versuch. Phasenwechsel und Ende können abweichen."))
            self:ModalButton(tr("Back to setup","Zurück zur Auswahl"),22,254,586,function() self:ShowWorldcoreLab(id,plan) end)
        end)
    end
end

function UI:LabSetup()
    local d=self.labRun
    local s=d.model.state
    self:ShowWorldcoreLab(d.id,{id=d.id,melee=s.melee or false,continuous=s.lab.continuous,slow=d.slow})
end
local function hideReach(ui)
    if ui.reachFX then
        for _,line in ipairs(ui.reachFX) do line:Hide() end
        ui.reachFX=nil
    end
end
function UI:EndWorldcoreLab()
    local ui=self
    hideReach(ui)
    if ui.labHud then ui.labHud:Hide() end
    if ui.labRun then
        if ui.worldcoreHistory and ui.worldcoreHistory.owner==ui.labRun.model then ui.worldcoreHistory=nil end
        if ui.arFight==ui.labRun.model then ui.arFight=nil end
        if ui.kethFight==ui.labRun.model then ui.kethFight=nil end
        if ui.wcSoloFight==ui.labRun.model then ui.wcSoloFight=nil end
        if ui.labRun.id=="azhemoth" and ui.labRun.model==ui.sim then
            ui.sim:Destroy();ui.sim,ui.rehearsal,ui.lastRunOptions=nil,nil,nil
        end
    end
    ui.labPlan,ui.labRun=nil,nil
end
local selectEncounter,selectDrill,onHide=UI.SelectEncounter,UI.SelectDrill,UI.OnHide
function UI:SelectEncounter(id)
    self:EndWorldcoreLab()
    return selectEncounter(self,id)
end
function UI:SelectDrill(index)
    if self.labRun and (self.labRun.id=="azhemoth" or self.labRun.id=="archaedas") then self:EndWorldcoreLab() end
    return selectDrill(self,index)
end
function UI:OnHide()
    self:EndWorldcoreLab()
    return onHide(self)
end
local start=UI.Start
function UI:Start(repeatRun,chapter)
    local plan=self.labPlan
    if not plan or self.wcDuo or self.selectingEncounter then return start(self,repeatRun,chapter) end
    start(self,repeatRun,chapter)
    if self.labPlan~=plan then return end
    local sim=self:WorldcoreModel(plan.id)
    if not sim or self.labRun and self.labRun.model==sim then return end
    local cfg=EL.WorldcoreSoloSpecs[plan.id]
    local fight=cfg and cfg.fight or plan.id=="archaedas" and EL.ArchaedasFight
        or plan.id=="azhemoth" and EL.Azhemoth or EL.KethrezarFight
    M.Begin(sim.state,plan.melee,plan.continuous)
    local keys=objectives[plan.id]
    self.labRun={model=sim,id=plan.id,resolve=fight.MeleeTarget,events={},slow=plan.slow,retries=0,
        scale=fight.scale or (plan.id=="archaedas" and EL.ArchaedasScene.scale or 1),
        first=sim.state[keys[1]] or 0,second=sim.state[keys[2]] or 0}
    if plan.id=="azhemoth" then self.recorded=true;self.rehearsal=nil end
    self:KeepWorldcoreCheckpoint(sim)
    self:UpdateControls()
    self:Notice(role(plan.melee).."   /   "..self.input:BindingLabel("ability").."   /   "..(plan.slow and "65%" or "100%"))
end
local controls=UI.UpdateControls
function UI:UpdateControls()
    controls(self)
    local d=self.labRun
    if not d or not self.encounterSubtitle then return end
    self.encounterSubtitle:SetText(role(d.model.state.melee).."  /  "..(d.slow and "65%" or "100%"))
    if d.id=="azhemoth" then self.loopButtons[1]:Selected(false);self.loopButtons[2]:Selected(true) end
    if d.model.state.melee then self.abilityButton:SetText(tr("Strike","Angriff").." / "..self.input:BindingLabel("ability")) end
end

local function finished(s)
    return s.result or s.defeated or s.status=="wiped" or s.status=="finished"
end
local function contact(m)
    if m.available==0 then return "–" end
    return ("%.0f%%"):format(100*m.contact/m.available)
end
function UI:LabRewound(sim)
    local d=self.labRun
    d.retries=d.retries+1
    d.done,d.paint=nil,nil
    if d.mark and d.mark.at>sim.state.time then d.mark=nil end
    for i=#d.events,1,-1 do
        if d.events[i].number>sim.state.lab.mistakes then d.events[i]=nil end
    end
    if d.id=="azhemoth" then self.recorded=true end
    self.aiming=nil
end
function UI:RecordLabMistake(sim,t,name,detail,wipe,point)
    local d,m=self.labRun,sim.state.lab
    m.mistakes=m.mistakes+1
    local events=d.events
    if #events==4 then table.remove(events,1) end
    events[#events+1]={at=t,name=name,detail=detail,point=point,number=m.mistakes}
    -- A wipe gets the same review as a kill, after this frame is sampled.
    return wipe or m.continuous
end
local function recent(ui,d,seconds)
    local h=ui.worldcoreHistory
    if not h or h.owner~=d.model then return end
    local now=d.model.state.time
    for i=#h,1,-1 do
        if h[i].at<=now-seconds then return h[i] end
    end
    if h[1] and h[1].at<now then return h[1] end
end
function UI:ReviewWorldcoreLab()
    local d=self.labRun
    if not d or self.wcDuo or InCombatLockdown() then return end
    local s=d.model.state
    local m=s.lab
    local outcome=(s.result=="won" or s.defeated) and tr("Boss defeated","Boss besiegt")
        or finished(s) and tr("Pull ended","Pull beendet") or tr("Review","Analyse")
    self:Modal(name(d.id).."  /  "..outcome)
    self.modalPage="labDebrief"
    local keys=objectives[d.id]
    local lines={
        ("|cffffcd73%s    ·    %s – %s    ·    %s %d    ·    %s %d|r"):format(role(s.melee),EL.FormatTime(m.start),
            EL.FormatTime(s.time),tr("Mistakes","Fehler"),m.mistakes,tr("Rewinds","Rücksprünge"),d.retries),
        tr(keys[3],keys[4]):format((s[keys[1]] or 0)-d.first,(s[keys[2]] or 0)-d.second)}
    if s.melee then
        lines[3]=tr("In reach","In Reichweite").."  "..contact(m)..
            ("    ·    %.1fs / %.1fs    ·    Adds %.1fs"):format(m.contact,m.available,m.add)
        lines[4]=tr("Longest time out of reach","Längste Zeit außer Reichweite")..
            ("  %.1fs"):format(m.longest)..(m.gapAt and "  @ "..EL.FormatTime(m.gapAt) or "")..
            tr(". Required movement counts too.",". Pflichtwege zählen mit.")
    end
    local latest=d.events[#d.events]
    if latest then
        lines[#lines+1]="\n|cffffad79"..latest.name.."|r  "..(latest.detail or "")
    else
        local c=cues[d.id]
        lines[#lines+1]="\n"..tr(c[3],c[4])
    end
    self.modalBody:SetHeight(149)
    self.modalBody:SetText(table.concat(lines,"\n"))
    local function restore(point)
        if self.labRun==d then self:RestoreWorldcorePoint(d.model,point) end
    end
    local y=216
    for i=#d.events,1,-1 do
        local e=d.events[i]
        if e.point then
            local text=EL.FormatTime(e.at).."   ·   "..e.name.."     |cff9cd5ff"..tr("Retry from ","Üben ab ")..EL.FormatTime(e.point.at).."|r"
            self:ModalButton(text,22,y,586,function() restore(e.point) end)
            y=y+36
        end
    end
    local point=recent(self,d,10)
    if point then self:ModalButton(tr("Back to ","Zurück zu ")..EL.FormatTime(point.at),22,y,188,function() restore(point) end) end
    if d.mark then self:ModalButton(tr("Return to mark","Zur Marke"),221,y,188,function() restore(d.mark) end) end
    self:ModalButton(d.slow and tr("Set 100% speed","Tempo auf 100%") or tr("Set 65% speed","Tempo auf 65%"),420,y,188,function()
        d.slow=not d.slow;self.labPlan.slow=d.slow;d.paint=nil;self:UpdateControls();self:ReviewWorldcoreLab()
    end)
    y=y+42
    self:ModalButton(tr("Repeat pull","Pull wiederholen"),22,y,188,function() self:Start(true) end)
    self:ModalButton(tr("Change drill","Übung wechseln"),221,y,188,function() self:LabSetup() end)
    local nextId=W.order[W.index[d.id]+1]
    if nextId and (s.result=="won" or s.defeated) then
        self:ModalButton(tr("Next boss","Nächster Boss"),420,y,188,function()
            self:ShowWorldcoreLab(nextId,{id=nextId,melee=s.melee or false,continuous=m.continuous,slow=d.slow})
        end)
    else
        self:ModalButton("Worldcore",420,y,188,function() self:ShowEncounters("worldcore") end)
    end
    self.modal:SetHeight(y+90)
end

local function makeHud(ui)
    local f=CreateFrame("Frame",nil,ui.viewport)
    f:SetSize(192,96);f:SetFrameLevel(ui.input.frame:GetFrameLevel()+45)
    EL.Theme.Panel(f,EL.Theme.colors.shell)
    local function line(y,size)
        local text=f:CreateFontString(nil,"OVERLAY")
        EL.Theme.Font(text,size,true)
        text:SetPoint("TOPLEFT",f,"TOPLEFT",10,y);text:SetWidth(172);text:SetJustifyH("LEFT")
        return text
    end
    f.info=line(-9,13);f.stat=line(-29,12)
    local track=f:CreateTexture(nil,"ARTWORK");track:SetColorTexture(.12,.21,.33,1)
    track:SetPoint("TOPLEFT",f,"TOPLEFT",10,-48);track:SetSize(172,3)
    f.bar=f:CreateTexture(nil,"OVERLAY");f.bar:SetHeight(3);f.bar:SetPoint("TOPLEFT",track,"TOPLEFT",0,0)
    f.mark=UI.CreateButton(f,"",84,26,function()
        local d=ui.labRun
        if d and not finished(d.model.state) and not InCombatLockdown() then
            d.mark=ui:WorldcorePoint(d.model)
            d.paint=nil
        end
    end)
    f.mark:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",8,8)
    f.review=UI.CreateButton(f,tr("Review","Analyse"),84,26,function() ui:ReviewWorldcoreLab() end)
    f.review:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-8,8)
    ui.labHud=f
    return f
end
-- The floor arc borders the chosen target's actual reach on the near side.
-- Draw the weapon sweep separately so it never looks like a ranged tracer.
local function drawReach(ui,d,s,target,reach)
    if not target then hideReach(ui);return end
    local scene=EL.WorldcorePings.Board(ui,d)
    if not scene or not scene.projectionValid then hideReach(ui);return end
    local pool=scene.labLines
    local gfx=EL.WorldcoreProjection
    if not pool then
        pool={}
        for i=1,14 do
            pool[i]=gfx.line(i<=9 and (scene.ground or scene.drawLayer or scene.floorLayer) or scene.overlay)
        end
        scene.labLines=pool
    end
    ui.reachFX=pool
    local p,scale=s.player,d.scale
    local angle=math.atan2(p.y-target.y,p.x-target.x)
    local close=EL.InMelee(s,target,reach)
    local cx,cy,r=target.x*scale,target.y*scale,reach*scale
    local x,y=cx+r*math.cos(angle-.54),cy+r*math.sin(angle-.54)
    for i=1,9 do
        local a=angle-.54+i*.12
        local u,v=cx+r*math.cos(a),cy+r*math.sin(a)
        gfx.wave(scene,pool[i],x,y,.11,u,v,.11,i==5 and 3.2 or 1.8,
            close and .31 or 1,close and .90 or .72,close and .78 or .32,.82)
        x,y=u,v
    end
    local at=s.shotAt or s.lastShot and s.lastShot.time or s.practiceShot and s.practiceShot.time
    local age=at and s.time-at
    if age and age>=0 and age<.23 then
        local f=age/.23
        local a=angle+math.pi-1.42+1.86*f
        local z=(p.z or 0)+1.55-.64*f
        local px,py=p.x*scale,p.y*scale
        x,y=px+2.55*math.cos(a),py+2.55*math.sin(a)
        for i=1,5 do
            local u,v=px+2.55*math.cos(a+i*.21),py+2.55*math.sin(a+i*.21)
            gfx.wave(scene,pool[9+i],x,y,z,u,v,z+.10,1+i*.7,1,.87,.54,(1-f)*i*.2)
            x,y,z=u,v,z+.10
        end
        pool.swing=true
    elseif pool.swing then
        for i=10,14 do pool[i]:Hide() end
        pool.swing=nil
    end
end
local function paint(ui,d,s,target,reach)
    local f=ui.labHud or makeHud(ui)
    local wide=ui.viewport:GetWidth()>=840
    if f.wide~=wide then
        f.wide=wide;f:ClearAllPoints()
        if wide then f:SetPoint("TOPLEFT",ui.viewport,"TOPLEFT",12,-14)
        else f:SetPoint("BOTTOMLEFT",ui.viewport,"BOTTOMLEFT",10,176) end
    end
    f:Show()
    if d.paint and s.time<d.paint then return end
    d.paint=s.time+.10
    local m=s.lab
    local title,amount
    if s.melee then
        if target then
            local dx,dy=s.player.x-target.x,s.player.y-target.y
            local distance=math.sqrt(dx*dx+dy*dy)
            local inReach=distance<=reach
            local unit=target==s.boss and "Boss" or "Add"
            title=unit.."  ·  "..(inReach and tr("In reach","In Reichweite") or tr("Out of reach","Zu weit weg"))
            amount=math.min(1,reach/math.max(distance,.0001))
            if inReach then f.bar:SetColorTexture(.28,.89,.73,1) else f.bar:SetColorTexture(1,.62,.27,1) end
        else
            title=tr("No target","Kein Ziel");amount=0
        end
        if d.id=="kethrezar" and s.player.stacks>0 and s.player.dropAt-s.time<=2.7 then
            title=tr("Drop at edge","Am Rand ablegen")..("  %.1fs"):format(s.player.dropAt-s.time)
        end
    else
        title=role(false);amount=(s.health or 100)/100
        f.bar:SetColorTexture(.31,.67,1,1)
    end
    f.info:SetText(title)
    f.stat:SetText(("%s  ·  %s  ·  %s %d"):format(EL.FormatTime(s.time),s.melee and contact(m) or (d.slow and "65%" or "100%"),tr("Errors","Fehler"),m.mistakes))
    f.bar:SetWidth(math.max(1,172*amount));f.bar:SetShown(amount>0)
    f.mark:SetText(d.mark and ("@ "..EL.FormatTime(d.mark.at)) or tr("Mark","Markieren"))
    f.mark:SetShown(not finished(s))
end
local update=UI.Update
function UI:Update(dt)
    local d=self.labRun
    if not d then return update(self,dt) end
    if self.wcDuo or self.selectingEncounter then
        hideReach(self)
        if self.labHud then self.labHud:Hide() end
        return update(self,dt)
    end
    update(self,d.slow and dt*.65 or dt)
    if self.labRun~=d then return end
    local s=d.model.state
    local target,reach=M.Sample(s,d.resolve)
    local modal=self.modal and self.modal:IsShown()
    if not finished(s) then d.done=nil end
    if not modal and finished(s) and not d.done then
        d.done=true
        self:ReviewWorldcoreLab()
        modal=true
    end
    if modal or self.options.fullscreen and self.menuVisible then
        hideReach(self)
        if self.labHud then self.labHud:Hide() end
    else
        if s.melee then drawReach(self,d,s,target,reach) end
        paint(self,d,s,target,reach)
    end
end
