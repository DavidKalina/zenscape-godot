# Performance findings, 2026-12-18

Measurements from one day on the Windows PC (RTX 4070 SUPER, Ryzen 5800X3D,
2560x1440, G-Sync 154 Hz, Full preset). Nothing in this change alters the
game; it records what was measured, what is proven and what is open.

Method: flights the user flew with `--frame-log`, read with
`tools/frame_report.py` and `tools/stream_report.py`; GPU cost at frozen
stops (`Engine.time_scale = 0`), layers removed back to front, A-B-A in one
run; a replay driver that carries the plane along a flown log's positions.
Differences under 0.4 ms at a frozen stop are noise.

## Fixed and merged (PR 70)

- Placed sites of kind `flight_gate` build on a worker, collision shapes
  sliced in at about 2 ms a frame. Worst placed step in flight 132 ms -> 2 ms.
- Rock meshes are made on the worker, a cell's groups committed across
  frames. Worst rocks step 40 ms -> 2 ms.

## Nahanni (`--world=nahanni`), main 790afc387

### GPU, frozen stop at camera (-160.7, 96.4, -797), hour phase 0.467, 100% scale

| Layer | 2026-12-03 | 78bd2cfe6 | 790afc387 |
|---|---|---|---|
| Grass | 6.31 | 8.27 | 8.12 |
| Land | 5.74 | 7.98 | 5.34 |
| Clouds | 1.97 | 2.93 | 3.18 |
| Sun shadows | 2.10 | 2.36 | 1.98 |
| Everything else | 2.86 | 2.68 | 3.10 |
| Whole frame (ms) | 18.98 | 24.22 | 21.72 |

- Main at 42d8878c2 (2026-12-10 23:17) still measured 18.0 ms.
- Clouds: 68d1d85ac (full formations, lighting and sunbeams on by default;
  the rays shader is a `next_pass`) and f7fbaece5. With `--cloud-classic`
  the cloud step was 1.98 ms (measured at 78bd2cfe6).
- Grass: 5b0adfcb1 (textured grass, seed heads, layered wind on by default)
  and 7487944f0 (terrain materials on grass and far tufts). With
  `--no-grass-study --no-wind-study --no-terrain-materials` grass triangles
  went 5.22M -> 4.68M and grass over bare ground 6.23 -> 4.45 ms (the three
  flags together, not split; measured at 78bd2cfe6).
- Land: 8.0 ms at 78bd2cfe6, back to 5.3 ms after 9918a92e2. Why it rose and
  why it fell were not pinned.
- In flight at the user's saved settings (dynamic resolution on) the 3D
  scale sat at 50-54% for a whole ten-minute flight, 76 fps average. With
  dynamic resolution off an earlier flight ran 44 fps, GPU 22.4 ms.
- The harness now defaults to 75% 3D scale; pass `--render-scale=1` to
  compare with older numbers.

### Streaming latency (grass appears late)

From the stream log of a 6.5-minute flight (48 m/s median, 65 m/s p90):
near grass is asked for at 82 m and takes 0.29 s median, 1.25 s p90;
38% of the wait is for a worker, 27% held before drawing, 22% the build
(111 ms a cell).

Headless real-time replay of that flight with timers in the worker builds:

- Streaming tasks are low priority (`add_task(..., false)`): land levels 1+
  (`land_stream.gd`), every grass layer (`endless_grass.gd`), trees after
  boot (`land_trees.gd`), rocks, placed sites, and the sea depth, valley
  mist and wind field bakes. Godot's default
  `low_priority_thread_ratio` of 0.3 gives them 4 of the 16 pool threads.
  Demand was about 3,240 worker-ms a second against 4,000.
- The sea depth bake (about 14 s each, GDScript) and the valley mist bake
  (1.4-2 s every few seconds) together hold about one of the four slots.
- One run with the ratio at 0.75 (12 threads): near grass p90 1.56 s ->
  0.40 s, land level 1 p90 1.54 s -> 0.13 s. Single headless run; an
  earlier round (2026-10-31) found a worker cap change made no difference,
  so this needs a flown check, including frame rate.
- Since 9918a92e2 every worker task's `Field.new` costs 12 ms on Nahanni
  (0.8 ms on wilderness): `Ponds.meadows` (`land_field.gd`, `land_ponds.gd`)
  runs per task and gives the same answer each time.
