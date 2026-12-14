# Mallard pair

Open `mallards.blend` and jump to the timeline markers. The Blender poses use constant keys at frames 1 (drift), 20 (alert), 40 (running launch) and 60 (flight). These are pose studies. Continuous flapping, paddling, water contact and game integration remain open.

The Drake and Hen collections each have one root empty. Forward is +X, up is +Z, and the root sits on the water at rest. Both roots have a Y offset for inspection. Keep the hen's 0.934 scale when centering. In flight, bill-to-tail and wingspan are 0.612 m and 0.940 m for the drake, 0.571 m and 0.878 m for the hen.

Body, neck, head, wings and feet have separate pivots. The folded and spread wings switch via scale 0/1. When exporting a pose, omit inactive wings before applying transforms. The folded drake and hen use 4,953 and 5,066 visible triangles respectively, rising to 7,829 and 7,942 in flight. Retain the corner color attribute `Plumage` on the shared material. The thin paint markings are open surfaces.

To rebuild from the repository root with Blender 5.2, run the following commands. The first overwrites the editable source. The second renders all four poses in a temporary studio under `scratch/duck_art/`.

```
python3 tools/blender.py run --timeout 90 --factory art/blender/ducks/mallards.py
python3 tools/blender.py run --timeout 180 --blend art/blender/ducks/mallards.blend art/blender/ducks/proof.py
```
