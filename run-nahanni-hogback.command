#!/bin/zsh
# The Nahanni map, started low over the central meadow south-west of the
# hogback (scripts/endless/world/profiles/nahanni.gd `pieces`), on its skim
# line: over the river arm, along the faces' north foot on the grass
# bench, right through the ground gap at about (441, -665), out onto the
# meadow and back west along the back slopes' foot.
# Double-click, or from a terminal
#   ./run-nahanni-hogback.command
#   ./run-nahanni-hogback.command --weight=heavy
# Extra arguments are the game's launch flags (a later --at= / --alt= /
# --heading= wins). Runs tools/play.py like run-endless-flight.command.
set -u
cd "${0:A:h}"
if [[ -n "${GODOT_BIN:-}" ]]; then export GODOT="$GODOT_BIN"; fi
python3 tools/play.py -- --world=nahanni --at=-330,-250 --alt=12 --heading=15 "$@"
launch_status=$?
if (( launch_status != 0 )) && [[ -t 0 ]]; then read -r "launch_reply?Press Return to close this window."; fi
exit "$launch_status"
