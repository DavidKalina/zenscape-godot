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
