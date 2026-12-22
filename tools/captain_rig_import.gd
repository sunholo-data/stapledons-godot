extends SceneTree
## D-242: bring the rigged captain's rendered frames into the game (authoring step, headless):
##   godot --headless --path . --script tools/captain_rig_import.gd -- --src <dir>
## <dir> holds walk_<facing>/NNN.png with track.json, and idle_<facing>/NNN.png, rendered by the Blender
## rig (art/captain-rig-v1/NOTES.md) on the contract canvas's proportions. Each frame becomes a trimmed cell in
## assets/characters/captain/anim/y0/, and the manifest's walk and idle clips are rewritten. One vertical
## shift per facing puts the standing soles on the deck line; walking frames keep that same shift, so the
## body's own rise and fall survives and a foot in front stays lower on the picture (captain_fx.gdshader
## draws it on the deck). "planted" lists each flat sole [side, x, y] in cell px for the slide check.
const Frames := preload("res://tools/captain_frames.gd")
const DIR := "res://assets/characters/captain"
const FACINGS := ["back", "back_34", "profile", "front_34", "front"]
const IDLE_FPS := 3.0 ## every second rendered idle frame: she moves under half a cell px between them, and the stage stays inside 3 MiB / 32 MiB


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var src := args[args.find("--src") + 1]
	var path := DIR.path_join("manifest.json")
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var s: float = m.anim.cell_scale
	var walk := {}
	var idle := {}
	var cycle_px := 0.0
	var count := 0
	for f: String in FACINGS:
		var stand := _cells(src.path_join("idle_" + f), "idle_" + f, s, 2)
		var dy := -int(Frames.sole_below_anchor_px(stand[0], s) + Frames.SETTLE_LIFT_PX)
		var steps := _cells(src.path_join("walk_" + f), "walk_" + f, s)
		var track: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src.path_join("walk_%s/track.json" % f)))
		cycle_px = float(track.cycle_px)
		for i in steps.size():
			steps[i]["planted"] = track.planted[i].map(func(p: Array) -> Array: return [p[0], snappedf(float(p[1]) * s, 0.001), snappedf(float(p[2]) * s + dy, 0.001)])
		for e: Dictionary in stand + steps:
			e.crop[1] += dy
		idle[f] = stand
		walk[f] = steps
		count += stand.size() + steps.size()
	m.anim.clips["walk"] = {"kind": "gait", "source": "rig", "cycle_m": snappedf(cycle_px / 720.0, 0.0001), "contacts": [[0.0, "R"], [0.5, "L"]], "stages": {"0": walk},
		"cycle_note": "D-242: the rigged walk covers cycle_m of deck a cycle across the view; away and toward it is drawn foreshortened for a 29 deg view."}
	m.anim.clips["idle"] = {"kind": "time", "source": "rig", "fps": IDLE_FPS, "loop": true, "stages": {"0": idle}}
	# The files and notes of frames no clip uses any more.
	var used := {}
	for clip: String in m.anim.clips:
		for f: String in m.anim.clips[clip].stages["0"]:
			for e: Dictionary in m.anim.clips[clip].stages["0"][f]:
				used[str(e.file).get_file().get_basename()] = true
	for key: String in ["ingest_head_dy_px", "ingest_pin_px", "ingest_pin_wanted_px", "ingest_scale", "settle_dy_cell_px"]:
		for k: String in m.anim.get(key, {}).keys():
			if not used.has(k):
				m.anim[key].erase(k)
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(JSON.stringify(m, "  ") + "\n")
	out.close()
	print("captain-rig-import: %d frames, cycle %.4f m" % [count, cycle_px / 720.0])
	quit()


func _cells(dir: String, name: String, s: float, every := 1) -> Array:
	var out := []
	var files := Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".png"))
	files.sort()
	files = range(0, files.size(), every).map(func(k: int) -> String: return files[k])
	for i in files.size():
		var img := Image.load_from_file(dir.path_join(files[i]))
		img.convert(Image.FORMAT_RGBA8)
		img.resize(int(1024 * s), int(1536 * s), Image.INTERPOLATE_LANCZOS)
		for y in img.get_height(): # resampling leaves near-invisible specks that would widen every cell
			for x in img.get_width():
				if img.get_pixel(x, y).a < 0.02:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
		var box := img.get_used_rect().grow(1).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var file := "anim/y0/%s_%02d.webp" % [name, i]
		img.get_region(box).save_webp(ProjectSettings.globalize_path(DIR.path_join(file)), true, 0.85)
		out.append({"file": file, "crop": [box.position.x, box.position.y, box.size.x, box.size.y], "flip": false})
	return out
