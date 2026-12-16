# Western Isles map during a greeting

On seed 1, M during the balloon rider’s request paused flight and dismissed
the portrait and speech. E zoomed the map, the left arrow panned and C
centred the plane. Closing with M resumed flight without repeating the
greeting. The rider returned to cheer the bounce and disappeared by the
fish. A separate approach to the bridge triggered the keeper’s request.

This matches the existing pause and once-per-approach rules in
`park_people.gd` and `park_portrait.gd`. No gameplay change was needed.

Headless import and 400-frame flight smoke passed. The isolated pilot check
passed 19/19 headless and 19/19 during visual capture at 1440 × 900.
The renderer logged the existing shader cleanup error on exit. No known
broken tests. The full suite was outside this round.
