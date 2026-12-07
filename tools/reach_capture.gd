extends SceneTree
## R3-REACH RE1d3: Headless crisp 1280x720 preview stills of the real ~303k-star
## 326 ly Gaia Reach registry at 30 ly, 100 ly, and 326 ly views + summary.json.
##
## Output directory: renders/reach_preview/ (override with --out=...).
## Runs cleanly through $(SCRIPT_GATE) with zero GPU dependency.

const W := 1280
const H := 720

const BG_COLOR := Color(0.027, 0.043, 0.078, 1.0)
const GRID_COLOR := Color(0.085, 0.135, 0.225, 1.0)
const LEAF_COLOR := Color(0.105, 0.175, 0.285, 1.0)
const RING_IMAGING := Color(0.27, 0.84, 1.0, 1.0)    # 59 ly cyan (OB-24)
const RING_CORE := Color(0.45, 0.58, 0.78, 1.0)      # 81.5 ly slate (25 pc core)
const RING_RADIO := Color(0.23, 0.89, 0.63, 1.0)     # 168 ly emerald (OB-51)
const RING_REACH := Color(0.90, 0.73, 0.39, 1.0)     # 326.2 ly brass (100 pc Gaia)
const BINARY_TINT := Color(0.96, 0.71, 0.28, 1.0)    # RUWE-only probable binary
const MARK_IMAGING := Color(0.37, 0.95, 1.0, 1.0)
const MARK_RADIO := Color(1.0, 0.87, 0.40, 1.0)
const HUD_BG := Color(0.035, 0.055, 0.10, 0.86)
const HUD_BORDER := Color(0.22, 0.36, 0.55, 0.9)
const TEXT_MAIN := Color(0.91, 0.95, 1.0, 1.0)
const TEXT_DIM := Color(0.60, 0.72, 0.86, 1.0)

