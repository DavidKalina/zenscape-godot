# Handoff: Nahanni's challenges, scrapbook, map and camp

Built 2026-12-21 on `nahanni-trees` (spec: `spec-nahanni-scrapbook.md`; the
details are in the `ITER(nahanni-scrapbook)` commits).

- **Play:** `./run-endless-flight.command`. For a clean start that leaves
  your save alone, add `--pilot-file=user://pilot_try.json
  --scrapbook-dir=user://scrapbook_try`.
- **Trees:** `spruce_groups.gd`. `--old-nahanni-trees` for the old planting.
- **Challenges:** `challenges.gd` (13, their places, letters and guests),
  finished in `stops.gd`, kept in the pilot's book. The two tree runs are
  `tree_run.gd`.
- **Scrapbook:** `ui/scrapbook_frames.gd` on `ui/scrapbook_page.gd`.
- **Map:** `valley_mail.gd` feeds `ui/isle_invitations.gd` and `map_page.gd`.
- **Camp:** `camp_guests.gd`, `camp_evening.gd`.

## Checked

All 13 finished with the real stick (headless) and kept after a restart. In
a window: a real photo into its frame, the 13th challenge, the landing by the
camp, the evening and its photo, the scrapbook and the map after it. Smoke
checks of Nahanni and the Western Isles. No committed tests (a prototype).

## Open

- Frame rate with 16 people at the fire, and through the new trees, hasn't
  been measured on a real flight.
- The tree runs haven't been flown at boost.
- An evening that begins at night, and a guest jogging in late, haven't been
  seen in a window.
- Some headless runs print errors from Godot's stand-in renderer
  ("texture_2d_initialize", "wrong RID"): 4 of 14 after the merge, then 0 of
  6 before it and 0 of 6 after. Never in a window. Cause unknown.
- Photos from before this have no challenge on them, so they stay loose.
