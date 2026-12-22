# Star Smuggler build notes

The launcher and build script expect Godot 4.7.2 at `.tools/Godot.app`. This checkout lacks that bundle. Supply it and the matching macOS export templates before using the script, or import `project.godot` into your own editor and press F5.

## Build and validate

Craft Anything opens the Unity project in this folder and runs its Star Smuggler build command. That command uses the editor at `.tools/Godot.app` to export and test the game. You can also run `sh build_support/build_mac.sh` from this folder.

The macOS export preset builds a universal app with Godot 4.7.2 and its matching export templates. The native capture helper for macOS is included as a universal library. Its Objective-C source is in build_support and uses the 4.5.1 gdextension_interface.h header.

```sh
godot --headless --editor --import
godot --headless --export-release macOS Build/Game.app
"Build/Game.app/Contents/MacOS/Star Smuggler" --screenshot "$PWD/shots/now.png"
"Build/Game.app/Contents/MacOS/Star Smuggler" --self-test "$PWD/shots/self-test.json"
```

The screenshot uses the real rendered viewport after 120 frames. The flight check clicks the same controls as a player and uses an isolated temporary save next to its report. Both checks exit on completion. MECHANICS.md documents the rules, evidence and intentional fixes. CREDITS.md lists original files.


## Publishing a release

The [GitHub Actions workflow](.github/workflows/release.yml) runs the headless economy and save tests on pull requests. Only a pushed version tag starts packaging. A branch push alone does nothing.

Before the first release, push the workflow to `main` and confirm that **Test and release Star Smuggler** appears in GitHub Actions. Start from a clean, up-to-date `main`. With Commitizen 4 installed, run the following for a patch release.

```sh
cz bump --increment PATCH
git show --stat HEAD
git push origin HEAD:main && git push origin "refs/tags/v$(cz version --project)"
```

On the first bump, confirm that there is no earlier tag if prompted. Commitizen updates `.cz.toml`, `project.godot`, both macOS version fields in `export_presets.cfg`, and the changelog. It commits and tags the result. Use `MINOR` or `MAJOR` for larger changes. A tag such as `v1.1.0-rc.1` creates a prerelease. Native version fields use the numeric part.

The workflow checks the tag against the committed versions and runs the tests. Three native runners use checksum-verified Godot 4.7.2 downloads and matching templates. The package script stages only runtime files and runs the headless flight check from each package.

| Target | Verification |
| --- | --- |
| Universal macOS DMG | Mount read-only, verify the ad hoc signature, check both architectures in the executable and native library, and run the game. |
| Windows x64 Setup | Build with Inno Setup 6, install to a temporary folder, run the game and uninstall. |
| Linux x64 AppImage | Extract the AppImage and run its AppRun entry point. |

The publish job needs all three packages to pass. It attaches them to a public GitHub Release with generated notes. Only that job has write access. The Mac build uses ad hoc signing without notarization and the Windows installer is unsigned.

## Previous verification results

The universal Mac application passed signature verification and its headless playthrough. The playthrough compares eight observed starting resources, market counts and travel fares with the mechanics sheet. The same exported game pack passed the seven-step playthrough on a virtual display using Godot 4.7.2. All six screens were captured and inspected. The 209 economy and save checks also passed, including a save fixture written in the original MonoGame format. All 65 files listed under the artwork and media inventories match the supplied originals byte for byte.

The screenshots in **shots** are from the virtual display. The builder session could not open a native macOS window. Native window focus, audio playback on speakers, and visual comparison against a running MonoGame original still need a desktop playtest. The Godot validation results are in **shots/self-test.json** and **shots/rendered-self-test.json**.
