#!/bin/zsh
# The Nahanni map, started in the air south of the granite towers in the
# meadow east of the river, 40 m up and lined up on their main lane (the
# towers: scripts/endless/world/profiles/nahanni.gd `pieces`). Double-click,
# or from a terminal
#   ./run-nahanni-towers.command
#   ./run-nahanni-towers.command --weight=heavy
# Extra arguments are the game's launch flags (a later --at= / --alt= /
# --heading= wins). Runs tools/play.py like run-endless-flight.command.
set -u
cd "${0:A:h}"
if [[ -n "${GODOT_BIN:-}" ]]; then export GODOT="$GODOT_BIN"; fi
python3 tools/play.py -- --world=nahanni --at=919,1670 --alt=40 --heading=350 "$@"
launch_status=$?
if (( launch_status != 0 )) && [[ -t 0 ]]; then read -r "launch_reply?Press Return to close this window."; fi
exit "$launch_status"
