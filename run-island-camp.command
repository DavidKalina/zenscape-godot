#!/bin/zsh
cd "${0:A:h}" || exit 1
exec ./run-endless-flight.command --no-title --world=three_regions --seed=1 --bush-plane --at=-1500,7720 --alt=13 --heading=0 --hour=9.65 --mood=alpine_morning --peak-sun=off --grass-tall=1.1 --flower-head=1.5 --flower-grow=0 --grass=1.25 --night=1 --day=0 --weather=off --island-camp --pilot=fresh "$@"
