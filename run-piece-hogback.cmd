@echo off
cd /d "%~dp0"
python tools\play.py studies/piece_hogback.tscn -- %*
if errorlevel 1 pause
