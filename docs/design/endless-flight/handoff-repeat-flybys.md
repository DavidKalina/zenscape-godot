# Repeat bridge flybys

Open `./run-spectator-flight.command`, press 4, roll with Z or controller A when asked, and fly past the hiker. Circle back without a quick start. The camera rearms after the shot or on a tight return after the catch. Crossing at deck height after answering the arch also selects a flyby. The trick stays answered. The hat still needs a close wing pass.

The finished Story used to keep dismissing the portrait, and the camera route stayed bound to the first trick. The shot now clears its own history. Camera routing uses current flight height and each arch crossing.

Headless smoke passed 400 frames. Local scratch/repass.gd reproduced four missing returns before the change, then passed all 14 checks using scripted reversals in one encounter per trick. The normal-weight stick drivers pilotcircle.gd and tightcircle.gd each passed 5 checks, recording all three visits after a roll. The 16 hat checks passed. Inspected the return in scratch/fc-return213.png. A late turn may start playback just after the pass. Captures saved with the existing shader binding and cleanup errors. No known broken committed tests. Physical controller feel and full suite unverified.
