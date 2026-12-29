local _,EL=...
local UI,F=EL.UI,EL.KethrezarFight
local title="Keth'rezar, Oblivion's Grasp"
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function selected(self) return self.options.scenario=="kethrezar" end
local reasons={
 unchecked={"Nobody caught the center of the fist. The raid takes extra damage and is stunned.","Niemand hat die Mitte der Faust gesoakt. Der Raid nimmt Zusatzschaden und wird betäubt."},
 innerDrop={"You dropped the pool near the middle of the dome. Use the inner rim, away from the fist.","Deine Pfütze landete mitten in der Kuppel. Leg sie am inneren Rand ab, weg von der Faust."},
 missed={"You missed your assigned circle. Retry that soak to get Void-Tempered; don't cross a closed wall.","Du hast den Kreis deiner Gruppe verpasst. Wiederhole den Soak für Void-Tempered. Die geschlossene Wand lässt dich nicht rein."},
 repeatDomain={"You already had Void-Tempered. A second initial Domain hit deals much more damage.","Du hattest schon Void-Tempered. Der zweite Domain-Einschlag trifft dich deutlich härter. Bleib beim Kreis der anderen Gruppe draußen."},
 wrongGroup={"You entered the other group's Domain. Let their team go in and intercept orbs outside.","Du bist in die Domain der anderen Gruppe gelaufen. Fang stattdessen draußen Orbs ab."},
 crush={"The fist hit your half. Only the tank soaks the center; move to the other half before impact.","Die Faust hat deine Hälfte getroffen. Nur der Tank soakt die Mitte. Wechsle vor dem Einschlag auf die freie Hälfte."},
 assault={"The slammed half stunned you. Cross the split before impact. Leave the small circle to the tank.","Der Schlag auf deine Hälfte hat dich betäubt. Wechsel vor dem Treffer über die Trennlinie. Der Tank nimmt den kleinen Kreis."},
 aim={"Your beam missed another Echo. Stand on the line from your Echo to its neighbor when it fires. All beams resolve together.","Dein Strahl hat kein anderes Echo getroffen. Stell dich beim Auslösen auf die Linie zwischen deinem Echo und seinem Nachbarn. Alle Strahlen lösen gleichzeitig aus."},
 crossed={"Another Echo beam hit you. Don't cross the marked beam when it's about to fire.","Ein anderer Echo-Strahl hat dich getroffen. Überquere die markierte Linie nicht kurz vor dem Auslösen."},
 wrath={"You had no Void-Tempered buff. Enter your assigned Domain and before the Echo cast.","Du hattest kein aktives Void-Tempered. Geh rechtzeitig in die Domain deiner Gruppe und weich den Schlägen aus."},
 leak={"Your orb reached the boss. Intercept yours before it gets to him, then drop the debuff away from the center.","Dein Orb hat den Boss erreicht. Fang ihn vorher ab und leg den Debuff abseits der Mitte ab."},
 leakOther={"An orb reached the boss and spread the debuff. Move to the edge of the safe floor before it expires.","Ein Orb hat den Boss erreicht und den Debuff verteilt. Bring deine Stapel vor dem Ablauf an den Rand der sicheren Fläche."},
 drop={"You dropped the pool too close to the middle. Place it farther out so the floor stays usable in the final phase.","Deine Pfütze ist zu nah an der Mitte gelandet. Leg sie weiter außen ab, damit der Boden im Finale benutzbar bleibt."},
 walk={"You walked through a Consuming Horror pool and were slowed. Go around the purple footprint.","Du bist durch eine Consuming-Horror-Pfütze gelaufen und wurdest verlangsamt. Lauf um die violette Fläche herum."},
 edge={"You touched the Void boundary and were knocked back. Stay inside the purple wall.","Du hast den Leerenrand berührt und wurdest zurückgestoßen. Bleib auf der Innenseite der violetten Wand."},
 space={"You ran out of space. Drop pools outward early and attack between slams.","Der Platz ist ausgegangen. Leg Pfützen früh außen ab und greif zwischen den Schlägen an."},
 raid={"The raid could no longer keep up with incoming damage. Review the preceding failures and use Personal on dangerous overlaps.","Der Raid kam mit dem Schaden nicht mehr hinterher. Schau dir die Fehler davor an und zieh Personal bei gefährlichen Überschneidungen."},
}
local function why(key)
 local r=reasons[key] or reasons.raid
 return tr(r[1],r[2])
