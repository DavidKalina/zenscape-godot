#!/bin/zsh
# The Nahanni map, started 15 m over the east lake off the north end of the
# granite dome's sheer face, heading down the face on the dome's low line
# (scripts/pieces/dome.gd SKIM_LINE; the row in
# scripts/endless/world/profiles/nahanni.gd `pieces`). Double-click, or
# from a terminal
#   ./run-nahanni-dome.command
#   ./run-nahanni-dome.command --weight=heavy
# Extra arguments are the game's launch flags (a later --at= / --alt= /
# --heading= wins). Runs tools/play.py like run-endless-flight.command.
set -u
cd "${0:A:h}"
if [[ -n "${GODOT_BIN:-}" ]]; then export GODOT="$GODOT_BIN"; fi
python3 tools/play.py -- --world=nahanni --at=2500,-3420 --alt=15 --heading=195 "$@"
launch_status=$?
if (( launch_status != 0 )) && [[ -t 0 ]]; then read -r "launch_reply?Press Return to close this window."; fi
exit "$launch_status"
