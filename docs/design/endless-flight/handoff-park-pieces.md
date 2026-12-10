# Handoff: park pieces (loop `park-pieces`)

Branch `iter/park-pieces` (worktree `../zenscape-park-pieces`), merge commit
33b64466. Three greybox pieces, each flown on its own. None is in the
Nahanni map. Not merged to main.

## Fly them

From the worktree:

| Piece | Launcher | Start |
|---|---|---|
| Dome | `./run-piece-dome.command` | south-east, 120 m up, heading north along the sheared face |
| Towers | `./run-piece-towers.command` | south, looking up the main lane |
| Hogback | `./run-piece-hogback.command` | face side, pointed at the notch, ground gap to the left |

R resets. `--at=x,z --alt=m --heading=deg` move the start.

## Retune

All sizes are constants at the top of each piece file.

- `scripts/pieces/dome.gd`: dome and shoulder sizes, face, talus, shells.
- `scripts/pieces/towers.gd`: `TOWERS`, one row per tower (17 commented
  columns, lettered A-N), `MAIN_LANE`.
- `scripts/pieces/hogback.gd`: `SLABS`, one row per slab (8 columns), slope
  angles, notch settings, `NOTCH_CLEAR`.

Each has `rise(x, z)` and `reach()` for the stamper
(`scripts/endless/land_pieces.gd`) and `tint(x, z)` for its pale granite.
The map's paint cannot use `tint` yet.

## Checked

- Smoke on the merge: all three studies pass.
- Per lane, a scripted pilot through the real play loop: stopped at a rock
  face; dome face pass; towers main lane (114 m at its narrowest) and tight
  gap (27.5 m); hogback ground gap (150 m) and notch (75 m wide at 66 m up).
- `rise` per call: dome 1.4 µs, hogback 2.3 µs on the slabs, towers 2.9 µs.

Not checked: flown by hand; any of them at the map's grid; frame rate.

## Looks wrong

- Dome: round and plain from the side away from the face; the shells and
  saddle are faint; broad vertical flutes on the face.
- Towers: faint vertical streaks near the foot of sheer walls; the tight
  gap is short (about 30 m long); dark crack at the foot of two towers; the
  cluster is about 770 by 890 m, not 900 by 600.
- Hogback: from the face side the slabs read as craggy peaks, not leaning
  plates; the notch floor sits on a pale flat-topped shelf; one apron's
  grass and scree are blotchy.
- The plane collides as a single point, so wingtips are not checked in any
  gap.

## Open

- Placing the pieces in the Nahanni map (the stamper takes one row each).
- A way for a piece to tint its own rock in the map.

## Round 2: the natural pass (merge efb9f9c9)

All three pieces reworked on their lanes and merged; smoke passes for all
three on the merge. Launchers and starts as above (the hogback starts
pointed at its notch).

- **Dome:** a second bulge, four exfoliation shells with broken edges and
  two arch scars, a diagonal gully with trees, a wooded saddle; on the
  face, three diagonal ledges, one large arch and water streaks in place
  of the flutes; talus, fallen blocks, rolling meadow, trees in groves.
- **Towers:** two shared joint directions, ledges and tiers, fused
  columns, broken tops, one fallen tower (a stump and a line of blocks),
  blocks and scree at the feet, four low ribs.
- **Hogback:** every slab on shared tilted beds with ledges and bands, a
  V-shaped notch (floor about 24 m), clean aprons, front ribs, talus,
  boulders, gully tree stringers.

| | `rise` on the rock | Land build |
|---|---|---|
| Dome | 4.2 µs | 2.9 s |
| Towers | 4.1 µs | 1.4 s |
| Hogback | 3.2 µs | 1.9 s |

Passes, re-measured by scripted pilot: dome face pass clear (45 m out at
110 m up: 78 m least clearance, was 88 m); towers main lane 112.5 m, tight
slot 28.5 m, G-H and B-H medium lanes moved by about 15% and 11%; hogback
ground gap 82 m to each side, notch 35 m to the side at 64 m up.