end
-- Team membership is fixed for the pull; Inner and Outer are jobs for this Domain.
local function domainRole(s)
 if s.phase~=1 or s.result then return end
 local p,a=s.player,s.domain
 local team=F.TeamLetter(p.group)
 local activeTeam=a and a.group or s.domainCount%2+1
 local mine=p.group==activeTeam
 local turn=F.TeamLetter(activeTeam)
 local prefix=tr("YOU: %s  |  SOAK %s","DU: %s  |  SOAK %s"):format(team,turn)
 if a and a.active then
  local job=p.inside and tr("INNER: stay in","INNER: Drinnen bleiben")
     or tr("OUTER: stay out","OUTER: Draußen bleiben")
  return prefix.."  |  "..job.."  |  "..s.pairSoaks.."/1",not not p.inside
 elseif a then
  local job=mine and tr("INNER: step in","INNER: Reinlaufen")
     or tr("OUTER: stay out","OUTER: Draußen bleiben")
  return prefix.."  |  "..job..("  %.1fs"):format(math.max(0,a.impact-s.time)),mine
 elseif s.echoWave or activeTeam==1 and s.domainCount%2==0 and s.nextEcho<s.nextDomain then
  return tr("YOU: %s  |  A/B SOAKS: %d/1  |  ECHOES","DU: %s  |  A/B-SOAKS: %d/1  |  ECHOS"):format(team,s.pairSoaks),s.pairSoaks==1
 end
 return tr("YOU: %s  |  NEXT: SOAK %s  |  %s","DU: %s  |  ALS NÄCHSTES: SOAK %s  |  %s"):format(team,turn,mine and "INNER" or "OUTER"),mine
end
local function domainHelp()
 return tr(
  "Your team stays fixed. A enters on the first Abyssal Domain, B on the second. Take exactly one of the two soaks for Void-Tempered before Phantasmal Wrath. At impact, the wall locks both groups on their sides. Inside: dodge the half-room slams; intercept only reachable orbs. Outside handles incoming orbs and drops pools at the arena edge.",
  "Dein Team bleibt fest. A geht bei der ersten Abyssal Domain rein, B bei der zweiten. Soake genau einen der zwei Tankkreise für Void-Tempered vor Phantasmal Wrath. Beim Einschlag trennt die Wand beide Gruppen. Drinnen: der markierten Hälfte ausweichen und nur erreichbare Orbs abfangen. Draußen: ankommende Orbs abfangen und Pfützen am Arenarand ablegen.")
