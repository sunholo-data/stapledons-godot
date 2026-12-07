extends SceneTree
## R2-KERR Slice B Tailscale Preview Capture (1280x720 PNGs + animated spin-sweep WebP +
## shader-vs-CPU sub-pixel parity JSON report -> renders/slice_b_preview/).
##
## Uses the exact float32 GPU shader lookup path (KerrTableLoader.eval_shader_f32) over the
## real NOIRLab Milky Way panorama (res://sky_bundle/noirlab_10k_destarred.png.bin) framed
## through a Stapledon's Voyage bridge forward viewport with live KerrVisitHud telemetry.
## Run via $(SCRIPT_GATE) in mk/kerr.mk (`make slice-b-preview-capture`).

const Visit := preload("res://demos/black_hole_visit.gd")

const OUT_DIR := "renders/slice_b_preview"
const W := 1280
const H := 720
const PANO_W := 2048
const PANO_H := 1024

# StapledonTheme palette tokens (visual match to ui/stapledon_theme.gd)
const COL_NIGHT := Color("#0B0D16")
const COL_INK := Color("#211A33")
const COL_OCHRE := Color("#C98E3A")
const COL_OCHRE_LIGHT := Color("#E3B26B")
const COL_CREAM := Color("#EFE3C8")
const COL_TEAL_LIGHT := Color("#8FD3D6")
const COL_CORAL := Color("#F2967E")
const COL_MINT := Color("#A8DDB0")
const COL_DIM := Color("#B9AF98")
const COL_HULL := Color(0.055, 0.062, 0.095, 1.0)
const COL_HULL_TRIM := Color(0.14, 0.16, 0.23, 1.0)

# Compact 5x7 uppercase/digit/symbol bitmap font (MSB left).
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
	"*": [0, 10, 4, 31, 4, 10, 0],
	"&": [12, 18, 20, 8, 21, 18, 13]
}

var pano_img: Image = null
var pano_loaded := false
var pano_source := "procedural_fallback"


func _load_milky_way_panorama() -> void:
	var candidates := [
		"res://sky_bundle/noirlab_10k_destarred.png.bin",
		"res://data/raw/background/noirlab_10k_destarred.png"
	]
	for p: String in candidates:
		if FileAccess.file_exists(p):
			var img := Image.new()
			if img.load_png_from_buffer(FileAccess.get_file_as_bytes(p)) == OK:
				img.resize(PANO_W, PANO_H, Image.INTERPOLATE_BILINEAR)
				if img.get_format() != Image.FORMAT_RGBA8:
					img.convert(Image.FORMAT_RGBA8)
				pano_img = img
				pano_loaded = true
				pano_source = p
				print("slice-b-capture: loaded Milky Way panorama %s -> %dx%d" % [p, PANO_W, PANO_H])
				return
	print("slice-b-capture: Milky Way bundle unavailable; using procedural Galactic sky")


