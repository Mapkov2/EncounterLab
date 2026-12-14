# EncounterLab

### Worldcore Heroic briefings

Use **Worldcore → Journal guide** for Xal'atath or type `/el xalatath` for the practice menu. Start with Psychic Torment, Galaxy's Cloak, Devour or Maw of Infinity to learn one mechanic at a time. These drills continue into the rest of the fight. Positioning and timing are estimates based on the 12.2 PTR Dungeon Journal.

Open `/el` and select **Worldcore → Briefing → Practice this boss**. Seven English and German briefings give ranged assignments and timestamps for Maximum's review. On German clients choose **Kurz erklärt → Diesen Boss üben**. Selecting a boss name still opens its training directly.

Echo of Archaedas offers a separate 12-player solo rehearsal with six linked players. That formation is a training hypothesis. The reference pull ended at 34% boss health. The rest of the fight is a practice continuation.

### Worldcore co-op beta

Two to eight players can rehearse any full Worldcore pull together outside combat. Everyone needs the same build. Earlier Duo builds use an incompatible protocol.

1. Form a WoW party or raid. Everyone opens `/el coop`.
2. The group leader chooses **Host** and the others choose **Join**. Check the names and P1–P8 slots before choosing a boss.
3. Opening the co-op menu pauses the group. Resume, retry or change boss together. Reopen the lobby to change participants.

The leader shares the pull, clock, boss health and result. The HUD shows the lowest reported raid health. Movement is interpolated between updates. Player boss hits share the damage budget of one ranged player. Target assignments, adds and ground effects run locally. The separate Archaedas network puzzle is unchanged. Xal'atath remains a Journal preview.

If a join stalls, compare `/el coopstatus` on both clients. It reports the build, route, state, reason and packet counters. With two players, a silent group channel can fall back to direct addon messages inside the group. Combat or chat lockdown stops practice.

Practice raid mechanics inside World of Warcraft before your next pull.

EncounterLab is a standalone 3D training arena for **WoW Retail 12.1 and 12.2 PTR**. Open it with **`/el`**, choose an encounter, and start practicing. No raid group or other addon is required.

## Encounters

- **Worldcore (Heroic):** Azhemoth, Keth'rezar, Forgewatcher Eccutus, Vixilath, Gemellus Prime, The Oracle and Echo of Archaedas full-pull rehearsals from ranged DPS perspective. Use the Worldcore category, or type `/el kethrezar` for Domain teams, orb interception and pool placement, the Echo beam puzzle, and the 30% finale. The Echoes and final phase can also be started independently. Use `/el eccutus` to rehearse matrix placement, all three weapons and Forge Order. Use `/el vixilath` for ammo, cannon controls, crystal cleanup and Omega Beam. Gemellus Prime (`/el gemellus`) includes alternate constellation orders and star-phase checkpoints. The Oracle (`/el oracle`) includes both visions and a separate Desolation drill. Xal’atath (`/el xalatath`) is a provisional Heroic rehearsal from the Dungeon Journal, marked Journal Preview (not PTR-verified) in the boss picker.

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

Use `/el` → **Worldcore** → **Azhemoth - Worldcore** → **Full pull**. Play as ranged DPS with two NPC tanks and automatic callouts. Tap your practice ability key (F by default) to damage the boss or an add between mechanics. Old crystal positions and overlapping puddles have distinct warnings. Use **Explain mechanic** for detail and **Retry mechanic** after a wipe. **Sling** isolates aiming and sidestepping. The PTR timings and raid simulation are approximate.