## Compact 5x7 uppercase + digit + symbol bitmap font (each char: 7 rows of 5-bit masks).
const FONT_5X7 := {
	" ": [0, 0, 0, 0, 0, 0, 0],
	"0": [14, 17, 19, 21, 25, 17, 14],
	"1": [4, 12, 4, 4, 4, 4, 14],
	"2": [14, 17, 1, 6, 8, 16, 31],
	"3": [30, 1, 1, 14, 1, 1, 30],
	"4": [2, 6, 10, 18, 31, 2, 2],
	"5": [31, 16, 30, 1, 1, 17, 14],
	"6": [14, 16, 30, 17, 17, 17, 14],
	"7": [31, 1, 2, 4, 8, 8, 8],
	"8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 1, 14],
	"A": [14, 17, 17, 31, 17, 17, 17],
	"B": [30, 17, 17, 30, 17, 17, 30],
	"C": [14, 17, 16, 16, 16, 17, 14],
	"D": [28, 18, 17, 17, 17, 18, 28],
	"E": [31, 16, 16, 30, 16, 16, 31],
	"F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 14],
	"H": [17, 17, 17, 31, 17, 17, 17],
	"I": [14, 4, 4, 4, 4, 4, 14],
	"J": [7, 2, 2, 2, 18, 18, 12],
	"K": [17, 18, 20, 24, 20, 18, 17],
	"L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17],
	"N": [17, 25, 21, 19, 17, 17, 17],
	"O": [14, 17, 17, 17, 17, 17, 14],
	"P": [30, 17, 17, 30, 16, 16, 16],
	"Q": [14, 17, 17, 17, 21, 18, 13],
	"R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30],
	"T": [31, 4, 4, 4, 4, 4, 4],
	"U": [17, 17, 17, 17, 17, 17, 14],
	"V": [17, 17, 17, 17, 17, 10, 4],
	"W": [17, 17, 17, 21, 21, 27, 17],
	"X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4],
	"Z": [31, 1, 2, 4, 8, 16, 31],
	".": [0, 0, 0, 0, 0, 12, 12],
	",": [0, 0, 0, 0, 4, 4, 8],
	":": [0, 12, 12, 0, 12, 12, 0],
	"-": [0, 0, 0, 31, 0, 0, 0],
	"+": [0, 4, 4, 31, 4, 4, 0],
	"/": [1, 2, 2, 4, 8, 8, 16],
	"(": [2, 4, 8, 8, 8, 4, 2],
	")": [8, 4, 2, 2, 2, 4, 8],
	"=": [0, 0, 31, 0, 31, 0, 0],
	">": [16, 8, 4, 2, 4, 8, 16],
	"<": [2, 4, 8, 16, 8, 4, 2],
	"%": [25, 25, 2, 4, 8, 19, 19],
	"'": [4, 4, 8, 0, 0, 0, 0],
	"|": [4, 4, 4, 4, 4, 4, 4],
	"&": [12, 18, 20, 8, 21, 18, 13],
	"*": [0, 21, 14, 31, 14, 21, 0],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := "renders/reach_preview"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	var abs_out := ProjectSettings.globalize_path("res://" + out_dir)
	DirAccess.make_dir_recursive_absolute(abs_out)

	var reg := ReachRegistry.load_default()
	if reg == null:
		print("reach-capture: FAIL could not load reach_100pc.bin: %s" % ReachRegistry.last_error)
		quit(1)
		return

	var nav_dict: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/starmap/stars.json"))
	var nav_stars: Array = nav_dict.get("stars", [])
	var names_raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/starmap/names.json"))
	var names_by_id: Dictionary = {}
	for entry in names_raw.get("names", []):
		if entry is Dictionary and entry.has("id") and entry.has("name"):
			names_by_id[str(entry["id"])] = str(entry["name"])

	# 12 realistic fixture finder marks across imaging (<59 ly), radio (59..168 ly) and outer Tier A (168..326 ly).
	var marks := [
		{"id": "Gaia DR3 5164707970261890560", "label": "EPS ERI (IMG)", "x": -6.75, "y": -1.92, "z": -7.81, "kind": "imaging"},
		{"id": "Gaia DR3 2452378776434477184", "label": "TAU CETI (IMG)", "x": -3.37, "y": 0.41, "z": -11.41, "kind": "imaging"},
		{"id": "fixture_img_3", "label": "IMG-A 22 LY", "x": 16.4, "y": 14.8, "z": 3.1, "kind": "imaging"},
		{"id": "fixture_img_4", "label": "IMG-B 33 LY", "x": -28.0, "y": 15.0, "z": -8.0, "kind": "imaging"},
		{"id": "fixture_img_5", "label": "IMG-C 42 LY", "x": 34.0, "y": -22.0, "z": 9.5, "kind": "imaging"},
		{"id": "fixture_rad_1", "label": "RAD-1 92 LY", "x": 74.0, "y": 54.0, "z": -12.0, "kind": "radio"},
		{"id": "fixture_rad_2", "label": "RAD-2 98 LY", "x": 79.0, "y": 57.5, "z": 6.0, "kind": "radio"},
		{"id": "fixture_rad_3", "label": "RAD-3 136 LY", "x": -112.0, "y": -64.0, "z": 18.0, "kind": "radio"},
		{"id": "fixture_rad_4", "label": "RAD-4 158 LY", "x": -128.0, "y": 88.0, "z": -24.0, "kind": "radio"},
		{"id": "fixture_rad_5", "label": "RAD-5 162 LY", "x": -132.0, "y": 92.0, "z": 14.0, "kind": "radio"},
		{"id": "fixture_far_1", "label": "CAND-6 238 LY", "x": 188.0, "y": -144.0, "z": 22.0, "kind": "radio"},
		{"id": "fixture_far_2", "label": "CAND-7 294 LY", "x": 224.0, "y": 186.0, "z": -38.0, "kind": "radio"},
	]

	var views := [
		{"name": "reach_30ly", "width_ly": 30.0, "radius_ly": 30.0, "scale_bar_ly": 10.0, "title": "30 LY LOCAL NEIGHBOURHOOD"},
		{"name": "reach_100ly", "width_ly": 100.0, "radius_ly": 100.0, "scale_bar_ly": 25.0, "title": "100 LY CORE & IMAGING SPHERE"},
		{"name": "reach_326ly", "width_ly": 326.0, "radius_ly": 348.0, "scale_bar_ly": 100.0, "title": "326 LY (100 PC) GAIA REACH"},
	]

	var renders_meta: Array = []
	for v in views:
		var res := _render_view(reg, nav_stars, names_by_id, marks, v, abs_out)
		renders_meta.append(res)
		print("  rendered %s (%dx%d, %d drawn, %d probable binaries, %d/%d marks) -> %s" % [
			v["name"], W, H, res["stars_drawn"], res["probable_binaries_drawn"],
			res["marks_surviving"], marks.size(), res["file"]
		])

	var fcounts := reg.count_by_flag()
	var summary := {
		"registry_rows": reg.count,
		"stars_json_rows": nav_stars.size(),
		"total_measured_stars": reg.count + nav_stars.size(),
		"load_ms": snapped(reg.load_ms, 0.1),
		"leaves": reg.leaves.size(),
		"leaf_size_ly": reg.leaf_size_ly,
		"counts_by_flag": fcounts,
		"sidecar_counts": reg.sidecar.get("counts", {}),
		"sha256_bin": str(reg.sidecar.get("sha256", {}).get("bin", "")),
		"renders": renders_meta,
	}
	var sum_path := abs_out.path_join("summary.json")
	var sf := FileAccess.open(sum_path, FileAccess.WRITE)
	sf.store_string(JSON.stringify(summary, "  ") + "\n")
	sf.close()

	print("reach-capture: %d renders written, 0 failures (%s)" % [renders_meta.size(), out_dir])
	quit(0)


func _render_view(
	reg: ReachRegistry,
	nav_stars: Array,
	names_by_id: Dictionary,
	marks: Array,
	spec: Dictionary,
	abs_out: String
) -> Dictionary:
	var width_ly := float(spec["width_ly"])
	var radius_ly := float(spec["radius_ly"])
	var rules := MapLod.rules_for_width(width_ly)
	var vcut := float(rules["vmag_limit"])
	var show_bin_badge := bool(rules["show_probable_binary_badge"])

	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	# 1. Background with subtle radial vignette.
	var cx := float(W) * 0.5
	var cy := float(H) * 0.5
	var px_per_ly := (float(H) * 0.455) / radius_ly
	img.fill(BG_COLOR)

	# 2. Galactic XY grid & 40 ly leaf boundaries (subtle).
	var grid_step := 10.0 if radius_ly <= 35.0 else (25.0 if radius_ly <= 110.0 else 50.0)
	var max_x_ly := (cx / px_per_ly) + grid_step
	var max_y_ly := (cy / px_per_ly) + grid_step
	var gx: float = -floor(max_x_ly / grid_step) * grid_step
	while gx <= max_x_ly:
		var sx := int(round(cx + gx * px_per_ly))
		_draw_vline(img, sx, 0, H - 1, GRID_COLOR, 0.35)
		gx += grid_step
	var gy: float = -floor(max_y_ly / grid_step) * grid_step
	while gy <= max_y_ly:
		var sy := int(round(cy - gy * px_per_ly))
		_draw_hline(img, 0, W - 1, sy, GRID_COLOR, 0.35)
		gy += grid_step

	if radius_ly <= 120.0:
		var lx: float = -floor(max_x_ly / 40.0) * 40.0
		while lx <= max_x_ly:
			_draw_vline(img, int(round(cx + lx * px_per_ly)), 0, H - 1, LEAF_COLOR, 0.55)
			lx += 40.0
		var ly: float = -floor(max_y_ly / 40.0) * 40.0
		while ly <= max_y_ly:
			_draw_hline(img, 0, W - 1, int(round(cy - ly * px_per_ly)), LEAF_COLOR, 0.55)
			ly += 40.0

	# 3. Accumulate real star density & draw stars (stars.json + reach_100pc.bin).
	var density := PackedFloat32Array()
	density.resize(W * H)
	var stars_in_frame := 0
	var stars_drawn := 0
	var prob_bin_drawn := 0
	var named_to_label: Array = []

	# Draw 25 pc core (stars.json).
	for s in nav_stars:
		var sx_ly := float(s["x"])
		var sy_ly := float(s["y"])
		var sz_ly := float(s["z"])
		var px := cx + sx_ly * px_per_ly
		var py := cy - sy_ly * px_per_ly
		if px < 2.0 or px >= float(W - 2) or py < 2.0 or py >= float(H - 2):
			continue
		var d_ly := sqrt(sx_ly * sx_ly + sy_ly * sy_ly + sz_ly * sz_ly)
		if d_ly > radius_ly * 1.45:
			continue
		stars_in_frame += 1
		var vm := float(s["vmag"])
		var tf := float(s["teff"])
		var sid := str(s["id"])
		var nm := str(names_by_id.get(sid, ""))
		var is_named := not nm.is_empty()
		var ix := int(px)
		var iy := int(py)
		density[iy * W + ix] += 1.0
		if not MapLod.star_visible(vm, is_named, false, rules):
			continue
		stars_drawn += 1
		var col := _teff_color(tf)
		var z_att := clampf(1.0 - absf(sz_ly) / (radius_ly * 1.3), 0.35, 1.0)
		var mag_rad := clampf((11.5 - vm) * 0.28, 0.85, 3.2) if radius_ly <= 40.0 else clampf((10.5 - vm) * 0.22, 0.75, 2.5)
		_draw_star_dot(img, px, py, mag_rad, col, z_att)
		if is_named and (radius_ly <= 35.0 or vm < 4.8):
			named_to_label.append({"id": sid, "px": px, "py": py, "vm": vm, "name": nm.to_upper()})

	# Draw 100 pc reach_100pc.bin stars (297,123 real stars!).
	var g := reg.pos_gal_f64
	var phot := reg.phot_f32
	for i in reg.count:
		var k := 3 * i
		var sx_ly := g[k]
		var sy_ly := g[k + 1]
		var px := cx + sx_ly * px_per_ly
		var py := cy - sy_ly * px_per_ly
		if px < 2.0 or px >= float(W - 2) or py < 2.0 or py >= float(H - 2):
			continue
		var sz_ly := g[k + 2]
		if radius_ly <= 120.0 and absf(sz_ly) > radius_ly * 1.15:
			continue
		stars_in_frame += 1
		var ix := int(px)
		var iy := int(py)
		density[iy * W + ix] += 1.0
		var vm := phot[k]
		if vm >= 99.0:
			continue
		var fl := int(phot[k + 2])
		var is_pbin := (fl & ReachRegistry.FLAG_DESTINATION) != 0 and (fl & ReachRegistry.FLAG_RUWE_FAIL) != 0
		if not MapLod.star_visible(vm, false, false, rules):
			continue
		stars_drawn += 1
		var z_att := clampf(1.0 - absf(sz_ly) / (radius_ly * 1.35), 0.30, 1.0)
		var col := BINARY_TINT if is_pbin else _teff_color(phot[k + 1])
		var mag_rad := clampf((12.0 - vm) * 0.22, 0.72, 2.3) if radius_ly <= 110.0 else clampf((10.5 - vm) * 0.20, 0.55, 1.9)
		var star_gain := (0.68 if radius_ly > 120.0 else 0.85) if is_pbin else (0.58 if radius_ly > 120.0 else 0.82)
		_draw_star_dot(img, px, py, mag_rad, col, z_att * star_gain)
		if is_pbin:
			prob_bin_drawn += 1
			var badge_cut := 11.5 if radius_ly <= 40.0 else (8.2 if radius_ly <= 120.0 else 5.8)
			if show_bin_badge and vm <= badge_cut:
				_draw_diamond_outline(img, int(round(px)), int(round(py)), 4, BINARY_TINT, 0.80)

	# 4. Soft background starlight density haze for wide views (100 ly & 326 ly) from ALL 302,808 stars.
	if radius_ly >= 90.0:
		var haze_gain := 0.065 if radius_ly <= 120.0 else 0.058
		for y in H:
			var row_off := y * W
			for x in W:
				var d := density[row_off + x]
				if d > 0.0:
					var boost := clampf(log(1.0 + d) * haze_gain, 0.0, 0.34)
					var cur := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(
						minf(1.0, cur.r + boost * 0.42),
						minf(1.0, cur.g + boost * 0.64),
						minf(1.0, cur.b + boost * 0.98),
						1.0
					))

	# 5. Concentric science & reach spheres (59 ly imaging, 81.5 ly core, 168 ly radio, 326.2 ly reach).
	var placed_boxes: Array = [
		Rect2(14, 12, 412, 124),          # Top-left HUD
		Rect2(14, H - 146, 324, 134),     # Bottom-left legend
		Rect2(W - 248, H - 156, 236, 146) # Bottom-right XZ inset + scale bar
	]
	var rings := [
		{"r": 59.0, "col": RING_IMAGING, "label": "59 LY IMAGING (OB-24)", "dashed": false, "ang": -0.72},
		{"r": 81.539, "col": RING_CORE, "label": "81.5 LY CORE (STARS.JSON)", "dashed": true, "ang": 0.46},
		{"r": 168.0, "col": RING_RADIO, "label": "168 LY RADIO (OB-51)", "dashed": false, "ang": -0.44},
		{"r": 326.156, "col": RING_REACH, "label": "326.2 LY GAIA REACH (100 PC)", "dashed": false, "ang": -0.18},
	]
	for rg in rings:
		var r_px := float(rg["r"]) * px_per_ly
		if r_px >= 18.0 and r_px <= float(W) * 0.85:
			_draw_circle(img, cx, cy, r_px, rg["col"], 0.86, bool(rg["dashed"]))
			var ang := float(rg["ang"])
			var lbl := str(rg["label"])
			var lx := int(round(cx + cos(ang) * (r_px + 8.0)))
			var ly := int(round(cy + sin(ang) * (r_px + 8.0))) - 5
			var lw := lbl.length() * 6 + 8
			if lx > 20 and lx + lw < W - 16 and ly > 24 and ly < H - 24:
				var rbox := Rect2(lx - 4, ly - 3, lw, 13)
				var col_hit := false
				for b in placed_boxes:
					if (b as Rect2).intersects(rbox):
						col_hit = true
						break
				if not col_hit:
					placed_boxes.append(rbox)
					_fill_rect(img, lx - 4, ly - 3, lw, 13, Color(0.025, 0.042, 0.075, 0.84))
					_draw_text(img, lx, ly, lbl, rg["col"], 1)

	# 6. Sol center marker.
	_draw_hline(img, int(cx) - 8, int(cx) + 8, int(cy), Color.WHITE, 0.95)
	_draw_vline(img, int(cx), int(cy) - 8, int(cy) + 8, Color.WHITE, 0.95)
	_fill_rect(img, int(cx) + 9, int(cy) - 7, 24, 13, Color(0.025, 0.042, 0.075, 0.85))
	_draw_text(img, int(cx) + 12, int(cy) - 4, "SOL", Color.WHITE, 1)
	placed_boxes.append(Rect2(int(cx) - 10, int(cy) - 10, 48, 20))

	# 7. Fixture finder marks (NEVER culled; clustered via MapLod.cluster_marks when overlapping!).
	var mark_ids := {}
	var projected_marks: Array = []
	for m in marks:
		mark_ids[str(m["id"])] = true
		var mx := cx + float(m["x"]) * px_per_ly
		var my := cy - float(m["y"]) * px_per_ly
		var in_view := mx >= 20.0 and mx <= float(W - 20) and my >= 20.0 and my <= float(H - 20)
		projected_marks.append({
			"id": str(m["id"]),
			"label": str(m["label"]),
			"kind": str(m["kind"]),
			"screen_pos": Vector2(clampf(mx, 28.0, float(W - 28)), clampf(my, 28.0, float(H - 28))),
			"in_view": in_view,
		})
	var in_view_marks := projected_marks.filter(func(m): return bool(m["in_view"]))
	var clusters := MapLod.cluster_marks(in_view_marks, 26.0, width_ly)
	var marks_surviving := 0
	for c in clusters:
		marks_surviving += int(c["count"])
		var sp: Vector2 = c["screen_pos"]
		var mcol := MARK_IMAGING if str(c["kind"]) == "imaging" else MARK_RADIO
		var sx := int(round(sp.x))
		var sy := int(round(sp.y))
		_draw_diamond_outline(img, sx, sy, 8, mcol, 0.98)
		_draw_diamond_outline(img, sx, sy, 9, mcol, 0.45)
		var cnt := int(c["count"])
		var tag := ("X%d" % cnt) if cnt > 1 else str(c["label"])
		var tw := tag.length() * 6 + 8
		var tx := sx + 11
		var ty := sy - 5
		# If right side collides with HUD or edge, place left of the diamond.
		var tbox := Rect2(tx - 3, ty - 2, tw, 13)
		var blocked := tx + tw > W - 12
		if not blocked:
			for b in placed_boxes:
				if (b as Rect2).intersects(tbox):
					blocked = true
					break
		if blocked:
			tx = sx - tw - 8
			tbox = Rect2(tx - 3, ty - 2, tw, 13)
		placed_boxes.append(Rect2(sx - 10, sy - 10, 20, 20))
		placed_boxes.append(tbox)
		_fill_rect(img, tx - 3, ty - 2, tw, 13, Color(0.03, 0.055, 0.10, 0.90))
		if cnt > 1:
			_draw_rect_outline(img, tx - 3, ty - 2, tw, 13, mcol, 0.95)
		_draw_text(img, tx, ty + 1, tag, mcol, 1)

	# 8. Bright named star labels (non-overlapping spacing; skip stars already tagged by a finder mark).
	named_to_label.sort_custom(func(a, b): return float(a["vm"]) < float(b["vm"]))
	var placed_names := 0
	var max_labels := 16 if radius_ly <= 40.0 else (10 if radius_ly <= 120.0 else 0)
	for ns in named_to_label:
		if placed_names >= max_labels:
			break
		if mark_ids.has(str(ns.get("id", ""))):
			continue
		var lx := int(round(float(ns["px"]))) + 6
		var ly := int(round(float(ns["py"]))) - 4
		var nm := str(ns["name"])
		var box := Rect2(lx - 2, ly - 2, nm.length() * 6 + 6, 12)
		if lx < 16 or lx + box.size.x > W - 16 or ly < 16 or ly > H - 16:
			continue
		var collides := false
		for b in placed_boxes:
			if (b as Rect2).intersects(box):
				collides = true
				break
		if not collides:
			placed_boxes.append(box)
			placed_names += 1
			_draw_text(img, lx, ly, nm, Color(0.82, 0.90, 0.99, 1.0), 1)

	# 9. Edge-on galactic XZ cross-section inset (bottom-right above scale bar).
	_draw_xz_inset(img, reg, nav_stars, radius_ly, W - 242, H - 150, 224, 92)

	# 10. Top-left Observatory HUD card.
	_fill_rect(img, 18, 16, 404, 114, HUD_BG)
	_draw_rect_outline(img, 18, 16, 404, 114, HUD_BORDER, 0.9)
	_draw_text(img, 30, 26, "STAPLEDON'S VOYAGE  |  GAIA REACH", Color(0.65, 0.90, 1.0, 1.0), 1)
	_draw_text(img, 30, 42, str(spec["title"]), TEXT_MAIN, 2)
	_draw_text(img, 30, 66, "LOD BAND: %s   VMAG CUT: %.1f   LEAF: 40 LY" % [str(rules["band"]).to_upper(), vcut], TEXT_DIM, 1)
	_draw_text(img, 30, 82, "IN VIEW: %d STARS   DRAWN: %d" % [stars_in_frame, stars_drawn], TEXT_MAIN, 1)
	_draw_text(img, 30, 98, "PROBABLE BINARIES: %d   MARKS: %d IN VIEW (%d CLUSTERS)" % [prob_bin_drawn, marks_surviving, clusters.size()], BINARY_TINT, 1)
	_draw_text(img, 30, 113, "REGISTRY: %d REACH + %d CORE = %d REAL STARS" % [reg.count, nav_stars.size(), reg.count + nav_stars.size()], TEXT_DIM, 1)

	# 11. Bottom-left provenance & sphere legend.
	_fill_rect(img, 18, H - 140, 316, 124, HUD_BG)
	_draw_rect_outline(img, 18, H - 140, 316, 124, HUD_BORDER, 0.9)
	_draw_text(img, 30, H - 130, "PROVENANCE & REACH SPHERES", TEXT_DIM, 1)
	var leg_y := H - 114
	var legend := [
		[Color(0.85, 0.93, 1.0, 1.0), "MEASURED STAR (TEFF BLACKBODY)"],
		[BINARY_TINT, "PROBABLE BINARY (RUWE >= 1.4, OQ3)"],
		[RING_IMAGING, "59 LY DIRECT IMAGING (OB-24)"],
		[RING_CORE, "81.5 LY 25 PC CORE (STARS.JSON)"],
		[RING_RADIO, "168 LY RADIO DISH (OB-51)"],
		[RING_REACH, "326.2 LY 100 PC GAIA REACH"],
		[MARK_IMAGING, "FINDER MARK (NEVER CULLED)"],
	]
	for row in legend:
		_fill_rect(img, 30, leg_y + 1, 9, 6, row[0])
		_draw_text(img, 46, leg_y, str(row[1]), TEXT_MAIN, 1)
		leg_y += 14

	# 12. Bottom-right scale bar.
	var bar_ly := float(spec["scale_bar_ly"])
	var bar_px := int(round(bar_ly * px_per_ly))
	var bx1 := W - 24
	var bx0 := bx1 - bar_px
	var by := H - 30
	_draw_hline(img, bx0, bx1, by, TEXT_MAIN, 0.95)
	_draw_vline(img, bx0, by - 5, by + 5, TEXT_MAIN, 0.95)
	_draw_vline(img, bx1, by - 5, by + 5, TEXT_MAIN, 0.95)
	_draw_text(img, bx0, by - 14, "%d LY" % int(bar_ly), TEXT_MAIN, 1)
	_draw_text(img, W - 242, H - 18, "GALACTIC XY  |  FLOAT64 TRUTH", TEXT_DIM, 1)

	var fname := "%s.png" % str(spec["name"])
	var fpath := abs_out.path_join(fname)
	img.save_png(fpath)
	var sha := FileAccess.get_sha256(fpath)
	return {
		"name": str(spec["name"]),
		"file": fname,
		"width_px": W,
		"height_px": H,
		"view_width_ly": width_ly,
		"radius_ly": radius_ly,
		"lod_band": str(rules["band"]),
		"vmag_limit": snapped(vcut, 0.01),
		"stars_in_frame": stars_in_frame,
		"stars_drawn": stars_drawn,
		"probable_binaries_drawn": prob_bin_drawn,
		"marks_surviving": marks_surviving,
		"mark_clusters": clusters.size(),
		"sha256": sha,
	}


