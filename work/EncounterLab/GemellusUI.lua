local _,EL=...
local F=EL.GemellusFight
local function tr(en,de) return (GetLocale and GetLocale()=="deDE") and de or en end
local function both(en,de) return function() return tr(en,de) end end
local reasons={
 splash={"Your Sear hit a teammate. Keep the blue circle clear for every pulse.",
  "Dein Sear traf einen Mitspieler. Halte den blauen Kreis bei jedem Puls frei."},
 fall={"You fell off the platform. Move inward before the next Gravity Pulse.",
  "Du bist von der Plattform gefallen. Geh vor dem nächsten Gravity Pulse weiter nach innen."},
 empower={"Empowered Gravity Pulse knocked you farther than the normal version. Start farther inside and run back between pulses.",
  "Verstärktes Gravity Pulse hat dich weiter zurückgestoßen. Geh vorher weiter rein und lauf zwischen den Pulsen zurück."},
 blue={"You were too close to a player with Psychic Sear. Spread away while the blue circle ticks.",
  "Du standest zu nah an einem Spieler mit Psychic Sear. Geh auf Abstand, solange der blaue Kreis tickt."},
 ripSpot={"Your Cosmic Rip landed in the middle. Drop your Null Zone near the edge without stepping off.",
  "Dein Cosmic Rip lag in der Mitte. Leg die Null Zone weiter außen ab, ohne von der Plattform zu laufen."},
 clipped={"Another player's Cosmic Rip clipped you. Spread out when the purple circles appear.",
  "Dich hat der Cosmic Rip eines Mitspielers erwischt. Verteil dich, sobald die violetten Kreise erscheinen."},
 zone={"You walked through a Null Zone. Go around the dark pool, even when the boss is elsewhere.",
  "Du bist in eine Null Zone gelaufen. Umgeh die dunkle Pfütze, auch wenn der Boss woanders steht."},
 failure={"Silent Oblivion completed. Interrupt Mercurial Gemellus; a successful kick splits the enemy but not the total HP.",
  "Silent Oblivion ging durch. Kick Mercurial Gemellus. Der Kick teilt das Add, aber nicht seine gesamten verbleibenden Lebenspunkte."},
 repeated={"This constellation was already broken. Pick an unused layout and stand on your assigned marker.",
  "Diese Konstellation ist schon erledigt. Wähle eine unbenutzte Formation und geh zu deinem Marker."},
 invalid={"The players didn't create a valid constellation. Follow your marker: all spread, one stack plus solo players, or exactly two stacks.",
  "Die Aufstellung war keine gültige Konstellation. Geh zum Marker: alle einzeln, ein Stack plus Einzelne oder genau zwei Stacks."},
 fourth={"The fourth Proliferate has no unused constellation. The raid must defeat Gemellus before this cast finishes.",
  "Beim vierten Proliferate ist keine Konstellation mehr übrig. Besiegt Gemellus, bevor der Cast endet."},
 enrage={"The constellation enrage overwhelmed the raid. Finish sooner or correct the formation that started it.",
  "Der Konstellations-Enrage hat den Raid überrannt. Spiel den Kill vor dem vierten Cast oder korrigiere die fehlgeschlagene Formation."},
 dust={"The raid could no longer keep up with incoming damage. Check lingering circles, interrupt windows and Wrack.",
  "Der Raid kam mit dem Schaden nicht mehr hinterher. Prüfe Bodenflächen, Interrupts und den Heilungsabsorb Wrack."},
}
local function why(k)
 local r=reasons[k] or reasons.dust
 return tr(r[1],r[2])
