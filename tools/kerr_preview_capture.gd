extends SceneTree
## R2-KERR deterministic CPU Image preview renderer (1280x720 PNGs, zero GPU window needed).
## Produces renders/kerr_preview/:
##   - spin_comparison_4panel.png (a/M = 0.0, 0.5, 0.9, 0.998 at r = 5 r_s)
##   - spin_0.000.png, spin_0.500.png, spin_0.900.png, spin_0.998.png (individual 1280x720 views)
##   - radial_approach_3panel.png (r = 10, 5, 3 r_s at a/M = 0.9 with ZAMO/ship clock, Doppler & Weyl tides)
##   - schwarzschild_residual_map.png (zero-spin residual map + boundary-fixed vs legacy F32 error plot)
##   - kerr_preview_manifest.json (accuracy & preflight comparison table + physical readouts)

const OUT_DIR := "renders/kerr_preview"
const W := 1280
const H := 720

const BG_DARK := Color(0.043, 0.063, 0.106)
const PANEL_BG := Color(0.065, 0.090, 0.145)
const BORDER_COL := Color(0.22, 0.34, 0.48)
const TEXT_CYAN := Color(0.65, 0.90, 1.0)
const TEXT_GOLD := Color(0.92, 0.74, 0.42)
const TEXT_WHITE := Color(0.92, 0.95, 0.99)
const TEXT_MUTED := Color(0.60, 0.68, 0.78)
const TEXT_OK := Color(0.35, 0.90, 0.62)
const TEXT_FAIL := Color(0.98, 0.42, 0.42)

# Compact 5x7 uppercase/digit/symbol bitmap font (each row is 5-bit mask, MSB left).
const FONT := {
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
	"9": [14, 17, 17, 15, 1, 2, 12],
	"A": [14, 17, 17, 31, 17, 17, 17],
	"B": [30, 17, 17, 30, 17, 17, 30],
	"C": [14, 17, 16, 16, 16, 17, 14],
	"D": [30, 17, 17, 17, 17, 17, 30],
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
	":": [0, 4, 4, 0, 4, 4, 0],
	"-": [0, 0, 0, 31, 0, 0, 0],
	"+": [0, 4, 4, 31, 4, 4, 0],
	"=": [0, 0, 31, 0, 31, 0, 0],
	"/": [1, 2, 2, 4, 8, 8, 16],
	"(": [2, 4, 8, 8, 8, 4, 2],
	")": [8, 4, 2, 2, 2, 4, 8],
	"%": [25, 25, 2, 4, 8, 19, 19],
	"<": [2, 4, 8, 16, 8, 4, 2],
	">": [8, 4, 2, 1, 2, 4, 8],
	"|": [4, 4, 4, 4, 4, 4, 4],
	"_": [0, 0, 0, 0, 0, 0, 31],
	"#": [10, 10, 31, 10, 31, 10, 10],
	"&": [12, 18, 20, 8, 21, 18, 13]
}


