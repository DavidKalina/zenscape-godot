extends Node3D
## The daredevil's patch on the upstream bank of the three-tier bridge.
## Keep the river and the low arches clear, even for a water skim.
const Person = preload("res://scripts/endless/park_person.gd")
const BANK := Vector2(-691,-836)

func setup(host: Node3D, who: Person) -> void:
	var at := Vector3(BANK.x,host.field.height(BANK.x,BANK.y),BANK.y)
	who.visitor.shell_color = Color("ff4822")
	who.visitor.trim_color = Color("153456")
	who.setup_person("the daredevil",at,["freestyle"])
	who.hide()
	_helmet(who.visitor)
	if host.grass != null:
		host.grass.clear_walk(BANK-Vector2(6,0),BANK,2.5)
	var flags := preload("res://scripts/endless/peak_flags.gd").new()
	add_child(flags)
	for i in 2:
		var p := BANK+Vector2(-4-i*5,i*2)
		var foot := Vector3(p.x,host.field.height(p.x,p.y),p.y)
		flags.add_pole(foot,{"height":5.0+i*2,"hoist":1.35,"fly":4.0,
			"lean":7.0,"lean_way":Vector2.LEFT,"radius":0.09,"wear":0.15})
		if i == 0: who.avoid = foot
	flags.commit()

# Replace the beanie on its existing pivot so the wing gust can still
# send the helmet flying. The visor and racing stripe go with it.
func _helmet(v: Node3D) -> void:
	var red := Color("ec3c1700")
	var cream := Color("ffe6a400")
	var ink := Color("25253900")
	v._shape(ink,[[15,16,17,0,0],[21,17,18,0,0]],12)
	v._shape(red,[[17,18,19,0,0],[25,18,18,0,-1],[32,13,14,0,-2],[36,6,6,0,-2]],12)
	v._shape(cream,[[18,4,20,0,0],[25,4,19,0,-1],[33,4,14,0,-2],[37,4,6,0,-2]])
	v._shape(ink,[[11,11,4,0,14],[15,17,6,0,14],[21,17,6,0,14]],10)
	v._shape(Color("148c9f00"),[[13,11,4,0,15],[17,16,6,0,15],[20,16,6,0,15]],10)
	v._shape(cream,[[17,4,1,-5,20],[19,4,1,-4,20]],6)
	v.hat.get_child(0).mesh = v.mesh_builder.commit()
	v.mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
