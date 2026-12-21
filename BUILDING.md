# Star Smuggler build notes

This build contains the original game's own files, for the private use of the person who owns the game, on their own computer. It must not be shared or published.

The launcher and build script expect Godot 4.5.1 at `.tools/Godot.app`. This checkout lacks that bundle. Supply it and the matching macOS export templates before using the script, or import `project.godot` into your own editor and press F5.

## Build and validate

Craft Anything opens the Unity project in this folder and runs its Star Smuggler build command. That command uses the editor at `.tools/Godot.app` to export and test the game. You can also run `sh build_support/build_mac.sh` from this folder.

The macOS export preset builds a universal app with Godot 4.5.1 and its matching export templates. The native capture helper for macOS is included as a universal library. Its Objective-C source is in build_support and uses the 4.5.1 gdextension_interface.h header.

```sh
godot --headless --editor --import
godot --headless --export-release macOS Build/Game.app
"Build/Game.app/Contents/MacOS/Star Smuggler" --screenshot "$PWD/shots/now.png"
"Build/Game.app/Contents/MacOS/Star Smuggler" --self-test "$PWD/shots/self-test.json"
```

The screenshot uses the real rendered viewport after 120 frames. The flight check clicks the same controls as a player and uses an isolated temporary save next to its report. Both checks exit on completion. MECHANICS.md documents the rules, evidence and intentional fixes. CREDITS.md lists original files.


## Previous verification results

The universal Mac application passed signature verification and its headless playthrough. The playthrough compares eight observed starting resources, market counts and travel fares with the mechanics sheet. The same exported game pack passed the seven-step playthrough on a virtual display using Godot 4.5.1. All six screens were captured and inspected. The 209 economy and save checks also passed, including a save fixture written in the original MonoGame format. All 65 files listed under the artwork and media inventories match the supplied originals byte for byte.

The screenshots in **shots** are from the virtual display. The builder session could not open a native macOS window. Native window focus, audio playback on speakers, and visual comparison against a running MonoGame original still need a desktop playtest. The Godot validation results are in **shots/self-test.json** and **shots/rendered-self-test.json**.
