# Low flight

Launch `./run-low-flight.command` or run `python3 tools/play.py --no-pull -- --no-title --seed=1 --at=-3275,1960 --heading=90 --alt=8 --hour=15 --low-flight`. Hold boost for the center pass. The route follows the stream for about 745 m.

`scripts/endless/low_flight.gd` places the ten groups relative to the launch point. `flight_flags.gd` builds posts, pennants, striped windsocks and flag lines using the starting wind direction. `flight_ruins.gd` assembles the existing isle kit with upright, leaning and fallen piers. The stone piers share the same attachment points as the timber flag line.

This is a visual prototype. New pieces have no collision or scoring. Placement is opt-in and tuned to this launch site. Existing terrain and obstacles retain their collision.
