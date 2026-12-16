# Illustrated flight UI

One playable visual pass over the default game in studies/endless_flight.tscn, launched through studies/boot.tscn. Keep existing control paths, hit targets, navigation, device switching, data, settings, scores, ownership, world and save IDs, camera and saves. Keep developer alternatives available. No remote changes. Use the iterate skill's default cap.

## Update from the player

Keep the original menu positions, scale, hierarchy and gentle typography. Restore the title's lower-left paper slip and the pause slip. Replace only the visible provisional title treatment, using the place name Western Isles as a provisional serif heading shared with loading, with no changes to world or save IDs. Keep small hand-illustrated glyphs and the photo controls. Use lightly rounded scrapbook paper edges, tactile details and understated type across the other pages and the streak. Remove the large wordmark, racing graphics, big red banners, and loud lettering. Keep visible information legible against the live scene. This update supersedes the first title and kit drafts.

## Lanes

- Title. Keep the main and pause menus on their original slips over the live world. Illustrate the menu actions. Keep all conditional actions working. Own title_menu.gd, pause_menu.gd and specific new art and scripts. Leave menu_base and kit to integration unless a small additive hook is essential.
- Loader. Return to the original spinning propeller over black with quiet serif lettering in the upper left. Omit status text, postcards and extra motion. Preserve the progress, input block, fade and transition code. Own loading_screen.gd.
- Streak. Draw a legible illustrated stunt sequence, quiet points and multiplier, bank and break reactions. Rework the active in-flight instruments, hints, find and charge states to be light and quiet between events. Preserve scoring, real streak data, coin flight and the nearby-only spectator system. Own near_miss_hud_plate.gd, ui/flight_hud.gd and specific new files.
- Root. Shared UI drawing and selection states, prompts and common controls, settings, controls, credits. Work in ui_kit.gd and the related pages, keep existing Kit call signatures and geometry contracts. Integrate a coordinated set of illustrations for page headings and actions.
- Workshop. The Hangar and its parts, paints, presets and shop. Keep the layout and give it small illustrated details with the actual plane central, clear selected and owned states. Own hangar_page.gd, hangar section scripts and shop_panel.gd.
- Journal. Map, logbook, scrapbook, landing slip and photo presentation. Illustrate these pages around the existing real data, photos and places. Preserve discovery, no new markers. Own map_page.gd, book_kit.gd, logbook_book.gd, scrapbook_page.gd, landing_slip.gd, photo_handover.gd.
- Integration covers any remaining visible menu pages, e.g. Lines and photo mode.

Use the existing assets/ui/park_glyphs.svg as the visual reference for the drawings. Warm ivory #fff3d5, deep ink #202936, vermilion #e65332, honey #ffb435 and sea teal #226573. Small motifs with expressive contours, gentle colours and readable lettering. Design the shapes, spacing, motion and focus states for the live game at multiple sizes. Keep the scene and flight path visible. No stock UI icons, fake content, new progression or changes to flight mechanics.

## Landing and print follow-up

Keep the approved menus and paper. Match the landing coin, grass and other illustrated marks to the flight glyphs. Remove the dark blue band beneath the print. Keep the unlocked paint and its location readable on the paper. Check the live photo, the saved print and the landing summary together.

## Trunk

After merging and reviewing the lanes, fly and polish the integrated game. Look for interactions between shared controls and bespoke pages, crowded or clipped layouts, missing artwork and broken navigation. Verify title to takeoff, pause, submenus and cold boot. End with a local main build and short handoff.

## Proof

Worktree setup then headless import and 400-frame smoke for studies/endless_flight.tscn. Check boot too where changed. Real inputs through scratch drivers in the live game, with isolated pilot and scrapbook. Inspect short rendered captures of the visual work, one window at a time by arrangement with the parent, --no-title and a watchdog. No full suite, committed tests or saved captures. Commit only explicit paths. Report checks, known broken tests, and handoff notes.