- One near-grass build: `Field.new` 13 ms (GDScript), 73x73 height grid
  35-39 ms (native), `native.grow_cell` 61 ms, flowers 27 ms (GDScript).
  Near, bloom and far grass compute the same grid for the same cell; it is
  shared only under `_isles_stream`.
- Every land and grass task ran the native kernels (about 3,400 checked).
- The "hold" is the 1.5 ms a frame `STAND_BUDGET` shared by all grass
  layers (inferred from code and numbers, not timed).

### Hitches seen on Nahanni

- 274, 203 and 301 ms frames, all at exactly (-80, 3994) at 422 m, with the
  time on the GPU side (220-300 ms GPU on the frame). Repeats across
  flights. Not looked into; it may be the start or respawn point.
- Placed pieces built in one frame: 191 ms at (268, -1585), 148-153 ms at
  (-75, 2789) in two flights, 146 ms at (-2444, 1616). These kinds do not
  use the worker path (only `flight_gate` does).

## Western Isles (`--world=stunt_park --seed=1`)

- GPU at a high stop, 100% scale, at 5d12b2e8d: 20.5 ms, land 11.7 of it;
  about a third of land pixels were seabed painted in full. The streamed
  terrain paint (6a49dae63, b9e7cddb0) landed after this and applies to the
  isles only.
- The flight camera's far blur costs 0.3-1.4 ms. The menu sets the blur
  quality to High with jitter globally (`menu_stage.gd`) and never resets it.
- Frame pacing: GPU time per frame is steady (0.6% of frames more than 10%
  off the local pace); frame starts 4.9%; pictures handed over after the
  script work 19%. The swing is mostly land streaming working in bursts.
  The user felt no clear difference between V-Sync, V-Sync + 60 cap and a
  60 cap with V-Sync off (`tools/frame_pacing.py`), and found raw G-Sync
  (`--uncapped --dynamic-res=0`) "smoother overall". `--pace=8` uncapped
  was slower and less even. PresentMon was not available, so nothing here
  measures what reached the screen.
- A shader pipeline compile (about 55 pipelines, 57-78 ms) follows the
  first spectators event in every flight; the spectators step itself has
  reached 70-105 ms (likely the photo hand-over; not reproduced in replay).
- A 514 ms land step was seen once in six flights and never reproduced.
  Suspect, unproven: a worker site build making render calls that the main
  thread drains inside the land step.
- One 75 ms frame was the frame log's own end-of-frame write.
- Rock cell (5,14) takes 2.9 s on its worker now that its mesh is made
  there.

## Flight on this branch at b04a1d703 (after "Stream ahead of the plane...")

One flown Nahanni flight on the user's saved settings, 92 seconds, against
the previous flight on main 790afc387 (605 seconds). Not a clean A/B of
b04a1d703: the branch also merged new Nahanni content from main (river
surfaces, waterfall spray, spectators, osprey), and the sample is short.

| | main 790afc387 | b04a1d703 |
|---|---|---|
| Average frame rate | 76.0 fps | 66.3 fps |
| Median frame (ms) | 12.86 | 14.21 |
| GPU per frame (ms) | 12.42 | 13.50 |
| 3D scale | 50-54% | 50% throughout |
| Draw calls | 1,449 | 1,657 |
| Hitches per minute | 5.8 | 9.2 |

Streaming (`tools/stream_report.py`):

| Near grass | main 790afc387 | b04a1d703 |
|---|---|---|
| Asked for at / drawn at (m) | 85 / 71 | 109 / 83 |
| Wait, median / p90 (s) | 0.28 / 0.97 | 0.50 / 1.26 |
| Pool share of the wait | 39% | 0% |
| Hold share of the wait | 27% | 60% |
| Queue share of the wait | 8% | 26% |
| Build per cell (ms) | 108 | 82 |

- The wait for a worker is gone on every layer (pool 0%), and builds are
  faster: near grass 108 -> 82 ms, bloom 64 -> 32 ms, far grass 43 -> 37 ms,
  land level 0 42 -> 31 ms.
- Near grass is drawn about 12 m farther out, but the total wait rose. The
  wait moved to "hold" (finished, waiting to be drawn): near grass 60%,
  bloom 35%, far grass 26%. Far grass p90 went 1.50 s -> 4.96 s and bloom
  p90 0.85 s -> 2.02 s. The standing budget (`STAND_BUDGET`, shared by all
  grass layers) is now the bottleneck; that it is the cause is inferred
  from the shares, not timed.
