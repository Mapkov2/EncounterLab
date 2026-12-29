local _,EL=...
local F=EL.XalatathFight
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function both(en,de) return function() return tr(en,de) end end
local N=F.names
local notes={
 sustain={"Keep attacking and watch the next timer.","Mach weiter Schaden und achte auf den nächsten Timer.","No active assignment right now.","Du hast gerade keine aktive Aufgabe."},
 empress={"Keep attacking and leave yourself a route to the next safe zone.","Mach weiter Schaden und halt dir den Weg zur nächsten Safe Zone frei.","Devour begins at full energy.","Bei voller Energie kommt Devour."},
 gateSoon={"Keep attacking. Get ready to move once the Eyes appear.","Mach weiter Schaden. Sobald die Eyes erscheinen, geh zu deinem markierten Portal.","Finish any remaining Plummet first.","Spiel zuerst Plummet zu Ende, falls es noch aktiv ist."},
 gateWindup={"Move toward the highlighted Eye; finish any active mechanic first.","Beweg dich zum markierten Eye, sobald deine aktuelle Mechanik ausgespielt ist.","The Eye opens before you can enter your group's realm.","Das Eye muss sich öffnen, bevor du in deinen Bereich kannst."},
 release={"Recollections defeated. Get ready to burst Xal'atath.","Recollections besiegt. Mach dich für den Burst auf Xal'atath bereit.","The next window is Twilight Execution.","Als Nächstes kommt Twilight Execution."},
 dissent={"Keep away from the player on your red tether.","Halte Abstand zum Spieler am roten Band.","Contact with a dissenting partner triggers Betrayal.","Berührung mit dem markierten Partner löst Betrayal aus."},
 fear={"Turn toward your Nightmare and attack it with F.","Dreh dich zu deinem Nightmare und greif mit F an.","Escape before the 20-second timer expires. The aiming rule is a training interpretation.","Entkomm vor Ablauf der 20 Sekunden. Die Zielregel ist eine Annahme für die Übung."},
 barrage={"Keep moving clear of danger. Personal can help during Barrage.","Bleib in Bewegung. Bei Barrage kann ein Personal helfen.","The Eyes rain void missiles on the raid.","Die Eyes feuern Leerenraketen auf den Raid."},
 plummet={"Keep the two Plummet circles apart.","Halt die beiden Plummet-Kreise auseinander.","Do not take another hit while Pulverized is active.","Solange Pulverized läuft, darfst du keinen weiteren Treffer nehmen."},
 swarm={"Step between the lanes and keep out of the scars.","Geh zwischen die Bahnen und bleib aus den Narben.","Swarm crosses the room; Scar remains after impact.","Swarm läuft durch den Raum. Scar bleibt danach liegen."},
 promise={"Watch the projections and dodge the real Entrap cones.","Achte auf die Projektionen und weich den echten Entrap-Kegeln aus.","Pink is the trainer's danger cue, not a confirmed in-game tell.","Pink markiert hier die Gefahr. Das ist kein bestätigtes Signal für den echten Raid."},
 cone={"Dodge the pink cones. The blue one is a feint in this drill.","Weich den pinken Kegeln aus. Der blaue ist in der Übung eine Finte.","False Promises still pulses even if you dodge the real cones.","False Promises pulst weiter, auch wenn du allen echten Kegeln ausweichst."},
 blade={"Keep attacking through the tank swap.","Greif beim Tankwechsel weiter an.","The tanks handle the Blade's damage and healing absorb.","Die Tanks übernehmen den Treffer und den Heilungsabsorb der Blade."},
 gate={"Walk through the bright Eye marked YOUR GATE.","Lauf durch das helle Auge mit der Markierung DEIN PORTAL.","Each group enters one Eye. Gate positions and assignments are reconstructed.","Jede Gruppe betritt ein Eye. Positionen und Zuteilungen sind für die Übung nachgebaut."},
 memory={"Attack the Dark Recollections. They share damage.","Mach Schaden auf die Dark Recollections. Sie teilen den Schaden.","Spacetime Dilation deals damage each second and stacks 10% haste. Use faster attacks to get out sooner.","Spacetime Dilation macht jede Sekunde Schaden und stapelt 10 % Tempo. Nutze die schnelleren Angriffe und komm zügig raus."},
 hammer={"Burn Xal'atath now. Keep attacking until the hammer lands.","Mach jetzt Schaden auf Xal’atath. Greif weiter an, bis der Hammer landet.","After 30 seconds, Twilight Execution repeats the damage dealt during this burn.","Nach 30 Sekunden verursacht Twilight Execution den Schaden aus diesem Burst noch einmal."},
 ascend={"Regroup. The final phase is beginning.","Sammle dich. Die Schlussphase beginnt.","Keep a clear route to the next Crescent of Light.","Halt den Weg zur nächsten Crescent of Light frei."},
 crescent={"Run into the marked gold Crescent before the beam lands.","Lauf vor dem Einschlag in die markierte goldene Crescent.","You gain stacking damage and one Deliverance charge. Xal\'atath also gains 10% damage each cast.","Du verursachst stapelbar mehr Schaden und bekommst einmal Deliverance. Xal\'atath macht nach jedem Cast 10 % mehr Schaden."},
 deliver={"Click Deliverance, then target the marching adds on the floor.","Klick auf Deliverance und ziel auf die heranmarschierenden Adds am Boden.","Place the pillar where it will hit multiple adds. The charge is not a boss shot.","Setz die Säule so, dass sie mehrere Adds trifft. Die Ladung ist kein Schuss auf den Boss."},
 maw={"Stay outside the dark rim. Intercept a blue Shred before it crosses.","Bleib außerhalb des dunklen Rands. Fang einen blauen Shred vorher ab.","Uncaught assigned Shreds grow the hole and shield the boss. Interceptions apply stacking damage.","Nicht abgefangene Shreds vergrößern das Loch und geben dem Boss einen Schild. Abfangen stapelt Schaden auf dir."},
 fracture={"Find a gap between the bright fissures.","Such eine Lücke zwischen den leuchtenden Rissen.","These are damage lines, not soaks.","Die Linien machen Schaden. Das sind keine Soaks."},
 cloak={"Spread first. Then steer your orbit into the same type.","Verteil dich zuerst. Bring deine Umlaufbahn dann mit demselben Typ zusammen.","Sun meets Sun, Star meets Star. Mixing them triggers Fusion Nova.","Sonne trifft Sonne, Stern trifft Stern. Mischen löst Fusion Nova aus."},
 heaven={"Get away from the targeted tank.","Lauf vom markierten Tank weg.","Stay away for the full six-second channel. Each pulse falls off with distance.","Halte während der sechs Sekunden Abstand. Jeder Puls macht mit mehr Abstand weniger Schaden."},
 arm={"Keep attacking. Asteroids hit the active tank.","Greif weiter an. Die Asteroiden treffen den aktiven Tank.","The NPC tanks handle the impact.","Die NPC-Tanks übernehmen den Einschlag."},
 weeps={"Keep attacking and watch for the next overlap.","Mach weiter Schaden und achte auf die nächste Überlappung.","Crescent boosts damage. Match orbit types and close off the incoming March.","Crescent erhöht deinen Schaden. Bring gleiche Himmelskörper zusammen und stopp den nächsten March."},
}
local failures={
 contact={"You touched the linked player while marked by Dissension. Keep distance until the tether clears.","Du hast den verbundenen Spieler während Dissension berührt. Halt Abstand, bis das Band weg ist."},
 nightmare={"Your Nightmare was still alive after 20 seconds. Turn toward it and attack immediately in this drill.","Dein Nightmare lebte nach 20 Sekunden noch. Dreh dich in der Übung sofort zu ihm und greif an."},
 realCone={"A real Entrap cone hit you. In this drill, the pink cone is dangerous.","Ein echter Entrap-Kegel hat dich getroffen. In dieser Übung ist der pinke Kegel gefährlich."},
 doubleDrop={"The two Plummet circles overlapped. Move yours away from the other marked player.","Die Plummet-Kreise haben sich überlappt. Geh mit deinem Kreis weg vom anderen markierten Spieler."},
 pulverized={"You took a second Plummet while Pulverized was active. Do not share both circles.","Du wurdest mit Pulverized erneut von Plummet getroffen. Teile nicht beide Kreise."},
 missGate={"You missed your Eye. Use the blue ring to enter your assigned group.","Du hast dein Eye verpasst. Geh durch den blauen Ring in deine Gruppe."},
 dilate={"The Recollections survived too long. Enter promptly and focus the shared health pool.","Die Recollections haben zu lange überlebt. Geh früh rein und greif die Erinnerungen an."},
 escape={"Break Free completed before the raid dealt enough damage for Twilight Execution.","Break Free ging durch, bevor der Raid genug Schaden für Twilight Execution gemacht hatte."},
 noCrescent={"You did not reach the Crescent before the beam landed. Move into the gold area as soon as it appears.","Du warst beim Einschlag nicht in der Crescent. Geh in die goldene Fläche, sobald sie erscheint."},
 horizon={"You crossed the Maw's event horizon. Intercept the missile farther away from the dark rim.","Du bist über den Ereignishorizont der Maw gelaufen. Fang die Kugel weiter vom dunklen Rand entfernt ab."},
 empty={"Deliverance hit no marching adds. Aim at the visible group of creatures, not the boss.","Deliverance hat keine March-Adds erwischt. Ziel auf die sichtbaren Kreaturen, nicht auf den Boss."},
 chargeLane={"A marching add reached you. Use Deliverance on the group or move off its path.","Ein March-Add hat dich erreicht. Nutz Deliverance auf die Gruppe oder geh aus ihrer Bahn."},
 expired={"Your orbit expired before colliding with its matching type. Move toward the marked partner earlier.","Dein Himmelskörper ist abgelaufen, bevor er den passenden Typ getroffen hat. Beweg dich früher zum markierten Partner."},
 mixedOrbit={"A Sun and a Star collided. Pair only the same colors.","Sonne und Stern sind kollidiert. Bring nur gleiche Farben zusammen."},
 spread={"Another Galaxy's Cloak circle hit you. Spread out before pairing your orbit.","Der Galaxy’s-Cloak-Kreis eines Mitspielers hat dich getroffen. Verteil dich, bevor du den Orbit zusammenführst."},
}
local phases={"Harbinger","Descent","Twilight","Empress"}
local function coach(s)
 local k,ends,own,overlap,overlapAt=F.Focus(s)
 if s.result then
  return s.result=="won" and tr("Xal'atath defeated","Xal’atath besiegt") or tr("Raid wiped","Raid gewipet"),
    tr("Replay a section from Practice or start a full pull.","Starte unter Übungen eine Phase oder den ganzen Pull neu."),"",""
 end
 local note=notes[k] or notes.weeps
 if k=="plummet" and not own then
  note={"Give the two marked players room. Do not take both impacts.","Gib den beiden markierten Spielern Platz. Lass dich nicht von beiden Einschlägen treffen.",note[3],note[4]}
 end
 local title=N[k] or k
 if k=="fear" then
  local ready,turn,approach=F.NightmareAim(s)
  local toward=turn>0 and tr("Turn left","Nach links drehen") or tr("Turn right","Nach rechts drehen")
  local action=approach and tr("Move closer to your Nightmare.","Geh näher an deinen Albtraum.") or
   ready and tr("On target. Attack with F.","Im Ziel. Jetzt mit F angreifen.") or
   (toward..("  /  %d°"):format(math.floor(math.abs(turn)*180/math.pi+.5)))
  note={action,action,note[3],note[4]}
 end
 if k=="cloak" then
  if s.orbitOwn then
   title=title..(s.orbitOwn.tone=="sun" and tr(" / SUN"," / SONNE") or tr(" / STAR"," / STERN"))
   note={"Follow your line to the marked partner. Make the two orbs touch.",
    "Folge der Linie zum markierten Partner. Bring eure beiden Kugeln zusammen.",
    "Match like with like within 16 seconds. A Sun touching a Star causes Fusion Nova.",
    "Gleiche Typen haben 16 Sekunden Zeit. Sonne und Stern zusammen lösen Fusion Nova aus."}
  else
   note={"Leave 8 yards between you and every other player. The green ring is a free spot.",
    "Halte 8 Meter Abstand zu allen anderen. Der grüne Ring zeigt einen freien Platz.",
    "Wait for the impact before pairing. Red circles are too close.",
    "Erst nach dem Einschlag zum Partner. Rote Kreise sind zu nah."}
  end
 end
 local e=s.events[s.nextEvent]
 local nx=e and (tr("Next: ","Danach: ")..N[e.key]..(" / %.1fs"):format(math.max(0,e.at-s.time))) or ""
 if overlap then
  nx=tr("Also active: ","Gleichzeitig: ")..N[overlap]..(" / %.1fs"):format(math.max(0,overlapAt-s.time))
 elseif k=="release" then nx=tr("Next: ","Danach: ")..N.hammer
 elseif k=="gateWindup" or (k=="gateSoon" and not e) then nx=tr("Next: ","Danach: ")..N.gate
 elseif k=="hammer" then nx=tr("Next: ","Danach: ")..N.ascend end
 if ends>s.time then nx=tr("Time left: ","Noch: ")..("%.1fs  "):format(ends-s.time)..nx end
 return title,tr(note[1],note[2]),tr(note[3],note[4]),nx,own and tr("YOUR ASSIGNMENT","DEINE AUFGABE") or nil
