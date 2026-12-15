#!/bin/zsh
# Fly the Western Isles in Stunt Park. The previous challenge remains available.
set -eu
cd "${0:A:h}"
case "${1:-}" in
    crossing) shift; exec ./run-endless-flight.command --no-title --world=three_regions --seed=1 --bush-plane --at=-537,7800 --heading=0 --alt=48 "$@" ;;
    drums) shift; set -- --at=938,1528 --alt=19 --heading=3.01 "$@" ;;
    meadow) shift; set -- --start-parked --at=2070,6220 --heading=238 "$@" ;;
    split) shift; set -- --at=1446,4140 --alt=7 --heading=2.4 "$@" ;;
esac
exec python3 tools/play.py --no-pull -- --no-title --world=stunt_park --seed=1 \
    --split-coast --cliff-geometry --cliff-material --coast-shelves --coast-kit --last-meadow --drums \
    --no-ship --bridge=0 --hour=8.72 --day=0 --sun-bearing=105 --mood=alpine_morning \
    --weather=off --cloud-cover=0.46 --cloud-clock=49 --cloud-lighting \
    --preset=full --fill=1.34 --dawn-clarity=0.85 --haze-end=1.05 --grass=1.18 --flower-head=1.45 "$@"