- A 1,192 ms frame at (-114, 2912), 28 s into the flight: outside the tick,
  on the main thread's render side (the next sample's render CPU reads
  1,181 ms), 3 pipelines compiled. New; not reproduced or traced.
- Still present: the placed piece built in one frame at about (-32, 2786),
  166 ms; a 98 ms frame with 77 pipelines compiling at (463, 681); a pair of
  104-129 ms frames outside the tick at (-135, 3228).
- No script errors. The frozen-stop GPU table was not rerun on this commit,
  so whether the cloud and distant grass changes lowered GPU cost at 100%
  scale is unmeasured.

## Flight on this branch at b7523b186 (after "Share main-thread streaming time...")

One flown Nahanni flight on the user's saved settings, 89 seconds, along a
similar but not identical path. Short sample; the same cautions apply.

| | main 790afc387 | b04a1d703 | b7523b186 |
|---|---|---|---|
| Flight length (s) | 605 | 92 | 89 |
| Average frame rate | 76.0 | 66.3 | 69.6 |
| GPU per frame (ms) | 12.42 | 13.50 | 13.40 |
| 3D scale | 50-54% | 50% | 50%, briefly 58% |
| Worst frame (ms) | 274 | 1,192 | 112 |
| Frames over 25 ms (per minute) | 197 (20) | 131 (86) | 56 (38) |
| Frames over 50 ms | 17 | 6 | 2 |

| Near grass | main 790afc387 | b04a1d703 | b7523b186 |
|---|---|---|---|
| Wait, median / p90 / max (s) | 0.28 / 0.97 / 3.52 | 0.50 / 1.26 / 2.88 | 0.35 / 0.67 / 1.64 |
| Asked for at / drawn at (m) | 85 / 71 | 109 / 83 | 103 / 87 |
| Hold share of the wait | 27% | 60% | 56% |

- Near grass p90 is the best of the three flights. Bloom p90 is back to
  main's level (0.85 -> 2.02 -> 0.86 s). Far grass p90 is still above main
  (1.50 -> 4.96 -> 2.39 s). Hold is still over half of the near-grass wait.
- The placed-piece frames of 146-191 ms did not appear, and the path passed
  the (-75, 2789) site's area. The 1.2 s frame did not recur; it was seen
  once, so this does not show it fixed.
- Remaining worst frames: 112 ms with 74 pipelines compiling at (248, 1140);
  spectators steps of 40 and 29 ms; a pair of 39-40 ms frames outside the
  tick at (-388, 3483).
- Frames over 25 ms are still about twice as frequent per minute as on main:
  fewer large hitches, more small ones. Not traced.
- GPU per frame in flight is unchanged from b04a1d703 and about 1 ms above
  main at the same 50% scale floor. The frozen-stop GPU table has still not
  been rerun on this branch.
- No script errors.

## GPU by layer on this branch at b7523b186

Frozen stops at 100% scale (`--render-scale=1 --uncapped`), 2560x1438,
layers removed back to front in the order listed, one run per stop. The
high stop is the one in the Nahanni table above (camera (-160.7, 96.4,
-797), hour phase 0.467); the low stop is camera (-123.2, 109.5, 618),
hour phase 0.374. Whole frame A-B-A at the high stop: 22.76, 22.11, 22.11.

| Layer (ms) | High stop | Low stop |
|---|---|---|
| Grass | 8.10 | 7.52 |
| Land | 5.79 | 4.83 |
| Clouds | 4.06 | 3.02 |
| Sun shadows | 1.42 | 2.26 |
| Trees | 1.11 | 0.63 |
| Placed pieces | 0.40 | 2.03 |
| Sea plane | 0.20 | 0.28 |
| Everything else | 1.68 | 1.96 |
| Whole frame | 22.76 | 22.53 |

Each layer hidden alone, against the full frame beside it:

| Hidden alone (ms saved) | High stop | Low stop |
|---|---|---|
| Land | 4.9 | 4.0 |
| Grass | 1.2 | 1.3 |
| Trees | -0.4 | -0.3 |
| Pollen | 0.0 | 0.1 |

