# Spec: Nahanni's challenges, scrapbook, map and camp

Loop slug `nahanni-scrapbook`. Branch `nahanni-trees`. World `nahanni`, seed 1 only.

## Done looks like

You fly the valley. Someone has a "!" over them; you do what they ask; the
"!" goes and doesn't come back. Their photo fills their frame in the
scrapbook. The map shows who is left. The people you've flown for turn up at
the camp east of Meadow Gate. When all 13 are done and you land there, evening
comes on, everyone is round the fire, and the last frame fills.

No score, levels, stars or countdown anywhere. Nothing takes the controls or
the camera from the pilot. No new map area, ruins or people.

## The core (built, on the branch)

- `scripts/endless/world/nahanni/challenges.gd`: the 13 challenges in
  scrapbook order (`ITEMS`: id, where, who, at, from/to, ask, photo, stamp,
  guest) and `done`, `finish`, `finished`, `all_done`, `photo`. Finishing is
  kept in the pilot's book (`found`, "nahanni/<id>").
- `scrapbook.gd`: each photo has "for", the challenge it shows finished.
- `stops.gd`: `finished(id)` signal, `refresh()` (everyone's `done` from the
  book), no "!" or request over a finished stop, its people hail the plane.
- `tree_run.gd`: Spruce Avenue and Spruce Slalom.

Lanes read this; they don't change `ITEMS` or how finishing is kept. If one
needs a change there, it says so in its notes.

## Lanes (at once, one agent each)

### book: the scrapbook's frames

`scripts/endless/ui/scrapbook_page.gd`, opened from the pause menu. In
Nahanni the book opens with 14 frames, two to a page spread: the 13
challenges in `ITEMS` order, then the evening (`Challenges.EVENING`). The
loose photos ("for" is "") follow, newest first, as today.

- Filled: the challenge's photo (`Challenges.photo`), mounted as now, the
  place's name, who took it, the date.
- Finished but no photo kept: the frame reads as done, with the drawing.
- Empty: photo corners or a pencil outline on the page, the stamp drawing
  (`FlightInk.mark`), the place's name and its `ask`. It should look like a
  page waiting for a picture, not a locked item.
- The evening's frame says nothing of how to get it until all 13 are done,
  then invites you to the camp.
- One quiet line of progress ("5 of 13") in the book's own lettering.
- The book opens at the newest filled frame, or the first page if none.
- Turning, scrubbing, enlarging, keyboard, mouse and pad work as they do
  now; enlarging an empty frame does nothing.
- The Western Isles' scrapbook (`park_people`) is unchanged.

### map: the people on the map

`scripts/endless/ui/map_page.gd` and `isle_invitations.gd` already do this
for the Western Isles: pennants, letters, a course line, saved marks, F/R/N
to browse. Give Nahanni the same from `Challenges.ITEMS` and
`Challenges.finished(game.book)`, by passing the item list in rather than
copying the code. The Western Isles' map must look and work the same.

- Nahanni's map is the survey map: it has its own keys (P, X, O and their
  pad buttons) for pins and open ground, tools for the developer. The flags
  come first: where a pad button or key clashes, the flags win and the
  footer shows the flag keys. Keep pins and open ground on the keyboard.
- The letters' delivery line: photos here are taken in flight.
- With all 13 done, the camp (683, 361) gets a flag and a letter inviting
  the pilot over; none before that.
- Flags and letters stay legible at the opening zoom: 13 flags, some close
  together (Meadow Gate, Cathedral, Fin Falls and Spruce Avenue).

### camp: guests and the evening

`scripts/endless/world/nahanni/camp_life.gd`, `stops.gd`, in a new file for
the guests (e.g. `camp_guests.gd`).

- Each finished challenge brings its `guest` to the camp (683, 361). From a
  stop with two or more people the guest moves for good. A person alone at
  their stop is at whichever of the two the plane is near, so their stop is
  never empty; no two of a person are ever in view.
- Move the existing people; don't build second ones. Never move anyone in
  view: only while the plane is far from both places.
- They stand or sit round the fire facing in, on the ground, clear of the
  tents, table, van, the three campers and the landing run beside the camp;
  not in a grid. They wave and react as they do at their stops.
- The guests are there from the first finished challenge on, by day too.
- **The evening.** All 13 done, and the plane landed and stopped by the
  camp: the clock eases to dusk (`world_clock.gd` `skip_to`, or the look's
  own way), the fire is built up, everyone cheers, and one photo of the
  whole group with the plane goes in the scrapbook with "for"
  `Challenges.EVENING`, through the same hand-over card as the others. Then
  `Challenges.finish(book, Challenges.EVENING)`. It happens once; after it
  everyone stays at the camp and the pilot takes off when they like.
- Leaving mid-way (taking off, the menu, quitting) breaks nothing; if the
  photo wasn't taken it can happen again on the next landing.
- Cost: up to 16 people by one fire. Measure the frame's spectator share
  (`FrameLog` "spectators") at the camp with 3 and with 16, and keep far
  shadows and posing in line with what `stops.gd` does.

## Checks (every lane)

- `python3 tools/smoke.py studies/endless_flight.tscn -- --no-title --world=nahanni --seed=1`
  and the same with `--world=stunt_park` (the Western Isles).
- A throwaway drive through the real play loop and real input events
  (`scratch/`, uncommitted) of what the lane built.
- Rendered stills of it, opened and judged, with 0, some and all challenges
  done.
- Never touch the player's own saves: every run passes
  `--pilot-file=res://scratch/<x>.json --scrapbook-dir=res://scratch/<x>`.
- One game window at a time on this machine, across all lanes. Around every
  windowed run take the lock and always give it back:
  `until mkdir /tmp/zs-window.lock 2>/dev/null; do sleep 2; done; <run>; rmdir /tmp/zs-window.lock`

## The trunk (after the lanes)

Merge, then one pass over the whole thing: finish a challenge, see its
frame, its flag and its guest; then all 13 and the evening.
