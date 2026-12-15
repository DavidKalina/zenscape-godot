@echo off
setlocal
if /I "%~1"=="crossing" (
    call "%~dp0run-endless-flight.cmd" --no-title --world=three_regions --seed=1 --bush-plane --at=-537,7800 --heading=0 --alt=48 %2 %3 %4 %5 %6 %7 %8 %9
    exit /b
)
set "start="
if /I "%~1"=="drums" set "start=--at=938,1528 --alt=19 --heading=3.01"
if /I "%~1"=="meadow" set "start=--start-parked --at=2070,6220 --heading=238"
if /I "%~1"=="strand" set "start=--at=3550,4560 --alt=14 --heading=0"
if /I "%~1"=="split" set "start=--at=1446,4140 --alt=7 --heading=2.4"
if /I "%~1"=="fold" set "start=--at=2570,2780 --alt=55 --heading=350"
set "park=--no-title --world=stunt_park --seed=1 --hour=8.28 --day=0 --sun-bearing=60 --mood=alpine_morning --weather=off --cloud-cover=0.62 --cloud-clock=49 --cloud-lighting --preset=full --fill=1.34 --dawn-clarity=0.85 --haze-end=1.35 --grass=1.18 --flower-head=1.45"
if defined start (
    call "%~dp0run-endless-flight.cmd" %park% %start% %2 %3 %4 %5 %6 %7 %8 %9
) else (
    call "%~dp0run-endless-flight.cmd" %park% %*
)