- Against main 790afc387 at the high stop: whole frame 21.72 -> 22.76,
  grass 8.12 -> 8.10, land 5.34 -> 5.79, clouds 3.18 -> 4.06, shadows
  1.98 -> 1.42 (clouds and shadows are removed one after the other, and
  their sum went 5.16 -> 5.48). The cloud and distant grass reductions in
  b04a1d703 do not show at this stop.
- Grass and land cover each other: grass removed after the land reads
  8.1 ms, but hidden alone it saves 1.2-1.3 ms, because the land under it
  is then painted in full. The earlier tables in this doc use the
  back-to-front figure and so overstate what thinning grass alone would
  save. Grass is about 5.05M of the frame's 6.8M triangles.
- Placed pieces cost 2.0 ms at the low stop against 0.4 ms at the high one.
  Which pieces was not split.
- Two fixed stops, one run each; not where the user flies. Differences
  under 0.4 ms are noise.

## GPU by layer on this branch at d39fb4162

Same two frozen stops and method as the b7523b186 table, one run each.
Whole frame A-B-A at the high stop: 20.49, 20.12, 20.02.

| Layer (ms) | High, b7523b186 | High, d39fb4162 | Low, b7523b186 | Low, d39fb4162 |
|---|---|---|---|---|
| Grass | 8.10 | 7.57 | 7.52 | 5.62 |
| Land | 5.79 | 5.42 | 4.83 | 5.64 |
| Clouds | 4.06 | 2.77 | 3.02 | 2.53 |
| Sun shadows | 1.42 | 2.02 | 2.26 | 1.75 |
| Trees | 1.11 | 0.86 | 0.63 | 0.76 |
| Placed pieces | 0.40 | 0.02 | 2.03 | 1.97 |
| Sea plane | 0.20 | 0.14 | 0.28 | 0.15 |
| Everything else | 1.68 | 1.69 | 1.96 | 1.83 |
| Whole frame | 22.76 | 20.49 | 22.53 | 20.25 |

- Triangles in the frame: 6.82M -> 5.14M (high), 6.58M -> 4.46M (low), from
  18f0398bf (fine blades drop a bend by screen size).
- Clouds plus shadows: 5.48 -> 4.79 (high), 5.28 -> 4.28 (low), from
  d39fb4162. The frame was steady across the three full readings, but the
  march resolution the adaptive pass chose under a frozen clock was not
  read, so the cloud figure may differ in flight.
- The low stop's camera settled about 5 m higher than in the earlier run
  ((-124.9, 114.4, 613.6) against (-123.2, 109.5, 618.0)), so its land
  figure is not an exact pair.
- High stop against main 790afc387 (21.72) and 2026-12-03 (18.98): 20.49.

## Flights: this branch at d39fb4162 against 2026-12-10 (42d8878c2)

Both flown by the user on Nahanni, saved settings (dynamic resolution on),
different paths, both short. 42d8878c2 was run in this worktree with
kernels built at that commit (`native_stamp.py` current). It compares the
whole game then and now, not one change: the valley has far more in it
today.

| | 42d8878c2 (10 Dec) | d39fb4162 |
|---|---|---|
| Flight length (s) | 85 | 64 |
| Average frame rate | 81.1 | 68.5 |
| Median frame (ms) | 12.2 | 14.0 |
| 3D scale | 58-75%, mean 65% | 50% throughout |
| GPU per frame at that scale (ms) | 11.99 | 13.15 |
| Tick (ms) | 4.52 | 5.61 |
| Worst frame (ms) | 43 | 122 |
| Frames over 25 ms | 4 | 124 |
| Frames over 50 ms | 0 | 6 |
| Draw calls / objects | 1,322 / 1,812 | 1,635 / 2,182 |
| Pipelines compiled in flight | 23 | 204 |
| Near grass wait, median / p90 (s) | 0.20 / 0.98 | 0.32 / 0.70 |
| Near grass drawn at (m) | 72 | 89 |

- The d39fb4162 flight against b7523b186's: 68.5 fps against 69.6, GPU
  13.15 ms against 13.40, still at the 50% scale floor. The 2.2 ms saved at
  the frozen stops at 100% scale did not lift the scale off its floor in
  this flight.
- Frames over 25 ms on d39fb4162: 124 in 64 s. The worst were outside the
  tick with few or no pipelines (122, 105 and 94 ms around (-200, 3280),
  20-23 s into the flight), one with 73 pipelines (106 ms at (237, 1143)),
  and spectators steps of 37 and 16 ms.
