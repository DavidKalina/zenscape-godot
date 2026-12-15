#!/bin/zsh
# Start on the grass facing the sheltered bay.
set -eu
cd "${0:A:h}"
exec python3 tools/play.py --no-pull -- --no-title --world=wilderness --seed=1 \
    --split-coast --cliff-geometry --cliff-material --coast-shelves --coast-kit --last-meadow \
    --start-parked --at=2070,6220 --heading=238 --hour=8.75 --day=0 --preset=full \
    --weather=off --peak-sun=off --cloud-cover=0.43 --mood=alpine_morning \
    --grass-tall=0.82 --grass=1.20 --flower-head=1.8 \
    --meadow-sat=1.0 --meadow-yellow=0.0 --meadow-value=0.84 --wind-blades=0.12 --grass-kick=0.15 "$@"
