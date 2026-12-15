# Spectator study

Run `./run-spectator.command`. The bridge visitor waves under a line glyph, banks with arms out, jumps as a heart rises and gives three soft claps on landing. The seven-second loop plays automatically.

- **Decisions** — Use the existing visitor and glyph textures on a fixed coast. Pose the arms and trigger three short cuts of [Small Clap by kellieskitchen](https://freesound.org/people/kellieskitchen/sounds/209989/) ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)) at 5.81, 6.14 and 6.49 seconds. The clips follow the saved effects level and mute setting. Edits are credited in `assets/audio/ATTRIBUTION.md`.
- **Checks** — Scene smoke passed for 400 frames. All 14 contact, sound and recovery checks passed headless and rendered via `scratch/claps.gd` with sound enabled. The headless editor reported resources still in use on exit. No known broken tests. Full suite unrun.
- **Look at** — 1–4 select roll, knife, inverted or skip. Space triggers the reaction early or resets it. V toggles distance, R restarts, P pauses, H hides controls and Esc quits. Local preview in `scratch/spectator-clap.mp4` uses the same samples mixed to the contact times.
- **Notes** — The response simulates a successful pass. No flight detection or scoring changes.
