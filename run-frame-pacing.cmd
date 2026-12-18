@echo off
cd /d "%~dp0"
python tools\frame_pacing.py
set "result=%errorlevel%"
pause
exit /b %result%
