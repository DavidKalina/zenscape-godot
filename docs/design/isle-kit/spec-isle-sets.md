# Spec: set pieces from the baked isle kit (loop `isle-sets`)

## Why

The user flew the baked isle kit on Nahanni (`--world=nahanni`) and the new
west gorge and loved both. Their ask, in their words: extend the kit to
build "abandoned structures", "real set pieces", pieces composed together
"to create cool things to see as you're flying around them". The ridge
arches you fly through (`nahanni/isle_wedge`) "wasn't bad, but I feel like
they're just kind of thrown on there". In the gorge: ruins, "columns that
kind of like cross the sides of the canyon walls or like stretch from one
side to the other and diagonal, something that keeps you on your toes as
you're flying". "Maybe adding some of the flags from the peak on the
wilderness could be pretty cool."

Background: `spec-isle-kit-bake.md`, `handoff-isle-kit-bake.md` (the bake
pipeline, budgets, timing method), `docs/design/endless-flight/
handoff-nahanni-ruins.md`, `handoff-nahanni-gorge.md`.

## What done looks like

More baked pieces in `assets/models/isle_kit/`, and two composed sites on
Nahanni the user can fly: ruins threaded through the gorge, and the ridge
site rebuilt as one designed ruin. Each site reads as one abandoned
structure with a reason for its shape, has at least one flight line
through it that a hand can fly, and keeps the gorge's and ridge's existing
lines flyable. The user judges by stills and by flying.

## Rules for every task

- The look is the baked isle kit's: rough dark cracked blockwork, ragged
  broken tops, pointed arches, thick ivy. New pieces come from the code kit
  (`scripts/ruin_kit.gd`, `scripts/ruin_kit_aqueduct.gd`), existing or
  newly written there in the same style, and go through the same bake
  (`python tools/isle_kit.py <piece> ...`, `tools/isle_kit/export.gd`,
  `art/blender/isle_kit/isle_kit_bake.py`, loader `scripts/isle_kit.gd`),
  with near and far models, ivy cards and collision hulls. No temple kit.
- Budgets per piece follow the bake spec's scale: about 5,000 triangles
  near for a span-sized piece, 1,200 far; say the count for each piece.
- A site is composed, not scattered: decide what the structure was (a
  bridge line, a gatehouse, a cloister, a stair to a chapel), lay it out
  whole, then break it. Variety along a flight: a gap to thread, something
  to duck, something to bank round.
- Anything in a flight path is hand-flyable: gaps at least 14 m wide and
  10 m high where the line threads them at medium weight, with and without
  Boost, proved with offsets (±3 m) and wobble through the real play loop
  (drivers in `scratch/isle_ruin/`), not one exact autopilot line. A way
  round or over every obstacle; nothing forces a crash.
- Do not change the land maths, `native/terrain_kernels/`, `gorge.gd`'s
  shape or the ghost lines. Sites are rows in
  `scripts/endless/world/nahanni/placed.gd` built by
  `scripts/endless/kinds/isle_ruin.gd` (extend it, or add a kind beside it
  if a site needs free placement in 3D, such as a column wedged between
  walls at an angle).
- Each new site sits behind a flag so the user can A/B it (name it in the
  commit), on by default.
- Frame time: rendered, settled (`--settle=4000` in
  `scratch/isle_ruin/fly_t.gd`), twice each against the site off. Report
  triangles and build time per site.
- Smoke check: `python tools/smoke.py studies/endless_flight.tscn -- --world=nahanni`.
- Stills at 07:00 and 16:30: from the air, mid, and along the flight line.
  Look at them and iterate before committing.

## Lanes (in parallel, one agent each, own worktree)

- **Lane `pieces-bake`**: bake the code kit's pieces that are not baked
  yet and would serve a composed ruin: `wall`, `rose_gable`, `stairs`,
  `grand_stair`, `turret`, `vault`, `floor` (skip `tomb_chest`,
  `stone_circle`). Variants where the piece repeats in a site (wall: three;
  the rest: one or two). One sheet per piece, code beside baked.
- **Lane `pieces-span`**: new pieces for crossing a gap, written in the
  code kit's style and then baked: a long column or pier that can lie
  wedged between two walls level or on a diagonal (two or three lengths,
  about 25, 35 and 50 m, whole and snapped), a narrow bridge deck on one
  pointed arch (whole, and broken with a gap), a wall-foot or corbel block
  that seats a column's end against a cliff, and a hanging broken arch
  stub that juts from a wall. Each must look right at any roll and pitch
  (ivy hangs down in world space; say how you handle that for tilted
  placement, e.g. bake level and tilted variants or rotate only about the
  long axis).

