# Azhemoth · Worldcore Heroic reconstruction

Open `/el` → `Azhemoth - Worldcore` → **Full pull**. This follows the longer Heroic pull filmed by Dratnos through the third ground section and boss death (about 6:47). **Sling** isolates the bait and dodge without changing existing drills or scores. Rehearsal checkpoints and mistake replay remain available.

## Replay design

- The boss starts on the ground, moves toward the outer edge for Earthfracture Stomp and comes back to the middle before Sling, following the raid's reported positioning. Bonecrumble Slam alternates between the two NPC tanks. You play Ranged DPS throughout.
- The opening ground section has three casts of four crystals. Your live red tether follows you until release; avoid older crystals and crossing trajectories, then sidestep. The full pull reproduces ordinary impact damage/knockback, while the isolated drill still treats an impact as a practice failure. Colliding crystals remain wipe-level. Distance from the wall matters for tremor damage.
- Spikes mark four positions for six seconds and leave persistent earth. Overlapping pools grow. The inbound lines on Rebound share the same collision boundaries as the traveling crystals.
- See two separate Unbound Azerite, the Shardlings' pink fixate tethers and stacking Jagged Fists, and gold/blue orb volleys from the airborne boss. The simulated tank pair splits the Unbound Azerite, which the simulated raid reduces to husks. Use their purple cover and then the Crumbled Azerite burn pools, which shrink together.
- The second ground section uses five crystals; the final section after the second landing uses six. The end-of-video kill is represented. Temporary PTR bugs described in the video, such as a husk continuing to move and cast, are intentionally not reproduced.

## Evidence and how it is used

