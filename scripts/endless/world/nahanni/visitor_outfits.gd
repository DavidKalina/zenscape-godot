extends RefCounted
## Clothing and trail gear in the visitor rig's centimetres. One mesh on
## the detachable hat pivot, one on the jacket. Both hands stay free.
const V = preload("res://scripts/endless/bridge_visitor.gd")
const OAT := Color("ebcea080")
const MOSS := Color("60725780")
const SPRUCE := Color("29595380")
const BLUE := Color("4d7c8c80")
const CLAY := Color("b6483180")
const GOLD := Color("e4a54580")
const PLUM := Color("783a5380")
const INDIGO := Color("36415a80")
const LEATHER := Color("653c2b00")
const BRASS := Color("e2ac5900")
const INK := Color("25283500")

static func dress(people: Array) -> void:
	for who in people:
		var v: V = who.visitor
		match who.label:
			"the acrobat":
				_knit(v,GOLD,PLUM)
				_scarf(v,CLAY,OAT)
			"the kayaker":
				_helmet(v,CLAY)
				_life_vest(v,GOLD)
			"the seed collector":
				_brim(v,OAT,GOLD,30)
				_pack(v,MOSS,OAT)
			"the gatekeeper":
				_cap(v,PLUM,BRASS)
				_sash(v,INDIGO)
				# Long brass key on the gatekeeper's sash.
				v._shape(LEATHER,[[36,3,2,4,22],[46,3,2,1,19]])
				v._shape(BRASS,[[6,1.4,1.5,5,24],[29,1.4,1.5,5,22]])
				for y in [7,13]:
					v._shape(BRASS,[[y,5,2,9,24],[y+3,5,2,9,24]],4)
				v._shape(BRASS,[[25,2.5,2.5,5,23],[27,2.5,2.5,5,23]])
				v._shape(BRASS,[[27,3,2,5,22],[30,7,3,5,22],[37,7,3,5,22],[40,3,2,5,22]])
				v._shape(INDIGO,[[30,2,1,5,25],[32,4,1,5,25],[35,4,1,5,25],[37,2,1,5,25]])
			"the rambler":
				_knit(v,CLAY,OAT)
				_pack(v,SPRUCE,GOLD)
			"the guide":
				_brim(v,MOSS,LEATHER,26)
				_scarf(v,GOLD,CLAY)
			"the trail guide":
				_sou_wester(v,GOLD)
				_scarf(v,SPRUCE,OAT)
			"the backpacker":
				_knit(v,INDIGO,BLUE)
				_pack(v,CLAY,OAT)
			"the birder":
				_brim(v,OAT,SPRUCE,23)
				_binoculars(v)
			"the ranger":
				_brim(v,SPRUCE,BRASS,29)
				_sash(v,LEATHER)
				v._shape(BRASS,[[43,1,2,10,15],[49,7,3,10,14],[55,6,3,10,14]],6)
			"the lookout":
				_knit(v,PLUM,GOLD)
				_binoculars(v)
			"the ferryman":
				_cap(v,OAT,INDIGO)
				_life_vest(v,CLAY)
			"the scrambler":
				_helmet(v,GOLD)
				_pack(v,INDIGO,CLAY)
			"the fisher":
				_sou_wester(v,BLUE)
				_life_vest(v,GOLD)
			"the surveyor":
				_helmet(v,OAT)
				_sash(v,SPRUCE)
				# A map sticking out of a cylindrical case behind the shoulder.
				v._shape(LEATHER,[[3,9,9,-15,-23],[81,9,9,22,-23]])
				v._shape(OAT,[[81,7,7,22,-23],[101,7,7,31,-23]])
			"the naturalist":
				_cap(v,MOSS,OAT)
				_binoculars(v)
			"the painter":
				# Sloping beret and a pocket of paintbrushes.
				v._shape(PLUM,[[-2,15,16,0,0],[5,21,20,-4,0],[11,19,16,-5,0],[15,6,7,-8,0]],12)
				v._shape(PLUM,[[14,2,2,-8,0],[19,2,2,-10,0]])
				_hat(v)
				_apron(v,BLUE)
				for i in 3:
					var x := (i-1)*6
					var tip: int = [48,52,45][i]
					v._shape(OAT,[[29,1,1,x*0.45,21],[tip,1,1,x,21]],5)
					v._shape(INDIGO,[[tip-4,1.5,1.5,x,21],[tip,2,2,x,21]],6)
					v._shape([CLAY,OAT,GOLD][i],[[tip,2,2,x,21],[tip+4,3,3,x,21],[tip+8,1,2,x+1,21]],5)
			"the botanist":
				_brim(v,GOLD,CLAY,31)
				_apron(v,SPRUCE)
				for i in 5:
					var x := (i-2)*5
					v._shape(MOSS,[[29,1,1,x*0.3,21],[46,3,2,x,21],[52,1,1,x,21]],5)
					var tip := 48+4*(i%2)
					v._shape([OAT,PLUM][i%2],[[tip,2,2,x,21],[tip+4,4,4,x,21],[tip+8,2,2,x,21]],6)
			"the east fork keeper":
				_cap(v,INDIGO,CLAY)
				_scarf(v,CLAY,OAT)
			_:
				continue
		v._finish(v.torso)