Looks wrong after round 2:
- Dome: ledges shade as saw-tooth slits close up; the arch is a set-back
  wall over a slab, not a recess; broad slabs between features are smooth;
  meadow near the start is bare.
- Towers: wall faces between ledges are smooth sheets with fine grooves;
  granite washes out near white in sun, so streaks barely show.
- Hogback: front ribs read as brown mounds from far off; bands saw-tooth
  faintly on the steepest faces; the notch shows meadow, not sky, from the
  start.

The dome's `rise` now includes its fallen blocks (a cache from a fixed
seed) and its `reach` grew. These costs are about twice round 1's; the
scarp at 1.9 µs made its map chunks build in 19 ms, so expect the map
integration to need a cheaper path (baking each piece to a height grid).

## Rounds 3 to 6: in the Nahanni map (branch `iter/park-pieces`, not on main)

The towers, hogback and dome are rows in `scripts/endless/world/profiles/nahanni.gd`
(`pieces`), stamped by `scripts/endless/land_pieces.gd`. The fin ridge and
scarp are LandField `vale_fins` / `vale_scarps`, not rows.

### Fly them

`run-nahanni-towers.command`, `run-nahanni-hogback.command`,
`run-nahanni-dome.command` (and `.cmd`). Each starts at 15 m on the piece's
line.

| Piece | Row | Lines (world x,z) |
|---|---|---|
| Towers | (630,1010) heading 180 | Main (480,1620) to (650,-190); slot down x 539, exit on an 80 m turn to (459,870); west cross (230,870) to (650,860); east loop by (950,680), (950,310); close leg (539,790) to x 564, straight to (564,1300), 17 m from tower A's east face |
| Hogback | (330,-600) heading 174.3 | From (-200,-860) along the bench to the gap (441,-615), back west by (250,-422); east branch round (815,-705), (825,-625) |
| Dome | (2063,-2995) heading 20 | From (2500,-3420): face leg to (2227,-2647), mouth, south foot, back valley, crest, north leg to (2402,-3321); branch through the Lake aqueduct arch at (2428,-2793) |

Every line is meant to be flown at 5 to 20 m over grass, sand or water
(spec, Round 4).

### What a piece can do

- `rise(x,z)`: baked to a 1 m world grid on worker threads, cached in
  `user://piece_bake/` (key: piece text, preloads, placement). Negative rise
  is allowed (the towers level their lane floors with it, `grade()`).
- `level(x,z)` and `level_reach()`: pull the finished ground (map plus rises)
  toward a height by a weight, for ground the piece does not lift. The dome
  uses it on the back valley, crest and north leg (`LEVEL_LINE`) and to sink
  three mounds by the aqueduct (`LEVEL_SPOTS`). First run after an edit
  samples it on the main thread during load (122 ms for the dome).
- Paint: `ground(x,z) -> Color(stone, scree, soil)`, `shade(x,z)`,
  `const STONE`. On a piece's lifted ground the piece's paint decides what is
  rock; ground steeper than n.y 0.66 is always rock. Scree draws as separate
  stones at three sizes on grit.
- Trees: `trees()` (kept where the piece lifts over 1 m or tagged `own`),
  `tree_keepouts()` for the lines.

### Checked (round 6 merge, 2d6599fc)

- `tools/smoke.py studies/endless_flight.tscn -- --world=nahanni --no-title --at=<start> --alt=15`
  passes at the three starts; the three `studies/piece_*.tscn` pass.
- Driven flights through the play loop (throwaway, in the lane worktrees'
  `scratch/`): towers lines clear every wall by 17 m or more, 0 crashes; dome
  circuit 0 crashes, rock under the line 5% (was 14%).
- Stills from the plane's height: `captures/shots/look/r6_*.png` in the loop
  worktree, `rock_*.png` in `zenscape-park-stamp`, `ground2_*.png` in
  `zenscape-park-dome`, `r6_*.png` in `zenscape-park-towers`.
