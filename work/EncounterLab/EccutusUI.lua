local _,EL=...
local F=EL.EccutusFight
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function both(en,de) return function() return tr(en,de) end end
local reasons={
 spawn={"A Titanic Matrix spawned on you. Clear the small warning circles before they finish.","Eine Titanic Matrix ist auf dir erschienen. Raus aus den kleinen Warnkreisen, bevor sie auslösen."},
 drop={"Your matrix landed away from its group. Use the amber marker to make a row or tight cluster for the next weapon.","Deine Matrix lag abseits. Nutz die goldene Markierung für eine Reihe oder einen engen Pulk, je nach Waffe."},
 aim={"Your weapon missed the matrices. Move until the target matrices glow cyan; then hold the aim until it resolves.","Deine Waffe hat die Matrizen verfehlt. Beweg dich, bis die Zielmatrizen türkis leuchten, und halte die Position bis zum Auslösen."},
 ricochet={"A matrix on your arrow route survived. Adjust your position to line up the incoming and outgoing gold segments, then hold.","Eine Matrix auf deiner Pfeilroute blieb stehen. Richte beide goldenen Abschnitte aus und halte die Position."},
 cross={"Someone else's weapon hit you. Stay out of the other marked lines.","Die Waffe eines Mitspielers hat dich getroffen. Bleib aus den anderen markierten Linien."},
 decoy={"After the dispel the blade charges your old position. Sidestep as soon as the decoy appears.","Nach dem Dispel trifft die Klinge deine alte Position. Geh zur Seite, sobald der Decoy erscheint."},
 inside={"You were inside the surge. Spread around the matrices so the circle covers them without covering you.","Du standest beim Einschlag im Staff-Kreis. Verteilt euch so um die Matrizen, dass der Kreis sie abdeckt und euch ausspart."},
 cone={"The tank frontal hit you. Let the tank point it at matrices and stay behind the boss.","Der Tankfrontal hat dich getroffen. Der Tank richtet ihn auf Matrizen; du bleibst hinter dem Boss."},
 wall={"A moving panel hit you. Step through a gap to avoid the slow during an assignment.","Ein Wandsegment hat dich erwischt. Geh durch eine Lücke, damit der Slow deine nächste Zuweisung nicht erschwert."},
 lens={"Lens Flare has no gaps. Clear matrices first, then cross at least 8 yd from others to avoid splashing them.","Lens Flare hat keine Lücken. Räum die Matrizen ab und geh mit mindestens 8 m Abstand zu anderen durch die Wand."},

 stacks={"You stayed in the forge beam too long. Step out after about eight stacks so the next soaker can take it.","Du standest zu lange im Schmiedestrahl. Geh bei etwa acht Stapeln raus und lass den nächsten Soaker übernehmen."},
 missed={"Your assigned beam was not intercepted during your turn. Enter the amber lane early, then swap out with the next soaker.","Dein Schmiedestrahl wurde in deinem Fenster nicht geblockt. Geh früh in die goldene Bahn und wechsle dann mit dem nächsten Soaker."},
 forge={"Unblocked beams charged the forge, overwhelming the raid. Intercept your assigned beam at the start of each forge window.","Zu viele ungebremste Strahlen haben die Schmiede geladen. Blocke die zugewiesene Bahn zu Beginn des Schmiedefensters."},
 finish={"The final weapon finished before the kill. Clear matrices earlier and keep firing during the Forge Order damage window.","Die letzte Waffe war vor dem Kill fertig. Räum Matrizen früher ab und schieß beim Schadensfenster während Forge Order weiter."},
 overload={"Lens Flare destroyed too many active matrices at once. Clear more before the sweep, using the current weapon.","Lens Flare hat zu viele aktive Matrizen gleichzeitig zerstört. Räum vor der Wand mit der aktuellen Waffe mehr davon ab."},
 static={"Overlapping raid damage was not recoverable. Check whether any matrices detonated or soak stacks carried over.","Der überlappende Raidschaden war zu hoch. Prüfe, ob Matrizen detoniert sind oder hohe Soak-Stapel übrig waren."}
}
local function why(k)
 local r=reasons[k] or reasons.static
 return tr(r[1],r[2])
