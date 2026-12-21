#!/bin/zsh
set -eu
cd "${0:A:h}"
exec ".tools/Godot.app/Contents/MacOS/Godot" --editor --path "$PWD"
