#!/bin/zsh
# Fly the Western Isles in Stunt Park. The previous challenge remains available.
set -eu
cd "${0:A:h}"
case "${1:-}" in
    crossing) shift; exec ./run-endless-flight.command --no-title --world=three_regions --seed=1 --bush-plane --at=-537,7800 --heading=0 --alt=48 "$@" ;;
    balloon) shift; set -- --park-people --at=3960,3095 --alt=42 --heading=270 "$@" ;;
    bridge) shift; set -- --park-people --at=2070,4410 --alt=19 --heading=0 "$@" ;;
    pier) shift; set -- --park-people --at=3634,4560 --alt=15 --heading=0 "$@" ;;
    camper) shift; set -- --park-people --at=2180,6085 --alt=8 --heading=270 "$@" ;;
    gates) shift; set -- --park-people --at=2533,2740 --alt=17 --heading=348 "$@" ;;
    ravine) shift; set -- --at=1100,3030 --alt=22 --heading=113 "$@" ;;
    arch) shift; set -- --at=2130,5820 --alt=17 --heading=0 "$@" ;;
    basin) shift; set -- --at=3210,3095 --alt=16 --heading=270 "$@" ;;
    keep) shift; set -- --at=1990,6960 --alt=49 --heading=90 "$@" ;;
    dive) shift; set -- --at=1460,1502 --alt=205 --heading=0 "$@" ;;
    skylight) shift; set -- --at=1440,1780 --alt=16 --heading=0 "$@" ;;
    crown) shift; set -- --park-people --at=1920,1230 --alt=24 --heading=270 "$@" ;;
    drums) shift; set -- --at=938,1528 --alt=19 --heading=3.01 "$@" ;;
    meadow) shift; set -- --start-parked --at=2070,6220 --heading=238 "$@" ;;
    festival) shift; set -- --at=4050,4600 --alt=108 --heading=0 "$@" ;;
    fold) shift; set -- --at=2570,2780 --alt=55 --heading=350 "$@" ;;
    strand) shift; set -- --at=3550,4560 --alt=14 --heading=0 "$@" ;;
    split) shift; set -- --at=1446,4140 --alt=7 --heading=2.4 "$@" ;;
    ferry) shift; set -- --at=1510,4440 --alt=19 --heading=90 "$@" ;;
    lamps) shift; set -- --at=2040,1930 --alt=19 --heading=180 "$@" ;;
    tide) shift; set -- --at=2130,5820 --alt=17 --heading=0 "$@" ;;
    relay) shift; set -- --at=4620,4100 --alt=42 --heading=90 "$@" ;;
    buoys) shift; set -- --at=6500,4100 --alt=24 --heading=90 "$@" ;;
    north) shift; set -- --at=2209,1420 --alt=24 --heading=354.34 "$@" ;;
    saddle) shift; set -- --at=3160,1870 --alt=16 --heading=270 "$@" ;;
    castellan) shift; set -- --at=2310,6960 --alt=49 --heading=90 "$@" ;;
    shoals) shift; set -- --at=990,4440 --alt=64 --heading=0 "$@" ;;
    range) shift; set -- --at=8020,4100 --alt=85 --heading=90 "$@" ;;
    post) shift; set -- --at=10226,3945 --alt=25.3 --heading=90 "$@" ;;
    bush) shift; set -- --at=13027.12,4685.62 --alt=48.1 --heading=85 "$@" ;;
    gorge) shift; set -- --at=11739,3620 --alt=30 --heading=347 "$@" ;;
    falls) shift; set -- --at=12289,2643 --alt=27 --heading=85 "$@" ;;
    hook) shift; set -- --at=13680,1920 --alt=34.6 --heading=102 "$@" ;;
    pass) shift; set -- --at=15200,1180 --alt=22 --heading=231 "$@" ;;
    mouth) shift; set -- --at=9030,4125 --alt=43 --heading=86 "$@" ;;
    fork) shift; set -- --at=11310,4780 --alt=34 --heading=170 "$@" ;;
    weaver) shift; set -- --at=13690,4904 --alt=40 --heading=271 "$@" ;;
    sickle) shift; set -- --at=13000,6211 --alt=32 --heading=268 "$@" ;;
esac
exec python3 tools/play.py --no-pull -- --no-title --world=stunt_park --seed=1 \
    --hour=9.28 --day=0 --sun-bearing=96 --mood=alpine_morning \
    --weather=off --cloud-cover=0.66 --cloud-clock=49 --cloud-lighting \
    --preset=full --key=1.04 --fill=1.04 --haze-end=0.82 "$@"
