# Balloon run

From `./run-stunt-park.command --park-people --at=3960,3095 --alt=42 --heading=270`, hold Space to brush the checked balloon's crown and fly through the red koi. Once clear of its tail, ease down into the arch. A gliding start also works.

`sky_line.gd` poses four basket passengers and reports `events["sky_line"]` on the bounce, passage through the entire koi and low passage under the basin arch. The trunk owns the invitation and rewards. Use `sky_line.rider` for the balloonist and `basket_eye()` for the spotter's photo by the arch.

Headless import, 400-frame smoke, and continuous gliding and boosted flights passed. Local scratch/sky holds run.gd and basket.gd and their captures. No known test breakage. Windows and full suite unverified.
