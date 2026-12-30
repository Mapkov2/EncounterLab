## 0.28.0-worldcore-lab

- All eight Worldcore training rooms have new 1024 × 1024 surfaces. Each room has its own skyline, model lighting and highlights tied to the encounter clock.
- Follow the moving light along current staff tethers, forge lanes, cannon beams, star connections and the eclipse front. The underlying timing, target selection and damage boundaries are unchanged.
- Bosses, trainees and the local player cast soft contact shadows. Stationary bosses can use cast poses. Azhemoth no longer runs in place when standing away from the origin. Longer camera distances damp small jumps.
- Training slots use a varied set of client-side outfits. Up to 30 co-op participants remain visible through the existing combination of actors and numbered markers. Compact markers now use four armored silhouettes.
- The floor renderer reuses near-plane clipping buffers and avoids reapplying unchanged tile colors and UVs. Fixed viewpoints reuse projected scenery.
- Install the entire folder, then restart the client so it can discover the new textures. Everyone in a co-op session should use the same build.

## 0.27.2-worldcore-lab

- Reloading a full set of leaderboards preserves recently played categories, even when the latest result fell below the top ten. Interrupted runs keep their original seed and settings. Sentinels shows elapsed time on interruption.
- Pausing a solo Worldcore fight releases mouse look and clears pending movement. Finishing a fight also releases the mouse if a button-up event was missed. Missing optional camera settings use defaults. A pending combat restore respects later user changes.
- Opening another settings page or cancelling a key assignment preserves the previous profile. Punctuation keys survive reloads.
- Repeat stays on the selected boss after co-op. Practice checkpoints and replay controls stay with their own encounter. Retrying an Azhemoth mistake starts a fresh recording at the restored point.
- The Archaedas puzzle keeps its mode and connection while the encounter selector is open. A guest removed after a temporary interruption can regain a seat in the lobby. Use the same build throughout the group.

## 0.27.1-worldcore-lab

- Rejoining a lobby now recovers from delayed invitations and roster changes. Guests keep local menu and focus pauses when the leader restarts or changes fights.
- Azhemoth’s gold buff no longer separates the group into different phases. Keth’rezar applies each player's share before checking 30%. Vixilath uses one moving Collision carrier. Archaedas transmits construct hits as shot counts. Xal’atath's shield absorbs shared hits before boss health drops.
- Chat, Alt and keyboard focus pause solo fights and mistake playback. Switching encounters by slash command closes the old replay before the new fight replaces it.
- Everyone in a co-op session needs this version because the data sent for Archaedas and Vixilath has changed.

## 0.27.0-worldcore-lab

- Start four additional assignments from the pull or at the existing checkpoints. Practice eight orbs at Keth'rezar, four tethers at Eccutus, loading and firing Aegis at Vixilath, and paired interrupts at The Oracle. The solo lab now offers 44 starts.
- Azhemoth's constructs move into position and leave cover where they break. Successive orbs reaching Keth'rezar within five seconds hit harder. Eccutus sends in a substitute after two missed opening ticks.
- At Vixilath the coach allows time for the cache run after your soak. The second carrier can adjust an unclaimed round. Gemellus moves between empowered Rip impacts, changing melee reach.
- Oracle helpers delay conflicting interrupts within the cast window. An unhealed spirit can stop raid damage. Free helpers can cover a marked runner at Archaedas or intercept a missed fragment at Xal'atath.
- Co-op shares selected hits, ground effects, soaks and assignments through the existing movement updates. Use the same version on every client. Personal feedback and NPC simulation remain local.

## 0.26.1-worldcore-lab

- Choose ammunition at an active Vixilath cache with 1 (Titanshell), 2 (Realmbreaker) or 3 (Aegis). Existing bindings take priority. Loading and firing still require separate actions.
- At Gemellus Prime, get up to three seconds of advance warning before empowered Gravity Pulse. The coach points out the gap between two push sources and calls for the final burn once the major adds are down. Attacks now cleave nearby constellation adds within reach.
- Azhemoth’s landing bonus now explicitly describes the damage the boss deals. Updated the encounter notes using Whispyr’s original commentary and added regression tests for the cache and Gemellus coaching.

## 0.26.0-worldcore-lab

