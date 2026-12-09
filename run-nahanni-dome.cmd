@echo off
rem The Nahanni map, started 15 m over the east lake off the north end of the
rem granite dome's sheer face, heading down the face on the dome's low line
rem (scripts/pieces/dome.gd SKIM_LINE; the row in
rem scripts/endless/world/profiles/nahanni.gd `pieces`). Double-click, or
rem from PowerShell
rem   .\run-nahanni-dome.cmd
rem Extra arguments are the game's launch flags (a later --at= / --alt= /
rem --heading= wins). Runs tools/play.py like run-endless-flight.cmd.
cd /d "%~dp0"
python tools\play.py -- --world=nahanni --at=2500,-3420 --alt=15 --heading=195 %*
if errorlevel 1 pause
