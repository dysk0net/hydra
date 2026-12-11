$ErrorActionPreference = "Stop"

$root = Join-Path $PSScriptRoot "..\upstream"
$cmakePath = Join-Path $root "CMakeLists.txt"
$editorPath = Join-Path $root "plugin\HydraEditor.cpp"
$panelHeaderPath = Join-Path $root "plugin\PanelView.h"
$panelSourcePath = Join-Path $root "plugin\PanelView.cpp"

foreach ($path in @($cmakePath, $editorPath, $panelHeaderPath, $panelSourcePath)) {
    if (!(Test-Path $path)) {
        throw "Required Sydrahynth source is missing: $path. Check out the repository with submodules enabled."
    }
}

# Keep the upstream CMake target name intact. Only change the visible product
# and company metadata; renaming the target had caused a malformed CMake file.
$cmake = Get-Content -Raw $cmakePath
$cmake = $cmake.Replace('PRODUCT_NAME "Sydrahynth"', 'PRODUCT_NAME "hydra"')
$cmake = $cmake.Replace('COMPANY_NAME "sydrahynth"', 'COMPANY_NAME "hydra"')
$cmake = $cmake.Replace('PLUGIN_MANUFACTURER_CODE Sydr', 'PLUGIN_MANUFACTURER_CODE Hydr')
$cmake = $cmake.Replace('PLUGIN_CODE Sdhy', 'PLUGIN_CODE Hydr')
$cmake = $cmake.Replace('FORMATS VST3 LV2 Standalone', 'FORMATS VST3 Standalone')
Set-Content -Path $cmakePath -Value $cmake -NoNewline -Encoding utf8

# Upstream uses GCC/Clang warning switches. Translate them for MSVC so
# cl.exe receives /W4 rather than interpreting -Wextra as /Wextra.
Get-ChildItem -Path $root -Recurse -File -Include CMakeLists.txt,*.cmake | ForEach-Object {
    $cmakeFile = Get-Content -Raw $_.FullName
    $fixed = $cmakeFile.Replace('-Wall -Wextra', '$<$<CXX_COMPILER_ID:MSVC>:/W4> $<$<NOT:$<CXX_COMPILER_ID:MSVC>>:-Wall> $<$<NOT:$<CXX_COMPILER_ID:MSVC>>:-Wextra>')
    if ($fixed -ne $cmakeFile) {
        Set-Content -Path $_.FullName -Value $fixed -NoNewline -Encoding utf8
    }
}

$editor = Get-Content -Raw $editorPath
$editor = $editor.Replace('"Sydrahynth"', '"hydra"')
Set-Content -Path $editorPath -Value $editor -NoNewline -Encoding utf8

# Right-click toggles a physical button's pressed state. This is implemented
# in the plugin panel adapter, not in the firmware emulator.
$header = Get-Content -Raw $panelHeaderPath
$headerNeedle = '    bool shiftLatched_ = false, shiftForGesture_ = false;'
if (!$header.Contains($headerNeedle)) { throw "Could not locate PanelView mouse-state declaration; upstream source may have changed." }
$header = $header.Replace($headerNeedle, $headerNeedle + "`r`n    std::array<bool, hydra::FrontPanel::kButtons> rightHeldButtons_{};  // right-click toggled holds")
Set-Content -Path $panelHeaderPath -Value $header -NoNewline -Encoding utf8

$panel = Get-Content -Raw $panelSourcePath
$mouseDownNeedle = @'
    active_ = targetAt(toCanvas(e.position));
    dragStartY_ = e.position.y;
    dragAccumulator_ = 0;
'@
$mouseDownReplacement = @'
    active_ = targetAt(toCanvas(e.position));
    dragStartY_ = e.position.y;
    dragAccumulator_ = 0;

    // Right-click on any button toggles a persistent hardware-style hold.
    if (active_.kind == Target::Kind::Button && e.mods.isRightButtonDown()) {
        const int id = kButtons[active_.index].id;
        bool& held = rightHeldButtons_[static_cast<std::size_t>(id)];
        held = !held;
        processor_.panelInput({Input::Kind::Button, id, held ? 1 : 0, 0, 0});
        active_ = {};
        repaint();
        return;
    }
'@
if (!$panel.Contains($mouseDownNeedle)) { throw "Could not locate PanelView::mouseDown insertion point." }
$panel = $panel.Replace($mouseDownNeedle, $mouseDownReplacement)