- Choose among 40 starts in the solo lab. New drills cover eight Keth'rezar orbs, four Eccutus Staff tethers, loading and firing one Aegis cannon, and paired Oracle interrupts.
- Split Azhemoth's large adds and finish a crystal before relying on its cover. Moving projectiles collide along their paths. Keth'rezar's growing pools and unresolved orb effects now put pressure on the whole group.
- Follow moving Eccutus carriers, the locked Arrow path and rotating Forge teams. Vixilath's crews plan both cannons together after a missed round and avoid the frontal inside Aegis.
- Cleave Gemellus copies together at the boss. NPCs move away from a player's Sear. At The Oracle, healers prioritize approaching spirits, the raid follows the moving soak, and the boss leaves the resulting mist after the sweep.
- Start the Archaedas solo pull with twelve players in two groups of six. Purging ramps from the first second after solving. Tanks move the Warder according to its energy. Helpers avoid star links and Eradicate while pulling down the next Mass.
- In the Xal'atath Journal preview, assigned helpers run around the horizon and physically intercept Shreds. Misses increase the shield and expand the danger zone.

## 0.25.1-worldcore-lab

- Match the Nightmare instruction and overhead marker to actual melee reach and facing. A correctly faced target can still be too far away.
- Distinguish Cosmic Rip from Psychic Sear and an empty ammunition cache from a fresh pickup. Only Aegis uses ground targeting.
- Tell players to soak only their assigned Oracle rift and prioritize crossing threads. Clarify movement and attack instructions for melee.
- Check the installer's texture and text limits separately, so a valid full-size Worldcore package can be staged and verified.

## 0.25.0-worldcore-lab

- Open `/el lab` to choose melee or ranged positioning at 36 Worldcore starting points. Choose full speed or 65% speed and switch between learning stops and a continuous attempt.
- Move into reach before striking a boss or add. A short arc follows the current target. Melee assigns targets separately for each encounter.
- Mark a point in the pull. Review encounter counters and melee contact, retry recent mistakes or repeat the same pull. Move to the next boss after a kill.
- Pair Maximum's Heroic review with Whispyr's melee perspective in the solo briefings. Keep Xal'atath marked as a Journal preview.
- End solo practice when joining co-op. Respect manual pause for Archaedas attacks and personal defensives. Keep the existing ranged and group entry points.
- Check the seven **PTR pull** cards for Heroic timings and results. Compare casts against the reference pulls, including alternate Mainframe timings.
- Track moving Azhemoth crystals and landing stacks. Show Keth'rezar's growing pools and apply a stun on the unsafe half during Assault.
- Correct Eccutus' Forge bonus and Matrix Detonation. Carry the selected ammunition to the right Vixilath cannon and handle Spit and Leap separately.
- Remove the false star assignment on Gemellus' final cast. Fix the Oracle's wall position, spirit stun and Mind Crush soak.
- Repeat Archaedas' beam damage while standing in it. Increase Neutralization with each pulse. Show Xal'atath's tank swaps and complete the last Break Free pulse before the hammer.

## 0.24.0-raid-coaching

- Add a leader-only Pause raid / Resume raid control and show the leader's pause on every client. Keep the training camera and pings available during the pause.
- Use the player's existing WoW ping binding, the four dedicated ping shortcuts or the Ping button. Tap to mark a spot or hold and drag to choose the call.
- Share the marked floor position and sender slot. Repeat recent pings in ordinary group updates to recover lost messages. Clear marks on restart, disconnect and combat.
- Test pause, resume, projection from different cameras and shared pings for all eight encounters, including 30-session delivery and packet loss.

## 0.23.0-raid-practice

- Rehearse all eight Worldcore pulls with two to 30 participants outside combat. Everyone needs the same build.
- Confirm a compact participant list in the lobby. Send the revision during play and stagger movement updates in larger groups.
- Show P1–P30 in three columns, highlight your own slot and identify a paused participant on the leader's HUD.
- Project additional players as reusable numbered figures. Adjust remote animation updates to group size and frame time while keeping local controls responsive.
- Add 30-session tests for delayed and lost messages, changing raid membership, visibility, pause and repeat pulls. Live raid performance remains unverified.

## 0.22.0-group-practice

- Fix a Duo connection failure on 12.2 when the realm flag is set while chat is unlocked. Handle active chat lockdown, sending errors and message throttling. Verify the sender and current group on receipt.
- Open `/el coop` for two to eight participants. The leader waits for confirmation and starts a full pull. Use `/el coopstatus` to compare builds, routing and packet counters. All participants need the updated addon.
- Share the clock, participant movement, pause, boss damage and result. Scale player hits to the rehearsal pace. Synchronize Oracle visions and the Twilight Execution transition. Personal mechanics and adds remain local.
- Test eight-client transport with loss and reordering, two- and three-player UI sessions and 30 timing checks across seven Heroic pulls. Live multiplayer validation remains open.

