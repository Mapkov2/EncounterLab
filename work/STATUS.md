# Validation

Run `Build.ps1` for Lua syntax, regression, simulation, renderer, co-op and packaging checks.
The nine 50-pull suites cover seven Heroic bosses, the extra Archaedas variant and the
Xal'atath Journal preview. Each suite includes intentional mechanic or damage failures.

The group transport test uses independent Lua environments for up to eight participants.
It covers party, instance, raid, silent and asymmetric group delivery, throttle, version
mismatch, delayed messages, combat and lockdown. The UI test exercises two and three
participants across all eight starts. The timing test compares 30 events or scheduled
times with the seven reference pulls. See [the pull notes](../docs/worldcore-heroic-rehearsal.md).

The transport follows [12.2.0 PTR2 build 71371](https://github.com/Gethe/wow-ui-source/tree/d5933a2b90802685e49fa74054132dffa60c145b/Interface/AddOns).
See Blizzard_APIDocumentationGenerated.toc and its ChatInfoDocumentation.lua,
ChatConstantsDocumentation.lua and UnitDocumentation.lua. CHAT_MSG_ADDON supplies
the sender in field four. The fifth field is the target. Blizzard_Game.toc loads
Mainline/EventImplementation.lua, where the per-realm restriction controls the
tournament broadcaster. EncounterLab checks current chat lockdown and handles
the result of each ordinary C_ChatInfo.SendAddonMessage call.

For live acceptance, use the same build on two clients outside combat. Verify both
views list the same slots, move on both, pause and resume from the guest, retry
a pull, and check that combat closes training. Repeat with three or more players.
Compare /el coopstatus before and after each join. No live pass is recorded.

The package checks the TOC, version, runtime allowlist, texture dimensions and separate
budgets of 992 KiB for normalized text and 19,616,374 bytes for 35 textures.
The runtime archive is self-contained. Five textures were restored from the 0.20.9 runtime
archive. The original source tools predate those changes, so rebuilding the ZIP uses
the included TGA files directly. Regenerating artwork can change those assets.

Offline checks do not prove live-client rendering, camera feel, taint behavior or
provider availability. A live Retail or PTR check is still outstanding.
