local _,EL=...
local C={};EL.ArchaedasCoach=C

-- These cases use only the practice state. The reference overlap is not
-- scheduled by wall-clock time; RNG and the intermission can move it.
local function activity(s)
    local mass,lanes,circle,orb
    for _,m in ipairs(s.masses or {}) do
        if not m.landed and (not m.born or m.born<=s.time+1.5) then mass=true;break end
    end
    for _,h in ipairs(s.lanes or {}) do
        local counts=h.kind~="star" and h.kind~="cosmos" and h.kind~="constellation"
        if counts and (h.start or s.time)<=s.time+2.7 and (h.ends or s.time)>=s.time then lanes=true;break end
    end
    for _,t in ipairs(s.marks or {}) do
        if t.kind=="lightning" or t.kind=="lure" then
            local dx,dy=s.player.x-t.x,s.player.y-t.y
            if (t.ends or s.time)>=s.time and dx*dx+dy*dy<((t.radius or .15)+.09)^2 then circle=true;break end
        end
    end
    for _,a in ipairs(s.adds or {}) do
        if a.kind=="apparatus" and a.own and (a.hp or 0)>0 and a.shield then orb=a;break end
    end
    return mass,lanes,circle,orb
end
local guide={
    ownStarMass={
        "Darkened Cosmos + Corrupted Mass",
        "Your star comes first. Drop it away from the soak lane.",
        "Stay on lit ground. Leave your star before returning to the next numbered Mass; don't pull two down together.",
        "Dein Stern zuerst. Leg ihn abseits der Soak-Fläche ab.",
        "Bleib im Hellen. Weg vom Stern, dann erst zum nächsten nummerierten Mass. Nie zwei gleichzeitig beschleunigen."},
    starMass={
        "Umbral Constellation + Corrupted Mass",
        "You're not marked. Route around the stars before soaking.",
        "Do not cross a star beam to get under a Mass. Use the clear route or let the next unaffected raider soak.",
        "Du bist nicht markiert. Lauf um die Sterne herum, bevor du soakst.",
        "Kreuz keine Sternenlinie für einen Soak. Nimm den freien Weg oder lass den nächsten freien Mitspieler rein."},
    lightningMass={
        "Directive: Eradicate + Corrupted Mass",
        "Dodge the lightning first. Then return to your numbered soak.",
        "Use the gap on the lit side. A stun can keep you in the Eclipse or put the next Mass too close to the last impact.",
        "Erst den Blitzen ausweichen. Dann zurück zum nummerierten Soak.",
        "Nimm die freie Lücke im Hellen. Ein Stun kann dich in der Eclipse festhalten oder den nächsten Einschlag zu nah auslösen."},
    eclipseMass={
        "The Dark Eclipse + Corrupted Mass",
        "Stay ahead of the Eclipse. Soak only from the lit strip.",
        "Wait until the previous impact and its healing absorb are under control; do not rush a second Mass.",
        "Bleib vor der Eclipse. Soake nur aus dem hellen Streifen.",
        "Warte, bis der letzte Einschlag und sein Heilungs-Absorb abgefangen sind. Zieh nicht gleich das nächste Mass runter."},
    kickAccess={
        "Unauthorized Access + Containment Apparatus",
        "Your kick is on the other side. Cross once, then interrupt the orb.",
        "Purging ramps in the light with Access. Crossing also hits the raid, so don't repeatedly cross the line.",
        "Dein Kick ist auf der anderen Seite. Geh einmal rüber, dann unterbrich die Kugel.",
        "Mit Access stapelt sich Purging im Licht. Jeder Übertritt trifft auch den Raid. Nicht hin und her laufen."},
    lockdownHazard={
        "Lockdown + floor hazards",
        "Spread your ring on your side of the Eclipse. Take a clear lane.",
        "The detonation knocks players back. Don't run through a guardian hit just to get farther from the raid.",
        "Verteil deinen Kreis auf deiner Eclipse-Seite. Nimm eine freie Bahn.",
        "Die Detonation stößt Mitspieler zurück. Lauf beim Verteilen nicht in eine Guardian-Bahn."},
    coreLightning={
        "Runaway Meltdown + Dark Lightning",
        "Step out of the lightning first. Then walk over the dropped core.",
        "Picking it up automatically sends it to the Mainframe. Don't carry it to the middle yourself.",
        "Erst aus dem Blitzkreis, dann über den abgelegten Kern laufen.",
        "Beim Aufheben fliegt er automatisch zum Mainframe. Du musst ihn nicht selbst in die Mitte tragen."},
}
function C.Overlap(s)
    if not s or not s.player or s.result or s.liveNetwork then return end
    local mass,lane,circle,orb=activity(s)
    local ownStar=s.cosmos and s.cosmos.own
    local starWave=s.cosmos or (s.lastStarAt and s.time-s.lastStarAt<3)
    if not starWave then
        for _,n in ipairs(s.stars or {}) do
            if (n.born and s.time-n.born<=4.2) or (n.untilTime and n.untilTime-s.time>=15) then starWave=true;break end
        end
    end
    if s.phase==3 and mass then
        if ownStar then return "ownStarMass" end
        if lane then return "lightningMass" end
        if s.eclipse>=.56 and s.player.x-s.eclipse<.36 then return "eclipseMass" end
        if starWave or s.massRisk=="star" then return "starMass" end
    elseif s.phase==1 then
        if s.lockdownEnds and (lane or circle) then return "lockdownHazard" end
        if orb and s.access and s.player.x>s.eclipse and (s.purging or 0)>0 then return "kickAccess" end
    elseif s.phase==2 and circle and s.console then return "coreLightning" end
