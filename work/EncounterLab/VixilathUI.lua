local _,EL=...
local F=EL.VixilathFight
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function both(en,de) return function() return tr(en,de) end end
local reasons={
 nearCrystal={"Someone else's crystal erupted next to you. Leave room between circles.","Ein fremder Kristall ist direkt neben dir ausgebrochen. Halt Abstand zu den anderen Kreisen."},
 runnerLane={"Your crystal blocks a cargo lane. Drop it near the marked cluster, not by a cannon or bridge edge.","Dein Kristall blockiert den Transportweg. Leg ihn beim markierten Pulk ab, nicht an der Kanone oder am Brückenrand."},
 crystal={"Your cargo clipped an Umbral Formation. Pick a clear side lane before you run back.","Deine Munition hat einen Kristall berührt. Such vor dem Rückweg eine freie Seitenbahn."},
 miasma={"Your cargo hit a Cosmic Miasma pool. Route around the purple footprint.","Deine Munition hat eine Miasma-Pfütze berührt. Lauf um die violette Fläche herum."},
 expiry={"Your ammunition timed out before it was loaded. Go straight to the matching cannon on a clear route.","Deine Munition ist vor dem Laden abgelaufen. Lauf auf freier Strecke direkt zur passenden Kanone."},
 edge={"You fell off the bridge. Leave room for the crystal knockback and avoid hugging the rail.","Du bist von der Brücke gefallen. Lass Platz für den Rückstoß der Kristalle und lauf nicht direkt am Rand."},
 bat={"A Winged Horror hit the carrier and detonated the ammunition. Kick or dodge the marked cast.","Ein Winged Horror hat den Träger getroffen. Kick den Cast oder weich der markierten Bahn aus."},
 spit={"Void Spit struck you: 20s of damage and 50% slow. Interrupt the Winged Horror before it finishes.","Void Spit hat dich getroffen: 20 Sek. Schaden und 50% Verlangsamung. Kick den Winged Horror rechtzeitig."},
 leap={"Frantic Leap stunned you. Stun the Burrower before its leap lands.","Frantic Leap hat dich betäubt. Stunne den Burrower, bevor er springt."},
 leapCargo={"Frantic Leap stunned you and destroyed your cargo. Stun the Burrower before it lands.","Frantic Leap hat dich betäubt und die Munition zerstört. Stunne den Burrower vor dem Sprung."},
 cast={"Dark Force hits the first player in its path. Step out of the line or kick the Horror before it fires.","Dark Force trifft den ersten Spieler in der Bahn. Raus aus der Linie oder kick den Horror vor dem Abschuss."},
 cover={"Omega Beam hit you outside Aegis. Put the dome off the boss, then stand inside it and away from the frontal.","Omega Beam hat dich ohne Aegis getroffen. Stell die Kuppel neben den Boss und bleib drinnen, aber aus der Frontale."},
 beam={"The raid took Omega Beam without enough protection. Load and fire an Aegisguard Canister before it starts.","Der Raid war beim Omega Beam nicht geschützt. Lad die Kanone und schieß vor dem Strahl eine Aegis-Kuppel."},
 onBoss={"Your Aegis dome covered the boss too. Put it just in front of or to the side of the boss.","Deine Aegis-Kuppel hat auch den Boss geschützt. Setz sie vor oder neben ihn, ohne seinen Mittelpunkt zu treffen."},
 alone={"The Cosmic Collision did not have enough soakers. Join the marked circle and keep its pool away from cargo routes.","Cosmic Collision wurde von zu wenigen Spielern geteilt. Geh in den Kreis und halte den Transportweg frei."},
 pool={"You stood in Cosmic Miasma. Leave the pool after the soak, especially if you are collecting ammunition next.","Du standest nach dem Soak im Miasma. Raus aus der Pfütze, besonders wenn du danach Munition holst."},
 timeout={"Your cannon window expired. Get the matching ammo, load it, then use the shot assigned to this window.","Deine Kanone ist abgelaufen. Hol die passende Munition, lade sie und nutze den für dieses Fenster vorgesehenen Schuss."},
 tank={"Voidclaw Slam clipped you near the tank. Stay away from the assigned tank when it hits.","Voidclaw Slam hat dich neben dem Tank getroffen. Lass dem aktiven Tank Platz."},
 spire={"Too many Umbral Formations kept pulsing. Keep them grouped, then use Destabilize to clear them.","Zu viele Kristalle haben weiter gepulst. Leg sie zusammen und räum sie mit Destabilize ab."},
 finish={"The boss survived the final practice damage window. Use Titanshell for damage and keep cannons on schedule.","Der Boss hat das letzte Trainingsfenster überlebt. Nutz Titanshell für Schaden und halte die Kanonenfenster ein."},
}
local function why(k)
 local r=reasons[k] or reasons.spire
 return tr(r[1],r[2])
