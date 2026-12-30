# EncounterLab

Practice raid mechanics inside World of Warcraft before your next pull.

EncounterLab is a standalone 3D training arena for **WoW Retail 12.1 and 12.2 PTR**. Open it with **`/el`**, choose an encounter, and start practicing. No raid group or other addon is required.

## Worldcore graphics in 0.28.0

The eight [Worldcore rooms](docs/worldcore-visuals.md) use new 1024 × 1024 floor materials, phase lighting, projected scenery and contact shadows. Training actors use varied outfits. Larger co-op groups have numbered silhouettes with team colors. Install the entire folder and restart the client after upgrading so the new texture files are available.

## Worldcore solo lab

The solo lab has 44 starts. Four assignments can be played from the pull or from a checkpoint. Catch one of eight orbs per wave in Keth'rezar's final phase. Balance four Staff tethers at Eccutus and continue into the final Forge. At Vixilath, carry Aegis ammunition to the cannon, load it yourself, then fire before Omega. At The Oracle, interrupt Devour Soul in two pairs. The standard pulls keep their usual assignments.

At an active Vixilath cache, use **1** for Titanshell, **2** for Realmbreaker or **3** for Aegis. Your own bindings take priority. At Gemellus, move before the empowered Gravity Pulse and keep your landing clear. Group nearby star adds for cleave.

Use **`/el lab` → Solo lab** beside a Worldcore boss. Pick melee or ranged, 65% or full speed, then a pull or mechanic. **Pause on mistakes** explains each error. **Continuous** keeps the clock running until the encounter ends. The usual boss buttons still open the original ranged practices.

Hold your attack key (default **F**). In melee, a short arc marks the edge of your target's reach. Teal means in range. Amber means out of range. Step away when your assignment requires it. **Mark** saves one moment in the current pull. **Review** pauses to show encounter counters, melee contact time and the longest gap. Return to your mark, go back about ten seconds or pick one of the last four recorded mistakes to try again with the same assignments. Rewinding discards later progress. Marks and results stay in memory for that attempt.

The **PTR pull** button shows Heroic report IDs, outcomes and timing landmarks for the seven tested bosses. Xal'atath uses Journal rules and estimated timing.

This is solo positioning practice. Hitboxes and strike strengths are training values. The contact percentage includes required movement and excludes intervals with no target. Co-op keeps its shared ranged rules.

## Worldcore Heroic briefings

Use **Worldcore → Journal guide** for Xal'atath, or `/el xalatath` for direct access. The [Journal rehearsal](docs/xalatath.md) offers the full pull, three phase starts and four focused entries for Torment, Sun and Star pairing, Deliverance and the Maw.

Open `/el` and select **Worldcore → Briefing → Practice this boss**. The seven Heroic briefings include ranged DPS assignments and timestamps for Maximum's review. German clients show **Kurz erklärt**. The [German practice guide](docs/worldcore-heroic-rehearsal.md) links to the video and the reference pull for each encounter.

The optional **12-player pull / 6-person ring** in Echo of Archaedas is a solo exercise with 11 simulated allies. The layout is provisional. The five-player puzzle remains available. The reference group wiped with 34% remaining, so later gameplay is a practice continuation. Xal'atath remains a Journal preview.

## Worldcore co-op beta

Two to 30 players can rehearse a full Worldcore pull together outside combat. Use the same EncounterLab build on every client. Form a raid for groups larger than five. Other raid members can stay out of the rehearsal.

1. Form a WoW party or raid. Everyone opens `/el coop`.
2. The group leader chooses **Host** and the others choose **Join**. Check the names and P1–P30 slots before choosing a boss. Your own slot is gold. The leader can start once all participants have confirmed the same list.
3. Opening the co-op menu pauses the group. The leader can see which slot is holding the pull. Resume, retry or change boss together. Leave and form a new lobby to change participants.
4. The leader uses **Pause raid** and **Resume raid** or the trainer's pause key (default **P**). A guest cannot undo the leader's pause. A player with an open menu or text input can still hold up a restart.

#### Pinging during practice

Aim at the floor and tap your WoW ping binding. Hold it and drag up for Attack, right for Warning, down for On my way or left for Assist. Release to mark the original point. Dedicated WoW ping bindings also work. Alternatively, click **Ping** and then click the floor. Escape cancels the selection.

Anyone can ping during play or a leader pause. Markers show the sender's P-number. Each player has one current marker, which fades after five seconds. Up to six are shown on screen, with the leader's marker first. EncounterLab reads the bindings without rebinding them and exchanges training coordinates through the practice session.

Extra players appear as lightweight numbered figures so the scene keeps its existing 3D model count. Two tank slots remain reserved for the simulation. A participant leaving or timing out ends the shared session. A player entering combat immediately stops training on that client.

