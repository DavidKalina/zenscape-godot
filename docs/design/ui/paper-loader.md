# Loading screen

Launch `studies/boot.tscn`. The shared title sits at upper left on black, with the original propeller spinning at lower right. The status text and valley are gone. The loader still waits for shader warmup and blocks input before fading into the game.

Headless import and both 400-frame smokes passed. The rendered boot check covered Escape during warmup and entry to flight. Final stills used the proposed mixed-case title in a scratch copy. Integration supplies the name through `menu_base.gd`. No known test breaks.
