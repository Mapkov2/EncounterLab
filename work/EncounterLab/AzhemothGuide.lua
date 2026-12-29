local _,EL=...
local G={};EL.AzhemothGuide=G
local function de(locale) return (locale or (GetLocale and GetLocale()))=="deDE" end
local cues={}
local function cue(key,name,who,enAction,enWhy,deAction,deWhy)
    cues[key]={name,who,enAction,enWhy,deAction,deWhy}
end
-- Names stay as in the journal/log. The second line is the action, not another spell name.
cue("ready","Azhemoth","range","Get into attack range and watch your assignments.","The NPC tanks handle the boss and tank swaps.",
    "Geh in Angriffsreichweite und achte auf deine Aufgaben.","Die NPC-Tanks übernehmen den Boss und den Tankwechsel.")
cue("reset","Azhemoth","range","Get back in reach. Stay off dark ground.","Watch the next call before leaving your safe spot.",
    "Geh wieder in Reichweite. Meide dunkle Flächen.","Achte auf die nächste Ansage, bevor du den sicheren Platz verlässt.")
cue("other","Bonecrumble Slam","tank","Stay clear of the active tank.","The current NPC tank takes the hit, then the two tanks switch.",
    "Keine Aufgabe für dich. Halte Abstand zum Tank.","Der aktive NPC-Tank nimmt den Schlag. Danach wechseln sich die Tanks ab.")
cue("stomp","Earthfracture Stomp","raid","Stay on clean ground while the boss moves out.","The tank drops the dark pool at the edge, then brings the boss back in for Sling.",
    "Bleib auf freiem Boden, während der Boss rausläuft.","Der Tank legt die dunkle Fläche am Rand ab und zieht den Boss für Sling zurück zur Mitte.")
cue("aim","Crystalline Sling","you","You have the red tether. Aim it at an empty wall spot.","Move to turn the line. Never aim across another shot, through the boss or into an old wall crystal. The ground preview shows the impact.",
    "Du hast die rote Linie. Ziele auf ein freies Stück Wand.","Deine Bewegung lenkt den Kristall. Nie durch die Mitte, eine andere Flugbahn oder einen alten Wandkristall zielen. Der Zielring zeigt den Einschlag.")
cue("watch","Crystalline Sling","other","You're not marked. Group toward the middle, clear of the gold lines.","Watch the marked NPCs take separate wall spots. The wall impacts hit harder if you stand close to them.",
    "Du bist nicht markiert. Geh zur Gruppe in Richtung Mitte und raus aus den goldenen Bahnen.","Die markierten NPCs zielen auf verschiedene Wandstücke. Je näher du am Einschlag stehst, desto härter trifft er dich.")
cue("wall","Crystalline Sling","you","Occupied wall! Move sideways until the red X clears.","Your shot would hit a crystal from an earlier volley. Aim at an empty wall spot instead. A crystal collision can wipe the raid.",
    "Wand belegt! Geh seitlich, bis das rote X verschwindet.","Dein Schuss trifft einen alten Wandkristall. Such ein freies Stück Wand. Eine Kristallkollision kann den Raid wipen.")
cue("blocked","Crystalline Sling","you","Change your angle now. Don't cross the other shots.","Two crystals are on a collision course. Move sideways until the preview is clear.",
    "Ändere den Winkel! Kreuze nicht die Bahnen der anderen.","Zwei Kristalle sind auf Kollisionskurs. Geh seitlich, bis die Vorschau frei ist.")
cue("fire","Crystalline Sling","you","Shot locked. Step sideways now!","The projectile is no longer following you. Step across the lane, not away along it.",
    "Schuss steht fest. Jetzt seitlich raus!","Der Kristall folgt dir nicht mehr. Geh quer aus der Bahn, nicht vor ihm her.")
cue("fireWatch","Crystalline Sling","other","Crystals are flying. Stay out of the gold lanes.","The marked NPCs step aside on release, then return inward.",
    "Kristalle fliegen. Bleib aus den goldenen Bahnen.","Die markierten NPCs weichen beim Abschuss seitlich aus und gehen dann wieder nach innen.")
cue("tremor","Crystalline Tremor","raid","Back toward the middle, away from the wall impacts.","Each wall impact sends out a Tremor. Move away from the impact: distance reduces its damage. A defensive helps if you're already low.",
    "Zurück Richtung Mitte, weg von den Wandeinschlägen.","Jeder Wandeinschlag schickt eine Welle durch den Raum. Abstand senkt den Schaden. Wenn du schon wenig HP hast, hilft ein Personal.")