- On 42d8878c2 near-grass waits were already about what they are now (pool
  share 46% then), so streaming latency is not what regressed since
  10 December; frame cost, scale and hitches are.
- The user reported the grass looking shorter on d39fb4162. Not verified.
  Candidates: 18f0398bf (the simpler fine blade at distance) and
  b04a1d703 (`FAR_LOD` 100 -> 68 m, `FAR_LOD2` 125 -> 96 m).
  `--grass-fine-lod=0` turns the first off.
- The first launch of 42d8878c2 hung 18.7 s into the flight at about
  (-91, 429, 3358): main thread stopped, about three threads busy. It did
  not repeat in a headless 2,500-frame run, a windowed replay of that route
  or a second flown flight. The save data was written by today's build;
  untested as a cause.

## GPU by layer: 2026-12-10 (42d8878c2) against this branch at d39fb4162

42d8878c2 measured today at the same two frozen stops, same driver, 100%
scale, kernels built at that commit, one run per stop. Cameras match the
d39fb4162 runs to a few centimetres (high (-160.67, 96.26, -796.92), low
(-124.94, 114.40, 613.58)). Whole frame A-B-A on 42d8878c2: high 18.07,
18.29, 18.23; low 16.20, 16.14, 16.07.

| Layer (ms) | High, 10 Dec | High, d39fb4162 | Low, 10 Dec | Low, d39fb4162 |
|---|---|---|---|---|
| Grass | 7.31 | 7.57 | 4.98 | 5.62 |
| Land | 4.31 | 5.42 | 4.87 | 5.64 |
| Clouds | 2.04 | 2.77 | 2.17 | 2.53 |
| Sun shadows | 1.76 | 2.02 | 1.68 | 1.75 |
| Placed pieces | 0.26 | 0.02 | 0.19 | 1.97 |
| Trees | 0.59 | 0.86 | 0.53 | 0.76 |
| Sea plane | 0.54 | 0.14 | 0.54 | 0.15 |
| Everything else | 1.26 | 1.69 | 1.24 | 1.83 |
| Whole frame | 18.07 | 20.49 | 16.20 | 20.25 |
| Triangles | 6.57M | 5.14M | 5.41M | 4.46M |
| Draw calls | 998 | 1,173 | 863 | 1,104 |

| Hidden alone (ms saved) | High, 10 Dec | High, d39fb4162 | Low, 10 Dec | Low, d39fb4162 |
|---|---|---|---|---|
| Land | 4.9 | 5.2 | 4.3 | 5.1 |
| Grass | 5.0 | 1.1 | 2.6 | -0.5 |

- Growth since 10 December: +2.4 ms at the high stop, +4.1 ms at the low
  one.
- Placed pieces are the largest single rise at the low stop (+1.8 ms, from
  0.2). Which pieces was not split.
- Land is up 1.1 ms (high) and 0.8 ms (low).
- Grass hidden alone saved 5.0 ms (high) and 2.6 ms (low) on 10 December
  and saves 1.1 ms and nothing now, with the land's back-to-front figure
  up only about 1 ms. So the ground under the grass costs far more to
  paint when exposed than it did then. Not traced to a commit or to a
  part of `endless_ground.gdshader`.
- "Everything else" is up 0.4-0.6 ms, and the emptied scene itself reads
  0.76-0.77 ms on 10 December against 1.14-1.27 ms now: sky or post
  processing, not objects.
- Clouds remain 0.4-0.7 ms above 10 December after d39fb4162.
- Grass is within 0.3-0.6 ms of its 10 December figure, with fewer
  triangles in the frame.
- The sea plane reads 0.4 ms cheaper now at both stops.

## Flight on this branch at da8e9436e

One flown Nahanni flight, saved settings, 80 seconds (after 6db0054f6
grass restore, 2eef5b901 spectator pacing, da8e9436e Nahanni terrain shader
specialisation). The frozen stops were not rerun on this commit, so the
land shader's saving at 100% scale is unmeasured.