end
local localized={
    ["Lockdown"]={
        "Dein Kreis: Geh aus der Gruppe. Bleib bis zum Einschlag auf freiem Boden.",
        "Nicht markiert: Lass Platz für die Kreise. Das nächste Team löst das Netz.",
        "Nach sechs Sekunden explodiert der Kreis und stößt nahe Spieler weg."},
    ["Darkened Cosmos"]={
        "Du hast den Stern. Leg ihn am freien Rand ab, ohne in die Eclipse zu laufen.",
        "Du hast keinen Stern. Lass den markierten Leuten Platz und meide ihre Verbindungen.",
        "Der Stern fällt an deiner Position. Nach der Ablage aus der Verbindung gehen."},
    ["Containment Apparatus"]={"Kick bei aktivem Access von der dunklen Seite.","Der Kick überträgt den Tether auf dich. Erst wenn der Orb in der Eclipse ist, fällt sein Schild."},
    ["Titanic Barrage"]={"Schild weg. Greif den Orb in Reichweite an und kick Barrage.","Barrage hinterlässt einen stapelnden DoT. Für den Kick musst du nicht die Eclipse kreuzen."},
    ["Directive: Eradicate"]={"Geh in die Lücke zwischen den Blitzen.","Die Blitze überqueren den Raum. Ein Treffer betäubt dich."},
    ["Directive: Whirlwind"]={"Raus aus der Guardian-Bahn.","Weich seitlich aus und bleib auf der dir zugewiesenen Eclipse-Seite."},
    ["Unauthorized Access"]={"Halte dich an deine Eclipse-Zuteilung.","Mit Access schützt dich die dunkle Seite. Wenn der Buff endet, wechsel zurück ins Licht."},
    ["The Titans' Will"]={"Bleib im Hellen und greif den Boss an.","Der Tank zieht Archaedas an der Kante mit. Nur mit Access wechselst du in die Eclipse."},
    ["Forging Strike"]={"Raus aus dem Kreis des Tanks.","Der Einschlag legt die Replication Circuits ab. Geh nicht in die glühenden Flächen."},
    ["Forging Strike / Replication Circuit"]={"Raus aus den blauen Ästen und in ein freies Feld.","Das Muster wächst vom Tank-Einschlag. Die Bahnen verlangsamen dich und entladen sich nacheinander."},
    ["Worldcore Warder"]={
        "Lass die Tanks den Warder steuern. Sobald er vom Boss getrennt ist, mit F auf ihn wechseln.",
        "Start bei 50. Im Licht steigt die Energie, im Dunkeln sinkt sie. Bei 0 explodiert er, bei 100 rastet er aus."
    },
    ["Reverberating Slams"]={"Zwei unvermeidbare Raidtreffer. Bei wenig HP Personal ziehen.","Zusätzlichen Flächenschaden vermeiden. Abstand zum Warder schützt nicht vor den Slams."},
    ["Dark Lightning"]={"Raus aus den blauen Blitzkreisen.","Lauf erst zum Kern, wenn der Einschlag vorbei ist."},
    ["Malevolent Upload"]={"Raus aus den violetten Landekreisen. Nicht soaken.","Dort landen die Custodians. Töte sie danach und lauf über ihre Kerne."},
    ["Runaway Meltdown"]={"Töte die Custodians und lauf über die blauen Kerne.","Die Kerne fliegen automatisch zur Konsole. Bei 15/15 endet die Intermission."},
    ["Core Discharge"]={"Der 15. Kern loest die Druckwelle aus. Fang den Rueckstoss ab.","Bleib auf hellem Boden. Danach kommen vier Totality-Pulse."},
    ["Extermination Beam"]={"Seitlich aus dem Strahl. Nicht entlang der Linie laufen.","Mit Access kannst du den Apparat von der dunklen Seite kicken."},
    ["Eclipsed Verdict"]={"Raus aus dem Tank-Einschlag. Gleich fallen die Masses.","Die Tanks wechseln. Soake danach nur den nächsten Kreis."},
    ["Directive: Bulwark"]={"Lauf um die goldene Barriere herum.","Reinlaufen stoesst dich weg und betaeubt dich."},
    ["Totality"]={"Bleib vor der Eclipse und mach weiter Schaden.","Der Raum wird enger. Lass Platz zum Ausweichen und fürs gestaffelte Soaken."},
    ["The Dark Eclipse"]={"Raus aus der Eclipse, zurück ins Licht.","Ohne Schutz tickt die Dunkelheit. Bleib vor der vorrückenden Kante."},
}
function C.Read(s,de)
    local key=C.Overlap(s)
    if key then local d=guide[key];return d[1],d[de and 4 or 2],d[de and 5 or 3],key end
    if not de or not s or s.result then return end
    local name=s.mechanic
    local net=s.liveNetwork
    if net then
        local hub=net.nodes[1].degree==4
        local own=EL.ArchaedasPuzzle.PersonalCrossings(net,1)
        local action=own==0 and "Deine Linien sind frei. Gib den anderen Platz zum Entwirren."
            or net.ring and "Zwei Linien. Stell dich zwischen deine Nachbarn, bis alle Linien blau sind."
            or hub and "Vier Linien: Geh in die Mitte." or "Drei Linien: Geh in eine freie Ecke am Rand."
        return name,action,
            ("Noch %d Kreuzungen. Bei null löst sich das Netz und ihr bekommt Access."):format(net.crossingCount)
    end
    if s.crossAdvice and (name=="Unauthorized Access" or name=="Void Convulsions") then
        local w=s.crossAdvice
        local goal=w.dark and "in die Eclipse" or "ins Licht"
        local action=w.heal and "An der Kante auf Heilung für den Raid warten."
            or w.wait>0 and ("Zur Kante. Warte den letzten Puls ab (%.1f s), dann %s."):format(w.wait,goal)
            or ("JETZT einmal %s wechseln."):format(goal)
        local detail=(w.grace or 0)>0 and (w.dark and "Purging startet in %.1f s. Geh nach dem letzten Puls rüber."
            or "Access ist abgelaufen. Noch %.1f s für den Rückweg ins Licht."):format(w.grace)
            or w.dark and ("Purging x%d. Im Licht steigt der Schaden jede Sekunde."):format(s.purging)
            or "Jeder Übertritt trifft den Raid. Geht nacheinander, nicht gleichzeitig."
        return name,action,detail
    end
    if name=="Containment Apparatus" and not s.protected then
        return name,"Ohne Access im Hellen bleiben. Lass jemanden drinnen kicken.",
            "Der Kick wechselt den Tether. Erst in der Eclipse verliert der Orb den Schild."
    end
    local d=localized[name]
    if name=="Worldcore Warder" then
        local warder
        for _,a in ipairs(s.adds or {}) do if a.kind=="warder" and a.hp>0 then warder=a end end
        local action=warder and (warder.plating and "Greif den Boss an, bis der Tank den Warder wegzieht."
            or (warder.absorb or 0)>0 and "Greif den Warder an. Sein Schild blockiert sonst Heilung.")
            or d[1]
        return name,action,d[2]
    end
    if name=="Lockdown" and d then return name,s.lockdownEnds and d[1] or d[2],d[3] end
    if name=="Darkened Cosmos" and d then return name,s.cosmos and s.cosmos.own and d[1] or d[2],d[3] end
    if name=="Corrupted Mass" then
        if s.lastMass and s.time-s.lastMass<1.6 then return name,"Warte auf die Heilung, bevor du den nächsten Mass beschleunigst.","Mehrere schnelle Einschläge stapeln den Heilungs-Absorb." end
        return name,("Soake nur den Kreis Nummer %d."):format(s.soakIndex or 1),"Im Kreis fällt der Mass schneller. Nie zwei zugleich beschleunigen."
    end
    if name=="Runaway Meltdown" then
        for _,a in ipairs(s.adds or {}) do
            if a.kind=="custodian" and a.status=="component" and a.own then
                return "Mainframe Component","Lauf über den hellblauen Kern.",
                    "Du musst ihn nicht tragen. Er fliegt von selbst zum Mainframe."
            end
        end
    end
    if name=="Unauthorized Access" then
        if s.access and s.player.x>s.eclipse and (s.purging or 0)>1 then
            return name,"Geh einmal auf die dunkle Seite und bleib dort.","Mit Access steigt Purging im Licht. Der Übergang trifft den Raid."
        elseif s.access and s.access-s.time<8 then
            return name,"Dein Schutz läuft ab. Mach dich für den Rückweg ins Licht bereit.",d[2]
        elseif s.access and s.player.x<s.eclipse then
            return name,"Kämpfe knapp hinter der Eclipse-Kante.",
                "Der Tank hält Archaedas auf der hellen Seite in Reichweite. Geh nicht tiefer ins Dunkle als nötig."
        end
    end
    if d then return name,d[1],d[2] end
