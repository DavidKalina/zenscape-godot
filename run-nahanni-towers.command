#!/bin/zsh
# The Nahanni map, started low (15 m) in the river valley south of the
# granite towers, west of the road, heading up the approach with the towers
# ahead: hold it low, bear right
# into the main lane at its bend near (525, 1470), run it north and leave
# onto the meadow near (650, 10) (the towers:
# scripts/endless/world/profiles/nahanni.gd `pieces`). Double-click,
# or from a terminal
#   ./run-nahanni-towers.command
#   ./run-nahanni-towers.command --weight=heavy
# Extra arguments are the game's launch flags (a later --at= / --alt= /
# --heading= wins). Runs tools/play.py like run-endless-flight.command.
set -u
cd "${0:A:h}"
if [[ -n "${GODOT_BIN:-}" ]]; then export GODOT="$GODOT_BIN"; fi
python3 tools/play.py -- --world=nahanni --at=480,1620 --alt=15 --heading=12 "$@"
launch_status=$?
if (( launch_status != 0 )) && [[ -t 0 ]]; then read -r "launch_reply?Press Return to close this window."; fi
exit "$launch_status"
