# Island flyby camera

Run `./run-island-camp.command`. Flyby starts enabled. Press 2 and fly straight. Press controller B or keyboard 6, then 2 again for the original crowd view. A brief HUD message names the selected camera. Quick starts keep the choice, restarting the game resets it. R3 still controls binoculars.

A correct roll on 1 shows the pilot rolling, then cuts to the live claps. The near pass on 2, wing brush on 3 and bounce on 5 show the approach and reaction together. Greetings stay live. The bridge retains its live camera. Both previews sit higher with matching top and right margins.

The island buffers a small ground camera on approach, with 30 GPU texture slots at 512 by 256 and up to 30 samples per second. The inset looks back 0.86 seconds. It needs time to fill after a switch or restart. No disk recording, extra flight simulation or replay audio. Sound and flight stay live. The camera aims from beside the group and can have its sightline blocked on unusual approaches.

Headless smoke passed 400 frames in each scene. Local `scratch/camcompare.gd` passed 13 input checks including both toggles, return to crowd, binocular suppression and retries. Reviewed `scratch/fc-*.png` for roll, flyby, bounce, fade and live comparison. The capture runner reported the existing shader set 3 binding error and 16 unfreed shaders on exit. Physical gamepad feel, frame cost and full suite unverified. No known broken tests.
