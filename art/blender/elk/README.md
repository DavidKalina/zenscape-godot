# Bull elk

Open `bull.blend` in Blender 5.2. The bull faces +X, Z up, in metres. Its alert silhouette is 2.83 m long, 1.04 m across the antlers and 3.16 m tall. Select `Bull | FK` in Pose Mode. The frame markers are 1 (alert), 20 (bolting) and 40 (leaping). The leap includes 0.71 m of armature lift. These are pose studies. Continuous gait, takeoff and landing animation, terrain contact and game logic remain future work.

There are 19 bones, 12,600 skin triangles and 7,396 detail triangles. Preserve the linear `Coat` color attribute on both meshes during export. The body uses point colors and the details use corner colors. Small glossy features use separate materials. The Blender rig uses preserve volume, so check shoulder and hip deformation when exporting to a linear-skinning runtime.

Rebuild from the repository root with `python3 tools/blender.py run --factory art/blender/elk/bull_build.py -- proof`. This overwrites the editable scene, checks weights and prints hoof heights. The proof renders under `scratch/elk_art/` include a temporary meadow and rock excluded from the model. Omit `-- proof` to skip the renders.
