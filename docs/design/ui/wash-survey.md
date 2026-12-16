# Map survey

Add `chart_survey.gd` under the map page and call `start(game, bounds)` once the field is ready. On `updated`, read `texture` or `image`. Linear RGBAH holds metres above sea level, water over the ground, forest floor weight and stream brush coverage. The final image stays cached until the field or bounds change. Each worker has its own field and tree plans.

The headless flight driver started the survey after 180 frames, then opened M. Preview and final times on this Mac were 0.22 and 4.49 s on Western Isles 1, 0.48 and 5.81 s on Wilderness 2, 0.56 and 8.73 s on Three Regions 3. The local native build predates some C++ changes. Across 4,000 samples per world the game and chart agreed on water and differed by less than 1 m in height, excluding the Skylight roof above water. Forest weight describes the planting mask. Western Isles keeps it clear.

Headless import, 400-frame smoke, reopen, bounds changes, cancellation and early exit passed. No known test breakage. The map lane checks rendered output.

On Wilderness seed 2 the survey spacing is about 28 m. The thin brush uses bank distance and half-width from each existing terrain sample to catch streams between grid points. The coast, contours and Nahanni engraving keep their original inputs. The finest tributaries can still fade. The rendered map driver passed 11 checks. See `scratch/river-in.png`, `scratch/river-map.png` and `scratch/river-out.png` in the integration checkout.
