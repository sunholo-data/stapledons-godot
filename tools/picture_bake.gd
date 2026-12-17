extends SceneTree
## D-193 (loop-lab §4.1, "Pictures of worlds"): bake a world picture for the terminal. Image I/O is
## Godot's job in this repo; the TUI (sim/tools/loop_play.ail) only prints what this writes.
##
##   godot --headless --path . --script tools/picture_bake.gd -- <dir> [<sha256> ...]
##
## For each <dir>/blobs/<sha256>.png or .jpg (every one lacking a bake when no sha is named; Gemini
## answers world pictures as JPEG) it writes
##   <dir>/baked/<sha256>.cells  tier 2: 12 rows of 24 half-block cells (U+2580, 24-bit colour), the
##                               top pixel as the foreground and the bottom as the background, so a
##                               cell carries two pixels; works in any true-colour terminal (xterm.js,
##                               tmux, iTerm2, Terminal.app)
##   <dir>/baked/<sha256>.six    tier 1: a 192x192 sixel image (the 6x6x6 colour cube, 4x4 Bayer
##                               dither), for terminals with sixel (xterm.js with ttyd's enableSixel;
##                               tmux 3.4+ passes sixel on when the outer terminal has it)
##   <dir>/baked/<sha256>.web.jpg the companion page's picture (D-195, loop-lab §4.3): at most 512
##                               pixels a side, JPEG quality 85, for the phone; the TUI copies it
##                               into the media directory the page fetches from. A picture rendered
##                               from the physics (its index line's source "godot-render": the
##                               rogue hole's True view and its 1024-pixel model) keeps up to 1024
##                               pixels a side at quality 95, so the model's thin ring and arcs
##                               are not smeared into JPEG blocks on a desktop
## Deterministic: the same PNG gives the same bytes (no clock, no random). Prints one line per bake
## and "picture-bake: <n> baked, <m> failed" last.

const CELL_COLS := 24
const CELL_ROWS := 12
const SIXEL_SIZE := 192
const WEB_SIZE := 512
const WEB_QUALITY := 0.85
const RENDERED_WEB_SIZE := 1024
const RENDERED_WEB_QUALITY := 0.95
const SHARED_INDEX := "data/pictures/index.ndjson"
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: picture_bake.gd -- <dir> [<sha256> ...]")
		quit(2)
		return
	var dir: String = args[0]
	var shas: Array = args.slice(1)
	if shas.is_empty():
		for f in DirAccess.get_files_at(dir.path_join("blobs")):
			var baked_dir := dir.path_join("baked")
			if (f.ends_with(".png") or f.ends_with(".jpg")) and not (FileAccess.file_exists(baked_dir.path_join(f.get_basename() + ".cells")) and FileAccess.file_exists(baked_dir.path_join(f.get_basename() + ".web.jpg"))):
				shas.append(f.get_basename())
	DirAccess.make_dir_recursive_absolute(dir.path_join("baked"))
	var rendered := _rendered([SHARED_INDEX, dir.path_join("local.ndjson")])
	var baked := 0
	var failed := 0
	for sha in shas:
		if bake(dir, sha, rendered.has(sha)):
			baked += 1
		else:
			failed += 1
	print("picture-bake: %d baked, %d failed" % [baked, failed])
	quit(0 if failed == 0 else 1)


## The sha256s of the pictures rendered from the physics, from the corpus's index lines.
func _rendered(paths: Array) -> Dictionary:
	var out := {}
	for p in paths:
		if not FileAccess.file_exists(p):
			continue
		for line in FileAccess.get_file_as_string(p).split("\n", false):
			var j = JSON.parse_string(line)
			if j is Dictionary and str(j.get("source", "")) == "godot-render":
				out[str(j.get("sha256", ""))] = true
	return out