## 0.21.1-journal-practice

- Add a separate Xal'atath Journal guide in English and German and four new practice entries for ranged players.
- Show Nightmare facing, target health, Torment energy, Twilight burn progress and fragment stacks. Count accepted co-op damage toward the hammer.
- Spread the full training raid eight yards for Galaxy's Cloak and match all six pairs by actual orb contact. Add a meeting point, warning circles and a countdown.
- Carry Pulverized into Descent and model its stacking damage. Apply Maw and Shred damage on their own timers. Keep arena and timeline estimates labeled as Journal practice.

## 0.21.0-heroic-rehearsal

- Add seven English and German Heroic briefings with direct access to practice and timestamps from Maximum's review.
- Match Azhemoth's gold buff and raid movement to shrinking pools. Close the gap between Keth'rezar's final cleaves and preview the pool footprint.
- Follow Eccutus' Matrix targets until placement and preserve the charge after a dispel. Time Winged Horror casts and resolve Vixilath's Aegis per occupant, including the boss.
- Spawn Gemellus adds per isolated star. Require stacked copies for cleave. Keep the Oracle's healing absorb active during the channel and show the player's interrupt window.
- Offer a separate 12-player Archaedas solo rehearsal with six linked actors. The exact link pattern and the fight after the reference wipe remain provisional.
- Add the six-person variant and Worldcore co-op protocol to the offline build checks. Include the [practice guide and pull references](docs/worldcore-heroic-rehearsal.md).

## 0.20.9 and 0.20.10

- Restore the archived Worldcore visuals and video review builds. Source packages retain the actual runtime textures from the archives.

## 0.20.8-maximum-review

- Review all eight Worldcore training entries against Maximum's Heroic review and available PTR Journal evidence. Keep Xal'atath marked as a preview.
- Fix Keth'rezar Wrath timing, Eccutus arrow geometry, shared Staff placement and Matrix Obliteration ticks.
- Add Vixilath add-control drills and correct cannon buffs; improve Azhemoth post-landing tank positioning.
- Fix shared Mercurial health, Devour Soul/Burst and Archaedas Warder, 15-core transition and star-link contact.
- Include the timestamped review in the source package.

## 0.20.6-worldcore-range-review

- Forgewatcher Eccutus: aim for an eight-stack Energy Beam handoff, following the ranged PTR group's seven-to-eight stack strategy. This is a training target, not a limit.
- Record Salty Clams' ranged-reference cross-check and remaining evidence gaps.

## 0.20.5-worldcore-heroic-audit

- Azhemoth: Unbound Echoes applies the first stack when an add crystallizes at 1%, then ramps.
- Keth'rezar: individual Abyssal Domain pulses, independent of Oblivion's Grasp. Exact 30% finale unchanged.
- Forgewatcher Eccutus: Cynosure Staff hits apply the ten-second lingering damage.
- Vixilath: Dark Force travels through the arena and hits the first player in its path.
- Gemellus Prime: Psychic Sear follows marked players for six pulses.
- The Oracle: missed Mind Crush applies Shattered Mind; Void Mist remains a separate silence.
- Echo of Archaedas: redirected Extermination Beam targets the current tether; tank Verdict tracks the tank and Null Fracture stacks; Meltdown counts only active channels.
- Xal'atath Journal Preview: Heavenfall remains a proximity hazard for a six-second channel after impact.

## 0.20.4-kethrezar-finale

- End of Oblivion takes over on the 30% damage tick. Show the boss moving into the center and reappearing on the far side instead of gliding directly across.
- Tie inner Madness orbs to each Abyssal Crush. Show the dangerous half, tank target and spreading impact for Crush and Assault; model a missed center and consecutive Assault vulnerability.
- The transition animation and spatial VFX are trainer approximations, not measured PTR timings.

## 0.20.3-kethrezar-soaks

- Keth'rezar shows which team takes each Abyssal Domain, your A/B assignment, and actual soaks.
- Added a direct A/B practice start and the two inner orb portals, including NPC intercepts and inside-rim placement coaching.
- Based on Dratnos's Heroic PTR explanation. Co-op connection handling is unchanged; live visuals are not verified.