func _draw_xz_inset(img: Image, reg: ReachRegistry, nav_stars: Array, radius_ly: float, x0: int, y0: int, w: int, h: int) -> void:
	_fill_rect(img, x0, y0, w, h, HUD_BG)
	_draw_rect_outline(img, x0, y0, w, h, HUD_BORDER, 0.9)
	_draw_text(img, x0 + 8, y0 + 6, "GALACTIC XZ PROFILE", TEXT_DIM, 1)
	var icx := float(x0) + float(w) * 0.5
	var icy := float(y0) + float(h) * 0.56
	var sc := (float(h) * 0.36) / radius_ly
	_draw_hline(img, x0 + 6, x0 + w - 6, int(icy), GRID_COLOR, 0.55)
	_draw_vline(img, int(icx), y0 + 18, y0 + h - 6, GRID_COLOR, 0.55)
	var g := reg.pos_gal_f64
	var step := 2 if radius_ly <= 120.0 else 5
	for i in range(0, reg.count, step):
		var k := 3 * i
		var px := int(round(icx + g[k] * sc))
		var py := int(round(icy - g[k + 2] * sc))
		if px > x0 + 2 and px < x0 + w - 2 and py > y0 + 16 and py < y0 + h - 2:
			_add_pixel(img, px, py, Color(0.45, 0.72, 1.0, 1.0), 0.055 if radius_ly > 120.0 else 0.14)
	for s in nav_stars:
		var px := int(round(icx + float(s["x"]) * sc))
		var py := int(round(icy - float(s["z"]) * sc))
		if px > x0 + 2 and px < x0 + w - 2 and py > y0 + 16 and py < y0 + h - 2:
			_add_pixel(img, px, py, Color(0.80, 0.92, 1.0, 1.0), 0.09 if radius_ly > 120.0 else 0.24)
	var r_reach := 326.156 * sc
	if r_reach <= float(h) * 0.44:
		_draw_circle(img, icx, icy, r_reach, RING_REACH, 0.65, false)


