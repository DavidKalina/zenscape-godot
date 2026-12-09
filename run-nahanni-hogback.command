#!/bin/zsh
# The Nahanni map, started in the air over the central meadow, west of the
# hogback on the meadow's eastern rim and lined up on its ground gap (the
# hogback: scripts/endless/world/profiles/nahanni.gd `pieces`). The gap's floor
# is the rim, about 300 m over the meadow: climb gently on the way in.
# Double-click, or from a terminal
#   ./run-nahanni-hogback.command
#   ./run-nahanni-hogback.command --weight=heavy
# Extra arguments are the game's launch flags (a later --at= / --alt= /
# --heading= wins). Runs tools/play.py like run-endless-flight.command.
set -u
cd "${0:A:h}"
if [[ -n "${GODOT_BIN:-}" ]]; then export GODOT="$GODOT_BIN"; fi
python3 tools/play.py -- --world=nahanni --at=610,1252 --alt=360 --heading=114 "$@"
launch_status=$?
if (( launch_status != 0 )) && [[ -t 0 ]]; then read -r "launch_reply?Press Return to close this window."; fi
exit "$launch_status"