end
local function controlCast(s)
 local wing
 for _,a in ipairs(s.adds) do
  if a.hp>0 and a.ends and a.target==s.player then
   if a.cast=="leap" then return a end
   if a.cast=="spit" and a.selfKick then wing=a end
  end
 end
 return wing
end
local function coach(s)
 local p=s.player
 local name,action,detail,badge,next,at
 local function event(k,when)
  if when and when>=s.time and (not at or when<at) then next,at=k,when end
 end
 for _,e in ipairs(s.events) do if F.names[e.key] then event(F.names[e.key],e.at) end end
 if s.soak then event(F.names.soak,s.soak.ends) end
 if p.ammo then event(tr("Cargo expires","Munition läuft ab"),p.ammo.expires) end
 local control=controlCast(s)
 local gunner,runner
 for _,c in ipairs(s.cannons) do
  if c.ownGunner and c.mode=="loaded" then gunner=c;event(F.names[c.plan],c.aimAt) end
  if c.ownRunner and c.mode=="primed" then runner=c end
 end
 if s.result then
  name=s.result=="won" and tr("Pull complete","Pull geschafft") or tr("Raid wipe","Raid-Wipe")
  action=s.result=="won" and tr("Vixilath defeated.","Vixilath besiegt.") or why(s.failKey)
  detail=tr("%d cannon shots / %d crystals cleared / %d kicks","%d Kanonenschüsse / %d Kristalle geräumt / %d Kicks"):format(s.cannonShots,s.shatters,s.playerKicks)
 elseif s.beam then
  name=F.names.beam
  action=s.dome and tr("Get INSIDE the gold dome. Stay out of the central beam.","IN die goldene Kuppel. Bleib aus der mittleren Strahlbahn.")
   or tr("No dome active. Fire Aegis or use Personal now.","Keine Kuppel aktiv. Schieß Aegis oder zieh jetzt Personal.")
  detail=tr("Aegis cuts damage by 60% for everyone inside, even the boss.","Aegis senkt den Schaden für alle in der Kuppel um 60%, auch für den Boss.")
  badge=F.AegisMultiplier(s,p)<1 and tr("INSIDE AEGIS","IN AEGIS") or tr("DANGER","GEFAHR")
 elseif (p.stunnedUntil or 0)>s.time then
  name=F.names.leap
  action=tr("Stunned for %.1fs.","Noch %.1f Sek. betäubt."):format(p.stunnedUntil-s.time)
  detail=why("leap")
 elseif control and control.cast=="leap" then
  name=F.names.leap
  action=tr("Stun the Voidbound Burrower now.","Stunne jetzt den Voidbound Burrower.")
  detail=tr("The leap follows its target and can destroy carried ammo.","Der Sprung folgt seinem Ziel und kann getragene Munition zerstören.")
  event(name,control.ends)
  badge=tr("ON YOU","AUF DIR")
 elseif control then
  name=F.names.spit
  action=tr("Kick the Winged Horror now.","Kick jetzt den Winged Horror.")
  detail=tr("Void Spit slows you by 50% and ticks for 20s.","Void Spit verlangsamt dich um 50% und verursacht 20 Sek. lang Schaden.")
  event(name,control.ends)
  badge=tr("INTERRUPT","UNTERBRECHEN")
 elseif p.ammo then
  name=F.names.ammo
  action=tr("Carry to cannon %d and press Load.","Zu Kanone %d tragen und Laden drücken."):format(p.ammo.cannon)
  detail=tr("Follow the open side lane. Crystals, pools and casts can destroy your cargo.",
   "Nimm die freie Seitenbahn. Kristalle, Pfützen und Casts können die Munition zerstören.")
  badge=tr("CARRYING","DU TRÄGST")
 elseif gunner then
  name=F.names[gunner.plan]
  action=tr("Cannon %d is loaded. Prepare %s.","Kanone %d ist geladen. Bereite %s vor."):format(gunner.id,F.names[gunner.plan])
  if gunner.plan=="dome" then
   detail=tr("Aim on the gold raid marker, away from the boss. Fire just before Omega begins.",
    "Ziel auf die goldene Raidmarkierung, nicht auf den Boss. Schieß kurz bevor Omega beginnt.")
  elseif gunner.plan=="clear" then
   detail=tr("Realmbreaker gives everyone 12s to clear crystals by touch.","Mit Realmbreaker kann jeder 12 Sek. lang Kristalle durch Berühren räumen.")
  else
   detail=tr("Aim at the boss: it takes 50% more damage for 20s.","Ziel auf den Boss: Er nimmt 20 Sek. lang 50% mehr Schaden.")
  end
  badge=tr("YOUR CANNON","DEINE KANONE")
 elseif runner then
  name=F.names.prime
  action=tr("Run to the blue rear cache for cannon %d.","Lauf zur blauen Kiste hinten für Kanone %d."):format(runner.id)
  detail=tr("Pick up, carry and load. The next player operates the cannon.","Hol und lad die Munition. Der nächste Spieler bedient die Kanone.")
  badge=tr("YOUR CARGO","DEINE MUNITION")
 elseif p.destabilize>s.time then
  name=F.names.clear
  action=tr("Run through the crystals while Destabilize lasts.","Lauf durch die Kristalle, solange Destabilize aktiv ist.")
  detail=tr("Your remaining clear window: %.0fs.","Dein verbleibendes Räumfenster: %.0fs."):format(p.destabilize-s.time)
 elseif s.soak then
  name=F.names.soak
  action=s.soak.own and tr("Your soak: bring it to the group, not a cargo lane.","Dein Soak: Bring ihn zur Gruppe, nicht in den Transportweg.")
   or tr("Step into the blue soak circle, then leave the pool.","Geh zum Soaken in den blauen Kreis und danach aus der Pfütze.")
  detail=tr("A shared hit leaves a smaller growing pool.","Ein geteilter Treffer hinterlässt eine kleinere wachsende Pfütze.")
 else
  local m
  for _,o in ipairs(s.marks) do if o.own then m=o;break end end
  if m then
   name=F.names.crystal
   action=tr("Your crystal: drop at the green spot by the cluster.","Dein Kristall: Leg ihn am grünen Punkt beim Pulk ab.")
   detail=tr("Watch the knockback. Keep the bridge edges free for carriers.","Achte auf den Rückstoß. Halt die Seiten für Munitionsträger frei.")
   badge=tr("ON YOU","AUF DIR")
  else
   local a
   for _,o in ipairs(s.adds) do if o.hp>0 and o.selfKick and o.ends and o.cast=="force" then a=o;break end end
   name=a and F.names.add or F.names.spire
   action=a and tr("Interrupt the Winged Horror or dodge its marked hit.","Kick den Winged Horror oder weich dem markierten Treffer aus.")
    or tr("Keep shooting. Don't block the cargo lanes.","Schieß weiter. Halt die Transportwege frei.")
   detail=a and tr("The cast can destroy carried ammunition.","Der Cast kann getragene Munition zerstören.")
    or tr("%d active crystals. Realmbreaker clears them with contact.","%d aktive Kristalle. Mit Realmbreaker kannst du sie durch Berühren räumen."):format(s.crystalCount or 0)
  end
 end
 return name,action,detail,not s.result and at and (tr("Next: ","Danach: ")..next..(" / %.1fs"):format(at-s.time)) or "",badge
