# Erupting ruins, round 1: the gate

Loop slug: `erupt`. Trail prefix `ITER(erupt):`. Model: Opus. Cap: the
skill's default. This round is one lane, no trunk.

## What the user plays

With `--eruptions` on the launch line, flying low over open ground on
`--world=nahanni`, a ruin gate now and then erupts from the ground ahead:
the ground shakes, dirt puffs up, and the stones rise in a staggered order
until an arch stands on the plane's line, ready to fly through. Once the
plane is well past and the gate is out of view, it sinks back and is gone.
Without the flag nothing changes.

This round is for judging the eruption moment by flying it. Only one recipe
exists: the gate. More recipes (colonnade, henge ring, nave) come in later
rounds if this one feels good.

## Done looks like

1. **The flag.** `--eruptions`, read through `scripts/launch_args.gd`
   `user_args()` the way `--loops` is (`scripts/sky_plane.gd:282`). Off by
   default. The feature lives in its own new file(s) under
   `scripts/endless/`, hooked into `studies/endless_flight.gd` with a few
   additive lines.
2. **Where a gate grows.** Sites are seeded by location: the land is cut
   into cells (start near 1.2 km, a named constant), each cell hashes with
   the world seed to at most one site and one gate variant, so the same
   spot always grows the same gate. A site is refused where the ground is
   steep, under water, inside trees too dense to clear, or near a placed
   site (`scripts/endless/placed_sites.gd`,
   `scripts/endless/world/nahanni/placed.gd`). Height comes from
   `game.field.height(x, z)` (`scripts/endless/land_field.gd:1337`).
3. **The gate recipe.** Built from the baked kits that already exist
   (`scripts/temple_kit.gd` `piece(id)`, `scripts/isle_kit.gd`
   `piece(id)`), not the code kit: an arch or a lintel on columns, with
   seeded variation (one or two arches, a broken column, a fallen block
   beside it, small scale and yaw changes). The opening is wide and tall
   enough to hand-fly at full speed with margin, not one exact line: at
   least the 12.8 m arch scale the colosseum uses, bigger if stills say so.
   The gate's axis is the site's seeded yaw nudged toward the plane's
   heading when it wakes, so the opening faces the approach.
4. **The eruption.** It starts when the plane is low, heading roughly at
   the site, and far enough out that at the current speed the rise finishes
   at least two seconds before arrival (work the distance out from speed;
   never start one that can't finish in time). Sequence: a short ground
   tremble and first dust, then pieces rising one after another from below
   the ground with dust at each base (`scripts/breaks/body_dust.gd`
   `BodyDust.puff`), a little overshoot and settle, clods or grit thrown
   (the burrower's `scripts/burrower/grit_mesh.gd` may serve). About 3 to
   4 s in all. A small camera shake that fades with distance is welcome if
   there is a clean place to add it; skip it if not.
5. **Collision.** The stones collide from the moment they are above
   ground, moving with the mesh, and the standing gate collides like any
   placed kit piece. Flying through the opening scores the existing
   "thread" move with no new scoring code (it comes from clearance rays,
   `scripts/endless/near_miss.gd:497`); check that it does.
6. **Leaving.** When the plane is far past and the gate is off screen it
   sinks or is freed. A handful of gates alive at most. No hitch when one
   builds: load kit pieces ahead of need, and measure the build frame.
7. **Ghost lines and rivals.** A ghost line may have been flown through a
   gate. This round only has to not break them: say in the handoff what a
   replayed line sees, and leave making it exact for later.

## Proof

- `python tools/smoke.py studies/endless_flight.tscn -- --no-title --world=nahanni --eruptions` passes, and the same without `--eruptions`.
- A throwaway drive through the real play loop (`tools/drive.py`,
  `scratch/`): fly low toward a site, see it wake, rise in time, collide,
  score a thread through the opening, and sink behind. Medium weight.
- Rendered stills or a short capture of one eruption from the chase
  camera: before, mid-rise, standing, flying through. Look at them and fix
  what reads wrong (pieces popping in, dust too thin or blobby, gate too
  small, floating or buried bases on a slope).
- Hand-flyable: the drive passes through with the line wobbled a few
  metres either side, not on one exact line.
- No committed tests (prototype round). List any existing test this
  breaks.

## Handoff

`docs/design/endless-flight/handoff-erupting-ruins.md`: what's built, the
launch command, the knobs (cell size, trigger distance, rise time), what
is stood in, what a ghost line sees, any tool the harness lacked.

## Notes for the builder

- Fresh worktree: the kernels are already copied in. If the import looks
  incomplete, run `python tools/godot.py` import per tools/README.md.
- Archive: an older build raised a hall out of the cloud sea in chunks,
  easing to a stop and settling, with a burst puff as each chunk broke
  through (`git show archive/before-the-cut:scripts/hall_rise.gd`, timing
  in `scripts/hall_rise_plan.gd:60`). The files are gone from the working
  tree. Borrow its staggering and easing only if it saves time.
- Don't write pitch or taste language into code or docs.
