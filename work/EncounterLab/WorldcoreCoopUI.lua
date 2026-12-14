local _,EL=...
local UI,W=EL.UI,EL.WorldcoreCoop
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function linkError(reason)
 if reason=="chatRestricted" then return tr("WoW has disabled addon messages here. Try again outside the instance.","WoW blockiert hier Addon-Nachrichten. Testet ausserhalb der Instanz.") end
 if reason=="noHost" then return tr("No response. Check /el coopstatus and compare versions with the leader.","Keine Antwort. Prüft /el coopstatus und vergleicht eure Versionen mit der Gruppenleitung.") end
 if reason=="noConfirm" then return tr("Host found. No confirmation came back. Check /el coopstatus.","Host gefunden, aber keine Bestätigung erhalten. Prüft /el coopstatus.") end
 if reason=="version" then return tr("Install the same EncounterLab build as the leader.","Alle brauchen dieselbe EncounterLab-Version wie die Gruppenleitung.") end
 if reason=="combat" then return tr("Training stops in combat.","Im Kampf endet das Training.") end
 if reason=="throttle" then return tr("WoW is limiting addon messages. Waiting for the next update.","WoW begrenzt die Nachrichten. Warte auf die nächste Aktualisierung.") end
 if reason=="full" then return tr("The lobby is full or using a two-player direct connection.","Die Lobby ist voll oder nutzt eine direkte Zweierverbindung.") end
 if reason=="groupChanged" then return tr("The WoW group or leader changed. Open the lobby again.","WoW-Gruppe oder Gruppenlead hat gewechselt. Oeffnet die Lobby erneut.") end
 if reason and (reason:match("^send:%d+$") or reason=="sendFailed") then
  return tr("WoW did not accept the addon messages. Try again outside an instance.","WoW hat die Addon-Nachrichten nicht angenommen. Testet ausserhalb einer Instanz.").." ("..reason..")"
 end
 return tr("A participant disconnected. Form a new lobby.","Ein Teilnehmer ist ausgestiegen. Öffnet eine neue Lobby.")
end
local function model(self,id)
 if id=="azhemoth" then return self.sim
 elseif id=="archaedas" then return self.arFight
 elseif id=="kethrezar" then return self.kethFight
 else return self.wcSoloFight end
end
local function bossKey(id)
 return (id=="archaedas" or id=="azhemoth") and "bossHealth" or "bossHP"
end
local function raidKey(id) return id=="archaedas" and "raidHealth" or "raidHP" end
local function hp(s,id) return (s[bossKey(id)] or 100)*(id=="azhemoth" and 100 or 1) end
local function phase(s,id)
 if id=="azhemoth" then return s.aerial and 2 or s.burnActive and 3 or 1 end
 return tonumber(s.phase) or 1
end
local function outcome(s,id)
 if s.result=="won" or s.defeated then return "w" end
 if s.result=="failed" or id=="azhemoth" and s.status=="finished" then return "f" end
 return "p"
end
local function publish(s,id,damage,paused,raid,out)
 local p=s.player
 local area=0
 if id=="kethrezar" then area=p.group+(p.inside and 2 or 0)
 elseif id=="xalatath" and p.subrealm then area=s.gateIndex end
 return {x=p.x,y=p.y,z=p.z,yaw=p.displayYaw or p.yaw,moving=p.moving or math.abs((p.x or 0)-(p.previousX or p.x or 0))>.002
  or math.abs((p.y or 0)-(p.previousY or p.y or 0))>.002,hp=s.health or 100,time=s.time or 0,mechanic=phase(s,id),
  boss=hp(s,id),raid=raid,outcome=out,damage=damage,paused=paused,area=area}
end
-- Damage from the other player's accepted boss hits goes through the host's
-- health gates. NPC and add damage is not transmitted as player boss damage.
function W.ApplyDamage(s,id,amount)
 if amount<=0 or outcome(s,id)~="p" then return end
 if id=="kethrezar" then EL.KethrezarFight.ApplyCoopBossDamage(s,amount);return end
 local key=bossKey(id)
 if id=="azhemoth" then
  s[key]=math.max(s.canFinish and 0 or .001,s[key]-amount*.01);return
 end
 local lower=0
 if id=="archaedas" then
  if s.bossHidden then return end
  if s.phase==1 then lower=49 end
 elseif id=="oracle" then
  if s.nextVision then return end
 elseif id=="xalatath" then
  if s.phase==2 or s.fear then return end
  if s.phase==1 then lower=74 elseif s.phase==3 then
   lower=18
   s.burstDamage=s.burstDamage+math.min(amount,math.max(0,s[key]-lower))
  end
 end
 s[key]=math.max(lower,s[key]-amount)
