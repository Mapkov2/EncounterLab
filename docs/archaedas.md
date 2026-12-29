# Heroic Echo of Archaedas / The Worldcore

Enter with /el archaedas or choose Echo of Archaedas - Heroic and press Start.
**Full Pull is the default**; select Solo Puzzle or Group Puzzle explicitly to drill
Lockdown without the rest of the fight. The two standalone drills are unchanged.
Move, turn, strafe and jump with the same bindings as Azhemoth. Left-drag orbits,
right-drag controls facing, and the wheel zooms. The 3D arena uses the bronze
rings and moving Eclipse front from the PTR room as reference.

## Lockdown Network

The [current comparison](fidelity-archaedas-xalatath.md) covers three public pulls and the solo lab. Apparatuses initially tether the nearest actor. Free allies bring a tether toward the lit edge so their opposite group can interrupt. The stronger orange line identifies your tether. A kick transfers it. Defense Matrix reduces direct damage by 99% until the Apparatus crosses, so automatic attacks prioritize other targets. The separate interrupt assignment can belong to a different player.

1. **Lockdown:** separate your mark from the other players during its **6 seconds**;
   it explodes within **8 yards** and knocks back nearby players.
2. **Count your links** in the five-mark version. The four-link player is the hub.
   The four three-link players are the corners. The rim links tell you who goes
   next to whom; don't swap a connected corner with the opposite corner.
3. Put the hub inside and make a square around it, or a non-crossing equivalent.
   Move one player at a time if the group is confused. Pink marks a crossing;
   light blue marks a clean link. Shared endpoints are normal, beam overlaps
   and pixel stacking are not a solve in this drill.
4. In the actual fight, the links grant **Unauthorized Access** when there are
   no crossings. Cross into The Dark Eclipse with access; crossing itself does
   raid damage, so stagger the transitions. The logs confirm that six-player networks also resolve, but do not expose
   which player is linked to which. The six-player layout remains unverified. This drill uses a
   24-second network practice timer, not a stated fight timer.

**Solo puzzle:** four NPCs move into position while you play one marked person.
**Group puzzle:** the WoW party/raid leader clicks Host, others Join, then the
host clicks Start together. Set one to two five-mark practice networks via
actual attendance: 2–5 humans use one wheel, 6–10 use two simultaneously;
remaining slots use NPCs. Both wheels must solve. This isn't a claim about a
real ten-mark PTR topology. Movement uses a host-authoritative snapshot;
only your own slot can be moved. When a participant leaves, the remaining
players return to the lobby and can start with bots. All players need the
same protocol version. All traffic stays in your WoW party or raid, and the
drill is unavailable during combat. On success or failure the prompt offers
a redo; in co-op the host commits that reset for everyone.

**Full pull:** solo, ranged perspective. F shoots; Interrupt (separate button)
is for the Containment Apparatus. Personal is a six-second defensive, useful at
Core Discharge and dangerous lightning/star/Mass overlaps; it can't prevent a
lethal failed Lockdown or Eclipse hard stop. Walk over fallen Mainframe Components;
they fly into the console as in Dratnos's footage. Lockdown resolves in the arena without stopping the pull. After a wipe or kill, a button opens the last personal Lockdown seed in the standalone solo drill. This is a training
reconstruction with scripted teammates and approximate timings, not a
claim of exact live tuning or ongoing raid assistance. This build includes
one shared group drill and a separate **solo** full pull, not a co-op full fight.

## References

- Kalamazi [puzzle breakdown, 1:53–3:32](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=113s),
  [long pull, 12:05](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=725s) and
  [public report](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N).
