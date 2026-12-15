# Stunt Park · Western Isles

Run `./run-stunt-park.command` on macOS or `run-stunt-park.cmd` on Windows. The default is a northbound approach 35 m above the water. Press M for the chart. Use a first argument to change the start.

| Start | Location |
| --- | --- |
| split | Low line through the Split Headland |
| meadow | Parked above the bay at the Last Meadow |
| strand | Northbound over the landing beach past the windsock |
| fold | Northbound between the fins and the high grassy shelf |
| drums | Through the breaking reef off the northwest shore |
| crossing | The earlier Three Regions flight |

The park uses seed 1 and `--world=stunt_park`. The regular flight launcher is unchanged. The island runs roughly 6 km north to south. The headland and meadow retain their coordinates. The Drums moved to (950, 1300) in the park alone. The western ridge and Strand meet in the same field used for ground, horizon and flight. Coastal rocks use the boulder switch independently of the old Peak.

The two terrain lanes live in `scripts/endless/world/stunt_park/`. The profile controls lighting overrides, terrain bounds and dressing. The coast sites place the cottages, dry stone enclosure and windsock. When the coastline changes, rebake the north-up chart via `python3 tools/map_bake.py --park --step 8 --px 2040` with NumPy and Pillow available, then import headlessly. Keep the bake bounds and map_page.gd in sync.

Headless import and 400-frame smoke passed. Real flight input cleared the Split, the Fold and the Drums. The Strand check sampled a 520 m by 48 m dry strip and landed with brake and pitch input. The sampled north–south line at x = 2110 stayed above water from z = 1550 through 6100. The terrain chart opened with M. Local drivers, captures and logs are under `scratch/park/`. No known broken tests identified. The full suite and Windows launcher were not run.

The east is placeholder mountain terrain across the sound. The northern crown has a first contour only. The Skylight, the Keep at Low Tide and the eastern river valley still need dedicated passes. The five starts are launch shortcuts, with no changes to the title menu.