end
local function coach(s)
 local p=s.player
 local name,action,detail,badge,next,at
 local function event(k,when)
  if when and when>=s.time and (not at or when<at) then at=when;next=k end
 end
 local m,q,f=s.matrixCast,s.weapon,s.forge
 if m then event(F.names.matrix,m.ends) end
 if q then event(F.names[q.kind],q.ends) end
 if f then event(f.enabled and tr("Forge ends","Schmiede endet") or F.names.finish,f.ends) end
 for _,e in ipairs(s.events) do
  local k=e.key=="weapon" and F.phaseName[s.phase] or F.names[e.key]
  if k then event(k,e.at) end
 end
 if s.result then
  name=s.result=="won" and tr("Pull complete","Pull geschafft") or tr("Raid wipe","Raid-Wipe")
  action=s.result=="won" and tr("Forgewatcher Eccutus defeated.","Forgewatcher Eccutus besiegt.") or why(s.failKey)
  detail=tr("%d matrices disarmed / %d detonated / %d beam ticks soaked","%d Matrizen entschärft / %d detoniert / %d Strahlticks geblockt"):format(s.cleared,s.detonated,s.playerBeam)
 elseif f then
  name=f.enabled and F.names.forge.."  +20%" or F.names.finish
  local stacks=F.BeamStacks(p,s.time)
  if not f.enabled then
   action=tr("Burn the boss before the final weapon is forged.","Boss umhauen, bevor die letzte Waffe fertig ist.")
  elseif not f.reliefAt and s.time<f.swapAt and stacks<F.beamSwapStacks then
   action=tr("YOUR TURN: block the amber beam. Attack only in range.","DEIN FENSTER: Blocke den goldenen Strahl. Greif nur in Reichweite an.")
   badge=tr("YOUR BEAM","DEIN STRAHL")
  else
   action=tr("Step out. Your backup takes the beam now.","Geh aus dem Strahl. Dein Ersatz übernimmt jetzt.")
  end
  if f.enabled then
   detail=tr("You: x%d | Backup: x%d. Swap at about %d stacks; stacks last 15s.",
    "Du: x%d | Ersatz: x%d. Bei etwa %d Stapeln wechseln; Stapel halten 15s."):format(
      stacks,F.BeamStacks(f.helper,s.time),F.beamSwapStacks)
  else
   detail=tr("Forge Order makes the boss take more damage.","Während Forge Order bekommt der Boss mehr Schaden.")
  end
 elseif q and q.kind=="staff" then
  name=F.names.staff
  if q.locked then
   action=tr("CIRCLE LOCKED: step out now.","KREIS STEHT: Jetzt sofort raus.")
   detail=tr("It can clear matrices without hitting players. Don't soak the impact.","Er kann Matrizen treffen, ohne Spieler zu treffen. Den Einschlag nicht soaken.")
  elseif q.own then
   action=tr("Take your amber spot OUTSIDE the circle. Keep the cluster in the middle.",
    "Nimm deinen goldenen Platz AUSSERHALB des Kreises. Der Matrizenpulk bleibt in der Mitte.")
   detail=tr("Spread evenly with the other marked players. Cyan matrices are covered.",
    "Verteilt euch gleichmäßig. Türkise Matrizen liegen im Kreis.")
   badge=tr("ON YOU","AUF DIR")
  else
   action=tr("Stay out while the marked players steer the circle.","Bleib draußen, während die markierten Spieler den Kreis ziehen.")
   detail=tr("Cyan matrices are in range of the circle.","Türkise Matrizen liegen im Kreis.")
  end
 elseif q then
  name=F.names[q.kind]
  if q.own and not q.decoy then
   action=q.kind=="blade" and tr("Aim your gold line through the matrices.","Richte deine goldene Linie durch die Matrizen.")
    or tr("Position both gold arrow legs through the matrices.","Führ die goldenen Pfeilabschnitte durch die Matrizen.")
   detail=tr("A matrix glows cyan when the weapon will hit it. Stay on the aim until it fires.",
    "Die Matrix leuchtet türkis, wenn die Waffe sie trifft. Halt die Position bis zum Auslösen.")
   badge=tr("ON YOU","AUF DIR")
  else
   action=q.decoy and tr("Your decoy holds the aim. Step out of the lines.","Dein Decoy hält das Ziel. Geh aus den Linien.")
    or tr("Don't cross the weapon lines. Let assigned allies aim.","Kreuz die Waffenlinien nicht. Lass die eingeteilten Mitspieler zielen.")
   detail=tr("Each surviving matrix reduces boss damage taken.","Jede aktive Matrix reduziert den Schaden am Boss.")
  end
  if s.wall then
   badge=tr("WALL OVERLAP","WAND-ÜBERSCHNEIDUNG")
   detail=q.own and not q.decoy and tr("Use the blue panel gaps. Keep the matrices cyan as you move.","Nimm die Lücken zwischen den blauen Wänden. Halte die Matrizen dabei türkis.")
    or tr("Move through a blue panel gap without crossing the lines.","Geh durch eine Lücke, ohne die Linien zu kreuzen.")
  end
 elseif m then
  name=F.names.matrix
  action=s.phase==3 and tr("Drop your matrix by the amber cluster marker.","Leg deine Matrix an der goldenen Pulk-Markierung ab.")
   or tr("Drop your matrix on the amber marker to extend the row.","Leg deine Matrix auf der goldenen Markierung ab und verlängere die Reihe.")
  detail=tr("Your next weapon clears grouped matrices faster. Avoid the other spawn circles.",
   "Deine nächste Waffe räumt gruppierte Matrizen schneller ab. Weich den anderen Spawn-Kreisen aus.")
  badge=tr("ON YOU","AUF DIR")
 elseif s.hammer then
  name=F.names.hammer
  action=tr("Stay out of the red tank cone.","Bleib aus dem roten Tankkegel.")
  detail=tr("The tank points it through matrices. Keep the rest of the room clear.","Der Tank zielt damit durch Matrizen. Halt die übrige Fläche frei.")
 elseif s.lens then
  name=F.names.lens
  action=tr("Clear matrices before the golden sweep reaches them.","Räum die Matrizen ab, bevor die goldene Wand sie erreicht.")
  detail=tr("The sweep has no gaps. Spread 8 yd apart. Leftover matrices deal stacking damage for 30s.","Die Wand hat keine Lücken. Haltet 8 m Abstand. Übrige Matrizen verursachen 30 Sek. lang stapelbaren Schaden.")
 elseif s.wall then
  name=F.names.wall
  action=tr("Step through a gap between the blue panels.","Lauf durch eine Lücke zwischen den blauen Segmenten.")
  detail=tr("Staggered panels slow you by 90% for 15s on contact.","Die versetzten Segmente verlangsamen dich bei Kontakt 15 Sek. lang um 90%.")
 else
  name=F.names.static
  action=s.melee and not EL.InMelee(s,F.MeleeTarget(s)) and tr("Move into melee range.","Geh in Nahkampfreichweite.")
   or tr("Keep attacking. Watch for matrices and weapons.","Greif an. Achte auf Matrizen und Waffen.")
  detail=tr("%d active matrices. Save a Personal for an overlap or beam stacks.",
   "%d aktive Matrizen. Heb Personal für eine Überschneidung oder hohe Strahlstapel auf."):format(s.matrixCount)
 end
 return name,action,detail,not s.result and at and (tr("Next: ","Danach: ")..next..(" / %.1fs"):format(at-s.time)) or "",badge