end
local function hookDefensive(f,key)
 local defend=f[key]
 if not defend then return end
 f[key]=function(sim,...)
  local duo=W.controls[sim.state]
  if duo and (duo.blocked or duo.out~="p") then return false end
  return defend(sim,...)
 end
end
local function hookDamage(f,key)
 local damage=f[key]
 f[key]=function(sim,...)
  local s=sim.state
  local duo=W.controls[s]
  if not duo then return damage(sim,...) end
  if duo.blocked or duo.out~="p" then return false end
  local before=hp(s,duo.id)
  local p=phase(s,duo.id)
  local success,reason=damage(sim,...)
  if success then
   local delta=math.max(0,before-hp(s,duo.id))
   -- The solo timeline budgets one ranged player's damage. Average player
   -- contributions so a larger group cannot burn through the rehearsal.
   if delta>0 and duo.players and p==phase(s,duo.id) then
    local refund=delta*(1-1/duo.players)
    local key=bossKey(duo.id)
    s[key]=s[key]+refund*(duo.id=="azhemoth" and .01 or 1)
    if duo.id=="xalatath" and p==3 then s.burstDamage=s.burstDamage-refund end
    delta=delta/duo.players
   end
   duo.damage=duo.damage+delta
   -- Keep phase-triggering shots accounted for in the phase they came from.
   if delta>0 then duo.damagePhase=p end
  end
  return success,reason
 end
end
hookDamage(EL.Azhemoth,"Shoot");hookDamage(EL.KethrezarFight,"Damage");hookDamage(EL.ArchaedasFight,"Damage")
hookDefensive(EL.Azhemoth,"Defend");hookDefensive(EL.KethrezarFight,"Defensive");hookDefensive(EL.ArchaedasFight,"Defensive")
for _,cfg in pairs(EL.WorldcoreSoloSpecs) do hookDamage(cfg.fight,"Damage");hookDefensive(cfg.fight,"Defensive") end

local rawStart,rawSelect,rawDrill,rawUpdate=UI.Start,UI.SelectEncounter,UI.SelectDrill,UI.Update
local function clearRun(self)
 local duo=self.wcDuoRun
 if not duo then return end
 local m=duo.model
 if m and m.state then
  local s=m.state
  s.coopActor,s.coopActors,s.coopFollower=nil,nil,nil;W.controls[s]=nil
  if duo.id=="azhemoth" and self.sim==m and s.status~="finished" then m:SetPaused(true) end
 end
 if self.arFight==m then self.arFight=nil end
 if self.kethFight==m then self.kethFight=nil end
 if self.wcSoloFight==m then self.wcSoloFight=nil end
 if duo.id=="azhemoth" and self.sim==m then
  m:Destroy();self.sim,self.rehearsal=nil,nil
 end
 self.wcDuoRun=nil
end
local function endSession(self,send)
 local session=self.wcDuo
 if session and send then session:Leave() end
 clearRun(self);self.wcDuo=nil
 if self.wcDuoHud then self.wcDuoHud:Hide() end
