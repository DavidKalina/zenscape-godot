# Flown Nahanni flight logs, 2026-12-18

Flights the user flew (`--no-title --world=nahanni`, saved settings: Full
preset, 2560x1440, G-Sync, dynamic resolution on), one per commit. The
findings drawn from them are in `docs/handoff-perf-findings-2026-12-18.md`.

| File | Commit | Seconds |
|---|---|---|
| `flight-dec10-42d8878c2` | 42d8878c2 (2026-12-10) | 85 |
| `flight-1-b7523b186` | b7523b186 | 89 |
| `flight-2-d39fb4162` | d39fb4162 | 64 |
| `flight-3-da8e9436e` | da8e9436e | 80 |
| `flight-4-da8e9436e` | da8e9436e | 78 |
| `flight-5-b1a4ce938` | b1a4ce938 | 99 |

Each flight has two files:

- `.csv`: one row per frame, cut down from the game's frame log. `t`
  seconds since launch; `frame`, `tick`, `render_cpu`, `render_gpu` in ms
  (`frame` is stamped at the end of the tick); `pipelines` compiled that
  frame; `draws`, `objects`; `x`, `y` (height), `z` in metres; `speed` m/s;
  `scale` the 3D scale in percent. The per-part tick columns were dropped.
- `.report.txt`: `tools/frame_report.py --skip 20` and
  `tools/stream_report.py` on the full logs: totals, each hitch with its
  coordinates and cause, and streaming waits per layer.

The csv is enough to fly the same path again: a driver that sets the
plane's position from `x,y,z` row by row reproduced hitches earlier today
(the throwaway one was `scratch/route_replay.gd`, not committed).

Spots that repeat across flights:

- Frames of 94-122 ms outside the tick, few or no pipelines, between
  about (-200, 3380) and (-94, 3160) at 350-420 m: flights 2 and 3. Flight
  4 had 38-52 ms frames at (-118, 3011) to (-122, 2983), 283-295 m. The
  10 December flight crossed the area with none.
- A frame of 106-112 ms with about 75 pipelines near (231-248, 1118-1143),
  170-180 m: flights 1, 2, 4 and 5 (flight 5: 108 ms, 73
  pipelines, at (266, 1092)). Flight 3 had its one (79 ms, 67
  pipelines) at (418, 691). In flights 3 and 4 the log marks a spectator
  portrait requested the tick before; the older logs do not record that.