end
local function coach(s)
 local p,a,q,w=s.player,s.domain,s.slam,s.echoWave
 local name,action,detail,badge,next,at
 local function event(n,t) if t and t>=s.time and (not at or t<at) then next,at=n,t end end
 if a then event(a.active and tr("Domain ends","Domain endet") or F.names.domain,a.active and a.ends or a.impact)
 elseif s.phase==1 then event(F.names.domain,s.nextDomain) end
 if q then event(q.final and F.names.assault or F.names.crush,q.ends)
 elseif s.phase==2 then event(F.names.assault,s.nextAssault) end
 if s.phase==1 and not w then event(F.names.wrath,s.nextEcho) end
 if w and not w.fired then event(F.names.echo,w.fire) end
 if p.stacks>0 then event(F.names.pool,p.dropAt) end
 if s.result then
  name=s.result=="won" and tr("Pull complete","Pull geschafft") or tr("Raid wipe","Raid-Wipe")
  action=s.result=="won" and tr("Keth'rezar defeated.","Keth’rezar besiegt.") or why(s.failKey)
  detail=tr("%d orbs caught / %d pools placed / %d training saves","%d Orbs gefangen / %d Pfützen gelegt / %d Trainingsrettungen"):format(s.playerSoaks,s.playerDrops,s.recoveries)
 elseif (p.stunUntil or 0)>s.time then
  name=tr("Stunned","Betäubt")
  action=tr("Wait for the stun to end. Watch the next side.","Warte die Betäubung ab. Achte auf die nächste Seite.")
  detail=tr("Step just across the split before impact.","Wechsle vor dem Treffer knapp über die Trennlinie.")
 elseif s.phase==2 and s.time-s.phaseAt<2.5 then
  name=F.names.space
  action=s.boss.hidden and tr("The boss is shifting. Move inside the gold ring.","Der Boss wechselt die Position. Bleib innerhalb des Goldrings.")
   or tr("Final phase! Follow the boss to the far side.","Finale! Folge dem Boss auf die Gegenseite.")
  detail=tr("Phase 1 ends at 30%. Old orbs vanish, pools remain. Catch the new orbs from the far side early.","Bei 30% endet Phase 1. Alte Orbs verschwinden, Pfützen bleiben. Fang die neuen Orbs von der Gegenseite früh ab.")
  badge="30% HP"
 elseif q and (q.final or p.inside) then
  name=q.final and F.names.assault or F.names.crush
  action=F.InSlam(q,p) and tr("Step across the bright line into the unmarked half.","Geh über die helle Linie in die freie Hälfte.")
    or tr("Safe side. Hold here and leave the circle to the tank.","Sichere Seite. Bleib hier und lass den Kreis dem Tank.")
  detail=q.final and tr("Tank %d soaks. Stay near the split so the next switch takes one step.",
    "Tank %d soakt. Bleib nahe der Trennlinie, dann reicht beim Wechsel ein Schritt."):format(q.tank)
    or tr("The whole marked side is unsafe. Catch the released orb after the hit.","Die ganze markierte Hälfte ist unsicher. Fang den freigesetzten Orb nach dem Treffer ab.")
  if p.stacks>0 then
   detail=tr(q.final and "Dodge first. Drop your pool in %.1fs on safe outer floor." or "Dodge first. Drop your pool in %.1fs near the dome rim without crossing it.",
    q.final and "Erst ausweichen. Pfütze in %.1fs außen auf der sicheren Hälfte ablegen." or "Erst ausweichen. Pfütze in %.1fs am inneren Kuppelrand ablegen."):format(math.max(0,p.dropAt-s.time))
   badge=tr("OVERLAP","ÜBERSCHNEIDUNG")
  end
 elseif w then
  name=F.names.echo
  local own
  for _,e in ipairs(w.echoes) do if e.own then own=e end end
  if w.fired then
   action=tr("Stay out of any surviving beam.","Bleib aus übrig gebliebenen Strahlen.")
   detail=tr("An Echo that survives keeps channeling.","Ein überlebendes Echo kanalisiert den Strahl weiter.")
  elseif own then
   action=tr("Stand on the blue guide between your Echo and its next neighbor.","Stell dich auf die blaue Markierung zwischen deinem Echo und seinem Nachbarn.")
   detail=tr("Your red line must pass through the neighboring Echo. Hold it there until firing.","Deine rote Linie muss das Nachbar-Echo treffen. Halt sie bis zum Auslösen dort.")
   badge=tr("ON YOU","AUF DIR")
  else
   action=tr("No fixate on you. Keep away from the beam lanes.","Kein Fixate auf dir. Halt die markierten Strahlenbahnen frei.")
   detail=tr("Your allies turn the Echoes onto each other.","Deine Mitspieler richten die Echos aufeinander.")
  end
 elseif a and not a.active then
  name=F.names.domain
  action=p.group==a.group and tr("INNER: get into the Domain before impact.","INNER: Lauf vor dem Einschlag in die Domain.")
   or tr("OUTER: stay outside the Domain.","OUTER: Bleib außerhalb der Domain.")
  detail=a.group==1
   and tr("A takes this hit. B waits for the second circle. Each team soaks once before Wrath.","A nimmt diesen Treffer. B wartet auf den zweiten Kreis. Vor Wrath soakt jede Gruppe einmal.")
   or tr("B takes this hit. A already soaked and must stay out.","B nimmt diesen Treffer. A hat schon gesoakt und bleibt draußen.")
  badge=tr("TEAM %s","GRUPPE %s"):format(F.TeamLetter(p.group))
 elseif p.stacks>0 then
  name=F.names.pool
  action=p.inside and tr("Drop the pool near the dome rim. Don't cross the wall.","Leg die Pfütze am inneren Kuppelrand ab. Nicht durch die Wand.")
    or tr("Drop your pool on free floor near the edge. Don't touch the wall.","Leg die Pfütze auf freiem Boden am Rand ab. Berühr die Wand nicht.")
  detail=tr("%d stacks / %.1fs. Each orb resets the timer. The pool grows to the purple ring.","%d Stapel / %.1fs. Jeder Orb setzt den Timer zurück. Die Pfütze wächst bis zum violetten Ring."):format(p.stacks,math.max(0,p.dropAt-s.time))
  badge=tr("ON YOU","AUF DIR")
 elseif p.inside then
  name=F.names.domain
  local own=false
  for _,o in ipairs(s.orbs) do if o.own then own=true;break end end
  if own then
   name=F.names.orb
   action=tr("Catch your orb inside the dome. Dodge the marked half first.","Fang deinen Orb in der Kuppel. Weich zuerst der markierten Hälfte aus.")
   detail=tr("The two side portals feed the boss. You can't leave until the barrier drops.","Die zwei Seitenportale schicken Orbs zum Boss. Bleib bis zum Ende in der Kuppel.")
  else
   action=tr("Stay inside. Watch which fist the boss raises.","Bleib drinnen. Achte darauf, welche Faust der Boss hebt.")
   detail=tr("Dodge across the split, not all the way across the dome. Catch nearby orbs only after dodging.","Wechsle nur über die Trennlinie, nicht durch die ganze Kuppel. Fang nahe Orbs erst nach dem Ausweichen.")
  end
 else
  local own=false
  for _,o in ipairs(s.orbs) do if o.own then own=true;break end end
  name=own and F.names.orb or (s.phase==2 and F.names.space or F.names.raid)
  action=own and tr("Intercept the blue orb before it reaches the boss.","Fang den blauen Orb ab, bevor er den Boss erreicht.")
   or s.melee and not EL.InMelee(s,F.MeleeTarget(s)) and tr("Close in safely. Keep the center clear.","Geh näher ran. Halt die Mitte frei.")
   or (s.phase==2 and tr("Attack from the safe half. Keep the lanes clear.","Greif von der sicheren Hälfte an. Halt die Wege frei.")
    or tr("Attack the boss and keep the center clear.","Greif den Boss an und halt die Mitte frei."))
  detail=own and tr("After catching it, carry the debuff out and leave room for the next slam.","Trag den Debuff nach dem Abfangen nach außen und halt Platz für den nächsten Schlag frei.")
   or tr("The phase changes at 30%. Pools stay.","Bei 30% wechselt die Phase. Pfützen bleiben.")
  if a and a.active then
   badge=own and tr("OUTER / YOUR ORB","OUTER / DEIN ORB") or tr("OUTER","OUTER")
   if not own then
    name=F.names.domain
    action=tr("OUTER: stay out and cover the incoming orbs.","OUTER: Bleib draußen und fang ankommende Orbs ab.")
    detail=tr("The other team handles the fist inside. Drop Madness pools at the arena edge.","Die andere Gruppe spielt die Faust drinnen. Leg Madness-Pfützen am Arenarand ab.")
   end
  elseif own then badge=tr("YOUR ORB","DEIN ORB") end
 end
 return name,action,detail,not s.result and at and (tr("Next: ","Danach: ")..next..(" / %.1fs"):format(at-s.time)) or "",badge