cue("spikeCast","Rupturing Spikes","raid","Watch for a circle on you. Pick an empty edge spot.","Only marked players run out. An old puddle grows if a new one lands on it.",
    "Achte auf einen Kreis unter dir. Such schon mal freien Platz am Rand.","Nur Markierte laufen raus. Eine neue Pfütze auf einer alten macht die alte größer.")
cue("spikes","Rupturing Spikes","you","You have a circle. Drop it on clean ground near the edge.","Spread off other markers and old puddles. Move off the new dark pool as soon as the circle drops.",
    "Du hast den Kreis. Leg ihn am Rand auf freien Boden.","Halte Abstand zu anderen Kreisen und alten Pfützen. Geh direkt nach dem Ablegen wieder raus.")
cue("spikeInside","Rupturing Spikes","you","Still too far inside. Move farther toward the wall.","The circle turns green on a clear spot far enough out. Leave once the puddle drops.",
    "Noch zu weit innen. Geh ein Stück weiter Richtung Wand.","Auf einem freien Platz weit genug außen wird dein Kreis grün. Lauf nach dem Ablegen wieder raus.")
cue("spikeReady","Rupturing Spikes","you","Good spot. Hold here until the puddle drops.","Then step out onto clean ground. You don't need to touch the wall.",
    "Guter Platz. Bleib bis zum Ablegen hier.","Danach raus auf freien Boden. Du musst nicht bis an die Wand.")
cue("spikeWatch","Rupturing Spikes","other","No circle on you. Stay in and give the marked NPCs space.","Watch them spread to separate clean spots and step out as the puddles form.",
    "Kein Kreis auf dir. Bleib drin und mach den markierten NPCs Platz.","Sie verteilen sich auf freie Plätze am Rand und verlassen die Pfützen direkt nach dem Ablegen.")
cue("spikeBad","Rupturing Spikes","you","Overlap! Move your circle onto clear ground.","The red marker means your new puddle would overlap another one. Stacking grows the dark patch instead of saving room.",
    "Überlappung! Zieh deinen Kreis auf freien Boden.","Der rote Kreis warnt dich: Eine neue Pfütze vergrößert die alte. So verliert der Raid Platz.")
cue("spikeout","Fractured Earth","you","Your puddle is down. Step out now.","You get a short grace period for your new puddle. Old puddles and other mechanics are still dangerous.",
    "Deine Pfütze liegt. Geh sofort raus.","Für deine neue Pfütze hast du kurz Zeit zum Rauslaufen. Alte Pfützen und andere Mechaniken bleiben gefährlich.")
cue("recall","Crystalline Rebound","raid","Find a gap between the blue arrows. Stay out of the middle.","The arrows show the returning crystals. Rebound also pulses raid damage even if you dodge the crystals.",
    "Such eine Lücke zwischen den blauen Pfeilen. Nicht durch die Mitte laufen.","Die Pfeile zeigen die Rückflugbahnen. Rebound pulst zusätzlich Raidschaden, auch wenn dich kein fliegender Kristall trifft.")
cue("rebound","Crystalline Rebound","raid","Hold the gap until the crystals pass.","The blue lanes are active. Cross only after the crystal has passed.",
    "Bleib in der Lücke, bis die Kristalle vorbei sind.","Die blauen Bahnen sind aktiv. Erst kreuzen, wenn der Kristall durch ist.")
cue("criticalPrep","Rupturing Spikes + Crystalline Rebound","raid","Plan your way out before the circles land.","The crystals return just before the puddles drop. Save your Personal for the return. If marked, pick clean ground at the edge with a free route out.",
    "Plane deinen Ausweg, bevor die Kreise fallen.","Die Kristalle fliegen kurz vor der Ablage nach innen. Heb dein Personal für den Rückflug auf. Wenn du markiert wirst, such einen freien Randplatz mit Ausweg.")
cue("combined","Rupturing Spikes + Crystalline Rebound","you","Drop on clean ground at the edge. Leave through the same gap.","Use a Personal shortly before Rebound. You take raid pulses even in a gap; a puddle tick at the same time can kill you.",
    "Leg am freien Rand ab. Geh durch dieselbe Lücke wieder raus.","Zieh kurz vor Rebound ein Personal. Die Raidpulse treffen auch in der Lücke. Zusammen mit einem Pfützentick kann das tödlich sein.")
