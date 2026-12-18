@echo off
cd /d "%~dp0"
python tools\play.py --no-pull studies/graybox.tscn -- --no-title %*
if errorlevel 1 pause
