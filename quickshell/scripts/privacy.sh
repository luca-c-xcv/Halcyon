#!/usr/bin/env bash
# Prints one line per active capture: "mic<TAB>app" for microphone streams, "cam<TAB>process" for webcams.
scripts=$(dirname "$0")
bash "$scripts/privacy-microphone.sh"
python3 "$scripts/privacy-cameras.py"
