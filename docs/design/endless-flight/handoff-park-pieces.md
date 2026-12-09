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