func bake(dir: String, sha: String, rendered: bool) -> bool:
	var src := dir.path_join("blobs").path_join(sha + ".png")
	if not FileAccess.file_exists(src):
		src = dir.path_join("blobs").path_join(sha + ".jpg")
	var img := Image.load_from_file(src)
	if img == null or img.is_empty():
		print("  FAILED %s: cannot read" % src)
		return false
	img.convert(Image.FORMAT_RGB8)
	var out := dir.path_join("baked").path_join(sha)
	var cells := img.duplicate() as Image
	cells.resize(CELL_COLS, CELL_ROWS * 2, Image.INTERPOLATE_CUBIC)
	if not write_text(out + ".cells", cells_text(cells)):
		return false
	var six := img.duplicate() as Image
	six.resize(SIXEL_SIZE, SIXEL_SIZE, Image.INTERPOLATE_CUBIC)
	if not write_text(out + ".six", sixel_text(six)):
		return false
	var web := img.duplicate() as Image
	var side: int = max(web.get_width(), web.get_height())
	var web_size := RENDERED_WEB_SIZE if rendered else WEB_SIZE
	if side > web_size:
		web.resize(maxi(1, web.get_width() * web_size / side), maxi(1, web.get_height() * web_size / side), Image.INTERPOLATE_CUBIC)
	if not write_bytes(out + ".web.jpg", web.save_jpg_to_buffer(RENDERED_WEB_QUALITY if rendered else WEB_QUALITY)):
		return false
	print("  baked  %s -> baked/%s.cells, .six, .web.jpg" % [src.get_file(), sha])
	return true


func write_bytes(path: String, data: PackedByteArray) -> bool:
	if data.is_empty():
		print("  FAILED %s: nothing to write" % path)
		return false
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		print("  FAILED %s: cannot write" % path)
		return false
	f.store_buffer(data)
	f.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func write_text(path: String, text: String) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		print("  FAILED %s: cannot write" % path)
		return false
	f.store_string(text)
	f.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func c8(x: float) -> int:
	return clampi(int(round(x * 255.0)), 0, 255)


func cells_text(img: Image) -> String:
	var lines := PackedStringArray()
	for row in CELL_ROWS:
		var s := ""
		for col in CELL_COLS:
			var t := img.get_pixel(col, row * 2)
			var b := img.get_pixel(col, row * 2 + 1)
			s += "\u001b[38;2;%d;%d;%dm\u001b[48;2;%d;%d;%dm▀" % [c8(t.r), c8(t.g), c8(t.b), c8(b.r), c8(b.g), c8(b.b)]
		lines.append(s + "\u001b[0m")
	return "\n".join(lines) + "\n"


## The colour-cube index of a pixel with ordered dither.
func cube(c: Color, x: int, y: int) -> int:
	var d := (float(BAYER[(y % 4) * 4 + (x % 4)]) + 0.5) / 16.0 - 0.5
	var r := clampi(int(round(c.r * 5.0 + d)), 0, 5)
	var g := clampi(int(round(c.g * 5.0 + d)), 0, 5)
	var b := clampi(int(round(c.b * 5.0 + d)), 0, 5)
	return r * 36 + g * 6 + b


func sixel_text(img: Image) -> String:
	var w := img.get_width()
	var h := img.get_height()
	var idx := PackedInt32Array()
	idx.resize(w * h)
	for y in h:
		for x in w:
			idx[y * w + x] = cube(img.get_pixel(x, y), x, y)
	var s := "\u001bP0;1;0q\"1;1;%d;%d" % [w, h]
	for i in 216:
		s += "#%d;2;%d;%d;%d" % [i, (i / 36) * 20, ((i / 6) % 6) * 20, (i % 6) * 20]
	for band in range(0, h, 6):
		var used := {}
		for y in range(band, mini(band + 6, h)):
			for x in w:
				used[idx[y * w + x]] = true
		var keys := used.keys()
		keys.sort()
		var first := true
		for colour in keys:
			if not first:
				s += "$"
			first = false
			s += "#%d" % colour
			var run_ch := ""
			var run_n := 0
			for x in w:
				var bits := 0
				for k in 6:
					var y := band + k
					if y < h and idx[y * w + x] == colour:
						bits |= 1 << k
				var ch := char(63 + bits)
				if ch == run_ch:
					run_n += 1
				else:
					s += rle(run_ch, run_n)
					run_ch = ch
					run_n = 1
			s += rle(run_ch, run_n)
		s += "-"
	return s + "\u001b\\"


func rle(ch: String, n: int) -> String:
	if n <= 0:
		return ""
	if n > 3:
		return "!%d%s" % [n, ch]
	return ch.repeat(n)
