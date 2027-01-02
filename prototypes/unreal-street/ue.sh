#!/usr/bin/env bash
# bash ue.sh py <script>   run an editor script with no window      bash ue.sh build   compile the C++
set -o pipefail; here="$(cd "$(dirname "$0")" && pwd)"; U="/c/Program Files/Epic Games/UE_5.7/Engine"; P="$(cygpath -m "$here")/NeonStreetUE.uproject"
case "$1" in
 py) "$U/Binaries/Win64/UnrealEditor-Cmd.exe" "$P" -ExecutePythonScript="$(cygpath -m "$here")/py/$2" -unattended -nosplash -nopause > /dev/null 2>&1; grep -E "NEON|LogPython: Error|Failed to compile Material|error X|\[SM6\]|err[0-9]+:" "$here/Saved/Logs/NeonStreetUE.log" | sed 's/^\[[^]]*\]\[[^]]*\]//' | cut -c1-300 | sort -u | head -60 ;;
 person) rm -rf "$here/Content/People"; bash "$0" py step3_person.py ;;
 speech) rm -rf "$here/Content/Voice"; bash "$0" py step6_speech.py; bash "$0" py check_speech.py ;;
 build) "$U/Build/BatchFiles/Build.bat" NeonStreetUEEditor Win64 Development -Project="$P" -WaitMutex -NoHotReload 2>&1 | grep -E "error|warning C|Succeeded|Failed|Total execution" | head -40 ;;
 play) "$U/Binaries/Win64/UnrealEditor.exe" "$P" -game -fullscreen -nosplash & ;;
 # bash ue.sh fight -view=first -bot   the fight with any switches, in a window, and what it reported
 fight) shift; timeout "${LIMIT:-110}" "$U/Binaries/Win64/UnrealEditor.exe" "$P" -game -windowed -ResX="${X:-1600}" -ResY="${Y:-900}" -nosplash -unattended -nosound -fight -abslog="$(cygpath -m "$here")/Saved/Logs/${LOG:=fight}.log" "$@" > /dev/null 2>&1; echo "$LOG exit $?"; grep -E "NEON|Error:|Fatal|Assertion|err[0-9]+:|Failed to compile" "$here/Saved/Logs/$LOG.log" | grep -v "NEON SND" | sed 's/^\[[^]]*\]\[[^]]*\]//' | cut -c1-260 | awk '!s[$0]++' | head -60 ;;
 shots|perf) shift_mode="$1"; rm -f "$here"/shots/*.png; timeout "${LIMIT:-110}" "$U/Binaries/Win64/UnrealEditor.exe" "$P" -game -windowed -ResX="${X:-1600}" -ResY="${Y:-900}" -nosplash -unattended -nosound "-$1" ${2:+-only=$2} > /dev/null 2>&1; echo "exit $?"; grep -E "NEON|Error:|Fatal|Assertion|err[0-9]+:|Failed to compile" "$here/Saved/Logs/NeonStreetUE.log" | sed 's/^\[[^]]*\]\[[^]]*\]//' | cut -c1-260 | sort -u | head -40 ;;
esac