| | 42d8878c2 (10 Dec) | d39fb4162 | da8e9436e |
|---|---|---|---|
| Flight length (s) | 85 | 64 | 80 |
| Average frame rate | 81.1 | 68.5 | 68.8 |
| 3D scale once flying fast | 58-75% | 50% | 50% |
| GPU per frame at that scale (ms) | 11.99 | 13.15 | 13.11 |
| Tick (ms) | 4.52 | 5.61 | 5.69 |
| Frames over 25 ms | 4 | 124 | 133 |
| Frames over 50 ms | 0 | 6 | 17 |
| Worst frame (ms) | 43 | 122 | 121 |
| Pipelines compiled in flight | 23 | 204 | 263 |
| Near grass wait, median / p90 (s) | 0.20 / 0.98 | 0.32 / 0.70 | 0.34 / 0.87 |
| Near grass drawn at (m) | 72 | 89 | 98 |
| Far grass wait, p90 (s) | 1.22 | 2.06 | 5.01 |

In ten-second pieces (median frame ms / p95 / GPU / tick / scale):

| Flight time | da8e9436e | where |
|---|---|---|
| 0-30 s | 12.7-15.0 / 14-17 / 12.6-14.9 / 3.3-4.3 / 75-85% | slow, near the start, 410-425 m up |
| 30-40 s | 16.7 / 49.5 / 15.3 / 6.7 / 50% | 57 m/s, z 3370 to 3160, 426 to 350 m |
| 40-110 s | 12.4-14.5 / 15.6-21 / 11.1-14.3 / 4.2-6.2 / 50% | 55-63 m/s, descending the valley |

- No change in flight from d39fb4162: same frame rate, same GPU time at
  the same 50% floor. The scale dropped to the floor as soon as the plane
  flew fast and never recovered; on 42d8878c2 a similar path held 58-75%.
- A repeating bad stretch: frames of 121, 108 and 102 ms outside the tick
  at (-110, 3159) to (-94, 3293), 350-390 m, with 0-5 pipelines, local pace
  22-34 ms. The d39fb4162 flight had 122, 105 and 94 ms frames at
  (-202, 3280) and (-159, 3379). The 42d8878c2 flight crossed z 3430 to
  3060 with p95 under 18 ms. Untraced; outside the tick and not shader
  compiles, on the render side or the GPU.
- Spectators: no spectators step among the worst frames (it was 37-40 ms on
  the two flights before). A portrait request was followed by a 79 ms frame
  with 67 pipelines, and a flyby request by a 38 ms frame.
- Far grass p90 wait rose to 5.01 s with the 100 m and 125 m transitions
  restored (queue share 82%).
- The tick is 1.1-1.2 ms above 42d8878c2 in every PR flight.
- No script errors. Whether the grass looks its old height again was not
  confirmed by the user.

## Flight logs in the repo

`docs/perf/2026-12-18/` holds the flown flights as per-frame csv (time,
position, speed, frame, tick and GPU ms, pipelines, draws, 3D scale) with
their hitch and streaming reports, and a README listing the spots that
repeat. A second flight on da8e9436e (flight 4, 78 s): 70.9 fps, GPU
13.06 ms, scale 50-58%, 38 frames over 25 ms and 2 over 50 (133 and 17 in
flight 3), worst 107 ms with 75 pipelines after a portrait request at
(231, 1118). The 100 ms frames near z 3200-3300 did not appear; a run of
38-52 ms frames did at (-118, 3011) to (-122, 2983). Near grass p90 0.66 s,
far grass p90 3.14 s.

## GPU bisect, 10 December to the branch tip (stopped before narrowing)

An agent measured first-parent commits at the two frozen stops, kernels
built per commit, one run each, then was stopped at the user's request
before narrowing each step to one commit. Raw rows (all layers, hidden-alone
figures, draws, triangles, camera): `docs/perf/2026-12-18/gpu-bisect-results.txt`.
"Tip" is 8f1c6f6b3, which has da8e9436e (the Nahanni terrain shader
specialisation) and 6db0054f6 (full grass geometry restored).

Whole frame and the layers that moved, 100% scale, high / low stop (ms):

