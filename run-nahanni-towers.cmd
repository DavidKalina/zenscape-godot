@echo off
rem The Nahanni map, started low (15 m) in the river valley south of the
rem granite towers, west of the road, heading up the approach with the towers
rem ahead: hold it low, bear right
rem into the main lane at its bend near (525, 1470), run it north and leave
rem onto the meadow near (650, 10) (the towers:
rem scripts/endless/world/profiles/nahanni.gd `pieces`). Double-click,
rem or from PowerShell
rem   .\run-nahanni-towers.cmd
rem Extra arguments are the game's launch flags (a later --at= / --alt= /
rem --heading= wins). Runs tools/play.py like run-endless-flight.cmd.
cd /d "%~dp0"
python tools\play.py -- --world=nahanni --at=480,1620 --alt=15 --heading=12 %*
if errorlevel 1 pause