- Dratnos [Echo of Archaedas chapter, 46:32–55:42](https://www.youtube.com/watch?v=mr7nIDQzak4&t=2792s).
  [First Lockdown](https://www.youtube.com/watch?v=mr7nIDQzak4&t=2825s),
  [15 components auto-deposit](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3124s),
  [final phase](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3175s).
- PTR Dungeon Journal as published by [Wowhead](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106),
  [Lockdown](https://www.wowhead.com/ptr-2/spell=1321545/lockdown) and
  [Lockdown Network](https://www.wowhead.com/ptr-2/spell=1321578/lockdown-network).
- Group addon API verified against Gethe's mirrored live UI at 440c243e015489ff216f2f57a92530ee10643c2d
  (Blizzard_APIDocumentationGenerated: ChatInfoDocumentation, ChatConstantsDocumentation, UnitDocumentation).



### PTR combat-log sample

All rows are from the publicly available Heroic report linked by Kalamazi.
The video chapter labeled "Boss Kill" pairs with an Archaedas pull, not a
logged Archaedas kill. The report lists nineteen Heroic Archaedas wipes.

| Pull | Observed marked targets | Network resolution |
| --- | --- | --- |
| [23](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=23&type=auras&spells=debuffs&view=events) | 5 at 00:06.001 | Access on all five at 00:17.019 |
| [27](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=27&type=auras&spells=debuffs&view=events) | 5 in each of the first two waves | Access on all five in both |
| [36](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=36&type=auras&spells=debuffs&view=events) | 6 first, 4 in second visible wave | Access on all six, then all four |
| [41](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=41&type=auras&spells=debuffs&view=events) | 6 in first two waves | Access at 00:26.458 and 01:25.801 |

The [boss cast log for pull 41](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=41&hostility=1&type=casts&source=110&view=events)
places Lockdown detonation around 00:12, 01:15 and 02:18. The rehearsal
starts the six-second marks around 00:06, 01:09 and 02:12 to match.
Totality appears at 04:41, then Eclipsed Verdict about every 30 seconds from
05:00. Intermission length varies with component pickups. The complete rehearsal
calibrates recurring phase-three mechanics to the logged intervals while
leaving the simulated final burn and kill clearly distinct from real data. Combat logs show targets and successful
clears, not the individual tether edges. The crowded footage at 12:24 shows
the crossed beams but not every endpoint clearly enough to derive a six-player rule.

Filtered first-mark auras across **all nineteen pulls**: pulls 23–31 opened
with five marks; pulls 32–41 opened with six. Later waves ranged from one
to six marked survivors/targets. This shows why training should teach
the geometric rule rather than assume that every cast has five targets.
It does not establish a universal reason for the count changing.


### Comparison of long verified Heroic attempts

The [Consequence report](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24)
shows a Wipe at **34%** after **8:02**. This is deeper than
[Kalamazi pull 41](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=41),
a Wipe at **52%** after **7:35**. The independent
[Korean report](https://www.warcraftlogs.com/reports/jWRw4xkp6mY9nV2h?fight=33)
shows 70% after 3:44. [Klemms's report](https://www.warcraftlogs.com/reports/GBwMJ9myW2YkqAVr?fight=33)
shows **39%** after **6:57**. The official Worldcore PTR
[public Heroic kill filter](https://www.warcraftlogs.com/zone/reports?zone=60&boss=53546&difficulty=4&class=Any&spec=Any&keystone=0&kills=2&duration=0)
returned no reports on Dec 5, 2026. Comparing the boss section of every
report in the public [five-minute-plus wipe filter](https://www.warcraftlogs.com/zone/reports?zone=60&boss=53546&difficulty=4&class=Any&spec=Any&keystone=0&kills=1&duration=300)
confirmed 34% as the lowest public result found, including duplicate logs
of the same attempt. This does not rule out unlisted or private data.
The video label "Boss Kill" is not used as kill evidence.

| Event | Consequence pull 24 | Kalamazi pull 41 |
| --- | --- | --- |
| First three Lockdown detonations | 00:12, 01:15, 02:18 | 00:12, 01:15, 02:18 |
| Totality cast | 04:21.119 | 04:41.309 |
| First Eclipsed Verdict | 04:39.884 | 05:00.070 |
| Verdict recurrence | approx. 30 s | approx. 30 s |

[Consequence casts](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&hostility=1&type=casts&view=events&source=167)
and [Kalamazi casts](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=41&hostility=1&type=casts&source=110&view=events)
separate repeatable cast timings from intermission duration, which is not
a fixed timer. Standalone Mainframe and Totality practice starts use the
same game rules as entering those phases naturally. The simulation's kill
endpoint and health tuning are not inferred from a live kill.

The [39% pull cast list](https://www.warcraftlogs.com/reports/GBwMJ9myW2YkqAVr?fight=33&hostility=1&type=casts&view=events) independently corroborates Totality at 04:21.809, first Verdict at 04:40.585, then approximately every 30 seconds.


### Seeded Range-DPS duties and critical overlaps

The pull alternates two Lockdown cohorts like the filmed pulls. A new seed
picks whether you are in odd or even casts; you see both a personal spread
and an NPC wave. It also picks the assigned Apparatus lane and varies
personal Darkened Cosmos and Mass layouts. The tank swaps always belong to
NPCs. The same seed and checkpoint reproduce the same training assignment.
These seed probabilities are an exercise design, not measured PTR targeting rates.

The warning changes by actual overlap, not by an absolute timer. In the
[Consequence death recap](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&type=deaths),
Purging, Containment and Void Convulsions are present at 1:45–1:49.
Constellation and Mass coincide in the 4:59 recap; the
[Mass timeline](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&type=damage-taken&by=ability&ability=1323698&view=events)
places an impact at 4:58.876. At 7:26–7:32 the recap combines Eclipse,
Whispers and Mass. This is not a suggestion that every seeded pull has
the same damage timings. Coach order: put down your own star outside the
soak path, clear active lightning and stay in the light before accelerating
a Mass; heal after each landing instead of stacking impacts.

The default full-pull 3D camera shows an original bronze ring floor,
the approaching blue-violet curtain and client-owned PTR boss/add models.
The scene remains 3D for the full pull, in-fight Lockdown and both isolated
puzzle drills. There is no click-to-move board. No client assets are bundled. Reference: [Kalamazi 0:20](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=20s)
and [Cairnsy 11:55](https://www.youtube.com/watch?v=m6HyBGBu63g&t=715s).
The actual terrain mesh and native effects are not copied.


Group drill movement uses the same local input and camera, with the existing
host-authoritative position updates. Wow-style camera direction and jump are
local to each trainee, not changes to a peer's positional authority. Rendering
and input-frame actions were checked offline; live WoW/PTR verification remains
separate.


## Version 0.11.4: default full pull anchored to WCL pull 24

Source: [Heroic replay and cast times](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&hostility=1&type=casts&view=events&source=167),
[Warders](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&hostility=1&type=casts&view=events&source=174),
[Guardians](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&hostility=1&type=casts&view=events&source=172),
[Meltdown hits](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&type=damage-taken&ability=1325520&view=events),
[Dark Lightning hits](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&type=damage-taken&ability=1325258&view=events),
[Mass hits](https://www.warcraftlogs.com/reports/wBr8V1pgPQd9y3Zk?fight=24&type=damage-taken&ability=1323698&view=events).
Use the journal for mechanics and footage for visual/positioning context; do
not interpret every damage entry as a cast (an avoided hit will not appear).

| Segment | What the rehearsal follows | What is reconstructed |
| --- | --- | --- |
| The Titans' Will | Three six-second Lockdown marks, seven Forging Strikes, six pairs of Warder Slams, four logged Whirlwind windows | 3D positioning, construct spawn anchors, NPC movement/targets, unverified beam layouts |
| Meltdown | First Meltdown tick at 3:34; six upload windows, five observed Lightning windows; no boss damage while offline; 15 pickups trigger Core Discharge | Upload counts within each pack and unaffected impact sites, pickup pace, transitional knockback, healing and damage |
| Totality | At ~4:21 on a clean route; first Verdict at ~4:39.884, seven logged Verdict casts; first four Mass sets use logged impact anchors and can coexist with the next Verdict; Cosmos in the gaps | NPC placements, missing/approximate Eradicate and Cosmos times, later Mass offsets, damage tuning |
| Beyond 8:02 | Explicitly labeled Practice continuation; puts the same seeded duties under mounting pressure and continues to 0% | The source ended at 34%. The extension, health curve and victory are training, not a later logged kill. |

The full pull follows these timings on the encounter clock. In 0.11.4 the
personal Lockdown paused that clock for the solve/retry screen; 0.11.5 replaces
that behavior. Timings after the Mainframe shift with the 15th pickup. The suite clears to 0% on four seeds, and also clears with direct
Azhemoth movement controls. The scripted test runs reach around 32-33% at
the source wipe time; their victory times are not target times for the player.
Real-client rendering and tuning remain unverified.

## 0.11.5: continuous Azhemoth-style pull

The full pull never swaps rooms or puts a dialog between a mechanic and the
next cast. During Lockdown the same character and NPCs keep their world
positions, the tethers form in place, the Eclipse advances and the player
can still shoot. Solve to earn Access automatically; a failed network ends
the pull and tells you why. The upper action card appears for assignments and
imminent mechanics. Explain opens the current action and detail only on demand.
The last personal Lockdown can be practiced separately from the end recap.
Solo and group puzzle behavior are unchanged. Timings still follow the 34%
reference with an extrapolated ending; the five-player topology remains a
training layout, not a reconstruction of every PTR group size.


## 0.11.6: arena, tank route and action overlays

Visual references checked in Dratnos [opening](https://www.youtube.com/watch?v=mr7nIDQzak4&t=2799s)
and [Totality](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3175s), and Kalamazi
[Deploy Constructs](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=830s).
The authored layout emphasizes the wide olive disc, warm metal rim, cutaway
teal wall bays, low layered console in the center, and blue Eclipse wisps.
The boss is cyan in Stage One and has purple presentation in Totality. The
assets are a reconstruction, not the native geometry or screenshots.

The tank leads Archaedas just on the lit side of the moving wall; players
with Access can fire from the other side. The other tank takes the Warder.
When the mainframe discharges the boss reforms and resumes the boundary route
in Totality. The live main instruction and the next required action are
drawn directly over the viewport, with compact gauges and no artificial
top or bottom bars around the arena. The reference wipe and simulated kill
boundary remain as documented above.

## 0.11.7: shared Worldcore fight card

Archaedas uses the same centered guide widget as Azhemoth: player HP above
boss HP, a phase/assignment/countdown row, the name and current action,
context, the next mechanic, and Personal/Explain. The room still fills the
viewport; Lockdown, the rest of the fight and the puzzle-only modes keep
their previous rules.


## 0.11.8: readable mechanics and material pass

Visual checks: [Kalamazi Lockdown](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=739s),
[Apparatus and Warder](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=838s),
[Dratnos Mainframe](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3134s) and
[Totality](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3220s).
Pale blue Lockdown rings and bright links follow their targets. In the drill,
pink still means crossing. Apparatus tethers are red-orange. Violet landing
discs and pale-blue lightning circles are deliberately distinct even when
both occur next to the Eclipse. The strip edges show danger width before the
wave, with active energy and a brief impact only when the simulation resolves
it. During Totality, lower rings mark where the dark, bright-rimmed Masses and
stars are relative to the Eclipse; the next numbered Mass is brighter.
Visual labels and colors help training and are not claimed as pixel matches
to the PTR. The guide, arena collision and source timings are unchanged.


## 0.11.9: actors and guardian charges

The tank's route now uses short movement legs and stops while maintaining the
Eclipse edge. Native model slots are stable when another add disappears.
Locomotion depends on measured horizontal movement, not turning, while a
paused rehearsal freezes actor animation. Whirlwind and Eradicate use
camera-clipped, soft-edge floor strips with a moving wake. The visible strip
still covers the original collision width and the guardian keeps its original
travel schedule. Tested with the offline model API mock, not in the PTR.


## 0.12.0: practice entry points and interrupts

/el opens the raid picker: Worldcore → Echo of Archaedas → choose a
practice entry. /el archaedas still selects Archaedas directly. The
training sidebar has an Exercises button; in fullscreen Escape brings
the sidebar back without discarding the attempt. Full pull, Apparatus,
Meltdown, Totality and the Mass checkpoint all continue through the rest
of the fight from their starting position.

Default **T** kicks an active Apparatus cast; change it under Controls if
needed, or click Kick. Watch the live cast bar for range and availability.
Interrupt the shielded Apparatus from within the Eclipse with Access to
pull it across and remove the shield. During Meltdown, defeat Custodians
and walk over light-blue dropped cores: each flies into the console,
which needs 15. No extra deposit interaction is required.

### Meltdown vs. Corrupted Mass

[Dratnos 51:43–52:50](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3103s) shows Meltdown: dodge landing circles, kill the channeling Custodians, and walk over their drops. In the PTR footage, 15 delivered components end Meltdown; there is no soak assignment in this phase. The console's raised bronze tiers, glowing central well and floating component bar are reconstructed from the [52:24 frame](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3144s).

[Dratnos 53:23–53:37](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3203s) and the [PTR Dungeon Journal](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106#echo-of-archaedas) describe the later Totality mechanic: standing underneath accelerates Corrupted Mass. Every landing hits the whole raid and applies the Corruption heal absorb; the next landing deals triple damage if that absorb remains. The trainer numbers the suggested order and shows when the simulated healers have cleared the absorb. [Kalamazi at 9:10](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=550s) independently shows the console and component drops; [10:18–11:05](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=618s) explains passive fall versus pulling individual stars down in sequence. The exact simulated heal and fall rates are practice tuning, not official PTR values or fixed raid assignments.

### Lockdown handoff

The [PTR Dungeon Journal](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106) describes the clear condition as no beams crossing. A square with a hub is a teaching layout, not a required pattern. No additional minimum-distance or hold timer gates the solve. The initial six-second blast is a separate spread check. Once the network resolves, only its linked cohort gains Access. The player moves into the Eclipse with that cohort while the fight keeps ticking; only the visual links linger briefly. Standalone practice still offers to repeat the seed, and retains the 24-second practice deadline.

[Kalamazi’s footage](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=747s) and [Dratnos’s guide](https://www.youtube.com/watch?v=mr7nIDQzak4&t=2792s) show spread, entanglement and the phase continuing during the mechanic. [Warcraft Logs Replay, pull 41](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=41&view=replay) advances but does not show usable player traces during the opening network. The event series confirms Access grants, not each player’s path or the six-target edge list. Bot routes are authored for the verified five-node teaching graph rather than presented as replay data.

### Continuing after mistakes

In a full pull or phase checkpoint, a personal hit still applies its damage
and normal control effects. A lethal hit restores 35% player HP and gives
2.8 seconds of practice protection; boss HP, arena, positions, casts, and
fight time remain unchanged. The HUD names the mistake, and assisted finishes
list the number of recoveries. A missed Lockdown practice deadline releases
the links without awarding Unauthorized Access. Standalone puzzle drills
still offer an immediate redo rather than continuing a pull.

Raid-wide damage also hits a separate aggregate training raid-health pool.
Personal mitigation and recovery do not protect that pool. Its depletion
(e.g. several Corrupted Masses while Corruption is active) or a scripted
raid-ending condition such as the full Eclipse stops the fight.

[Dratnos 47:42–48:18](https://www.youtube.com/watch?v=mr7nIDQzak4&t=2862s)
shows Purging beams on linked players still in the light, then the blue
Replication Circuit fractal from Forging Strike and the decision to wait for
raid health before crossing. The trainer applies a Void Convulsions pulse per
crossing and coaches a 0.9-second gap; that gap is a drill aid, not a game
cooldown. Branch dimensions and growth are reconstructed from the footage.
An Apparatus kick transfers the tether; only bringing it into the Eclipse
removes its shield. The Warder plate shows Resonance rising in light and
falling in darkness (0 = Overload, 100 = Enrage). Meltdown starts when the wall crosses x=0, regardless of boss HP, matching the [PTR Journal transition](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106).

The [Totality footage at 53:18](https://www.youtube.com/watch?v=mr7nIDQzak4&t=3198s)
shows parallel cyan Eradicate lanes. The trainer uses a bright traveling core
and leaves the gaps unlit; the dim floor width indicates the full collision
strip during the cast.

### Practice burn and Apparatus kills

Only the practice extension after 8:02 gets a higher raid and player damage
budget. The Eclipse deadline and pre-8:02 pacing are unchanged; the NPC raid
cannot finish the encounter unaided. After the Eclipse strips an Apparatus
shield, F prioritizes in-range Apparatus over other adds (your tether first).
The Orb shows its HP and shatters at zero, ending its cast and tether.

### Worldcore Warder

[Dratnos 48:58–49:35](https://www.youtube.com/watch?v=mr7nIDQzak4&t=2938s)
and [Kalamazi 4:58–5:22](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=298s)
show the tank hand-off. The Warder starts at 50; each tick adds 3 in the lit
half or removes 3 in the Eclipse. Zero causes Corruption Overload, while 100
permanently enrages it (not an instant explosion). The NPC tanks do the swap.
As ranged, wait for the plating link to drop, then shoot the separated Warder
and break its Neutralizing Shields at 66% and 33%. The two blue slam pulses
are raid-wide, not circles to run out of. See the [PTR Journal dump](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106#echo-of-archaedas).
The training plating range and visual effects approximate the footage and are
not extracted spell animations.

### Pull music

The **Music** switch in the bottom-right of the arena enables Blizzard's
[Battle 01](https://www.wowhead.com/ptr/sound=289886/battle01) for running full
pulls and checkpoints. It uses client FileDataID 53225 and the game's own
Music channel. It stops while paused or in menus, when the pull ends, or
when leaving training; puzzle drills are silent. No sound file is shipped,
global sound settings are not changed, and the victory fanfare is separate.

### Training cue

An optional native sound from the Tyr set used by the raid model signals the start of Totality. This trigger is set for training, not a confirmed raid voice line. Toggle Worldcore training sounds in Controls; music is separate. The [PTR client sound data](https://wago.tools/db2/CreatureSoundData/csv?build=12.2.0.71269) identifies the source.

The dark-facing forks of Replication Circuit extend through the curtain (see [Dratnos around 48:02](https://www.youtube.com/watch?v=mr7nIDQzak4&t=2882s)). The visible ribbon and the simulated slow/damage share the same width on both sides. The training dimensions approximate the reference.

### Learning stop

Full-fight practice pauses to explain avoidable mechanic mistakes. **Continue pull** keeps your current state; **Retry from here** rolls back to an earlier state of the same attempt, retaining its seed, assignments, health and pending casts at the rewind point. After a wipe the failed state cannot continue, but the rewind remains available. Ordinary raid pulses and standalone puzzle/Sling drills do not open this dialog. Rewinds are assisted practice.

### Heroic source check

Extermination Beam follows the current Containment tether after a redirect, not the original target. The Verdict impact stays on the marked tank; taking it while Null Fracture remains stacks the vulnerability. Only active Overwrite channels increase Runaway Meltdown damage. These corrections follow the PTR Dungeon Journal; the five-link teaching layout and the late practice extension remain unchanged.