## 0.19.6-archaedas-purging

- Give players a visible eight-second window to enter the Eclipse after gaining Unauthorized Access. Give three seconds to exit on Access expiry and show only one Purging review per continuous stay in the light. Crossing pulses and subsequent damage still apply.

## 0.19.5-eccutus-walls

- Model Eccutus' Containment Field as staggered blue panels with traversable gaps. Keep Lens Flare as a separate sweep.
- Show Energy Beam stacks and current soakers over each player or NPC, with your backup's stacks on the tutorial card.

## 0.19.4-kethrezar-transition

- Push Keth'rezar into the finale immediately at 30% health, cancel old phase mechanics and prevent an artificial Void Bound from the initial floor shrink.

## 0.19.3-spikes

- Give Azhemoth's Spikes a more forgiving edge-drop check and 1.8 seconds to exit your fresh puddle. The training marker distinguishes too far inside, valid, and overlapping placements.

## 0.19.2-startup-fix

- Fix opening EncounterLab with Keth'rezar or another Worldcore fight already selected in saved settings.

## 0.19.1-kethrezar-domain

- Show Keth'rezar's Domain assignment and actual side separately from orb warnings. Explain the fixed teams, alternating roles, and Void-Tempered in both training languages.

## 0.19.0-worldcore-visuals

- Refine the seven filmed Worldcore encounters against muted PTR footage, prioritizing visible shape, floor landmarks, projectile colors and collision-readable outlines.
- Refine the Xal'atath Journal preview separately with client-owned PTR effects and a Devour floor tint that matches the exact Crescent footprint.
- Keep existing drill timings and movement/health rules; custom scenery and projected cues are not a live client capture.

## 0.18.2-xalatath

- Complete the last Harbinger cast before showing Horizon's Gates. Show the raid splitting into the Eyes, flag their opening, and announce the handoff from Recollections to Twilight Execution.
- Coach simultaneous assignments and impending Devour while retaining distinct ranged priorities and phase practice starts.

## 0.18.1-xalatath

- Mark Xal'atath as a Journal Preview in the bilingual Worldcore picker; explain what is not PTR-verified.
- Make the Journal's Spacetime Dilation and Might of the Worldsoul stacks playable and visible.
- Use client-owned datamined art for the Empress preview and the eclipsing Worldsoul; keep a fallback model.

## 0.18.0-xalatath

- Add a clearly labeled Heroic Xal’atath practice based on the Dungeon Journal: Harbinger, Horizon’s Gates, Twilight Execution and Empress.
- Ground-aim Deliverance; steer matching suns and stars; retry missed mechanics without replaying the pull.

## 0.17.0-oracle

- Rehearse Heroic The Oracle through both timed visions and the Desolation finale, with independent vision and final-phase drills.
- Soak shrinking rifts, stagger targeted kicks, drop healing hammers away from enemies and stack for Mind Crush before leaving the mist.

## 0.16.0-gemellus

- Rehearse Heroic Gemellus Prime from pull to kill, including physical star layouts in all six orders, persistent Null Zones, split-on-kick Mercurial adds and stacking shatters.
- Add a new 3D platform, dedicated constellations, ranged coaching and a 50-scenario offline acceptance gate.

## 0.15.0-vixilath

- Add Heroic Vixilath, including the full bridge pull, cargo and cannon choices, Omega Beam, split soaks, persistent formations and Winged Horror interrupts.
- Add cargo, Omega and cleanup checkpoints, native 3D bridge, ground-aimed Aegis and a separate 50-pull test gate.

## 0.14.0-eccutus

- Add Heroic Forgewatcher Eccutus: Blade and Arrow rows, Staff clusters, matrix defenses, tank cones, Containment and Lens sweeps, Forge beam swaps and the final craft.
- Include a native 3D forge room, repeatable assignment seeds, three checkpoints and learning stops for the full pull.
- Add a reusable single-player Worldcore shell and a separate 50-pull Eccutus acceptance gate.

## 0.13.0-kethrezar

- Add Heroic Keth'rezar, a full ranged-DPS pull with alternating tank Domains, persistent pools, simultaneous Echo beams and a shrinking 30% finale.
- Add native 3D boss and arena, two phase checkpoints, repeatable seeds, live coaching and learning stops with retry or continue.
- Run the 50-case Keth'rezar acceptance gate as part of the build.

## 0.12.9-worldcore-learning-stop

