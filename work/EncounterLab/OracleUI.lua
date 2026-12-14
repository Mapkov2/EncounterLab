local _,EL=...
local F=EL.OracleFight
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function both(en,de) return function() return tr(en,de) end end
local N=F.names
local notes={
 rift={"Stand in YOUR blue rift until it closes.","Bleib in DEINEM blauen Riss, bis er geschlossen ist.",
  "One player is enough. Step out for a beam, then finish the soak.","Eine Person reicht. Bei einem Strahl kurz raus, dann weiter soaken."},
 hole={"Move on to the remaining rifts.","Kümmere dich um die verbliebenen Risse.",
  "An unsoaked rift turns into a Black Hole that keeps damaging the raid.","Ein offener Riss wird zu einem Schwarzen Loch und schadet dem Raid dauerhaft."},
 threads={"Dodge the bright blue lines, then get back in.","Weich den hellblauen Linien aus und geh dann wieder rein.",
  "The line previews light up before they deal damage. Finished rifts don't create a line in the trainer.","Die Linien leuchten vor dem Treffer auf. Geschlossene Risse erzeugen hier keine Linie."},
 discharge={"Give the tank with Dark Discharge space.","Gib dem Tank mit Dark Discharge Platz.",
  "The marked tank takes it out. Keep soaking away from the impact.","Der markierte Tank trägt es raus. Soake mit Abstand zum Einschlag."},
 phantom={"Kick only the Phantasm linked to you.","Kick nur das Phantasm, das mit dir verbunden ist.",
  "Devour Soul ticks and absorbs healing. Your kick ends it but starts a stacking raid DoT. Wait for the previous burst.","Devour Soul tickt und absorbiert Heilung. Dein Kick beendet das, löst aber einen stapelbaren Raid-DoT aus. Warte den vorigen Puls ab."},
 shade={"Kite the red tether toward the group without getting caught.","Kite das Add am roten Band zur Gruppe, ohne dich erwischen zu lassen.",
  "Ravenous Shades can be killed. Keep moving and shoot when they're in range.","Ravenous Shades sind tötbar. Bleib in Bewegung und schieß aus der Nähe."},
 calamity={"Brace for Calamity. The first vision starts on the timer.","Mach dich für Calamity bereit. Die erste Vision startet nach Timer.",
  "The Oracle's health is saved until both visions are defeated.","Die HP von The Oracle bleiben bis nach den beiden Visionen gespeichert."},
 rally={"Burn Turalyon and pick up the incoming adds.","Mach Schaden auf Turalyon und kümmer dich um die Adds.",
  "The raid takes out most adds. Marked Battlemages are your kick.","Der Raid übernimmt die meisten Adds. Den markierten Battlemage kickst du."},
 blind={"Interrupt the marked Lightforged Battlemage.","Unterbrich den markierten Lightforged Battlemage.",
  "Blinding Light disorients the raid if it completes.","Wenn Blinding Light durchgeht, verliert der Raid die Kontrolle."},
 hammer={"You have Light's Hammer. Drop it away from enemies.","Du hast Light's Hammer. Leg ihn abseits von Gegnern ab.",
  "The pool hurts players and heals enemies standing inside it.","Die Fläche schadet Spielern und heilt Gegner, die darin stehen."},
 leap={"Move out of the warrior's landing circle.","Geh aus dem Landekreis des Warriors.",
  "Ardent Leap applies a bleed if it catches you.","Ardent Leap lässt dich bluten, wenn du getroffen wirst."},
 atone={"Stay out of the frontal. The tank mitigates it.","Meide den Frontal. Der Tank reduziert den Treffer.",
  "Each extra hit adds raid damage. Use Personal if it overlaps another mechanic.","Jeder zusätzliche Treffer macht Raidschaden. Bei Überlappung kann ein Personal helfen."},
 hymn={"Keep damage on Arator. Let healers heal the spirits.","Mach weiter Schaden auf Arator. Lass die Heiler die Geister hochheilen.",
  "If an unfinished Loneliness Manifest reaches Arator, it damages and stuns the raid.","Erreicht ein ungeheilter Loneliness Manifest Arator, schadet und betäubt er den Raid."},
 waves={"Get out of the two golden wedges.","Geh aus den zwei goldenen Keilen.",
  "Move into an unlit lane while the healers handle the spirits.","Lauf in einen unbeleuchteten Bereich, während die Heiler die Geister versorgen."},
 memory={"Keep damage on Arator. Avoid the gold wedges.","Mach Schaden auf Arator und weich den goldenen Keilen aus.",
  "These spirits are friendly healing targets, not enemies.","Diese Geister sind freundliche Heilziele, keine Gegner."},
 release={"Recover after the knockback and get ready to rotate.","Fang den Rückstoß ab und bereite dich aufs Mitlaufen vor.",
  "The Oracle is now free; his beam can turn either way.","The Oracle ist jetzt frei. Sein Strahl kann in beide Richtungen drehen."},
 beam={"Move ahead of the sweeping purple beam.","Lauf vor dem rotierenden violetten Strahl her.",
  "Watch which way it turns. Keep moving until the sweep is actually over.","Achte auf die Drehrichtung. Lauf weiter, bis der Strahl wirklich aufhört."},
 shatteredMind={"Disoriented after missing Mind Crush.","Du hast Mind Crush verpasst und bist desorientiert.",
  "Shattered Mind lasts 10 seconds. Stack on the tank before the next hit.","Shattered Mind dauert 10 Sekunden. Stell dich beim nächsten Treffer zum Tank."},
 mind={"Stack on the blue tank ring, then leave the mist.","Stell dich zum Tank in den blauen Ring. Danach sofort raus aus dem Nebel.",
  "Mind Crush splits damage. Players outside are disoriented for 10 seconds; the leftover mist silences.","Mind Crush teilt den Schaden. Wer draußen steht, wird desorientiert. Der Nebel danach bringt dich zum Schweigen."},
 deadline={"Keep shooting before the vision reaches 100 energy.","Mach weiter Schaden, bevor die Vision 100 Energie erreicht.",
  "At full energy the remaining vision wipes the raid.","Bei voller Energie führt eine noch lebende Vision zum Wipe."},
 enrage={"Keep damage on The Oracle and close your rifts.","Mach weiter Schaden auf The Oracle und schließ deine Risse.",
  "Stay within reach of the raid for Mind Crush and watch the beam direction.","Bleib für Mind Crush in Reichweite des Raids und achte auf die Drehrichtung des Strahls."},
}
local why={
 unsoaked={"Your rift grew into a Black Hole. Soak it early, leave briefly for Threads, then step back in.","Dein Riss ist zum Schwarzen Loch geworden. Soake früh, weich den Threads kurz aus und geh wieder rein."},
 missedKick={"Your Phantasm completed its channel. Only you can kick the add tethered to you.","Dein Phantasm hat durchgecastet. Nur du kannst das Add an deinem Band kicken."},
 stacked={"Your kick overlapped an active Phantasmal Burst. Wait for the previous burst to finish.","Dein Kick hat sich mit einem Phantasmal Burst überschnitten. Warte, bis der vorige Puls abgeklungen ist."},
 caught={"Your Ravenous Shade reached you. Kite it instead of standing still or running into it.","Dein Ravenous Shade hat dich erreicht. Kite ihn, statt stehenzubleiben oder in ihn hineinzulaufen."},
 missedSoak={"You were outside the Mind Crush soak when it went off. Stack on the tank, then step out of Void Mist.","Beim Treffer von Mind Crush warst du nicht im Soak. Geh zum Tank und danach aus dem Void Mist."},
 mist={"The Void Mist stayed after Mind Crush. Leave as soon as the soak resolves.","Der Void Mist blieb nach Mind Crush liegen. Geh direkt nach dem Soak raus."},
 healBoss={"Light's Hammer healed nearby enemies. Bait the impact farther out next time.","Light's Hammer hat Gegner in seiner Nähe geheilt. Leg den Einschlag weiter draußen ab."},
}
local phases={"Contained","Turalyon","Arator","Desolation"}
local boss={"The Oracle","Turalyon","Arator","The Oracle"}
local function coach(s)
 local focus,next=F.Focus(s)
 local key=focus.key
 if s.phase==2 and focus.ends==s.time then key="rally" end
 if s.phase==4 and not s.result and s.time-s.entered<2 then key="release" end
 if s.result then
  return s.result=="won" and tr("The Oracle defeated","The Oracle besiegt") or tr("Raid wiped","Raid gewipet"),
   tr("Use Practice to replay a phase or start another pull.","Unter Übungen kannst du eine Phase oder den ganzen Pull neu starten."),"",""
 end
 local note=notes[key] or notes.enrage
 local name=N[key] or key
 if key=="mind" then name="Mind Crush / Mindshatter Assault" end
 local badge=focus.own and tr("YOUR ASSIGNMENT","DEINE AUFGABE") or nil
 if key=="phantom" and s.devourLink then
  local left,slot=F.KickWindow(s)
  if left then
   local action=left>0 and tr("Hold your kick for %.1fs. Let the raid recover.","Kick in %.1f Sek. Lass den Raid erst hochheilen."):format(left)
    or tr("Kick the Phantasm at the end of your link now.","Kick jetzt das Phantasm am Ende deiner Linie.")
   return name,action,tr(note[3],note[4]),tr("Kick order %d / 4","Kick-Reihenfolge %d / 4"):format(slot),
    tr("HEALING ABSORB","HEILABSORB")
  end
 end
 if key=="shatteredMind" then badge=tr("DISORIENTED %.1fs","DESORIENTIERT %.1fs"):format(math.max(0,focus.ends-s.time)) end
 if s.beam and s.mind then badge=tr("CRITICAL OVERLAP","KRITISCHE ÜBERLAPPUNG") end
 local t=next and (tr("Next: ","Danach: ")..(N[next.key] or next.key)..(" / %.1fs"):format(math.max(0,next.at-s.time))) or ""
 return name,tr(note[1],note[2]),tr(note[3],note[4]),t,badge
