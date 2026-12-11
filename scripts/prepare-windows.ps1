$ErrorActionPreference = "Stop"

$root = Join-Path $PSScriptRoot "..\upstream"
$cmakePath = Join-Path $root "CMakeLists.txt"
$editorPath = Join-Path $root "plugin\HydraEditor.cpp"

if (!(Test-Path $cmakePath) -or !(Test-Path $editorPath)) {
    throw "The Sydrahynth submodule is missing. Check out the repository with submodules enabled."
}

$cmake = Get-Content -Raw $cmakePath
$replacements = @{
    'juce_add_plugin\(Sydrahynth' = 'juce_add_plugin(hydra'
    'target_sources\(Sydrahynth' = 'target_sources(hydra'
    'target_include_directories\(Sydrahynth' = 'target_include_directories(hydra'
    'target_compile_definitions\(Sydrahynth' = 'target_compile_definitions(hydra'
    'target_link_libraries\(Sydrahynth' = 'target_link_libraries(hydra'
    'target_compile_options\(Sydrahynth' = 'target_compile_options(hydra'
    'PRODUCT_NAME "Sydrahynth"' = 'PRODUCT_NAME "hydra"'
    'COMPANY_NAME "sydrahynth"' = 'COMPANY_NAME "hydra"'
    'PLUGIN_MANUFACTURER_CODE Sydr' = 'PLUGIN_MANUFACTURER_CODE Hydr'
    'PLUGIN_CODE Sdhy' = 'PLUGIN_CODE Hydr'
    'FORMATS VST3 LV2 Standalone' = 'FORMATS VST3 Standalone'
}
foreach ($pattern in $replacements.Keys) {
    $cmake = [regex]::Replace($cmake, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $replacements[$m.Value] })
}
Set-Content -Path $cmakePath -Value $cmake -NoNewline -Encoding utf8

$editor = Get-Content -Raw $editorPath
$editor = $editor.Replace('"Sydrahynth"', '"hydra"')
Set-Content -Path $editorPath -Value $editor -NoNewline -Encoding utf8

Write-Host "Prepared upstream sources for the hydra Windows VST3 target."
