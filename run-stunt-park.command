#!/bin/zsh
# Fly the Western Isles in Stunt Park. The previous challenge remains available.
set -eu
cd "${0:A:h}"
case "${1:-}" in
    falls) shift; set -- --open-isles --at=3490,2428 --alt=12 --heading=99 --hour=15.2 "$@" ;;
    crossing) shift; exec ./run-endless-flight.command --no-title --world=three_regions --seed=1 --bush-plane --at=-537,7800 --heading=0 --alt=48 "$@" ;;
    buttresses) shift; set -- --at=3650,5040 --alt=16 --heading=90 "$@" ;;
    elbow) shift; set -- --at=2530,5520 --alt=64 --heading=0 "$@" ;;
    open) shift; set -- --open-isles --at=800,2900 --alt=186 --heading=39 --hour=11.5 "$@" ;;
    paint) shift; set -- --land-ab --uncapped --dynamic-res=0 --open-isles --at=2452,2820 --alt=95 --heading=0 --hour=11.5 "$@" ;;
    grass) shift; set -- --open-isles --grass-reel --grass-level=ultra --render-scale=1 --no-pollen --no-flower-pollen --hour=17.5 "$@" ;;
    balloon) shift; set -- --park-people --at=3960,3065 --alt=51 --heading=270 "$@" ;;
    bridge) shift; set -- --park-people --at=2070,4410 --alt=19 --heading=0 "$@" ;;
    pier) shift; set -- --park-people --at=3634,4560 --alt=15 --heading=0 "$@" ;;
    camper) shift; set -- --park-people --at=2180,6085 --alt=8 --heading=270 "$@" ;;
    gates) shift; set -- --park-people --at=2452,2820 --alt=62 --heading=0 "$@" ;;
    ravine) shift; set -- --at=1100,3030 --alt=22 --heading=113 "$@" ;;
    arch) shift; set -- --at=2130,5820 --alt=17 --heading=0 "$@" ;;
    basin) shift; set -- --at=3210,3095 --alt=16 --heading=270 "$@" ;;
    keep) shift; set -- --at=1990,6960 --alt=49 --heading=90 "$@" ;;
    dive) shift; set -- --at=1460,1502 --alt=205 --heading=0 "$@" ;;
    skylight) shift; set -- --at=1440,1780 --alt=16 --heading=0 "$@" ;;
    crown) shift; set -- --park-people --at=1920,1230 --alt=24 --heading=270 "$@" ;;
    drums) shift; set -- --at=938,1528 --alt=19 --heading=3.01 "$@" ;;
    meadow) shift; set -- --start-parked --at=2070,6220 --heading=238 "$@" ;;
    cathedral) shift; set -- --open-isles --at=1838,6200 --alt=-12 --heading=180 --hour=17.5 "$@" ;;
    ridge) shift; set -- --open-isles --at=1175,2010 --alt=143 --heading=206 --hour=17.1 "$@" ;;
    sound) shift; set -- --open-isles --at=635,2880 --alt=24 --heading=90 --hour=16.25 "$@" ;;
    cloister) shift; set -- --open-isles --at=1951,2978 --alt=24 --heading=270 --hour=16.25 "$@" ;;
    festival) shift; set -- --at=4050,4600 --alt=108 --heading=0 "$@" ;;
    fold) shift; set -- --at=2570,2780 --alt=55 --heading=350 "$@" ;;
    strand) shift; set -- --at=3550,4560 --alt=14 --heading=0 "$@" ;;
    split) shift; set -- --at=1446,4140 --alt=7 --heading=2.4 "$@" ;;
    ferry) shift; set -- --at=1510,4440 --alt=19 --heading=90 "$@" ;;
    lamps) shift; set -- --at=2040,1930 --alt=19 --heading=180 "$@" ;;
    tide) shift; set -- --at=2130,5820 --alt=17 --heading=0 "$@" ;;
    north) shift; set -- --at=2209,1420 --alt=24 --heading=354.34 "$@" ;;
    saddle) shift; set -- --at=3120,1870 --alt=114 --heading=270 "$@" ;;
    castellan) shift; set -- --at=2310,6960 --alt=49 --heading=90 "$@" ;;
    shoals) shift; set -- --at=990,4440 --alt=64 --heading=0 "$@" ;;
esac
exec python3 tools/play.py --no-pull -- --no-title --world=stunt_park --seed=1 \
    --weather=off --cloud-cover=0.66 --cloud-clock=49 --cloud-lighting \
    --preset=full --key=1.04 --fill=1.04 "$@"
