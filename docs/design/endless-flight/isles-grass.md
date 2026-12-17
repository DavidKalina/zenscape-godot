# Western Isles grass

Run `./run-stunt-park.command fold --hour=8.25 --day=0`. Watch the sunny hill left of the arches. **8** switches the animated texture on and off, **7** compares turf styles and **G** toggles the 3D blades.

The default goes from full grass to Mini Blades to animated turf to still paint. The 32 baked light masks fade in across the Mini Blades’ outer fade (297–420 m at full range, measured with the blades’ forward lead and height adjustment). Wind fades out from 1,050 to 1,650 m from the camera. The painted strokes remain.

Grass loads up to three seconds ahead, capped at 192 m. Regular blades get one of the existing eight worker slots when queued and reuse the Mini Blades’ grid along the flight path. Use `--animated-turf` to skip Mini Blades, `--no-mini-grass` for earlier loading alone or `--old-isles-stream` for the original range and loading.

Local captures are `scratch/isles-grass-layers.mp4` (approach to the Fold) and `scratch/isles-turf-wind.mp4` (fixed view at 760 m). Changing the gust phase moved the highlights at 760 m and left the same hillside still at 1,940 m.

Headless import, 400-frame smoke, flight controls and Last Meadow approaches at both 230 m and 150 m grass range passed. No known broken tests. Full suite and frame rate profiling skipped.