- The native kernels must be current (v11) or Nahanni's land grows in
  GDScript at about 3 s a chunk; rebuild with `tools/build_native_kernels.py`.

### Looks wrong or open

- Frame cost at the dome: about 0.5 ms a frame of main-thread script time,
  from roughly 250 height queries a frame at 2 µs extra each inside a piece's
  area (camera clearance, sight march, near-ground parts). Needs fewer
  queries there or a native height path that adds piece heights. GPU cost not
  measured.
- Hogback: the map's grass paint on its steep back slopes draws swirled,
  contour-like patterns; its layers are level in the shader (the tilt shows
  only in the larger `shade()` bands).
- Dome: the face reads tan in morning light from the south foot; soil patches
  on the granite above the back valley smear close up; the talus beside the
  face leg is the remaining rock under the line (clearance 4.7 m there); a
  sand spit and a shoal stand where the arch branch's west end lands.
- Towers: tower A's full-height face is about 50 m long, so the close pass is
  short; the close leg crosses a creek arm; the west cross's west end drops
  off the river bank; a tree stands within 11 m of the main lane's south
  run-in.
- Shaded scree stones pick up a slight blue close up.
- Two `tools/shot.py` runs aborted at startup (exit -6) and passed on a
  rerun; not reproduced.
- `tools/shot.py` flies about 140 m during its settle: start a still that far
  back along the heading.
- Not started: lakes, the forest temple kit, composing the pieces into a
  story.

## Round 7 (merge fbfb4ef9 and the bed offset commit after it)

### Built

- Towers: five fins (86 to 122 m) in line with tower A give about 270 m of
  wall 14 to 19 m off the close leg (z 890 to 1160 on x 564). A TOWERS
  column 17 (`face`, degrees) gives a fin one pair of unturned faces. The
  west cross turns north before the river and loops round tower E back into
  the slot ((459,870), up x 379 to z 620, round (459,540), (539,620)). `WAYS`
  keeps trees off the run-ons; nearest tree to any line 26 m.
- Dome: the bay's dig runs on east and eases out (`DIG_EAST`), so the arch
  branch is over open water; the aqueduct's west landing is a low islet
  (`AQUEDUCT_ISLET_DIG`); `STRAND` levels a strip of shallow water under the
  face leg; soil eases out on steep ground (`SOIL_STEEP`). Circuit: rock
  under the line 2%, least clearance 9.1 m, 0 crashes.
- Paint: no height shear on a piece's grass (the swirls on the hogback); a
  cool stone holds off 0.4 of the sun's colour on its sunlit side
  (`PIECE_COLD`: the dome reads grey in morning sun); a piece's
  `bed_offset(x,z)` goes to the shader in CUSTOM1.y so thin layers dip with
  the beds (the hogback).
- Height queries: `LandPieces.lift()` and one box round all pieces
  (`box_all`), called inline from `land_field.gd`. A query inside a piece
  costs 0.7 to 0.9 µs (was 1.4 to 1.7); heights byte-identical on 11,400
  points.

### Open after round 7

- Frame cost: not proven within 0.1 ms. About 50 height calls a frame on a
  low pass, not 250. The likely remaining gap is unmeasured: inside a
  piece's box the native land, grass and tree builders are off, so those
  chunks build in GDScript on worker threads. The fix described: give the
  native land field the baked rise (1 m) and level (4 m) grids.
