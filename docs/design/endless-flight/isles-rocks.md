# Western Isles distant rocks

Run `./run-stunt-park.command fold --hour=8.25 --day=0`. Press **9** to cycle through original (default), painted and outcrops. To start in a variant, pass `--isles-rocks=painted` or `--isles-rocks=outcrops`.

Both fade back to the original from 315 m to 155 m. Paint uses a world-space mask from `tools/bake_isles_cliffs.py`. Outcrops are instanced on streamed walls, with no collision or cast shadows. They fade out from 920 m to 1,250 m. The live switch keeps hidden batches ready in the other modes.

Local captures in `scratch/` include `rocks-three-looks.png`, `rocks-three-looks.mp4`, `rocks-swap.mp4` and `rocks-three-details.png`. All three close-up PNGs matched byte for byte.

Headless import, 400-frame smoke and 11 flight checks passed. No known broken tests. Full suite and frame rate profiling skipped.