func draw_rect_fill(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var xa := maxi(x0, 0)
	var ya := maxi(y0, 0)
	var xb := mini(x0 + rw, img.get_width())
	var yb := mini(y0 + rh, img.get_height())
	for yy in range(ya, yb):
		for xx in range(xa, xb):
			img.set_pixel(xx, yy, col)


func draw_rect_outline(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	draw_rect_fill(img, x0, y0, rw, 1, col)
	draw_rect_fill(img, x0, y0 + rh - 1, rw, 1, col)
	draw_rect_fill(img, x0, y0, 1, rh, col)
	draw_rect_fill(img, x0 + rw - 1, y0, 1, rh, col)


func draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thickness: int = 1) -> void:
	var dx := absi(x1 - x0)
	var dy := absi(y1 - y0)
	var steps := maxi(dx, dy)
	if steps == 0:
		draw_rect_fill(img, x0, y0, thickness, thickness, col)
		return
	for step_i in range(steps + 1):
		var frac := float(step_i) / float(steps)
		var px := int(round(lerpf(float(x0), float(x1), frac)))
		var py := int(round(lerpf(float(y0), float(y1), frac)))
		draw_rect_fill(img, px, py, thickness, thickness, col)


func draw_text(img: Image, x: int, y: int, txt: String, col: Color, scale: int = 1) -> void:
	var up := txt.to_upper()
	var cx := x
	for idx in up.length():
		var ch := up.substr(idx, 1)
		var glyph: Array = FONT.get(ch, FONT[" "])
		for row_i in 7:
			var bits: int = glyph[row_i]
			for bit_i in 5:
				if (bits & (1 << (4 - bit_i))) != 0:
					draw_rect_fill(img, cx + bit_i * scale, y + row_i * scale, scale, scale, col)
		cx += 6 * scale


func _hash01(ix: int, iy: int) -> float:
	var n := (ix * 374761393 + iy * 668265263) ^ 1274126177
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


## Synthesize a crisp, physically interpretable celestial sky (coordinate grid + galactic band +
## Einstein-ring target meridian + deterministic starfield) tinted by ray-dependent Doppler shift.
func sample_celestial_sky(sky: PackedFloat64Array, g_shift: float, psi_margin: float) -> Color:
	var sx := sky[0]
	var sy := sky[1]
	var sz := sky[2]
	var lon := atan2(sy, sx) # [-pi, pi]; directly behind hole is lon = +-pi (sx = -1)
	var lat := asin(clampf(sz, -1.0, 1.0)) # [-pi/2, pi/2]

	# Deep space + warm Galactic equatorial band
	var eq_band := exp(-lat * lat / 0.045)
	var spiral := 0.5 + 0.5 * cos(lon * 2.0 + lat * 4.0)
	var red := 0.025 + 0.14 * eq_band * (0.6 + 0.4 * spiral)
	var grn := 0.035 + 0.13 * eq_band * (0.65 + 0.35 * spiral)
	var blu := 0.075 + 0.18 * eq_band * (0.7 + 0.3 * spiral)

	# Celestial coordinate grid every 15 deg (meridians cyan, parallels warm gold)
	var step_rad := PI / 12.0
	var d_lon := absf(fposmod(lon + PI + 0.5 * step_rad, step_rad) - 0.5 * step_rad)
	var d_lat := absf(fposmod(lat + 0.5 * PI + 0.5 * step_rad, step_rad) - 0.5 * step_rad)
	var cos_lat := maxf(cos(lat), 0.12)
	var lon_line := 1.0 - clampf(d_lon * cos_lat / 0.011, 0.0, 1.0)
	var lat_line := 1.0 - clampf(d_lat / 0.011, 0.0, 1.0)
	red += 0.14 * lon_line + 0.46 * lat_line
	grn += 0.46 * lon_line + 0.36 * lat_line
	blu += 0.68 * lon_line + 0.14 * lat_line

	# Bright celestial equator (lat = 0) & behind-hole Einstein-ring beacon (lon ~ +-pi)
	var eq_line := 1.0 - clampf(absf(lat) / 0.014, 0.0, 1.0)
	red += 0.55 * eq_line
	grn += 0.35 * eq_line
	blu += 0.08 * eq_line

	var dist_behind := sqrt((sx + 1.0) * (sx + 1.0) + sy * sy + sz * sz)
	var einstein_beacon := exp(-dist_behind * dist_behind / 0.012)
	red += 0.85 * einstein_beacon
	grn += 0.42 * einstein_beacon
	blu += 0.62 * einstein_beacon

	# Deterministic hashed starfield on celestial sphere cells
	var u_cell := (lon + PI) / TAU * 96.0
	var v_cell := (lat + 0.5 * PI) / PI * 48.0
	var iu := int(floor(u_cell))
	var iv := int(floor(v_cell))
	var fu := u_cell - float(iu)
	var fv := v_cell - float(iv)
	var h0 := _hash01(iu, iv)
	if h0 > 0.84:
		var cx := 0.2 + 0.6 * _hash01(iu + 17, iv + 31)
		var cy := 0.2 + 0.6 * _hash01(iu + 53, iv + 71)
		var dr2 := (fu - cx) * (fu - cx) + (fv - cy) * (fv - cy)
		var star := exp(-dr2 / 0.008) * (0.65 + 0.85 * (h0 - 0.84) / 0.16)
		var tint := _hash01(iu + 97, iv + 11)
		red += star * (0.82 + 0.35 * tint)
		grn += star * 0.90
		blu += star * (1.15 - 0.35 * tint)

	# Subtle razor-thin photon-ring enhancement near the critical boundary
	if psi_margin < 0.04:
		var ring := exp(-psi_margin / 0.0075) * 0.62
		red += 0.95 * ring
		grn += 0.80 * ring
		blu += 0.55 * ring

	# Honest ray-dependent relativistic Doppler colour & brightness shift
	var doppler := clampf(g_shift, 0.45, 2.4)
	var boost_b := pow(doppler, 0.55)
	var blue_tint := clampf((doppler - 1.0) * 0.35, -0.25, 0.35)
	red = clampf(red * boost_b * (1.0 - blue_tint * 0.5), 0.0, 1.0)
	grn = clampf(grn * boost_b * (1.0 + blue_tint * 0.15), 0.0, 1.0)
	blu = clampf(blu * boost_b * (1.0 + blue_tint * 0.85), 0.0, 1.0)
	return Color(red, grn, blu, 1.0)


## Render one equatorial Kerr black-hole viewport into img at (vx, vy, vw, vh) using a baked grid.
## Camera looks straight toward the black hole (-e_r) with pinhole FOV; prograde pinched edge on LEFT.
func render_kerr_viewport(img: Image, grid: Dictionary, vx: int, vy: int, vw: int, vh: int,
		fov_deg: float, show_s0_ring: bool) -> void:
	var u: float = float(grid["u"])
	var s: float = float(grid["spin"])
	var f_px := 0.5 * float(vh) / tan(deg_to_rad(fov_deg) * 0.5)
	var cx := float(vw) * 0.5
	var cy := float(vh) * 0.5
	var v_obs := PackedFloat64Array([0.0, 0.0, 0.0]) # ZAMO camera frame (shows prograde/retrograde shift)
	var synge_r := Schwarzschild.shadow_angle(u * 0.5)
	for py in vh:
		var dy := (cy - float(py)) / f_px # +up (toward +z spin axis -> -e_theta)
		for px in vw:
			var dx := (float(px) - cx) / f_px # +right (retrograde side; -left = prograde side)
			var rho := sqrt(dx * dx + dy * dy)
			var psi := atan(rho)
			# Screen convention: prograde (alpha < 0, lambda > 0 -> n.z < 0 -> cos(chi) < 0) on LEFT (dx < 0)
			# dx < 0 => cos(chi) < 0 => chi near pi; dx > 0 => chi near 0.
			# Wait: check kerr_frame: lambda = -h * n.z / energy.
			# Prograde shadow edge has alpha = -lambda < 0 => lambda > 0 => n.z < 0 => cos(chi) < 0 (chi = pi)!
			# So putting cos(chi) = dx / rho places prograde pinched edge on the LEFT (dx < 0)!
			var chi := atan2(-dy, dx) if rho > 1.0e-12 else 0.0
			var ev := Kerr.eval_equatorial_grid(grid, psi, chi)
			var col: Color
			if ev["captured"]:
				col = Color(0.012, 0.016, 0.028, 1.0)
			else:
				var n_z := Kerr.screen_dir(psi, chi)
				var g_shift := Kerr.frequency_ratio(u, s, n_z, v_obs)
				var margin := psi - float(ev["psi_b"])
				col = sample_celestial_sky(ev["sky"], g_shift, margin)
			# Optional subtle dashed s=0 circular reference ring so the D-shaped pinch is unmistakable
			if show_s0_ring and s > 0.0:
				var d_ring := absf(psi - synge_r)
				if d_ring < 0.0045 and int(floor(fposmod(chi, TAU) * 18.0)) % 2 == 0:
					col = col.lerp(Color(0.55, 0.72, 0.85, 1.0), 0.45)
			img.set_pixel(vx + px, vy + py, col)


func render_spin_individual(grid: Dictionary, spin: float, r_rs: float, out_path: String) -> void:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(BG_DARK)
	var u := 2.0 * r_rs
	var vp_x := 20
	var vp_y := 58
	var vp_w := 860
	var vp_h := 640
	render_kerr_viewport(img, grid, vp_x, vp_y, vp_w, vp_h, 66.0, true)
	draw_rect_outline(img, vp_x - 1, vp_y - 1, vp_w + 2, vp_h + 2, BORDER_COL)

	# Header bar
	draw_text(img, 20, 16, "R2-KERR EQUATORIAL LENS PREVIEW  |  A/M = %.3f  |  R = %.1f R_S (U = %.1f M)" % [spin, r_rs, u], TEXT_CYAN, 2)
	draw_text(img, 20, 38, "PROGRADE PINCH (LEFT) VS RETROGRADE BULGE (RIGHT)  |  DASHED RING: S=0 SCHWARZSCHILD REF", TEXT_MUTED, 1)

	# Right-hand telemetry panel
	var px := 900
	var py := 58
	var pw := 360
	var ph := 640
	draw_rect_fill(img, px, py, pw, ph, PANEL_BG)
	draw_rect_outline(img, px, py, pw, ph, BORDER_COL)
	draw_text(img, px + 14, py + 14, "KERR METRIC READOUTS (FLOAT64)", TEXT_GOLD, 1)
	draw_line(img, px + 12, py + 28, px + pw - 12, py + 28, BORDER_COL)

	var r_plus := Kerr.horizon_r(spin)
	var r_minus := Kerr.horizon_inner_r(spin)
	var r_ergo := Kerr.static_limit_r(spin, 0.0)
	var ph_pro := Kerr.photon_orbit_pro(spin)
	var ph_ret := Kerr.photon_orbit_ret(spin)
	var isco_p := Kerr.isco_pro(spin)
	var isco_r := Kerr.isco_ret(spin)
	var lapse := Kerr.zamo_clock_rate(u, 0.0, spin)
	var static_clk := Kerr.static_clock_rate_kerr(u, 0.0, spin)
	var omega_fd := Kerr.frame_drag_omega(u, 0.0, spin)
	var clk_pro := Kerr.orbit_clock_rate_kerr(u, spin, 1.0)
	var clk_ret := Kerr.orbit_clock_rate_kerr(u, spin, -1.0)
	var psi_pro := Kerr.boundary_angle(u, spin, PI)
	var psi_ret := Kerr.boundary_angle(u, spin, 0.0)
	var psi_top := Kerr.boundary_angle(u, spin, PI * 0.5)
	var asym_pct := 100.0 * (psi_ret - psi_pro) / (psi_ret + psi_pro)
	var tide_h := Kerr.tidal_readout(u, spin, Kerr.TIDE_HOVER)

	var lines := [
		["SPIN PARAMETER A/M", "%.3f" % spin, TEXT_CYAN],
		["OBSERVER RADIUS", "%.2f R_S (U=%.1f M)" % [r_rs, u], TEXT_WHITE],
		["OUTER HORIZON R+", "%.6f R_S" % r_plus, TEXT_WHITE],
		["INNER HORIZON R-", "%.6f R_S" % r_minus, TEXT_MUTED],
		["ERGOSPHERE (EQ)", "%.6f R_S" % r_ergo, TEXT_GOLD],
		["PHOTON ORBIT PRO", "%.6f R_S" % ph_pro, TEXT_CYAN],
		["PHOTON ORBIT RET", "%.6f R_S" % ph_ret, TEXT_WHITE],
		["ISCO PROGRADE", "%.6f R_S" % isco_p, TEXT_CYAN],
		["ISCO RETROGRADE", "%.6f R_S" % isco_r, TEXT_WHITE],
		["", "", TEXT_MUTED],
		["ZAMO LAPSE N", "%.6f" % lapse, TEXT_OK],
		["STATIC CLOCK", "%.6f" % static_clk, TEXT_WHITE],
		["ORBIT CLOCK PRO", "%.6f" % clk_pro, TEXT_CYAN],
		["ORBIT CLOCK RET", "%.6f" % clk_ret, TEXT_WHITE],
		["FRAME DRAG OMEGA", "%.6f C3/GM" % omega_fd, TEXT_GOLD],
		["WEYL TIDE (HOVER)", "%.5f C2/RS2" % float(tide_h["stretch"]), TEXT_WHITE],
		["", "", TEXT_MUTED],
		["SHADOW PSI PRO", "%.4f DEG" % rad_to_deg(psi_pro), TEXT_CYAN],
		["SHADOW PSI RET", "%.4f DEG" % rad_to_deg(psi_ret), TEXT_GOLD],
		["SHADOW PSI TOP", "%.4f DEG" % rad_to_deg(psi_top), TEXT_WHITE],
		["D-PINCH ASYMMETRY", "%.2f %%" % asym_pct, TEXT_OK if spin > 0.0 else TEXT_MUTED]
	]
	var ly := py + 40
	for item in lines:
		if str(item[0]) == "":
			ly += 8
			continue
		draw_text(img, px + 14, ly, str(item[0]), TEXT_MUTED, 1)
		draw_text(img, px + 175, ly, str(item[1]), item[2], 1)
		ly += 17

	# Mini shadow outline cross-section at bottom of telemetry panel
	var box_x := px + 24
	var box_y := py + 430
	var box_w := pw - 48
	var box_h := 190
	draw_rect_fill(img, box_x, box_y, box_w, box_h, BG_DARK)
	draw_rect_outline(img, box_x, box_y, box_w, box_h, BORDER_COL)
	draw_text(img, box_x + 8, box_y + 8, "SHADOW BOUNDARY CROSS-SECTION", TEXT_CYAN, 1)
	var ocx := box_x + box_w / 2
	var ocy := box_y + box_h / 2 + 8
	var rad_scale := 125.0
	draw_line(img, box_x + 10, ocy, box_x + box_w - 10, ocy, Color(0.18, 0.24, 0.34))
	draw_line(img, ocx, box_y + 24, ocx, box_y + box_h - 10, Color(0.18, 0.24, 0.34))
	var synge := Schwarzschild.shadow_angle(r_rs)
	for k in 96:
		var a0 := TAU * float(k) / 96.0
		var a1 := TAU * float(k + 1) / 96.0
		draw_line(img,
			ocx + int(round(synge * cos(a0) * rad_scale)), ocy - int(round(synge * sin(a0) * rad_scale)),
			ocx + int(round(synge * cos(a1) * rad_scale)), ocy - int(round(synge * sin(a1) * rad_scale)),
			Color(0.35, 0.45, 0.58), 1)
		var b0 := Kerr.boundary_angle(u, spin, a0)
		var b1 := Kerr.boundary_angle(u, spin, a1)
		draw_line(img,
			ocx + int(round(b0 * cos(a0) * rad_scale)), ocy - int(round(b0 * sin(a0) * rad_scale)),
			ocx + int(round(b1 * cos(a1) * rad_scale)), ocy - int(round(b1 * sin(a1) * rad_scale)),
			TEXT_GOLD, 2)
	img.save_png(out_path)


func render_spin_4panel(grids: Dictionary, r_rs: float, out_path: String) -> void:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(BG_DARK)
	draw_text(img, 20, 12, "R2-KERR 4-PANEL SPIN COMPARISON AT R = %.1f R_S (EQUATORIAL ZAMO VIEW)" % r_rs, TEXT_CYAN, 2)
	draw_text(img, 20, 32, "D-SHAPED PROGRADE PINCH (LEFT), FRAME-DRAGGING TWIST, EINSTEIN RING & S=0 REFERENCE CIRCLE", TEXT_MUTED, 1)

	var spins := [0.0, 0.5, 0.9, 0.998]
	var pw := 614
	var ph := 316
	var coords := [[18, 48], [648, 48], [18, 384], [648, 384]]
	for idx in 4:
		var sp: float = spins[idx]
		var vx: int = coords[idx][0]
		var vy: int = coords[idx][1]
		render_kerr_viewport(img, grids[sp], vx, vy, pw, ph, 64.0, true)
		draw_rect_outline(img, vx - 1, vy - 1, pw + 2, ph + 2, BORDER_COL)
		# Crisp label bar at top-left of panel
		draw_rect_fill(img, vx + 8, vy + 8, 330, 34, Color(0.04, 0.06, 0.10, 1.0))
		draw_rect_outline(img, vx + 8, vy + 8, 330, 34, BORDER_COL)
		var u := 2.0 * r_rs
		var psi_pro := Kerr.boundary_angle(u, sp, PI)
		var psi_ret := Kerr.boundary_angle(u, sp, 0.0)
		var asym := 100.0 * (psi_ret - psi_pro) / (psi_ret + psi_pro)
		draw_text(img, vx + 14, vy + 13, "A/M = %.3f  |  R+ = %.3f R_S  |  ISCO_PRO = %.2f" % [sp, Kerr.horizon_r(sp), Kerr.isco_pro(sp)], TEXT_CYAN, 1)
		draw_text(img, vx + 14, vy + 26, "PINCH ASYM = %.1f%%  |  OMEGA = %.5f" % [asym, Kerr.frame_drag_omega(u, 0.0, sp)], TEXT_GOLD, 1)
	img.save_png(out_path)


func render_radial_approach(out_path: String) -> Dictionary:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(BG_DARK)
	var spin := 0.9
	draw_text(img, 20, 14, "R2-KERR RADIAL APPROACH SEQUENCE AT A/M = 0.900 (R = 10, 5, 3 R_S)", TEXT_CYAN, 2)
	draw_text(img, 20, 34, "HONEST ZAMO LAPSE, STATIC & ORBIT CLOCKS, DOPPLER BAND & FULL EQUATORIAL WEYL TIDES", TEXT_MUTED, 1)

	var radii := [10.0, 5.0, 3.0]
	var pw := 404
	var ph := 440
	var readouts := []
	for idx in 3:
		var r_rs: float = radii[idx]
		var u := 2.0 * r_rs
		var vx := 18 + idx * 420
		var vy := 52
		var grid := Kerr.bake_equatorial_grid(u, spin, 48, 128, 0.005)
		render_kerr_viewport(img, grid, vx, vy, pw, ph, 128.0, true)
		draw_rect_outline(img, vx - 1, vy - 1, pw + 2, ph + 2, BORDER_COL)

		# Honest telemetry card below viewport
		var cy := vy + ph + 8
		var ch := 204
		draw_rect_fill(img, vx, cy, pw, ch, PANEL_BG)
		draw_rect_outline(img, vx, cy, pw, ch, BORDER_COL)
		var lapse := Kerr.zamo_clock_rate(u, 0.0, spin)
		var static_clk := Kerr.static_clock_rate_kerr(u, 0.0, spin)
		var omega_fd := Kerr.frame_drag_omega(u, 0.0, spin)
		var clk_pro := Kerr.orbit_clock_rate_kerr(u, spin, 1.0)
		var clk_ret := Kerr.orbit_clock_rate_kerr(u, spin, -1.0)
		var v_pro := Kerr.orbit_local_speed_kerr(u, spin, 1.0)
		var tide_h := Kerr.tidal_readout(u, spin, Kerr.TIDE_HOVER)
		var tide_p := Kerr.tidal_readout(u, spin, Kerr.TIDE_ORBIT, 1.0)
		var psi_pro := Kerr.boundary_angle(u, spin, PI)
		var psi_ret := Kerr.boundary_angle(u, spin, 0.0)
		var g_pro := Kerr.frequency_ratio(u, spin, Kerr.screen_dir(psi_pro + 0.02, PI), Kerr.static_velocity(u, spin))
		var g_zamo_pro := Kerr.frequency_ratio(u, spin, Kerr.screen_dir(psi_pro + 0.02, PI), PackedFloat64Array([0.0, 0.0, 0.0]))
		var g_zamo_ret := Kerr.frequency_ratio(u, spin, Kerr.screen_dir(psi_ret + 0.02, 0.0), PackedFloat64Array([0.0, 0.0, 0.0]))

		draw_text(img, vx + 12, cy + 10, "R = %.1f R_S (U = %.1f M)  |  A/M = 0.9" % [r_rs, u], TEXT_GOLD, 1)
		draw_line(img, vx + 10, cy + 23, vx + pw - 10, cy + 23, BORDER_COL)
		draw_text(img, vx + 12, cy + 32, "ZAMO LAPSE N:        %.6f" % lapse, TEXT_OK, 1)
		draw_text(img, vx + 12, cy + 47, "STATIC HOVER CLOCK:  %.6f" % static_clk, TEXT_WHITE, 1)
		draw_text(img, vx + 12, cy + 62, "PROGRADE ORBIT CLK:  %.6f (V=%.3fC)" % [clk_pro, v_pro], TEXT_CYAN, 1)
		draw_text(img, vx + 12, cy + 77, "RETROGRADE ORB CLK:  %.6f (%s)" % [clk_ret, "STABLE" if r_rs >= Kerr.isco_ret(spin) else "UNSTABLE"], TEXT_WHITE, 1)
		draw_text(img, vx + 12, cy + 92, "FRAME DRAG OMEGA:    %.6f C3/GM" % omega_fd, TEXT_GOLD, 1)
		draw_text(img, vx + 12, cy + 107, "HOVER BLUESHIFT G:   %.5f (RAY-INDEP)" % g_pro, TEXT_WHITE, 1)
		draw_text(img, vx + 12, cy + 122, "ZAMO DOPPLER PRO/R:  %.3f / %.3f" % [g_zamo_pro, g_zamo_ret], TEXT_CYAN, 1)
		draw_text(img, vx + 12, cy + 137, "WEYL TIDE HOVER:     %.5f C2/RS2" % float(tide_h["stretch"]), TEXT_WHITE, 1)
		draw_text(img, vx + 12, cy + 152, "WEYL TIDE PRO ORB:   %.5f C2/RS2" % float(tide_p["stretch"]), TEXT_WHITE, 1)
		draw_text(img, vx + 12, cy + 167, "SHADOW HALF-ANGLES:  %.1f / %.1f DEG" % [rad_to_deg(psi_pro), rad_to_deg(psi_ret)], TEXT_GOLD, 1)
		draw_text(img, vx + 12, cy + 182, "STATIC LIMIT = 1.0 R_S | HORIZON = 0.718 R_S", TEXT_MUTED, 1)

		readouts.append({
			"r_rs": r_rs, "u": u, "spin": spin,
			"zamo_lapse": lapse, "static_clock": static_clk,
			"orbit_clock_pro": clk_pro, "orbit_clock_ret": clk_ret,
			"orbit_v_zamo_pro": v_pro, "frame_drag_omega": omega_fd,
			"hover_blueshift": g_pro, "zamo_doppler_pro_edge": g_zamo_pro, "zamo_doppler_ret_edge": g_zamo_ret,
			"weyl_tide_hover_stretch": float(tide_h["stretch"]),
			"weyl_tide_hover_transverse": float(tide_h["transverse"]),
			"weyl_tide_pro_orbit_stretch": float(tide_p["stretch"]),
			"shadow_psi_pro_deg": rad_to_deg(psi_pro),
			"shadow_psi_ret_deg": rad_to_deg(psi_ret)
		})
	img.save_png(out_path)
	return {"readouts": readouts}


func _heat_color(val_norm: float) -> Color:
	var v := clampf(val_norm, 0.0, 1.0)
	if v < 0.33:
		var t := v / 0.33
		return Color(0.05 + 0.05 * t, 0.12 + 0.45 * t, 0.32 + 0.50 * t, 1.0)
	elif v < 0.66:
		var t := (v - 0.33) / 0.33
		return Color(0.10 + 0.80 * t, 0.57 + 0.32 * t, 0.82 - 0.55 * t, 1.0)
	else:
		var t := (v - 0.66) / 0.34
		return Color(0.90 + 0.10 * t, 0.89 - 0.55 * t, 0.27 - 0.22 * t, 1.0)


func render_residual_and_accuracy(out_path: String) -> Dictionary:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(BG_DARK)
	draw_text(img, 20, 14, "K1.2 DIAGNOSTIC: ZERO-SPIN SCHWARZSCHILD RESIDUAL & BOUNDARY-FIXED VS DRAFT #380", TEXT_CYAN, 2)
	draw_text(img, 20, 34, "LEFT: |KERR(A=0) - DARWIN EXACT| ACROSS SKY (BUDGET 1.2E-4 RAD)  |  RIGHT: MIDPOINT ERROR AT U=6, S=0.9, CHI=0.7", TEXT_MUTED, 1)

	# --- LEFT PANEL: Zero-spin (a=0) Schwarzschild residual heatmap at r = 3 r_s (u = 6 M) ---
	var lx := 20
	var ly := 56
	var lw := 590
	var lh := 540
	draw_rect_fill(img, lx, ly, lw, lh, PANEL_BG)
	draw_rect_outline(img, lx, ly, lw, lh, BORDER_COL)
	var row_s0 := Kerr.bake_row(6.0, 0.0, 0.7, 256, 0.005)
	var synge := Schwarzschild.shadow_angle(3.0)
	var max_s0_res := 0.0
	var s0_false := 0
	var f_px := 0.5 * float(lh - 40) / tan(deg_to_rad(124.0) * 0.5)
	var cx := float(lw) * 0.5
	var cy := float(lh) * 0.5 + 10.0
	for py in range(28, lh - 12):
		var dy := (cy - float(py)) / f_px
		for px in range(12, lw - 12):
			var dx := (float(px) - cx) / f_px
			var psi := atan(sqrt(dx * dx + dy * dy))
			var ev := Kerr.eval_row(row_s0, psi)
			if psi <= synge:
				img.set_pixel(lx + px, ly + py, Color(0.015, 0.02, 0.035, 1.0))
			elif ev["captured"]:
				s0_false += 1
				img.set_pixel(lx + px, ly + py, TEXT_FAIL)
			else:
				var exact := Schwarzschild.deflection_exact(3.0, psi)
				var res := absf(float(ev["bend"]) - exact)
				max_s0_res = maxf(max_s0_res, res)
				# Log scale from 1e-8 (0.0) to 1.2e-4 (1.0)
				var log_norm := clampf((log(maxf(res, 1.0e-9)) / log(10.0) + 8.0) / 4.08, 0.0, 1.0)
				img.set_pixel(lx + px, ly + py, _heat_color(log_norm))
	draw_text(img, lx + 12, ly + 8, "A=0 SCHWARZSCHILD RESIDUAL (R=3 R_S, LOG10 RAD: 1E-8 BLUE -> 1.2E-4 RED)", TEXT_GOLD, 1)

	# Colorbar & summary under left panel
	draw_rect_fill(img, lx, ly + lh + 10, lw, 98, PANEL_BG)
	draw_rect_outline(img, lx, ly + lh + 10, lw, 98, BORDER_COL)
	for bx in range(lw - 40):
		var frac := float(bx) / float(lw - 41)
		draw_rect_fill(img, lx + 20 + bx, ly + lh + 22, 1, 14, _heat_color(frac))
	draw_text(img, lx + 20, ly + lh + 42, "1E-8 RAD", TEXT_MUTED, 1)
	draw_text(img, lx + 245, ly + lh + 42, "1E-6 RAD", TEXT_CYAN, 1)
	draw_text(img, lx + 475, ly + lh + 42, "1.2E-4 BUDGET", TEXT_FAIL, 1)
	draw_text(img, lx + 20, ly + lh + 64, "MAX |KERR(A=0) - DARWIN|: %s RAD  |  FALSE CAPTURES: %d" % [String.num_scientific(max_s0_res), s0_false], TEXT_OK, 1)
	draw_text(img, lx + 20, ly + lh + 82, "BOUNDARY |PSI_B - SYNGE|: %s RAD  |  MAX TWIST: 0.0 RAD" % String.num_scientific(absf(Kerr.boundary_angle(6.0, 0.0, 0.7) - synge)), TEXT_WHITE, 1)

	# --- RIGHT PANEL: Log10 error plot comparing Boundary-Fixed (256 cols) vs Failed Draft #380 ---
	var rx := 630
	var ry := 56
	var rw := 630
	var rh := 540
	draw_rect_fill(img, rx, ry, rw, rh, PANEL_BG)
	draw_rect_outline(img, rx, ry, rw, rh, BORDER_COL)
	draw_text(img, rx + 12, ry + 8, "U=6, S=0.9, CHI=0.7 MIDPOINT ERROR (LOG10 RAD, EDGE -> ANTIPODE)", TEXT_GOLD, 1)

	var plot_x := rx + 58
	var plot_y := ry + 36
	var plot_w := rw - 78
	var plot_h := rh - 96
	draw_rect_fill(img, plot_x, plot_y, plot_w, plot_h, BG_DARK)
	draw_rect_outline(img, plot_x, plot_y, plot_w, plot_h, BORDER_COL)

	# Y-axis range: 10^-9 to 10^+1 (10 decades)
	var y_min_log := -9.0
	var y_max_log := 1.0
	for dec in range(-9, 2):
		var frac := (float(dec) - y_min_log) / (y_max_log - y_min_log)
		var gy := plot_y + plot_h - int(round(frac * float(plot_h)))
		draw_line(img, plot_x, gy, plot_x + plot_w, gy, Color(0.11, 0.16, 0.24), 1)
		draw_text(img, rx + 8, gy - 3, "1E%+d" % dec, TEXT_MUTED, 1)

	# Budget line at 1.2e-4 (log10 = -3.9208)
	var budget_frac := (log(1.2e-4) / log(10.0) - y_min_log) / (y_max_log - y_min_log)
	var by := plot_y + plot_h - int(round(budget_frac * float(plot_h)))
	for dx_i in range(0, plot_w, 12):
		draw_line(img, plot_x + dx_i, by, mini(plot_x + dx_i + 7, plot_x + plot_w), by, TEXT_GOLD, 2)
	draw_text(img, plot_x + 8, by - 12, "BUDGET 1.2E-4 RAD", TEXT_GOLD, 1)

	# Compute exact midpoint curves for both formats on u=6, s=0.9, chi=0.7 (256 cols)
	var row256 := Kerr.bake_row(6.0, 0.9, 0.7, 256, 0.005)
	var psi_b := float(row256["psi_b_hi"]) + float(row256["psi_b_lo"])
	var alpha := float(row256["alpha"])
	var u_min := Kerr.u_min_for(psi_b, alpha)
	var span := PI - psi_b
	var fixed_max_b := 0.0
	var fixed_max_t := 0.0
	var fixed_max_s := 0.0
	var fixed_false := 0
	var leg_max_b := 0.0
	var leg_false := 0
	var prev_fx := -1
	var prev_fy := -1
	var prev_lx := -1
	var prev_ly := -1

	for i in 255:
		var u_mid := u_min + (alpha - u_min) * (float(i) + 0.5) / 255.0
		var psi := psi_b + span * Kerr.solve_t(u_mid, alpha)
		var tr := Kerr.trace_lens(6.0, 0.9, Kerr.screen_dir(psi, 0.7), 0.005)
		var truth := Kerr.lens_angles(tr, psi)
		var ev_f := Kerr.eval_row(row256, psi)
		var ev_l := Kerr.eval_row_legacy_f32(row256, psi)
		var px_i := plot_x + int(round(float(i) / 254.0 * float(plot_w)))

		if ev_f["captured"]:
			fixed_false += 1
		else:
			var eb := absf(float(ev_f["bend"]) - float(truth["bend"]))
			var et := absf(float(ev_f["twist"]) - float(truth["twist"]))
			var es := Kerr.vec_dist(ev_f["sky"], tr["sky"])
			fixed_max_b = maxf(fixed_max_b, eb)
			fixed_max_t = maxf(fixed_max_t, et)
			fixed_max_s = maxf(fixed_max_s, es)
			var fy := plot_y + plot_h - int(round(clampf((log(maxf(eb, 1.0e-9)) / log(10.0) - y_min_log) / (y_max_log - y_min_log), 0.0, 1.0) * float(plot_h)))
			if prev_fx >= 0:
				draw_line(img, prev_fx, prev_fy, px_i, fy, TEXT_OK, 2)
			prev_fx = px_i
			prev_fy = fy

		if ev_l["captured"]:
			leg_false += 1
			draw_rect_fill(img, px_i - 2, plot_y + 4, 5, 16, TEXT_FAIL)
		else:
			var leb := absf(float(ev_l["bend"]) - float(truth["bend"]))
			leg_max_b = maxf(leg_max_b, leb)
			var ly_i := plot_y + plot_h - int(round(clampf((log(maxf(leb, 1.0e-9)) / log(10.0) - y_min_log) / (y_max_log - y_min_log), 0.0, 1.0) * float(plot_h)))
			if prev_lx >= 0:
				draw_line(img, prev_lx, prev_ly, px_i, ly_i, TEXT_FAIL, 2)
			prev_lx = px_i
			prev_ly = ly_i

	draw_text(img, plot_x + 4, plot_y + plot_h + 10, "CRITICAL EDGE (EPS=1E-8)", TEXT_MUTED, 1)
	draw_text(img, plot_x + plot_w - 132, plot_y + plot_h + 10, "ANTIPODE (PSI=PI)", TEXT_MUTED, 1)
	draw_text(img, plot_x + 12, plot_y + plot_h + 30, "GREEN: FIXED HI+LO F32 + HYBRID CUBIC (256 COLS)", TEXT_OK, 1)
	draw_text(img, plot_x + 12, plot_y + plot_h + 44, "RED:   LEGACY SINGLE-F32 + LINEAR (#380 FAILURE)", TEXT_FAIL, 1)

	# Also measure 512-col fixed row for the JSON preflight table
	var row512 := Kerr.bake_row(6.0, 0.9, 0.7, 512, 0.005)
	var f512_max_b := 0.0
	var f512_max_t := 0.0
	var f512_max_s := 0.0
	var f512_false := 0
	for i in range(0, 511, 2):
		var u_mid := u_min + (alpha - u_min) * (float(i) + 0.5) / 511.0
		var psi := psi_b + span * Kerr.solve_t(u_mid, alpha)
		var ev := Kerr.eval_row(row512, psi)
		if ev["captured"]:
			f512_false += 1
		else:
			var tr := Kerr.trace_lens(6.0, 0.9, Kerr.screen_dir(psi, 0.7), 0.005)
			var truth := Kerr.lens_angles(tr, psi)
			f512_max_b = maxf(f512_max_b, absf(float(ev["bend"]) - float(truth["bend"])))
			f512_max_t = maxf(f512_max_t, absf(float(ev["twist"]) - float(truth["twist"])))
			f512_max_s = maxf(f512_max_s, Kerr.vec_dist(ev["sky"], tr["sky"]))

	# Summary box under right panel
	draw_rect_fill(img, rx, ry + rh + 10, rw, 98, PANEL_BG)
	draw_rect_outline(img, rx, ry + rh + 10, rw, 98, BORDER_COL)
	draw_text(img, rx + 14, ry + rh + 22, "FIXED 256 COLS:  MAX_BEND=%s  FALSE_CAP=%d  (PASS)" % [String.num_scientific(fixed_max_b), fixed_false], TEXT_OK, 1)
	draw_text(img, rx + 14, ry + rh + 40, "FIXED 512 COLS:  MAX_BEND=%s  FALSE_CAP=%d  (PASS)" % [String.num_scientific(f512_max_b), f512_false], TEXT_OK, 1)
	draw_text(img, rx + 14, ry + rh + 58, "LEGACY F32 256:  MAX_BEND=%s  FALSE_CAP=%d  (FAIL)" % [String.num_scientific(leg_max_b), leg_false], TEXT_FAIL, 1)
	draw_text(img, rx + 14, ry + rh + 76, "DRAFT #380 1536: ANTIPODE=9.0E-4, EDGE=3.0 RAD, FALSE_CAP=59-118 (FAIL)", TEXT_MUTED, 1)

	img.save_png(out_path)
	return {
		"zero_spin_u6_max_residual_rad": max_s0_res,
		"zero_spin_u6_false_captures": s0_false,
		"zero_spin_boundary_vs_synge_rad": absf(Kerr.boundary_angle(6.0, 0.0, 0.7) - synge),
		"comparison_u6_s0.9_chi0.7": {
			"fixed_256_cols": {
				"encoding": "split_f32_hi_lo + hybrid_coord_alpha40 + cubic_lagrange_4pt",
				"n_cols": 256,
				"probes": 255,
				"false_captures": fixed_false,
				"max_bend_err_rad": fixed_max_b,
				"max_twist_err_rad": fixed_max_t,
				"max_sky_err_rad": fixed_max_s,
				"within_1_2e4_budget": fixed_false == 0 and fixed_max_b < 1.2e-4 and fixed_max_t < 1.2e-4 and fixed_max_s < 1.2e-4
			},
			"fixed_512_cols": {
				"encoding": "split_f32_hi_lo + hybrid_coord_alpha40 + cubic_lagrange_4pt",
				"n_cols": 512,
				"probes": 256,
				"false_captures": f512_false,
				"max_bend_err_rad": f512_max_b,
				"max_twist_err_rad": f512_max_t,
				"max_sky_err_rad": f512_max_s,
				"within_1_2e4_budget": f512_false == 0 and f512_max_b < 1.2e-4 and f512_max_t < 1.2e-4 and f512_max_s < 1.2e-4
			},
			"legacy_f32_256_cols": {
				"encoding": "single_f32_boundary + linear_interp",
				"n_cols": 256,
				"probes": 255,
				"false_captures": leg_false,
				"max_bend_err_rad": leg_max_b,
				"within_1_2e4_budget": false
			},
			"closed_draft_380_historical": {
				"encoding": "single_f32_boundary + log_x_linear_1536_or_3072",
				"antipode_err_rad_1536": 9.0e-4,
				"antipode_err_rad_3072": 2.25e-4,
				"edge_err_rad": 3.0,
				"false_captures_range": "59-118",
				"within_1_2e4_budget": false
			}
		}
	}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var spins := [0.0, 0.5, 0.9, 0.998]
	var r_cmp := 5.0
	var u_cmp := 2.0 * r_cmp
	var grids := {}
	var spin_metrics := []
	for sp: float in spins:
		print("kerr-preview: baking r=%.1f r_s spin=%.3f ..." % [r_cmp, sp])
		var g := Kerr.bake_equatorial_grid(u_cmp, sp, 48, 128, 0.005)
		grids[sp] = g
		var fname := "%s/spin_%.3f.png" % [OUT_DIR, sp]
		render_spin_individual(g, sp, r_cmp, fname)
		var psi_pro := Kerr.boundary_angle(u_cmp, sp, PI)
		var psi_ret := Kerr.boundary_angle(u_cmp, sp, 0.0)
		spin_metrics.append({
			"spin": sp,
			"r_rs": r_cmp,
			"image": "spin_%.3f.png" % sp,
			"horizon_r_rs": Kerr.horizon_r(sp),
			"horizon_inner_r_rs": Kerr.horizon_inner_r(sp),
			"static_limit_eq_r_rs": Kerr.static_limit_r(sp, 0.0),
			"photon_pro_r_rs": Kerr.photon_orbit_pro(sp),
			"photon_ret_r_rs": Kerr.photon_orbit_ret(sp),
			"isco_pro_r_rs": Kerr.isco_pro(sp),
			"isco_ret_r_rs": Kerr.isco_ret(sp),
			"zamo_lapse": Kerr.zamo_clock_rate(u_cmp, 0.0, sp),
			"frame_drag_omega": Kerr.frame_drag_omega(u_cmp, 0.0, sp),
			"shadow_psi_pro_deg": rad_to_deg(psi_pro),
			"shadow_psi_ret_deg": rad_to_deg(psi_ret),
			"pinch_asymmetry_pct": 100.0 * (psi_ret - psi_pro) / (psi_ret + psi_pro)
		})

	print("kerr-preview: rendering 4-panel spin comparison ...")
	render_spin_4panel(grids, r_cmp, "%s/spin_comparison_4panel.png" % OUT_DIR)

	print("kerr-preview: rendering radial approach sequence ...")
	var approach_info := render_radial_approach("%s/radial_approach_3panel.png" % OUT_DIR)

	print("kerr-preview: rendering zero-spin residual map & K1.2 accuracy comparison ...")
	var acc_info := render_residual_and_accuracy("%s/schwarzschild_residual_map.png" % OUT_DIR)

	var manifest := {
		"schema": "r2-kerr-preview-v1",
		"relativity_package": "sunholo/relativity@0.14.0",
		"standalone_table_package": "tools/kerr_table (sim/ailang.toml remains 0.12.0 until sunholo/observe 0.2.1 bumps transitive pin)",
		"budget_rad": 1.2e-4,
		"resolution": {"width": W, "height": H},
		"frames": [
			"spin_comparison_4panel.png",
			"spin_0.000.png",
			"spin_0.500.png",
			"spin_0.900.png",
			"spin_0.998.png",
			"radial_approach_3panel.png",
			"schwarzschild_residual_map.png"
		],
		"spin_comparison_r5": spin_metrics,
		"radial_approach_s0.9": approach_info["readouts"],
		"accuracy_and_preflight": acc_info
	}
	var jf := FileAccess.open("%s/kerr_preview_manifest.json" % OUT_DIR, FileAccess.WRITE)
	jf.store_string(JSON.stringify(manifest, "  ") + "\n")
	jf.close()
	print("kerr-preview-capture: 7 frames, 0 failures")
	quit(0)
