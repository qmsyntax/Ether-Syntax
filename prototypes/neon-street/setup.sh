#!/usr/bin/env bash
# Borrow what the street needs from the game (characters, their clothes, the scripts that dress them), then import.
# Copies only: nothing in game/ is touched. Run once, and again to pick up changes.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"; game="$here/../../game"
mkdir -p "$here/assets" "$here/data"
cp -ru "$game/scripts" "$here/"; cp -ru "$game/data/." "$here/data/"
cp -ru "$game/assets/characters" "$game/assets/shaders" "$here/assets/"
bash "$here/../../tools/test/godot.sh" --headless --path "$(cygpath -w "$here")" --import