- Both full Worldcore rehearsals pause with an explanation on avoidable personal mechanic mistakes and on failed pulls. Continue from the current state or rewind a few seconds and play the rest of the same pull. Normal raid damage and shared puzzle sessions do not trigger the learning stop.

## 0.12.8-worldcore-training-sounds

- Both Worldcore bosses use optional native creature sounds as training cues: Shattering Descent for Azhemoth, start of Totality for Echo of Archaedas.
- Replication Circuit extends visibly and remains dangerous through the Eclipse curtain.
- Independent toggle in Controls. No audio files or invented boss quotes; Battle 01 and the fanfare are unchanged.

## 0.12.7-archaedas-battle-music

- Archaedas practice pulls optionally loop the original Blizzard Battle 01 via native client audio. The music stops on pause, exit, or a finished pull. No audio file is bundled.

## 0.12.6-archaedas-finish

- Tuned the post-log practice burn to allow mechanic downtime without making the kill automatic.
- The Eclipse now darkens the actual floor texture, split precisely at the moving edge.
- The Warder shows Resonance direction, health, plating and the breakable shield separately.
- Shoot prioritizes vulnerable Containment Apparatus, with visible HP and a shatter on death.

## 0.12.5-archaedas-dark-side

- Deepen the navy shadow behind Archaedas’s Eclipse wall while leaving safe-side lighting and mechanic overlays intact.

## 0.12.4-archaedas-eclipse

- Stagger Access-team crossings, show Purging rays, draw the Forging Strike fractal as collidable branching strips, clarify Apparatus tether ownership and show Warder Resonance above its head.

## 0.12.3-archaedas-recovery

- Full Archaedas practice continues after personal mistakes, including a lethal hit or missed Lockdown deadline, with immediate feedback and no reset. Group-wide damage and phase wipe conditions still end a pull.

## 0.12.2-archaedas-lockdown

- Resolve Lockdown in every mode when the geometry is clear, without a hidden spacing or hold requirement. In the full pull, fade the cleared links and hand the marked raiders straight into their Eclipse shift while boss casts continue.

## 0.12.1-archaedas-stagger

- Separate Meltdown's dodge/kill/collect loop from Totality's staggered Corrupted Mass landings. Track the real healing-absorb state, apply triple damage while active, and coach one circle at a time.
- Rebuild the Mainframe as a raised bronze receptacle with a readable 0–15 progress bar and a flash when a component lands.

## 0.12.0-archaedas-practice
- Add a dedicated, configurable Kick key (default T), a clickable Kick button, and a live Apparatus cast bar with range and interruptibility. Report why a kick missed or why the shield stayed up.
- Open a practice menu after selecting Archaedas: full pull, Apparatus, Intermission, Totality, Mass soak, or the standalone Lockdown puzzles. Keep the 15-core auto-deposit flow.
- Group the encounter chooser into Worldcore and Past Raids. Keep the idle/visibility and smooth charge improvements from 0.11.9.

## 0.11.9-archaedas-actor-motion
- Give the boss short pauses while following the Eclipse edge. Derive raid and enemy animation from real motion, ignore micro-corrections and smooth facing without replaying the run sequence or toggling model visibility each frame.
- Preserve the native model slot for each add and guardian until it leaves the scene; pause playback with the rehearsal.
- Render Whirlwind and Eradicate with a filtered soft-edged ground strip and a short moving wake, instead of stacked screen-space lines. The collision strip and activation timing are unchanged.

## 0.11.8-archaedas-telegraphs
- Give personal Lockdown/Cosmos, landings, lights and tank strikes distinct world markers, and show brief impact effects at their real simulated coordinates.
- Draw clear lane boundaries before damage and live energy inside active lanes; improve Lockdown link contrast, Mass landing numbers, and separate star and Mass silhouettes.
- Use colder core effects and a 15-step progress display in the permanent Mainframe hub. Finish the room with recessed textured bays, darker petrol apron and warmer bronze relief. Keep the shared Azhemoth guide and the fight rules intact.

## 0.11.7-worldcore-shared-card
- Use Azhemoth's existing Worldcore fight card for the Archaedas full pull, with the same centered HP bar, card layout, Personal and Explain controls. Text and cooldowns still reflect Archaedas's own mechanics.
- Remove the separate lower Now/Next overlay, phase strip and side gauge from the full pull. The arena still fills the viewport behind the compact card.