end
local function notify(ui,ok,err)
 if ok then return end
 local text=err=="range" and tr("Move closer to the matching cache or cannon.","Geh näher an die passende Kiste oder Kanone.")
  or err=="repeat" and tr("This cannon can't repeat its last shell.","Diese Kanone kann ihren letzten Schuss nicht wiederholen.")
  or err=="stunned" and tr("You are stunned.","Du bist betäubt.")
 or err=="noLeap" and tr("No leaping Burrower in range.","Kein springender Burrower in Reichweite.")
 or err=="exhausted" and tr("Your device lockout is active; an ally must operate it.","Dein Geräte-Debuff läuft; ein Mitspieler muss sie bedienen.")
  or tr("Not ready or no interruptible cast in range.","Nicht bereit oder kein kickbarer Cast in Reichweite.")
 ui:Notice(text)
end
local function action(ui,id,x,y)
 local f=ui.wcSoloFight
 if id=="kick" then notify(ui,f:Kick())
 elseif id=="stun" then notify(ui,f:Stun())
 elseif id=="aim" then
  ui.aiming="vixDome"
  ui:Notice(tr("Click the floor to place Aegis, or click Raid Marker.","Klick auf den Boden für Aegis oder auf Raidmarkierung."))
 elseif id=="dome" then
  ui.aiming=nil
  if x then notify(ui,f:Interact("dome",x/F.scale,y/F.scale))
  else notify(ui,f:Interact("dome",.10,.26)) end
 else notify(ui,f:Interact(id)) end
