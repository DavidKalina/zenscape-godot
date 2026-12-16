#!/bin/bash
# Three people in the Stunt Park (docs/design/stunt-park/spec-three-people.md).
# In the air north of the meadow, the camper's smoke ahead.
cd "$(dirname "$0")"
exec ./run-stunt-park.command --at=2300,4400 --alt=90 --heading=187 --park-people "$@"
