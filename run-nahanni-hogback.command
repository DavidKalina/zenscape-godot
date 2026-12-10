#!/bin/zsh
# The Nahanni map, started low on the meadow north-west of the hogback
# (scripts/endless/world/profiles/nahanni.gd `pieces`), its sunlit faces
# ahead on the right, on its skim line: along the faces' north foot on the
# grass bench, right through the ground gap at about (441, -615), out onto
# the meadow and back west along the back slopes' foot. The east branch
# runs on along the bench past the gap to the range's east end and back
# west along the river (hogback.gd tree_keepouts).
# Double-click, or from a terminal
#   ./run-nahanni-hogback.command
#   ./run-nahanni-hogback.command --weight=heavy
# Extra arguments are the game's launch flags (a later --at= / --alt= /
# --heading= wins). Runs tools/play.py like run-endless-flight.command.
set -u
cd "${0:A:h}"
if [[ -n "${GODOT_BIN:-}" ]]; then export GODOT="$GODOT_BIN"; fi
python3 tools/play.py -- --world=nahanni --at=-200,-860 --alt=15 --heading=125 "$@"
launch_status=$?
if (( launch_status != 0 )) && [[ -t 0 ]]; then read -r "launch_reply?Press Return to close this window."; fi
exit "$launch_status"
