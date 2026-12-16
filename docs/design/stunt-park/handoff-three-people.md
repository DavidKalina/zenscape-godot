# Three people in the park

Run `run-park-people.cmd` (Windows) or `./run-park-people.command` (Mac). Starts
in the air facing the camper's smoke. Everything is off without `--park-people`.

| Person | Where | Signal | Wants |
|---|---|---|---|
| The camper | lawn by the southern arch (2054, 6107) | grey campfire smoke | a barrel roll (Z) in their sight |
| The watcher | past the Fold's gates (2514, 2342) | striped balloon on a rope | arch, arch, arch, roll |
| The onlooker | Broken Crown lawn (1672, 1246) | rust-red smoke | nothing; a pass, a roll and the gate get bigger and bigger reactions |

A stunt earns a photo. A camera icon stays at the screen edge until you land and
stop within 90 m of them. The photo goes in the Scrapbook (pause menu), kept in
`user://scrapbook`. The round window shows their hello, the stunt or pass from
beside them, an arm up at each gate, the cheer and the goodbye.

## Files

`scripts/endless/`: `park_people.gd` (requests, hand-over), `park_person.gd`,
`park_people_cue.gd` (glyph rows), `park_signal.gd` (smoke, balloon),
`park_portrait.gd` and `park_flyby.gd` (round window), `stunt_photo.gd`,
`photo_handover.gd`, `scrapbook.gd`, `ui/scrapbook_page.gd`. Hooks in
`studies/endless_flight.gd` and `ui/pause_menu.gd`.

## Checked

Smoke with and without the flag, and the bridge study. Driven through real
input: the camper and watcher start to finish with a landing and hand-over, the
onlooker's three reactions (landing there flown by hand), rolls out of turn, leaving, a missed gate retried.
Rendered stills of all three, their window and their photos.

## Open

- A controller and the Mac are untried.
- Frame time with the window and the larger photos is unmeasured. The photo view
  alone cost 0.3 to 0.4 ms before its size went from 576 to 768 wide.
- Photos of a plane above the person show sky, with little land.
- The watcher's balloon is a dot at 2 km, near the park's drifting balloons.
- No known broken tests; the full suite was not run.

## Flyby follow-up

The window opens at 300 m and stays to 355 m. Fly toward a person from
185 m out to see the approach. The director holds portraits for at least
2 seconds and flybys for 3.5 seconds. A close crossing slows down and
settles on the person for the reaction. All three share the bridge's
hat gust, wing twirl and contact bounce in `spectator_flyby_actor.gd`.

Checked the park and bridge headless. Flew past the camper for a twirl
and a hat catch, and checked a Z roll and photo. Rendered the camper's
approach and hat catch. The other two locations still need a visual check.

## Preview grass

The nearest spectator within 700 m gets a shared patch of grass before the
preview opens. The preview keeps that patch through the delayed shot and
uses its own grass fade. The grass system releases the patch on departure.
Checked the camper portrait near and far, all three sets of tiles in the
flight loop and the park smoke check. Jumping directly between sites can
still take a few seconds to grow a new patch.
