extends "res://tools/harness/drive.gd"
## Throwaway: the bare map ground (pieces' rise taken off), water, and the
## map's trees round the towers' site, for the skim-line search.
func drive() -> void:
	await open("studies/endless_flight.tscn",scene_args())
	var f: RefCounted = study.field
	var pcs: RefCounted = f._pieces
	var x0 := -600.0
	var z0 := -800.0
	var x1 := 2000.0
	var z1 := 4300.0
	var st := 10.0
	var nx := int((x1-x0)/st)+1
	var nz := int((z1-z0)/st)+1
	var h := PackedFloat32Array(); h.resize(nx*nz)
	var w := PackedFloat32Array(); w.resize(nx*nz)
	var t0 := Time.get_ticks_msec()
	for j in nz:
		for i in nx:
			var x := x0+i*st
			var z := z0+j*st
			var r := float(pcs.rise(x,z)) if pcs != null else 0.0
			h[j*nx+i] = float(f.height(x,z))-r
			w[j*nx+i] = float(f.river_y(x,z))
	say("ground in %d ms" % (Time.get_ticks_msec()-t0))
	var file := FileAccess.open("res://scratch/towers/land2.bin",FileAccess.WRITE)
	file.store_line(JSON.stringify({"x0":x0,"z0":z0,"st":st,"nx":nx,"nz":nz}))
	file.store_buffer(h.to_byte_array())
	file.store_buffer(w.to_byte_array())
	file.close()
	# Trees (GDScript plan) over a box round the site.
	var plan: RefCounted = study.trees._plan_for()
	var tr := PackedFloat32Array()
	var bx0 := float(arg_float("tx0",-128.0))
	var bz0 := float(arg_float("tz0",-768.0))
	var bx1 := float(arg_float("tx1",1792.0))
	var bz1 := float(arg_float("tz1",2304.0))
	var B := 512.0
	var bx := bx0
	while bx < bx1:
		var bz := bz0
		while bz < bz1:
			tr.append_array(plan.area(f,bx,bz,B))
			bz += B
		bx += B
	say("trees %d in %d ms" % [tr.size()/8,Time.get_ticks_msec()-t0])
	var tf := FileAccess.open("res://scratch/towers/trees2.bin",FileAccess.WRITE)
	tf.store_buffer(tr.to_byte_array())
	tf.close()