static func _hat(v: V, rise := 2.0, tilt := 0.0) -> void:
	v.hat.get_child(0).hide()
	v._finish(v.hat)
	var hat := v.hat.get_child(-1) as MeshInstance3D
	hat.position.y = rise
	hat.rotation.x = tilt

static func _brim(v: V, dye: Color, band: Color, width: int) -> void:
	v._shape(dye,[[-3,width,width,0,0],[0,width,width,0,0],[2,16,17,0,0],[13,14,14,0,-1],[17,8,10,0,-2]],12)
	v._shape(band,[[1,17,18,0,0],[6,16,17,0,0]],12)
	_hat(v,3.0,-0.06)

static func _cap(v: V, dye: Color, trim: Color) -> void:
	v._shape(dye,[[-3,15,16,0,0],[6,19,20,0,3],[12,17,18,0,2],[14,9,8,0,0]],12)
	v._shape(INK,[[-4,16,12,0,13],[-2,16,12,0,13]],12)
	v._shape(trim,[[-2,16,17,0,0],[2,18,19,0,1]],12)
	_hat(v,3.0,-0.09)

static func _knit(v: V, dye: Color, trim: Color) -> void:
	v._shape(Color(dye,1.0),[[-3,16,17,0,0],[11,16,16,0,-2],[20,12,12,0,-6],[25,3,4,0,-10]])
	v._shape(trim,[[-3,18,18,0,0],[3,18,18,0,0]])
	v._shape(trim,[[9,17,17,0,-2],[12,16,16,0,-3]])
	_hat(v)

static func _sou_wester(v: V, dye: Color) -> void:
	# The rain flap hangs down the back, clear of the eyes.
	v._shape(dye,[[-17,19,9,0,-21],[-3,23,12,0,-19]],12)
	v._shape(dye,[[-4,23,27,0,-5],[-2,23,27,0,-5],[1,17,18,0,0],[9,15,16,0,-1],[14,8,10,0,-2]],12)
	v._shape(OAT,[[1,18,19,0,0],[4,17,18,0,0]],12)
	_hat(v,3.0,-0.1)

static func _helmet(v: V, dye: Color) -> void:
	v._shape(dye,[[-3,18,19,0,1],[1,18,19,0,1],[10,15,15,0,0],[16,8,9,0,0]],12)
	v._shape(INDIGO,[[1,18,19,0,1],[6,17,18,0,0]],12)
	v._shape(BRASS,[[1,7,4,0,20],[9,7,4,0,20]],4)
	v._shape(INK,[[2,5,3,0,22],[8,5,3,0,22]],4)
	v._shape(OAT,[[3,4,2,0,23],[7,4,2,0,23]],4)
	_hat(v)