- Shaded scree stones read navy close up; cause not found (ruled out: haze,
  reflections, sky fill, rim light, the scree's cool tint). Attempt in
  `zenscape-park-stamp/scratch/task4_attempt.diff`.
- Dome: large soft blurred shapes on the face close up; slate-blue with
  bright streaks in evening shade; a flat bar at the waterline at the
  strand's north end; the soil fix and the islet are not confirmed by a
  close still; 2% rock left on the south foot and in the back valley.
- Towers: fins Q1 to Q3 are in tower B's shadow in the morning; the new
  faces are plain close up (96 outline bins per fin); the close leg crosses
  a pond of the map's at (550..580, 920..940); the final layout was not
  flown as one run after P1 and P2 moved.
- Hogback: the tilt shows on the slab ends; the long faces stay near level.
  `bed_offset` is one script call per piece vertex at chunk build; its cost
  is not measured.
- Evening light and the towers/hogback after the cool-stone change: checked
  on the dome only.

## Round 8: ground to fly on the rock

The user flew round 7: towers and hogback boxy, walls flown beside with no
ground on them to fly over; the dome blobby and off-colour. Lanes
`towers4`, `hogback3`, `hogback4`, `paint3`, all merged.

**Built**

- The dome is out of the map (row and launchers removed). `dome.gd` and
  `studies/piece_dome.tscn` stay, unused by the map.
- Towers (`towers.gd`): lobed plans with bays, leaning tops; seven
  grass-floored splits (the fin wall is P1 | P2 | A | Q1 | Q2+Q3, E cut
  diagonally, B and C each cut in two); a shelf element (`TERRACES`,
  `shave`) with three shelf lines: round G (15 m then 40 m), the fin shelf
  beside the close leg (18 m, hopping the splits to 31 m and back to 18 m),
  and B (24 to 28 m); a columned, slotted wall shape (`_wall_cap`) on cut
  walls and above benches; low steep faces paint as stone, not scree.
- Hogback (`hogback.gd`): four unequal segments, three grass gaps (A about
  103 m at (441,-615), B 61 m at (159,-592), C 47 m at (-32,-602)); three
  grass benches per face with ramps and a minimum tread width; jointed
  blocks and ledges on the walls; a flat-floored notch (world x about 300)
  with stepped, grass-ledged walls, its back floor about 7 degrees, letting
  out onto the low bench; back slopes near the lines terraced; gap A's
  tree-free lane bent east clear of the cracked chamber.
- Shader: the sun hold on piece stone now scales only the sun's direct
  light (`piece_sun`), and piece stone holds off 0.7 of the dusk shade lean
  in its sky fill (`piece_shade`). Shaded stone at evening is a dark cool
  grey.

**Checked**

- Smoke on the merged branch at the towers, the hogback and the old dome
  site: PASS.
- Towers: 16 driven lines at 10 m, 0 crashes (lane's driver). Fin shelf
  least 8.7 m over ground, B shelf 8.1 m.
- Hogback: five driven lines at 10 m with start flags applied, 0 crashes,
  using a climb-rate hold the lane wrote and tuned for these lines. Earlier
  hogback passes had their alt and heading flags dropped by the shell.
- Crest spikes: cause proved in `crest()` (the long side's end cut, the
  height-stepped short side); 280 spike cells on a 1 m grid gone.
- Rim notches on tower cut walls: cause proved (the column groove); fixed.
- Stills: `captures/shots/look/` in each lane worktree (`t4_` to `t7_`,
  `hb3_` to `hb8_`, `p3_`), and `r8_*` in the loop worktree.

**Open**

- Steep piece faces within about 25 m of the eye draw pale and flat-lit.
  Cause not found; specular, the scree far average, the far paint, the carve
  shade and `ROCK_EASE` are ruled out (lane paint3's commit has the leads).
- Towers: the west line's nearest wall fell from 15 m to 5 m at about
  (549,868), near the fin shelf's end (cause guessed, not proved); no still
  shows the C split; some column tops come to thin points; thin teeth on
  near-vertical rims come from the 1 m grid.
- Hogback: the plane dips to 3.6 m at the notch lip and 4.4 m past the
  notch exit on the driven lines; the notch's upper east wall and gap C's
  east face are still plain.
- Midday not shot after the shader change. Nothing flown by hand.
- Frame cost near pieces: as round 7 left it.
