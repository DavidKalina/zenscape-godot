# Kestrel Range

> Archived for the two-region build at `c038074b`. These flights are outside the current Western Isles map.

Fly east from Festival near Z 4100. Allow 4.4 km over open water. The new
land extends roughly from X 8430 to 16830 and Z −510 to 8270. For the last
leg try `./run-stunt-park.command --at=8020,4100 --alt=85 --heading=90`.
All Y below are world heights. Sea level is −40.

- Follow the estuary (9216,4115) to the fork (10711,4202). The low meadow
  centres on (10520,3945), Y 22. Land east on heading 90 from (10410,3945)
  with `--alt=7`.
- North into the gorge, the water threads (11326,3700), (11572,3788),
  (11740,3601), (11686,3391), (11793,3216), (12032,3146), (12219,2995),
  (12259,2760), then (12481,2628). For the drop try
  `--at=12436,2626 --alt=25 --heading=84` and pull up before X 12510.
  The sheet spills west at (12700,2605) from Y 215 to 141. The hooked lake
  lies above it at (14148,2029), Y 310.
- South from the fork, swing out to (11730,5192) and back to (12545,4876).
  The upper meadow centres on (13320,4660), Y 199. Approach from (13210,4670)
  with `--alt=7 --heading=85`. Continue up to the saddle (14600,4173)
  and over to the far coast, or cross the ridge to the fjord (13205,6470).

Keep both approaches clear along `meadow_glides` in `kestrel_range.gd`.
Its river control points precede the warp. For placements use
`Gorge.to_world(Vector2(x,z),1,39.0)` at seed 1 and sample `field.shape`
for river height and width. The falls already have a curtain in `piece_dress.gd`.
No snow on this map.

Headless smoke ran 400 frames. The play driver landed and took off in both
meadows, pulled over the falls and flew across the old boundary. Rendered
stills in the range checkout include `scratch/review/{drop,green,bowl,divide,lake}.png`.
Use an up-to-date native kernel. The old v12 library falls back to slower
scripted terrain. The checked arm64 build in this worktree is v20.