func _blend_pixel(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if col.a >= 0.999:
		img.set_pixel(x, y, col)
		return
	var dst := img.get_pixel(x, y)
	var inv_a := 1.0 - col.a
	img.set_pixel(x, y, Color(
		col.r * col.a + dst.r * inv_a,
		col.g * col.a + dst.g * inv_a,
		col.b * col.a + dst.b * inv_a,
		1.0))


func draw_rect_fill(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var xa := maxi(x0, 0)
	var ya := maxi(y0, 0)
	var xb := mini(x0 + rw, img.get_width())
	var yb := mini(y0 + rh, img.get_height())
	for yy in range(ya, yb):
		for xx in range(xa, xb):
			_blend_pixel(img, xx, yy, col)


func draw_panel(img: Image, x0: int, y0: int, rw: int, rh: int, alpha: float = 0.88) -> void:
	draw_rect_fill(img, x0, y0, rw, rh, Color(COL_NIGHT.r, COL_NIGHT.g, COL_NIGHT.b, alpha))
	# Outer ink border + warm ochre inner rule (matching StapledonTheme ink_panel.png)
	draw_rect_outline(img, x0, y0, rw, rh, COL_INK)
	draw_rect_outline(img, x0 + 1, y0 + 1, rw - 2, rh - 2, Color(COL_OCHRE.r, COL_OCHRE.g, COL_OCHRE.b, 0.72))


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


func _sample_sky_color(world_sky: Vector3, g_shift: float, psi_margin: float) -> Color:
	var gal := SkyFrame.to_galactic(world_sky)
	var lon := atan2(gal.y, gal.x)
	var lat := asin(clampf(gal.z, -1.0, 1.0))

	var red := 0.0
	var grn := 0.0
	var blu := 0.0
	if pano_loaded:
		var u_f := fposmod(0.5 - lon / TAU, 1.0)
		var v_f := clampf(0.5 - lat / PI, 0.0, 0.9999)
		var fx := u_f * float(PANO_W - 1)
		var fy := v_f * float(PANO_H - 1)
		var ix := int(floor(fx))
		var iy := int(floor(fy))
		var tx := fx - float(ix)
		var ty := fy - float(iy)
		var ix1 := (ix + 1) % PANO_W
		var iy1 := mini(iy + 1, PANO_H - 1)
		var c00 := pano_img.get_pixel(ix, iy)
		var c10 := pano_img.get_pixel(ix1, iy)
		var c01 := pano_img.get_pixel(ix, iy1)
		var c11 := pano_img.get_pixel(ix1, iy1)
		var c0 := c00.lerp(c10, tx)
		var c1 := c01.lerp(c11, tx)
		var pc := c0.lerp(c1, ty)
		# Gentle lift on the Milky Way dust/starlight so the lensed Einstein ring reads clearly
		red = pow(pc.r, 0.85) * 1.45 + 0.015
		grn = pow(pc.g, 0.85) * 1.42 + 0.018
		blu = pow(pc.b, 0.85) * 1.50 + 0.028
	else:
		var eq_band := exp(-lat * lat / 0.048)
		var cloud := 0.5 + 0.5 * cos(lon * 2.0 + lat * 4.0)
		red = 0.02 + 0.28 * eq_band * (0.65 + 0.35 * cloud)
		grn = 0.03 + 0.25 * eq_band * (0.65 + 0.35 * cloud)
		blu = 0.06 + 0.34 * eq_band * (0.70 + 0.30 * cloud)

	# Crisp lensed background starfield on the celestial sphere
	var u_cell := (lon + PI) / TAU * 140.0
	var v_cell := (lat + 0.5 * PI) / PI * 70.0
	var iu := int(floor(u_cell))
	var iv := int(floor(v_cell))
	var fu := u_cell - float(iu)
	var fv := v_cell - float(iv)
	var h0 := _hash01(iu, iv)
	if h0 > 0.86:
		var sx := 0.2 + 0.6 * _hash01(iu + 17, iv + 31)
		var sy := 0.2 + 0.6 * _hash01(iu + 53, iv + 71)
		var dr2 := (fu - sx) * (fu - sx) + (fv - sy) * (fv - sy)
		var star := exp(-dr2 / 0.005) * (0.55 + 1.15 * (h0 - 0.86) / 0.14)
		var tint := _hash01(iu + 97, iv + 11)
		red += star * (0.85 + 0.30 * tint)
		grn += star * 0.92
		blu += star * (1.15 - 0.30 * tint)

	# Razor-sharp physical photon-ring enhancement near the critical boundary
	if psi_margin < 0.035:
		var ring := exp(-psi_margin / 0.0055) * 0.72
		red += 1.05 * ring
		grn += 0.86 * ring
		blu += 0.58 * ring

	# Honest ray-dependent relativistic Doppler shift (prograde blueshift / retrograde redshift)
	var dop := clampf(g_shift, 0.45, 2.5)
	var boost := pow(dop, 0.62)
	var blue_shift := clampf((dop - 1.0) * 0.42, -0.30, 0.42)
	red = clampf(red * boost * (1.0 - blue_shift * 0.48), 0.0, 1.0)
	grn = clampf(grn * boost * (1.0 + blue_shift * 0.14), 0.0, 1.0)
	blu = clampf(blu * boost * (1.0 + blue_shift * 0.88), 0.0, 1.0)
	return Color(red, grn, blu, 1.0)


func _fmt_sci_ascii(x: float, d: int = 2) -> String:
	var s := Visit.sci(x, d)
	return (s.replace("×10", "E")
		.replace("⁻", "-")
		.replace("⁰", "0").replace("¹", "1").replace("²", "2")
		.replace("³", "3").replace("⁴", "4").replace("⁵", "5")
		.replace("⁶", "6").replace("⁷", "7").replace("⁸", "8").replace("⁹", "9"))


## Fast zero-allocation mirror of sky/kerr_sky.gdshader reading directly from PackedFloat32Array texels.
func render_kerr_sky_rect(img: Image, bundle: Dictionary, uniforms: Dictionary,
		vx: int, vy: int, vw: int, vh: int, fov_deg: float, show_s0_ring: bool = false) -> void:
	var er: Vector3 = uniforms["kerr_basis_r"]
	var eth: Vector3 = uniforms["kerr_basis_theta"]
	var eph: Vector3 = uniforms["kerr_basis_phi"]
	var cam_fwd := -er
	var cam_up := -eth
	var cam_right := eph
	var f_px := 0.5 * float(vh) / tan(deg_to_rad(fov_deg) * 0.5)
	var cx := float(vw) * 0.5
	var cy := float(vh) * 0.5
	var u := float(uniforms["kerr_u"])
	var spin := float(uniforms["kerr_spin"])
	var alpha := float(uniforms["kerr_alpha"])
	var n_chi := int(uniforms["kerr_n_chi"])
	var n_cols := int(uniforms["kerr_n_cols"])
	var lapse := float(uniforms["kerr_lapse"])
	var omega := float(uniforms["kerr_omega"])
	var h_val := float(uniforms["kerr_h"])
	var v_zamo: Vector3 = uniforms["kerr_v_zamo"]
	var gamma_z := float(uniforms["kerr_gamma_zamo"])
	var omb_z := float(uniforms["kerr_one_minus_beta_zamo"])
	var r_rs := u * 0.5
	var synge_r := Schwarzschild.shadow_angle(r_rs)
	var b_arr := (bundle["boundary_image"] as Image).get_data().to_float32_array()
	var l_arr := (bundle["lens_image"] as Image).get_data().to_float32_array()
	var inv_tau_nchi := float(n_chi) / TAU
	var n_cols_m1 := float(n_cols - 1)
	var sb := spin / u
	var sb2 := sb * sb
	var v_mag := v_zamo.length()
	var has_boost := v_mag > 1.0e-12

	for py in vh:
		var dy := (cy - float(py)) / f_px
		for px in vw:
			var dx := (float(px) - cx) / f_px
			var n_w := (cam_fwd + cam_right * dx + cam_up * dy).normalized()
			var n_loc := Vector3(n_w.dot(er), n_w.dot(eth), n_w.dot(eph)).normalized()
			var n_z := n_loc
			if has_boost:
				n_z = KerrTableLoader.boost_to_zamo_f32(n_loc, v_zamo, gamma_z, omb_z)
			var psi := atan2(sqrt(n_z.y * n_z.y + n_z.z * n_z.z), -n_z.x)
			var chi_w := fposmod(atan2(n_z.y, n_z.z), TAU)
			var fk := chi_w * inv_tau_nchi
			var fl_k := int(floor(fk))
			var k1 := fl_k % n_chi
			var sf := fk - float(fl_k)
			var k0 := (k1 - 1 + n_chi) % n_chi
			var k2 := (k1 + 1) % n_chi
			var k3 := (k1 + 2) % n_chi
			var w0 := -sf * (sf - 1.0) * (sf - 2.0) / 6.0
			var w1 := (sf + 1.0) * (sf - 1.0) * (sf - 2.0) * 0.5
			var w2 := -(sf + 1.0) * sf * (sf - 2.0) * 0.5
			var w3 := (sf + 1.0) * sf * (sf - 1.0) / 6.0
			var p0 := float(b_arr[k0 * 4]) + float(b_arr[k0 * 4 + 1])
			var p1 := float(b_arr[k1 * 4]) + float(b_arr[k1 * 4 + 1])
			var p2 := float(b_arr[k2 * 4]) + float(b_arr[k2 * 4 + 1])
			var p3 := float(b_arr[k3 * 4]) + float(b_arr[k3 * 4 + 1])
			var psi_b := w0 * p0 + w1 * p1 + w2 * p2 + w3 * p3
			var dpsi := psi - psi_b
			var col: Color
			if not (dpsi > 0.0):
				col = Color(0.006, 0.008, 0.015, 1.0)
			else:
				var span := maxf(PI - psi_b, 1.0e-6)
				var t_span := clampf(dpsi / span, 1.0e-16, 1.0)
				var t_min := 1.0e-8 * psi_b / span
				var u_min := log(t_min) + alpha * t_min
				var col_f := clampf((log(t_span) + alpha * t_span - u_min) / (alpha - u_min) * n_cols_m1, 0.0, n_cols_m1)
				var base := clampi(int(floor(col_f)) - 1, 0, n_cols - 4)
				var sc_f := col_f - float(base + 1)
				var cw0 := -sc_f * (sc_f - 1.0) * (sc_f - 2.0) / 6.0
				var cw1 := (sc_f + 1.0) * (sc_f - 1.0) * (sc_f - 2.0) * 0.5
				var cw2 := -(sc_f + 1.0) * sc_f * (sc_f - 2.0) * 0.5
				var cw3 := (sc_f + 1.0) * sc_f * (sc_f - 1.0) / 6.0
				var o0 := (k0 * n_cols + base) * 2
				var o1 := (k1 * n_cols + base) * 2
				var o2 := (k2 * n_cols + base) * 2
				var o3 := (k3 * n_cols + base) * 2
				var rb0 := cw0 * l_arr[o0] + cw1 * l_arr[o0 + 2] + cw2 * l_arr[o0 + 4] + cw3 * l_arr[o0 + 6]
				var rt0 := cw0 * l_arr[o0 + 1] + cw1 * l_arr[o0 + 3] + cw2 * l_arr[o0 + 5] + cw3 * l_arr[o0 + 7]
				var rb1 := cw0 * l_arr[o1] + cw1 * l_arr[o1 + 2] + cw2 * l_arr[o1 + 4] + cw3 * l_arr[o1 + 6]
				var rt1 := cw0 * l_arr[o1 + 1] + cw1 * l_arr[o1 + 3] + cw2 * l_arr[o1 + 5] + cw3 * l_arr[o1 + 7]
				var rb2 := cw0 * l_arr[o2] + cw1 * l_arr[o2 + 2] + cw2 * l_arr[o2 + 4] + cw3 * l_arr[o2 + 6]
				var rt2 := cw0 * l_arr[o2 + 1] + cw1 * l_arr[o2 + 3] + cw2 * l_arr[o2 + 5] + cw3 * l_arr[o2 + 7]
				var rb3 := cw0 * l_arr[o3] + cw1 * l_arr[o3 + 2] + cw2 * l_arr[o3 + 4] + cw3 * l_arr[o3 + 6]
				var rt3 := cw0 * l_arr[o3 + 1] + cw1 * l_arr[o3 + 3] + cw2 * l_arr[o3 + 5] + cw3 * l_arr[o3 + 7]
				var r_bend := w0 * rb0 + w1 * rb1 + w2 * rb2 + w3 * rb3
				var r_twist := w0 * rt0 + w1 * rt1 + w2 * rt2 + w3 * rt3
				var a_bend := w0 * b_arr[k0 * 4 + 2] + w1 * b_arr[k1 * 4 + 2] + w2 * b_arr[k2 * 4 + 2] + w3 * b_arr[k3 * 4 + 2]
				var a_twist := w0 * b_arr[k0 * 4 + 3] + w1 * b_arr[k1 * 4 + 3] + w2 * b_arr[k2 * 4 + 3] + w3 * b_arr[k3 * 4 + 3]
				var tt_log := dpsi / psi_b
				var lg := log(tanh(maxf(tt_log, 1.0e-16))) if tt_log < 9.0 else -2.0 * exp(-2.0 * tt_log)
				var bend := r_bend - a_bend * lg
				var twist := r_twist - a_twist * lg
				var energy := lapse - omega * h_val * n_z.z
				var lam := (-h_val * n_z.z) / energy
				var ny_e := u * n_z.y / energy
				var eta := ny_e * ny_e
				var lb := lam / u
				var eb := (eta / u) / u
				var aa := lb * lb + eb - sb2
				var disc := sqrt(aa * aa + 4.0 * sb2 * eb)
				var b_const := 0.0 if eta <= 0.0 else ((aa + disc) * 0.5 if aa >= 0.0 else 2.0 * sb2 * eb / maxf(disc - aa, 1.0e-20))
				var ci := (-1.0 if lb > 0.0 else (1.0 if lb < 0.0 else 0.0)) if eta <= 0.0 else -lb / sqrt(b_const + sb2)
				var amp := 0.0 if eta <= 0.0 else sqrt(eb / maxf(b_const, 1.0e-20)) * (-1.0 if n_z.y > 0.0 else 1.0)
				var nu := bend + PI - psi
				var cn := cos(twist)
				var sn := sin(twist)
				var cx_n := cos(nu)
				var yy_n := ci * sin(nu)
				var sky_l := Vector3(cn * cx_n - sn * yy_n, sn * cx_n + cn * yy_n, amp * sin(nu)).normalized()
				var world_sky := (er * sky_l.x + eph * sky_l.y - eth * sky_l.z).normalized()
				var g_shift := gamma_z * (1.0 + v_zamo.dot(n_z)) * (1.0 - omega * lam) / lapse
				col = _sample_sky_color(world_sky, g_shift, dpsi)
			if show_s0_ring and spin > 0.0:
				var d_ring := absf(psi - synge_r)
				if d_ring < 0.0042 and int(floor(chi_w * 18.0)) % 2 == 0:
					col = col.lerp(COL_TEAL_LIGHT, 0.45)
			img.set_pixel(vx + px, vy + py, col)


## Draw the 3D ship bridge forward window framing (canopy arch, port/starboard mullions, lower console sill).
func draw_bridge_window_frame(img: Image, view_w: int) -> void:
	# Upper canopy header & angled structural beams
	draw_rect_fill(img, 0, 0, view_w, 24, COL_HULL)
	draw_rect_fill(img, 0, 24, view_w, 3, COL_HULL_TRIM)
	draw_rect_fill(img, 0, 27, view_w, 1, COL_OCHRE)
	# Left & right structural window pillars
	draw_rect_fill(img, 0, 0, 18, H, COL_HULL)
	draw_rect_fill(img, 18, 24, 3, H - 94, COL_HULL_TRIM)
	# Angled upper corner canopy struts (bridge forward viewport geometry)
	for step_i in 90:
		var t := float(step_i) / 90.0
		var xl := int(round(18.0 + t * 92.0))
		var yl := int(round(120.0 - t * 96.0))
		draw_rect_fill(img, 18, yl, xl - 18, 2, COL_HULL)
		draw_line(img, xl, yl, xl + 2, yl, COL_HULL_TRIM, 2)
		var xr := int(round(float(view_w - 1) - t * 92.0))
		draw_rect_fill(img, xr, yl, view_w - xr, 2, COL_HULL)
		draw_line(img, xr - 2, yl, xr, yl, COL_HULL_TRIM, 2)

	# Lower bridge helm console sill (warm ochre instrument glow strip)
	var sill_y := H - 70
	draw_rect_fill(img, 0, sill_y, view_w, 70, COL_HULL)
	draw_rect_fill(img, 0, sill_y, view_w, 3, COL_HULL_TRIM)
	draw_rect_fill(img, 24, sill_y + 4, view_w - 48, 2, Color(COL_OCHRE.r, COL_OCHRE.g, COL_OCHRE.b, 0.85))
	# Subtle bridge console indicator panels along the lower sill
	for idx in 4:
		var bx := 32 + idx * 206
		draw_panel(img, bx, sill_y + 12, 192, 48, 0.92)


func draw_bridge_kerr_frame(bundle: Dictionary, uniforms: Dictionary, telem: Dictionary,
		fov_deg: float, out_path: String) -> void:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(COL_NIGHT)

	var view_w := 876
	render_kerr_sky_rect(img, bundle, uniforms, 0, 0, view_w, H, fov_deg, true)
	draw_bridge_window_frame(img, view_w)

	# Bridge forward window title banner (top-left)
	draw_panel(img, 26, 36, 560, 48, 0.86)
	var sp := float(telem["spin"])
	var r_rs := float(telem["r_rs"])
	draw_text(img, 38, 44, "BRIDGE FORWARD VIEWPORT | %s | A/M = %.3f | R = %.1f R_S" % [
		str(telem["hole_id"]).replace("☉", "MSUN"), sp, r_rs], COL_CREAM, 1)
	draw_text(img, 38, 62, "PROGRADE D-PINCH (LEFT) VS RETROGRADE BULGE (RIGHT) | MILKY WAY LENSED", COL_OCHRE_LIGHT, 1)

	# Bottom helm console sill live summary cells
	var sill_y := H - 70
	draw_text(img, 42, sill_y + 20, "ZAMO LAPSE N", COL_OCHRE_LIGHT, 1)
	draw_text(img, 42, sill_y + 36, "%.6f" % float(telem["zamo_lapse"]), COL_MINT, 2)
	draw_text(img, 248, sill_y + 20, "FRAME DRAG OMEGA", COL_OCHRE_LIGHT, 1)
	draw_text(img, 248, sill_y + 36, "%.5f" % float(telem["frame_drag_omega"]), COL_TEAL_LIGHT, 2)
	draw_text(img, 454, sill_y + 20, "D-PINCH ASYM", COL_OCHRE_LIGHT, 1)
	draw_text(img, 454, sill_y + 36, "%.1f %%" % float(telem["pinch_asymmetry_pct"]), COL_OCHRE_LIGHT, 2)
	draw_text(img, 660, sill_y + 20, "100M WEYL TIDE", COL_OCHRE_LIGHT, 1)
	draw_text(img, 660, sill_y + 36, "%s G" % _fmt_sci_ascii(float(telem["tidal_stretch_g"]), 2), COL_CREAM, 1)

	# Right-hand KerrVisitHud telemetry column (StapledonTheme ink cards)
	var hx := view_w + 8
	var hw := W - hx - 12
	draw_rect_fill(img, view_w, 0, W - view_w, H, COL_NIGHT)
	draw_rect_fill(img, view_w, 0, 2, H, COL_HULL_TRIM)

	# Card 1: Spin & Radius Preset Bar
	draw_panel(img, hx, 12, hw, 74, 0.94)
	draw_text(img, hx + 12, 22, "KERR VISIT HUD (STAPLEDON THEME)", COL_OCHRE_LIGHT, 1)
	draw_line(img, hx + 10, 34, hx + hw - 10, 34, COL_OCHRE)
	draw_text(img, hx + 12, 42, "SPIN:", COL_DIM, 1)
	var sx := hx + 52
	for s_opt: float in Visit.KERR_SPINS:
		var sel := absf(s_opt - sp) < 1.0e-5
		draw_rect_fill(img, sx, 39, 54, 16, COL_INK if sel else Color(0.08, 0.10, 0.16, 1.0))
		draw_rect_outline(img, sx, 39, 54, 16, COL_TEAL_LIGHT if sel else COL_HULL_TRIM)
		draw_text(img, sx + 8, 44, "%.3f" % s_opt, COL_TEAL_LIGHT if sel else COL_DIM, 1)
		sx += 60
	draw_text(img, hx + 12, 64, "RAD:", COL_DIM, 1)
	var rx := hx + 52
	for r_opt: float in Visit.KERR_RADII_RS:
		var sel_r := absf(r_opt - r_rs) < 1.0e-5
		draw_rect_fill(img, rx, 60, 62, 16, COL_INK if sel_r else Color(0.08, 0.10, 0.16, 1.0))
		draw_rect_outline(img, rx, 60, 62, 16, COL_TEAL_LIGHT if sel_r else COL_HULL_TRIM)
		draw_text(img, rx + 8, 65, "%.0f R_S" % r_opt, COL_TEAL_LIGHT if sel_r else COL_DIM, 1)
		rx += 68

	# Card 2: Clocks & Frame Dragging
	draw_panel(img, hx, 94, hw, 182, 0.94)
	draw_text(img, hx + 12, 104, "CLOCKS & FRAME DRAGGING", COL_OCHRE_LIGHT, 1)
	draw_line(img, hx + 10, 116, hx + hw - 10, 116, COL_OCHRE)
	var c_rows := [
		["ZAMO LAPSE N", "%.6f" % float(telem["zamo_lapse"]), COL_MINT],
		["STATIC HOVER CLK", "%.6f" % float(telem["static_clock"]), COL_CREAM],
		["PROGRADE ORB CLK", "%.6f (V=%.3fC)" % [float(telem["orbit_clock_pro"]), float(telem["orbit_v_zamo_pro"])], COL_TEAL_LIGHT],
		["RETROGRADE CLK", "%.6f (%s)" % [float(telem["orbit_clock_ret"]), "STABLE" if bool(telem["orbit_ret_stable"]) else "UNSTAB"], COL_CREAM],
		["1 SHIP-HR HOME", "%.4f HOURS" % float(telem["home_per_ship"]), COL_OCHRE_LIGHT],
		["FRAME DRAG W", "%.6f C3/GM" % float(telem["frame_drag_omega"]), COL_TEAL_LIGHT],
		["EDGE TWIST P/R", "%+.2f / %+.2f DEG" % [float(telem["twist_pro_near_deg"]), float(telem["twist_ret_near_deg"])], COL_CREAM],
		["DOPPLER P / R", "X%.3f / X%.3f" % [float(telem["doppler_pro_edge"]), float(telem["doppler_ret_edge"])], COL_TEAL_LIGHT]
	]
	var cy := 124
	for item in c_rows:
		draw_text(img, hx + 12, cy, str(item[0]), COL_DIM, 1)
		draw_text(img, hx + 150, cy, str(item[1]), item[2], 1)
		cy += 18

	# Card 3: Horizon, Ergosphere & Honest ISCO Readout
	draw_panel(img, hx, 284, hw, 152, 0.94)
	draw_text(img, hx + 12, 294, "HORIZON, ERGOSPHERE & ISCO", COL_OCHRE_LIGHT, 1)
	draw_line(img, hx + 10, 306, hx + hw - 10, 306, COL_OCHRE)
	var m_rows := [
		["HORIZON R+ / R-", "%.4f / %.4f R_S" % [float(telem["horizon_r_rs"]), float(telem["horizon_inner_r_rs"])], COL_CREAM],
		["ERGOSPHERE (EQ)", "%.4f R_S (STATIC LIM)" % float(telem["ergosphere_eq_r_rs"]), COL_OCHRE_LIGHT],
		["PHOTON ORB P/R", "%.4f / %.4f R_S" % [float(telem["photon_pro_r_rs"]), float(telem["photon_ret_r_rs"])], COL_CREAM],
		["PROGRADE ISCO", "%.4f R_S %s" % [float(telem["isco_pro_r_rs"]), "(<2R_S READOUT)" if bool(telem["isco_pro_below_2rs"]) else ""], COL_CORAL if bool(telem["isco_pro_below_2rs"]) else COL_TEAL_LIGHT],
		["RETROGRADE ISCO", "%.4f R_S (FLOOR 3)" % float(telem["isco_ret_r_rs"]), COL_CREAM],
		["SHADOW PRO/RET", "%.1f / %.1f DEG" % [float(telem["shadow_psi_pro_deg"]), float(telem["shadow_psi_ret_deg"])], COL_TEAL_LIGHT]
	]
	var my := 314
	for item in m_rows:
		draw_text(img, hx + 12, my, str(item[0]), COL_DIM, 1)
		draw_text(img, hx + 148, my, str(item[1]), item[2], 1)
		my += 19

	# Card 4: Hover Thrust & 100 m Higgs Bubble Weyl Tidal Tensor
	draw_panel(img, hx, 444, hw, 264, 0.94)
	draw_text(img, hx + 12, 454, "HOVER DRIVE & 100M WEYL TIDE", COL_OCHRE_LIGHT, 1)
	draw_line(img, hx + 10, 466, hx + hw - 10, 466, COL_OCHRE)
	var wt: Dictionary = telem["weyl_tensor_rs"]
	var d_rows := [
		["HOVER THRUST", "%s G (BUBBLE)" % _fmt_sci_ascii(float(telem["hover_accel_g"]), 2), COL_CREAM],
		["HOVER POWER", "%s W/KG M_EFF" % _fmt_sci_ascii(float(telem["hover_power_w_per_kg"]), 2), COL_OCHRE_LIGHT],
		["WEYL STRETCH", "%s G (100M)" % _fmt_sci_ascii(float(telem["tidal_stretch_g"]), 2), COL_TEAL_LIGHT],
		["WEYL TRANS/POL", "%s / %s G" % [_fmt_sci_ascii(float(telem["tidal_transverse_g"]), 2), _fmt_sci_ascii(float(telem["tidal_polar_g"]), 2)], COL_CREAM],
		["E_RR, E_TT, E_PP", "%.3f, %.3f, %.3f" % [float(wt["rr"]), float(wt["tt"]), float(wt["pp"])], COL_DIM]
	]
	var dy_t := 474
	for item in d_rows:
		draw_text(img, hx + 12, dy_t, str(item[0]), COL_DIM, 1)
		draw_text(img, hx + 148, dy_t, str(item[1]), item[2], 1)
		dy_t += 19

	# Mini shadow cross-section plot inside Card 4
	var bx := hx + 16
	var by := 574
	var bw := hw - 32
	var bh := 122
	draw_rect_fill(img, bx, by, bw, bh, COL_NIGHT)
	draw_rect_outline(img, bx, by, bw, bh, COL_HULL_TRIM)
	draw_text(img, bx + 8, by + 6, "SHADOW CROSS-SECTION (GOLD=KERR, TEAL=S0)", COL_OCHRE_LIGHT, 1)
	var ocx := bx + bw / 2
	var ocy := by + bh / 2 + 6
	var synge := Schwarzschild.shadow_angle(r_rs)
	var rad_scale := minf(44.0 / maxf(synge, 0.15), 110.0)
	draw_line(img, bx + 8, ocy, bx + bw - 8, ocy, Color(0.16, 0.20, 0.30))
	draw_line(img, ocx, by + 20, ocx, by + bh - 6, Color(0.16, 0.20, 0.30))
	var u := 2.0 * r_rs
	for k in 64:
		var a0 := TAU * float(k) / 64.0
		var a1 := TAU * float(k + 1) / 64.0
		draw_line(img,
			ocx + int(round(synge * cos(a0) * rad_scale)), ocy - int(round(synge * sin(a0) * rad_scale)),
			ocx + int(round(synge * cos(a1) * rad_scale)), ocy - int(round(synge * sin(a1) * rad_scale)),
			COL_TEAL_LIGHT, 1)
		var b0 := Kerr.boundary_angle(u, sp, a0)
		var b1 := Kerr.boundary_angle(u, sp, a1)
		draw_line(img,
			ocx + int(round(b0 * cos(a0) * rad_scale)), ocy - int(round(b0 * sin(a0) * rad_scale)),
			ocx + int(round(b1 * cos(a1) * rad_scale)), ocy - int(round(b1 * sin(a1) * rad_scale)),
			COL_OCHRE_LIGHT, 2)

	img.save_png(out_path)


func render_approach_3panel(bundles: Dictionary, hole_dir: Vector3, spin_axis: Vector3, out_path: String) -> void:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(COL_NIGHT)
	draw_text(img, 20, 14, "SLICE B HERO: A/M = 0.998 KERR APPROACH (R = 10, 5, 3 R_S) OVER MILKY WAY", COL_CREAM, 2)
	draw_text(img, 20, 34, "GPU HI+LO F32 SHADER PATH | PROGRADE D-PINCH, FRAME-DRAGGING TWIST & HONEST ISCO < 2 R_S READOUT", COL_OCHRE_LIGHT, 1)

	var radii := [10.0, 5.0, 3.0]
	var fovs := [44.0, 74.0, 126.0]
	var pw := 404
	var ph := 440
	for idx in 3:
		var r_rs: float = radii[idx]
		var vx := 18 + idx * 420
		var vy := 52
		var bnd: Dictionary = bundles[r_rs]
		var uni := KerrTableLoader.uniforms_for_state(bnd, hole_dir, spin_axis)
		render_kerr_sky_rect(img, bnd, uni, vx, vy, pw, ph, fovs[idx], true)
		draw_rect_outline(img, vx - 1, vy - 1, pw + 2, ph + 2, COL_OCHRE)
		var telem := Visit.build_kerr_telemetry(r_rs, 0.998, Visit.KERR_DEFAULT_MASS_MSUN, "hover")
		var cy := vy + ph + 8
		draw_panel(img, vx, cy, pw, 204, 0.94)
		draw_text(img, vx + 12, cy + 10, "R = %.1f R_S (U = %.1f M) | A/M = 0.998" % [r_rs, 2.0 * r_rs], COL_OCHRE_LIGHT, 1)
		draw_line(img, vx + 10, cy + 23, vx + pw - 10, cy + 23, COL_OCHRE)
		draw_text(img, vx + 12, cy + 32, "ZAMO LAPSE N:       %.6f" % float(telem["zamo_lapse"]), COL_MINT, 1)
		draw_text(img, vx + 12, cy + 48, "STATIC CLOCK:       %.6f" % float(telem["static_clock"]), COL_CREAM, 1)
		draw_text(img, vx + 12, cy + 64, "PRO / RET ORB CLK:  %.4f / %.4f" % [float(telem["orbit_clock_pro"]), float(telem["orbit_clock_ret"])], COL_TEAL_LIGHT, 1)
		draw_text(img, vx + 12, cy + 80, "FRAME DRAG OMEGA:   %.6f C3/GM" % float(telem["frame_drag_omega"]), COL_OCHRE_LIGHT, 1)
		draw_text(img, vx + 12, cy + 96, "EDGE TWIST P / R:   %+.2f / %+.2f DEG" % [float(telem["twist_pro_near_deg"]), float(telem["twist_ret_near_deg"])], COL_CREAM, 1)
		draw_text(img, vx + 12, cy + 112, "SHADOW P / R:       %.1f / %.1f DEG" % [float(telem["shadow_psi_pro_deg"]), float(telem["shadow_psi_ret_deg"])], COL_TEAL_LIGHT, 1)
		draw_text(img, vx + 12, cy + 128, "D-PINCH ASYMMETRY:  %.1f %%" % float(telem["pinch_asymmetry_pct"]), COL_OCHRE_LIGHT, 1)
		draw_text(img, vx + 12, cy + 144, "PROGRADE ISCO:      0.6185 R_S (<2 READOUT)", COL_CORAL, 1)
		draw_text(img, vx + 12, cy + 160, "HOVER THRUST:       %s G" % _fmt_sci_ascii(float(telem["hover_accel_g"]), 2), COL_CREAM, 1)
		draw_text(img, vx + 12, cy + 176, "100M WEYL STRETCH:  %s G" % _fmt_sci_ascii(float(telem["tidal_stretch_g"]), 2), COL_TEAL_LIGHT, 1)
	img.save_png(out_path)


func render_spin_sweep_4panel(spin_bundles: Dictionary, hole_dir: Vector3, spin_axis: Vector3, out_path: String) -> void:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(COL_NIGHT)
	draw_text(img, 20, 12, "SLICE B SPIN SWEEP AT R = 5.0 R_S OVER LENSED MILKY WAY (A/M = 0.0 -> 0.998)", COL_CREAM, 2)
	draw_text(img, 20, 32, "CIRCULAR SCHWARZSCHILD -> FLATTENED D-SHADOW + FRAME-DRAGGING MILKY WAY TWIST", COL_OCHRE_LIGHT, 1)
	var spins := [0.0, 0.5, 0.9, 0.998]
	var pw := 614
	var ph := 316
	var coords := [[18, 48], [648, 48], [18, 384], [648, 384]]
	for idx in 4:
		var sp: float = spins[idx]
		var vx: int = coords[idx][0]
		var vy: int = coords[idx][1]
		var bnd: Dictionary = spin_bundles[sp]
		var uni := KerrTableLoader.uniforms_for_state(bnd, hole_dir, spin_axis)
		render_kerr_sky_rect(img, bnd, uni, vx, vy, pw, ph, 70.0, true)
		draw_rect_outline(img, vx - 1, vy - 1, pw + 2, ph + 2, COL_OCHRE)
		draw_panel(img, vx + 8, vy + 8, 356, 36, 0.88)
		var telem := Visit.build_kerr_telemetry(5.0, sp, Visit.KERR_DEFAULT_MASS_MSUN, "hover")
		draw_text(img, vx + 16, vy + 14, "A/M = %.3f | R+ = %.3f R_S | ISCO_P = %.3f" % [sp, float(telem["horizon_r_rs"]), float(telem["isco_pro_r_rs"])], COL_TEAL_LIGHT, 1)
		draw_text(img, vx + 16, vy + 28, "D-PINCH = %.1f%% | OMEGA = %.5f | TWIST = %+.1f DEG" % [float(telem["pinch_asymmetry_pct"]), float(telem["frame_drag_omega"]), float(telem["twist_pro_near_deg"])], COL_OCHRE_LIGHT, 1)
	img.save_png(out_path)


func _angle_between_64(a: Vector3, b: PackedFloat64Array) -> float:
	var ax := float(a.x); var ay := float(a.y); var az := float(a.z)
	var am := sqrt(ax * ax + ay * ay + az * az)
	if am > 0.0:
		ax /= am; ay /= am; az /= am
	var cx := ay * b[2] - az * b[1]
	var cy := az * b[0] - ax * b[2]
	var cz := ax * b[1] - ay * b[0]
	return atan2(sqrt(cx * cx + cy * cy + cz * cz), ax * b[0] + ay * b[1] + az * b[2])


func _measure_parity_entry(tbl: Dictionary, bnd: Dictionary, hole_dir: Vector3, spin_axis: Vector3) -> Dictionary:
	var uni := KerrTableLoader.uniforms_for_state(bnd, hole_dir, spin_axis)
	var er: Vector3 = uni["kerr_basis_r"]
	var eth: Vector3 = uni["kerr_basis_theta"]
	var eph: Vector3 = uni["kerr_basis_phi"]
	var cam_fwd := -er
	var cam_up := -eth
	var cam_right := eph
	var fov_deg := 66.0
	var px_rad := deg_to_rad(fov_deg) / float(H)
	var f_px := 0.5 * float(H) / tan(deg_to_rad(fov_deg) * 0.5)
	var max_px := 0.0
	var max_g_rel := 0.0
	var false_caps := 0
	var escaped := 0
	var captured := 0
	var u := float(tbl["u"])
	var sp := float(tbl["spin"])
	var grid: Dictionary = tbl["grid"]
	var v0 := PackedFloat64Array([0.0, 0.0, 0.0])
	for gy in 15:
		var dy := (float(H) * 0.5 - float(gy + 0.5) / 15.0 * float(H)) / f_px
		for gx in 25:
			var dx := (float(gx + 0.5) / 25.0 * float(W) - float(W) * 0.5) / f_px
			var nw := (cam_fwd + cam_right * dx + cam_up * dy).normalized()
			var sh := KerrTableLoader.eval_shader_f32(bnd, uni, nw)
			var nl64 := PackedFloat64Array([
				float(nw.x) * float(er.x) + float(nw.y) * float(er.y) + float(nw.z) * float(er.z),
				float(nw.x) * float(eth.x) + float(nw.y) * float(eth.y) + float(nw.z) * float(eth.z),
				float(nw.x) * float(eph.x) + float(nw.y) * float(eph.y) + float(nw.z) * float(eph.z)
			])
			var psi64 := atan2(sqrt(nl64[1] * nl64[1] + nl64[2] * nl64[2]), -nl64[0])
			var chi64 := fposmod(atan2(nl64[1], nl64[2]), TAU)
			var cpu := Kerr.eval_equatorial_grid(grid, psi64, chi64)
			if cpu["captured"] != sh["captured"]:
				false_caps += 1
			elif cpu["captured"]:
				captured += 1
			else:
				escaped += 1
				max_px = maxf(max_px, _angle_between_64(sh["sky_local"], cpu["sky"]) / px_rad)
				var g64 := Kerr.frequency_ratio(u, sp, nl64, v0)
				max_g_rel = maxf(max_g_rel, absf(float(sh["g_shift"]) - g64) / maxf(absf(g64), 1.0e-12))
	return {
		"r_rs": float(tbl["r_rs"]),
		"spin": sp,
		"n_chi": int(tbl["n_chi"]),
		"n_cols": int(tbl["n_cols"]),
		"captured_rays": captured,
		"escaped_rays": escaped,
		"false_captures": false_caps,
		"max_px_err": max_px,
		"max_rad_err": max_px * px_rad,
		"max_doppler_rel_err": max_g_rel,
		"subpixel_pass_0_05px": false_caps == 0 and max_px < 0.05
	}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_load_milky_way_panorama()

	# Orient black hole right in front of the Milky Way Galactic Centre with a 22 deg spin tilt
	# so the glowing Milky Way band wraps dramatically into an asymmetric twisted Einstein ring!
	var hole_dir := SkyFrame.to_world(Vector3(0.95, 0.18, -0.24).normalized()).normalized()
	var spin_axis := SkyFrame.to_world(Vector3(-0.08, 0.36, 0.93).normalized()).normalized()

	var approach_bundles := {}
	var spin_bundles := {}
	var parity_records := []
	var telem_records := []

	# 1. Hero bridge forward viewport captures at a/M = 0.998 across r = 10, 5, 3 r_s
	var hero_cfg := [
		[10.0, 44.0, "bridge_kerr_s0.998_r10.png"],
		[5.0, 74.0, "bridge_kerr_s0.998_r5.png"],
		[3.0, 126.0, "bridge_kerr_s0.998_r3.png"]
	]
	for cfg in hero_cfg:
		var r_rs: float = float(cfg[0])
		var fov: float = float(cfg[1])
		var fname: String = str(cfg[2])
		print("slice-b-capture: baking & rendering %s (a/M=0.998, r=%.1f r_s) ..." % [fname, r_rs])
		var tbl := KerrTableLoader.get_or_bake_preset(r_rs, 0.998, 48, 128)
		var bnd := KerrTableLoader.build_gpu_bundle(tbl, false)
		approach_bundles[r_rs] = bnd
		if absf(r_rs - 5.0) < 1.0e-5:
			spin_bundles[0.998] = bnd
		var uni := KerrTableLoader.uniforms_for_state(bnd, hole_dir, spin_axis)
		var telem := Visit.build_kerr_telemetry(r_rs, 0.998, Visit.KERR_DEFAULT_MASS_MSUN, "hover")
		draw_bridge_kerr_frame(bnd, uni, telem, fov, "%s/%s" % [OUT_DIR, fname])
		parity_records.append(_measure_parity_entry(tbl, bnd, hole_dir, spin_axis))
		telem_records.append({
			"r_rs": r_rs, "spin": 0.998, "mode": "hover",
			"zamo_lapse": telem["zamo_lapse"], "static_clock": telem["static_clock"],
			"orbit_clock_pro": telem["orbit_clock_pro"], "orbit_clock_ret": telem["orbit_clock_ret"],
			"isco_pro_r_rs": telem["isco_pro_r_rs"], "isco_ret_r_rs": telem["isco_ret_r_rs"],
			"isco_pro_below_2rs": telem["isco_pro_below_2rs"],
			"frame_drag_omega": telem["frame_drag_omega"],
			"twist_pro_near_deg": telem["twist_pro_near_deg"], "twist_ret_near_deg": telem["twist_ret_near_deg"],
			"pinch_asymmetry_pct": telem["pinch_asymmetry_pct"],
			"hover_accel_g": telem["hover_accel_g"], "hover_power_w_per_kg": telem["hover_power_w_per_kg"],
			"tidal_stretch_g": telem["tidal_stretch_g"], "tidal_transverse_g": telem["tidal_transverse_g"],
			"tidal_polar_g": telem["tidal_polar_g"]
		})

	# 2. Spin sweep presets at r = 5 r_s (a/M = 0.0, 0.5, 0.9, 0.998) + animated WebP frames
	var tmp_frames := []
	for sp: float in [0.0, 0.5, 0.9]:
		print("slice-b-capture: baking r=5.0 r_s a/M=%.3f ..." % sp)
		var tbl := KerrTableLoader.get_or_bake_preset(5.0, sp, 48, 128)
		var bnd := KerrTableLoader.build_gpu_bundle(tbl, false)
		spin_bundles[sp] = bnd
		parity_records.append(_measure_parity_entry(tbl, bnd, hole_dir, spin_axis))
		var tmp_path := "%s/_spin_tmp_%.3f.png" % [OUT_DIR, sp]
		var uni := KerrTableLoader.uniforms_for_state(bnd, hole_dir, spin_axis)
		var telem := Visit.build_kerr_telemetry(5.0, sp, Visit.KERR_DEFAULT_MASS_MSUN, "hover")
		draw_bridge_kerr_frame(bnd, uni, telem, 74.0, tmp_path)
		tmp_frames.append(tmp_path)

	print("slice-b-capture: rendering 3-panel approach & 4-panel spin sweep ...")
	render_approach_3panel(approach_bundles, hole_dir, spin_axis, "%s/bridge_kerr_approach_3panel.png" % OUT_DIR)
	render_spin_sweep_4panel(spin_bundles, hole_dir, spin_axis, "%s/bridge_kerr_spin_sweep_4panel.png" % OUT_DIR)

	# 3. Assemble animated spin-sweep WebP via img2webp if installed
	var webp_count := 0
	var webp_path := "%s/kerr_spin_sweep_r5.webp" % OUT_DIR
	var img2webp_bin := "/opt/homebrew/bin/img2webp"
	if FileAccess.file_exists(img2webp_bin):
		var f0 := "%s/_spin_tmp_0.000.png" % OUT_DIR
		var f1 := "%s/_spin_tmp_0.500.png" % OUT_DIR
		var f2 := "%s/_spin_tmp_0.900.png" % OUT_DIR
		var f3 := "%s/bridge_kerr_s0.998_r5.png" % OUT_DIR
		var args := PackedStringArray([
			"-loop", "0",
			"-d", "900", "-lossy", "-q", "82", f0,
			"-d", "750", f1,
			"-d", "750", f2,
			"-d", "1100", f3,
			"-d", "750", f2,
			"-d", "750", f1,
			"-o", webp_path
		])
		var out_log := []
		var rc := OS.execute(img2webp_bin, args, out_log, true)
		if rc == 0 and FileAccess.file_exists(webp_path):
			webp_count = 1
			print("slice-b-capture: built animated spin-sweep WebP -> %s" % webp_path)
	for tf: String in tmp_frames:
		DirAccess.remove_absolute(tf)

	# 4. Write shader-vs-CPU sub-pixel parity & telemetry JSON report
	var all_pass := true
	var worst_px := 0.0
	var total_false := 0
	for rec in parity_records:
		worst_px = maxf(worst_px, float(rec["max_px_err"]))
		total_false += int(rec["false_captures"])
		if not bool(rec["subpixel_pass_0_05px"]):
			all_pass = false

	var report := {
		"schema": "r2-kerr-slice-b-preview-v1",
		"relativity_package": "sunholo/relativity@0.14.0",
		"observe_patch": "observe-0.2.1.patch",
		"panorama_source": pano_source,
		"panorama_loaded": pano_loaded,
		"resolution": {"width": W, "height": H},
		"frames": [
			"bridge_kerr_s0.998_r10.png",
			"bridge_kerr_s0.998_r5.png",
			"bridge_kerr_s0.998_r3.png",
			"bridge_kerr_approach_3panel.png",
			"bridge_kerr_spin_sweep_4panel.png"
		],
		"animated_webp": "kerr_spin_sweep_r5.webp" if webp_count == 1 else "",
		"shader_vs_cpu_parity": {
			"budget_px": 0.05,
			"worst_px_err": worst_px,
			"total_false_captures": total_false,
			"all_pass": all_pass,
			"presets": parity_records
		},
		"kerr_visit_telemetry_s0.998": telem_records
	}
	var jf := FileAccess.open("%s/kerr_sky_parity_report.json" % OUT_DIR, FileAccess.WRITE)
	jf.store_string(JSON.stringify(report, "  ") + "\n")
	jf.close()

	var failures := 0 if all_pass else 1
	print("slice-b-kerr-visit-capture: 5 frames, %d webp, %d failures" % [webp_count, failures])
	quit(failures)
