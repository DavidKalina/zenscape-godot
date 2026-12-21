class_name Scrapbook
extends RefCounted
## The photos people gave the player (docs/design/stunt-park/spec-three-people.md):
## each a PNG in its own folder under user:// with an index (index.json) of
## {file, who, stunt, when} and "for", the challenge it shows finished (a
## world's challenges name them; "" for any other flyby). Saved at once,
## each write to a .tmp renamed over the old. A missing or broken image is
## skipped by `load_image`; a broken index reads as empty. Never touches
## pilot.json.
##
## The folder is DEFAULT_DIR, or `--scrapbook-dir=<path>` on the launch, or
## `Scrapbook.folder = ...` before `open` (checks use a throwaway folder).

const LaunchArgs = preload("res://scripts/launch_args.gd")
const DEFAULT_DIR := "user://scrapbook"
const INDEX := "index.json"

static var folder := ""

var dir := ""
var _list: Array[Dictionary] = []

static func folder_now() -> String:
	if folder != "": return folder
	for a in LaunchArgs.user_args():
		if a.begins_with("--scrapbook-dir="): return a.get_slice("=",1)
	return DEFAULT_DIR

static func open() -> Scrapbook:
	var book := Scrapbook.new()
	book.dir = folder_now()
	book._load()
	return book

func _load() -> void:
	_list.clear()
	var path := dir.path_join(INDEX)
	if not FileAccess.file_exists(path): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Array: return
	for e: Variant in data:
		if e is Dictionary and e.has("file"):
			_list.append({"file":str(e.file),"who":str(e.get("who","")),"stunt":str(e.get("stunt","")),"when":int(e.get("when",0)),"for":str(e.get("for",""))})

## Keeps `image` with who took it and the stunt; written at once.
func add(image: Image, who: String, stunt: String, png := PackedByteArray(), challenge := "") -> void:
	if image == null or image.is_empty(): return
	DirAccess.make_dir_recursive_absolute(dir)
	var when := int(Time.get_unix_time_from_system())
	var file := "photo_%d_%d.png" % [when,_list.size()]
	while FileAccess.file_exists(dir.path_join(file)): file = "photo_%d_%d_%d.png" % [when,_list.size(),randi()%10000]
	var tmp := dir.path_join(file+".tmp")
	if png.is_empty():
		if image.save_png(tmp) != OK: return
	else:
		var f := FileAccess.open(tmp,FileAccess.WRITE)
		if f == null or not f.store_buffer(png): return
		f.close()
	if DirAccess.rename_absolute(tmp,dir.path_join(file)) != OK: return
	_list.append({"file":file,"who":who,"stunt":stunt,"when":when,"for":challenge})
	_save()

func _save() -> void:
	var path := dir.path_join(INDEX)
	var f := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(_list,"\t"))
	f.close()
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(path+".tmp",path)

## The photos, newest first: {file, who, stunt, when, for}.
func photos() -> Array[Dictionary]:
	var out: Array[Dictionary] = _list.duplicate()
	out.reverse()
	return out

## The image of an entry, or null when its file is gone or broken.
func load_image(entry: Dictionary) -> Image:
	var path := dir.path_join(str(entry.get("file","")))
	if not FileAccess.file_exists(path): return null
	var bytes := FileAccess.get_file_as_bytes(path)
	# A PNG's signature first: a cut-off or foreign file is skipped quietly.
	if bytes.size() < 64 or bytes.slice(0,8) != PackedByteArray([137,80,78,71,13,10,26,10]): return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.is_empty(): return null
	return img
