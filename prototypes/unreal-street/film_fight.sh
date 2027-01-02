#!/usr/bin/env bash
# bash film_fight.sh [seed]   films one whole fight, played by the bot, swapping views as it goes
cd "$(dirname "$0")" && rm -rf shots/film && mkdir -p shots/film pictures
X=1920 Y=1080 LIMIT=560 LOG=film bash ue.sh fight -film -seed=${1:-1} -benchmark -fps=30 | grep -E "exit|FIGHT|film"; N=$(ls shots/film | wc -l)
python mix.py Saved/Logs/film.log "$N" shots/fight.wav && "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python film.py -- shots/fight.wav the-fight 2>&1 | grep -iE "error|NEON|Traceback"; ls -la pictures/the-fight.mp4