static func _sash(v: V, dye: Color) -> void:
	v._shape(dye,[[1,6,3,17,13],[13,7,3,12,18],[29,7,3,4,20],[44,7,3,-6,17],[57,7,3,-12,13],[67,5,4,-15,7]])

static func _scarf(v: V, dye: Color, stripe: Color) -> void:
	v._shape(dye,[[62,20,17,0,1],[69,22,21,0,1],[76,19,19,0,1]])
	v._shape(dye,[[13,7,3,15,19],[41,8,3,12,16],[69,8,3,8,19]])
	for y in [17,24]:
		v._shape(stripe,[[y,8,4,14,19],[y+3,8,4,14,19]])

static func _pack(v: V, dye: Color, trim: Color) -> void:
	v._shape(dye,[[4,20,14,0,-28],[51,30,20,0,-30],[75,27,17,0,-31]])
	v._shape(trim,[[71,32,13,0,-33],[76,39,16,0,-33],[90,39,16,0,-33],[95,32,13,0,-33]])
	for x in [-14,14]:
		v._shape(dye,[[8,4,3,x,16],[41,5,3,x,13],[55,5,3,x,12],[65,4,5,x,7]])
		v._shape(LEATHER,[[18,5,4,x,16],[26,5,4,x,15]])
		v._shape(BRASS,[[20,4,2,x,19],[23,4,2,x,19]],4)
		v._shape(LEATHER,[[70,4,15,x,-33],[78,4,19,x,-33],[89,4,19,x,-33],[96,4,14,x,-33]],6)

static func _binoculars(v: V) -> void:
	v._shape(LEATHER,[[27,10,4,0,22],[35,10,4,0,21]])
	v._shape(BRASS,[[29,2,2,0,26],[34,2,2,0,26]])
	for x in [-7,7]:
		v._shape(LEATHER,[[36,2,2,x,21],[65,2,2,x*2,11]])
		v._shape(INK,[[19,7,7,x,23],[32,7,7,x,21],[39,4,4,x,20],[46,4,4,x,20]])
		v._shape(INDIGO,[[24,7.4,7.4,x,23],[32,7.4,7.4,x,21]])
		v._shape(BRASS,[[20,7.5,7.5,x,23],[23,7.5,7.5,x,23]])
		v._shape(BRASS,[[39,5,5,x,20],[41,5,5,x,20]])
		v._shape(INK,[[43,5,5,x,20],[46,5,5,x,20]])

static func _life_vest(v: V, dye: Color) -> void:
	for x in [-13,13]:
		v._shape(dye,[[5,12,11,x,14],[42,12,12,x,13],[64,10,12,x,5]])
		v._shape(OAT,[[38,13,13,x,13],[46,12,13,x,12]])
	v._shape(INDIGO,[[15,28,23,0,2],[23,28,23,0,2]])
	v._shape(INDIGO,[[15,36,6,0,24],[23,36,6,0,24]],4)
	v._shape(INK,[[14,8,5,0,28],[24,8,5,0,28]],4)
	v._shape(BRASS,[[17,5,3,0,31],[21,5,3,0,31]],4)

static func _apron(v: V, dye: Color) -> void:
	v._shape(dye,[[-23,27,18,0,4],[12,26,20,0,3],[38,19,9,0,11],[57,16,6,0,11]])
	v._shape(LEATHER,[[8,10,4,0,24],[12,19,4,0,24],[32,19,4,0,22]],4)
	v._shape(Color("a2614380"),[[27,20,5,0,23],[32,20,5,0,23]],4)
	for x in [-10,10]:
		v._shape(BRASS,[[28,1.5,1.5,x,27],[31,1.5,1.5,x,27]],6)
