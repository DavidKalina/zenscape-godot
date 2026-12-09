@echo off
rem The Nahanni map, started low over the central meadow south-west of the
rem hogback (scripts/endless/world/profiles/nahanni.gd `pieces`), on its skim
rem line: over the river arm, along the faces' north foot on the grass
rem bench, right through the ground gap at about (441, -665), out onto the
rem meadow and back west along the back slopes' foot.
rem Double-click, or from PowerShell
rem   .\run-nahanni-hogback.cmd
rem Extra arguments are the game's launch flags (a later --at= / --alt= /
rem --heading= wins). Runs tools/play.py like run-endless-flight.cmd.
cd /d "%~dp0"
python tools\play.py -- --world=nahanni --at=-330,-250 --alt=12 --heading=15 %*
if errorlevel 1 pause
