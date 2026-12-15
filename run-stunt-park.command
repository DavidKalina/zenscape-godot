#!/bin/zsh
# Fly the Western Isles and Nahanni Pass in Stunt Park. The previous challenge remains available.
set -eu
cd "${0:A:h}"
case "${1:-}" in
    crossing) shift; exec ./run-endless-flight.command --no-title --world=three_regions --seed=1 --bush-plane --at=-537,7800 --heading=0 --alt=48 "$@" ;;
    pass) shift; set -- --at=4800,7090 --alt=49 --heading=71 "$@" ;;
    narrows) shift; set -- --at=7050,4720 --alt=49 --heading=78 "$@" ;;
    falls) shift; set -- --at=8620,3540 --alt=115 --heading=328 "$@" ;;
    hidden) shift; set -- --at=9390,4310 --alt=118 --heading=99 "$@" ;;
    garden) shift; set -- --at=10520,2110 --alt=125 --heading=259 "$@" ;;
    saddle) shift; set -- --at=9050,1210 --alt=190 --heading=340 "$@" ;;
    keep) shift; set -- --at=1990,6960 --alt=49 --heading=90 "$@" ;;
    dive) shift; set -- --at=1460,1502 --alt=205 --heading=0 "$@" ;;
    skylight) shift; set -- --at=1440,1780 --alt=16 --heading=0 "$@" ;;
    crown) shift; set -- --at=1920,1230 --alt=24 --heading=270 "$@" ;;
    drums) shift; set -- --at=938,1528 --alt=19 --heading=3.01 "$@" ;;
    meadow) shift; set -- --start-parked --at=2070,6220 --heading=238 "$@" ;;
    fold) shift; set -- --at=2570,2780 --alt=55 --heading=350 "$@" ;;
    strand) shift; set -- --at=3550,4560 --alt=14 --heading=0 "$@" ;;
    split) shift; set -- --at=1446,4140 --alt=7 --heading=2.4 "$@" ;;
esac
exec python3 tools/play.py --no-pull -- --no-title --world=stunt_park --seed=1 \
    --hour=9.28 --day=0 --sun-bearing=96 --mood=alpine_morning \
    --weather=off --cloud-cover=0.66 --cloud-clock=49 --cloud-lighting \
    --preset=full --key=1.04 --fill=1.04 --haze-end=0.82 "$@"
