#!/usr/bin/env bash
# bash run.sh                 play it
# bash run.sh --shots [--only=high,street,talk,fight]   pictures into shots/
# bash run.sh --perf | --bot  measure it | let it play itself
# The script is checked first, so a mistake ends here and not in an empty window.
here="$(cd "$(dirname "$0")" && pwd)"; w="$(cygpath -w "$here")"; g="$here/../../tools/test/godot.sh"; export GODOT_TIMEOUT="${GODOT_TIMEOUT:-90}"; [ $# -eq 0 ] && GODOT_TIMEOUT=14400
bad="$(bash "$g" --headless --path "$w" --quit-after 1 2>&1 | grep -A3 -E "SCRIPT ERROR|SHADER ERROR|Parse Error" | head -30)"; [ -n "$bad" ] && { echo "$bad"; exit 1; }
bash "$g" --path "$w" --resolution "${RES:-1600x900}" ${GODOT_ARGS:-} -- "$@" 2>&1 | grep -vE "^(Godot|Vulkan|OpenGL|D3D12)|^$"
