# Validation

The 0.28.0 suite exercises 47 build cases. Coverage includes 148 UI checks,
44 isolated art checks and nine 50-pull series. The rendering fixtures cover
eight scenes, 12 display requests, effect timing, a rejected model request,
co-op markers with 30 simulated sessions, near-plane clipping, an eclipse seam,
a hidden boss and Azhemoth moving and stopping away from the room origin.
New visual tests use mock client objects. Inspect the eight rooms in game after
a full client restart, with special attention to material streaming, boss scale,
low camera angles, pausing and the readability of player numbers in a crowd.

The 0.27.2 offline tests cover leaderboard eviction across reloads, custom key
assignment and cancellation, optional camera settings, drag release, interrupted
run metadata, replay reset and checkpoint ownership. Archaedas party exercises
include a guest that can receive offers while its outgoing messages are lost.
The combat-end test simulates temporarily rejected mouse setting writes and a
subsequent manual change. Live client behavior remains unverified.

The 0.27.1 regression suite adds delayed lobby joins, interrupted acknowledgements,
multi-hit construct updates and controls kept open across a group restart.
The UI tests also cover the shared gold phase, Collision movement, Keth'rezar's
30% transition, shield absorption, focus loss and slash commands during replay.
The plated Warder stress case uses an explicit target through the simulator API.
Automatic ranged targeting normally skips that Warder when the boss is in reach.

The solo lab adds one moving melee example per encounter, target and reach checks
and a UI matrix covering 44 starting points in English and German for both roles.
The contacts are simulation samples. A successful scripted pull may include mistakes
and recovery. It demonstrates that the encounter can be finished under the tested
conditions. It does not certify every assignment, seed or player strategy.

On the PTR, check the reach arc against a moving boss and an add, the swing at the
edge of range, mark and rewind during movement, the 65% camera feel and a fresh
co-op session after a solo pull. Confirm that combat closes the trainer.

Run `Build.ps1` for Lua syntax, regression, simulation, renderer, co-op and packaging checks.
The nine 50-pull suites cover seven Heroic bosses, the extra Archaedas variant and the
Xal'atath Journal preview. Each suite includes intentional mechanic or damage failures.

The group transport test uses independent Lua environments for up to 30 participants.
It covers party, instance, raid, silent and asymmetric group delivery, throttle, version
mismatch, staggered joins, 30 participants in a 40-member raid, roster changes,
delayed messages, recovery of lost actions and pools, combat and lockdown. The maximum lobby vector is 182 bytes.
Pull updates refer to a roster revision confirmed by every guest. The UI tests cover
two and three full UI instances and a 30-player session with UI instances for
the leader and P30 alongside 28 simulated peers. They check
the roster, marker reuse, group pause, all eight starts, paired kicks and shared wing damage. The timing test runs 58 checks across
seven bosses. It compares casts, scheduled events, durations and phase-relative timings, including
three different Mainframe completions. See [the pull notes](../docs/worldcore-heroic-rehearsal.md).

The transport follows [12.2.0 PTR2 build 71371](https://github.com/Gethe/wow-ui-source/tree/d5933a2b90802685e49fa74054132dffa60c145b/Interface/AddOns).
See Blizzard_APIDocumentationGenerated.toc and its ChatInfoDocumentation.lua,
ChatConstantsDocumentation.lua and UnitDocumentation.lua. CHAT_MSG_ADDON supplies
the sender in field four. The fifth field is the target. Blizzard_Game.toc loads
Mainline/EventImplementation.lua, where the per-realm restriction controls the
tournament broadcaster. EncounterLab checks current chat lockdown and handles
the result of each ordinary C_ChatInfo.SendAddonMessage call.

For the same PTR2 revision, Blizzard_PingUI.toc loads Bindings.xml. EncounterLab
reads TOGGLEPINGLISTENER, PINGATTACK, PINGWARNING, PINGONMYWAY and PINGASSIST.
Blizzard_Game.toc loads Mainline/EventImplementation.lua and Blizzard_SharedXML.toc
loads BindingUtil.lua. The client also has its own global mouse-button listener.
Test keyboard and mouse shortcuts, drag selection, the fallback button, focus changes
and reassignments on live clients. Check for native UI interaction when using mouse bindings.
The trainer uses its own ground projection and sends no native world-ping commands.

For live acceptance, use the same build on two clients outside combat. Verify both
views list the same slots, move on both, pause and resume from the guest, retry
a pull, and check that combat closes training. Repeat with a full 30-player rehearsal.
Check frame times and marker readability while moving and turning the camera.
Compare /el coopstatus before and after each join. No live pass is recorded.

The package checks the TOC, version, runtime allowlist, texture dimensions and separate
budgets of 388 KiB for shared text (including 57 KiB for co-op), 682 KiB for the eight Worldcore bosses, 24 KiB for the two solo lab modules
16 KiB for the shared visual module and 40,915,628 bytes for 38 textures.
The runtime archive is self-contained. Five textures were restored from the 0.20.9 runtime
archive. The original source tools predate those changes, so rebuilding the ZIP uses
the included TGA files directly. Regenerating artwork can change those assets.

Offline checks do not prove live-client rendering, camera feel, taint behavior or
provider availability. A live Retail or PTR check is still outstanding.
