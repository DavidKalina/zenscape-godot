#!/bin/zsh
# Fly the Western Isles and Nahanni Pass in Stunt Park. The previous challenge remains available.
set -eu
cd "${0:A:h}"
light=(--hour=9.28 --sun-bearing=96 --cloud-cover=0.66 --cloud-clock=49 --key=1.04 --fill=1.04)
case "${1:-}" in
    far-side|far-side-land|far-side-rim) light=(--hour=17.19 --sun-bearing=186 --cloud-cover=0.4 --cloud-clock=157 --key=1.24 --fill=1.06) ;;
    braids|braids-land|braids-bar) light=(--hour=8.05 --sun-bearing=155 --cloud-cover=0.48 --cloud-clock=49 --key=1.10 --fill=1.03) ;;
    hidden|hidden-lawn|hidden-land) light=(--hour=8.32 --sun-bearing=246 --cloud-cover=0.43 --cloud-clock=49 --key=1.10 --fill=1.02) ;;
    falls|falls-low) light=(--hour=8.88 --sun-bearing=139 --cloud-cover=0.32 --cloud-clock=255 --key=1.03 --fill=1.10) ;;
    valley) light=(--hour=8.62 --sun-bearing=224 --cloud-clock=49 --cloud-cover=0.38 --key=1.08 --fill=0.98) ;;
    narrows) light=(--hour=10.4 --sun-bearing=261 --cloud-cover=0.56 --cloud-clock=49 --key=0.92 --fill=1.07) ;;
    garden|garden-lawn) light=(--hour=8.15 --sun-bearing=119 --cloud-cover=0.58 --cloud-clock=49 --key=1.19 --fill=0.91) ;;
esac
case "${1:-}" in
    crossing) shift; exec ./run-endless-flight.command --no-title --world=three_regions --seed=1 --bush-plane --at=-537,7800 --heading=0 --alt=48 "$@" ;;
    braids) shift; set -- --at=5400,6900 --alt=85 --heading=62 "$@" ;;
    braids-land) shift; set -- --at=5800,6698 --alt=7 --heading=55.78 "$@" ;;
    braids-bar) shift; set -- --start-parked --at=5825,6681 --heading=55.78 "$@" ;;
    pass) shift; set -- --at=4800,7090 --alt=49 --heading=71 "$@" ;;
    valley) shift; set -- --at=7890,6010 --heading=16 --alt=35 "$@" ;;
    narrows) shift; set -- --at=7220,4723 --alt=15 --heading=75 "$@" ;;
    falls-low) shift; set -- --at=8459.914,3466.129 --alt=16 --heading=342.21 "$@" ;;
    falls) shift; set -- --at=8620,3540 --alt=115 --heading=328 "$@" ;;
    hidden) shift; set -- --at=9665,4840 --alt=17 --heading=17 "$@" ;;
    hidden-lawn) shift; set -- --start-parked --at=10008,4800 --heading=270 "$@" ;;
    hidden-land) shift; set -- --at=10048,4800 --alt=7 --heading=270 "$@" ;;
    garden) shift; set -- --at=9755,2389 --alt=60 --heading=254 "$@" ;;
    garden-lawn) shift; set -- --start-parked --at=9770,2530 --heading=253.74 "$@" ;;
    far-side) shift; set -- --at=8620,554 --alt=169 --heading=355 "$@" ;;
    far-side-land) shift; set -- --at=8550,-12 --alt=7 --heading=0 "$@" ;;
    far-side-rim) shift; set -- --start-parked --at=8554,-302 --heading=35 "$@" ;;
    saddle) shift; set -- --at=9050,1210 --alt=190 --heading=340 "$@" ;;
    keep) shift; set -- --at=1990,6960 --alt=49 --heading=90 "$@" ;;
    dive) shift; set -- --at=1460,1502 --alt=205 --heading=0 "$@" ;;
    skylight) shift; set -- --at=1440,1780 --alt=16 --heading=0 "$@" ;;
    crown) shift; set -- --at=1920,1230 --alt=24 --heading=270 "$@" ;;
    drums) shift; set -- --at=938,1528 --alt=19 --heading=3.01 "$@" ;;
    meadow) shift; set -- --start-parked --at=2070,6220 --heading=238 "$@" ;;
    gates) shift; set -- --at=2533,2740 --alt=17 --heading=348 "$@" ;;
    festival) shift; set -- --at=4050,4600 --alt=108 --heading=0 "$@" ;;
    fold) shift; set -- --at=2570,2780 --alt=55 --heading=350 "$@" ;;
    strand) shift; set -- --at=3550,4560 --alt=14 --heading=0 "$@" ;;
    split) shift; set -- --at=1446,4140 --alt=7 --heading=2.4 "$@" ;;
esac
exec python3 tools/play.py --no-pull -- --no-title --world=stunt_park --seed=1 \
    "${light[@]}" --day=0 --mood=alpine_morning \
    --weather=off --cloud-lighting \
    --preset=full --haze-end=0.82 "$@"