end
local function act(ui,id,x,y)
 local f=ui.wcSoloFight
 if id=="aim" then
  if f.state.charge>0 then
   ui.aiming="xalDeliver"
   ui:Notice(tr("Aim at the March adds, then click the floor.","Ziel auf die March-Adds und klick auf den Boden."))
  else ui:Notice(tr("Survive inside the Crescent to earn Deliverance.","Überleb in der Crescent, um Deliverance zu bekommen.")) end
 elseif id=="deliver" then
  ui.aiming=nil
  if not (x and y and f:Deliverance(x/F.scale,y/F.scale)) then ui:Notice(tr("Click inside the arena.","Klick innerhalb der Arena.")) end
 end
end
EL.WorldcoreSoloSpecs.xalatath={
 id="xalatath",short="Xal'atath",title="Xal'atath / Heroic / Journal practice",fight=F,scene=EL.XalatathScene,
 healthColor={.56,.23,.78,1},coach=coach,worldAim="xalDeliver",aimAction="deliver",action=act,
 why=function(k)
  local q=failures[k]
  if q then return tr(q[1],q[2]) end
  q=notes[k] or notes.weeps
  return tr(q[1].." "..q[3],q[2].." "..q[4])
 end,
 phase=function(s) return phases[s.phase] end,
 healthName=function(s) return s.fear and tr("Nightmare","Albtraum") or s.player.subrealm and "Dark Recollections" or "Xal'atath" end,
 healthValue=function(s) return s.fear and 100*s.fear.hp/s.fear.max or s.player.subrealm and s.memoryHP or s.bossHP end,
 badge=function(s)
  local info={}
  if s.phase==1 and not s.fear and s.energy>=75 then info[#info+1]=("Torment %d%%"):format(math.floor(s.energy)) end
  if s.pulverizedStacks>0 then info[#info+1]=("Pulverized x%d %.0fs"):format(s.pulverizedStacks,math.ceil(s.pulverized-s.time)) end
  if s.player.subrealm then info[#info+1]=("Dilation %d"):format(s.dilation) end
  if s.phase==3 then info[#info+1]=tr("Burn goal ","Burstziel ")..math.floor(100*s.burstDamage/F.burnGoal).."%" end
  if s.worldsoulMight>0 then info[#info+1]=("Might %d"):format(s.worldsoulMight) end
  if s.phase==4 and not s.crescent and s.energy>=75 then info[#info+1]=("Devour %d%%"):format(math.floor(s.energy)) end
  if s.charge>0 then info[#info+1]=("%d Deliverance"):format(s.charge) end
  if s.shredDot>0 then info[#info+1]=("Shreds x%d"):format(s.shredDot) end
  if s.shield>0 then info[#info+1]=("Shield %.1f%%"):format(s.shield) end
  return tr("Journal preview","Journal-Vorschau")..(#info>0 and (" / "..table.concat(info," / ")) or "")
 end,
 cast=function(ui,s)
  local a=s.cast
  if a then return N[a.key],math.max(0,a.ends-s.time),a.ends-a.start end
 end,
 help=both("Journal preview for DPS. Start a full pull or jump to a mechanic. F attacks. Aim Deliverance at the floor. Layout, timing and assignments are practice estimates.",
  "Journal-Vorschau für DDs. Spiele den ganzen Pull oder spring zu einer Mechanik. F greift an. Ziele mit Deliverance auf den Boden. Raum, Zeiten und Zuteilungen sind geschätzt."),
 checkpoints={{"pull",both("Full pull","Ganzer Pull"),both("Pull","Pull")},
  {"gates",both("Descent: Horizon's Gates","Descent: Horizon's Gates"),both("Gates","Gates")},
  {"hammer",both("Twilight: Execution window","Twilight: Burstfenster"),both("Twilight","Twilight")},
  {"empress",both("Final phase: Empress","Schlussphase: Empress"),both("Empress","Empress")},
  {"torment",both("Psychic Torment · Face your Nightmare","Psychic Torment · Zum Albtraum drehen"),both("Torment","Albtraum")},
  {"orbits",both("Galaxy's Cloak · Pair Suns and Stars","Galaxy's Cloak · Sonnen und Sterne paaren"),both("Cloak","Paare")},
  {"light",both("Devour · Crescent and Deliverance","Devour · Sichel und Deliverance"),both("Devour","Sichel")},
  {"infinity",both("Maw of Infinity · Intercept Shreds","Maw of Infinity · Fragmente abfangen"),both("Maw","Schlund")}},
 actions={{"aim",both("Deliverance","Deliverance")}},
}

