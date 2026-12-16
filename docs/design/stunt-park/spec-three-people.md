# Three people in the park

A prototype to fly. Three people, far apart on the Stunt Park map, each seen
from a long way off, each wanting something different, each giving the player a
photo of their own stunt. The question it answers: after the first person, does
the player go looking for the second?

## What the player sees

1. A new launcher (`run-park-people.cmd` and `.command`) starts the Stunt Park
   in the air with the first person's signal in view. No instructions on screen.
2. Each person has a signal that reads from about 1.5 to 2 km in daylight (a
   smoke column, a flag, a lantern or similar), different for each. Nearer, the
   person waves.
3. Flying near, the request shows as glyphs above the person:
   - **One trick.** On the meadow lawn by the southern arch, about (2070, 6220).
     Wants a barrel roll.
   - **A chain.** By the Fold's three gates, (2510, 2630), (2485, 2515),
     (2465, 2420). Wants arch, arch, arch, roll, in order. The glyphs sit in a
     row and fill as each is done. Breaking the order or drifting off quietly
     clears the row; nothing is lost and nothing scolds.
   - **No request.** On the Broken Crown's lawn, by the gate at (1650, 1230).
     Shows no glyph, and reacts to any move the flight already detects nearby:
     bigger for a better one.
4. A success gets the existing celebration and claps, and the person has a
   photo. A small photo glyph over them says so. Land and stop near them and they
   hand it over: the photo shows on screen for a few seconds, then goes in
   the scrapbook.
5. The little round camera window from the bridge study shows at the upper
   right for each person: them waving as the plane comes in, the plane going
   by from beside them, their arm up as each gate is done, their cheer, and the
   wave at the hand-over. The user calls it most of the charm.
6. The scrapbook is a plain page opened from the pause menu: the photos, who
   took each, and what the stunt was. It survives a restart.

Every person stands within about 100 m of ground the plane can land on and
leave. Move a spot if its ground fails that; say where it went.

## Not in this

Fans or fandom, changes to points, money, the shop, new land, new set pieces,
map markers, timers, penalties. The bridge study (`--spectator-pass`) keeps
working as it does. Everything here is off unless `--park-people` is passed.

## Lanes

Two lanes at once, then the trunk. The skill's default cap and budget.

- **Lane people** (`lane/people`): `scripts/endless/park_people.gd` and helpers
  in new files, the three sites, signals, requests, reactions, the landing
  check, the launchers. Reuse `spectator_actor.gd`, the overlay's
  `signal_world`, `near_glyphs.gd`, `flame.gd`. Moves come from the flight's
  `events["near"]` (`near_miss.gd`, `line_moves.gd`).
- **Lane photos** (`lane/photos`): `scripts/endless/stunt_photo.gd` takes the
  photo, `scripts/endless/scrapbook.gd` stores it, a page under
  `scripts/endless/ui/` shows it, plus the on-screen hand-over.

The contract between them:

```
# stunt_photo.gd (Node)
setup(game)
watch(from: Vector3)          # a person's eye; the plane is near them
unwatch()
snap(at: Vector3) -> void     # the stunt just landed; keep the best recent frame
take() -> Image               # the kept photo, or null

# scrapbook.gd (RefCounted)
static open() -> Scrapbook
add(image: Image, who: String, stunt: String) -> void   # saves at once
photos() -> Array[Dictionary] # {file, who, stunt, when}

# photo_handover.gd (Control)
show_photo(image: Image, who: String, stunt: String)
```

The photo is from the person's side, the plane large enough to read in frame,
caught in the stunt and not after it. Cost matters: render the photo view only
while the plane is near a person, and don't read it back from the GPU
every frame. The scrapbook has its own folder in `user://`, never touches
`pilot.json`, and checks write to a throwaway folder, not the player's.

- **Trunk:** merge the lanes and connect them; then fly all three people
  through the real input path, landing included, and judge the photos and
  signals from rendered stills.

## Proof

Headless smoke of `studies/endless_flight.tscn` with the launcher's flags and
without `--park-people`; throwaway drives in `scratch/` on
`tools/harness/drive.gd`; short rendered stills. No committed tests, no full
suite.
