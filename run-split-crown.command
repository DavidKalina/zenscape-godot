#!/bin/zsh
cd "${0:A:h}" || exit 1
exec python3 tools/play.py --no-pull -- --no-title --world=stunt_park --seed=1 --pilot=fresh --split-crown \
    --at=2300,5190 --alt=49.2 --heading=90 --hour=16.4 --day=0 --sun-bearing=302 \
    --weather=off --cloud-cover=0.55 --cloud-clock=49 --cloud-lighting \
    --preset=full --key=1.08 --fill=1.08 --no-balloons --mood=alpine_morning "$@"
