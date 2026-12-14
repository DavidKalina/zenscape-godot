# Wilderness cloud formations

Run `python3 tools/play.py --no-pull -- --no-title --world=wilderness --seed=1 --at=696,449 --hour=15.65 --day=0 --cloud-formations`. Use `--cloud-study` alone for the previous pass or omit both for stock.

The CPU and march shader reshape broad cells into banks and clustered towers. Low recipes stay unchanged. Cirrus is a drifting sky layer that fades out at altitude. The extra sky noise and larger volumes have no measured frame cost yet.

Headless import, smoke and seed 1 recipe checks passed. Local comparisons live at `scratch/clouds/formations.html` with 1.45× cover for midday. Motion and weather transitions remain unverified. No known test breakage. The full suite was not run.

## Tower study

Use `--cloud-towers` in place of `--cloud-formations` at hour 6.92. This includes the previous study. High towers have an offset crown, staggered shoulders and a shallower belly. A seeded subset grows wider. Broad patches of smaller clouds leave openings that diminish with weather push.

Local dawn comparisons are in `scratch/clouds/towers.html`. Headless import, 400-frame smoke and seed 1 bounds and size checks passed. No known test breakage. Frame cost and weather transitions remain unverified.

## Lighting study

Use `--cloud-lighting` for the tower study with cooler sheltered bases and stronger daylight through thin edges. Compare with `--cloud-towers`. The composite uses accumulated height, direct light and opacity from the existing march. It leaves opacity and cloud placement unchanged.

Local slider at `scratch/clouds/lighting.html`. Headless import and 400-frame smoke passed. No known test breakage. Flight performance, temporal stability and weather transitions remain unverified.
