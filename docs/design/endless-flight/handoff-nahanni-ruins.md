# Nahanni temple-kit ruins (prototype round 1)

This round adds three ruin compositions to `--world=nahanni`, each a line to fly. They are built from the Blender temple kit's pieces. Every composition is a row in `scripts/endless/world/nahanni/placed.gd`, in the same list as the megaliths. The new kind is `temple_ruin`: `scripts/endless/kinds/temple_ruin.gd` builds it, and `temple_ruin_lay.gd` lays it out (its header lists the skins and their params).

**Off flag:** `--ruins=0`. It removes the rows and their tree and rock clears.

## The compositions

Spawn is at (-80, 4000), heading down the valley (north). The compositions in the order you meet them:

1. **Viaduct across the upper valley.** Row `nahanni/viaduct`. The line runs from (-360, 2240) toward (560, 2930); its middle is about (-16, 2498), 1.5 km straight ahead of spawn, where the valley opens out of the narrows.
   - Two tiers, 13 lower bays. The lower deck is at y 270 and the upper is 27 m above it.
   - Lower spans are 45 m clear and up to 38 m tall over the floor. Upper spans are 28 m clear and 22 m tall.
   - The main river passes under lower span 7.
   - Breaks:
     - Over the side valley's river, two lower bays are down, with a stump between them. This opens a gap of about 130 m.
     - Over the main river, the upper tier has lost two arches; a lone upper pier stands between the two open-topped slots.
     - The west end stops broken in the air.
   - Lines: thread any lower arch, thread an upper arch, climb through the open-topped upper slot, or dive through the low gap either side of the stump.
2. **Colonnade and round temple on the wedge.** Rows `nahanni/wedge_street` and `nahanni/wedge_tholos`. The street runs from (135, 915) to (48, 680) along the wedge's flat top, about 100 m above the field. The tholos stands at (31, 634), at the wedge's tip over the cliff.
   - Ride up the wedge's tail from the south and enter the street through its arch. The street has 19 stations with columns 16 m clear between the rows, beams across at about 22 m, and a second arch.
   - At the end, fly through the tholos between two columns (14.5 m gap) under the three-bay entablature, then off the cliff over the field.
   - One fallen column's drums lie across the street, about 3 m tall: an obstacle to hop.
3. **Aqueduct to the east lake.** Row `nahanni/lake_aqueduct`. The line runs from (2061, -2542) to (2824, -3064). It strides across the east valley's lower floor and over the river near its mouth, runs low over the shore's rise (where four spans have collapsed), then out into the lake.
   - It has 50 bays. Openings are 14.5 m wide. Over the water they are about 34 m tall; on the shore they are 12-20 m.
   - Three single-span gaps stand over the water. The last three piers stand alone in the lake past a gap.

The compositions stand 0.6 km or more from every megalith: the viaduct is about 1 km from the narrows gate, and the tholos is 0.57 km from the great ring. They also stay well clear of the gorge lane's west branch. The ruins use the temple kit's own stone; the sarsen tone is not applied to them.

## Fly it

```
python tools/play.py -- --world=nahanni --weight=medium                                  # spawn: the viaduct is ahead
python tools/play.py -- --world=nahanni --weight=medium --at=280,1350 --alt=40 --heading=20  # up the wedge's tail into the street
python tools/play.py -- --world=nahanni --weight=medium --at=2815,-2700 --alt=20 --heading=34  # low over the lake toward its arches
```

## Kit

Every piece comes from the Blender temple kit:

| Composition | Pieces |
|---|---|
| Viaduct | `viaduct_*` |
| Street | `column`, `column_broken`, `column_drums`, `lintel`, `street_*` |
| Tholos | `tholos_*`, `column`, `agora_drum` |
| Lake aqueduct | `aqueduct_*` |

The rubble is `aqueduct_rubble`. The code ruin kit is not used anywhere.

## Proof

