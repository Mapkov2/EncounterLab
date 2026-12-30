param([string]$OutputDirectory = (Join-Path $PSScriptRoot '..\outputs'))
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    foreach ($source in Get-ChildItem -LiteralPath 'EncounterLab' -Filter '*.lua' -Recurse) {
        & luac -p $source.FullName
        if ($LASTEXITCODE -ne 0) { throw "Lua syntax: $($source.Name)" }
    }
    & lua 'tests\simulation_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Simulation tests failed' }
    Push-Location 'tests'
    try {
        & lua 'persistence_test.lua'
        if ($LASTEXITCODE -ne 0) { throw 'Persistence tests failed' }
    } finally { Pop-Location }
    & lua 'tests\sentinels_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Sentinels tests failed' }
    & lua 'tests\sentinels_renderer_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Sentinels renderer tests failed' }
    & lua 'tests\sszorak_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Sszorak rehearsal tests failed' }
    & lua 'tests\tempest_renderer_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Tempest renderer tests failed' }
    & lua 'tests\twin_fangs_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Twin Fangs tests failed' }
    & lua 'tests\azhemoth_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Azhemoth rehearsal tests failed' }
    & lua 'tests\archaedas_puzzle_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Archaedas puzzle tests failed' }
    & lua 'tests\archaedas_sync_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Archaedas group sync tests failed' }
    & lua 'tests\archaedas_fight_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Archaedas full-fight tests failed' }
    & lua 'tests\kethrezar_fight_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Kethrezar 50-pull gate failed' }
    & lua 'tests\eccutus_fight_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Eccutus 50-pull gate failed' }
    & lua 'tests\vixilath_fight_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Vixilath 50-pull gate failed' }
    & lua 'tests\azhemoth_50_pull_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Azhemoth 50-pull gate failed' }
    & lua 'tests\archaedas_50_pull_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Archaedas 50-pull gate failed' }
    & lua 'tests\archaedas_50_pull_test.lua' 'EncounterLab/' 'ring'
    if ($LASTEXITCODE -ne 0) { throw 'Archaedas 12-player rehearsal failed' }
    & lua 'tests\xalatath_fight_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Xal''atath 50-pull gate failed' }
    & lua 'tests\oracle_fight_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Oracle 50-pull gate failed' }
    & lua 'tests\gemellus_fight_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Gemellus 50-pull gate failed' }
    foreach ($test in 'front_melee_test','back_melee_test','worldcore_lab_test',
                        'first_coach_test','vix_gem_coach_test','oracle_arch_coach_test',
                        'crystal_fidelity_test','forge_fidelity_test','visions_fidelity_test','eclipse_fidelity_test',
                          'review_flow_test','raid_decisions_test','worldcore_transitions_test') {
        & lua "tests\$test.lua" 'EncounterLab'
        if ($LASTEXITCODE -ne 0) { throw "Worldcore lab test failed: $test" }
    }
    & lua 'tests\worldcore_art_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Worldcore visual state test failed' }
    & lua 'tests\integration_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Integration tests failed' }
    & lua 'tests\worldcore_coop_test.lua' 'EncounterLab'
    if ($LASTEXITCODE -ne 0) { throw 'Worldcore co-op tests failed' }
    & lua 'tests\worldcore_group_test.lua' 'EncounterLab'
    if ($LASTEXITCODE -ne 0) { throw 'Worldcore group transport tests failed' }
    & lua 'tests\worldcore_timing_test.lua' 'EncounterLab'
    if ($LASTEXITCODE -ne 0) { throw 'Heroic timing tests failed' }
    & lua 'tests\input_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Input tests failed' }
    & lua 'tests\mouse_capture_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Mouse capture tests failed' }
    & lua 'tests\view_motion_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'View motion tests failed' }
    & lua 'tests\view_motion_cadence_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'View motion cadence tests failed' }
    & lua 'tests\mouse_trace_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Mouse trace tests failed' }
    & lua 'tests\scene_assets_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Native scene tests failed' }
    & lua 'tests\sentinels_arena_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Sentinels arena projection tests failed' }
    & lua 'tests\localization_test.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Localization tests failed' }
    & lua 'renderer-tests.lua'
    if ($LASTEXITCODE -ne 0) { throw 'Renderer tests failed' }
    & python 'package.py' $OutputDirectory
    if ($LASTEXITCODE -ne 0) { throw 'Package validation failed' }
} finally { Pop-Location }
