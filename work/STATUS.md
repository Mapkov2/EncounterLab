# Validation

Run `Build.ps1` for Lua syntax, regression, simulation, renderer, co-op and packaging checks.
The nine 50-pull suites cover seven Heroic bosses, the extra Archaedas variant and the
Xal'atath Journal preview. Each suite includes intentional mechanic or damage failures.

The package checks the TOC, version, runtime allowlist, texture dimensions and separate
budgets of 992 KiB for normalized text and 19,616,374 bytes for 35 textures.
The runtime archive is self-contained. Five textures were restored from the 0.20.9 runtime
archive. The original source tools predate those changes, so rebuilding the ZIP uses
the included TGA files directly. Regenerating artwork can change those assets.

Offline checks do not prove live-client rendering, camera feel, taint behavior or
provider availability. A live Retail or PTR check is still outstanding.
