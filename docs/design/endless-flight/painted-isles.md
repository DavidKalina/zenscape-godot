# Painted Isles experiment

Press **7** in the Western Isles to switch the cliffs and exposed turf between the original and painted materials. **G** switches the grass blades separately. Each flight starts with the original materials unless launched with `--painted-isles`.

Try `./run-stunt-park.command fold --painted-isles` or replace `fold` with `bridge` or `meadow`. Add `--hour=8.25 --day=0` to hold the light used in the bare-ground comparisons.

Headless import and 400-frame smoke passed. Checked both directions of the switch at five fixed views without blades, three flights with grass and the parked meadow. Local sheets in `scratch/painted-isles-{compare,coast,flight,parked}.png` show the original on the left. No known broken tests. Full suite not run.
