# Western Isles bridges

On seed 1 with the islands enabled, add these flags to `./run-stunt-park.command` or its Windows counterpart. Hold boost and fly level. Heights are metres above sea level.

| Bridge | Approach | Midspan clearance | Next opening |
|---|---|---|---|
| split | `--at=2070,4410 --alt=19 --heading=0` | 43.8 m | Split arch |
| west | `--at=1510,4440 --alt=19 --heading=90` | 37.0 m | Weave arch |
| fold | `--at=2040,1930 --alt=19 --heading=180` | 39.6 m | Fold arch |
| saddle | `--at=3160,1870 --alt=16 --heading=270` | 29.0 m | Westbound channel |

`game.isle_bridges.spans[id]` has world points `a`, `b`, `center` and a posed `keeper` (ParkPerson). Use `game.isle_bridges.passed(id,was,now)` on consecutive flying frames. Both directions count through the middle 70% of the opening. For a photo of the exit, lean the eye 2.2 m off the deck in the direction of flight.

Headless import and park smoke passed. The bridge worktree's scratch/bridge/flights.gd passed 25 checks on all four approaches, spectators, solids, invalid passes and a direct bush-plane rebound. No known broken tests. Full suite and Windows unverified.