end
local function make(self)
 local f=CreateFrame("Frame",nil,self.viewport)
 f:SetFrameLevel(self.input.frame:GetFrameLevel()+5);f:EnableMouse(false);f:SetClipsChildren(true)
 local board=CreateFrame("Frame",nil,f);board:SetAllPoints(f);board:EnableMouse(false);board:SetClipsChildren(true)
 local fill=board:CreateTexture(nil,"BACKGROUND");fill:SetAllPoints(board);fill:SetColorTexture(.025,.013,.055,1)
 local hud=CreateFrame("Frame",nil,f);hud:SetAllPoints(f);hud:EnableMouse(false);hud:SetFrameLevel(f:GetFrameLevel()+32)
 local read=hud:CreateFontString(nil,"OVERLAY");EL.Theme.Font(read,14,true);read:SetPoint("TOP",hud,"TOP",0,-14)
 local g={frame=f,hud=hud,read=read,scene=EL.KethrezarScene.New(board)}
 g.card=EL.MakeWorldcoreFightCard(self,hud,{
  explain=function()
   self:Modal(g.card.title:GetText())
   local s=self.kethFight and self.kethFight.state
   local role=s and domainRole(s)
   local body=g.card.action:GetText().."\n\n"..g.card.situation:GetText().."\n\n"..g.card.next:GetText()
   self.modalBody:SetText(role and (role.."\n\n"..body.."\n\n"..domainHelp()) or body)
   self:ModalButton(tr("Back to fight","Zurück zum Kampf"),22,role and 340 or 216,240,function() self:CloseModal() end)
  end,
  defend=function() if self.kethFight and not self.kethPaused then self.kethFight:Defensive() end end,
  retry=function() self:Start(true) end})
 local tag=CreateFrame("Frame",nil,hud)
 tag:SetSize(468,26);tag:SetPoint("TOP",g.card.panel,"BOTTOM",0,-4)
 EL.Theme.Panel(tag,EL.Theme.colors.shell)
 local label=tag:CreateFontString(nil,"OVERLAY")
 EL.Theme.Font(label,13,true);label:SetPoint("CENTER",tag,"CENTER",0,0)
 label:SetWidth(448);label:SetJustifyH("CENTER")
 tag:Hide();g.domainTag,g.domainRole=tag,label
 g.shoot=UI.CreateButton(hud,tr("Shoot / F","Schuss / F"),105,28,function() self:UseSelectedAbility() end)
 g.shoot:SetPoint("BOTTOMLEFT",hud,"BOTTOMLEFT",12,16)
 g.practice=UI.CreateButton(hud,tr("Practice","Übungen"),105,28,function() self:ShowKethrezarPractice() end)
 g.practice:SetPoint("BOTTOMRIGHT",hud,"BOTTOMRIGHT",-12,16)
 return g