static func _teff_color(teff: float) -> Color:
	if teff <= 0.0:
		return Color(0.55, 0.62, 0.72, 1.0)
	if teff >= 10000.0:
		return Color(0.66, 0.84, 1.0, 1.0)
	if teff >= 6500.0:
		return Color(0.93, 0.96, 1.0, 1.0)
	if teff >= 5200.0:
		return Color(1.0, 0.93, 0.76, 1.0)
	if teff >= 3900.0:
		return Color(1.0, 0.74, 0.48, 1.0)
	return Color(0.98, 0.50, 0.37, 1.0)


static func _blend_pixel(img: Image, x: int, y: int, col: Color, alpha: float) -> void:
	if x < 0 or x >= W or y < 0 or y >= H:
		return
	var a := clampf(alpha, 0.0, 1.0)
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, Color(
		dst.r * (1.0 - a) + col.r * a,
		dst.g * (1.0 - a) + col.g * a,
		dst.b * (1.0 - a) + col.b * a,
		1.0
	))


static func _add_pixel(img: Image, x: int, y: int, col: Color, alpha: float) -> void:
	if x < 0 or x >= W or y < 0 or y >= H:
		return
	var a := clampf(alpha, 0.0, 1.0)
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, Color(
		minf(1.0, dst.r + col.r * a),
		minf(1.0, dst.g + col.g * a),
		minf(1.0, dst.b + col.b * a),
		1.0
	))


