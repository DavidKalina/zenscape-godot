@echo off
rem Three people in the Stunt Park (docs/design/stunt-park/spec-three-people.md).
rem In the air north of the meadow, the camper's smoke ahead.
call "%~dp0run-stunt-park.cmd" --at=2300,4400 --alt=90 --heading=187 --park-people %*
