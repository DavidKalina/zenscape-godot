# Handoff: erupting ruins, round 1

Spec: `spec-erupting-ruins.md`. Trail: `git log --grep='^ITER(erupt)'`.
Branch `claude/procedural-ruins-flying-a220db`. Prototype round: no
committed tests.

## Play it

```
python tools/play.py -- --world=nahanni --eruptions
```

Fly low (under about 70 m over the ground) across open ground. One kind
only: add `--erupt-recipe=gate|colonnade|aqueduct|ring|nave`. Without
`--eruptions` nothing changes.

## What's built

- `scripts/endless/eruptions.gd`: sites, building, the wake, the rise, the
  sink. Hooked into `studies/endless_flight.gd` with a few lines.
- `scripts/endless/eruptions/recipes.gd`: the recipe interface (in its
  header) and the `RECIPES` table (name, script, weight).
- One file per recipe beside it: `gate.gd`, `colonnade.gd`, `aqueduct.gd`,
  `ring.gd`, `nave.gd`. All from the temple kit.

How it runs:

- **Sites** are seeded by location: 260 m cells hashed with the world
  seed, 95% hold a site, 12 spots tried; a cell whose recipe fits no spot
  draws one more recipe. Refused: wet, too steep for the recipe's
  footprint, near a placed site. A site stays inside its own cell, so
  ruins never overlap.
- **Building** happens asleep (hidden, no collision) in a corridor ahead
  of the plane, a few pieces a frame.
- **The wake**: the plane is flying, low, and its line crosses the ruin's
  footprint grown by 90 m; each piece must settle 2 to 3.5 s before the
  plane reaches it; at least 8 s between wakes. Short ruins, the ring and
  the nave turn onto the flown line; colonnades and aqueducts lie along
  the contour and flip end for end.
- **The rise**: camera tremble, dust over the footprint, pieces rising in
  the recipe's order (a wave from the near end), overshoot and settle,
  dust and clods as each breaks ground; collision follows each piece.
  Trees in the footprint are knocked at the wake.
- **Grounding**: each piece stands on its own ground; pieces resting on
  others (lintels, arches) share a base with their supports.
- **Leaving**: out of view and 250 m behind, the ruin sinks (rise in
  reverse, quicker) and is freed; its cell can wake again later.

## Knobs (constants at the top of `eruptions.gd`)

Cell size, site share and tries; the corridor (900 m ahead, 220 m either
side); trigger lane (90 m); the wake gap (8 s); rise time per piece
(1.4 s), overshoot; sink distance (250 m behind); recipe weights in
`recipes.gd` (gate 0.6, colonnade 2, aqueduct 3.5, ring 2, nave 3).

## Checked

- Smoke on Nahanni: with `--eruptions`, with `--erupt-recipe=ring`, and
  without the flag, all PASS on the final merge.
- Proof flight, 260 s, stick input, boost held, default mix: 14 wakes
  (3.2 a minute; most gaps 8 to 13 s, three of 26 to 46 s); 11 of 13
  openings flown through, closest stone 3.8 to 11.5 m; one crash on a
  ring column of the old ring.
- Sinking: 24 of 24 ruins sank and were freed out of view.
- Per-recipe through-flights at 0 and ±3 m: nave, colonnade (heading set,
  not stick), aqueduct, and the rebuilt ring (stick input, 0 and ±3 m,
  no crash, closest stone 8.9 m).
- Headless frame times on the proof flight: median 5.6 ms, p99 13.2 ms,
  worst ruin work in a frame 8.4 ms.

## Open

- **Rate**: 3.2 wakes a minute against the spec's 4 to 6. The long gaps
  are where the path leaves open ground or a ruin misses its window.
- **Scoring**: a thread scores only with stone overhead (arches, lintel
  bays, nave ribs). The colonnade aisle never scores: the side-pass rule
  in `scripts/endless/near_miss.gd` needs stone within about 3.4 m of
  each wingtip. No scoring code was added.
- **Looks not judged by the user yet**: the nave reads as a block of dark
  wall slabs; the aqueduct was only shot at wake distance.
- **Aqueduct slant** is off (`slant_share` 0): the shared code's collision
  boxes fatten the piers on a slanted line.
- **Cathedral pieces**: Nahanni's cathedral uses the isle kit; the
  eruptions load only the temple kit, so the nave copies its layout.
- **Not measured**: the bigger dust's frame cost in a rendered window.
  Fly with `--frame-log` if it hitches.
- **Not checked**: turning back onto a sinking ruin.
- **Ghost lines and rivals**: sites are seeded, so the same ruin grows at
  the same place, but which sites wake depends on the flight (the 8 s
  gap, the trigger lane). A replayed line can pass through a spot where
  its ruin did not wake, or meet one that was asleep when recorded.
- **Driver exit**: drivers that reopen the scene with `--eruptions` exit
  3221225477 at quit, after their checks print. Cause not found.
- One unattributed 534 ms frame in a 40 s headless trial with no ruins
  built; none in three logged 260 s runs.

## Tests this breaks

None known; the feature is behind its flag. The suite was not run.

## Tools the harness lacked

A way for a driver to read what a crash hit (`what` is kept nowhere a
driver can reach). Throwaway drivers are in `scratch/` (git-ignored):
`erupt_proof.gd`, `erupt_fly.gd`, `erupt_look.gd`, `ring_look.gd`.
