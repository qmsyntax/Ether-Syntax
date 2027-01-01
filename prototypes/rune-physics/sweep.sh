#!/usr/bin/env bash
# Runs every check headless (Edge is the JavaScript engine: there is no Node on this machine).
d="$(cd "$(dirname "$0")" && pwd -W)"
"/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --allow-file-access-from-files --user-data-dir="$(cygpath -w "$TEMP")\\rune-sweep" --virtual-time-budget=600000 --dump-dom "file:///$d/sweep.html" 2>/dev/null | sed -e 's/<[^>]*>//g' -e 's/&gt;/>/g' -e 's/&lt;/</g' -e 's/&amp;/\&/g'
