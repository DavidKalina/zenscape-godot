# Spectator study

## Bridge flight

Run `./run-spectator-flight.command` in this checkout. Fly the bush plane on Three Regions seed 1 with a fresh, unsaved pilot. The `--spectator-pass` flag swaps the original runner for the study hiker and sets aside the wall and Needle challenge on this run.

- **Look at** — 1 restarts above the deck. Press Z when the roll glyph appears. 2 lines up the central arch. Fly straight through it. 3 skims the deck at the hiker's position. Watch them move aside and run back. Keys can be repeated mid-flight.
- **Decisions** — The approaching plane's height selects the roll or arch request. The scored barrel roll or a main-bridge gate crossing triggers the shared animation and recorded claps. A round camera view follows the hiker during the wave, dodge and response. The chase camera stays with the plane.
- **Checks** — Both scenes passed 400-frame smoke. The flight driver `scratch/fan_pass.gd` exercised 1–3 and Z, a mismatched stunt, both successes, a low miss, return and retry. All 14 rendered checks passed. Godot reported 16 unfreed shaders on shutdown. Reviewed the renders in `scratch/v-*.png`. The original `scratch/claps.gd` still passes headless. No known test breakage. Full suite unrun.
- **Notes** — One hiker on the main bridge. Escape runs are along the deck with no pedestrian collision. No extra score or persistence. The standalone close-up below still plays independently.

## Close-up

Run `./run-spectator.command`. The bridge visitor waves under a line glyph, banks with arms out, jumps as a heart rises and gives three soft claps on landing. The seven-second loop plays automatically.

- **Decisions** — Use the existing visitor and glyph textures on a fixed coast. Pose the arms and trigger three short cuts of [Small Clap by kellieskitchen](https://freesound.org/people/kellieskitchen/sounds/209989/) ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)) at 5.81, 6.14 and 6.49 seconds. The clips follow the saved effects level and mute setting. Edits are credited in `assets/audio/ATTRIBUTION.md`.
- **Checks** — Scene smoke passed for 400 frames. All 14 contact, sound and recovery checks passed headless and rendered via `scratch/claps.gd` with sound enabled. The headless editor reported resources still in use on exit. No known broken tests. Full suite unrun.
- **Look at** — 1–4 select roll, knife, inverted or skip. Space triggers the reaction early or resets it. V toggles distance, R restarts, P pauses, H hides controls and Esc quits. Local preview in `scratch/spectator-clap.mp4` uses the same samples mixed to the contact times.
- **Notes** — The response simulates a successful pass. No flight detection or scoring changes.
