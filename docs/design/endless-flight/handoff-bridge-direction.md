# Bridge reactions and camera

Launch `run-spectator-flight.cmd` on Windows or `./run-spectator-flight.command` on macOS. Use the default Story view.

* Press **3** then hold **Shift** or left trigger to fly slowly. He follows you in place.
* Press **3** with no throttle input to see the duck. Repeat with **Space** or right trigger held to see the dive and recovery.
* Press **4** for the beanie catch. Roll with **Z** after two seconds to overlap the cheer and approach. Return without resetting to see another pass.
* Press **5** for contact, **2** for an arch, or **1** then **Z** for the barrel roll.

The hiker predicts a crossing within 0.56 seconds. At less than 22 m/s he watches. A glancing pass can make him flinch. Only a fast low offset approach can trigger the short sideways escape. A physical hit still wins over a hat gust. The collision height tracks the lowered head during the duck and dive.

In Story mode the live reaction fades before recorded footage takes over. A close pass gets a wider approach and room for the hiker's recovery. A slow approach triggers one live look. The arch starts wide and follows the plane out, then fades back to applause. Leaving the old 175 m boundary no longer cancels a playing shot. Manual angles retain their own timing. Frame rate and playback speed are unchanged.

Local results included 400 headless frames with zero errors, 34 reaction checks and 5 tight-circle checks across three visits. In scratch/director_timeline.gd the default direct-hit shot grew from 1.63 s to 4.97 s. Neither boosted exit in scratch/director_boost.gd cut off mid-fade. Inspected duck, dive, peek, beanie, bounce, wing and arch captures. Windows launcher flags matched the macOS setup. Windows, physical controller feel and the full suite remain unverified. No known broken committed tests. Older scratch/hatshot.gd and fan_pass.gd still expect the previous sprint on 3.

The 22 director and 14 return checks passed. A crash, zoom or manual camera change can still dismiss the inset. The first rendered run hit its watchdog near the end. The remaining wing and arch views completed separately with existing material warnings and shutdown leaks. Older scratch/bridgecam.gd expects an earlier return to claps.
