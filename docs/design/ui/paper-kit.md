# Shared menus

The default Kit draws paper, painted focus, section illustrations, keys and header ribbons. Settings, Controls, Credits and Lines use the new treatment. The earlier looks remain available through --ui-look=0, 1 or 2. Credits omits the unset developer placeholder.

Headless import and 400-frame flight smoke passed. The menu driver passed 16 checks through pause and back, photo mode and Freestyle. Reviewed captures and separated the Settings ribbon from Graphics. No known broken tests. The full suite was not run.

Photo Mode shows the current lens angle and device shortcuts. Freestyle and ghost lines retain the live totals, previous records and route timing. The headless menu run passed 17 checks. At 1152×720 the rendered run passed all 18 including a save. I inspected the resulting clean photo, settings, controls, score and line. The renderer logged unfreed resources at shutdown.
