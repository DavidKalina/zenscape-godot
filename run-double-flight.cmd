@echo off
call "%~dp0run-endless-flight.cmd" --no-title --world=stunt_park --seed=1 --double-flight --no-placed --pilot=fresh ^
    --at=3650,4700 --alt=16 --heading=90 --hour=16.4 --day=0 --sun-bearing=302 ^
    --weather=off --cloud-cover=0.55 --cloud-clock=49 --cloud-lighting ^
    --preset=full --key=1.08 --fill=1.08 --no-balloons --mood=alpine_morning %*
