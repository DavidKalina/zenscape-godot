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