**Smoke** (`tools/smoke.py`): PASS for `--world=nahanni`, for `--world=nahanni --ruins=0`, and for the default world. There were no script errors.

**Flights.** The driver is `scratch/ruins/fly.gd`. It flies the real play loop on the stick, `--weight=medium`, and each line with and without Boost. Every line was flown at lateral offsets (±6 m in the viaduct's openings, ±3 m everywhere else), at vertical offsets (±2 or ±3 m) and once with a sinusoidal wobble (±1.5 to ±3 m). There were 144 runs:

| Line | Runs | Crashes | Tightest clearance |
|---|---|---|---|
| Viaduct: 2 lower arches, 1 upper arch, the upper slot, the low gap either side of the stump | 72 | 0 | 4.0 m (the upper slot) |
| Lake aqueduct: 2 water arches, 1 water gap, the river arch | 60 | 0 | 3.8 m |
| Street and tholos, one continuous line | 12 | 0 | 3.9 m |

- There were 0 scrapes on the final driver.
- Clearance is measured from the plane's middle to the ruin's own box colliders, so subtract 1.4 m for a wingtip.
- On the street and tholos line, the tightest clearance is height over the kerbs, the tholos's base and the drums, not a column.
- The collision you hit is what you see: piers, arches, columns, beams, the drums and the tholos base are the kit's per-piece boxes.
- In an earlier run, the driver sagged low and hit the fallen drums at 1.7 m over the street. That was correct, since the drums are a visible obstacle.

**Stills** are at 16:30; the street is also at 07:00. Each composition has approach, above, on-line, and under or tholos views, in `scratch/ruins/shots/`:

- Sheets: `viaduct_sheet.png`, `street_sheet.png`, `lake_sheet.png`.
- Singles: `*_2.png`.

Changes made after looking at the stills:
- The viaduct was raised 6 m.
- The tree clears were widened, because trees were standing in the arches.

**Frame time.** The run was rendered at 1440x900 with vsync off, flying the same line under viaduct span 5, with ruins on and with `--ruins=0`.

| Run | Median wall | p95 wall | Median GPU |
|---|---|---|---|
| Ruins on, run 1 | 8.91 ms | 10.98 ms | 9.59 ms |
| Ruins off, run 1 | 8.64 ms | 10.96 ms | 9.45 ms |
| Ruins on, run 2 | 8.85 ms | 10.57 ms | 9.48 ms |
| Ruins off, run 2 | 8.48 ms | 10.63 ms | 9.32 ms |

That is about +0.3 ms median wall and +0.15 ms median GPU, with p95 unchanged. One frame of the second ruins-on run took 22 ms (the slowest off frame was 15.8 ms); its cause was not traced. Rerun it with `--frame-log` on a real flight if it shows.

Build cost:
- The viaduct builds in 39 ms on a worker. Its commit is at most 1.7 ms a frame, one chunk a frame.
- The street builds in 14 ms and the tholos in 9 ms.
- One site builds at a time.

## Tests likely broken

None found. No test reads Nahanni's placed list or the kinds table. Nahanni's land hash (`tools/land_hash.py`) changes, because trees and rock groups are cleared along the lines.

## Unverified and next

- Not hand-flown by a person. The lines were flown by the driver's stick autopilot only.
- No grass is kept off the street's paving, so grass grows through it. The wilderness street's `grass_off` hook is wilderness-only.
- The tholos's 46 m retaining drum is only partly seen at the cliff edge.
- The upper viaduct slot over the river has a lone pier in its middle. It is flyable on either side, but it could be removed if it reads as clutter.
- Idea for a fourth composition: a broken aqueduct striding across the open field east of the wedge's dip at z 1200-1300. It was not built, to keep the main valley uncrowded.
- Scratch tools: `scratch/ruins/fly.gd` (flights, `--time`), `stills.gd`, `build.gd` (seating check), `land.py` (height maps and profiles).
