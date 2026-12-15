# Spectator study

Run `./run-spectator.command`. The bridge visitor waves under a line glyph, banks with arms out, then jumps as a heart rises. The seven-second loop plays automatically.

- **Decisions** — Use the existing visitor and glyph textures on a small fixed coast. The study controls the rig and bends the leg mesh locally.
- **Checks** — Headless scene smoke passed for 400 frames. Seven input and pose checks passed headless and rendered via `scratch/reaction.gd`. Reviewed both camera distances and frames from `scratch/spectator.mp4` (local only). No known test breakage. Full suite unrun.
- **Look at** — 1–4 select roll, knife, inverted or skip. Space triggers the reaction early or resets it. V toggles distance, R restarts, P pauses, H hides controls and Esc quits.
- **Notes** — The response stands in for a successful pass. Flight detection, scoring and sound are outside this study.
