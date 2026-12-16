# Western Isles and Kestrel Range

Play `codex/isle-circuits` with `./run-stunt-park.command meadow` on Mac or `.\run-stunt-park.cmd meadow` on Windows. The normal flight game uses this world too. The park launcher fixes the light and weather. The plane is parked at Last Meadow. Press Space to roll.

**M then F** opens the [chart index](circuits-chart.md) on the nearest unfinished request. Browse with F and R, press N to return to the nearest, Tab to hide and M to resume. Fly through the first opening in the indicated direction. No acceptance or timer. Use `--park-guide` for written hints in flight. Reprints count once on the chart.

## Where to fly

Append any one of the following words to the park launcher. The shortcuts in each row follow the chart numbers.

| Flights | Starts | Line |
| --- | --- | --- |
| 1–6 | `crown` `gates` `camper` `balloon` `bridge` `pier` | The original six. The first three still ask you to land for the print. |
| 7–10 | `ferry` `festival` `lamps` `tide` | Roll after West Bridge, thread three koi, climb out of the Fold, skim South Sound. |
| 11–14 | `north` `saddle` `castellan` `shoals` | Climb between stone piers, follow a gold koi out of Saddle Sound, dive out of the keep, roll off the shoals. |
| 15–18 | `relay` `buoys` `mouth` `post` | [Cross the channel and land](circuits-journey.md). Hold Space from the start of the Relay for the two balloon bounces. |
| 19–22 | `gorge` `falls` `hook` `pass` | [Follow the northern river](circuits-gorge.md). Pull up just after the first bunting at the 74 m falls. |
| 23–26 | `fork` `bush` `weaver` `sickle` | [Fly the south](circuits-valley.md). At High Meadow stop within 90 m of the tent, then take off through the far posts. |

Fly east from the festival near Z 4100. The first shore of the [new range](circuits-range.md) is about 4.4 km away. Use `range` to start just offshore. The two regions share the same flight. No snow. All [four bridges](circuits-bridges.md) have ramps on dry ground. Fold moved 16 m north and Saddle 6 m west.

## The crowd

Try `pier` straight, then add Z rolls on approach. Roll after the flags on both flights. [The spectators](circuits-crowd.md) respond to speed near people, close calls and extra moves with up to three red hearts, bigger gestures, jumps and applause. Excitement cools during a quiet stretch and resets on landing. The gold heart marks completion. Both lines earn the same photograph and paint.

## Checks and limits

All 26 requests were flown through the controls. The 20 new requests had rendered photo and paint checks. The final crossing took 1:58 over 6.03 km with four consecutive finishes, a full stop and no crash. The one-hour target includes discovery, lining up and retries. A full human session remains unmeasured.

The 400-frame smoke, title and takeoff, course resets, both chart sizes and bridge contacts passed. A scratch album check used stand-in prints for all 26 reward keys. Real prints from Hook Lake and South Fork reloaded separately with both paints. The chart can show paper briefly while the initial survey runs. Some capture exits reported shader cleanup warnings. Very short bridge probes crashed on teardown, then passed with scene warmup. No known broken tests. The full suite, Windows execution, audio mix and physical controller remain unverified.

This checkout has the local v20 terrain kernel. Rebuild stale v12 binaries in other checkouts to avoid the slower script fallback. The binary and scratch drivers stay local. See [flight authoring](circuits-flights.md) for the course data.
