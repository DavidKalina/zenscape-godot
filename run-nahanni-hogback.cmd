@echo off
rem The Nahanni map, started low on the meadow north-west of the hogback
rem (scripts/endless/world/profiles/nahanni.gd `pieces`), its sunlit faces
rem ahead on the right, on its skim line: along the faces' north foot on the
rem grass bench, right through the ground gap at about (441, -615), out onto
rem the meadow and back west along the back slopes' foot. The east branch
rem runs on along the bench past the gap to the range's east end and back
rem west along the river (hogback.gd tree_keepouts).
rem Double-click, or from PowerShell
rem   .\run-nahanni-hogback.cmd
rem Extra arguments are the game's launch flags (a later --at= / --alt= /
rem --heading= wins). Runs tools/play.py like run-endless-flight.cmd.
cd /d "%~dp0"
python tools\play.py -- --world=nahanni --at=-200,-860 --alt=15 --heading=125 %*
if errorlevel 1 pause
