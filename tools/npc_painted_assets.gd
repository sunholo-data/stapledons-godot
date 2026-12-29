extends SceneTree
## D-139 image I/O only: slice, uniformly downscale and foot-anchor the preserved RGBA sources.
## --ingest writes the pilot assets. Default checks actual decoded files and their provenance.
const ART := "res://art/npc-painted-v1"
const DEST := "res://assets/characters/npcs"
const POSES := ["front", "back", "profile", "seated_front", "seated_back"]
const CELL := Vector2i(192, 288)
const ANCHOR := Vector2i(96, 272)
const PPM := 144.0
var errors: Array[String] = []
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--ingest" in args: _ingest()
	if "--walk" in args: _ingest_walk(args[args.find("--walk") + 1], args[args.find("--walk") + 2]) # <id> <rendered frames dir>
	_check()
	for message: String in errors: printerr("FAIL ", message)
	print("painted-npc-assets: 5 identities, 25 poses, %d failures" % errors.size())
	quit(1 if not errors.is_empty() else 0)
func _doc(path: String) -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return value if value is Dictionary else {}
func _png(path: String) -> Image:
	if not FileAccess.file_exists(path): return null
	var image := Image.new()
	return image if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK else null
func _matte(image: Image) -> void:
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			# Mechanical alpha cleanup only. RGB behind zero alpha is discarded, never keyed.
			if c.a <= 0.04: image.set_pixel(x, y, Color.TRANSPARENT)
func _ingest() -> void:
	var source := _doc(ART.path_join("roster.json"))
	if source.is_empty(): errors.append("source roster missing"); return
	var rear := _png(ART.path_join("sources/seated_back.png"))
	if rear == null: errors.append("seated back atlas missing"); return
	var old := _doc(DEST.path_join("manifest.json"))
	var catalog := {"schema": "stapledons.npc.painted/1", "status": "visual pilot; not approved for production", "canvas_px": [CELL.x, CELL.y], "foot_anchor_px": [ANCHOR.x, ANCHOR.y], "px_per_m": PPM, "characters": []}
	DirAccess.make_dir_recursive_absolute(DEST)
	for i in source.characters.size():
		var entry: Dictionary = source.characters[i].duplicate(true)
		var path := ART.path_join("sources/%s.png" % entry.id)
		var sheet := _png(path)
		if sheet == null: errors.append("missing source " + path); continue
		entry.poses = {}
		entry.source = path; entry.source_sha256 = FileAccess.get_sha256(path)
		entry.style_sha256 = FileAccess.get_sha256(source.style_reference)
		if not str(entry.portrait).is_empty(): entry.portrait_sha256 = FileAccess.get_sha256(entry.portrait)
		for pose_index in POSES.size():
			var pose: String = POSES[pose_index]
			var origin: Image = sheet if pose_index < 4 else rear
			var size := origin.get_size() / (Vector2i(2, 2) if pose_index < 4 else Vector2i(3, 2))
			var index: int = pose_index if pose_index < 4 else i
			var columns := 2 if pose_index < 4 else 3
			var frame := origin.get_region(Rect2i(Vector2i(index % columns, index / columns) * size, size))
			_matte(frame)
			var box := frame.get_used_rect()
			if box.size.x < 30 or box.size.y < 100: errors.append("empty source pose " + entry.id + "/" + pose); continue
			var crop := frame.get_region(box)
			var height := roundi(float(entry.height_m) * PPM * (0.75 if pose.begins_with("seated") else 1.0))
			var scale := float(height) / box.size.y
			if scale > 1.: errors.append("source would need upscaling " + entry.id + "/" + pose); continue
			var width := roundi(box.size.x * scale)
			if width > CELL.x - 16: errors.append("pose wider than canvas " + entry.id + "/" + pose); continue
			crop.resize(width, height, Image.INTERPOLATE_LANCZOS)
			_matte(crop)
			var feet := _feet(crop)
			var offset := ANCHOR - feet
			if offset.x < 4 or offset.y < 4 or offset.x + width > CELL.x - 4: errors.append("pose clipped " + entry.id + "/" + pose); continue
			var canvas := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			canvas.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), offset)
			var file := "%s_%s.png" % [entry.id, pose]
			if canvas.save_png(DEST.path_join(file)) != OK: errors.append("save failed " + file); continue
			entry.poses[pose] = {"file": file, "sha256": FileAccess.get_sha256(DEST.path_join(file)), "source_crop": [box.position.x, box.position.y, box.size.x, box.size.y], "source_grid": [columns, 2], "source_cell": index, "source_file": path if pose_index < 4 else ART.path_join("sources/seated_back.png"), "source_sha256": FileAccess.get_sha256(path if pose_index < 4 else ART.path_join("sources/seated_back.png")), "height_px": height}
		for before: Dictionary in old.get("characters", []): # a walk cut from this same painting still holds
			if before.id == entry.id and before.has("walk") and before.walk.source_sha256 == entry.source_sha256: entry.walk = before.walk
		catalog.characters.append(entry)
	if errors.is_empty(): FileAccess.open(DEST.path_join("manifest.json"), FileAccess.WRITE).store_string(JSON.stringify(catalog, "  ") + "\n")