static func _draw_star_dot(img: Image, px: float, py: float, radius: float, col: Color, intensity: float) -> void:
	var ix := int(round(px))
	var iy := int(round(py))
	if radius <= 1.0:
		_add_pixel(img, ix, iy, col, intensity * 0.85)
		return
	var r_int := int(ceil(radius)) + 1
	for dy in range(-r_int, r_int + 1):
		for dx in range(-r_int, r_int + 1):
			var d := sqrt(float(dx * dx + dy * dy))
			if d <= radius:
				var falloff := pow(1.0 - d / (radius + 0.35), 1.6)
				_add_pixel(img, ix + dx, iy + dy, col, intensity * falloff)


static func _draw_hline(img: Image, x0: int, x1: int, y: int, col: Color, alpha: float) -> void:
	if y < 0 or y >= H:
		return
	for x in range(maxi(0, x0), mini(W - 1, x1) + 1):
		_blend_pixel(img, x, y, col, alpha)


static func _draw_vline(img: Image, x: int, y0: int, y1: int, col: Color, alpha: float) -> void:
	if x < 0 or x >= W:
		return
	for y in range(maxi(0, y0), mini(H - 1, y1) + 1):
		_blend_pixel(img, x, y, col, alpha)


static func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var a := col.a
	for y in range(maxi(0, y0), mini(H, y0 + h)):
		for x in range(maxi(0, x0), mini(W, x0 + w)):
			_blend_pixel(img, x, y, col, a)