The leader shares the pull, clock, boss health and result. The HUD shows the lowest reported raid health. Movement is interpolated between updates. Player boss hits share the damage budget of one ranged player. Player actions can also affect the group. Help break Azhemoth’s constructs, avoid a partner’s Keth’rezar puddles, steer Eccutus’s Staff together and share Vixilath’s soak. Gemellus shares add damage and Rip drops. The Oracle assigns linked kicks in pairs. Help lower Archaedas’s Masses and damage Xal’atath’s memories from inside. Updates carry recent actions. NPCs, personal checks and some hazards still run locally, so screens can differ. The separate Archaedas network puzzle is unchanged. Xal'atath remains a Journal preview.

If a join stalls, compare `/el coopstatus` on both clients. It reports the build, route, state, reason and packet counters. With two players, a silent group channel can fall back to direct addon messages inside the group. Combat or chat lockdown stops practice.

## Encounters

- **Worldcore (Heroic):** Azhemoth, Keth'rezar, Forgewatcher Eccutus, Vixilath, Gemellus Prime, The Oracle and Echo of Archaedas full-pull rehearsals. Use the solo lab for melee or ranged DPS. Use the Worldcore category, or type `/el kethrezar` for Domain teams, orb interception and pool placement, the Echo beam puzzle, and the 30% finale. The Echoes and final phase can also be started independently. Use `/el eccutus` to rehearse matrix placement, all three weapons and Forge Order. Use `/el vixilath` for ammo, cannon controls, crystal cleanup and Omega Beam. Gemellus Prime (`/el gemellus`) includes alternate constellation orders and star-phase checkpoints. The Oracle (`/el oracle`) includes both visions and a separate Desolation drill. Xal’atath (`/el xalatath`) is a provisional Heroic rehearsal from the Dungeon Journal, marked Journal Preview (not PTR-verified) in the boss picker.

- **Rashok:** dodge lava waves and frontal attacks across three practice loops.
- **Sszorak:** practice Tempest tornado dodging, with different starting points and adjustable speed.
- **Entombed Sentinels (Mythic):** rehearse the Helical Toxins intermission with a simulated 20-player raid. Your number is randomly assigned each attempt. Only 1+3, 3+1 and 2+2 contacts clear; other active contacts wipe the raid. As a 1, use the dedicated **PING YOURSELF** button and jump after the reveal. The 2s meet in the center; simulated 3s take routes around it to find the 1s.

- **The Twin Fangs (Heroic):** practice the Vile Flood sweep together with Sanguine Storm impacts and lingering blood pools. Includes boss models, native Flood effects, repeatable seeds, local scores and mistake replay. Beam geometry and randomized patterns are training approximations.

## Features

- Native 3D models and effects, fullscreen or windowed arena.
- Familiar movement and mouse camera controls, using your WoW movement bindings and camera settings where supported. See **Controls** in the arena for the active bindings.
- Random attempts, repeatable seeds, daily seeds, practice speed and learning options.
- Local high scores, checkpoints and mistake replay where supported by the drill.
- English interface with a localization table ready for translations.

Past Raid drills focus on selected mechanics; Worldcore offers full-pull rehearsals. Timings, room art and simulated raid behavior are approximations. All training happens in a private addon scene; this does not automate your live character or send real chat messages/pings. The arena closes when combat starts.

## Install

Download the **EncounterLab runtime ZIP**, extract the `EncounterLab` folder into `World of Warcraft/_retail_/Interface/AddOns/`, then restart WoW or reload the interface. Choose EncounterLab in the addon list and type `/el`.

Use the runtime ZIP for installation. The source ZIP and GitHub source download also include development tools.

## Build from source

Requirements: Lua 5.1 (`lua` and `luac` on PATH), Python 3.10+, and PowerShell. From the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File work/Build.ps1
```

The build runs the Lua syntax checks and offline regression suites, then writes the runtime ZIP, source ZIP and checksums to `outputs/`. Tests do not require WoW. They do not replace in-game visual or movement testing.

`work/EncounterLab/` contains the runtime source and original generated textures. `work/tests/` contains regression tests, including an anonymous mouse-displacement fixture. Texture generators require Pillow; generated runtime textures are already included. `work/Install.ps1` is an optional Windows upgrade helper requiring an explicit addon path and baseline manifest.


## Feedback and translations

Report issues at https://github.com/Mapkov2/EncounterLab/issues. Include the addon version, encounter, seed and steps to reproduce. Review logs before sharing them; full SavedVariables files are not needed for most reports.

Translation instructions are in `work/EncounterLab/Locales/README.md`.

## License and credits

Copyright 2026 Mapko. **All Rights Reserved**; see [LICENSE](LICENSE).

In-game assets remain part of the installed WoW client and belong to Blizzard Entertainment.

### Azhemoth Heroic PTR reconstruction

Practice Crystalline Sling or replay the filmed Heroic progression through three ground stages, two air phases and the finale. See [Azhemoth rehearsal notes](docs/azhemoth.md) for mechanics, sources, and calibration limits.