end
local function resetLocal(self,c)
 clearRun(self)
 self:EndReplay()
 rawSelect(self,c.boss)
 if c.boss=="archaedas" then rawDrill(self,3) end
 local az=c.boss=="azhemoth"
 local originalDrill,originalSpeed,originalMode=self.options.azhemothDrill,self.options.speed,self.options.mode
 if az then
  self.options.azhemothDrill,self.options.speed,self.options.mode="full",1,"practice"
 end
 self.seedBox:SetText(tostring(c.seed));self.azSeedOverride=true
 rawStart(self,false,"pull")
 if az then
  self.options.azhemothDrill,self.options.speed,self.options.mode=originalDrill,originalSpeed,originalMode
  self:SaveOptions()
 end
 local m=model(self,c.boss)
 if not m then return false end
 local d={id=c.boss,epoch=c.epoch,model=m,players=#c.names,damage=0,applied=0,appliedBy={},out="p",blocked=true}
 self.wcDuoRun=d
 local s=m.state
 W.controls[s]=d
 if az then s.assisted=true;self.recorded=true;self.rehearsal=nil end
 -- Fan out from the normal start and alternate Keth'rezar's Domain teams.
 if c.role=="guest" then
  s.coopFollower=true
  local angle=(c.slot-2)*2*math.pi/math.max(1,#c.names-1)
  local radius=az and 5 or .15
  s.player.x=s.player.x+radius*math.cos(angle)
  s.player.y=s.player.y+radius*math.sin(angle)
  if c.boss=="kethrezar" and c.slot%2==0 then
   local from=s.player.group
   s.player.group=3-from
   for i=3,#s.raid do
    if s.raid[i].group==s.player.group then s.raid[i].group=from;break end
   end
  end
 end
 self:SetMenuVisible(false)
 return true
end
local function makeHud(self)
 local f=CreateFrame("Frame",nil,self.frame);f:SetSize(390,32);f:SetPoint("TOPLEFT",self.viewport,"TOPLEFT",14,-60)
 f:SetFrameLevel(self.input.frame:GetFrameLevel()+70)
 EL.Theme.Panel(f,EL.Theme.colors.shell)
 local label=f:CreateFontString(nil,"OVERLAY");EL.Theme.Font(label,12,true);label:SetPoint("LEFT",f,"LEFT",10,0)
 label:SetWidth(300);label:SetJustifyH("LEFT")
 local b=UI.CreateButton(f,"Co-op",76,26,function() self:ShowWorldcoreCoop() end)
 b:SetPoint("RIGHT",f,"RIGHT",-4,0)
 f.text=label
 self.wcDuoHud=f
 return f
end
local function showHud(self,c,d)
 local hud=self.wcDuoHud or makeHud(self)
 local r=c.remote
 if self.modal and self.modal:IsShown() then hud:Hide();return end
 hud:Show()
 local status=d.out=="w" and tr("Boss defeated","Boss besiegt") or d.out=="f" and tr("Raid wipe","Raid-Wipe")
  or d.blocked and tr("Paused","Pausiert") or tr("Group","Gruppe")
 local mate=("  |  P%d / %d"):format(c.slot,#c.names)
 local boss=c.role=="guest" and r and r.boss or hp(d.model.state,d.id)
 hud.text:SetText(("%s  |  Boss %.0f%%  |  Raid %.0f%%%s"):format(status,boss,d.raid or 100,mate))
end
local function shareActors(c,s,d,dt,now)
 local actors=s.coopActors or {}
 s.coopActors=actors
 local n=2
 for i=1,#c.names do
  if i~=c.slot then
   n=n+1
   local r=c:Remote(i)
   if not r or now-r.at>2.8 then actors[n]=nil
   else
    local a=actors[n]
    if not a then a={x=r.x,y=r.y,z=r.z,role="ranged",coop=true,label="P"..i};actors[n]=a end
    local t=math.min(1,dt*6)
    a.x,a.y,a.z=a.x+(r.x-a.x)*t,a.y+(r.y-a.y)*t,a.z+(r.z-a.z)*t
    a.yaw,a.moving,a.hp=r.yaw,r.moving and not d.blocked,r.hp
    if d.id=="kethrezar" then a.group,a.inside=(r.area-1)%2+1,r.area>2
    elseif d.id=="xalatath" then a.gateIndex=r.area end
   end
  end
 end
 s.coopActor=actors[3]
end
local function localPause(self,d,s)
 if self.modal and self.modal:IsShown() or self.selectingEncounter or self.options.fullscreen and self.menuVisible then return true end
 if d.pause then return true end
 return d.id=="azhemoth" and (self.loadingScene or s.status=="paused") or false
end
local function setGuestHealth(s,d,r)
 if d.healthPacket==r then return end
 if r.mechanic~=phase(s,d.id) then
  if d.id=="kethrezar" and r.mechanic==2 and s.phase==1 then EL.KethrezarFight.ApplyCoopBossDamage(s,math.max(0,s.bossHP-30))
  elseif d.id=="oracle" and r.mechanic<=4 and r.mechanic>s.phase then EL.OracleFight.FollowPhase(s,r.mechanic)
  elseif d.id=="xalatath" and r.mechanic<=4 and r.mechanic>s.phase then EL.XalatathFight.FollowPhase(s,r.mechanic)
  else return end
 end
 d.healthPacket=r
 s[bossKey(d.id)]=r.boss*(d.id=="azhemoth" and .01 or 1)
 if d.id=="xalatath" and s.phase==3 then s.burstDamage=math.max(0,s.history[#s.history].hp-r.boss) end
 if d.out=="p" and s.result=="won" and r.boss>0 then s.result=nil end
end
local function roundEnd(self,d)
 local c=self.wcDuo
 self:Modal(d.out=="w" and tr("Co-op: boss defeated","Koop: Boss besiegt") or tr("Co-op: raid wipe","Koop: Raid-Wipe"))
 self.modalPage="wcDuoResult"
 self.modal:SetHeight(282);self.modalBody:SetHeight(138)
 self.modalBody:SetText(d.out=="w" and tr("The group defeated the boss. The leader can select the next encounter.",
  "Ihr habt den Boss besiegt. Die Gruppenleitung kann den nächsten Kampf wählen.")
  or tr("The shared pull ended when one training run wiped. The group leader can retry or choose another boss.",
  "Der gemeinsame Pull endet beim Wipe eines Spielers. Der Gruppenlead kann wiederholen oder einen anderen Boss wählen."))
 self:ModalButton(tr("Co-op lobby","Koop-Lobby"),22,192,286,function() self:ShowWorldcoreCoop() end)
 if c.role=="host" then
  local nextBoss=W.order[W.index[d.id]+1]
  local nextId=(d.out=="w" and nextBoss) or d.id
  local label=nextId~=d.id and tr("Next boss","Naechster Boss") or tr("Repeat pull","Pull wiederholen")
  self:ModalButton(label,320,192,286,function()
   if self.wcDuo==c and c:Start(nextId,nextId==d.id and c.seed or nil) then self:CloseModal() end
  end)
 end
end
function UI:Update(dt)
 local c=self.wcDuo
 if not c then return rawUpdate(self,dt) end
 if InCombatLockdown() then self:Hide();return end
 c:Tick()
 if c.role=="idle" then
  local reason=c.reason
  endSession(self,false)
  self:ShowWorldcoreCoop(linkError(reason))
  return rawUpdate(self,dt)
 end
 if c.phase~="running" then
  local ready=c.confirmed
  if self.modalPage=="wcDuo" and (self.wcDuoLatch~=ready or self.wcDuoOffer~=c.sid or self.wcDuoProblem~=c.sendProblem or self.wcRoster~=c.revision) then self:ShowWorldcoreCoop() end
  return rawUpdate(self,dt)
 end
 local d=self.wcDuoRun
 if not d or d.epoch~=c.epoch then
  if not resetLocal(self,c) then endSession(self,true);return end
  d=self.wcDuoRun
 end
 local s,id,r=d.model.state,d.id,c.remote
 local now=GetTime()
 local mine=localPause(self,d,s)
 d.blocked=mine or d.out~="p"
 local failed=false
 if c.role=="host" then
  d.raid=s[raidKey(id)] or 100
  for i=2,#c.names do
   local state=c:Remote(i)
   if not state or state.paused or now-state.at>2.8 then d.blocked=true end
   if state then
    d.raid=math.min(d.raid,state.raid)
    if state.outcome=="f" then failed=true end
    local prior=d.appliedBy[i] or 0
    if state.damage>prior then
     local damage=state.damage-prior
     d.appliedBy[i]=state.damage
     d.applied=d.applied+damage
     if state.mechanic==phase(s,id) and d.out=="p" then W.ApplyDamage(s,id,damage) end
    end
   end
  end
 else
  d.blocked=d.blocked or not r or r.paused or now-r.at>2.8
  if r then d.raid=r.raid;setGuestHealth(s,d,r);d.out=r.outcome end
 end
 local broadcastPause=d.blocked
 -- Do not advance ahead of guests while a resume is still throttled.
 if c.role=="host" and c.lastFlags~="p0" then d.blocked=true end
 shareActors(c,s,d,dt,now)
 -- Render even when frozen, but never let a paused co-op view advance,
 -- fire held shots, or mutate movement state (not even on accumulated ticks).
 local step=math.min(.1,dt)
 if c.role=="guest" and r then
  local lead=r.time+(r.paused and 0 or math.min(now-r.at,1.15))
  local correction=(lead-(s.time or 0))*math.min(1,dt*3)
  step=math.max(0,math.min(.20,step+math.min(step,correction)))
 end
 rawUpdate(self,d.blocked and 0 or step)
 local current=outcome(s,id)
 if c.role=="host" and d.out=="p" then
  if current=="f" or failed then d.out="f"
  elseif current=="w" then d.out="w" end
 end
 -- Guests advertise only their own pause intent. Echoing the host's shared
 -- pause here would deadlock the group on resume.
 c.localState=publish(s,id,d.damage,(c.role=="host" and broadcastPause) or localPause(self,d,s),c.role=="host" and d.raid or s[raidKey(id)] or 100,
  c.role=="host" and d.out or current)
 if c.role=="guest" and d.damagePhase then c.localState.mechanic=d.damagePhase end
 if d.out~="p" and not d.endShown then d.endShown=true;roundEnd(self,d) end
 showHud(self,c,d)
end
function UI:ShowWorldcoreCoop(notice)
 if InCombatLockdown() then return end
 if self.selectingEncounter then self.selectingEncounter=false;self:ApplyLayout() end
 local c=self.wcDuo
 self:Modal(tr("Worldcore co-op beta","Worldcore-Koop-Beta").."  ·  "..EL.VERSION)
 local ready=c and c.confirmed
 self.modalPage="wcDuo";self.wcDuoLatch=ready;self.wcDuoOffer=c and c.sid;self.wcDuoProblem=c and c.sendProblem
 self.wcRoster=c and c.revision
 self.modal:SetHeight(c and c.role=="host" and c.confirmed and 430 or 338)
 self.modalBody:SetHeight(100)
 local info=notice or tr("2–8 players out of combat. Use the same build and WoW group. The leader hosts, everyone else joins. Shared timing, movement and boss progress. Personal mechanics run locally.",
  "2–8 Spieler außerhalb des Kampfes, gleiche Version und WoW-Gruppe. Die Leitung hostet, alle anderen treten bei. Zeit, Bewegung und Bossfortschritt sind gemeinsam. Persönliche Mechaniken laufen lokal.")
 if c then
  local link=ready and ((c.direct and tr("Direct pair","Direktes Duo") or tr("Group","Gruppe"))..("  %d/%d  ·  P%d"):format(#c.names,c.direct and 2 or W.limit,c.slot))
   or c.role=="guest" and c.sid and tr("Host found. Confirming join.","Host gefunden. Warte auf Bestätigung.")
   or c.role=="guest" and tr("Looking for the host.","Suche nach dem Host.")
   or tr("Waiting for players.","Warte auf Mitspieler.")
  info=c.sendProblem and not ready and linkError(c.sendProblem) or link
  if #c.names>1 then
   for i,name in ipairs(c.names) do
    info=info..((i-1)%4==0 and "\n" or "    ").."P"..i.." "..name:match("^[^-]+")
   end
  end
  info=info.."\n"..tr("All players need this build. Check the link with /el coopstatus.",
   "Alle brauchen diese Version. Verbindung prüfen mit /el coopstatus.")
 end
 self.modalBody:SetText(info)
 if not c then
  self:ModalButton(tr("Host","Hosten"),22,184,286,function() self:WorldcoreCoopConnect(true) end)
  self:ModalButton(tr("Join","Beitreten"),320,184,286,function() self:WorldcoreCoopConnect(false) end)
 elseif c.role=="host" and c.confirmed then
  for i,id in ipairs(W.order) do
   self:ModalButton(W.names[i],22+(i-1)%2*298,164+math.floor((i-1)/2)*41,286,function()
    if self.wcDuo==c and c:Start(id) then self:CloseModal();c:Tick() end
   end)
  end
 end
 if c then
  local y=c.role=="host" and c.confirmed and 337 or 225
  self:ModalButton(tr("Leave co-op","Koop verlassen"),22,y,286,function() endSession(self,true);self:ShowWorldcoreCoop() end)
  if self.wcDuoRun and self.wcDuoRun.out=="p" then
   self:ModalButton(tr("Back to pull","Zurück zum Pull"),320,y,286,function() self:CloseModal() end)
  end
 end
end
function UI:WorldcoreCoopConnect(host)
 local c=W.Get()
 if not c then self:ShowWorldcoreCoop(tr("Addon messaging is unavailable.","Addon-Nachrichten sind nicht verfügbar."));return end
 local ok,reason
 if host then ok,reason=c:Host() else ok,reason=c:Join() end
 if not ok then
  if reason~="leader" and reason~="group" then self:ShowWorldcoreCoop(linkError(reason));return end
  self:ShowWorldcoreCoop(host and tr("Join a WoW group and be its leader to host.","Zum Hosten musst du eine WoW-Gruppe leiten.")
   or tr("Join the leader's WoW group before joining the drill.","Tritt zuerst der WoW-Gruppe der Trainingsleitung bei."))
  return
 end
 self.wcDuo=c
 self:ShowWorldcoreCoop()
end
function UI:Start(repeatRun,checkpoint)
 if self.wcDuo then return self:ShowWorldcoreCoop() end
 return rawStart(self,repeatRun,checkpoint)
end
function UI:SelectEncounter(id)
 if self.wcDuo then endSession(self,true) end
 return rawSelect(self,id)
end
function UI:SelectDrill(i)
 if self.wcDuo then return self:ShowWorldcoreCoop() end
 return rawDrill(self,i)
end
local rawHide,rawPause,rawRevive,rawFocus=UI.OnHide,UI.TogglePause,UI.Revive,UI.PauseForFocus
function UI:PauseForFocus(reason)
 local d=self.wcDuoRun
 if not d then return rawFocus(self,reason) end
 d.pause=true;self.input:Release();self:Notice(reason)
end
function UI:OnHide() endSession(self,true);return rawHide(self) end
function UI:TogglePause()
 local d=self.wcDuoRun
 if d then
  local sim=d.id=="azhemoth" and d.model
  if not d.pause and sim and sim.state.status=="paused" and not self.menuVisible and not (self.modal and self.modal:IsShown()) then
   if self.loadingScene or self.renderFailure then self:Notice(tr("Arena not ready yet.","Arena noch nicht bereit."));return end
   sim:SetPaused(false)
  else d.pause=not d.pause end
  self.input:Clear();self.input:Acquire();return
 end
 return rawPause(self)
end
function UI:Revive()
 if self.wcDuoRun then
  if self.wcDuoRun.id=="azhemoth" and self.wcDuoRun.out=="p" and not self.wcDuoRun.blocked then return rawRevive(self) end
  return self:ShowWorldcoreCoop()
 end
 return rawRevive(self)
end
local rawExplain=UI.ExplainWorldcoreFailure
function UI:ExplainWorldcoreFailure(sim,token,name,detail,wipe,lookback)
 local d=self.wcDuoRun
 if not d or d.model~=sim then return rawExplain(self,sim,token,name,detail,wipe,lookback) end
 if d.seen==token or self.modal and self.modal:IsShown() or d.out~="p" then return end
 d.seen=token
 self:Modal(tr("Co-op: ","Koop: ")..(name or tr("Mechanic","Mechanik")))
 self.modal:SetHeight(282);self.modalBody:SetHeight(140);self.modalBody:SetText(detail or "")
 local label=tr("Continue together","Gemeinsam weiterspielen")
 self:ModalButton(label,22,195,286,function()
  self:CloseModal()
  if d.id=="azhemoth" and sim.state.player.dead and d.out=="p" then rawRevive(self) end
 end)
end
local function guard(name)
 local raw=UI[name]
 if not raw then return end
 UI[name]=function(self,...)
  local d=self.wcDuoRun
  if d and d.blocked then return end
  return raw(self,...)
 end
end
for _,name in ipairs({"UseSelectedAbility","UseAbility","WorldcoreSoloAction","ArchaedasKick","ArchaedasUse"}) do guard(name) end
