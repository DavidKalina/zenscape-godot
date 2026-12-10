# Spec: park pieces (loop `park-pieces`)

Three new greybox land pieces, each a standalone scene the user launches and
flies, in the same form as the fin ridge (`scripts/pieces/fin_ridge.gd`,
`studies/piece_fin_ridge.tscn`). The user judges each by flying it. Placing
them in the Nahanni map is NOT part of this loop; it comes after the user
has flown them.

## Lanes (all at once, one agent each, no trunk)

| Lane | Branch | Piece file | Study | Launcher |
|---|---|---|---|---|
| dome | `lane/dome` | `scripts/pieces/dome.gd` | `studies/piece_dome.tscn/.gd` | `run-piece-dome.command/.cmd` |
| towers | `lane/towers` | `scripts/pieces/towers.gd` | `studies/piece_towers.tscn/.gd` | `run-piece-towers.command/.cmd` |
| hogback | `lane/hogback` | `scripts/pieces/hogback.gd` | `studies/piece_hogback.tscn/.gd` | `run-piece-hogback.command/.cmd` |

Each lane adds new files only. No lane edits a shared file, another lane's
files, the stamper (`scripts/endless/land_pieces.gd`), the Nahanni profile,
or any C++.

## What every piece must be

- **One piece file** of static functions of local (x, z) only, no scene
  state, the piece centred on its own origin, every size a named constant
  at the top (one edit retunes it). It provides at least:
  - `height(x, z)`: the study's land (the piece on the study's own ground).
  - `rise(x, z)`: the piece alone, as height over whatever ground it is
    stamped on, eased to 0 at its foot. `reach()`: its footprint as a Rect2.
    These are the stamper's contract; match the signatures in
    `fin_ridge.gd`. `rise` must be cheap: time it and report microseconds
    per call (the scarp's 1.9 µs made its map chunks build in 19 ms).
  - `is_rock(x, z)` or `rock(x, z)`: bare rock vs grass.
  - `tint(x, z)`: 0..1, how much of the surface is the piece's own pale
    granite (the study paints with it; the map cannot use it yet).
- **A study scene** copied in form from `studies/piece_fin_ridge.gd` (land
  mesh, collision, greybox trees, the flyable plane, R to reset, `--at=`,
  `--alt=`, `--heading=`). Cliffs use the diagonal cell split from
  `studies/piece_scarp.gd` (`SPLIT_GAP`) so edges are not saw-toothed. The
  land builds in about 2 s or less.
- **Setting:** open meadow around the piece with scattered greybox trees,
  enough ground on every side to approach it, circle it and leave. Flat
  greybox colours: grass green, rock grey-brown, the piece's granite pale.
- **No overhangs** (it is a height field). No arches or bridges.
- **Start:** the plane in the air, a few hundred metres out, pointed at the
  piece's best approach.

## The pieces

Sizes are first guesses the user will change after flying.

### Dome
A granite dome standing alone in a meadow.
- A smooth rounded mass, about 800 by 600 m at the base and 320 m tall,
  not a hemisphere: longer than wide, its high point off-centre.
- One side sheared off into a single near-vertical face, about 250 m tall
  and slightly curved in plan, with a talus apron at its foot. Flying along
  the face is the main pass.
- The other sides are smooth slabs that steepen toward the ground, with two
  or three faint concentric shells (low steps a few metres high) around
  them.
- A bald top about 80 m across, flat enough to land on.
- A smaller shoulder dome, about a third of the height, joined to it by a
  saddle on the side away from the face.
- Bare pale granite everywhere above the lower slopes; grass and a few
  trees only on the saddle, the lowest slopes and the talus.

### Towers
A cluster of granite towers in open ground, with lanes to fly between them.
- Nine to twelve pillars over about 900 by 600 m of meadow. Heights 80 to
  220 m, bases 40 to 90 m across, slightly tapered, near-vertical sides,
  tops flat or rounded with a few trees. No two the same; not on a grid.
- The lanes are the point. One wide main lane straight through the cluster
  (about 120 m between walls), two or three medium lanes (about 70 m) that
  bend, and one tight gap. Measure the plane's wingspan and make the tight
  gap about three wingspans wide. The lanes are level meadow at ground
  height.
- Two of the pillars are joined by a low rock wall (a saddle about a third
  of their height) to fly over rather than through.
- The tallest pillar stands near the middle and is visible from every
  approach.
- Vertical jointing on the walls (shallow vertical grooves), pale granite.

### Hogback
A small range of tilted slabs that divides open ground in two, with gaps
through it.
- About 1.8 km long, gently curved in plan, made of six to eight tilted
  slabs standing in a row and overlapping at their ends. Each slab is 250
  to 400 m long and 120 to 200 m tall.
- Every slab has the same lean: on one side of the range a long back slope
  of about 30 to 35 degrees, grass with trees; on the other a steep bare
  rock face of about 65 to 75 degrees. Each slab's crest rises to a point
  toward one end, so the range's skyline is a row of teeth of different
  heights, not a wall.
- Two ways through: a gap at ground level about 150 m wide between two
  slabs, and a higher notch about 60 m wide in a saddle roughly half-way up.
- Open meadow on both sides, so the range is met from either side.
- Rock faces pale; back slopes grass.

## Proof, per lane (prototype rules, AGENTS.md)

- Headless import and `tools/smoke.py` on the lane's study: PASS.
- Rendered stills the agent opens, judges and iterates on (`tools/shot.py`
  or a drive script): top-down, the start view, a low view of the main pass
  (the dome's face; down the towers' main lane; through the hogback's gap),
  and a side view that shows the profile. Windowed runs: one at a time,
  short, watchdog-quit, `-- --no-title`; other lanes are capturing too.
- A throwaway driver through the real play loop (`scratch/`, uncommitted):
  the plane spawns and flies; flown level into rock it is stopped at the
  face; it flies the main pass without touching (dome: along the face;
  towers: the main lane and the tight gap; hogback: the ground gap and the
  notch).
- No committed tests, no sweeps, no full suite.

## Done

Three lane commits on their branches, merged into `iter/park-pieces`, all
three smoke checks passing on the merge, and a short handoff beside this
spec: the launch commands, the constants to retune, and what looks wrong.

## Round 2: the natural pass (spec change)

The user flew round 1's stills and wants every piece to look more natural:
the greybox reads too plain and too regular. One more lane iteration per
piece, on the same lane branches, each changing only its own files.

### What "natural" means here (all three)

Structured geology, not random lumps. Adding noise everywhere turns a
shape into mush and is the failure to avoid. Each change below is a named
feature with a cause (rock breaks along joints, debris collects at the
foot, water runs down the same lines, trees grow where soil gathers).

- **Break the regularity that gives the shape away as made.** No repeated
  spacing, no equal sizes, no mirror symmetry, no perfectly straight or
  perfectly circular line longer than about 50 m. Outlines and crests
  wander at two or three scales (hundreds of metres, tens, a few).
- **Joints:** cracks, corners and ledges follow two or three shared
  directions across the whole piece, at uneven spacing, a few bold ones
  rather than many even ones.
- **The foot:** rock does not meet meadow at a clean line. Talus cones
  under gullies and broken faces, scattered fallen boulders (as land
  bumps from 3 to 15 m, thinning with distance), grass running up into the
  scree in tongues.
- **The ground:** the meadow rolls gently (a few metres over hundreds),
  rises a little toward the piece, and has one or two low rock outcrops
  away from it. Keep every flown pass open.
- **Trees:** in groves and stringers where soil would gather (ledges,
  gullies, the foot, saddles), with open meadow between, not an even
  scatter. Mixed sizes.
- **Surface in the study:** modest colour variation from the piece file,
  as pure functions: dark vertical water streaks below ledges and lips, a
  second granite tone, lighter fresh rock where a slab has broken away,
  grass tone varying with slope and height. Still greybox: no textures.

### Per piece

- **Dome:** the side away from the face is a plain mound: give it
  exfoliation shells with real relief (overlapping curved slabs 5 to 15 m
  thick with broken edges, one or two arch-shaped scars where a shell fell
  away), a long diagonal ramp or gully with trees, and a subsidiary bulge
  so the outline is not one curve. On the face, replace the even vertical
  flutes with a few big features: a diagonal ledge system, one large
  arch-shaped recess, streaks. The top is gently rounded bare rock with a
  few boulders and trees, still landable. The saddle is wooded so it reads
  from far off.
- **Towers:** several still read as obelisks. Profiles should bulge, waist
  and step unevenly; two or three towers are bundles of fused columns of
  different heights; tops are broken (one clean spire at most); one tower
  has fallen and lies as a boulder pile; buttes have ragged rims. Low rock
  ribs and slabs join some bases without closing a lane. Remove the dark
  cave-like crack at the foot of two towers.
- **Hogback:** from the face side the slabs must read as leaning plates:
  show the bedding as parallel tilted bands and ledges shared by every
  slab, visible on the faces and the broken ends. The back slopes get
  shallow gullies with tree stringers. The notch becomes a V-shaped cut
  with rock on both sides down to its floor, not a slot on a pale shelf.
  Fix the blotchy grass and scree on the aprons. Add a second, much lower
  row of small tilted ribs in front of the face side, broken and partial.

### Hold steady

- The piece's identity and its flown passes: re-measure and report every
  lane, gap and notch width, and keep them within about 10% of round 1
  (dome face pass; towers main lane, medium lanes and the 27.5 m tight
  gap; hogback 150 m ground gap and the notch flyable at about 65 m up).
- Pure functions of (x, z), constants at the top, tables of rows, `rise`,
  `reach`, `tint`. `rise` at or under about 5 microseconds per call on the
  rock; report it. Land build about 3 s or less.
- No overhangs.

### Proof

As round 1, with new stills beside the old ones for comparison (prefix
`nat_`): the same views as round 1, plus one close view of the foot and
one of the feature the piece's list leads with. Judge old against new,
side by side, and iterate until the new one is clearly less made-looking
without having lost the shape.

## Round 3: into the Nahanni map (spec change, 2026-12-08)

The dome, the towers and the hogback go into `--world=nahanni` through the
pieces stamper (`scripts/endless/land_pieces.gd`, rows in the profile's
`pieces`), as the fin ridge and the scarp did. Done is: the user starts
Nahanni, flies to each one, and it looks like part of the park, drawn with the
map's own ground, rock, trees and light rather than the study's greybox.

Two stages. Stage A is four lanes at once; stage B runs after they merge.

### Stage A lanes

| lane | branch | worktree | makes |
|---|---|---|---|
| stamp | `lane/stamp` | `zenscape-park-stamp` | the stamper's bake, paint hook and dressing hooks |
| dome | `lane/dome` | `zenscape-park-dome` | the dome's row and fit |
| towers | `lane/towers` | `zenscape-park-towers` | the towers' row and fit |
| hogback | `lane/hogback` | `zenscape-park-hogback` | the hogback's row and fit |

Sites (world x, z in metres; north is -z; the survey picture is
`assets/ui/map/land_nahanni.png`, box x -5120..5120, z -4560..5680). Each
placement lane may move its piece up to about 500 m from its site to fit the
ground, and stays 600 m clear of the other pieces and 250 m clear of the
placed sites in `scripts/endless/ui/map_land_nahanni.gd`.

- **Dome:** the west shore of the east lake, near (2100, -2500), the sheer
  face looking east over the water. Lake arc (2840, -2405) and Lake aqueduct
  (2508, -2848) stay clear.
- **Towers:** the big meadow east of the river, near (750, 800), the main
  lane running roughly along the valley so a pilot coming up the river can
  turn in and fly it.
- **Hogback:** between the central meadow and the bare eastern plain, near
  (1500, 1500), striking roughly north to south, the gap as the pass between
  the two.
- Already placed: the fin ridge at (-170, 150), the scarp at (-1577, -2504).

**The stamp lane** owns `land_pieces.gd`, `piece_dress.gd` and the map's
paint. It makes:

1. *A cheap rise.* The new pieces cost 3.2 to 4.2 µs a call; the scarp at
   1.9 µs made 19 ms chunks. The stamper bakes each piece once to a grid and
   samples it. Fine enough that the towers' 28 m slot, ledges and fallen
   blocks keep their shape. A chunk inside a piece's box builds within about
   1.5x of a plain chunk, and the world's load grows by under a second (cache
   the bake if it needs it).
2. *A paint hook.* A piece says what its ground is (`is_rock`/`rock`, `tint`,
   and where it has them `paint`, `soil`, `grassy`, `scree`); the map draws
   that with its own materials: pale granite on the dome and towers, the
   hogback's bedded rock, grass and soil on ledges and tops, scree at feet.
3. *Dressing hooks.* A piece's `trees()` become the map's real trees (and the
   map's forest keeps off the piece's rock), and its boulders and outcrops
   become real rock where the engine has a rock to place.

It proves these on the fin ridge and the scarp, which are already rows, and
on one new piece through a row it does not commit.

**Each placement lane** adds its row to the profile's `pieces`, fits the
piece to the real ground (heading, scale, `tall`, `across`, `along`), sorts
out the river, the forest and any placed site it meets, and adds a launcher
`run-nahanni-<piece>.command`/`.cmd` that starts in the air on the approach.
It leaves `land_pieces.gd` alone unless the piece cannot be placed without a
change, and then keeps the change small and lists it. It does not chase rock
colour or chunk build time: the stamp lane brings those.

### Stage B: the look

After the merge, one fresh agent per piece in the map with the stamp lane's
hooks: rock colour and banding, grass and trees on ledges and tops, talus and
boulders, how the foot meets the meadow, water where the piece wants it, and
the view on the approach at morning and evening light. Stills from the
approach, from the signature line and from close up.

### Proof (both stages)

Headless import; `tools/smoke.py` on the main scene with `--world=nahanni`;
a throwaway driver through the real play loop that flies the piece's line in
the map (the dome's face pass, the towers' main lane and tight slot, the
hogback's gap and notch) with no crash and its least clearance reported;
rendered stills the agent has looked at. No committed tests.

## Round 4: the skim pass (spec change, 2026-12-08)

The user plays low: the plane skims the grass. A piece the pilot can only fly
over from height does not work. So before the look pass, each piece in the map
is tuned for a **skim line**: a continuous line a pilot can hold at about 5 to
20 m over the ground, on open grass, sand or water, that comes in from the
nearest open ground, goes along or through the piece's best part, and leaves
onto open ground again, without a climb the plane cannot hold at speed and
without forest or bare broken rock under it.

Three lanes at once, one per piece, each in its own worktree
(`lane/dome`, `lane/towers`, `lane/hogback`), on the merged rows:

1. **Audit.** Fly the piece low through the real play loop and say plainly how
   good it is today: the line's length, how much of it is over grass, sand or
   water against trees and rock, the steepest climb it asks for against what
   the plane holds, where the pilot is forced up, and what is seen from skim
   height (stills from the plane's own height, not from above).
2. **Tune.** Change the row, the piece file and its `tree_keepouts()` until the
   line is good: move or turn the piece, level or regrade its floors, open
   meadow on the line, give it a second line where the ground allows. A piece
   may move as far as it needs to, if it stays 600 m from the other pieces and
   250 m from the placed sites.
3. **Report** the line as world points so the user can fly it, and a launcher
   that starts low on it.

Per piece:

- **Hogback.** Today it sits on an escarpment rim; its gap's floor is at 466 m
  with the land climbing behind, and forest stands in the gap and the notch.
  It wants low ground: a range the pilot runs along at the foot on grass, then
  turns through a gap whose floor is meadow at the level of the ground on both
  sides. Likely a new site.
- **Towers.** The main lane and the slot are already flown at 12 to 15 m. The
  knoll on the south approach, the floor's tilt across the lane, the eastern
  towers on the slope and the trees in the medium lanes are the things to
  weigh; the medium lanes could become lines of their own.
- **Dome.** The low line is the water and the beach under the face. Weigh the
  talus the low pass clipped at 2.8 m, a meadow line round the back through
  the saddle or the gully, and how the line joins the river valley.

`land_pieces.gd`, the ground shader and `tree_plan.gd` belong to the stamp
lane, which is still proving its paint and bake; the skim lanes leave them
alone and do not chase rock colour. The look pass follows this round.

## Round 5: the look pass (spec change, 2026-12-08)

The three pieces are placed with skim lines (round 4, merged): the towers at
(630,1010) heading 180, the hogback at (330,-650) heading 174.3, the dome at
(2063,-2995) heading 20. Everything in this round is judged from the plane's
height on those lines (5 to 20 m), not from above. Two lanes at once.

**Lane paint** (`lane/stamp`, worktree `zenscape-park-stamp`) owns
`land_pieces.gd`, the ground shader and `tree_plan.gd`:

- Sunlit stone is close to blown out and the dome reads tan, like sandstone:
  granite should read grey-white with warm light on it, at morning and at
  evening.
- Scree and talus draw as smooth brown dirt: they should read as broken rock.
- The stone's edge against the meadow is a clean line: break it up.
- Flat facets on rock close up on the coarser chunks.
- The far trees ignore pieces (stone and `tree_keepouts()`); trees stand in the
  dome's back valley on its skim line: find out why and keep every tree layer
  off the lines and the rock.
- A piece's `trees()` should plant only where the piece lifts the land, not
  its study's meadow groves on top of the map's forest.
- The dome's north leg crosses the map's own craggy hill toe: a way for a
  piece to smooth the ground under its line (the towers already grade their
  floors with a negative rise; see `towers.gd` `grade()`).

**Lane dress** (`lane/dress`, worktree `zenscape-park-dome`) owns the three
piece files and their rows:

- Hogback: a find (a dark stone block) stands on the grass strip in front of
  the gap at about (436,-753); the range reads small and backlit from the
  launcher's approach; the eastern segment has no line of its own.
- Dome: water under only the north half of the face; the face leg could run
  closer; a branch of the line through the Lake aqueduct's arches; grass and
  flowers in the back valley and on the saddle.
- Towers: the east loop's bank cut into the slope foot and the cut round the
  bend by the river, seen from the side; the launcher's start beside a tree
  and the road; the 90 degree turn from the slot onto the west cross.
- Each piece: what it says is stone, scree, soil and grass (`ground`), its
  bands (`shade`) and its stone colour, so ledges and tops carry grass and
  feet carry scree.

## Round 6: the fix pass (spec change, 2026-12-09)

Rounds 3 to 5 are merged. This round fixes what the merged map still shows
wrong, judged from the plane's height on the lines (5 to 20 m). Three lanes
at once, each with its own files.

**Lane rock** (`lane/rock`, worktree `zenscape-park-stamp`) owns the ground
shader, `endless_rock.gdshaderinc` and `hogback.gd`:

- Every hogback slab face draws as a cobblestone or crazy-paving pattern (see
  `captures/shots/look/hog_start_merged.png` in the loop worktree). Round 5
  made steep lifted ground a piece paints as neither stone nor scree draw as
  scree, and the hogback marks no faces as stone. Its faces should read as
  bedded, tilted stone in its own warm colour, with scree only at the feet.
- Scree reads as laid paving (stones of one size with even gaps) on the
  dome's south foot, the aqueduct islet and wherever else it shows: it should
  read as fallen broken rock, mixed sizes, no regular joints.
- Check the stone of all three pieces at evening light as well as morning;
  fix what blows out or goes muddy.

**Lane ground** (`lane/ground`, worktree `zenscape-park-dome`) owns
`land_pieces.gd` and `dome.gd`:

- A way for a piece to smooth the map's own rough ground under its line (the
  towers grade their floors with a negative rise; this is for ground the
  piece does not lift). Use it on the dome's north leg, where about 14% of
  the circuit crosses the map's craggy hill toe: grass under the whole line.
- Mounds stand in the water west of the Lake aqueduct, from the map's ground.
- Big flat facets on the dome's face close up.
- A low pass at the dome costs about 0.5 ms a frame more than before the
  piece: find where and cut what is cheap to cut.

**Lane towers** (`lane/towers2`, worktree `zenscape-park-towers`) owns
`towers.gd`, `towers_site.gd` and their tools:

- The slot's exit takes the scripted pilot 5 to 8 m from tower E's foot:
  give the exit room, so a line flown at cruise clears every wall by 15 m or
  more without a hard turn.
- One leg that is meant to run close: a straight or gently curved pass about
  15 m from a tall wall, over grass, for the sense of speed.

## Round 7: what round 6 left (spec change, 2026-12-09)

Round 6 is merged (handoff, "Looks wrong or open"). Four lanes at once,
judged from the plane's height on the lines.

**Lane paint** (`lane/paint2`, worktree `zenscape-park-stamp`) owns the ground
shader, `endless_rock.gdshaderinc` and `hogback.gd`:

- The map's grass paint on the hogback's steep back slopes draws swirled,
  contour-like patterns.
- The hogback's layers are level; they should follow the slabs' tilt.
- The dome's face reads tan in morning light from its south foot; its stone
  is cool grey granite.
- Shaded scree stones pick up blue close up.

**Lane dome** (`lane/dome2`, worktree `zenscape-park-dome`) owns `dome.gd`
and its row:

- A sand spit and a shoal stand where the arch branch's west end lands:
  open water under the whole branch, in and out.
- The talus beside the face leg is the last rock under the circuit, with
  4.7 m of clearance: a strip of sand or water under the line there.
- Soil patches on the granite above the back valley smear close up.

**Lane towers** (`lane/towers3`, worktree `zenscape-park-towers`) owns
`towers.gd`, `towers_site.gd` and their tools:

- The close leg has about 50 m of tall wall: at least 250 m of wall beside
  it, about 15 m off, with no forced turn.
- The west cross's west end drops off the river bank: it ends or turns on
  level grass.
- A tree stands within 11 m of the main lane's south run-in.

**Lane perf** (`lane/perf`, worktree `zenscape-park-hogback`) owns
`land_pieces.gd` and the callers of ground height:

- A low pass at the dome costs about 0.5 ms a frame of main-thread script
  time: roughly 250 height queries a frame at 2 µs extra each inside a
  piece's area. Bring a pass at each piece to within 0.1 ms of the same
  ground without pieces.

## Round 8: ground to fly on the rock (spec change, 2026-12-09)

The user flew round 7. The towers look good from a distance but are boxy
up close, and neither they nor the hogback give ground to fly over: both are
walls flown beside. The dome is out of the map (its row and launchers are
removed; `dome.gd` and `studies/piece_dome.tscn` stay, unused by the map).

Two lanes at once, each owning its piece file. Both are judged from the
plane at 5 to 20 m over grass, on lines flown through the piece.

**Lane towers** (`lane/towers4`, worktree `zenscape-park-towers`) owns
`towers.gd`, `towers_site.gd` and their tools:

- Outlines: no straight-sided, box-like footprints. Lobed, uneven plans,
  varied heights, tops that step or lean.
- Shelves and ramps: grass benches at several heights (about 10 to 50 m),
  each reached from the meadow or the next bench by a grass ramp a plane can
  skim up, wide enough to fly along under the wall above, with a way off
  the far end. Grass on them, not bare rock or scree.
- Splits: the large masses (tower A with its fin wall, the D/E pair, any
  other block that reads as one slab) cut into separate rocks with
  grass-floored gaps to fly through: most wide enough to fly level, one or
  two that need a bank.
- The existing lanes (main lane, close leg, west cross, slot) stay flyable
  or are replaced by better ones; say which in the commit.

**Lane hogback** (`lane/hogback3`, worktree `zenscape-park-hogback`) owns
`hogback.gd`:

- Breaks: the one ridge cut into three or four unequal segments with
  grass-floored gaps crossed at skim height.
- Benches: the steep face stepped into ledges that carry grass, wide enough
  to fly along; a ramp or two so a line runs up the back slope, over a
  saddle and down a bench.
- Crest: uneven in height and line, so it stops reading as one extruded
  slab.

Both: the stamper's hooks (`ground`, `level`, `bed_offset`, `trees`,
`tree_keepouts`) are in `scripts/endless/land_pieces.gd`, owned by neither
lane; a change needed there goes in Notes for merge. Proof is the smoke
check, a driven low pass along each new line (clearance over ground, and to
the walls), and stills from the plane's height on those lines, morning and
`--hour=17.5`.