- [Dratnos Heroic PTR video and commentary](https://www.youtube.com/watch?v=mr7nIDQzak4), Azhemoth chapter 0:00–8:25. Standbilder: around 0:50 (gold Sling crystals and blue boss), 1:55–2:14 (dark earth and transitions), 2:43 (Deluge and tank add), 3:07 (cyan husks and purple safe veil), 3:46 (second ground phase), 6:29 (bright transformed pools), 6:49–7:09 (final six-crystal section and kill). Video cuts and PTR lag were not used as cast durations.
- [Official 12.2 test schedule](https://us.forums.blizzard.com/en/wow/t/midnight-eclipse-raid-testing-schedule/2434846/1); [Wowhead PTR NPC 271466](https://www.wowhead.com/ptr-2/npc=271466/azhemoth); [Wowhead PTR dungeon journal](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106).
- [Public Heroic 6:06 kill, Warcraft Logs boss-only cast events](https://www.warcraftlogs.com/reports/26GPx4n7ChL9K8Tp?fight=12&hostility=1&type=casts&source=27&view=events), 3 December 2026. Different group; used for stable cadence and cast times, not as the video's replay. Slam 04.706s, first Stomp 12.139s, Sling cast-success at 24.035 / 56.009 / 88.034s (each preceded by an 8s cast), Rebound 98.025s (2.02s cast), Ascent 109.040s (5s cast), and repeated second-section Sling events at 200.130 / 232.133 / 264.136s. The timing of the second Descent and the final ground section follow video landmarks rather than the earlier WCL kill. Other values, movement and phase choreography remain calibrated approximations.
- [Wago PTR DB2 12.2.0.71269](https://wago.tools/db2/JournalEncounterCreature?build=12.2.0.71269): Journal encounter 2902, instance 1327, NPCs 271466 (Azhemoth), 271787 (Unbound Azerite), 273091 (Azerite Shardling); native displays **144594**, **143126**, **83052**; native M2 fallbacks **7765999**, **7577198**, **1859601**. Terrain research used Map 3051, UiMap 2705 / UiMapArt 2238 and ADT 28,42. The silhouette was traced from the client map, capped at the access corridors and scaled using the map assignment (~1.16 yards per pixel). Native wall/Sling crystal props use 7390222/7390226 from the local ADT; the native Tremor effect 7658835 comes from the spell visual chain. No Blizzard files are redistributed: the addon asks the client to load native visuals by ID and uses original procedural fallbacks if unavailable.

## Verification limits

The WMO collision, camera positions, sound effects, precise particle placements, ten-player combat, healing, and phase triggers are not the live server implementation. The ceiling/walls and telegraphs are reconstructed, not a loaded copy of the exact 3D room. Boss health and off-role decisions are scripted. Model look and visibility still need a user-run PTR pass. Older clients without the PTR data will use approximations for missing assets.

The [Heroic Dungeon Journal](https://www.wowhead.com/ptr-2/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106) starts Unbound Echoes when the first add reaches 1%, then adds a stack every five seconds. The trainer applies its first +30% to the surviving add immediately, not five seconds after crystalization. The raid's two NPC tanks already position the adds 48 yards apart, beyond the Journal's 40-yard Resonant Bond range; freely repositioning those tanks is not part of this ranged-DPS trainer.

Use a separate test AddOns folder or back up your existing EncounterLab install. Neither local repository changes nor generated ZIPs were committed or pushed.

### Retail render compatibility (0.10.3)

Actual client screenshot showed a material checkerboard under Retail 12.1.7.71319. That build does not carry the PTR displays 144594/143126. Compatibility mode no longer requests Worldcore-only props, effects or raw models on 12.1.x. It uses the native Azerite elemental (display 83052, also verified in Live DB2), bundled crystal and impact visuals and the authored cavern floor. The original PTR models are kept for interface 120200+. Scene and behavior are verified off-client; the in-game visual check remains with the owner.

### Guided pull (0.10.4)

Both Full pull and Sling now open with the guide on. The right-side card automatically changes to the next action while the pull runs; Explain mechanic opens the current explanation and pauses only when you click it. German clients get German actions. In Sling, the red tether runs to the player and its dashed forecast continues to the wall; gold tethers go to assigned raiders. The live shot has bright side edges. Directional blue dashes warn of Rebound, then the active inward lanes brighten. A bad aiming angle is warned using the same wall/trajectory rules that enforce a collision on lock.

The nine simulated raiders now move in world space with speed-limited steering and retain their positions in replays. They hold tank and ranged formations, handle separate Sling lanes and real spike drops, leave gaps before the inward return, split at the two adds, take position behind the husks and move into the burn pools. Two volleys deliberately leave you unmarked so teammates can demonstrate all the steps. Two Shardlings also get their own NPC targets in the air phase. Their behavior is scripted for the rehearsal, not a reconstruction of another player's input log. The verified cast schedule and simulated fight duration are unchanged; local Azhemoth score versions remain separate from the prior choreography.

### Ranged DPS rehearsal (0.10.5)

- **Ground:** Leave the Stomp placement to the NPC tanks. Sling says who is marked: your red tether aims the crystal, and the dashed trajectory ends at a predicted impact ring. Older crystal positions persist with blue footprints; an invalid projected shot shows a red cross. Unmarked ranged NPCs go toward the center when it is safe for Tremor. Three volleys precede Rebound.
- **Rupturing Spikes:** The callout first names the cast, then identifies whether you or teammates are marked. Place your circle on clear ground at the edge, then leave it. A red circle previews real overlap with an older pool or an adjacent marked teammate. Overlapping pools grow; surviving a bad drop still produces corrective feedback.
- **Air:** Both NPC tanks split the big adds and aim them outward. First flight the NPCs demonstrate fixates; the second gives you a fixate, as in the footage. The guide distinguishes orbs, fixates, purple cover, the Descent impact, then the gold damage window. Purple projection and landing protection use the same dimensions.
- **Fail and repeat:** Wipe-level failures freeze the full pull instead of silently running the clock. Retry mechanic restarts at the most recent mechanic checkpoint and remains unranked. Nonfatal mistakes retain the flow and explain what went wrong.
- Rechecked [Dratnos, 0:42–2:11](https://www.youtube.com/watch?v=mr7nIDQzak4&t=42s) for aiming and falloff, [3:40–4:22](https://www.youtube.com/watch?v=mr7nIDQzak4&t=220s) for Sling mistakes and puddle growth, and [5:10–7:09](https://www.youtube.com/watch?v=mr7nIDQzak4&t=310s) for the second fixate, cover and ending. The Heroic cast log anchors Spikes casts (starts at 25.585, 57.622, 89.588 seconds), first Deluge starts (122.293 and 142.144 seconds) and first Descent's 4-second cast. The second intermission and final section are video-paced, not the same pull as the log. Add kills, target assignment, damage values and NPC paths remain a training reconstruction.
- **Practice damage:** Tap the current ability binding (F by default) for a short-cooldown ranged shot. The near Unbound Azerite is targeted in the air, or your close fixate; an add killed sooner becomes solid cover. While inside a gold pool, shots deal double damage. Live HP shows shot and simulated-raid damage. Phase floors ensure you see the full training sequence before Azhemoth can die. The other raiders can finish the script even if you focus entirely on movement.

### Persistent wall crystals (0.10.6)

Landed Sling crystals have a stable position inside the cave props and a distinct cyan silhouette, ground footprint and overhead ring. All landed salvos remain visible and collidable until Rebound. Aim, collision, visual footprint and Rebound use the same inset point. After Rebound the positions become free again. Restarting the separate one-salvo drill still resets the arena.

### Readable flight phase (0.10.7)

- [Kalamazi 4:02–4:35](https://www.youtube.com/watch?v=23IV7m1vsHk&t=242s) shows the paired Unbound Azerite, the small fixate adds and Radiant Deluge. The large adds crystalize at 1%. **Unbound Echoes** now increases the surviving add's pulsing damage when the two reach 1% apart; the ranged practice shot helps balance the pair. Surviving small adds can remain during the cover setup. Orb/raid count, timings of practice orbs and adds are solo-scaled.
- [Kalamazi 4:42–5:28](https://www.youtube.com/watch?v=23IV7m1vsHk&t=282s) and [12:25](https://www.youtube.com/watch?v=23IV7m1vsHk&t=745s): the violet strip behind the solid shell protects from the actual **Shattering Descent** cast, not from Radiant Deluge. The footage shows PTR lag and confusing timing; it does not prove a separate live mechanic. This rehearsal preserves the stable safe strip and does not simulate the lag or an already frozen add casting.
- The ground marks for orbs match their swept hit footprint; an impacting orb dissipates and leaves a burn. The add sinks into the floor, bursts and leaves clearly marked cover. The landing marker and sheltered indicator distinguish the boss side from the safe side. Landing outside cover is fatal in training and states what went wrong.
- After the impact, the old pools become gold. The player gets +100% damage and healing while inside and takes periodic fire damage. Pools shrink over time and are not soaks. Visible boss HP and centered instructions remain visible regardless of camera.

### Readable cave, sustained damage and Personal (0.10.8)

- The rock-and-amber ground texture is original and mapped once to the traced room. Deeper rock breaks frame clusters of amber deposits. The Deluge balls use a lit, marbled gold core and blue bloom, calibrated from [Kalamazi at 4:55](https://www.youtube.com/watch?v=23IV7m1vsHk&t=295s); their ground collision stays unchanged. As in the pull, a wall hit emits Crystalline Tremor, an expanding visual with distance falloff on its actual hit. This is separate from the direct crystal collision and lingering Fractured Earth.
- Hold or tap to shoot. Accepted boss hits no longer plateau at phase HP gates. During the Aerial Aegis the shot prioritizes adds or does 1% of its normal damage to the shielded boss. The very last sequence still plays; the boss subsequently dies at 0 HP rather than on a fixed timestamp.
- [Kalamazi's Heroic fight 12, damage taken by ability](https://www.warcraftlogs.com/reports/26GPx4n7ChL9K8Tp?fight=12&type=damage-taken&by=ability) shows Stomp (33.33%) and Crumbled Azerite (20.21%) as the largest cumulative raid entries. Those percentages include ticks and don't measure the biggest instant hit. The [death recap](https://www.warcraftlogs.com/reports/26GPx4n7ChL9K8Tp?fight=12&type=deaths) puts Kalalol's death at 4:38 into the pull ([video around 11:26](https://www.youtube.com/watch?v=23IV7m1vsHk&t=686s)): Rebound killed him, Fractured Earth ticked 0.16s earlier, and two Spikes hits landed ~3.8s earlier. A Personal is best used proactively for this overlap, and situationally before a Stomp if already low, in the burn pool if taking heavy damage, or for orb burn plus add pulses. It does not replace movement, spacing, or cover.

### Critical overlap callout (0.10.9)

The tutorial identifies the sequence before marks are assigned (89.588s and 265.725s on the training clock). Marked players choose a clean rim spot with an exit between the blue lanes. Rebound starts just before the circle lands, so use a Personal just before the returning crystals, leave the puddle immediately along the free route, and stay on clear ground until the last raid pulse. Unmarked players hold a free gap and leave the marked players room. The warning remains through the post-return pulses, even after the blue crystal paths disappear. The wall Tremor is gold and the Rebound raid pulse is blue; their visible arcs are clipped one segment at a time.


### Variable practice assignments and victory audio

The order and casts stay fixed. In each of the first two ground phases, one of
three Sling waves is NPC-only for the player, and one independently chosen
Spikes wave is NPC-only. Exactly one of the two intermissions asks the player to
kite a Shardling; the other shows NPCs kiting while the player helps balance
the two large adds. These are training distributions, not Heroic target odds.
An ordinary new full pull draws a fresh seed. Typing a seed or choosing the
daily/random seed uses it for the next start; restarting the same run and
checkpoint retry preserve the original assignments. The standalone Sling drill
still always marks the player.

The full-rehearsal kill plays a one-shot SFX cue. It uses installed FF/DBM
fanfare or BigWigs victory media, or the built-in Blizzard raid kill sound.
No external audio is packaged. Blizzard API fallback reference: live
440c243e015489ff216f2f57a92530ee10643c2d, Blizzard_FrameXML.toc →
BossBannerToast.xml → BossBannerToast.lua (UI_RAID_BOSS_DEFEATED).

### Arena art

[Dratnos at 0:53](https://www.youtube.com/watch?v=mr7nIDQzak4&t=53s)
and [Kalamazi at 5:22](https://www.youtube.com/watch?v=23IV7m1vsHk&t=322s)
show a mostly dark stone surface, a diagonal irregular geological split,
bright local mineral banks and high dark cliff walls. The 1024 px authored
surface and three bands of wall geometry follow that layout and the traced
PTR map. Neither changes movement boundaries, projectile positions or
cover. Native client crystal models are optional; no client artwork is
shipped. The actual raid terrain mesh and lighting are not rendered by the addon.

### Training cue

An optional native elemental sound signals the start of the Shattering Descent warning. This trigger is set for training, not a confirmed raid voice line. Toggle Worldcore training sounds in Controls; music is separate. The [PTR client sound data](https://wago.tools/db2/CreatureSoundData/csv?build=12.2.0.71269) identifies the source.

### Learning stop

Full-fight practice pauses to explain avoidable mechanic mistakes. **Continue pull** keeps your current state; **Retry from here** rolls back to an earlier state of the same attempt, retaining its seed, assignments, health and pending casts at the rewind point. After a wipe the failed state cannot continue, but the rewind remains available. Ordinary raid pulses and standalone puzzle/Sling drills do not open this dialog. Rewinds are assisted practice.
