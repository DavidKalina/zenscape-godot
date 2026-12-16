# Retire the collectible system

Endless Flight no longer loads collectible sites, reveals, rewards or the discovery checklist. J opens pilot records directly. The saved pilot keeps existing discovery IDs, purchases and records. Seed 1 Wilderness landmarks now load independently.

Headless import and 400-frame smoke passed. The local `scratch/retire_finds.gd` driver passed 14 checks in the Western Isles and 11 in Wilderness with the older UI, including a save round trip. The flight crossed the former Horn ring without a pickup. Inspected the HUD, map and Logbook captures. Godot reported unfreed shaders on rendered shutdown.

No known broken tests. Full suite and Windows unverified.
