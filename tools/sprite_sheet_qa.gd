extends SceneTree
## Wave 10 Slice 1 (W10-1): Native-Alpha & Grid Registration Sprite-Sheet QA Tool.
##
## Headless Godot QA script (run via $(SCRIPT_GATE)) that inspects RGBA PNGs & sprite sheets:
##   1. Outer margin alpha == 0 (rejects warm/brown halo bleed from captain-anim-v3 class bugs)
##   2. Core silhouette opacity max_alpha == 255 (rejects semi-translucent body wash alpha < 255)
##   3. Sole-anchor / grid-cell registration (192x288 cell foot baseline check at (96, 272))
##
## Default mode verifies:
##   - All 25 real shipped RGBA character PNGs in res://assets/characters/npcs/*.png
##   - Positive control: synthetic clean 2x1 192x288 sprite sheet
##   - Negative controls: brown outer-margin halo, core alpha < 255 translucency, and sole-anchor drift
##
## Custom inspection mode:
##   godot --headless --path . --script tools/sprite_sheet_qa.gd -- --sheet <path> --cols <c> --rows <r>

const NPC_DIR := "res://assets/characters/npcs"
const CELL := Vector2i(192, 288)
const ANCHOR := Vector2i(96, 272)
const MARGIN_PX := 4
const ANCHOR_TOL_PX := 2

