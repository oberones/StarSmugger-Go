#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
editor=".tools/Godot.app/Contents/MacOS/Godot"
mkdir -p Build
# Unity can recreate its cache directories on each run. Exclude them from Godot's import.
for directory in Library Temp Logs UserSettings obj; do
    mkdir -p "$directory"
    touch "$directory/.gdignore"
done
stage=$(mktemp -d "$PWD/Build/.export.XXXXXX")
cleanup() {
    if [ -d "$stage/previous.app" ] && [ ! -e Build/Game.app ]; then
        mv "$stage/previous.app" Build/Game.app || return 1
    fi
    rm -rf "$stage"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
"$editor" --headless --path "$PWD" --import --log-file "$stage/import.log"
"$editor" --headless --path "$PWD" --export-release macOS "$stage/Game.app" --log-file "$stage/export.log"
codesign --verify --deep --strict "$stage/Game.app"
"$stage/Game.app/Contents/MacOS/Star Smuggler" --headless --self-test "$stage/self-test.json" --log-file "$stage/playthrough.log"
# Replace the installed build only after the new one passes.
if [ -d Build/Game.app ]; then
    mv Build/Game.app "$stage/previous.app"
fi
mv "$stage/Game.app" Build/Game.app
cp "$stage/self-test.json" shots/self-test.json
