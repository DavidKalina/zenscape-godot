# Western Isles grass

Run `./run-stunt-park.command fold --hour=8.25 --day=0`. Watch the sunny hill left of the arches. **8** switches the animated texture on and off, **7** compares turf styles and **G** toggles the 3D blades.

Mini Blades is the default. Sparse clusters take over as the dense blades fade. Grass loads up to three seconds ahead, capped at 192 m. Use `--animated-turf` for the 32 baked light masks alone, `--no-mini-grass` for earlier loading alone or `--old-isles-stream` for the original range and loading. **8** toggles the animation independently of blades.

Local captures are `scratch/isles-breeze.mp4` (8 switches the animation on after a second) and `scratch/isles-grass-mini-vs-painted.png` (mini blades left, animated turf right). On the Last Meadow approach the regular tufts were ready 517 m out.

Headless import, 400-frame smoke and flight controls passed. No known broken tests. Full suite and frame rate profiling skipped.