cue("criticalUnmarked","Rupturing Spikes + Crystalline Rebound","other","You're unmarked. Hold a clear gap and give the circles room.","Stay off dark puddles and out of the return lanes. Rebound deals raid damage even if no crystal hits you.",
    "Kein Kreis auf dir. Halt eine freie Lücke und gib den Markierten Platz.","Bleib aus dunklen Pfützen und blauen Bahnen. Die Rebound-Pulse treffen auch, wenn dich kein Kristall erwischt.")
cue("criticalExit","Fractured Earth + Crystalline Rebound","you","Your puddle is down. Step out now, not across a blue lane.","The puddle keeps ticking on the ground. Stay in the gap while the raid pulses finish. A Personal buys time, not permission to stand in it.",
    "Deine Pfütze liegt. Sofort raus, aber nicht durch eine blaue Bahn.","Die Pfütze tickt weiter. Bleib bis zum letzten Raidpuls in der Lücke. Ein Personal hilft, ersetzt aber nicht das Rauslaufen.")
cue("criticalHold","Fractured Earth + Crystalline Rebound","raid","Stay on clean ground until the last pulse.","Even after the crystals are gone, Rebound still pulses. Do not cut through a puddle to regroup.",
    "Bleib bis zum letzten Puls auf freiem Boden.","Auch nachdem die Kristalle weg sind, pulst Rebound noch. Lauf auf dem Rückweg nicht durch eine Pfütze.")
cue("ascend","Brilliant Ascent","raid","Switch to adds when the boss takes off.","The tanks separate the two Unbound Azerite. Approach from behind.",
    "Wechsle beim Abheben auf die Adds.","Die Tanks trennen die beiden Unbound Azerite. Geh von hinten heran.")
cue("adds","Unbound Azerite","raid","Bring both large adds down to 1% together.","Stay behind your add. Attacks also hit nearby Shardlings.",
    "Bring beide großen Adds möglichst gleichzeitig auf 1 %.","Bleib hinter dem Add. Du triffst kleine Adds in seiner Nähe mit.")
cue("bond","Resonant Bond","raid","Large adds immune. Dodge while tanks separate them.","They must be more than 40 yards apart. No crystal means no cover.",
    "Große Adds immun. Weich aus, bis die Tanks sie trennen.","Sie brauchen mehr als 40 Meter Abstand. Ohne Kristall fehlt die Deckung.")
cue("balance","Unbound Echoes","raid","One add hardened early. Finish the other now!","The surviving add deals 30% more damage immediately and stacks again every 5 sec. Keep dodging orbs.",
    "Ein Add ist schon erstarrt. Erledige jetzt das andere!","Das zweite Add macht sofort 30 % mehr Schaden; alle 5 Sek. kommt ein weiterer Stapel dazu. Weich den Kugeln aus.")
cue("kite","Fixate - Azerite Shardling","you","Pink line on you! Kite away from the raid and add fronts.","Don't let the Shardling reach you: its melee adds a stacking Jagged Fists bleed.",
    "Pinke Linie auf dir! Kite außen herum, weg von Gruppe und Frontals.","Lass das kleine Add nicht an dich ran. Seine Treffer stapeln die Blutung Jagged Fists.")
cue("kiteWatch","Fixate - Azerite Shardling","other","No fixate on you. Give kiters room and attack the large adds.","Stay behind an Unbound Azerite. Bring both large adds to 1% together.",
    "Kein Fixate auf dir. Lass den Kitern Platz und greif die großen Adds an.","Bleib hinter einem Unbound Azerite. Bring beide großen Adds möglichst gleichzeitig auf 1 %.")
cue("delugeWatch","Radiant Deluge + Fixate","other","Dodge between orbs and leave the kiters a clear route.","Attack the large adds from behind. Keep the pink tethers clear.",
    "Weich zwischen den Kugeln aus und lass den Kitern den Weg frei.","Greif die großen Adds von hinten an. Lauf den pinken Linien nicht hinterher.")