end
function UI:ShowKethrezarPractice()
 if self.labRun then return self:LabSetup() end
 self:Modal(tr("Keth'rezar: Practice","Keth’rezar: Übungen"))
 self.modal:SetHeight(414);self.modalBody:SetHeight(146)
 self.modalBody:SetText(tr("Heroic / Ranged DPS. NPC tanks soak the slams. F shoots; solve Echoes by moving.",
  "Heroisch / Range-DD. Die NPC-Tanks soaken die Schläge. F schießt; Echos löst du durch Bewegung.").."\n\n"..domainHelp())
 local choices={{"pull",tr("Full pull","Ganzer Pull")},{"domain",tr("A/B soaks","A/B-Soaks")},{"echo","Phantasmal Echoes"},{"final","End of Oblivion (30%)"}}
 for i,o in ipairs(choices) do self:ModalButton(o[2],22,188+(i-1)*41,586,function() self:Start(false,o[1]) end) end
end
local function clear(self)
 self.kethFight,self.kethPaused,self.kethPreview=nil,nil,nil
 if self.kethBoard then self.kethBoard.scene:Hide();self.kethBoard.frame:Hide() end
end
local select=UI.SelectEncounter
function UI:SelectEncounter(id)
 clear(self);select(self,id)
 if selected(self) then self.camera.yaw,self.camera.pitch,self.camera.distance=math.pi/2,.50,39 end
