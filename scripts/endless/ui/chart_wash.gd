extends ColorRect
## The colour wash sits behind Sheet. Its small pen drawings share Sheet's
## coordinates, clip and filter. Both take the same transformed chart rectangle.

const MARKS = preload("res://assets/ui/map/chart_marks.svg")
const PAINT = preload("res://shaders/chart_wash.gdshader")

var _ink := ShaderMaterial.new()
var _source: Image
var _marks := PackedVector4Array()
var _ocean := false

func _init() -> void:
	name = "Underpainting"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	_ink.shader = PAINT
	material = _ink

func paint(sheet: Control, chart: Rect2, metres: float, field: Image, tex: Texture2D,
		printed: Texture2D, fine: bool, k: float, bare_peaks: bool) -> void:
	size = sheet.size
	visible = tex != null
	if not visible:
		sheet.draw_rect(Rect2(Vector2.ZERO,size),Color("ece5d0") if printed == null or fine else Color("2c7096"))
		if printed != null: sheet.draw_texture_rect(printed,chart,false)
		return
	if _source != field:
		_source = field
		_ink.set_shader_parameter("height_water_forest",tex)
		_ink.set_shader_parameter("metres",metres)
		_ink.set_shader_parameter("engraved",fine)
		_ink.set_shader_parameter("bare_peaks",bare_peaks)
		if fine: _ink.set_shader_parameter("detail",printed)
		_ocean = _offshore()
		_ink.set_shader_parameter("ocean",_ocean)
		_marks.clear()
		_stipple(23,false,bare_peaks)
		_stipple(54,true,bare_peaks)
	_ink.set_shader_parameter("origin",-chart.position/chart.size)
	_ink.set_shader_parameter("span",size/chart.size)
	var magnification := chart.size.y/size.y
	var small := smoothstep(1.3,2.5,magnification)
	var scale := k*minf(pow(magnification,0.45),2.4)
	var visible_area := Rect2(Vector2.ZERO,size).grow(54.0*scale)
	var cell := Vector2(1,0.625)*MARKS.get_width()
	for m in _marks:
		var at := chart.position+chart.size*Vector2(m.x,m.y)
		if not visible_area.has_point(at): continue
		var a := (small if m.w < 0.0 else 1.0)*(0.56 if m.z < 3.0 else 0.88)
		if a < 0.01: continue
		var dims := Vector2(1,0.625)*absf(m.w)*scale
		sheet.draw_texture_rect_region(MARKS,Rect2(at-dims*0.5,dims),
			Rect2(Vector2(0,m.z*cell.y),cell),Color(1,1,1,a))

## Leave uncharted margins on paper unless the sides run out to sea.
func _offshore() -> bool:
	var n := _source.get_height()
	var right := _source.get_width()-1
	var sea := 0.0
	for y in n:
		sea += _source.get_pixel(0,y).g+_source.get_pixel(right,y).g
	return sea/(2*n) > 0.92

## Stipple twice, with closer spacing for the finer pen. Each drawing is
## (u,v,atlas row,width). The finer pen has negative width. Jitter the
## positions once per survey, never when the pilot pans or changes scale.
func _stipple(n: int, fine: bool, bare_peaks: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = n*3721
	var res := _source.get_size()
	var cols := maxi(1,roundi(n*float(res.x)/res.y))
	var r := maxi(1,roundi(res.y*0.38/n))
	for y in n:
		# Room for the sea in the frame either side of the surveyed box.
		for x in range(-cols/2,cols+cols/2):
			var point := (Vector2(x,y)+Vector2(0.2,0.2)+Vector2(rng.randf(),rng.randf())*0.6)/Vector2(cols,n)
			var pos := Vector2i(point*Vector2(res)).clamp(Vector2i.ONE*r,res-Vector2i.ONE*(1+r))
			var s := _source.get_pixelv(pos)
			var roll := rng.randf()
			var variant := rng.randf()
			var w := rng.randf_range(0.84,1.24)*(0.65 if fine else 1.0)
			var row: int
			var outside := x < 0 or x >= cols
			if outside or s.g > 0.85:
				if roll > 0.033 or (outside and not _ocean): continue
				if not outside:
					# Leave the narrow bays free of wave marks.
					if s.r > -38.0 or minf(_source.get_pixel(pos.x-r,pos.y).g,_source.get_pixel(pos.x+r,pos.y).g) < 0.9: continue
				row = 0 if variant < 0.62 else (1 if variant < 0.88 else 2)
				w *= 27.0 if row == 0 else 46.0
			elif s.g > 0.15:
				continue
			elif s.b > 0.12 and roll < 0.6*s.b:
				row = 3 if variant < 0.56 else 4
				w *= 22.0
			elif s.r > 80.0 and roll < (0.67 if fine else 0.94):
				var high := -INF
				var cliff := false
				for offset: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					var other := _source.get_pixelv(pos+offset*r)
					high = maxf(high,other.r)
					if other.g > 0.5: cliff = true
				if high > s.r + (0.0 if fine else 10.0): continue
				row = 5 if bare_peaks or s.r < 300.0 else (6 if variant < 0.55 else 7)
				# Keep the pen clear of the shore on narrow headlands.
				w *= 19.0 if cliff else 30.0
			else:
				continue
			_marks.append(Vector4(point.x,point.y,row,-w if fine else w))
