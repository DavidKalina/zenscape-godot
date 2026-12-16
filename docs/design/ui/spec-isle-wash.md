# Watercolour map and spectator camera

The M map and nearby spectator portraits in studies/endless_flight.tscn. Keep the rest of the approved scrapbook UI, controls, saves and game behaviour. Use the iterate skill's default cap.

## Lanes

- Map. Paint the actual generated terrain procedurally for any world and seed. Use layered blue-green sea washes, pale tide marks, organic coast ink, elevation and slope for watercolour relief and light contour lines, and sparse little illustrations of trees and mountains driven by the terrain where appropriate. Keep paper grain subtle and the map legible. Hold marks in place when panning or zooming. Reuse terrain data, bound extra work and avoid repeated terrain generation on UI frames. No hand-authored per-world maps or new discovery markers. Keep the map frame, paper, controls, location, guide opt-in and navigation. Own map rendering, map_page.gd and its dedicated scripts, shaders and art.
- Camera. Replace the glossy yellow circle on the spectator pop-up with a softly irregular frame like a small sewn fabric patch, warm neutral linen, understated stitching, light ink and **very subtle** weave. A small asymmetry and soft edge should help it sit with the nearby speech glyphs. Keep cloth off faces and the live feed clear. Preserve the camera itself, framing of the subject, current animation, trigger distance, sequence, discovery and dismissal. Keep the flight path clear and the prompt readable at smaller sizes. Own only the spectator portrait framing and any dedicated art or shaders.

## Trunk

Review both in the merged game. Verify the map in flight and the camera before and after closing the map near a spectator. Fix any integration problems. Parent finishes the handoff and opens one local build. No push.

## Proof

Headless import and 400-frame smoke on the flight scene. Use isolated pilots, real game input via scratch drivers, short rendered captures with a watchdog, --no-title and only one window at a time. Inspect and refine. Check the map on the isles and another terrain profile and at multiple zoom levels. Check the live camera with a spectator and the sequence, including the quiet state outside the approach. Keep drivers and captures in scratch. No full suite or new committed tests. Record any known broken tests in the handoff.
