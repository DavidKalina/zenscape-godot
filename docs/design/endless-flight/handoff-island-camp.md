# Hidden Lake campers

Run `./run-island-camp.command` in this checkout. It opens Three Regions at Hidden Lake on seed 1 with a fresh unsaved pilot. The launcher fixes morning light and uses shorter grass for this session.

- **Look at** — 1 lines up the roll request. Press Z to answer. 2 is a buzz. 3 lines up a wing contact. Fly straight, or boost with Space for the first two seconds to carry the camper into the lake. 4 parks on the grass. Turn or climb before reaching the far bank.
- **Decisions** — The opt-in island uses the existing land and tent kit, a fire and a picnic table. Three campers wander, wave, clap, flee, bounce and return. Swept figure probes follow the wings, wheels and fuselage. Contact only moves the campers and gives no points. The inset tracks a single reaction.
- **Checks** — Smoke passed for 400 frames. Local drivers in `scratch/iflight.gd` and `scratch/ifast.gd` ran the flight controls, parked wandering and water return. See `scratch/v-iboing.png`, `scratch/v-iswim.png` and `scratch/v-iwalk.png`.
- **Notes** — The props are decorative. Movement uses local goals and height samples, with no pathfinding around furniture. The layout and quick starts are for seed 1. All 14 checks passed on the final rendered flight with mouse steering disabled in the driver. An earlier startup shader error did not repeat in the final run. Godot still reported unfreed shaders at shutdown. No known broken tests. Full suite unrun.
