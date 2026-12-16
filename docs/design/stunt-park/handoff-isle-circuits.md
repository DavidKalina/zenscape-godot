# Western Isles

Play `codex/isle-circuits` with `./run-stunt-park.command meadow` on Mac or `.\run-stunt-park.cmd meadow` on Windows. The normal flight game uses this world too. The park launcher fixes the light and weather. The plane is parked at Last Meadow. Press Space to roll.

**M** opens [Spectator mail](circuits-chart.md). Click a flag to read a note and see its course. Click again for a closer look. F picks the nearest unfinished flight, then R and F browse. N returns to the nearest. Tab puts away the flags and M resumes. No acceptance or timer. Use `--park-guide` for written hints in flight. The green flags have scrapbook prints.

## Where to fly

Append any one of the following words to the park launcher. The shortcuts in each row follow the chart numbers.

| Flights | Starts | Line |
| --- | --- | --- |
| 1–6 | `crown` `gates` `camper` `balloon` `bridge` `pier` | The original six. The first three still ask you to land for the print. |
| 7–10 | `ferry` `festival` `lamps` `tide` | Roll after West Bridge, thread three koi, climb out of the Fold, skim South Sound. |
| 11–14 | `north` `saddle` `castellan` `shoals` | Climb between stone piers, follow a gold koi out of Saddle Sound, dive out of the keep, roll off the shoals. |

All [four bridges](circuits-bridges.md) have ramps on dry ground. Fold moved 16 m north and Saddle 6 m west.

## The crowd

Try `pier` straight, then add Z rolls on approach. Roll after the flags on both flights. [The spectators](circuits-crowd.md) respond to speed near people, close calls and extra moves with up to three red hearts, bigger gestures, jumps and applause. Excitement cools during a quiet stretch and resets on landing. The gold heart marks completion. Both lines earn the same photograph and paint.

## Checks and limits

All 14 requests fit on one chart. Kestrel and the two channel flights are out of play. Their source data is parked. Commit `c038074b` has the full two-region build. Earlier photos and paints stay in the player's save. Only current flights count on the chart.

After the cut, the 400-frame smoke, all four bridge flights, Split retry, restored boundary, snow settings, former eastern seabed, chart browsing and older album checks passed. Checked all 14 flags through map input, with keyboard and controller browsing, zoom, drag, mouse restoration and photo counts. Inspected the full chart, postcards and quiet map at 1440 × 900 and after resizing to 960 × 600. The rendered run reported a shader cleanup warning at exit. No known broken tests. No full suite or Windows run.

This checkout has the local v20 terrain kernel. Rebuild stale v12 binaries in other checkouts to avoid the slower script fallback. The binary and scratch drivers stay local. See [flight authoring](circuits-flights.md) for the course data.
