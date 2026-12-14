# Wilderness riverbank study

This camera study stages static Blender poses on the actual seed 1 river and meadow. It only runs through the capture harness. The duck ripples, wrapped light and surface grain are previews confined to this study. Grass height is reduced and valley mist disabled for visibility. Nothing spawns during play.

Run from the repo root with Blender 5.2. Bake again after editing either blend. The temporary files under scratch/wildlife store triangle positions, normals and linear RGBA in separate contiguous float32 arrays, in Godot coordinates.

```sh
python3 tools/blender.py run --timeout 75 --blend art/blender/ducks/mallards.blend art/blender/wildlife/bake.py
python3 tools/blender.py run --timeout 75 --blend art/blender/elk/bull.blend art/blender/wildlife/bake.py
python3 tools/drive.py art/blender/wildlife/stage.gd --rendered --timeout 155 --log scratch/wildlife/morning.log -- --out=scratch/wildlife/morning --views=ducks,elk,flock,leap,portrait,rest,start,wide,bend --hold=60 --win=1600x900 --full-size --scene-args --no-title --world=wilderness --seed=1 --at=720,480 --hour=8.0 --grass-tall=1.65 --valley-mist=0 --day=0 --preset=full --grass-level=ultra --render-scale=1 --dynamic-res=0 --msaa=4 --ghost-lines=0
```

For backlighting, change the hour to 16.5 and the output folder to scratch/wildlife/late. Check the bank sightline and ripple height if terrain or river generation changes.