cue("deluge","Radiant Deluge","raid","Step into the gaps between the gold-blue orbs.","An orb hit leaves a burn. If you're also fixated, keep kiting through a clear gap.",
    "Geh seitlich in die Lücken zwischen den gold-blauen Kugeln.","Kugeltreffer brennen nach. Wenn du auch Fixate hast, kite weiter durch eine freie Lücke.")
cue("delugeKite","Radiant Deluge + Fixate","you","Dodge between the orbs while kiting your Shardling.","Keep moving sideways into open space. Don't run into the add group's frontal.",
    "Weich den Kugeln aus und kite dabei dein kleines Add.","Geh seitlich in eine Lücke und lauf nicht vor die großen Adds.")
cue("shelter","Crystalized Crust","raid","Get inside the purple strip behind a crystalized add.","Keep the shell between you and the landing spot. Stay in the strip until impact. Orbs are still dangerous before impact.",
    "Stell dich in den violetten Streifen hinter einem erstarrten Add.","Die Hülle muss zwischen dir und der Landestelle sein. Bleib bis zum Einschlag im Streifen und weich weiter den Kugeln aus.")
cue("cover","Shattering Descent","raid","Get into the purple strip now. Outside is lethal.","The crust blocks the blast. Stand on the far side of the crust, away from the landing spot. Next to it is not safe.",
    "Jetzt in den violetten Streifen. Draußen ist der Einschlag tödlich.","Die Hülle fängt den Einschlag ab. Stell dich hinter sie, von der Landestelle aus gesehen. Daneben zählt nicht.")
cue("safe","Shattering Descent","raid","You are in cover. Stay in the strip until impact.","After the blast, the old dark puddles become gold. That is your damage window, not your shelter.",
    "Du bist geschützt. Bleib bis zum Einschlag im Streifen.","Erst danach werden die alten dunklen Pfützen gold. Das ist dein Schadensfenster, nicht dein Schutz.")
cue("burn","Crumbled Azerite","range","Now step into a gold pool: double damage and healing.","The tank brings the boss toward the gold. Use your damage cooldowns in a pool before it shrinks, and watch the fire ticks.",
    "Jetzt in eine goldene Pfütze: doppelter Schaden und doppelte Heilung.","Der Tank zieht den Boss Richtung Gold. Nutz deine Schadens-CDs in der Pfütze, bevor sie schrumpft, und achte auf den Feuerschaden.")
cue("buff","Crumbled Azerite","range","Buff active. Keep attacking, watch your HP.","You only get the training damage bonus while in the gold pool. Leave if you need to survive or when the pool runs out.",
    "Buff aktiv. Mach Schaden und behalte deine HP im Blick.","Im Training zählt der Bonus, solange du im Gold stehst. Geh raus, wenn die HP knapp werden oder die Pfütze verschwindet.")
cue("buffFar",cues.buff[1],"range","Buff active. Boss out of reach.",cues.buff[4],"Buff aktiv. Boss außer Reichweite.",cues.buff[6])
cue("finish","Azhemoth","range","Finish Azhemoth. Hold or tap attack while you move.","The last practice mechanic is complete. Damage now determines when the boss falls.",
    "Erledige Azhemoth. Greif im Laufen an.","Die letzte Übungsmechanik ist erledigt. Jetzt entscheidet der Schaden, wann der Boss fällt.")
cue("done","Azhemoth defeated","range","Pull complete. Repeat it to practice your reactions.","This rehearsal ends after the six-crystal section seen in the PTR video.",
    "Pull geschafft. Wiederhol ihn, um die Reaktionen zu üben.","Diese Probe endet nach der Sechs-Kristall-Phase aus dem PTR-Video.")

cue("collision","Crystalline Sling","raid","Crystals collided. The raid is stunned!","The stun lasts 8 seconds. Keep moving crystals apart and avoid the ones already on the wall.",
    "Kristalle kollidiert! Der Raid ist betäubt.","Die Betäubung dauert 8 Sekunden. Trenn die Flugbahnen und halte Abstand zu alten Wandkristallen.")
