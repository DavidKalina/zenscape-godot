# Western Isles grass

The Full preset fades sparse clusters out by about 610 m straight ahead in low flight. Regular grass looks up to three seconds ahead along the flight path, capped at 192 m.

Try `./run-stunt-park.command --at=2070,6980 --alt=94 --heading=0 --hour=8.25 --day=0` and boost straight toward Last Meadow. Add `--old-isles-stream` for the previous behavior or `--no-mini-grass` for earlier loading alone. **G** toggles all grass.

On the rendered approach the target cell had sparse grass ready at 640 m and regular tufts at 511 m, previously 408 m. See `scratch/isles-grass-approach.png` locally, with the previous version on the left. Headless import, 400-frame smoke and approach passed. No known broken tests. Skipped the full suite and frame rate profiling.