end
local preview={
    lockdown={"Lockdown: check if you are marked","Lockdown: Prüfe, ob du markiert wirst"},
    constructs={"Adds: check your Apparatus assignment","Adds: Achte darauf, ob der Apparat dich bindet"},
    forgeWarn={"Forging Strike: give the tank room","Forging Strike: Mach dem Tank Platz"},
    guardian={"Whirlwind: find a gap on your side","Whirlwind: Such eine Lücke auf deiner Seite"},
    upload={"Upload: dodge the landing circles","Upload: Raus aus den Landekreisen"},
    lightning={"Dark Lightning: step out of blue circles","Dark Lightning: Raus aus den blauen Kreisen"},
    eradicate={"Eradicate: move into a gap","Eradicate: Geh in eine Lücke"},
    verdictWarn={"Verdict: leave the tank's circle","Verdict: Raus aus dem Tankkreis"},
    cosmos={"Cosmos: check for your mark","Cosmos: Prüfe, ob du den Stern bekommst"},
}
function C.Next(s,de)
    if not s or s.result then return end
    local i=de and 2 or 1
    local name=s.mechanic
    if s.liveNetwork then
        return ({"Once clear, cross into the Eclipse with Access.","Ist das Netz frei, geh mit Access in die Eclipse."})[i]
    elseif s.lockdownEnds then
        return ({"After the blast, untangle your links.","Nach dem Einschlag: Entwirre deine Linien."})[i]
    elseif s.cosmos and s.cosmos.own then
        return ({"After dropping the star, step away from its beams.","Nach der Ablage: Weg von den Sternlinien."})[i]
    elseif s.reforming then
        return ({"Totality: stay in the light for four pulses.","Totality: Bleib für die vier Pulse im Hellen."})[i]
    elseif name=="Unauthorized Access" and s.access then
        if s.player.x>s.eclipse and s.access-s.time>8 then
            return ({"Attack the boss from the dark edge.","Greif den Boss von der dunklen Kante aus an."})[i]
        elseif s.access-s.time<=10 then
            return ({"Return to the light as Access expires.","Wenn Access ausläuft: zurück ins Helle."})[i]
        end
    elseif name=="Containment Apparatus" then
        return ({"Attack once it crosses and loses its shield.","Greif an, sobald der Orb drüben den Schild verliert."})[i]
    elseif name=="Forging Strike" then
        return ({"After the strike, dodge the glowing circles.","Nach dem Schlag: Raus aus den glühenden Kreisen."})[i]
    elseif name=="Eclipsed Verdict" then
        return ({"Wait for the first numbered Mass.","Warte auf den ersten nummerierten Mass-Kreis."})[i]
    elseif s.phase==2 then
        for _,a in ipairs(s.adds or {}) do
            if a.kind=="custodian" and a.status=="component" and a.own then
                return ({"After pickup, stay in the light for the next wave.","Nach dem Aufheben: Bleib im Hellen für die nächste Welle."})[i]
            end
        end
        if name=="Malevolent Upload" then return ({"Attack the Custodians after landing.","Greif die Custodians nach der Landung an."})[i] end
    end
    local pick
    for _,e in ipairs(s.events or {}) do
        if e.at>s.time and preview[e.kind] and (not pick or e.at<pick.at) then pick=e end
    end
    if s.phase==1 and s.time>=200 then
        return ({"Meltdown: get to the lit side for adds and cores.","Meltdown: Rüber ins Helle für Adds und Kerne."})[i]
    elseif pick then
        return ("%s  (%.0fs)"):format(preview[pick.kind][i],math.ceil(pick.at-s.time))
    end
    if s.phase==2 then return ({"Collect until the console reaches 15/15.","Sammle weiter, bis der Mainframe 15/15 hat."})[i] end
    if s.phase==3 then return ({"Stay in the light and keep attacking.","Bleib im Hellen und greif weiter an."})[i] end
end

