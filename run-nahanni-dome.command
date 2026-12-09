#!/bin/zsh
# The Nahanni map, started in the air over the east lake, 800 m out from the
# granite dome's sheer face on the lake's west shore and pointed at it (the
# dome: scripts/endless/world/profiles/nahanni.gd `pieces`). Double-click, or
# from a terminal
#   ./run-nahanni-dome.command
#   ./run-nahanni-dome.command --weight=heavy
# Extra arguments are the game's launch flags (a later --at= / --alt= /
# --heading= wins). Runs tools/play.py like run-endless-flight.command.
set -u
cd "${0:A:h}"
if [[ -n "${GODOT_BIN:-}" ]]; then export GODOT="$GODOT_BIN"; fi
python3 tools/play.py -- --world=nahanni --at=3050,-3450 --alt=60 --heading=244 "$@"
launch_status=$?
if (( launch_status != 0 )) && [[ -t 0 ]]; then read -r "launch_reply?Press Return to close this window."; fi
exit "$launch_status"
