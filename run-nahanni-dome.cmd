@echo off
rem The Nahanni map, started in the air over the east lake, 800 m out from the
rem granite dome's sheer face on the lake's west shore and pointed at it (the
rem dome: scripts/endless/world/profiles/nahanni.gd `pieces`). Double-click, or
rem from PowerShell
rem   .\run-nahanni-dome.cmd
rem Extra arguments are the game's launch flags (a later --at= / --alt= /
rem --heading= wins). Runs tools/play.py like run-endless-flight.cmd.
cd /d "%~dp0"
python tools\play.py -- --world=nahanni --at=3050,-3450 --alt=60 --heading=244 %*
if errorlevel 1 pause