Both lanes: keep code in new files where possible; edits to the shared
lists (`tools/isle_kit.py` piece choices, `tools/isle_kit/export.gd`
`build()` and lists, `scripts/isle_kit.gd`) small and additive; commit as
`ITER(isle-sets): lane <name>: <task>` with **Notes for merge**.

## The trunk (in order, after the lanes merge)

1. **The gorge.** Ruins threaded through the west gorge
   (HEAD (-440,-570) to MOUTH (-1240,-1520), pinches of 30 to 35 m, walls
   100 to 135 m): columns and bridge remains crossing between the walls at
   different heights and angles, a broken bridge at one of the open
   reaches, stubs and stairs clinging to the walls, denser toward one
   climax and never a wall of stone. Measure the real wall positions in
   game before placing (the land warps; do not trust table arithmetic).
   **The user's word on this, 2026-12-05: "Make the gorge tighter and
   meaner."** So in the gorge the general gap rule does not hold: threaded
   gaps go down to about 9 m wide and 7 m high (measure the plane's span
   and say the margin left), obstacles come in quick succession through
   the pinches (over one, under the next, bank through a diagonal), some
   sit at river height and some force a choice late, and there need not be
   an easy way round each one. What still holds: a line exists through the
   whole gorge that a hand can fly at medium weight with and without
   Boost, proved with offsets (±1.5 m) and wobble; climbing out over the
   rim is always possible; nothing is a blind wall straight after a bend
   with no time to react at full speed (say the sight time before each
   obstacle, at least about 1.2 s with Boost).
   The handoff's old gorge lines need not survive; replace them.
   **The user's verdict on the first gorge build (37 pieces, flown
   2026-12-05): "It was a good start. But not enough. Still felt empty,
   and too many of the set pieces were too close to the ground."** So,
   round 2 of the gorge: fill the height. The walls are 100 to 135 m; the
   first build sat almost everything 3 to 22 m over the floor. Put the
   bulk of the structure between about 20 and 80 m over the floor, in
   tiers: struts and bridges at two or three levels above one another,
   aqueduct and two-tier spans crossing wall to wall high up, galleries of
   wall, vault and arch pieces on the cliffs with stairs and turrets
   joining the levels, stubs and hanging remains on the walls between
   crossings, so there is always stone ahead, above and beside the plane
   and the open reach is no longer bare. Aim for about three times the
   pieces (100 to 130), with a few low pieces kept as the bottom tier.
   Several lines at different heights should each meet something to
   thread every few seconds; prove a low, a middle and a high line. **The loop pauses here for the
   user's verdict.**
   **The user's verdict on round 2 (176 pieces, flown 2026-12-05): "Not
   bad. Feels a bit messy. Some stuff clipping in the walls. Too cluttered
   overall. Just lacks story telling idk."** Agreed plan, round 3 ("Yes,
   five beats"): one road down the gorge from a gate to a chapel, told in
   five beats with 150 to 250 m of bare gorge between them, about 50 to 60
   pieces in all.
   1. The gate, at the head by the fall: one tall gate arch with a turret
      on each wall; the plane enters the gorge through it.
   2. The aqueduct, in the first open stretch: one two-storey viaduct,
      mostly whole (the round 2 crossing V4 read well), threaded high or
      low.
   3. The collapse, in the tight pinch: the mean stretch. Five or six
      struts where the road's gallery fell, stepping down in one clear
      diagonal sequence so the line can be read before it is flown; tight
      gaps stay here.
   4. The broken bridge, in the open reach: one great bridge with its
      middle gone and its fallen deck lying in the river below.
   5. The chapel, at the mouth: a rose-window gable and vault on a
      terrace, the place the road led; flown past or through.
   Gone: the cliff galleries, corbels, stubs and stacked extras. A piece
   meets the wall only at an abutment or a seat block; measure every piece
   against the land and move or drop any that cuts into rock elsewhere or
   floats. Flags (task 3) belong at the gate and the chapel.
2. **The ridge.** Rebuild `nahanni/isle_wedge` (91.6, 797.8) as one
   composed ruin using the wider kit, with the fly-through kept and made
   the point of the design. Old layout behind a flag. **Pause for the
   user's verdict.**
3. **Flags.** Strings and poles of the Peak's flags
   (`scripts/endless/peak_flags.gd`, `peak_flag_sites.gd`,
   `shaders/peak_flags.gdshader`) on the two new sites where they mark a
   line or a gap, sparingly. Behind a flag.

## The cap

The skill's default.
