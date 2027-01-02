#!/usr/bin/env bash
# bash film.sh   films the spoken line: frames from Unreal, then Blender (already on this PC) joins them with the sound
cd "$(dirname "$0")" && rm -rf shots/film && mkdir -p shots/film pictures; U="/c/Program Files/Epic Games/UE_5.7/Engine/Binaries/Win64/UnrealEditor.exe"
timeout 500 "$U" "$(cygpath -m "$PWD")/NeonStreetUE.uproject" -game -windowed -ResX=1920 -ResY=1080 -nosplash -unattended -nosound -film -benchmark -fps=30 > /dev/null 2>&1; echo "exit $?"; grep -oE "NEON film.*" Saved/Logs/NeonStreetUE.log; ls shots/film | wc -l
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python film.py 2>&1 | grep -iE "error|NEON|Traceback" ; ls -la pictures/*.mp4
