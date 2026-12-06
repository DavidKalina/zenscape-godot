# Handoff: ghost lines, a HORSE chase test (2026-12-04)

Branch `worktree-agent-a36557c5ae9c413ca`, on top of 8831b8d9. Prototype
round: smoke checks and throwaway drivers only, nothing committed as tests.

## What it is

An offline test of whether chasing a recorded line is fun, behind
`--ghost-lines` (off by default). One recorded line at a time sits parked
at its start as a pale plane with its owner's name over it. Fly low over it
(or land beside it and take off again) and it takes off and flies its line;
stay with it to the end and the line's owner takes a letter, lose it and you
take one. H-O-R-S-E, kept per line.

Files: `scripts/endless/ghost_lines.gd` (recorder, lines on disk, the parked
plane, starts, the stay-close rule, letters), `scripts/endless/ghost_lines_hud.gd`
(the result tag and the drain bar), `assets/ghost_lines/` (the two sample
lines), five lines in `studies/endless_flight.gd` (create when wanted, step
after the race).

## Play it

```
python tools/play.py -- --world=nahanni --ghost-lines
```

(or `.\run-endless-flight.cmd --world=nahanni --ghost-lines`). The samples
are Nahanni's, so `--world=nahanni` is needed to find one; on another world
only your own lines for that world park. `--ghost-line=hard` (or `gentle`,
or a kept line's id) pins which one parks; without it one is picked at
random, and after each chase the next is picked among the others.
`--ghost-dir=PATH` moves the save folder (default `user://ghost_lines/`).

## Controls (changed 2026-12-05)

- **Y** (pad: d-pad down) starts a line where the plane is, in the air or on
  the ground. A small plate by the plane shows a coral dot and the time
  taped. Land and stop to end it: it is kept, parks at its start at once
  (hung in the air if it started there) and stays the one parked for the
  session, so it parks again after each chase. Y again while taping ends
  and keeps it there too (in the air is fine). Five minutes in the air ends
  and keeps it. A line under 3 s in the air is not kept. Y during a chase
  does nothing.
- **Pause menu, Lines** (`scripts/endless/ui/lines_page.gd`): the world's
  lines, the player's newest first, then the samples, each with its length,
  the distance to its start and the letters. Picking one starts the player
  parked on the ground beside its plane, wingtip to wingtip; throttle up and
  you both take off (`GhostLines.choose`; see "Start beside it" below).
- Kept lines are saved as `<world>-<date-time>.json` with the world id, a
  map version (`MAPS` in ghost_lines.gd, bump it when a world's land is
  reshaped) and the land's height every second along the line; a line whose
  land moved more than 1.5 m is left out with a warning. Owner is "You"
  (there is no player name in the save).

## Where the sample planes sit (Nahanni, spawn (-80, 4000) heading north)

Both start on dry meadow beside the river, nose down the valley, and both
are well clear of the west branch (they never go south of z 640).

- **Sample · Hard** at (-5, 2743): about 1.26 km straight ahead (north) of
  the spawn, 75 m right of the line ahead, on the valley floor where the
  valley bends east. Low (7-15 m over the ground), weaving across the floor
  (12 bank reversals), down the valley through the narrows at about
  (420, 2000), ends near (290, 760). 69 s, 1.7 s of roll.
- **Sample · Gentle** at (213, 2362): about 1.66 km ahead and 290 m right
  of the spawn, on the flat where the side valley joins. 40-50 m up, down
  the main valley past the narrows and the wedge, ends near (104, 323).
  63 s, 1.7 s of roll.

The name label draws over the land (no depth test) at a fixed small size,
and the plane is built within 2.6 km of the eye, so from the spawn the
label is already on screen ahead.

"Threaded gaps" for the hard one are the valley's narrows and the weave
between its trees flown low; Nahanni has no arches or slots in the main
valley outside the west branch, which was off limits.

## Starts

- **Low pass**: under 45 m above it, once you have been 160 m away since it
  was parked. Coming in straight at it (aimed within about 14 degrees) it
  goes from **150 m out**, so you pass over it as it lifts and come out
  behind it; from any other way it goes when you are within 45 m across.
  Its taped roll plays at once (hurried if it was over 3 s): wheels off
  **1.7 s** after the trigger on both samples (measured). The first try
  started it only when overhead, which left the ghost behind you and out of
  sight (the takeoff still showed only the player); the approach trigger
  fixes that.
- **Landing beside it**: on the ground within 90 m arms it; it lifts **the
  moment your own wheels leave** (it skips its roll, so you lift together).
  Measured: touchdown 76 m from it, stopped 2.3 s later, boost, it went
  **1.9 s** after the boost (our own takeoff roll).

## The stay-close rule

"With it" = within **45 m** of where the ghost is, was up to **3 s** ago, or
will be up to **2 s** on (so trailing on its line or leading a little both
count). Nothing counts for the first **3 s** after its wheels leave. Out of
that for **3 s** running: it peels away (banks off your side, climbs, gone
in 4 s), you take a letter. With it to the end of the line: the owner takes
one; the ghost then peels away (or sits 5 s if the line ended stopped), and
the next line parks. At five letters the tag says who is out and that line's
letters start again. Letters live in `<ghost dir>/letters.json` per line id.

Mid-chase the screen stays clean except a short slanted bar under the plane
draining while you are out of touch (gone when you are back with it). The
numbers are first guesses tuned only by the driver (see below); the
driver's pursuit held 1-16 m, so the bar was never tested by a hand.

## The tag

After a chase, a small tilted tag by the plane's left, under where the
near-miss plate hangs: MATCHED in gilt or LOST IT in coral on the dark plate,
and under it a cream strip with YOU and the owner, each with H O R S E and
the ones taken inked red. LINE KEPT / NO LINE use the same plate.

## Proof (throwaway, `scratch/ghost/`)

- Smoke: `tools/smoke.py studies/endless_flight.tscn` with no flag, with
  `--ghost-lines` on the default world, and with
  `--world=nahanni --ghost-lines`: PASS, 0 errors.
- `scratch/ghost/rec_sample.gd` recorded both samples through the real
  stick (an autopilot on the move actions, boost to roll, pull back), medium
  weight, parked on a spot the title menu's spot finder accepts.
- `scratch/ghost/chase.gd --mode=` (all on medium, real input actions):
  - `record`: parked, took off, flew 20 s, **Y** (a real key event) kept it;
    relaunched with `--ghost-line=<id>`: parked at its start, label "You";
    `pass` on it: matched.
  - `pass` on hard (approach trigger): started 150 m out, 21 m up, lift
    1.7 s later, matched; trailing it by 45 m the rule's gap stayed 1-11 m.
  - `pass` on gentle: matched, gap 1-16 m over 63 s.
  - `lose` on hard: turned away 2 s after the lift: lost 12.6 s into the
    chase, letter to you.
  - `land` on gentle: landed 76 m beside it, stopped, boost: started 1.9 s
    after the boost, matched.
  - Letters carried across the four relaunches on one ghost dir
    (hard you 1 them 1, gentle them 2).

## Stills

`captures/ghost_lines/` (git-ignored, on this PC):

- `match_1_parked.png`: Sample · Hard parked ahead with its label, from
  about 300 m (the plane itself is a small mark under the label there).
- `match_1b_ghost_three.png`: the parked ghost up close. Taken before the
  livery went pale: its body was slate then; it is now pale silver-blue
  with a sky-blue trim (`LIVERY`), not re-shot up close.
- `match_2_takeoff.png`, `lose_2_takeoff.png`: just after the approach
  start; the ghost is the small pale plane ahead, lifting.
- `match_3_chase.png`: mid-chase, trailing it by about 45 m.
- `match_4_result.png`: MATCHED with the letters (owner H).
- `lose_6_losing.png`: out of touch; the drain bar is at the screen's
  left edge there (the plane was banked hard at the edge of the view).
- `lose_4_result.png`: LOST IT (you H), under a near-miss plate.

The first round of stills showed the samples parked in the river (the
recorder had parked on the valley's lowest line); they were recorded again
from spots the title menu's spot finder accepts (dry, level turf, a clear
run), and the ghost was invisible after a pass start (behind you), which
gave the approach trigger.

## Tests likely broken

None known: the change is new files plus five lines in the study behind the
flag. Not run (prototype round).

## Not verified

- A human flying it: whether 45 m / 3 s feels fair, too loose or too tight,
  and whether the low-pass start reads (it lifts 1.7 s after you pass, so you
  are ahead of it at first and have to ease off).
- The pad's d-pad down for keep (only the key was driven).
- How the ghost reads in motion at distance in a window (stills only).
- An exported build reading `assets/ghost_lines/*.json` (the export filter
  already takes `assets/**/*.json`).

## Trail (2026-12-05)

A thin warm ribbon out of the flying ghost's tail along where it has been,
5 s long, fading to nothing at the old end, so you see the turn it is taking
and can get back on its line (`scripts/endless/ghost_trail.gd`; three hooks
in `ghost_lines.gd`: made in `setup`, stepped before each `_hud.step`).
Built from the line's rows (Catmull-Rom through the 20 Hz positions, the
ghost's own pose between rows), not per-frame samples; while peeling off the
line it lays points as it flies, and when the run ends it ages out where it
lies. Two strips in one ArrayMesh: a faint one across the wings (banks and
rolls read as a twist) and a narrower brighter core facing the eye (never
edge-on), both a little wider with distance. Unshaded, alpha, depth-tested
(hills hide it). Fades out within 10-45 m of the eye so the stretch under
your own plane doesn't paint the view. About 0.15 ms a frame headless while
it shows (grid points cached per line); nothing when no ghost flies.

Flags: `--ghost-trail=0` off, `--ghost-trail-secs=S` length (default 5).
Worth tuning (top of the script): `SECONDS`, `COLOR`, `WING_ALPHA` 0.32,
`CORE_ALPHA` 0.6, `WIDTH` 0.55 m, `CORE`/`CORE_PX` (near width, least share
of the eye's distance), `NEAR_FADE`, `TAPER`, `HEAD_IN`.
Proof: smoke passes; `scratch/ghost/trail.gd` records a line with turns and
two barrel rolls (Y, Z keys), passes and chases it, stills at 17:00 from the
chase camera, beside the ghost and from points on its line 1.5/4/7 s back.
Not verified: how it feels in motion in a hand-flown chase, against open
sky at 300-400 m off the line's axis, and over the sea.
## Guests (2026-12-05)

The rule for what of the world a line keeps besides its plane
(`scripts/endless/line_guests.gd`, header):

- Things placed by the seed (land, trees, rocks, ruins) need nothing.
- A thing that moves or comes and goes on its own clock joins as a guest:
  a node in the group `line_guests` with `line_guest_name` and
  `line_record_begin()`, `line_record_step(t, plane_pos)`,
  `line_record_end(t0) -> data or null` (plain JSON),
  `line_restore(data, t, path)` (each frame the line is out; `t` is the
  line's clock, 0 while parked; `data` is null for older lines) and
  `line_release()` (fade back to its own ways). Saved in the line's JSON
  under `guests`, by name. Lines without it load and play as before.
- A thing that should only stay out of the way keeps nothing and holds
  itself back near `path` in `line_restore`.

The guests are out from when the plane comes within 1.2 km of a parked
line's start (again only after going 1.6 km off), from a Lines-page pick
at once, and through the chase. They are put away after the result.

- **Balloons** (`endless_balloons.gd`, "Line guests"): each balloon that
  came within 600 m of the plane is kept: its cloth, size and kind, and its
  track (1 Hz while it hangs still, 5 Hz while it rocks or is bumped, with
  jolt, rock, swing, dent and shudder), so the recorder's bump plays at the
  same moment. While a line is out, the spawner puts none within 600 m of
  it and fades out the ones there. The line's own stand at the line's clock
  and fade in as they came. The player can bump them (the live springs add
  on top). Released, they fade out and the spawner carries on. The odd
  find groups (wilderness) are taped but never put back or held back, so
  finds are untouched. A 26 s line with 9 balloons: about 2.7 KB a balloon
  (the line's own rows are 34 KB).
- **Light** (`LineLight`): the sun's phase and the weather (kind, build)
  every 2 s. Put back, the day's clock eases to the line's over 2 s and
  follows its clock. The weather is held at the line's. Put away, both
  ease back over 2 s to the player's own clock and weather, which kept
  running. `--ghost-light=0` records it but never puts it back.

Proof (throwaway `scratch/ghost/guests.gd`): recorded among 10 balloons
and bumped one, kept 9. Flew away, put 6 strays by the line, chose it.
Parked: 9 restored within 0.17 m of their place at t 0, no strays, hour
back to the line's. Chase: every 0.5 s, all 9 within 0.33 m, none
missing, no strays, light following. After: none played, clock and
weather handed back. Same with a pass-by only (`--no-choose`) and with a
storm taped and fair weather at the chase (`--storm`). Bumping a restored
balloon: caught and thrown, jolt 1 m, stays on its tape. Stills:
`captures/ghost_guests/record_t8.png` and `chase_t8.png`. Clouds are not
guests and differ.
## World reactions (2026-12-05)

The world reacts to the flying ghost as to the player's plane, for the look
only. A small hook, `scripts/endless/passers.gd` (`game.passers`): a passer
`put`s its pose each frame it flies; `list()` holds the ones put this frame or
last. The ghost puts itself while it rolls, chases or peels (one line in
`ghost_lines.gd` after `_draw_pose`). The player's plane keeps its own path
through each system; the list is the rest. With none flying, each system
skips its passer work (same cost as before). `--ghost-react=0` (or
`--passers=0`) turns it off.

- Grass: `GrassReact.pass_wash` drops the passer's wash puffs on the player's
  terms (its own clock and spot; the player's `_wash` now shares `_wash_from`).
- Trees: through the same push map (trees take 40% of it), nothing new.
- Kicked grass and petals: `EndlessMotes.extra_washes`, carried on the passer's way.
- Water: the sea gets a third wake track (`ghost_points`, `ghost_count`,
  `ghost_head`, `ghost_spread` in endless_sea.gdshader, skipped while
  ghost_count < 2; EndlessSea `passer_at`, `_lay` shared with the plane's).
  Every water (rivers, ponds, sea): `WaterContact._passers_step` throws a
  rooster tail (its own emitters, made the first time) and lays foam and belly
  rings; no cushion, wingtips, sound, screen or splash events.
- Birds: a perched flock the passer comes at bursts off along its way and
  peels aside (`EndlessBirds._passer_flush`); it doesn't ride with it.
- Not followed: near misses, scoring, tree knocks, debris bursts (near-miss
  driven), the meadow coveys (`grass_birds`, a timed ration for the player's
  line), clock seeds, Peak snow furrows, cloud wakes, fish.

Proof (throwaway, `scratch/ghost_react/react.gd`, medium): a line recorded
through the real recorder low over the valley, then (`--skim`) its rows
replaced by a 4 m meadow pass past the trees and a 3 m river skim, chased
twice from 75-120 m back, passers on then off: grass puffs round the ghost
5-7 vs 0, ghost wash k up to 0.69 vs 0, water marks up to 78 vs 0, ghost
spray 361 frames vs 0, birds flushed 3-4 vs 1-2. Stills in
`captures/ghost_react/` (`on_/off_t05_near`, `t06_near`, `t10_near`). The
sea's third track was checked headless only (laid while flying, run out
4 s after); not seen in a still over the sea.

## Start beside it (2026-12-05)

Picking a line on the Lines page now parks the player on the ground beside
its ghost, wingtip to wingtip (13 m aside, same heading, on the flatter and
clearer side), instead of 400 m back in the air. Throttle up and both roll
and lift together. The pass-by and landing-beside starts stay for a line
met in the world without picking it.

Files: `scripts/endless/ghost_runin.gd` (the search and the run-in's
maths), one grouped section "Start beside it" in `ghost_lines.gd` (plus
small hooks in `_starts`, `_start`, `_fly`, `_guests_frame`, `park_next`),
`land_trees.gd` `near_begin`/`near_end` (builds only the tree blocks round
the strip, without waiting), the trail's cache key.

- **Taped from the ground**: both parked where it stood (row 0).
- **Taped in the air**: a run-in is made in front of it, in memory only
  (the saved file is untouched): a strip of dry, even turf found behind row
  0 (back along its way up to the 15 s limit, up to 120 m to either side,
  the strip along the way, aimed at row 0 or between), the medium plane's
  measured full-throttle roll (1.8 s, 10 m, lifting at 11 m/s), then a
  Hermite climb into row 0 with row 0's position, way and speed. The last
  1.6 s ease the pose onto row 0's. Turned down when the strip is wet,
  rough (uphill over 8% or downhill over 20%, bumps over 0.8 m) or has
  trees, rocks or ruins in it, or the climb turns over 1 rad/s, pitches
  over 0.5 rad/s, climbs over 0.5 rad, comes within 0.4 m + 12% of the
  distance (up to 8 m) of the land, passes through something standing, or
  the run-in takes over 15 s.
- **No strip**: an air start. The player is put flying 28 m behind and 12 m
  aside at row 0's speed. The ghost flies a 3 s lead-in (straight along row
  0's way, or coming in level or down onto it when that would cut the land)
  while the HUD tag counts 3-2-1 "hold straight", then GO.
- **Waiting for the player**: the ghost sits until the player rolls. On the
  ground its clock follows the player: the later of where the player's
  rolled distance and its speed fall on the ghost's roll, never back, at
  most 3x real time, held on its wheels until the player's wheels leave.
  Then it hurries to its lift (within about 0.8 s) and flies the run-in
  and the line at their own pace.
- **The line's own clock**: the flown line is the taped one with the
  run-in's rows ahead and its times moved on by `begin()`. `line_clock()`
  (`t - begin()`), `begun()` and the signal `line_begun(id)` mark when the
  recorded line starts: anything scored should count from there. The
  stay-close rule counts from the later of that and the lift + 3 s.
  Guests show the line's start state until it begins. The trail comes out
  of the ghost from the run-in's lift.
- **Cost**: the search is spread over frames at most 3 ms each
  (`SEEK_US`). Measured alone: 1.2 ms (ground line, 2 frames) to 85 ms
  (meadow line, all 747 candidates turned down, 34 frames); slowest frame
  4.1 ms. The player moves when it is done.

Proof (throwaway, `scratch/runin/`): `record.gd` taped lines through the
real Y key, `start.gd` picks one (`GhostLines.choose`) and flies it through
the real input (pilots `hand`, `late` 2 s before throttle, `weak` 0.4
throttle, `wobble` stick weave, with and without boost). All 48 runs matched.

| line | start | run-in | strip back | min clear | join dv / angle | gap run-in / join / line |
|---|---|---|---|---|---|---|
| meadow2, 19 m over the meadow | run-in | 5.0 s | 86 m | 5.5 m | 0.24 m/s, 0.4 deg | 19 / 11 / 6 m |
| river, 12 m over water | run-in | 5.8 s | 101 m | 3.7 m | 0.89 m/s, 1.4 deg | 13 / 9 / 11 m |
| narrows, 22 m up | run-in | 7.1 s | 133 m | 5.3 m | 0.22 m/s, 0.3 deg | 14 / 10 / 9 m |
| mid, 61 m up | run-in | 9.6 s | 181 m | 5.5 m | 0.66 m/s, 1.0 deg | 28 / 22 / 20 m |
| meadow, 17 m up, bumpy wet ground behind | air | 3 s | - | 11.5 m | 0.16 m/s | 43 / 28 / 28 m |
| high, by the ring, 67 m up | air | 3 s | - | 10.3 m | 0.2 m/s | 33 / 31 / 34 m |
| valley high, 221 m up | air | 3 s | - | 218 m | 0 | 31 / 13 / 12 m |
| from the ground | ground | - | - | - | - | 0 / 13 / 22 m |

Position, heading and speed match exactly at the join (the run-in ends on
row 0); "join dv" is the step in velocity between the last run-in row and
the line's own first rows, under the line's own row-to-row steps there (0.6
to 2.4 m/s). The run-in's largest step is the lift's rotation (about 1.3
m/s). Ghost and player wheels left within 0.1 s in every run (weak throttle
too).

Stills (`captures/runin/`, git-ignored): `meadow2_parked.png`,
`meadow2_parked_close.png`, `meadow2_takeoff.png`, `meadow2_join.png`,
`air_air_count.png` (the 3), `air_join.png`.

Not verified: a human flying it; the parked camera after a pick shows the
game's LANDED card (the parked launch's own); the pad; tree blocks built
for the strip on a slow machine (they are built on the workers before the
strip is checked for trees, a frame or more later).
