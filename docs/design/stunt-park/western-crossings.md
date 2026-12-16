# Western Isles crossings

Use `./run-stunt-park.command ravine` for the west entrance. Bank left around the first bluff, then right into the basin. Pass the low rock on its north side and line up with the eastern arch. Use `basin` for the reverse approach or `arch` for the southern crossing from the Last Meadow. The Windows launcher takes the same names.

The cuts in western_isles.gd replace the continuous ridge described in the first park handoff. The chart shows the terrain. The two overhangs are placed rock meshes with separate flight volumes. Three flight gates and one coastal rock bank moved onto dry land.

Headless import, 400-frame park smoke and three input flights passed, including the full west-to-east run at about 22 m above water. Local drivers and stills are in scratch/isles-review. Windows and the full suite were not run. No known existing test failures from this change.

## Default map

The normal launch opens the Western Isles. Stunt Park now has open water east of the islands. Its chart covers x = -1600 to 6400 and z = -100 to 7900. Rebake with `python3 tools/map_bake.py --park --step 8 --px 2040` and import headlessly. The dedicated `--world=nahanni` and `--world=doors` remain selectable.

The title meadow and terrain samples passed, including the former mainland. Both the default flight and the dedicated Nahanni ridge launch passed 400-frame smoke checks. The map overlay and the view east through the arch were inspected in game.

## Smaller Western Isles

The default park now breaks the ridge into smaller islands and cuts two channels across the Strand. The 8 m chart samples show about 5.08 km² of land, down from 8.80 km². Grass distances are unchanged.

Fly east through the new pass with `./run-stunt-park.command --at=1686,1890 --alt=19 --heading=90`. Five more spans sit by the Crown, Fold, Split, weave and elbow. The headless import, 400-frame smoke, 19 dry gate anchors and eight boosted flights through the arches passed. Local captures and driver are in `scratch/west-chain`. No known test breakage. Windows and the full suite were not run.

## Wider crossings

Removed secondary islands and offshore rocks, shifted several outer islands and moved the inlet gate to (2490,4050). The 8 m chart has 23 islands over a hectare, down from 33. North-south and east-west water gaps of at least 56 m between shores average 505 m through the main chain (x 1200–3608, z 500–6212), up from 382 m. Chart-wide they average 490 m, up from 405 m.

Use `./run-stunt-park.command basin` for the open crossing. Headless import, 400-frame smoke, all 19 gate anchors and eight arch flights passed. Aerial comparison in scratch/west-chain/overview.png and scratch/west-space/overview.png. No known test breakage. Full suite and Windows unverified.
