# hydra

**hydra** is a Windows x64 VST3 instrument project based on [Sydrahynth](https://github.com/Tuth/sydrahynth), an emulator that runs the user-supplied ASM Hydrasynth Desktop firmware.

The goal is a faithful, interactive recreation of the **Hydrasynth Desktop** as a DAW instrument—not a newly written approximation of its synthesis engine.

## Project goals

- Run the original Hydrasynth Desktop firmware in the Sydrahynth emulation core.
- Deliver a native Windows x64 VST3.
- Recreate the Hydrasynth Desktop front panel, preserving the physical control layout: displays, encoders, knobs, buttons, module selectors and performance pads.
- Retain MIDI input, patch-bank loading, and DAW project state.
- Give the plugin a modern, hardware-inspired finish while respecting the original panel's geometry and control positions.

## Firmware

Firmware is **not included**. The user must obtain a compatible Hydrasynth Desktop firmware pack directly from ASM and select the supplied `.dat` file in the plugin. Do not commit firmware, factory ROM images, or other proprietary ASM assets to this repository.

Hydrasynth is a trademark of Ashun Sound Machines. hydra is an independent, unofficial project and is not affiliated with or endorsed by ASM.

## Upstream foundation

- Windows-oriented starting point: [Tuth/sydrahynth](https://github.com/Tuth/sydrahynth)
- Original project: [systemfreund/sydrahynth](https://github.com/systemfreund/sydrahynth)

The upstream project is licensed under AGPL-3.0. This project must preserve the applicable license notices and comply with the license terms for distributed builds and source changes. Third-party dependencies retain their own licenses.

## Build target

The initial supported deliverable is **Windows 10/11 x64 VST3**, built with Visual Studio 2022, CMake, Ninja and JUCE. Other formats and operating systems are out of scope for the initial milestone.

## Milestones

1. Establish the Windows build and produce a loadable VST3.
2. Verify firmware selection, boot, MIDI playback and audio output.
3. Verify panel interaction, displays, LEDs, encoders and patch browser.
4. Rebrand the plugin as hydra and refine the panel presentation without moving the hardware controls.
5. Test DAW state save/restore, patch persistence, and sustained playback.

A successful CI build is not considered complete validation until the VST3 has also been loaded and exercised in a Windows VST3 host with user-supplied firmware.
