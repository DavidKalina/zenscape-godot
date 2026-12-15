# Bush plane playtest

Run `run-bush-plane.command` or `run-bush-plane.cmd` for a meadow in Three Regions.
`run-cliff-drop.command` starts on the Amberlands shelf. On Windows pass
`--at=-57,9398 --heading=270` to the bush plane launcher. U marks the start and I retries.

- Hold Space / RT to roll, steer to carve, add Shift / LT to swing the tail.
  Straighten and pull back under power to lift. Flaps slow the approach.
- V / L3 cuts or restarts the engine in the air. Throttle also restarts it.
  Diving builds speed, climbing spends it. Rising air still lifts the plane.
- On the shelf try full throttle, then retry and hold brake for six seconds
  to back up before accelerating. Release brake before accelerating.
- A full stop after touchdown shows distance rolled and the forward gap to
  water or a steep drop within 80 m. This samples along the last travel direction.
  It does not measure obstacle clearance or usable runway width.

First pass behind `--bush-plane`. Fast touchdown needs a shallow, level approach
up to 115% of cruise. Wheels run on existing landing surfaces. Ruin decks, water
skis, independent suspension and stunt rewards are future experiments.

Headless smoke on default and prototype, input-driven meadow, glide and cliff
checks with staged approaches, and rendered HUD and chase stills. The renderer
logged shader cleanup errors at shutdown. No known broken tests. Full suite,
physical gamepad and Windows launcher unverified.

## Ground handling pass

Hold throttle and brake together for a second at rest, then release the brake.
At speed steer alone to load the outer wheel and carve. Add brake to slide,
switch directions, then release brake and
center steering with throttle held. A sustained slide gives up to 4 m/s on
exit. Pull back to lift. The body and gear spring around the driven path.
The camera follows the underlying plane. Tall grass can hide the wheels.
