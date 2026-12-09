@echo off
rem The Nahanni map, started in the air south of the granite towers in the
rem meadow east of the river, 40 m up and lined up on their main lane (the
rem towers: scripts/endless/world/profiles/nahanni.gd `pieces`). Double-click,
rem or from PowerShell
rem   .\run-nahanni-towers.cmd
rem Extra arguments are the game's launch flags (a later --at= / --alt= /
rem --heading= wins). Runs tools/play.py like run-endless-flight.cmd.
cd /d "%~dp0"
python tools\play.py -- --world=nahanni --at=919,1670 --alt=40 --heading=350 %*
if errorlevel 1 pause
