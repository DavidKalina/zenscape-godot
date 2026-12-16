# Northern Kestrel flights

> Archived for the two-region build at `c038074b`. These flights are outside the current Western Isles map.

Use `./run-stunt-park.command` with one set of flags. All four start in flight.
The first two run upstream in order. Continue east past the falls to reach Hook Lake.
Twin Pass starts above the far bank and descends toward the lake.

| Place | Launch flags | Line |
| --- | --- | --- |
| Needle Gorge | `--at=11739,3620 --alt=30 --heading=347` | Skim the river under the flags. Bank right with the bend through both pairs of posts. |
| Kestrel Falls | `--at=12289,2643 --alt=27 --heading=85` | Stay level under the first flags, then pull up immediately. Clear the rope at the lip and roll above the rapids. |
| Hook Lake | `--at=13680,1920 --alt=34.6 --heading=102` | Hold boost and fly level across the green balloon. Follow the bounce through the gold koi, then dip under the line. |
| Twin Pass | `--at=15200,1180 --alt=22 --heading=231` | Cross above the high flags. Lose about 110 m before the posts, then bank left and keep descending under the last flags. |

The lane's `scratch/gorge.gd` finds these four flights by spectator name.
In the gorge checkout see `scratch/routes12.png` for the first two flights,
the top half of `scratch/routes14.png` for Hook Lake and `scratch/routes15.png`
for the revised Twin Pass. Local indices change on merge.