| Commit | Date | Frame | Grass | Land | Clouds | Placed | Empty scene |
|---|---|---|---|---|---|---|---|
| 42d8878c2 | 12-10 23:17 | 18.2 / 16.2 | 7.0 / 4.9 | 4.4 / 4.8 | 2.0 / 2.3 | 0.2 / 0.2 | 0.76 / 0.78 |
| 7487944f0 | 12-14 13:16 | 18.9 / 16.5 | 7.5 / 5.4 | 4.6 / 5.2 | 1.9 / 1.9 | 0.2 / 0.1 | 0.75 / 0.79 |
| 5a414819e | 12-14 13:55 | 19.8 / 17.4 | 7.9 / 5.5 | 4.9 / 5.4 | 2.1 / 2.4 | 0.1 / -0.1 | 0.76 / 0.78 |
| e63d54a89 | 12-14 14:17 | 19.5 / 17.4 | 7.9 / 5.6 | 4.8 / 5.5 | 1.9 / 2.0 | 0.1 / 0.0 | 0.76 / 0.78 |
| 5b0adfcb1 | 12-14 14:20 | 20.7 / 17.8 | 8.4 / 6.0 | 5.1 / 5.5 | 2.0 / 2.3 | -0.1 / 0.1 | 0.76 / 0.79 |
| 39ee88f0e | 12-14 16:07 | 21.0 / 18.6 | 8.9 / 5.9 | 4.8 / 5.5 | 2.6 / 2.5 | 0.2 / 0.1 | 0.78 / 1.16 |
| dbc16dd0d | 12-15 13:01 | 20.9 / 18.8 | 8.4 / 5.9 | 4.8 / 5.3 | 3.3 / 3.1 | -0.1 / 0.2 | 0.78 / 1.16 |
| b2376653d | 12-16 19:33 | 23.6 / 21.4 | 8.9 / 6.0 | 7.0 / 7.8 | 2.7 / 2.9 | -0.1 / 0.0 | 0.73 / 1.17 |
| 1e2674e2e | 12-17 00:25 | 23.2 / 21.2 | 8.7 / 5.9 | 6.8 / 7.9 | 2.8 / 2.8 | 0.0 / 0.0 | 0.73 / 1.15 |
| 78bd2cfe6 | 12-18 13:51 | 24.4 / 23.5 | 8.3 / 6.0 | 8.1 / 10.0 | 2.9 / 2.4 | 0.2 / 0.1 | 0.76 / 1.15 |
| 790afc387 | 12-18 17:19 | 21.7 / 22.3 | 8.1 / 6.7 | 5.5 / 6.7 | 3.2 / 2.7 | -0.2 / 1.1 | 1.20 / 1.42 |
| tip 8f1c6f6b3 | 12-18 21:46 | 18.9 / 17.5 | 8.2 / 6.4 | 3.1 / 3.3 | 2.7 / 2.6 | 0.0 / 0.8 | 1.15 / 1.27 |

The two ends at 50% scale, where the user's flights sit (ms):

| Layer | High 10 Dec | High tip | Low 10 Dec | Low tip |
|---|---|---|---|---|
| Grass | 5.86 | 7.65 | 4.50 | 6.15 |
| Land | 2.25 | 1.38 | 2.47 | 1.45 |
| Clouds | 1.21 | 2.07 | 1.18 | 1.80 |
| Sun shadows | 1.22 | 1.14 | 1.00 | 1.02 |
| Everything else | 1.70 | 1.54 | 1.42 | 1.65 |
| Whole frame | 12.24 | 13.78 | 10.57 | 12.07 |

What the rows show (one run each, none confirmed against a parent):

- At the tip the frame at 100% scale is 0.7 ms (high) and 1.3 ms (low)
  above 10 December. Land is now below its 10 December figure (3.1-3.3
  against 4.4-4.8), so da8e9436e more than undid the land rise.
- At 50% scale the tip is 1.5 ms above 10 December at both stops, and it is
  grass (+1.7-1.8) and clouds (+0.6-0.9); land is 0.9-1.0 below. Grass
  barely shrinks with resolution (8.2 ms at 100%, 7.7 ms at 50% at the high
  stop): its cost is geometry, not pixels. This is the cost that keeps the
  user's dynamic scale at the floor.
- Grass: rises across the 14 December commits, 7.0 -> 7.5 at 7487944f0,
  7.9 by 5a414819e, 8.4 at 5b0adfcb1 (high stop); triangles 6.52M -> 7.20M
  at 5b0adfcb1. At the tip triangles are 7.41M (high) and 6.60M (low)
  against 6.52M and 5.41M on 10 December.