$buttonNeedle = @'
        const int id = kButtons[active_.index].id;
        if (id == kShiftButton) {
'@
$buttonReplacement = @'
        const int id = kButtons[active_.index].id;
        if (rightHeldButtons_[static_cast<std::size_t>(id)])
            break;
        if (id == kShiftButton) {
'@
if (!$panel.Contains($buttonNeedle)) { throw "Could not locate button press handler." }
$panel = $panel.Replace($buttonNeedle, $buttonReplacement)

$shiftDelayNeedle = '        if (shiftKeyHeld_) {'
$shiftDelayReplacement = '        if (shiftKeyHeld_ || rightHeldButtons_[static_cast<std::size_t>(kShiftButton)]) {'
if (!$panel.Contains($shiftDelayNeedle)) { throw "Could not locate SHIFT timing logic." }
$panel = $panel.Replace($shiftDelayNeedle, $shiftDelayReplacement)

$mouseUpNeedle = @'
        const int id = kButtons[active_.index].id;
        if (id == kShiftButton)
            break;  // latched or released by the click itself
'@
$mouseUpReplacement = @'
        const int id = kButtons[active_.index].id;
        if (rightHeldButtons_[static_cast<std::size_t>(id)])
            break;  // right-click owns this button's release
        if (id == kShiftButton)
            break;  // latched or released by the click itself
'@
if (!$panel.Contains($mouseUpNeedle)) { throw "Could not locate button release handler." }
$panel = $panel.Replace($mouseUpNeedle, $mouseUpReplacement)

$heldNeedle = @'
        const bool held = (active_.kind == Target::Kind::Button && &kButtons[active_.index] == &b) ||
                          (b.id == kShiftButton && (shiftLatched_ || shiftForGesture_ || shiftKeyHeld_));
        g.setColour(held ? juce::Colour(0xff4a4f58) : juce::Colour(0xff3a3e45));
        g.fillRoundedRectangle(r, 5);
'@
$heldReplacement = @'
        const bool rightHeld = rightHeldButtons_[static_cast<std::size_t>(b.id)];
        const bool held = rightHeld || (active_.kind == Target::Kind::Button && &kButtons[active_.index] == &b) ||
                          (b.id == kShiftButton && (shiftLatched_ || shiftForGesture_ || shiftKeyHeld_));
        g.setColour(held ? juce::Colour(0xff4a4f58) : juce::Colour(0xff3a3e45));
        g.fillRoundedRectangle(r, 5);
        if (rightHeld) {
            g.setColour(kOrange);
            g.drawRoundedRectangle(r.expanded(2.0f), 6.0f, 2.0f);
        }
'@
if (!$panel.Contains($heldNeedle)) { throw "Could not locate button held-state drawing code." }
$panel = $panel.Replace($heldNeedle, $heldReplacement)
Set-Content -Path $panelSourcePath -Value $panel -NoNewline -Encoding utf8


# MSVC exposes the timestamp-counter intrinsic through <intrin.h>, not the
# GCC/Clang umbrella header <x86intrin.h>.
$busPath = Join-Path $root "src\bus.cpp"
$bus = Get-Content -Raw $busPath
$busReplacement = "#if defined(_MSC_VER)`r`n#include <intrin.h>`r`n#else`r`n#include <x86intrin.h>`r`n#endif"
$bus = $bus.Replace('#include <x86intrin.h>', $busReplacement)
Set-Content -Path $busPath -Value $bus -NoNewline -Encoding utf8

# MSVC requires the standard header that defines std::array before Dynarmic's
# coprocessor interface instantiates variants containing std::array.
$cp15HeaderPath = Join-Path $root "src\cp15.h"
$cp15Header = Get-Content -Raw $cp15HeaderPath
if (!$cp15Header.Contains('#include <array>')) {
    $cp15Header = $cp15Header.Replace('#include <cstdint>', "#include <array>`r`n#include <cstdint>")
    Set-Content -Path $cp15HeaderPath -Value $cp15Header -NoNewline -Encoding utf8
}

# cpu.cpp also uses the x86 timestamp-counter intrinsic; use MSVC's header.
$cpuPath = Join-Path $root "src\cpu.cpp"
$cpu = Get-Content -Raw $cpuPath
$cpu = $cpu.Replace('#include <x86intrin.h>', $busReplacement)
Set-Content -Path $cpuPath -Value $cpu -NoNewline -Encoding utf8


Write-Host "Prepared hydra product metadata and persistent right-click button holds."
