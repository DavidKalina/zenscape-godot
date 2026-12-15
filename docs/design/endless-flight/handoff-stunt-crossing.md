# Stunt Park crossing

Use `run-stunt-park.command` or `run-stunt-park.cmd`. Starts airborne on
Three Regions seed 1 facing north. Press U to mark the line, boost through
the arch, press Z just before reaching the cracked panel, ease down onto the
grass and hold Shift to stop. I restores the mark and the wall.

The crossing uses Nahanni's Isle Kit gorge arcade in Three Regions with
bush-plane controls and terrain pieces enabled. The central deck runs east
along Z 7500 at Y 69, with a missing bay near X -393. Hidden Lake's shorter
deck runs along Z 7605 at Y 61. Both score a deck landing. The wall uses
the cracked wall kit and resets on launch. The bent grassy bank runs north
from the wall. To start on wheels use the bush-plane launcher with
`--at=-495,7170 --heading=17`.

The placements are fixed. The wall uses a rectangular impact area and
cosmetic fragments. Window and menu titles change
while the internal Godot project name stays put for save compatibility.

Headless smoke passed 400 frames. Play-loop checks covered deck stops, gap
recovery, wall impact and retry, unmarked banking, the S turn and liftoff.
The uninterrupted marked flight banked 2,956 SP. Reviewed rendered views of
the approach, breach and both decks. No known broken tests. Full suite,
Windows launcher and physical controller unverified.

## Bridge visitors

Use `run-bridge-flyby.command` for the higher approach, or launch the same
route with `--alt=101`. Six decorative visitors stand on the main deck edges.
They have no collision. They face the plane and wave as it approaches.
Checked idle, wave and turn through the flight loop and reviewed the deck,
approach and close view. No known broken tests.