end
local function coach(s)
 local p=s.player
 local name,action,detail,next,at,badge
 local function event(which,t)
  if t and t>=s.time and (not at or t<at) then at,next=t,which end
 end
 local z=s.proliferate
 local mark,ownSear,rip,sear,soon
 for _,m in ipairs(s.markers) do
  if m.from==p then
   if m.key=="rip" then mark=m elseif m.key=="sear" then ownSear=m end
  elseif m.key=="rip" then rip=true
  elseif m.key=="sear" then sear=true end
 end
 if z then event(F.names.stars,z.ends) end
 for _,e in ipairs(s.events) do
  if F.names[e.key] then event(F.names[e.key],e.at) end
  if e.key=="gravity" and s.shattered.swarm and e.at-s.time<=3 then soon=true end
 end
 local cast=not z and not mark and F.FindCast(s)
 if s.result then
  name=s.result=="won" and tr("Pull complete","Pull geschafft") or tr("Raid wipe","Raid-Wipe")
  action=s.result=="won" and tr("Gemellus Prime defeated.","Gemellus Prime besiegt.") or why(s.failKey)
  detail=tr("%d constellations broken / %d kicks / %d Mercurial splits","%d Konstellationen gebrochen / %d Kicks / %d Mercurial-Teilungen"):format(s.shatterCount,s.kicks,s.splits)
 elseif s.enraged then
  name=F.names.enrage
  action=tr("Burn now. The raid is taking increasing damage.","Jetzt Schaden. Der Raid bekommt immer mehr Schaden.")
  detail=s.wave>#F.layouts and why("fourth") or tr("The enrage follows an invalid or repeated constellation.","Bei einer ungültigen oder wiederholten Konstellation beginnt der Enrage.")
 elseif z and z.final then
  name=F.names.stars
  action=tr("Finish Gemellus now. Stay in range.","Besieg Gemellus jetzt. Bleib in Reichweite.")
  detail=tr("No constellation remains. Enrage starts when this cast ends.","Keine Konstellation mehr übrig. Am Ende dieses Casts beginnt der Enrage.")
  badge=tr("FINAL CAST","LETZTER CAST")
 elseif z then
  name=F.names.stars
  local layout=F.names[s.plan] or tr("No layout left","Keine Formation mehr übrig")
  local _,groups=F.Classify(z.goals)
  local stack=false
  for _,g in ipairs(groups) do for _,i in ipairs(g.slots) do if i==1 and g.size>=4 then stack=true end end end
  action=stack and tr("STACK on your indicated star marker.","STACK: Geh zu deinem markierten Stern.")
   or tr("SPREAD to your own star marker.","SPREAD: Geh allein zu deinem markierten Stern.")
  local nodes={p}
  for _,a in ipairs(s.raid) do nodes[#nodes+1]=a end
  local actual,_,big,small,other=F.Classify(nodes)
  detail=tr("%s. Now %d large, %d small, %d incomplete. Each solo star spawns an add.",
   "%s. Jetzt %d groß, %d klein, %d unvollständig. Jeder Einzelstern ruft ein Add."):format(layout,big,small,other)
  badge=not actual and tr("INVALID FORMATION","UNGÜLTIGE FORMATION")
   or s.shattered[actual] and tr("ALREADY USED","SCHON GESPIELT")
   or actual==s.plan and tr("HOLD POSITION","POSITION HALTEN") or tr("CHECK FORMATION","AUFSTELLUNG PRÜFEN")
 elseif ownSear and not mark and not cast and #s.pulses==0 then
  name=F.names.sear
  action=tr("YOUR SEAR: spread away from others. The circle follows you.","DEIN SEAR: Geh auf Abstand. Der Kreis folgt dir.")
  detail=tr("It pulses for six seconds and leaves no pool.","Er tickt sechs Sekunden lang und hinterlässt keine Pfütze.")
  badge=tr("ON YOU","AUF DIR")
 else
  local big,small=0,0
  if s.constellation then
   for _,a in ipairs(s.adds) do
    if a.hp>0 then
     if a.role=="major" then big=big+1 elseif a.role=="minor" then small=small+1 end
    end
   end
  end
  if mark then
   name=F.names.rip
   action=tr("YOUR RIP: move to free ground at your blue-green marker.","DEIN RIP: Geh zu freiem Boden beim blaugrünen Marker.")
   detail=tr("The pool lasts two minutes. Keep it away from teammates and off the middle.",
    "Die Pfütze bleibt zwei Minuten. Leg sie nicht neben Mitspieler oder in die Mitte.")
   badge=tr("ON YOU","AUF DIR")
  elseif #s.pulses>0 or soon then
   name=F.names.gravity
   local strong=soon or s.pulses[1].empowered
   action=(#s.pulses>1 or big==2) and tr("Get between the two push sources.","Stell dich zwischen die beiden Rückstöße.")
    or strong and tr("Move inward now. Keep the landing clear.","Jetzt nach innen. Halte die Landebahn frei.")
    or tr("Move inward against Gravity Pulse.","Lauf gegen Gravity Pulse nach innen.")
   detail=strong and tr("Leave room behind you. Just running against it won't work.",
     "Lass hinter dir Platz. Gegenlaufen allein reicht nicht.")
    or tr("There are several pushes, not just the first one.","Es gibt mehrere Rückstöße, nicht nur den ersten.")
  elseif cast then
   name=cast.role=="mercurial" and F.names.silence or F.names.sear
   action=tr("Interrupt the marked add.","Unterbrich das markierte Add.")
   detail=cast.role=="mercurial" and tr("Kick to split Mercurial. The copies share health; stack and cleave them.",
    "Kick zum Teilen. Die Kopien teilen sich HP; zieh sie zusammen und cleave sie.")
    or tr("Cleave nearby Minoris together.","Cleave eng stehende Minoris.")
  elseif s.constellation then
   name=s.constellation.shieldDown and F.names[s.constellation.name] or "Shield of Many"
   action=big==2 and tr("Kill both large adds first.","Töte zuerst beide großen Adds.")
    or small>0 and tr("Focus Minoris. Rotate kicks.","Fokus auf Minoris. Wechselt euch beim Kicken ab.")
    or tr("Kill the large add.","Töte das große Add.")
   detail=small>0 and big>0 and tr("Cleave nearby adds. Watch the large add's push.","Cleave nahe Adds. Achte auf den Rückstoß des großen Adds.")
    or small>0 and tr("Cleave nearby adds together.","Cleave eng stehende Adds zusammen.")
    or big==2 and tr("Stand between them for the pushes.","Stell dich beim Rückstoß zwischen die Adds.")
    or tr("Dodge Rip and leave room for the push.","Meide Rip und lass Platz für den Rückstoß.")
  elseif s.wrack>1 then
   name="Astral Cinders / Wrack"
   action=tr("The healers are clearing a heal absorb. Avoid extra damage.",
    "Die Heiler müssen Wrack wegheilen. Vermeid Zusatzschaden.")
   detail=tr("Use Personal if Wrack overlaps another hit.","Zieh Personal, wenn Wrack mit einem Treffer überlappt.")
  elseif rip then
   name=F.names.rip
   action=tr("Avoid purple Rip circles.","Meide die violetten Rip-Kreise.")
   detail=sear and tr("Rip leaves a pool. Dodge blue Sear too.","Rip bleibt als Pfütze. Meide auch blaue Sear-Kreise.")
    or tr("Rip leaves a pool.","Rip hinterlässt eine Pfütze.")
  elseif sear then
   name=F.names.sear
   action=tr("Stay out of the blue Sear circles.","Bleib aus den blauen Sear-Kreisen.")
   detail=tr("Sear leaves no pool. Avoid Null Zones.","Sear hinterlässt keine Pfütze. Meide Null Zones.")
  else
   name=F.names.dust
   action=s.shatterCount==3 and tr("Burn Gemellus now (+60%).","Jetzt Gemellus bursten (+60%).")
    or tr("Keep attacking. Plan the next unused constellation.","Greif weiter an. Plane die nächste unbenutzte Konstellation.")
   detail=tr("Each broken constellation increases damage taken by Gemellus by 20%%.","Jede gebrochene Konstellation erhöht den Schaden auf Gemellus um 20%%."):format()
  end
 end
 return name,action,detail,not s.result and at and (tr("Next: ","Danach: ")..next..(" / %.1fs"):format(at-s.time)) or "",badge
end
EL.WorldcoreSoloSpecs.gemellus={
 id="gemellus",short="Gemellus Prime",title="Gemellus Prime / Heroic",fight=F,scene=EL.GemellusScene,
 healthColor={.49,.28,.84,1},coach=coach,why=why,kick=true,
 phase=function(s) return tr("Constellations","Konstellationen")..(" %d/3"):format(s.shatterCount) end,
 badge=function(s) return s.shatterCount>0 and ("+%d%% DMG"):format(s.shatterCount*20) or nil end,
 lookback=function(m) return m.key=="stars" and 11 or 8 end,
 cast=function(ui,s)
  if s.proliferate then return F.names.stars,math.max(0,s.proliferate.ends-s.time),9 end
  local a=F.FindCast(s)
  if a then return (a.role=="mercurial" and F.names.silence or F.names.sear).." / "..("Kick [%s]"):format(ui.input:BindingLabel("kick")),math.max(0,a.ends-s.time),a.duration end
 end,
 action=function(ui,id)
  local f=ui.wcSoloFight
  if id=="kick" then
   if not f:Kick() then ui:Notice(tr("No interruptible cast in range, or Kick is on cooldown.","Kein kickbarer Cast in Reichweite oder Kick ist noch auf Abklingzeit.")) end
  else
   local ok,err=f:SetPlan(id)
   if ok then ui:Notice(F.names[id])
   else ui:Notice(err=="used" and tr("This constellation is already broken.","Diese Konstellation ist schon gebrochen.")
     or tr("This formation is locked for the current cast.","Die Aufstellung steht für diesen Cast bereits fest.")) end
  end
 end,
 help=both("Heroic / DPS. Choose an unused constellation and take your star marker. Kick Mercurial, then cleave the copies together at the boss. Take Rip out and move inward for Gravity Pulse.",
  "Heroisch / DD. Wähle eine freie Konstellation und lauf zu deinem Stern. Kick Mercurial und cleave die Kopien zusammen am Boss. Rip nach außen, bei Gravity Pulse nach innen."),
 checkpoints={{"pull",both("Full pull","Ganzer Pull"),both("Pull","Pull")},
  {"stars",both("First Proliferate: spread","Erstes Proliferate: Spread"),both("Spread","Spread")},
  {"swarm",both("Leader of the Swarm","Leader of the Swarm"),both("Swarm","Swarm")},
  {"pair",both("Two From One","Two From One"),both("Two Stars","Zwei Sterne")}},
 actions={{"invaders",both("Spread","Spread")},{"swarm",both("One stack","Ein Stack")},{"pair",both("Two stacks","Zwei Stacks")},{"kick",both("Kick [T]","Kick [T]")}},
}
