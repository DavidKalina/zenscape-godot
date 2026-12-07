# Handoff: Nahanni survey map (part done)

## What's built
- **The bake** comes from the real generator. `tools/harness/survey_dump.gd` runs headless with `--world=nahanni` and samples heights and river/pond water every 8 m on worker threads; its spot check against the game's field passes with a 0.000 m difference. It counts the real trees, built block by block as the game builds them natively, every 16 m (38,307 trees), and lists the placed sites in play, the falls the game dresses (FinFall0, ValeFall0) and the start.
- **`tools/map_survey.py`** draws from that dump. The dump plus the bake takes about 2.5 min; with `--from-dump scratch/survey_nahanni` the bake alone takes about 45 s. It writes:
  - `assets/ui/map/land_nahanni.png`: 3072 px over x -5120..5120 and z -4560..5680, 3.33 m a px. It shows height tint, hill shade, contours every 25 m (firm every 250 m), lakes, rivers, ponds, and a tree-density wash.
  - `assets/ui/map/open_nahanni.png`: the open-ground layer, 1536 px, hatched orange. Open ground means: slope under 0.1 over about 24 m, 24 m from water, almost no trees, 250 m past any placed site's clear, 200 m from a fall and 150 m from the start (about 1.0 km² in all).
  - `scripts/endless/ui/map_land_nahanni.gd`: the box, the start and the places.
  - Sheets in `captures/nahanni_map/` (5120 px, with a km grid, edge coordinates, names and a legend): `nahanni_map.png` and `nahanni_map_open.png`.
- **Checked by eye against the generator:** the west and east lakes sit at the ends of the WEST and EAST lines (north is up). The gorge kinks between HEAD (-440,-570) and MOUTH (-1240,-1520). The river passes the narrows gate (-540,3400). The start (-80,4000) is on the river. The fins and Fin falls are at (-312,211).

## Half done: the map page (`scripts/endless/ui/map_page.gd`)
These parts are added and parse; both smokes pass:
- the `Survey` constants and `SURVEY_FOOT` chips
- the `survey`, `show_open` and `pins` state
- in `_build`: the survey is chosen by world, the Nahanni places are added, and the pins are loaded
- pins: `load_pins`, `save_pins` (`user://map_pins.json`, printing `map: pin N at x, z`), `drop_pin` and `remove_pin` (nearest the cursor)
- `cursor_height`, `toggle_open`
- `_warm`, which asks for the textures on a loader thread

**Not yet done:**
1. `box()` and `_start()` must return `Survey.BOX` and `Survey.START` when `survey` is on. The zoom limit should be `SURVEY_ZOOM_MOST` on the survey.
2. `_draw_sheet`: draw `_survey_tex` across the box, then `_open_tex` when `show_open` is on, then the pins (numbered discs), the centre crosshair, and a readout chip with x, z and ground height. `_draw`: the tag should read "Nahanni" and the footer should use `SURVEY_FOOT`. The place glyphs `rock`, `arch` and `falls` are untested in `Book.glyph`.
3. `_input` on the survey: P / pad A calls `drop_pin`, X / pad X calls `remove_pin`, O / pad RB calls `toggle_open`.
4. Wire up `_warm`, e.g. `get_tree().create_timer(2.0).timeout.connect(_warm)` in `_ready`.
5. The pad's View already opens the map (`pad.gd` `"map"`: KEY_M or JOY_BUTTON_BACK; nothing gates it for Nahanni). This was read from the code, not checked with a pad.
6. Proofs: a scratch driver that opens the map, pans, toggles open ground, drops and removes a pin and reads the file; rendered stills of the page.

## Rebake
`python tools/map_survey.py`, then `python tools/godot.py --import`.