end
EL.WorldcoreSoloSpecs.eccutus={
 id="eccutus",short="Forgewatcher Eccutus",title="Forgewatcher Eccutus / Heroic",
 fight=F,scene=EL.EccutusScene,healthColor={.72,.47,.13,1},coach=coach,why=why,
 phase=function(s) return F.phaseName[s.phase] end,
 badge=function(s)
  local stacks=F.BeamStacks(s.player,s.time)
  if stacks>0 then return tr("Beam ×%d","Strahl ×%d"):format(stacks) end
  if s.matrixCount>0 then return tr("%d matrices","%d Matrizen"):format(s.matrixCount) end
 end,
 lookback=function(e) return e.key=="forge" and 14 or 8 end,
 help=both("Heroic / DPS. Keep matrices in rows for Blade and Arrow, in clusters for Staff. Block your assigned Forge beam, then swap out. F attacks the boss.",
  "Heroisch / DD. Leg Matrizen für Blade und Arrow in Reihen und für Staff im Pulk ab. Block deinen Schmiedestrahl und wechsle dann raus. Mit F greifst du an."),
 checkpoints={{"pull",both("Full pull","Ganzer Pull"),both("Pull","Pull")},
  {"forge",both("Forge Order: beam swap","Forge Order: Strahlwechsel"),both("Forge","Schmiede")},
  {"arrow",both("Constellating Arrow","Constellating Arrow"),both("Arrow","Arrow")},
  {"staff",both("Cynosure Staff","Cynosure Staff"),both("Staff","Staff")},
  {"lastForge",both("Final Forge Order: beam swap","Letzte Forge Order: Strahlwechsel"),both("Final Forge","Letzte Schmiede")},
  {"staff4",both("Cynosure Staff: four tethers","Cynosure Staff: vier Verbindungen"),both("Staff / 4 tethers","Staff / 4 Verbindungen")}}
}
