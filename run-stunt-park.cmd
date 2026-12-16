@echo off
setlocal
if /I "%~1"=="crossing" (
    call "%~dp0run-endless-flight.cmd" --no-title --world=three_regions --seed=1 --bush-plane --at=-537,7800 --heading=0 --alt=48 %2 %3 %4 %5 %6 %7 %8 %9
    exit /b
)
set "start="
if /I "%~1"=="balloon" set "start=--park-people --at=3960,3095 --alt=42 --heading=270"
if /I "%~1"=="bridge" set "start=--park-people --at=2070,4410 --alt=19 --heading=0"
if /I "%~1"=="pier" set "start=--park-people --at=3634,4560 --alt=15 --heading=0"
if /I "%~1"=="camper" set "start=--park-people --at=2180,6085 --alt=8 --heading=270"
if /I "%~1"=="gates" set "start=--park-people --at=2533,2740 --alt=17 --heading=348"
if /I "%~1"=="basin" set "start=--at=3210,3095 --alt=16 --heading=270"
if /I "%~1"=="arch" set "start=--at=2130,5820 --alt=17 --heading=0"
if /I "%~1"=="ravine" set "start=--at=1100,3030 --alt=22 --heading=113"
if /I "%~1"=="keep" set "start=--at=1990,6960 --alt=49 --heading=90"
if /I "%~1"=="dive" set "start=--at=1460,1502 --alt=205 --heading=0"
if /I "%~1"=="skylight" set "start=--at=1440,1780 --alt=16 --heading=0"
if /I "%~1"=="crown" set "start=--park-people --at=1920,1230 --alt=24 --heading=270"
if /I "%~1"=="drums" set "start=--at=938,1528 --alt=19 --heading=3.01"
if /I "%~1"=="meadow" set "start=--start-parked --at=2070,6220 --heading=238"
if /I "%~1"=="festival" set "start=--at=4050,4600 --alt=108 --heading=0"
if /I "%~1"=="strand" set "start=--at=3550,4560 --alt=14 --heading=0"
if /I "%~1"=="split" set "start=--at=1446,4140 --alt=7 --heading=2.4"
if /I "%~1"=="fold" set "start=--at=2570,2780 --alt=55 --heading=350"
if /I "%~1"=="ferry" set "start=--at=1510,4440 --alt=19 --heading=90"
if /I "%~1"=="lamps" set "start=--at=2040,1930 --alt=19 --heading=180"
if /I "%~1"=="tide" set "start=--at=2130,5820 --alt=17 --heading=0"
if /I "%~1"=="relay" set "start=--at=4620,4100 --alt=42 --heading=90"
if /I "%~1"=="buoys" set "start=--at=6500,4100 --alt=24 --heading=90"
if /I "%~1"=="north" set "start=--at=2209,1420 --alt=24 --heading=354.34"
if /I "%~1"=="saddle" set "start=--at=3160,1870 --alt=16 --heading=270"
if /I "%~1"=="castellan" set "start=--at=2310,6960 --alt=49 --heading=90"
if /I "%~1"=="shoals" set "start=--at=990,4440 --alt=64 --heading=0"
if /I "%~1"=="range" set "start=--at=8020,4100 --alt=85 --heading=90"
if /I "%~1"=="post" set "start=--at=10226,3945 --alt=25.3 --heading=90"
if /I "%~1"=="bush" set "start=--at=13027.12,4685.62 --alt=48.1 --heading=85"
if /I "%~1"=="gorge" set "start=--at=11739,3620 --alt=30 --heading=347"
if /I "%~1"=="falls" set "start=--at=12289,2643 --alt=27 --heading=85"
if /I "%~1"=="hook" set "start=--at=13680,1920 --alt=34.6 --heading=102"
if /I "%~1"=="pass" set "start=--at=15200,1180 --alt=22 --heading=231"
if /I "%~1"=="mouth" set "start=--at=9030,4125 --alt=43 --heading=86"
if /I "%~1"=="fork" set "start=--at=11310,4780 --alt=34 --heading=170"
if /I "%~1"=="weaver" set "start=--at=13690,4904 --alt=40 --heading=271"
if /I "%~1"=="sickle" set "start=--at=13000,6211 --alt=32 --heading=268"
set "park=--no-title --world=stunt_park --seed=1 --hour=9.28 --day=0 --sun-bearing=96 --mood=alpine_morning --weather=off --cloud-cover=0.66 --cloud-clock=49 --cloud-lighting --preset=full --key=1.04 --fill=1.04 --haze-end=0.82"
if not defined start (
    call "%~dp0run-endless-flight.cmd" %park% %*
    exit /b
)
rem Preserve the raw flag tail. CMD splits numbered arguments on = and comma.
set "extra=%*"
if "%~2"=="" (set "extra=") else (set "extra=%extra:* =%")
call "%~dp0run-endless-flight.cmd" %park% %start% %extra%