end
EL.WorldcoreSoloSpecs.vixilath={
 id="vixilath",short="Vixilath",title="Vixilath / Heroic",fight=F,scene=EL.VixilathScene,
 healthColor={.40,.28,.82,1},coach=coach,why=why,worldAim="vixDome",aimAction="dome",action=action,kick=true,
 phase=function(s) return tr("Bridge","Brücke")..(" / %d"):format(s.cycle) end,
 cast=function(ui,s)
  if s.beam then return "Omega Beam",math.max(0,s.beam.ends-s.time),10 end
  for _,e in ipairs(s.events) do
   if e.key=="beam" and e.at-s.time<8 then return "Omega Beam",math.max(0,e.at-s.time),8 end
  end
  local control=controlCast(s)
  if control then
   local span=control.cast=="leap" and 5 or F.spitDuration
   local action=control.cast=="leap" and tr("Stun","Stun") or ("Kick [%s]"):format(ui.input:BindingLabel("kick"))
   return F.names[control.cast].."  /  "..action,math.max(0,control.ends-s.time),span
  end
  for _,a in ipairs(s.adds) do
   if a.hp>0 and a.ends and a.selfKick and a.cast=="force" then
    local range=(a.x-s.player.x)^2+(a.y-s.player.y)^2<.47^2
    local action=range and s.nextKick<=s.time and ("Kick [%s]"):format(ui.input:BindingLabel("kick")) or tr("Move","Ausweichen")
    return "Dark Force  /  "..action,math.max(0,a.ends-s.time),2.6
   end
  end
 end,
 badge=function(s)
  if s.player.ammo then return ("AMMO %.0fs"):format(math.max(0,s.player.ammo.expires-s.time)) end
  if s.player.destabilize>s.time then return ("CLEAR %.0fs"):format(s.player.destabilize-s.time) end
 end,
 help=both("Heroic / Ranged DPS. Load the two cannons from rear caches. Aegis protects the raid but also enemies inside. Use Realmbreaker to clear crystals. F shoots. The control bar handles cargo, cannon shots, kicks and stuns.",
  "Heroisch / Range-DD. Lad beide Kanonen von den hinteren Kisten. Aegis schützt den Raid, aber auch Gegner in der Kuppel. Mit Realmbreaker räumst du Kristalle. F schießt; unten sind Munition, Kanonen, Kick und Stun."),
 checkpoints={{"pull",both("Full pull","Ganzer Pull"),both("Pull","Pull")},
  {"omega",both("First Omega Beam","Erster Omega Beam"),both("Omega","Omega")},
  {"cargo",both("Cargo delivery","Munition tragen"),both("Cargo","Munition")},
  {"clear",both("Realmbreaker cleanup","Kristalle räumen"),both("Clear","Räumen")}},
 actions={{"get",both("Take ammo","Holen")},{"load",both("Load","Laden")},{"aim",both("Aim Aegis","Aegis zielen")},
  {"dome",both("Raid Marker","Raidmarker")},{"amp",both("Titanshell","Titanshell")},{"clear",both("Realmbreaker","Realmbreaker")},{"kick",both("Kick [T]","Kick [T]")},{"stun",both("Stun","Stun")}},
}