local phase={
    ["Get ready"]="ready",["Earthfracture Stomp"]="stomp",["Earthfracture Stomp: Fractured Earth"]="stomp",
    ["Crystalline Sling: aim at a free wall"]="aim",["Crystalline Sling: move clear"]="fire",
    ["Crystalline Tremor"]="tremor",["Rupturing Spikes"]="spikeCast",["Fractured Earth: move out"]="spikeout",
    ["Crystalline Rebound: leave the lines"]="recall",["Crystalline Rebound: dodge"]="rebound",
    ["Brilliant Ascent"]="ascend",["Brilliant Ascent: kite and dodge orbs"]="adds",
    ["Radiant Deluge"]="deluge",["Radiant Deluge: incoming"]="deluge",
    ["Crystalized Crust: find a husk"]="shelter",["Shattering Descent: get behind a husk"]="cover",
    ["Azhemoth defeated"]="done",
}
local labels={range={"DPS","DD"},you={"ON YOU","AUF DIR"},other={"ON TEAMMATES","AUF MITSPIELERN"},
    raid={"RAID","RAID"},tank={"ON TANK","AUF DEM TANK"}}
function G.Critical(s,locale)
    local o=s and s.criticalOverlap
    if not o or s.time>o.ends+.02 or s.player.dead then return end
    local german=de(locale)
    local stamp=german and "KRITISCHE ÜBERLAPPUNG" or "CRITICAL OVERLAP"
    if s.time<o.returnAt then
        return stamp,(german and "Ablage in %.1f s / Rückflug in %.1f s" or "Drop in %.1f s / Return in %.1f s"):format(o.dropAt-s.time,o.returnAt-s.time)
    end
    if s.time<o.dropAt then
        return stamp,(german and "Rückflug aktiv / Ablage in %.1f s" or "Crystals returning / Drop in %.1f s"):format(o.dropAt-s.time)
    end
    return stamp,(german and "Letzter Rebound-Puls in %.1f s" or "Last Rebound pulse in %.1f s"):format(math.max(0,o.ends-s.time))
end
function G.Resolve(s)
    if not s then return "ready" end
    if s.status=="finished" or s.defeated then return "done" end
    if EL.Azhemoth.Stunned(s) then return "collision",s.collision.ends end
    local key=phase[s.phase] or "reset"
    if G.Critical(s) then
        local o=s.criticalOverlap
        if s.time<o.markAt then return "criticalPrep",o.markAt end
        if s.time<o.dropAt then
            if not o.own then return "criticalUnmarked",o.dropAt end
            return EL.Azhemoth.SpikePlacement(s)=="overlap" and "combinedBad" or "combined",o.dropAt
        end
        if o.own and s.time<(s.escapePoolUntil or o.dropAt) then return "criticalExit",o.ends end
        return "criticalHold",o.ends
    end
    local inbound=key=="recall" or key=="rebound"
    if s.spike and s.spike.own then
        local placement=EL.Azhemoth.SpikePlacement(s)
        if inbound then
            return placement=="overlap" and "combinedBad" or "combined",math.min(s.spike.ends,s.phaseEnds)
        end
        return placement=="overlap" and "spikeBad" or placement=="inside" and "spikeInside" or "spikeReady",s.spike.ends
    elseif s.spike and not inbound then return "spikeWatch",s.spike.ends end
    if s.time<(s.escapePoolUntil or 0) then return "spikeout",s.escapePoolUntil end
    if s.tankWindow then return "other",s.tankWindow.ends end
    if key=="aim" or key=="fire" then
        if s.shots[1] and not s.shots[1].own then key=key=="aim" and "watch" or "fireWatch"
        elseif key=="aim" and s.slingConflict then key=s.slingConflict=="Sling hit a crystal at the wall" and "wall" or "blocked" end
    end
    if s.aerial and (key=="deluge" or key=="adds") then
        if key=="deluge" and s.phase=="Radiant Deluge" and not s.nextOrb and #s.orbs==0 then key="adds" end
        for _,h in ipairs(s.shardlings) do
            if not h.raider then return key=="deluge" and "delugeKite" or "kite",math.min(h.expires,s.phaseEnds) end
        end
        if #s.cover==0 and #s.shardlings>0 and (key=="deluge" or s.time-s.airStart<8) then
            return key=="deluge" and "delugeWatch" or "kiteWatch",s.phaseEnds
        end
    end
    if s.aerial and (key=="shelter" or key=="cover" or key=="adds") and #s.cover==0 then
        if EL.Azhemoth.Bonded(s) then return "bond",s.phaseEnds end
        if key~="adds" then return "adds",s.phaseEnds end
    end
    if key=="cover" and EL.Azhemoth.Protected(s) then return "safe",s.phaseEnds end
    if key=="adds" and #s.cover==1 then return "balance",s.phaseEnds end
    if s.burnStart and (key=="reset" or s.phase=="Burn: enter Crumbled Azerite") then
        if s.burnActive and s.melee and not EL.InMelee(s,EL.Azhemoth.MeleeTarget(s)) then return "buffFar",s.burnStart+10 end
        return s.burnActive and "buff" or "burn",s.burnStart+10
    end
    return key,s.phaseEnds
