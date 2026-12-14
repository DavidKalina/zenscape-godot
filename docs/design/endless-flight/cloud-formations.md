# Wilderness cloud formations

Run `python3 tools/play.py --no-pull -- --no-title --world=wilderness --seed=1 --at=696,449 --hour=15.65 --day=0 --cloud-formations`. Use `--cloud-study` alone for the previous pass or omit both for stock.

The CPU and march shader reshape broad cells into banks and clustered towers. Low recipes stay unchanged. Cirrus is a drifting sky layer that fades out at altitude. The extra sky noise and larger volumes have no measured frame cost yet.

Headless import, smoke and seed 1 recipe checks passed. Local comparisons live at `scratch/clouds/formations.html` with 1.45× cover for midday. Motion and weather transitions remain unverified. No known test breakage. The full suite was not run.
