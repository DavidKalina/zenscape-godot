# Double Flight art comparison

Launch `run-double-flight.command` or `run-double-flight.cmd`. Press 1 for weathered stone and layered ivy (default), 2 for gouache and broad sprays, 3 for the original. R retries with the current selection.

The five flyers share the same bodies and poses. Only one look is visible. Side walls and landscape stay unchanged. The study holds the alternate visuals in memory. Distant growth uses cards. Frame cost and Windows are unverified.

Headless import and 400-frame study smoke passed. Local `scratch/compare.gd` passed five checks headless and rendered. `scratch/compare.html` uses nine local matched captures. Existing shader shutdown warning persists. No known test breakage. Full suite not run.

## Blender comparison

Compare 3 (original) and 4 (fine stone) on the entry pair. The four singles use their original assets in both. The pair keeps its original ivy, collision, placement and far stone at 220 m. The close stone has 97,083 exported triangles versus 8,085. Frame cost is unknown. The local comparison at `scratch/stone-study.html` uses the eight `scratch/bake-*.png` stills from `scratch/bake_view.gd`.

To rebuild, run the flyer_pair_a command in handoff-double-flight.md first if the original scratch stone.bin is missing. The script assumes the paired flyer's source order and dimensions.

```sh
python3 tools/blender.py run art/blender/isle_kit/flyer_fine.py
python3 tools/blender.py run art/blender/ruin_stone/ruin_stone_build.py -- --seed=3 --tex=2048 --fine=1
python3 tools/godot.py --headless --import --only
```

The final import, 400-frame smoke, seven comparison checks during the rendered captures and 18 headless flight checks passed. The existing shutdown shader warning remains. No known test breakage.

## Aged stone

The study opens on 5. Press 4 for the clean Blender stone or 5 for the aged version. Both share the original ivy and collision. The aged mesh replaces only the courses, with 66,376 triangles versus 47,056. Its shader adds runoff and lichen on both the courses and the supports. Rebuild from the same source export with `python3 tools/blender.py run art/blender/isle_kit/flyer_fine.py -- --aged` and import headless.

Local viewer `scratch/aged-stone.html` uses four pairs from `scratch/age_view.gd`. Import, 400-frame smoke, eight rendered comparison checks and 18 headless flight checks passed. Existing shader shutdown warning remains. No known test breakage. Performance unmeasured.

Key 5 now takes larger corner chips from selected blocks and uses block-local UVs for tapered fractures. Same rebuild command and triangle count. Local comparison with the first aged pass is in `scratch/chips.html`. Smoke and eight rendered comparison checks passed.

## Shared weathering

The key 5 courses now have split blocks and deeper edge loss (88,316 Blender triangles). Rain staining and lichen also apply to the kit's procedural, baked, gothic and tunnel stone. These use their existing surface cracks with a stronger mask. Only the paired flyer has the custom fracture UVs and broken courses. Keys 3 and 4 retain the untreated entry pair for comparison. The four singles use the shared finish on 3 through 5.

The integrated study passed headless import, 400-frame smoke and 18 flight checks. Local stills include `scratch/shared-single.png` and `scratch/shared-high.png`. Frame cost remains unmeasured.
