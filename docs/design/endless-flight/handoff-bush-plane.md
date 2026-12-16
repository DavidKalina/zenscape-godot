# Bush plane playtest

## Hill launch playtest

Start `run-grass-bowls.command` or `run-grass-bowls.cmd`. Hold Space / RT straight ahead.
At about 5.5 seconds the ridge launches you. Leave the stick centered to bounce
and roll, or pull back (S / down) to catch the jump. Throttle alone holds
the wheels on flat land. Release to coast or glide. Shift / LT with steering
swings the tail. V / L3 toggles cruise when the throttle is released.

Headless import, 400-frame smoke and input checks passed. The ridge cleared
11 m and bounced twice, a dive bounced three times, and a meadow coast from
26 m/s stopped in 9.5 s. No known broken tests. Obstacle normals on the
ground are estimated. Gamepad, Windows and full suite unchecked.

Run `run-bush-plane.command` or `run-bush-plane.cmd` for a meadow in Three Regions.
`run-cliff-drop.command` starts on the Amberlands shelf. On Windows pass
`--at=-57,9398 --heading=270` to the bush plane launcher. U marks the start and I retries.

- Hold Space / RT to roll, steer to carve, add Shift / LT to swing the tail.
  Straighten and pull back under power to lift. Flaps slow the approach.
- Throttle restarts the engine in the air.
  Diving builds speed, climbing spends it. Rising air still lifts the plane.
- On the shelf try full throttle, then retry and hold brake for six seconds
  to back up before accelerating. Release brake before accelerating.
- A full stop after touchdown shows distance rolled and the forward gap to
  water or a steep drop within 80 m. This samples along the last travel direction.
  It does not measure obstacle clearance or usable runway width.

The prototype uses `--bush-plane`. Hard contacts bounce and obstacles deflect. Wheels run on existing landing surfaces. Ruin decks, water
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

## Glide loops

About a second after the Grass Bowls launch, release throttle and hold S or
full stick back until level. Lower-speed loops turn tighter. Entry needs
18 m/s at the pitch limit and ceiling room. Dive first if slow.
Headless input runs completed a full loop off the ridge and from cruise,
both still gliding on the original heading. Import and 400-frame smoke passed.
No known broken tests.
