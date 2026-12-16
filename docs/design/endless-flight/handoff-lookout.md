# Spectator lookout

- Open `./run-island-camp.command`, press 4 to park, let the camera settle and click the right stick. Aim at a camper's torso for about half a second. Look away and back to earn another wave. A greeting costs and awards nothing.
- R3 toggles the 3.25× binoculars during live endless flight or while parked. The right stick aims. Release to hold the bearing. Flight continues. The plane and inset disappear while the lens is up. Menus and quick starts close it. The optional race challenge still uses Tab.
- Press 1 then roll with A or Z at the glyph. The upper-right portrait pulses gold, a short original flourish plays once, then the group claps. Press 2 to buzz the campers or try 3 in `./run-spectator-flight.command` for the hiker's escape. Other controls are in [the flyby notes](handoff-flyby.md).

The lens uses the chase camera position. Gestures use the projected position of nearby spectators, with no independent line-of-sight check. The bridge portrait looks down slightly to see over the ivy. The group camera favors the island launcher direction.

Headless smoke passed 400 frames in both scenes. The combined flight drivers passed eight island controller checks and fourteen bridge checks. The lens lane checked R3, Tab, photo mode and resets. Audio checks covered correct and missed requests, replay, group playback and sound disabled. Reviewed the recorded mix and island and bridge captures. Fixed a triangulation error on fading shout marks. Final captures exited 0 with the existing 16 unfreed shaders on shutdown. Input used synthetic joypad events. Physical gamepad feel and the full suite remain unverified. No known broken tests.
