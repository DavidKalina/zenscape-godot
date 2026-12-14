# Bull elk

Open `bull.blend` in Blender 5.2. The bull faces +X, Z up, in metres. Its alert silhouette is 2.83 m long, 1.04 m across the antlers and 3.16 m tall. Select `Bull | FK` in Pose Mode. The frame markers are 1 (alert), 20 (bolting) and 40 (leaping). The leap includes 0.71 m of armature lift. These are pose studies. Continuous gait, takeoff and landing animation, terrain contact and game logic remain future work.

There are 19 bones, 12,600 skin triangles and 7,396 detail triangles. Preserve the linear `Coat` color attribute on both meshes during export. The body uses point colors and the details use corner colors. Small glossy features use separate materials. The Blender rig uses preserve volume, so check shoulder and hip deformation when exporting to a linear-skinning runtime.

Rebuild from the repository root with `python3 tools/blender.py run --factory art/blender/elk/bull_build.py -- proof`. This overwrites the editable scene, checks weights and prints hoof heights. The proof renders under `scratch/elk_art/` include a temporary meadow and rock excluded from the model. Omit `-- proof` to skip the renders.

## Flight animations

Run `python3 tools/blender.py run --timeout 90 --blend art/blender/elk/bull.blend art/blender/elk/motion.py` from the repo root. This overwrites the editable `animated.blend` and creates a local `animated.glb` for copying into the game. The original study stays untouched. The animated copy adds two ear bones, uses linear skinning and combines all colors into one mesh surface.

Choose an action in the Blender Action Editor and set the playback range to match. All five start on frame zero at 60 fps and repeat their first pose at the end. Advance the animal externally at the matching speed for planted hooves.

| Action | Last frame | Seconds | Speed (m/s) |
| --- | ---: | ---: | ---: |
| idle | 300 | 5 | 0 |
| graze | 360 | 6 | 0 |
| stroll | 72 | 1.2 | 1.2 |
| alert | 150 | 2.5 | 0 |
| bolt | 30 | 0.5 | 9 |

The GLB faces +X with +Y up. Set the clips to loop in the player and crossfade into alert for the head lift. Ground contact assumes a level surface. The study's leap remains a separate pose.

The first pass checked each loop boundary on the evaluated mesh in Blender. All seams were under 0.001 mm. Over a full stroll the lowest point stayed 1.34 mm above ground, and a gallop reached 229 mm of clearance.