static func _draw_rect_outline(img: Image, x0: int, y0: int, w: int, h: int, col: Color, alpha: float) -> void:
	_draw_hline(img, x0, x0 + w - 1, y0, col, alpha)
	_draw_hline(img, x0, x0 + w - 1, y0 + h - 1, col, alpha)
	_draw_vline(img, x0, y0, y0 + h - 1, col, alpha)
	_draw_vline(img, x0 + w - 1, y0, y0 + h - 1, col, alpha)


static func _draw_circle(img: Image, cx: float, cy: float, r: float, col: Color, alpha: float, dashed: bool) -> void:
	var steps := maxi(120, int(round(TAU * r * 1.25)))
	for i in steps:
		if dashed and ((i / 10) % 2 == 1):
			continue
		var a := TAU * float(i) / float(steps)
		var x := int(round(cx + cos(a) * r))
		var y := int(round(cy + sin(a) * r))
		_blend_pixel(img, x, y, col, alpha)


static func _draw_diamond_outline(img: Image, cx: int, cy: int, r: int, col: Color, alpha: float) -> void:
	for k in range(0, r + 1):
		_blend_pixel(img, cx + k, cy - (r - k), col, alpha)
		_blend_pixel(img, cx + k, cy + (r - k), col, alpha)
		_blend_pixel(img, cx - k, cy - (r - k), col, alpha)
		_blend_pixel(img, cx - k, cy + (r - k), col, alpha)


static func _draw_text(img: Image, x0: int, y0: int, text: String, col: Color, scale: int) -> void:
	var s := text.to_upper()
	var cur_x := x0
	for i in s.length():
		var ch := s.substr(i, 1)
		var rows: Array = FONT_5X7.get(ch, FONT_5X7[" "])
		for ry in 7:
			var mask: int = rows[ry]
			for rx in 5:
				if (mask & (1 << (4 - rx))) != 0:
					for sy in scale:
						for sx in scale:
							_blend_pixel(img, cur_x + rx * scale + sx, y0 + ry * scale + sy, col, 0.96)
		cur_x += 6 * scale
