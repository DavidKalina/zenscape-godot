@echo off
setlocal
if /I "%~1"=="crossing" (
    call "%~dp0run-endless-flight.cmd" --no-title --world=three_regions --seed=1 --bush-plane --at=-537,7800 --heading=0 --alt=48 %2 %3 %4 %5 %6 %7 %8 %9
    exit /b
)
set "start="
if /I "%~1"=="braids" set "start=--at=5400,6900 --alt=85 --heading=62"
if /I "%~1"=="braids-land" set "start=--at=5800,6698 --alt=7 --heading=55.78"
if /I "%~1"=="braids-bar" set "start=--start-parked --at=5825,6681 --heading=55.78"
if /I "%~1"=="pass" set "start=--at=4800,7090 --alt=49 --heading=71"
if /I "%~1"=="valley" set "start=--at=7890,6010 --heading=16 --alt=35"
if /I "%~1"=="narrows" set "start=--at=7220,4723 --alt=15 --heading=75"
if /I "%~1"=="falls-low" set "start=--at=8459.914,3466.129 --alt=16 --heading=342.21"
if /I "%~1"=="falls" set "start=--at=8620,3540 --alt=115 --heading=328"
if /I "%~1"=="hidden" set "start=--at=9665,4840 --alt=17 --heading=17"
if /I "%~1"=="hidden-lawn" set "start=--start-parked --at=10008,4800 --heading=270"
if /I "%~1"=="hidden-land" set "start=--at=10048,4800 --alt=7 --heading=270"
if /I "%~1"=="garden" set "start=--at=9755,2389 --alt=60 --heading=254"
if /I "%~1"=="garden-lawn" set "start=--start-parked --at=9770,2530 --heading=253.74"
if /I "%~1"=="far-side" set "start=--at=8620,554 --alt=169 --heading=355"
if /I "%~1"=="far-side-land" set "start=--at=8550,-12 --alt=7 --heading=0"
if /I "%~1"=="far-side-rim" set "start=--start-parked --at=8554,-302 --heading=35"
if /I "%~1"=="saddle" set "start=--at=9050,1210 --alt=190 --heading=340"
if /I "%~1"=="keep" set "start=--at=1990,6960 --alt=49 --heading=90"
if /I "%~1"=="dive" set "start=--at=1460,1502 --alt=205 --heading=0"
if /I "%~1"=="skylight" set "start=--at=1440,1780 --alt=16 --heading=0"
if /I "%~1"=="crown" set "start=--at=1920,1230 --alt=24 --heading=270"
if /I "%~1"=="drums" set "start=--at=938,1528 --alt=19 --heading=3.01"
if /I "%~1"=="meadow" set "start=--start-parked --at=2070,6220 --heading=238"
if /I "%~1"=="strand" set "start=--at=3550,4560 --alt=14 --heading=0"
if /I "%~1"=="split" set "start=--at=1446,4140 --alt=7 --heading=2.4"
if /I "%~1"=="fold" set "start=--at=2570,2780 --alt=55 --heading=350"
set "light=--hour=9.28 --sun-bearing=96 --cloud-cover=0.66 --cloud-clock=49 --key=1.04 --fill=1.04"
if /I "%~1"=="braids" set "light=--hour=8.05 --sun-bearing=155 --cloud-cover=0.48 --cloud-clock=49 --key=1.10 --fill=1.03"
if /I "%~1"=="braids-land" set "light=--hour=8.05 --sun-bearing=155 --cloud-cover=0.48 --cloud-clock=49 --key=1.10 --fill=1.03"
if /I "%~1"=="braids-bar" set "light=--hour=8.05 --sun-bearing=155 --cloud-cover=0.48 --cloud-clock=49 --key=1.10 --fill=1.03"
if /I "%~1"=="hidden" set "light=--hour=8.32 --sun-bearing=246 --cloud-cover=0.43 --cloud-clock=49 --key=1.10 --fill=1.02"
if /I "%~1"=="hidden-lawn" set "light=--hour=8.32 --sun-bearing=246 --cloud-cover=0.43 --cloud-clock=49 --key=1.10 --fill=1.02"
if /I "%~1"=="hidden-land" set "light=--hour=8.32 --sun-bearing=246 --cloud-cover=0.43 --cloud-clock=49 --key=1.10 --fill=1.02"
if /I "%~1"=="falls" set "light=--hour=8.88 --sun-bearing=139 --cloud-cover=0.32 --cloud-clock=255 --key=1.03 --fill=1.10"
if /I "%~1"=="falls-low" set "light=--hour=8.88 --sun-bearing=139 --cloud-cover=0.32 --cloud-clock=255 --key=1.03 --fill=1.10"
if /I "%~1"=="valley" set "light=--hour=8.62 --sun-bearing=224 --cloud-clock=49 --cloud-cover=0.38 --key=1.08 --fill=0.98"
if /I "%~1"=="narrows" set "light=--hour=10.4 --sun-bearing=261 --cloud-cover=0.56 --cloud-clock=49 --key=0.92 --fill=1.07"
if /I "%~1"=="garden" set "light=--hour=8.15 --sun-bearing=119 --cloud-cover=0.58 --cloud-clock=49 --key=1.19 --fill=0.91"
if /I "%~1"=="garden-lawn" set "light=--hour=8.15 --sun-bearing=119 --cloud-cover=0.58 --cloud-clock=49 --key=1.19 --fill=0.91"
if /I "%~1"=="far-side" set "light=--hour=17.19 --sun-bearing=186 --cloud-cover=0.4 --cloud-clock=157 --key=1.24 --fill=1.06"
if /I "%~1"=="far-side-land" set "light=--hour=17.19 --sun-bearing=186 --cloud-cover=0.4 --cloud-clock=157 --key=1.24 --fill=1.06"
if /I "%~1"=="far-side-rim" set "light=--hour=17.19 --sun-bearing=186 --cloud-cover=0.4 --cloud-clock=157 --key=1.24 --fill=1.06"
set "park=--no-title --world=stunt_park --seed=1 %light% --day=0 --mood=alpine_morning --weather=off --cloud-lighting --preset=full --haze-end=0.82"
if defined start (
    call "%~dp0run-endless-flight.cmd" %park% %start% %2 %3 %4 %5 %6 %7 %8 %9
) else (
    call "%~dp0run-endless-flight.cmd" %park% %*
)
