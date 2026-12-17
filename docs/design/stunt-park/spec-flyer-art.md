# Double Flight paint studies

Two independent playable treatments on the paired and single flying buttresses. Keep all existing geometry, openings, LOD ranges, collision and placement. Change only the kit's visual surfaces and growth. Keep changes local to each instance. Preserve the existing untouched version.

- A implements grounded, hand-painted stone, pale lichen and mineral stains, moss pockets, overlapping ivy beds tapering into strands and wild grass.
- B implements luminous gouache with simplified warm stone planes, cool shadow colour, grouped painted ivy shapes and windswept grassy edges.
- Each lane owns scripts/endless/flyer_a.gd or flyer_b.gd with static func dress(model: Node3D, id: StringName) -> void and separately named resources. Called just after var model := Kit.piece(id) for flyer_pair_a and flyer_single_a only. Use a local uncommitted hook while testing. No shared resource mutation.
- Trunk integrates a live comparison switch and produces matching approach, high and detail captures. Headless import and smoke studies/endless_flight.tscn with the study flags, scratch comparison check. Default iteration cap.