var passes := 0
var failures := 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		passes += 1
		print("ok   %s" % label)
	else:
		failures += 1
		printerr("FAIL %s%s" % [label, (": " + detail) if not detail.is_empty() else ""])


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sheet_idx := args.find("--sheet")
	if sheet_idx >= 0 and sheet_idx + 1 < args.size():
		var path := args[sheet_idx + 1]
		var cols := _int_arg(args, "--cols", 1)
		var rows := _int_arg(args, "--rows", 1)
		_run_custom_sheet(path, cols, rows)
	else:
		_run_default_suite()
	print("sprite-sheet-qa: %d passed, %d failures" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _int_arg(args: PackedStringArray, flag: String, fallback: int) -> int:
	var idx := args.find(flag)
	if idx >= 0 and idx + 1 < args.size() and args[idx + 1].is_valid_int():
		return maxi(1, args[idx + 1].to_int())
	return fallback


func _load_rgba_png(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## Core QA inspection for one cell image (expected 192x288 RGBA8, foot anchor (96, 272)).
## Returns a Dictionary: {ok: bool, defects: Array[String], max_alpha: int, margin_max_alpha: int, feet: Vector2i}
func inspect_cell(img: Image, expected_anchor: Vector2i = ANCHOR, margin_px: int = MARGIN_PX) -> Dictionary:
	var defects: Array[String] = []
	var w := img.get_width()
	var h := img.get_height()
	if w < 16 or h < 16:
		return {"ok": false, "defects": ["canvas_too_small"], "max_alpha": 0, "margin_max_alpha": 0, "feet": Vector2i.ZERO}

	var max_alpha := 0
	var margin_max_alpha := 0
	for y in h:
		for x in w:
			var a8 := img.get_pixel(x, y).a8
			if a8 > max_alpha:
				max_alpha = a8
			var on_margin := x < margin_px or y < margin_px or x >= w - margin_px or y >= h - margin_px
			if on_margin and a8 > margin_max_alpha:
				margin_max_alpha = a8

	if margin_max_alpha > 0:
		defects.append("outer_margin_halo(max_a=%d)" % margin_max_alpha)
	if max_alpha < 255:
		defects.append("core_translucent(max_a=%d)" % max_alpha)

	var feet := _find_sole_anchor(img)
	if feet == Vector2i.ZERO:
		defects.append("empty_silhouette")
	elif absi(feet.x - expected_anchor.x) > ANCHOR_TOL_PX or absi(feet.y - expected_anchor.y) > ANCHOR_TOL_PX:
		defects.append("sole_anchor_drift(got=%d,%d want=%d,%d)" % [feet.x, feet.y, expected_anchor.x, expected_anchor.y])

	return {
		"ok": defects.is_empty(),
		"defects": defects,
		"max_alpha": max_alpha,
		"margin_max_alpha": margin_max_alpha,
		"feet": feet,
	}


func inspect_sheet(sheet: Image, cols: int, rows: int) -> Dictionary:
	var all_defects: Array[String] = []
	var w := sheet.get_width()
	var h := sheet.get_height()
	if cols < 1 or rows < 1 or w % cols != 0 or h % rows != 0:
		return {"ok": false, "defects": ["grid_dimensions_not_divisible"]}
	var cw := w / cols
	var ch := h / rows
	var anchor := Vector2i(roundi(cw * 0.5), roundi(ch * (272.0 / 288.0)))
	for r in rows:
		for c in cols:
			var cell := sheet.get_region(Rect2i(c * cw, r * ch, cw, ch))
			var res := inspect_cell(cell, anchor, MARGIN_PX)
			if not bool(res["ok"]):
				for d: String in res["defects"]:
					all_defects.append("cell(%d,%d):%s" % [c, r, d])
	return {"ok": all_defects.is_empty(), "defects": all_defects, "cells": cols * rows}


func _find_sole_anchor(img: Image) -> Vector2i:
	var h := img.get_height()
	var w := img.get_width()
	var y := h - 1
	while y > 0:
		var left := w
		var right := -1
		for x in w:
			if img.get_pixel(x, y).a8 >= 128:
				left = mini(left, x)
				right = maxi(right, x)
		if right >= left:
			for row in range(maxi(0, y - 12), y + 1):
				for x in w:
					if img.get_pixel(x, row).a8 >= 128:
						left = mini(left, x)
						right = maxi(right, x)
			return Vector2i(roundi((left + right) * 0.5), y)
		y -= 1
	return Vector2i.ZERO


func _make_clean_cell(alpha_val: int = 255, anchor_offset: Vector2i = Vector2i.ZERO, add_halo: bool = false) -> Image:
	var img := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var fill := Color8(0x3B, 0x29, 0x59, alpha_val)
	var accent := Color8(0xD9, 0xA3, 0x40, alpha_val)
	var foot_x := ANCHOR.x + anchor_offset.x
	var foot_y := ANCHOR.y + anchor_offset.y
	# Paint a crisp upright figure from crown to planted boots at (foot_x, foot_y)
	for y in range(maxi(12, foot_y - 210), mini(CELL.y - 6, foot_y + 1)):
		var half_w := 22 if y > foot_y - 160 else 14
		for x in range(maxi(12, foot_x - half_w), mini(CELL.x - 12, foot_x + half_w + 1)):
			img.set_pixel(x, y, accent if y < foot_y - 170 else fill)
	if add_halo:
		# Inject captain-anim-v3 class warm brown alpha halo into outer 4px margin
		var halo := Color8(0x8C, 0x5A, 0x34, 28)
		for x in range(10, 40):
			img.set_pixel(x, 1, halo)
			img.set_pixel(x, 2, halo)
	return img


func _run_custom_sheet(path: String, cols: int, rows: int) -> void:
	var sheet := _load_rgba_png(path)
	if sheet == null:
		_check("load custom sheet " + path, false, "file unreadable or not PNG")
		return
	var res := inspect_sheet(sheet, cols, rows)
	_check("custom sheet %s (%dx%d)" % [path, cols, rows], bool(res["ok"]), ", ".join(res["defects"]))


func _run_default_suite() -> void:
	var d := DirAccess.open(NPC_DIR)
	if d == null:
		_check("open " + NPC_DIR, false, "directory missing")
		return
	var pngs: Array[String] = []
	for fn in d.get_files():
		if fn.ends_with(".png"):
			pngs.append(fn)
	pngs.sort()
	_check("shipped assets/characters/npcs/*.png inventory (>= 25 RGBA PNGs)", pngs.size() >= 25, "found %d" % pngs.size())

	var npc_defects: Array[String] = []
	for fn in pngs:
		var path := NPC_DIR.path_join(fn)
		var img := _load_rgba_png(path)
		if img == null:
			npc_defects.append(fn + ":unreadable")
			continue
		if img.get_size() != CELL:
			npc_defects.append("%s:size=%dx%d" % [fn, img.get_width(), img.get_height()])
			continue
		var res := inspect_cell(img, ANCHOR, MARGIN_PX)
		if not bool(res["ok"]):
			npc_defects.append("%s:%s" % [fn, "|".join(res["defects"])])
	_check("all %d real NPC RGBA PNGs pass outer-margin alpha==0, core max_alpha==255, and (96,272) sole anchor" % pngs.size(),
		npc_defects.is_empty(), "; ".join(npc_defects))

	# Positive control: clean 2x1 sprite sheet (384x288)
	var clean_sheet := Image.create_empty(CELL.x * 2, CELL.y, false, Image.FORMAT_RGBA8)
	var c0 := _make_clean_cell(255, Vector2i.ZERO, false)
	var c1 := _make_clean_cell(255, Vector2i.ZERO, false)
	clean_sheet.blit_rect(c0, Rect2i(Vector2i.ZERO, CELL), Vector2i(0, 0))
	clean_sheet.blit_rect(c1, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x, 0))
	var pos_res := inspect_sheet(clean_sheet, 2, 1)
	_check("positive control: clean 2x1 RGBA sprite sheet passes with 0 defects",
		bool(pos_res["ok"]), ", ".join(pos_res["defects"]))

	# Negative control 1: brown outer-margin halo bleed
	var halo_res := inspect_cell(_make_clean_cell(255, Vector2i.ZERO, true))
	var halo_caught := not bool(halo_res["ok"]) and str(halo_res["defects"]).contains("outer_margin_halo")
	_check("negative control 1: brown halo in outer margin is rejected (outer_margin_halo)", halo_caught, str(halo_res["defects"]))

	# Negative control 2: captain-anim-v3 semi-translucency bug (max_alpha < 255)
	var trans_res := inspect_cell(_make_clean_cell(242, Vector2i.ZERO, false))
	var trans_caught := not bool(trans_res["ok"]) and str(trans_res["defects"]).contains("core_translucent")
	_check("negative control 2: semi-translucent silhouette (alpha=242 < 255) is rejected (core_translucent)", trans_caught, str(trans_res["defects"]))

	# Negative control 3: boot/sole-anchor drift off (96, 272)
	var drift_res := inspect_cell(_make_clean_cell(255, Vector2i(18, -20), false))
	var drift_caught := not bool(drift_res["ok"]) and str(drift_res["defects"]).contains("sole_anchor_drift")
	_check("negative control 3: boot sole-anchor drift off (96, 272) is rejected (sole_anchor_drift)", drift_caught, str(drift_res["defects"]))
