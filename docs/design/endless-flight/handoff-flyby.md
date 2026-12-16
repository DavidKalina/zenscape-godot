# Spectator flybys

Open `./run-island-camp.command` on seed 1. Each number restarts its approach. Fly straight after pressing it.

| Key | Try |
| --- | --- |
| 1 | Press Z at the roll glyph. Watch all three campers celebrate in the lower left. |
| 2 | Buzz between the first two campers. |
| 3 | Brush a camper with the wing. Hold Space for the first two seconds to try the splash and swim. |
| 4 | Park beside the campers. |
| 5 | Bounce off a camper. The nose or gear keeps 96% of flight speed and kicks the plane up. |

The bridge launcher `./run-spectator-flight.command` uses the standard plane size. Use 1 then Z for a roll, 2 for an arch, 3 for a low pass. The hiker dodges. Contact reactions are island-only.

The displayed plane drives camper contact. Terrain clearance, chase distance and normal flight keep their original dimensions. Contact awards no points. A low pull-out can still score. The group camera favors the starting approach, so the campers may face away from it on a return pass. Solo reactions use a close-up. The applause follows the effects setting and briefly lowers flight noise. The standalone spectator study keeps its original three claps.

At standard size the island passed 400-frame headless smoke. The local drivers `scratch/standard.gd` and `scratch/fan_pass.gd` passed 10 island and 14 bridge checks. Reviewed both standard-size captures. The capture runner flagged the existing shader binding error and reported 16 unfreed shaders at shutdown. Rumble scheduling was checked without physical gamepad feedback. No known suite breakage. Full suite unrun. Older scratch drivers expecting an unboosted tumble on 3 or a size toggle on 6 are obsolete.
