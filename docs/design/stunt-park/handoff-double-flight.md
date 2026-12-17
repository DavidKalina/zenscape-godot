# Double Flight into Herringbone

Run `run-double-flight.command` or `run-double-flight.cmd`. The launch uses a fresh pilot on the Western Isles, seed 1. Press R in flight to retry. The same aged ruins stand south of the Strand on the regular Western Isles map. Only the study overrides respawn and enables art comparison.

The aircraft starts 150 m before the paired ribs. Stay low for the lower opening or climb about 20 m to thread the upper one. From the upper gap nose down promptly. Fly left, right, left, right under the next four ribs. Land to the right of the orange tent. The grass is flat for 148 m. The tent and two waving campers are scenery. Only the masonry is solid on the ruins.

- `scripts/endless/double_flight.gd` places both new pieces with the existing gorge walls, campsite and spectators. The launch omits the park's placed sites and drifting balloons.
- `scripts/endless/world/stunt_park/flight_headland.gd` defines the shoulder and flat. The entry is eastbound from (3650,5040). The cliff and cliff-top grass follow the Strand sampler.
- `scripts/ruin_kit_flyer.gd` builds the stepped piers, ribs and lancet walls. The checked-in models, maps, ivy and collision hulls rebuild with these commands.

```sh
python3 tools/isle_kit.py flyer_pair --seed 87 --weathered 0.62 --near 8100 --far 3400 --ivy-leaves --tex 2048 --ivy-far 1200
python3 tools/isle_kit.py flyer_single --seed 32 --weathered 0.62 --near 5600 --far 2400 --ivy-leaves --tex 2048 --ivy-far 780
```

The foliage pass keeps individual leaves, grass and flowers on the near mesh and uses cards in the distance. Near growth costs 141,138 triangles per pair and 67,042 per single. Stone meshes and hulls are unchanged. Frame cost is unmeasured.

Headless import and normal and study smoke checks passed, 400 frames each. Scratch driver passed 18 checks, including two stick-controlled runs, retry, rolling out into a brake-held landing from the upper run, waving, stone queries and a physical rebound. Matched views are in `scratch/before-low.png` and `scratch/crisp-low.png`, with the same prefixes for detail and high views. The exporter reported ObjectDB instances at shutdown and captures reported unfreed shaders at shutdown. Windows launch flags match the Mac launcher but Windows is untested. No known test breakage. Full suite not run for this prototype.
