# Illustrated flight UI

Run `python3 tools/play.py --no-pull -- --title`. The original propeller turns on black during startup. The provisional Western Isles heading carries over to the meadow. The name lives in `scripts/endless/ui/menu_base.gd`. World and save identifiers are unchanged.

- Start and Esc use small paper menus with action drawings. Open Hangar to see the paint samples. M opens the map and J opens the Logbook.
- Fly through a pier arch and roll near a spectator. The move drawings sit by the wing. New paint appears as a miniature biplane and an ink note on the photo. Check the earned coin, best line and grass tally on landing. Esc → Scrapbook opens full prints.
- O opens the camera. The angle and shortcuts stay out of saved images. U opens Freestyle. Y records a line.

## Verification

Passed headless import and 400 frames each of boot and flight. Checked the boot-to-resume path, keyboard, mouse and simulated controller input, a saved camera shot and line, pilot pages and a camper roll to landing. The pier approach banked 435 points for 44 coins. Purchases used a temporary pilot with the shop opened directly. No known broken tests. The full suite was not run.

The first capture driver hit its frame limit during warmup and Godot crashed on exit. The longer wait completed all 32 rendered checks. Godot logged unfreed shaders at shutdown. Captures and drivers stay in scratch. The final game name is open.