## D-242 V1: a rigged side-view walk (~/dev/blender/scripts/stapledon_resident_walk_v1.py) becomes one sheet of
## ordinary cells: the same scale, and the deck line and the hips' line on the same anchor as the poses.
const WALK_COLUMNS := 6
func _ingest_walk(id: String, dir: String) -> void:
	var path := DEST.path_join("manifest.json")
	var catalog := _doc(path)
	var track := _doc(dir.path_join("track.json"))
	var found: Array = catalog.get("characters", []).filter(func(c: Dictionary) -> bool: return c.id == id)
	var files := Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".png"))
	files.sort()
	if found.size() != 1 or track.is_empty() or files.is_empty(): errors.append("no walk to bring in for " + id); return
	var side := roundi(float(track.canvas_px) / float(track.px_per_m) * PPM)
	var at := ANCHOR - Vector2i(roundi(float(track.anchor_px[0]) / track.canvas_px * side), roundi(float(track.anchor_px[1]) / track.canvas_px * side))
	var sheet := Image.create_empty(CELL.x * WALK_COLUMNS, CELL.y * ceili(files.size() / float(WALK_COLUMNS)), false, Image.FORMAT_RGBA8)
	for i in files.size():
		var frame := _png(dir.path_join(files[i]))
		frame.resize(side, side, Image.INTERPOLATE_LANCZOS); _matte(frame)
		var box := frame.get_used_rect()
		if not Rect2i(Vector2i(2, 2), CELL - Vector2i(4, 4)).encloses(Rect2i(box.position + at, box.size)): errors.append("walk frame clipped " + files[i]); return
		sheet.blit_rect(frame, box, Vector2i(i % WALK_COLUMNS, i / WALK_COLUMNS) * CELL + box.position + at)
	var file := id + "_walk.png"
	if sheet.save_png(DEST.path_join(file)) != OK: errors.append("save failed " + file); return
	found[0].walk = {"file": file, "sha256": FileAccess.get_sha256(DEST.path_join(file)), "frames": files.size(), "columns": WALK_COLUMNS,
		"cycle_m": snappedf(float(track.cycle_px) / float(track.px_per_m), 0.0001), "source_sha256": found[0].source_sha256, "rig": "stapledon_resident_walk_v1"}
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(catalog, "  ") + "\n")
func _check_walk(character: Dictionary) -> void:
	var walk: Dictionary = character.walk
	var path := DEST.path_join(walk.file)
	var sheet := _png(path)
	if sheet == null or FileAccess.get_sha256(path) != walk.sha256: errors.append("walk sheet missing or changed " + path); return
	if walk.source_sha256 != character.source_sha256: errors.append("walk was cut from another painting " + path)
	if sheet.get_size() != Vector2i(CELL.x * int(walk.columns), CELL.y * ceili(float(walk.frames) / float(walk.columns))): errors.append("walk sheet size " + path); return
	for i in int(walk.frames):
		var box := sheet.get_region(Rect2i(Vector2i(i % int(walk.columns), i / int(walk.columns)) * CELL, CELL)).get_used_rect()
		if box.position.x < 2 or box.position.y < 2 or box.end.x > CELL.x - 2: errors.append("walk frame %d reaches its border %s" % [i, path])
		# the far foot is painted up to 7 px higher than the near one: it stands further off
		if box.end.y - 1 > ANCHOR.y + 3 or box.end.y - 1 < ANCHOR.y - 8: errors.append("walk frame %d leaves the deck %s" % [i, path])
func _feet(image: Image) -> Vector2i:
	var y := image.get_height() - 1
	while y > 0:
		var left := image.get_width(); var right := -1
		for x in image.get_width():
			if image.get_pixel(x, y).a >= 0.5: left = mini(left, x); right = maxi(right, x)
		if right >= left:
			# Include both soles in the bottom 12 px rather than anchoring to a single curved toe.
			for row in range(maxi(0, y - 12), y + 1):
				for x in image.get_width():
					if image.get_pixel(x, row).a >= 0.5: left = mini(left, x); right = maxi(right, x)
			return Vector2i(roundi((left + right) * 0.5), y)
		y -= 1
	return Vector2i.ZERO
func _check() -> void:
	var catalog := _doc(DEST.path_join("manifest.json"))
	if catalog.get("schema") != "stapledons.npc.painted/1" or catalog.get("characters", []).size() != 5: errors.append("catalog missing or malformed"); return
	var ids: Array[String] = []
	var style: String = str(_doc(ART.path_join("roster.json")).get("style_reference", ""))
	for character: Dictionary in catalog.characters:
		if character.id in ids: errors.append("duplicate identity " + character.id)
		ids.append(character.id)
		if FileAccess.get_sha256(character.source) != character.source_sha256: errors.append("source hash mismatch " + character.id)
		if style.is_empty() or FileAccess.get_sha256(style) != character.style_sha256: errors.append("captain style reference changed " + character.id)
		if not str(character.portrait).is_empty() and FileAccess.get_sha256(character.portrait) != character.portrait_sha256: errors.append("portrait identity source changed " + character.id)
		if character.has("walk"): _check_walk(character)
		for pose: String in POSES:
			if not character.poses.has(pose): errors.append("missing pose " + character.id + "/" + pose); continue
			var data: Dictionary = character.poses[pose]
			var path := DEST.path_join(data.file)
			var image := _png(path)
			if image == null: errors.append("missing PNG " + path); continue
			if image.get_size() != CELL or not image.detect_alpha(): errors.append("canvas or alpha invalid " + path)
			if FileAccess.get_sha256(path) != data.sha256 or FileAccess.get_sha256(data.source_file) != data.source_sha256: errors.append("pose/source hash mismatch " + path)
			var box := image.get_used_rect()
			if box.position.x < 4 or box.position.y < 4 or box.end.x > CELL.x - 4 or box.end.y > CELL.y - 4: errors.append("nontransparent border " + path)
			if absi(_feet(image).y - ANCHOR.y) > 1 or absi(_feet(image).x - ANCHOR.x) > 1: errors.append("foot anchor drift " + path)
			if not pose.begins_with("seated") and absi(box.size.y - roundi(float(character.height_m) * PPM)) > 3: errors.append("height drift " + path)
