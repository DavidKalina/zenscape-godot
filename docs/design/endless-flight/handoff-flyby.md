# Spectator flybys

Open `./run-island-camp.command` on seed 1. Each number restarts its approach. Fly straight after pressing it.

| Key | Try |
| --- | --- |
| 1 | Press Z at the roll glyph. Watch all three campers celebrate in the lower left. |
| 2 | Buzz between the first two campers. |
| 3 | Brush a camper with the wing. Hold Space for the first two seconds to try the splash and swim. |
| 4 | Park and compare the plane with the people. |
| 5 | Bounce off a camper. The nose or gear keeps 96% of flight speed and kicks the plane up. |
| 6 | Cycle the visual size from 130% to 150% to 100%. The choice lasts across quick starts. |

The bridge launcher `./run-spectator-flight.command` also supports 6. Use 1 then Z for a roll, 2 for an arch, 3 for a low pass. The hiker dodges. Contact reactions are island-only.

The displayed plane drives camper contact. Terrain clearance, chase distance and normal flight keep their original dimensions. Contact awards no points. A low pull-out can still score. The group camera favors the starting approach, so the campers may face away from it on a return pass. Solo reactions use a close-up. The applause follows the effects setting and briefly lowers flight noise. The standalone spectator study keeps its original three claps.

Both scenes passed 400-frame headless smoke. In the merged checkout, local drivers passed 20 island and 14 bridge checks. Reviewed seven rendered stills in `scratch/flyby-*.png` and listened to the recorded flight mix. Early captures hit the known shader binding error. The final capture exited 0 with the existing warning about 16 unfreed shaders at shutdown. Rumble scheduling was checked without physical gamepad feedback. No known suite breakage. Full suite unrun. Older scratch drivers expecting an unboosted tumble on 3 are superseded by `scratch/flycheck.gd`.