end
local start=UI.Start
function UI:Start(repeatRun,checkpoint)
 if not selected(self) then return start(self,repeatRun,checkpoint) end
 if InCombatLockdown() then self:Hide();return end
 if self.selectingEncounter then self:ShowEncounters();return end
 self:CloseModal();self.seedBox:ClearFocus()
 if not repeatRun or not self.kethSeed then
  if self.azSeedOverride then self.azSeedOverride=nil;self.kethSeed=tonumber(self.seedBox:GetText()) or 1
  else self.kethSeed=((self.kethSeed or math.floor(GetTime()*1000)+time())%2147483646+1)*48271%2147483647 end
  self.seedBox:SetText(tostring(self.kethSeed))
 end
 self.kethCheckpoint=checkpoint or (repeatRun and self.kethCheckpoint) or "pull"
 self.kethFight=F.New(self.kethSeed,self.kethCheckpoint)
 self.kethPaused=nil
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
 self.encounterButton:SetText("Keth'rezar")
 self.encounterSubtitle:SetText(tr("Heroic / Ranged DPS","Heroisch / Range-DD"))
 self.drillLabel:SetText(tr("Choose a rehearsal","Wähle eine Übung"))
 self.loopButtons[1]:SetText("Pull");self.loopButtons[2]:SetText("Echoes");self.loopButtons[3]:SetText(tr("Final","Finale"))
 for i,k in ipairs({"pull","echo","final"}) do
  self.loopButtons[i]:Show();self.loopButtons[i]:Selected(k==(self.kethCheckpoint or "pull"))
 end
 self.drillOptionsButton:SetText(tr("Practice","Übungen"));self.drillOptionsButton:Show()
 self.highscoresButton:SetSize(105,26)
end
local drill=UI.SelectDrill
function UI:SelectDrill(i) if selected(self) then self:Start(false,({"pull","echo","final"})[i]) else drill(self,i) end end
local help,practice=UI.ShowHelp,UI.ShowTrainingTools
function UI:ShowHelp() if selected(self) then self:ShowKethrezarPractice() else help(self) end end
function UI:ShowTrainingTools() if selected(self) then self:ShowKethrezarPractice() else practice(self) end end
local pause=UI.TogglePause
function UI:TogglePause() if selected(self) then self.input:Clear();self.kethPaused=not self.kethPaused else pause(self) end end
local escape=UI.HandleEscape
function UI:HandleEscape()
 if selected(self) and self.kethFight and self.options.fullscreen and not self.selectingEncounter
     and not self.aiming and not (self.modal and self.modal:IsShown()) then self:SetMenuVisible(not self.menuVisible)
 else escape(self) end
end
local revive=UI.Revive
function UI:Revive() if selected(self) then self:Start(true) else revive(self) end end
local ability=UI.UseSelectedAbility
function UI:UseSelectedAbility()
 if selected(self) then
  if self.kethFight and not self.kethPaused and not (self.modal and self.modal:IsShown()) then self.kethFight:Damage() end
 else ability(self) end
