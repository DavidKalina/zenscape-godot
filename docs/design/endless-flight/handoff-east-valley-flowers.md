# East valley flower fields (Nahanni)

Placed flower fields: wide fields of one existing flower kind, laid along a
spine, that override the hashed drifts. Two on `--world=nahanni`, both in the
east valley: magenta cosmos on the river's north bank at the mouth (from the
main valley's edge at about 420,-520 into the narrowing at 1060,-730), and
lupine on the east bank of the open reach below the bend (2150,-2150 down to
the lake shore at 2620,-2560).

## What changed

- `scripts/endless/world/profiles/nahanni.gd`: `FLOWER_FIELDS` table and
  `flora["flower_fields"]` (flora area only; nothing in the land, rock, trees
  or megaliths).
- `scripts/endless/endless_patch.gd`: `bloom()` keeps its drift rule, then
  `_field()` puts the fields over it at the drift's warped point (the 30 m warp
  rags the edges). `field_rows` turns the profile rows into pieces,
  `set_fields` stores them and their box.
- `native/terrain_kernels/grass_cell.h`: the same rule in `Patch::bloom` /
  `Patch::field`, config `bloom_fields` (the pieces) and `field_more`, and a
  bound `bloom_check(x, z)` for parity checks. Optional extra flower tries in
  cells over a field (`field_more`, sown after the normal tries, so no other
  cell's flowers change); off by default.
- `shaders/endless_patch.gdshaderinc`: `ep_bloom_field` (ep_bloom plus the
  field weight), with the field loop behind `#ifdef EP_FLOWER_FIELDS` so
  other includers get no new uniforms. `shaders/endless_ground.gdshader`
  defines it, and holds a field's colour under and past its drawn flowers and
  from up high (`FIELD_SOLID`, `FIELD_HIGH`, `FIELD_WASH`, `FIELD_UNDER`);
  drifts paint as before.
- `scripts/endless/endless_grass.gd`: reads the flora rows, `--flower-fields=`
  and `--flower-field-more=`, sends the pieces to the native config and the
  ground's uniforms (`_field_uniforms`; the dry-land copy syncs them on its
  own), `NATIVE_VERSION` 7, and a warning when the kernels are older than 7.

Pollen (`flower_pollen.gd`) and petals (`endless_motes.gd`) call
`Patch.bloom`, so they see the fields with no change of their own.

## Flags

- `--flower-fields=0`: no fields (drifts as before).
- `--flower-field-more=X`: extra tries in field cells, X times BLOOM_TRIES
  (default 0).
- The fields need the drifts on: `--no-drifts`, `--flower-drifts=0` and
  `--no-flowers` turn them off too.

## Row format

```gdscript
{"spine":[Vector3(x, z, half_width), ...], "kind":"magenta", "heart":1.3, "feather":45.0}
```

Each span of the spine is a tapered band, full inside half-width less
feather, fading to nothing at the half-width. The weight is `heart` at the
spine down to 0.65 of it at the edge, thinned to 0.7 where the drifts' clumps
are thinnest. Kinds: buttercup, daisy, poppy, lupine, pink, magenta,
dandelion (`EndlessPatch.FIELD_KINDS`). At most 16 spans across all fields
(the shader's arrays). A heart over 1 makes the field win over every drift.

## Native version

`ZenScapeGrass::version()` 6 to 7 in `native/terrain_kernels/grass_cell.h`
(and `NATIVE_VERSION` 7 in `endless_grass.gd`). This is the grass class, not
the land field: if the rockslide lane bumps `land_field.h`'s own version the
two don't collide. If it also bumps ZenScapeGrass, take the higher number in
both places. DLLs were rebuilt in this worktree only; main's `bin/` needs a
rebuild after the merge (an old v6 DLL paints the fields but grows no field
flowers, with a warning).

## Cost

Measured held still, 1440x900 at 3D scale 0.75, 16:30 (`scratch/field_views.gd`,
GPU ms, fields on / off):

- From 300 m up and from 70 m up: no change (4.8 / 4.8, 7.8 / 8.2, 9.5 / 9.3).
- Skimming inside a field at 3-12 m: about +3.5 to +4.5 ms (mouth 12.8 vs
  8.3-9.1, reach 12.1 vs 7.9-9.4). The flowers drawn go from about 14-19k to
  about 65-105k: the field keeps nearly every flower try (3.4 a square
  metre), as a drift's heart does, over the whole field.
- With `--flower-field-more=0.6` it was about 3 ms more again and looked the
  same in stills, so it is off.
- The shader test is a box check, then up to 6 segment distances, only in the
  flower branch.

The numbers moved about 1 ms between identical runs.

## Proof

- Smoke: `python tools/smoke.py studies/endless_flight.tscn -- --world=nahanni`
  passes, 0 errors.
- Parity (`scratch/bloom_parity.gd`): GDScript `Patch.bloom` vs native
  `bloom_check`, 60,000 points inside, at the edge of, near and far from the
  fields: identical weight and kind at every point.
- Stills, fields on and off (`scratch/fv/*_final_on.png`, `*_final_off.png`,
  side by side in `scratch/fv/sheet_on_off.png`):
  each field from 300 m, the reach from 70 m, each skimmed, the mouth from
  the main valley, and two low views over the fields at 12 m.

## Tests

No committed test reads these. `test_ground_look.gd` fails on
"reference_surface adds no varyings: 16 declarations"; that is in
reference_surface.gdshader, which this round doesn't touch.

## Not verified

- Pollen: wisps spawned at the held views looking over a field from 12 m
  (15-16 in 6 s with the fields, 13 and 5 without), but they are too small to
  pick out in the stills, and nothing checked which spot each came from. They
  read the same `Patch.bloom` that matches the C++.
- Shader parity is by construction (the same lines), not by a check; the
  stills show the paint and the flowers in the same places.
- The lupine field's drawn flowers read greener than its paint beyond them
  (thin spikes); a lilac wash under them softens the seam, still visible at
  70 m up.
- Not flown by hand, and no frame log from a real flight.
- The GDScript fallback grower (no native kernels) has the field rule but not
  the extra tries.
- Mac kernels not built.