- Land rose in two steps, neither narrowed: +2.2 / +2.6 ms between
  dbc16dd0d and b2376653d (71 first-parent commits), and +1.3 / +2.1 ms
  between 1e2674e2e and 78bd2cfe6 (12 commits). It fell at 790afc387
  (the range holding 9918a92e2) and again at da8e9436e.
- Clouds: 2.0 -> 2.6 at 39ee88f0e and 3.3 at dbc16dd0d (high stop); 2.7 at
  the tip.
- The emptied scene: 0.78 -> 1.16 ms at the low stop at 39ee88f0e (morning
  mist and river ribbons on by default), and 0.76 -> 1.20 at the high stop
  by 790afc387.
- Placed pieces at the low stop: zero through 78bd2cfe6, 1.1 ms at
  790afc387, 0.8 ms at the tip.
- Launching the tip with the agent's "_nograss" flags changed nothing
  (18.8 / 17.5); which flags it passed was not recorded here.
- 514a902e6 failed to run (not looked into). The low-stop camera differs by
  0.1 m in height between old and new commits.

## Flight on this branch at b1a4ce938

One flown Nahanni flight, saved settings, 99 seconds, after fc2ec1649
(gorge ruin models), 0c95884f9 (oats on simpler blades, less mist and
waterfall work) and f418d222d (terrain shader). Log and report:
`docs/perf/2026-12-18/flight-5-b1a4ce938`. The frozen stops were not rerun
on this commit.

| | 42d8878c2 (10 Dec) | da8e9436e (flight 4) | b1a4ce938 |
|---|---|---|---|
| Flight length (s) | 85 | 78 | 99 |
| Average frame rate | 81.1 | 70.9 | 74.0 |
| 3D scale once flying | 58-75% | 50%, briefly 58% | 50% (58% of frames), 58% (42%) |
| GPU per frame at that scale (ms) | 11.99 | 13.06 | 12.61 |
| Tick (ms) | 4.52 | 5.72 | 5.66 |
| Frames over 25 ms | 4 | 38 | 14 |
| Frames over 50 ms | 0 | 2 | 1 |
| Worst frame (ms) | 43 | 107 | 108 |
| Near grass wait, median / p90 / max (s) | 0.20 / 0.98 / 1.66 | 0.33 / 0.66 / 1.36 | 0.31 / 0.59 / 1.09 |
| Far grass wait, p90 (s) | 1.22 | 3.14 | 3.96 |

- First branch flight where the dynamic scale left the 50% floor for a
  large share of the flight, and the highest frame rate on the branch.
  Still below 10 December on scale and frame rate.
- The worst frame is again the pipeline compile after a spectator portrait
  request: 108 ms, 73 pipelines, at (266, 1092); a 48 ms frame with 12
  pipelines follows at (226, 1028).
- New in the hitch list: four frames of 41-43 ms at (508-579, 362-365),
  121 m, with the `hud` part of the tick at 25-27 ms, two of them the tick
  after a portrait request. Not looked into.
- The tick is unchanged at about 1.2 ms above 10 December.
- No script errors. One flight on a path of the user's choosing; the
  difference from flight 4 includes path and chance.

## Open, in rough order of size

1. Nahanni grass at 8.1 ms and clouds at 3.2 ms on the GPU (the 14 December
   defaults); the map sits at the dynamic resolution floor.
2. Streaming on 4 threads; the per-task meadow ponds; the shared grass grid;
   the GDScript bakes and flower pass.
3. Placed kinds other than `flight_gate` still build in one frame.
4. The (-80, 3994) GPU-side frame on Nahanni.
5. The spectators hitch and its pipeline compile on the isles.

## Notes for whoever picks this up

- `tools/frame_pacing.py` opens the game even with `--help`.
- The main checkout's kernel DLLs may be older than the C++; check
  `python tools/native_stamp.py` before trusting a flight from it.
  `tools/worktree.py setup` copies whatever the main checkout has.
- Old commits hang in `land.prime` with a kernel DLL from another date, and
  the GDScript fallback did not finish loading in four minutes; bisecting
  needs a DLL built at that commit.
- The throwaway drivers were left in the measuring worktree's `scratch/`
  (git-ignored): `gpu_acct.gd` (frozen-stop layers), `isles_acct.gd`,
  `route_replay.gd` and `route_rt.gd` (replays), `probe.gd` and
  `wait_report.py` (worker timing).