end
EL.WorldcoreSoloSpecs.oracle={
 id="oracle",short="The Oracle",title="The Oracle / Heroic",fight=F,scene=EL.OracleScene,
 healthColor={.49,.28,.84,1},coach=coach,kick=true,
 healthName=function(s) return boss[s.phase] end,
 why=function(k)
  local q=why[k]
  if q then return tr(q[1],q[2]) end
  q=notes[k] or notes.enrage
  return tr(q[1].." "..q[3],q[2].." "..q[4])
 end,
 phase=function(s) return phases[s.phase] end,
 badge=function(s)
  if s.phase==2 or s.phase==3 then return ("%d / 100 ENERGY"):format(math.floor(s.energy)) end
 end,
 cast=function(ui,s)
  local c=F.ActiveCast(s)
  if c then
   return N[c.key]..(c.add and (" / Kick [%s]"):format(ui.input:BindingLabel("kick")) or ""),math.max(0,c.ends-s.time),c.ends-c.start
  end
  if s.mind then return "Mind Crush",math.max(0,s.mind.ends-s.time),6 end
 end,
 action=function(ui,id)
  if id=="kick" and not ui.wcSoloFight:Kick() then
   ui:Notice(tr("No assigned cast in range, or Kick is on cooldown.","Kein zugeteilter Cast in Reichweite oder Kick ist noch auf Abklingzeit."))
  end
 end,
 help=both("Heroic / Ranged DPS. Soak your rifts, stagger kicks, beat both visions and stay ahead of the final beam. Each vision and the final phase can be practiced separately.",
  "Heroisch / Range-DD. Soake deine Risse, staffel die Kicks, besieg beide Visionen und lauf vor dem finalen Strahl her. Visionen und Finale sind einzeln übbar."),
 checkpoints={{"pull",both("Full pull","Ganzer Pull"),both("Pull","Pull")},
  {"turalyon",both("Vision: Turalyon","Vision: Turalyon"),both("Turalyon","Turalyon")},
  {"arator",both("Vision: Arator","Vision: Arator"),both("Arator","Arator")},
  {"final",both("Final phase: Desolation","Schlussphase: Desolation"),both("Final","Finale")}},
 actions={{"kick",both("Kick [T]","Kick [T]")}},
}

