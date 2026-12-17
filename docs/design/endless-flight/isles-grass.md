# Western Isles grass

Run `./run-stunt-park.command fold --hour=8.25 --day=0`. Watch the sunny hill left of the arches. **8** switches the animated texture on and off, **7** compares turf styles and **G** toggles the 3D blades.

On High, Medium and Low, regular grass fades directly into animated turf. Ultra adds Mini Blades between them. The 32 baked light masks fade in as the outermost blades disappear (297–420 m on Ultra at full range, measured with the blades’ forward lead and height adjustment). Wind fades out from 1,050 to 1,650 m from the camera. The painted strokes remain.

Grass loads up to three seconds ahead, capped at 192 m. Regular blades get one of the existing eight worker slots when queued and reuse the Mini Blades’ grid when available. Use `--animated-turf` to skip Mini Blades on Ultra, `--mini-grass` to try them on lower settings, `--no-mini-grass` for earlier loading alone or `--old-isles-stream` for the original range and loading.

Local captures are `scratch/isles-grass-layers.mp4` (approach to the Fold) and `scratch/isles-turf-wind.mp4` (fixed view at 760 m). Changing the gust phase moved the highlights at 760 m and left the same hillside still at 1,940 m.

In the title or pause menu, **Settings → Graphics → Grass highlights** switches between **Original** (default) and **Soft** immediately. The choice is saved independently of grass quality. Pause over the Fold’s right slope at 8:15 am to compare the same view. The local capture `scratch/grass-highlight-options.png` shows both settings.

Soft uses `zs_grass_glint` on near and far blades to limit bright directional reflections. It leaves diffuse lighting and root shading alone. Compare the slope and the foreground at 11 am in `scratch/isles-grass-highlights.png` or `scratch/isles-grass-highlights-full.png`. Also checked both camera angles at noon, 4:30 pm and midnight.

Headless import, 400-frame smoke, flight controls and Last Meadow approaches at both 230 m and 150 m grass range passed. No known broken tests. Full suite and frame rate profiling skipped.
