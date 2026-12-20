# Flown Nahanni flights on Windows, 2026-12-19

Flown by the user on the Windows PC (RTX 4070 SUPER, 2560x1440, G-Sync,
Full preset, saved settings with dynamic resolution on),
`--no-title --world=nahanni`. One flight per commit, different paths.
File layout and columns as in `docs/perf/2026-12-18/README.md`, plus the
`hud` and `figure` parts of the tick in ms.

| | 42d8878c2 (10 Dec) | main 1010f3dd0 | PR 73 06b55a2c5 |
|---|---|---|---|
| Flight length (s) | 85 | 121 | 108 |
| Average frame rate | 81.1 | 72.8 | 73.3 |
| Median frame (ms) | 12.2 | 13.61 | 13.43 |
| GPU per frame at the scale flown (ms) | 11.99 | 13.14 | 13.10 |
| 3D scale after the first fifth | 58-75% | 50% on every frame | 50% on 72%, 58% on 21%, 67-75% on 6% |
| Tick (ms) | 4.52 | 5.39 | 5.22 |
| Worst frame (ms) | 43 | 181 | 49 |
| Frames over 25 / 33 / 50 ms | 4 / 1 / 0 | 17 / 9 / 2 | 11 / 2 / 0 |
| Pipelines compiled in flight | 23 | 269 | 76 |
| `hud` worst frame (ms) | - | 26.8 | 1.41 |
| `figure` worst frame (ms) | - | 165.9 | 30.1 |
| Draw calls | 1,322 | 1,692 | 1,655 |
| Near grass wait, median / p90 / max (s) | 0.20 / 0.98 / 1.66 | 0.27 / 0.42 / 6.81 | 0.29 / 0.46 / 0.70 |
| Far grass wait, p90 (s) | 1.22 | 1.17 | 0.54 |

Main 1010f3dd0:

- 181 ms at (-63, 3253), 377 m, 24 s in: `figure` 165.9 ms in the tick.
- 101 ms at (236, 1102): 73 pipelines the tick after a portrait request.
- Five frames of 39-41 ms at (116-122, 1735-1783): `hud` 24.8-26.8 ms.

PR 73 06b55a2c5:

- No frame over 50 ms. No frame in the hitch list follows a portrait
  request, and the log does not show whether a portrait was requested in
  this flight, so the pipeline fix is consistent with the flight but not
  proven by it.
- `hud` never exceeded 1.41 ms.
- GPU per frame is unchanged from main (13.10 against 13.14 ms); the scale
  rose above the 50% floor on 28% of frames where main's flight never
  did. Different paths, one flight each. The frozen-stop layer table was
  not rerun on this commit, so the distant grass saving on this PC is
  unmeasured.
- Worst frames: 49 ms at (416, 1230) with `figure` 30.1 ms, then 47 ms
  outside the tick (render CPU 10.2 ms on the next sample); `placed`
  17.2 ms at (-61, 2781); `birds` 17.1 ms at (165, 2161).