end
cue("combinedBad","Rupturing Spikes + Crystalline Rebound","you","Overlap! Find clean ground between two blue lanes.","Do not grow a puddle or cross a returning crystal to place yours.",
    "Dein Kreis überlappt eine Pfütze. Such freien Boden zwischen den Bahnen.","Leg getrennt ab und geh sofort wieder raus. Personal vor dem Rückruf-Puls, nicht erst beim Treffer.")
function G.Text(key,locale)
    local c=cues[key] or cues.ready
    local german=de(locale)
    return c[1],c[german and 5 or 3],c[german and 6 or 4],labels[c[2]][german and 2 or 1]
end
function G.Next(s,locale)
    if not s or not s.upcoming or s.player.dead or s.defeated then return "" end
    local n=s.upcoming
    local special={fire={"Shots lock","Kristalle feuern"},spikes={"Circles go out","Kreise werden verteilt"},
       spikeout={"Puddles drop","Pfützen fallen"},rebound={"Crystals return","Kristalle fliegen zurück"},
       burn={"Landing / burn","Landung / Burn"},done={"End of filmed pull","Ende des Video-Pulls"}}
    local tag=special[n.key]
    local german=de(locale)
    return ("%s %s  -  %.1f s"):format(german and "Als Nächstes:" or "Next:",tag and tag[german and 2 or 1] or G.Text(n.key,locale),math.max(0,n.at-s.time))