## 0.11.6-archaedas-arena-flow
- Render the arena edge to edge, with compact boss/player health and transparent, live Now/Next instructions instead of a separate top band.
- Rebuild the Seat of the Architect with a warm olive disc, amber bevels, teal perimeter, segmented wall bays and a permanent layered mainframe dais. Keep the Eclipse edge aligned with its damage boundary.
- The active tank leads the boss along the lit Eclipse edge through the pull and Totality. The off-tank handles Warders separately, and tank strikes track the correct targets.

## 0.11.5-archaedas-continuous
- Keep the raid, the camera, boss casts, damage input and the Eclipse active during Lockdown. The network forms on the existing actors and grants Access on solve without a dialog.
- Give personal assignments a live action card, immediate solve/interrupt/core feedback and an on-demand Explain button.
- Move optional last-Lockdown practice to the post-pull recap; keep both isolated drills unchanged.

## 0.11.4-archaedas-consequence
- Open Archaedas on Full Pull by default; keep the two working 3D Lockdown drills as separate choices.
- Retune the full Heroic progression to the 34%-at-8:02 WCL pull: Warder, Guardian, Mainframe, Verdict and interleaved Mass/Cosmos timings.
- Add a playable training finish beyond the source wipe, readable beams and role cues, Core Discharge knockback, personal defensive, and a failure explanation.

## 0.11.3-archaedas-native-controls
- Replace the Archaedas click board with the actual Azhemoth character controller and mouse capture: movement keys, turning, strafing, jumping, left-drag orbit, right-drag facing and scroll zoom.
- Keep the full fight, in-fight Lockdown, solo drill and group drill in the same 3D world instead of switching to a tactical board. Lockdown beams, nodes and marks follow the characters.
- Keep near-camera floor visible when orbiting/zooming, and verify real input-frame events and a complete pull using the direct controller.

## 0.11.2-archaedas-showcase
- Range-DPS Lockdown cohort, personal Apparatus and Darkened Cosmos jobs vary by seed. NPC tanks remain NPCs. Retry reproduces the same assignments and patterns.
- Add a projected 3D Seat of the Architect with native PTR model IDs, an authored floor and a layer for attack warnings. Keep a tactical map toggle and readable overhead Lockdown puzzle.
- Coach documented critical overlaps and say when a mechanic is on you or someone else. Verify complete wins across multiple seeds rather than stopping at the best recorded wipe.

## 0.11.1-archaedas-flow
- Calibrate the Heroic full pull against two independent deep PTR attempts, preserving Lockdown, Mainframe handoff and repeated final-phase Verdict waves.
- Add direct Mainframe and Totality practice starts, phase indicators, health bars and clearer cast / component status. The simulated pull remains winnable; the PTR sources are wipes.

## 0.11.0-archaedas-heroic
- Add Heroic Echo of Archaedas: solo and co-op Lockdown Network drills, plus a complete solo phased rehearsal.
- Repeat the network immediately after success or failure. Group leader hosts; join explicitly, with a synchronized shared topology, movement, restart and result.
- Add a top-down Seat of the Architect with clear tether crossings, spread rings, Eclipse front, waves and Mass indicators.

## 0.10.11-azhemoth-cavern
- Author a higher-resolution slate floor with a geological seam and discrete amber deposits instead of a uniform glowing rim.
- Replace the ring of repeating wall rocks with layered cave walls opening into recessed passages and asymmetric clusters of Worldcore crystal models.
- Keep the playable contour and telegraph coordinates unchanged.

## 0.10.10-azhemoth-assignments
- Full pulls vary the player/NPC Sling, Spikes and intermission Fixate assignments without changing the scripted mechanic times. Restarting the same run reproduces the assignments.
- Intermission callouts distinguish kiting yourself, making room for the NPCs, and either role during Deluge.
- A full kill plays one victory fanfare using installed BigWigs/DBM media, with a Blizzard fallback and no bundled audio.

## 0.10.9-azhemoth-critical
- Explicit Critical Overlap tutorial begins at the preceding Spikes cast and stays up through the last Rebound pulse. Instructions distinguish marked and unmarked players, countdowns, and the immediate exit after placing a puddle.
- High-contrast wall shock arcs and separate blue Rebound pulses are clipped per segment rather than disappearing at the camera plane.
- Plain-text bindings and explanation copy avoid empty key brackets and arrow glyphs.