- Whether the grass looks shorter at distance with the 68 m and 96 m
  transitions (the user's remark on the earlier PR) was not confirmed.

## PR 73 e5821517f (grass height restored, shared wind map for far grass)

Files: `flight-pr73-e5821517f.csv`, `flight-pr73-e5821517f.report.txt`.

| | PR 73 06b55a2c5 | PR 73 e5821517f |
|---|---|---|
| Flight length (s) | 108 | 136 |
| Average frame rate | 73.3 | 74.8 |
| Median frame (ms) | 13.43 | 13.24 |
| GPU per frame at the scale flown (ms) | 13.10 | 12.62 |
| 3D scale after the first fifth | 50% on 72%, 58% on 21%, 67-75% on 6% | 50% on 34%, 58% on 66% |
| Tick (ms) | 5.22 | 5.69 |
| Worst frame (ms) | 49 | 42 |
| Frames over 25 / 33 / 50 ms | 11 / 2 / 0 | 4 / 2 / 0 |
| Pipelines compiled in flight | 76 | 82 |
| Draw calls | 1,655 | 1,752 |
| Near grass wait, median / p90 / max (s) | 0.29 / 0.46 / 0.70 | 0.28 / 0.43 / 0.86 |
| Far grass wait, p90 (s) | 0.54 | 1.52 |

- Different paths, one flight each; 1.5 fps is within what a different
  line gives. `--grass-wind-map=0` against the default was not measured
  at the frozen stops, so the wind map's own saving is unmeasured.
- The user paused for 193 s at t=81. It is one row in the CSV and is not
  in any figure above.
- Frames over 25 ms: 42 ms at (-89, -440) and 36 ms at (329, 291), both
  outside the tick, the second the tick after a portrait request;
  `birds` 16.4 ms at (164, 2147); `placed` 15.9 ms at (-76, 2780), the
  same place as in the 06b55a2c5 flight.
- The far grass wait p90 rose from 0.54 s to 1.52 s (queue 74% of it).
  One flight each, cause not looked at.
- No script errors.

## Frozen stops: what the 14 December grass set costs (06b55a2c5)

Method as in `docs/handoff-perf-findings-2026-12-18.md`: time stopped at
two camera positions, 2560x1440, 3D scale 50%, uncapped, whole frame GPU
ms. `--grass-oat=0` was a local switch that left the oat head quads out
of the near tuft; it is not in the branch.

| | low stop | high stop | triangles low / high |
|---|---|---|---|
| Default | 10.20 | 11.97 | 4.46M / 5.13M |
| Default, repeated | 10.19 | 12.63 | |
| Oat heads off | 10.17 | 11.85 | 5.45M / 6.28M |
| `--no-grass-study` | 10.15 | 11.91 | 5.45M / 6.28M |
| 10 December 42d8878c2 | 10.57 | 12.24 | |

| Layer, low / high (ms) | 10 December | 06b55a2c5 |
|---|---|---|
| Grass | 4.5 / 5.9 | 4.87 / 6.27 |
| Clouds | 1.2 / 1.2 | 1.67 / 1.87 |
| Land | 2.5 / 2.3 | 1.26 / 1.27 |
| Shadows | | 0.91 / 1.13 |

- Oat heads and the whole grass study set cost nothing measurable at
  these stops: every difference is inside the spread of the two default
  runs. A flight with oats off ran 77.0 fps against 73.3; that was the
  path.
- With oats or the study off the near tuft loses its LOD chain and draws
  a million more triangles for the same time, so triangle count is not
  what the grass costs here.
- At these two stops 06b55a2c5 is level with or under 10 December at 50%
  scale. Flown, it is not: 12.6-13.1 ms at 50-58% against 12.0 ms at
  58-75%. The difference is therefore in something the two frozen stops
  do not show. Not measured which; candidates are the spectator views
  (visible on 26% of frames in the e5821517f flight), content away from
  the two stops (river, falls, gorge ruins) and work that follows the
  plane.

## Replay of the e5821517f flight at fixed scales (579d660cb against 10 December)

`python tools/flight_scale.py` on the Windows PC, six passes, 2560x1440
output. Summary, the tool's comparison and the six reports are in
`replay-579d660cb/`; the per-frame logs were left out for size.

| Scale | 579d660cb fps / GPU ms / tick ms / draws | 42d8878c2 fps / GPU ms / tick ms / draws | GPU, current minus 10 Dec |
|---|---|---|---|
| 50% | 88.8 / 9.81 / 5.64 / 1,221 | 96.9 / 9.16 / 4.59 / 1,035 | +0.65 |
| 75% | 74.0 / 12.78 / 5.73 / 1,314 | 69.4 / 14.24 / 4.64 / 1,378 | -1.46 |
| 100% | 58.4 / 16.64 / 5.68 / 1,333 | 56.2 / 17.66 / 4.74 / 1,458 | -1.02 |

- The 50% row is not a like-for-like comparison. Mean draw calls per
  eighth of the route, 10 December: 50% scale 1394, 815, 789, 686, 639,
  1160, 1400, 1390; 75% scale 1505, 1139, 1371, 1290, 1390, 1529, 1401,
  1392. Same build, same route, about half the draw calls mid-route at
  the scale where it ran at 97 fps. The driver steps the flight 1/60 s
  per rendered frame with no cap, so above 60 fps the plane covers
  ground faster than wall time while streaming keeps wall time. That
  reading fits the numbers; the stream logs were not written, so it is
  not proven. A 60 fps cap or wall-clock stepping would remove it.
- Three passes of current at 50% across attempts gave 76.0 fps / 12.13
  ms / 1,681 draws, 87.5 / 9.95 / 1,243 and 88.8 / 9.81 / 1,221. The
  first differs from the other two by 2 ms; cause not known.
- At 75% and 100% draw calls are close between builds, and the branch is
  1.0-1.5 ms cheaper on the GPU than 10 December. On the last eighth of
  the route the branch draws about 1,000 against 1,400 at every scale.
- The tick is 0.9-1.1 ms dearer than 10 December at every scale.
- Two changes were needed to run it here, both in this commit:
  `--win-ontop=0` (the always-on-top flag turns a borderless 2560x1440
  window into 2560x1438 on Windows, measured with a bare probe, and the
  size check then fails), and an allowance for 10 December's first log
  row, which carries the frames drawn before the log opened in `drawn`
  and is dropped by `frame_report.load`.

## Real-time replay (6c57714de against 10 December)

`python tools/flight_scale.py` after the change to wall-clock stepping.
Summary, comparison, matched and coverage tables and the six reports are
in `replay-6c57714de/`; per-frame and stream logs were left out for size.

Whole route, 135.7 measured seconds per pass:

| Scale | 6c57714de fps / GPU ms / tick ms / render CPU ms / draws | 42d8878c2 fps / GPU ms / tick ms / render CPU ms / draws | Frame, current minus 10 Dec |
|---|---|---|---|
| 50% | 76.2 / 12.36 / 5.55 / 1.73 / 1,738 | 86.6 / 11.28 / 4.29 / 1.46 / 1,450 | +1.58 |
| 75% | 65.5 / 14.70 / 5.86 / 1.78 / 1,758 | 70.0 / 14.13 / 4.56 / 1.51 / 1,453 | +0.98 |
| 100% | 56.7 / 17.15 / 5.85 / 1.57 / 1,534 | 57.1 / 17.37 / 4.84 / 1.52 / 1,437 | +0.15 |

Matched seconds only (50 of 135, so the tool marks it partial), current
minus 10 December: GPU +0.86 / +0.23 / +0.40 ms and tick +1.15 / +1.16 /
+1.14 ms at 50 / 75 / 100%.

- The tick is 1.0-1.3 ms dearer than 10 December at every scale, whole
  route and matched. Not broken down by part here.
- The GPU difference is about 1 ms at 50% and gone at 100% on the whole
  route. The branch issues about 290 more draw calls (20%) at 50% and
  75%.
- Excluded seconds by reason: 46 "current inconsistent draws/objects"
  (current-100 averages 1,534 draws against 1,738 and 1,758 at the other
  scales; cause not looked at), 22 "large cross-build draw difference",
  20 "terrain LOD mismatch" (8 of them with both), 5 missing far grass
  or bloom.
- Repeatability: an aborted run just before gave current-50 76.1 fps /
  12.38 ms and dec10-50 85.8 fps / 11.41 ms.
- That run aborted in dec10-75 with "scale or position changed" at tick
  3811, plane at (345.9, 222.1, 1689.0), scale 0.75: something in the
  10 December build moved the plane for a frame. It did not recur in the
  next run. Cause not known.
