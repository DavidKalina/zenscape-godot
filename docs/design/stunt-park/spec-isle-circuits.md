# Western Isles only

Keep this round in the Western Isles. Park the Kestrel Range and the eastbound crossing, including their chart entries, approaches and launch shortcuts. Restore the island sea, flight limits and square chart. Keep snow off. Keep the first 14 flights, the four rebuilt bridges, the optional crowd reactions and all existing player saves. The two-region version remains at `c038074b`.

Check the island chart, the former eastern sites, spectator progress on an older album and flight through a rebuilt bridge. Follow the existing prototype checks below.

## Spectator flags

Replace the paged list and sidebar on the Western Isles map. Show the 14 spectators as flags directly on the full chart. Let the player pick a flag, read a short note in that spectator's voice and see the flight drawn in ink. Keep the quiet map, existing keyboard and controller paths, the nearest unfinished shortcut and saved photographs. Check the input path and inspect rendered captures including the clustered flights and a small window. One chart task on this branch, with the existing prototype checks.

## Earlier two-region brief (superseded)

Prototype on codex/isle-circuits, studies/endless_flight.tscn, default Western Isles (stunt_park seed 1). Local commits only. Keep main, existing launches, profile saves, other worlds and the six existing spectator requests intact. Iterate cap and budgets are the skill's default.

## What to fly

Take off at the usual meadow. Find short, distinct two to four move spectator requests around the islands, along the flight east and in a new, separate region across several kilometres of open sea. Aim for 24 flights including the original six, enough to spend about an hour exploring, lining up, retrying and collecting photographs. No countdown or mandatory order between requests. A completed sequence should have a photographer, an actual souvenir and paint, and its own place on the chart. Retain the quiet proximity greeting and let the player consult the journal for what's left, where to enter and which way to fly. Leave time for a pilot to read and line up each move.

## Parallel work

- Range. Build the new Kestrel Range land and water on the same flight. Centre around X 12500, Z 3800. Aim for X 8500–16500, Z −350–8000, with the entire west approach at least 4 km out from the Strand. Give it its own coastline, original river course, a winding Nahanni-style canyon and mountain pass, Wilderness-style open grassy landing bowls, alpine lake and varied forests. Use existing terrain machinery and fresh coordinates and shapes. Keep the expanded park completely snow-free, including the distant peaks and the chart. Keep a navigable inlet and an interesting journey up the valley. Provide sites for the next dressing and flying rounds, including a waterfall. Own the profile, terrain, flight bounds and new terrain files. Map and spectator work elsewhere.
- Chart. Fit both regions on the surveyed journal map and keep local zoom useful, preserve normal quiet map and make an optional spectator index directly accessible on it, with a clear hint, flight direction, browsing, saved progress and good readability for 24+ entries. Retain --park-guide. Own map and guide UI only. See interface below.
- Bridges. Rework all four Western Isles bridge approaches. Both ends should carry onto real dry land, meeting the rendered ground with visible attachment and believable supports. Check deck and bank contact, collision continuity, all four clearances and keeper positions. Own isle_bridges.gd and any new abutment helpers. Preserve crossings, other flights and saves.
- Routes (integration checkout). Author shared sequence and spectator mechanics, physical markers as needed, and the first new Western Isles requests. No manual accept. Score real passes and completed moves in order. Retry on departure, miss, crash or restart. Keep labels unique and existing scrapbook entries useful. Provide a concise authoring note for additional flights.

## Follow-on work

After their dependencies, split further independent work by geography. Flesh out the new terrain with key sights such as a waterfall, rocks, trees and a natural landing destination. Compose the other Western Isles flights (bridge keepers, koi, gates, unclaimed arches and outer isles), give the crossing a reason to fly, and place a substantial set of new flights in the Range. Use bends, climbs, descents, skims and rolls where appropriate. Keep the region open to ordinary flight. Give the map the final landmark coordinates and useful quick starts on Mac and Windows. Check the combined journey, tune what reads or flies poorly, finish with short handoff.

## Shared interface

scripts/endless/ui/isle_invitations.gd keeps const ITEMS and the original six in order. Integration owns appending the new rows to that constant and supplying the new step text in isle_request_card.gd. Chart owns drawing, paging, control and bounds, including replacing the six-item footer, intro and fixed totals. Extra rows have the existing who, where, at, from, to and ask (at most two short lines) plus moves (Array of dictionaries, each with hint string and at Vector3 in world metres). Dictionary on chart can use a fallback for existing six. Preserve original --park-guide behaviour with all routes, no new permanent in-flight HUD. Aim map survey at X −1800..18000, Z −1500..9300, keep all new land on paper and support panning and zoom to each side. Agree changes with integration.

## Proof

Each round leaves a short note and a commit with decisions, checks, look-at and merge or next notes. Headless import and 400-frame smoke of studies/endless_flight.tscn, scratch drivers through real play and inputs with isolated pilot and album. Rendered stills for visual work via short watchdog captures, --no-title, one window at a time coordinated with root. Inspect and improve the results. No committed tests, no full suite. Verify combined old and new routes, failure and retry, saved prints, progress, chart and the actual crossing. Report any known broken tests and unverified parts. Local launch from this branch at handoff.

## Optional crowd reactions

Make degree of difficulty visible in the people watching a flight. Reward close passes and additional stunts with progressively more attention and excitement from individual spectators and the crowd. Use actual flight events. Allow a run to cool off and reset. A straightforward completion still earns its normal print and paint. Keep the response legible in the existing world and greeting window without a compulsory score HUD. Compare a plain approach with more ambitious flying, plus resets and ordinary completion, through the controls. This lane owns reactions to flight, including the shared park_people.gd. Other lanes own the flight listings, camps, bridges and chart. Coordinate rendered windows.