## 0.10.8-azhemoth-rehearsal
- Traced continuous stone-and-amber cave floor, clustered crystal banks, and gold Radiant Deluge spheres with a shimmering cyan halo.
- Hold or tap the shot key for continuous HP loss, including small hits against the airborne shield once adds are clear. The fight reaches its scripted final mechanic before a damage-driven kill.
- Expanding Tremor rings at each wall impact, real raid damage pulses and defensive coaching based on the logged Spikes, puddle and Rebound overlap.

## 0.10.7-azhemoth-descent
- Centered guide and fixed boss HP bar; the air shield is visible without camera tracking.
- Unbound Azerite pairs crystalize at 1%, with a floor collapse, cover geometry and heroic pressure if finished too far apart.
- Orb ground footprints match swept collision, with impact bursts. A clear violet shelter callout confirms protection from Descent; its failure explains why it killed you.
- Gold pools explain and grant doubled damage/healing with periodic fire damage after the landing.

## 0.10.6-azhemoth-crystals
- Landed Sling crystals stay distinctly visible between salvos, with persistent shapes and occupied markers inside the cave wall; they clear only after Rebound or a new attempt.
- An occupied impact now takes priority over a crossing-line warning if the aim would hit both. The visible point, hit test and rebound origin match.

## 0.10.5-azhemoth-range
- Full Azhemoth is a Ranged DPS lesson. Both tanks are simulated; the coach names the mechanic, assignment, answer and next timed event.
- Red overlap warning and actual puddle growth on stacked Spikes. Separate occupied wall rings, predicted impact and red collision cross during Sling.
- Heroic cast starts for Spikes and opening Deluge volleys, team-only demonstrations, player fixate in the second air phase, and context-specific failure feedback and retries.
- Deluge hits leave a burn; visible purple shelter matches the protected footprint. Existing Sling drill and replay remain available.
- Ranged practice shot on the ability key affects boss and add HP, can create cover early, and doubles while in a gold pool.

## 0.10.4-azhemoth-guide

- Add an automatic localized Azhemoth guide, current mechanic help button, distinct tether/shot/Rebound telegraphs, and simulated raid movement across the full pull.

## 0.10.3-azhemoth-retail

- Separate Worldcore PTR assets from the 12.1.x Retail-safe renderer; restore native stone ground and prevent requests for unavailable PTR models or effects.

## 0.10.2-azhemoth-heroic

- Rebuild Azhemoth around the filmed Heroic pull and verified Heroic cast timings, with native boss/add displays, the map-derived cavern, visible raid actors, two flights, and the six-crystal finale.
- Add tank mitigation, non-lethal crystal knockback in the full pull, and projected fallbacks for missing PTR assets.

## 0.10.1-azhemoth-ptr

- Add an isolated Crystalline Sling drill and a two-cycle Heroic PTR-inspired Azhemoth rehearsal with replay and checkpoint retry.

# Changelog

## 0.10.0

- Added The Twin Fangs Heroic intermission to the encounter selector: Vile Flood warnings and rotating beam, Sanguine Storm impacts, and lingering Congealed Gore.
- Added native Vexhul and Ithraz models, the client Vile Flood effect, and visible ground warnings that remain usable while models load.
- Added repeatable/random attempts, separate scores, mistake replay and an assisted retry of the intermission.
- Preserved the shared movement and camera input. No other addon is required.
- Documented spell timings and the beam, arena and impact-pattern parameters still awaiting live calibration.
- Offline mechanics, renderer and menu regression checks cover the new encounter; live-client visual acceptance remains pending.

## 0.9.2

- Fixed startup errors when MidnightSimpleUnitFrames is not installed: all menu fonts now use the WoW client standard font for the active language.
- Added standalone UI regression coverage that rejects external font paths.

## 0.9.1

- Simplified project documentation and removed obsolete comparison diagnostics.
- Training mechanics and camera controls are unchanged.

## 0.9.0 - First public release

- Three solo 3D drills: Rashok, Sszorak Tempest and Entombed Sentinels Mythic intermission.
- Fullscreen and windowed modes, WoW-style movement and mouse camera controls.
- Randomized attempts, repeatable and daily seeds, practice options and local high scores.
- Sentinels: random 1/2/3 assignment, strict contact matching, required self-ping plus jump for player 1s, and center-avoiding NPC 3 routes.
- English interface and translation support.
- Complete runtime source, offline regression suites and build tools.
- Compact runtime package with client-native 3D assets and original generated textures.