end
local notes={
    ["Sling hit a crystal at the wall"]={"Wipe: hit an old wall crystal. Aim for an unoccupied impact ring.","Wipe: alter Wandkristall getroffen. Ziele auf ein freies Wandstück."},
    ["Sling crossed another crystal's path"]={"Wipe: two crystal paths collided. Separate the aim lines before lock.","Wipe: Kristallbahnen kollidiert. Trenn die Zielbahnen vor dem Abschuss."},
    ["Crystalline Sling"]={"Hit by Sling. Step sideways as soon as it locks.","Von Sling getroffen. Geh beim Abschuss sofort seitlich raus."},
    ["Crystalline Rebound"]={"Hit by a returning crystal. Wait between the blue lanes.","Rückflug hat dich erwischt. Warte in der Lücke zwischen zwei Bahnen."},
    ["Fractured Earth"]={"Dark puddle damage. Step onto clear ground.","Schaden aus dunkler Pfütze. Geh auf freien Boden."},
    ["Radiant Blast"]={"Caught in the add's frontal. Stay on its back side.","Im Frontal erwischt. Bleib auf der Rückseite des Adds."},
    ["Radiant Deluge"]={"Orb hit: it leaves a burn. Sidestep into a gap.","Kugel getroffen: Sie brennt nach. Weich seitlich in eine Lücke aus."},
    ["Azerite Shardling reached you"]={"The Shardling caught you. Kite away before it reaches melee.","Das kleine Add hat dich erwischt. Kite, bevor es in Nahkampfreichweite ist."},
    ["Jagged Fists"]={"The fixate bleed is ticking. Keep distance to avoid more stacks.","Die Fixate-Blutung tickt. Halte Abstand, damit sie nicht weiter stapelt."},
    ["Shattering Descent: no cover"]={"Shattering Descent killed you: you were outside the purple strip at impact. Put the crystalized add between you and the landing spot, and stay in the strip until the hit.","Shattering Descent hat dich getötet: Du standest beim Einschlag außerhalb des violetten Streifens. Bring die Add-Hülle zwischen dich und die Landestelle und bleib bis zum Einschlag im Streifen."},
    ["Unbound Echoes"]={"The surviving large add's pulses killed you. Bring both adds to 1% close together.","Die Pulse des verbliebenen Adds haben dich getötet. Bring beide großen Adds möglichst gleichzeitig auf 1 %."},
    ["Pulsing Core"]={"Pulsing Core finished you off. Avoid extra orb and frontal damage while the adds pulse.","Pulsing Core hat dich getötet. Meide zusätzliche Kugel- und Frontaltreffer, solange die Adds pulsieren."},
    ["Rupturing Spikes"]={"Spikes hit as a circle expired. Give other circles space, and use a defensive before yours drops if you're low.","Ein Spikes-Kreis ist hochgegangen. Halte Abstand zu fremden Kreisen. Bei wenig HP vor dem eigenen Einschlag Personal ziehen."},
    ["Spikes: stood in another circle"]={"Another raider's circle hit you. Give marked teammates room.","Der Kreis eines Mitspielers hat dich getroffen. Gib markierten Spielern Platz."},
    ["Earthfracture Stomp"]={"Stomp finished you off. Use a Personal before the hit if you are already low.","Earthfracture Stomp hat dich getötet. Zieh vor dem Einschlag ein Personal, wenn du schon wenig HP hast."},
    ["Spikes: overlapping pool"]={"Puddles overlapped and grew. Use a separate clean patch next time.","Pfützen überlappt und sind gewachsen. Leg die nächste auf freien Boden."},
    ["Spikes: dropped inside"]={"Puddle left inside the room. Carry it farther out next time.","Pfütze zu weit innen. Bring die nächste weiter an den Rand."},
    ["Spikes: clean edge drop"]={"Clean edge drop. Leave the puddle now.","Sauber am Rand abgelegt. Geh jetzt aus der Pfütze."},
    ["Shattering Descent: sheltered"]={"Shelter worked. Move to a gold pool for the burn.","Schutz hat geklappt. Geh für den Burn in eine goldene Pfütze."},
    ["Crumbled Azerite: buff gained"]={"Damage buff gained.","Schadensbuff geholt."},
    ["Crumbled Azerite: missed buff"]={"Missed the gold-pool damage buff.","Schadensbuff aus den goldenen Pfützen verpasst."},
}
function G.Personal(s,locale)
    if not s or not s.ranged or s.player.dead or s.defeated then return end
    local en,deText
    local t=s.time
    if t<(s.defensiveUntil or 0) then
        return (de(locale) and "Personal aktiv: %.1f s" or "Defensive active: %.1f s"):format(s.defensiveUntil-t)
    end
    local reb=s.phase and s.phase:find("Crystalline Rebound",1,true)
    if reb or s.reboundPulse then
        en,deText="Personal before Spikes + Rebound. Get out of puddles.","Personal vor Spikes + Rebound. Sofort raus aus der Pfütze."
    elseif s.phase=="Earthfracture Stomp" and s.health<75 then
        en,deText="Low HP? Personal before the Stomp hits.","Wenig HP? Personal vor dem Stomp ziehen."
    elseif s.spike and s.spike.own and s.spike.ends-t<=2.4 and s.health<70 then
        en,deText="Low HP? Personal before your circle drops.","Wenig HP? Personal bevor dein Kreis einschlägt."
    elseif s.burnActive and s.health<60 then
        en,deText="Low HP in gold? Use Personal or step out.","Wenig HP im Gold? Personal ziehen oder rausgehen."
    elseif s.aerial and s.delugeDot and s.health<60 then
        en,deText="Orb burn + add pulses. Use Personal if low.","Kugelbrand + Add-Pulse. Bei wenig HP Personal ziehen."
    end
    return de(locale) and deText or en
end
function G.Feedback(s,locale)
    if not s then return end
    local err,good=s.coachError,s.coachSuccess
    local hit=s.player.dead and s.lastHit
    if hit=="Crystalline Rebound" and s.earthHitAt and s.time-s.earthHitAt<3 then
        return de(locale) and "Wie im PTR-Pull: Erst hat die dunkle Pfütze getickt, dann hat dich Crystalline Rebound getötet. Kreis ablegen, sofort raus und das Personal vor den Pulsen ziehen."
            or "As in the PTR pull: the dark puddle ticked, then Crystalline Rebound killed you. Drop the circle, leave immediately, and use your defensive before the pulses."
    end
    if not hit then
        if err and s.time-err.time<4.2 and (not good or err.time>=good.time) then hit=err.reason
        elseif good and s.time-good.time<3.2 then
            return notes[good.reason][de(locale) and 2 or 1],true
        end
    end
    return hit and (notes[hit] and notes[hit][de(locale) and 2 or 1] or hit)
end

