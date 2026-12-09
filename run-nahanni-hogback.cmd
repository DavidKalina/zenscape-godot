@echo off
rem The Nahanni map, started in the air over the central meadow, west of the
rem hogback on the meadow's eastern rim and lined up on its ground gap (the
rem hogback: scripts/endless/world/profiles/nahanni.gd `pieces`). The gap's
rem floor is the rim, about 300 m over the meadow: climb gently on the way in.
rem Double-click, or from PowerShell
rem   .\run-nahanni-hogback.cmd
rem Extra arguments are the game's launch flags (a later --at= / --alt= /
rem --heading= wins). Runs tools/play.py like run-endless-flight.cmd.
cd /d "%~dp0"
python tools\play.py -- --world=nahanni --at=610,1252 --alt=360 --heading=114 %*
if errorlevel 1 pause
