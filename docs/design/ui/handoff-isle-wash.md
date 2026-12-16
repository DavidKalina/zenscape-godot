# Watercolour map and spectator portraits

In flight, press **M** to open and close the map. Pan with the arrows, zoom with **Q** and **E**, and press **C** to return to the plane. Approach the balloon or bridge on Western Isles to see the live portrait and the requested sequence.

- The page surveys the active seed and profile in the background. It draws a preview, refines it twice and reuses the finished map until the field or bounds change. The land, coast ink, sea washes and drawings sit beneath the existing markers. A new terrain profile needs no hand-painted chart. Existing place names are specific to their worlds. Nahanni keeps its fine survey, pin controls and open-ground overlay.
- The camera uses a narrow linen hem and stitches on the portrait and wide flyby. The weave fades as the frame shrinks. The live camera, trigger range, glyphs, timing and saves are unchanged.

Opening the map pauses flight and dismisses an active greeting. It plays once per approach. The same spectator can still react to the stunt after the map closes.

## Checks and limits

Headless import and 400 flight frames passed without errors. The combined map and encounter driver passed 19 checks headless and 19 during capture. Reviewed the Isles, Wilderness seed 2 and Nahanni at different scales, plus portrait and wide shots at 1440×900 and 960×540. Compared 4,000 terrain samples per world on the Isles, Wilderness and Three Regions. No known broken tests. The full suite was outside this prototype.

A very early open can briefly show the previous chart or blank paper until the first preview arrives. Very fine tributaries can fade when zoomed out. The running native library predates some C++ changes. Rendered checks logged the existing shader cleanup error on exit.

See [survey](wash-survey.md), [painting](wash-map.md), [portrait](wash-camera.md) and [integrated flight](wash-integration.md) for the details.
