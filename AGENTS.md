# Repository Guidelines

## Project Structure

Open `project.godot` in Godot 4.7.2. The main scene is `Bridge.tscn`. Keep trading, travel, and save logic in `scripts/voyage.gd`. Use `scripts/bridge.gd` for input and screen transitions, `scripts/console_view.gd` for drawing, and `scripts/audio.gd` for sound.

The game reads `data/catalog.json` and `mechanics.json` at runtime. Keep rule changes consistent with `MECHANICS.md`. Runtime media lives in `content/`. Check `export_presets.cfg` when adding JSON files so exported builds include them. The Unity entry point in `Assets/Editor/CraftBuild.cs` delegates the Mac build to Godot.

## Development and Builds

Run commands from the repository root with Godot 4.7.2 available as `godot`.

- `godot --headless --editor --import` imports resources before the first run.
- `godot --path .` launches the game. Alternatively, press F5 in the editor.
- `sh build_support/build_mac.sh` exports a universal Mac app, verifies its signature, and runs a headless playthrough before replacing `Build/Game.app`.

The build script and `Open in Godot.command` require `.tools/Godot.app`, which is absent from this checkout. Install matching export templates for builds.

## Coding Style

Indent GDScript with tabs. Use snake_case for files, functions, and variables, UPPER_SNAKE_CASE for constants, and PascalCase for preloaded classes such as `Voyage`. Follow nearby type annotations and use `:=` when the initializer makes the type clear.

## Testing

Run `godot --headless --script res://tests/economy_check.gd` for economy and save compatibility checks. Follow the existing `*_check.gd` pattern with a fixed RNG seed and descriptive `check()` labels. Add regression cases for changed rules.

For interaction changes, extend `scripts/flight_check.gd` and inspect `shots/self-test.json` after building. Verify keyboard focus and audio manually.

## Commits and Releases

Use Conventional Commits such as `fix: preserve cargo on save migration`. Describe gameplay changes and list checks in pull requests. Exclude generated caches and builds from commits.

Pull requests run unit tests only. Use Commitizen for version changes and follow [the release instructions](BUILDING.md#publishing-a-release) to publish installers from a version tag.