end
local onHide=UI.OnHide
function UI:OnHide() clear(self);onHide(self) end
local update=UI.Update
function UI:Update(elapsed)
 local g=self.kethBoard
 if not selected(self) or self.selectingEncounter then
  if g then g.scene:Hide();g.frame:Hide() end
  return update(self,elapsed)
 end
 if InCombatLockdown() then self:Hide();return end
 if self.azGuide then self.azGuide.panel:Hide();self.azGuide.boss:Hide();self.azGuide.feedback:Hide() end
 if not g then g=make(self);self.kethBoard=g end
 local inMenu=self.options.fullscreen and self.menuVisible
 g.frame:ClearAllPoints()
 g.frame:SetPoint("TOPLEFT",self.viewport,"TOPLEFT",inMenu and 280 or 0,0)
 g.frame:SetPoint("BOTTOMRIGHT",self.viewport,"BOTTOMRIGHT",0,0);g.frame:Show()
 local fight=self.kethFight
 if not fight and not self.kethPreview then self.kethPreview=F.New(17) end
 local s=(fight or self.kethPreview).state
 local modal=self.modal and self.modal:IsShown()
 if fight and not s.result and not modal and not inMenu and not self.kethPaused then
  local c,interrupted=self.input:Sample()
  if interrupted then return end
  c.strafe=(c.strafe or 0)*(g.scene.lateralInputSign or 1)
  local oldYaw=s.player.yaw
  self:KeepWorldcoreCheckpoint(fight)
  if c.shoot then fight:Damage() end
  fight.learningStops=true;fight:Advance(elapsed,c)
  if not self.input.buttons.LeftButton and not self.input.buttons.RightButton then
   self.camera.yaw=(self.camera.yaw+s.player.yaw-oldYaw)%(2*math.pi)
  end
 elseif self.input.mouse.active then self.input:Clear() end
 if fight and not modal and not inMenu then
  local miss=s.lastMistake
  if s.result=="failed" then self:ExplainWorldcoreFailure(fight,s,s.reason,why(s.failKey),true,9)
  elseif miss and not s.result then
   self:ExplainWorldcoreFailure(fight,miss,miss.name,why(miss.detail or miss.key),false,miss.key=="wrath" and 34 or miss.key=="echo" and 14 or 8)
  end
  modal=self.modal and self.modal:IsShown()
 end
 g.scene:Draw(s,self.camera,modal or inMenu or self.kethPaused or s.coopFrozen or s.result or not fight)
 local card=g.card
 card.panel:SetShown(not modal);card.boss:SetShown(not modal)
 card.button:SetShown(fight~=nil and not s.result)
 card.personal:SetShown(fight~=nil and not s.result and (s.player.stunUntil or 0)<=s.time)
 card.retry:SetShown(s.result~=nil)
 card.fill:SetWidth(math.max(1,326*s.bossHP/100));card.fill:SetShown(s.bossHP>0)
 card.fill:SetColorTexture(.61,.20,.63,1)
 card.hp:SetText(("Keth'rezar  %.1f%%"):format(s.phase==1 and math.max(30.1,s.bossHP) or s.bossHP))
 g.read:SetText(("%s %.0f%%  |  RAID %.0f%%"):format(tr("YOUR HP","DEINE HP"),s.health,s.raidHP))
 local n,a,d,nx,b=coach(s)
 card.title:SetText(fight and n or title)
 card.action:SetText(fight and a or tr("Choose a pull or a phase drill.","Wähle einen Pull oder eine Phase."))
 card.situation:SetText(fight and d or tr("Heroic from a ranged DPS perspective.","Heroisch aus Range-DD-Sicht."))
 card.next:SetText(fight and nx or "")
 local role,mine=domainRole(s)
 g.domainTag:SetShown(fight~=nil and not modal and role~=nil)
 g.domainRole:SetText(role or "")
 if mine then g.domainRole:SetTextColor(.60,.90,1) else g.domainRole:SetTextColor(1,.83,.49) end
 local parts={s.phase==1 and "Grasp of Oblivion" or "End of Oblivion"}
 if b then parts[#parts+1]=b end
 if s.player.tempered>s.time then parts[#parts+1]=("Tempered %ds"):format(math.ceil(s.player.tempered-s.time)) end
 if self.kethPaused then parts[#parts+1]=tr("Paused","Pausiert") end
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
 if s.result=="won" and not s.victoryPlayed then
  s.victoryPlayed=true
  if EL.PlayEncounterVictory then EL.PlayEncounterVictory() end
 end
end
