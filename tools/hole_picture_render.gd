extends SceneTree
## The rogue black hole's picture for the loop lab (D-193 corpus; loop-lab §1.7, D-192, D-196):
## what the ship's 10 m telescope records of the hole from where the ship hovers to look,
## deterministic and on the CPU (float64 Kerr, physics/kerr.gd: the R2-KERR mirror of
## sunholo/relativity 0.14.0). No GPU, no window.
##
##   godot --headless --path . --script tools/hole_picture_render.gd -- <out_dir> [size [half_width [view]]]
##   (make hole-picture renders it and adds it to the picture corpus; make hole-model the model view)
##
## Writes <out_dir>/hole_telescope_true.png (size x size, default 512) and
## <out_dir>/hole_telescope_true.json (the physics, the sky source, the checks, the PNG's sha256).
## Prints "hole-picture: 1 frame, <n> checks, 0 failures" last; exits 1 when a check fails.
##
## view "model" (Mark, 2026-12-17: "the black hole picture I see on the desktop is very low res"):
## the ship's model of the same hole, Processed. The same geometry, the same sky, the same frame and
## the same rays, without the telescope's blur, which no telescope at the ship removes: the shadow's
## edge sharp, the photon ring thin, the stars near the shadow drawn out into arcs. Each pixel is the
## mean of the sky over its square: its centre 1/2 and its four corners 1/8 each (quincunx, the
## corners shared with the neighbours, so about two rays a pixel), and where the shadow's edge
## crosses it, the trapezoid rule on a twice finer grid (four more rays), so the edge is the area
## the shadow covers, not a staircase. Writes hole_model_processed.png and .json (mode "Processed",
## camera "model"; default size 1024; 65 minutes on 14 threads, some hours on the default 4). The
## True view is unchanged by it. HOLE_PICTURE_THREADS sets the worker threads (default 4).
##
## What it shows (True, the physics standing order of 2026-10-30: nothing stretched or tinted):
##   the hole    10 solar masses, spin a/M 0.9 (sim/loop/hole.ail: holeMassSun, holeSpin, from
##               solar_departure's ergosphere rogue)
##   where       the observing radius, 1.3618e7 r_s = 2.688 AU (sim/loop/lens.ail holeRadiusM:
##               observe lens.freeFallStartRs, D-196): where the ship hovers for every look and
##               sweep at the hole. The arrival rests beside the hole with no other distance named
##               in the kernel, so the arrival picture is the same view
##   facing      from the Sun's side, along the hole's line to the Sun (hole.ail holeDir, galactic
##               l 191.7, b +7.8): the sky behind the hole is the sky beyond it, the anticentre
##   the spin    its axis across the line of sight (the observer in the hole's equator, where the
##               Penrose throw leaves), pointing to galactic north as far as that is across the line
##               of sight. Canon does not say which way it points
##   the sky     the NOIRLab all-sky panorama with its stars (data/raw/background/noirlab_10k.png,
##               sips from the pinned noirlab_10k.tif, data/sky/SHA256SUMS), as published: lensing
##               moves light and keeps its surface brightness, so each pixel is the panorama's
##               value where its ray came from. The panorama is the sky's mean surface brightness
##               at 0.036 deg; finer than that it has no stars to bend
##   the camera  the 10 m telescope (lens.ail lensApertureM): its diffraction blur is an Airy core,
##               taken as a Gaussian of sigma 0.42 lambda/D at 650, 550 and 450 nm for R, G and B.
##               The frame is 48 GM/c^2 of impact parameter across, 0.36 arcsec at 2.688 AU; the
##               shadow is about 10.4 GM/c^2 (0.079 arcsec), six to seven of the telescope's blur widths (FWHM)
##               across. A wider frame shows more of the bent sky but a smaller shadow; a tighter one
##               only enlarges the blur. The PSF is 5 to 8 pixels (sigma) at 512, so 512 holds all
##               the telescope resolves (the companion shows 512, the terminal 24 cells)
##   frequency   the hovering ship's blueshift of the sky there is 1 + 3.7e-8 and its frame
##               dragging far less: neither changes a pixel, so neither is applied
##
## How: every pixel is one direct trace (Kerr.trace_lens, the package's kerr_trace.traceLens
## Cash-Karp integration; a captured ray is black), at u = 2e6 GM/c^2, the largest observer radius
## the package validates. A far observer's picture depends on its distance D only through its
## angular scale: a ray of impact parameter b gains about M b / D^2 more bending beyond D, 1e-11 rad
## at u = 2e6, so pixels are laid out by impact parameter (b = r sin(psi) / sqrt(1 - 2M/r)) and
## the angular scale is the observing radius's. Rows run on worker threads; each pixel is a pure
## function of its place, so the PNG is the same bytes on every run. The checks (asserted; the
## manifest records them):
##   C1  the zero-spin shadow edge at u = 2e6 is b = 3 sqrt(3) GM/c^2 (relativity-spec §2,
##       Synge; Schwarzschild.B_C)
##   C2  the spinning shadow's equatorial edges match Bardeen's critical curve for an observer at
##       infinity (Kerr.shadow_lambda_eta at the prograde and retrograde photon orbits)
##   C3  the bending at b = 100 GM/c^2 matches the weak-field series to fourth order
##       (4/b + 15 pi/4b^2 + 128/3b^3 + 3465 pi/64b^4)
##   C4  no ray failed to integrate (a ray on the critical curve itself is counted as captured)

const SPIN := 0.9
const MASS_MSUN := 10.0
const R_OBS_RS := 13617733.162809182
const U_TRACE := 2.0e6
const HALF_WIDTH_M := 24.0
const APERTURE_M := 10.0
const PSF_SIGMA_LD := 0.42
const WAVELENGTHS_M := [650.0e-9, 550.0e-9, 450.0e-9]
const HOLE_DIR_GAL := [-0.9702732932387648, -0.2003913026631127, 0.13569473919272979]
const SKY_PNG := "data/raw/background/noirlab_10k.png"
const SKY_TIF_SHA256 := "c2e753702141ddbb913403c4d3f31b0e656453aa5d4343d1952cceac410fe3c9"
const AU_M := 149597870700.0
const ARCSEC_PER_RAD := 206264.80624709636

var half_width := HALF_WIDTH_M
var sky_w := 0
var sky_h := 0
var sky_data := PackedByteArray()
var checks := []
var failures := 0

# The render, shared with the worker threads: read-only inputs, and one result row per task.
var r_size := 0
var r_er := PackedFloat64Array()
var r_ephi := PackedFloat64Array()
var r_z := PackedFloat64Array()
var r_rows := []
var r_mutex := Mutex.new()
var r_failed := 0
var r_critical := 0
var r_captured := 0
var r_done := 0
var r_t0 := 0
# The model view: one sample per pixel corner ((size + 1)^2, row-major), then the refined pixels.
var r_corner := []
var r_refined := 0
var r_rays := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: hole_picture_render.gd -- <out_dir> [size]")
		quit(2)
		return
	var out_dir: String = args[0]
	var view: String = args[3] if args.size() > 3 else "true"
	if view != "true" and view != "model":
		print("hole-picture: view %s is not true or model" % view)
		quit(2)
		return
	var size := int(args[1]) if args.size() > 1 else (1024 if view == "model" else 512)
	if args.size() > 2:
		half_width = float(args[2])
	DirAccess.make_dir_recursive_absolute(out_dir)
	if not _load_sky():
		print("hole-picture: %s missing (make hole-picture fetches noirlab_10k.tif and converts it)" % SKY_PNG)
		quit(1)
		return

	_check_shadow_zero_spin()
	_check_shadow_bardeen()
	_check_weak_field()

	var t0 := Time.get_ticks_msec()
	var basis := _basis()
	if view == "model":
		_finish_model(out_dir, size, basis, t0)
		return
	var lin := _render(basis, size)
	_check("C4", "rays that failed to integrate", float(r_failed), 0.0, 0.0)
	var m_per_px := 2.0 * half_width / float(size)
	var r_obs_m := R_OBS_RS * Kerr.rs_metres(MASS_MSUN)
	var m_metres := 0.5 * Kerr.rs_metres(MASS_MSUN)
	var sigmas := []
	for c in 3:
		var sigma_rad: float = PSF_SIGMA_LD * float(WAVELENGTHS_M[c]) / APERTURE_M
		sigmas.append(sigma_rad * r_obs_m / m_metres / m_per_px)
	_blur(lin, size, sigmas)

	var bytes := PackedByteArray()
	bytes.resize(size * size * 3)
	for i in size * size * 3:
		bytes[i] = int(round(clampf(_lin_to_srgb(lin[i]), 0.0, 1.0) * 255.0))
	var img := Image.create_from_data(size, size, false, Image.FORMAT_RGB8, bytes)
	var png_path := out_dir.path_join("hole_telescope_true.png")
	img.save_png(png_path)
	var sha := FileAccess.get_sha256(png_path)

	var b_c_schw := 3.0 * sqrt(3.0)
	var frame_rad := 2.0 * half_width * m_metres / r_obs_m
	var manifest := {
		"schema": "hole-picture-render/1",
		"tool": "tools/hole_picture_render.gd",
		"size": size,
		"renderer": "CPU float64, one Kerr.trace_lens per pixel (physics/kerr.gd, the sunholo/relativity 0.14.0 kerr_trace mirror)",
		"mode": "True",
		"png": png_path.get_file(),
		"sha256": sha,
		"hole": {"mass_msun": MASS_MSUN, "spin": SPIN, "source": "sim/loop/hole.ail holeMassSun, holeSpin"},
		"observer": {
			"r_rs": R_OBS_RS, "r_au": r_obs_m / AU_M, "r_m": r_obs_m,
			"source": "sim/loop/lens.ail holeRadiusM (observe lens.freeFallStartRs, D-196): the observing radius",
			"frame": "hovering (static): blueshift 1 + %s, not applied (below one pixel value)" % str(1.0 / sqrt(1.0 - 1.0 / R_OBS_RS) - 1.0),
			"facing_galactic": HOLE_DIR_GAL,
			"facing_lb_deg": [rad_to_deg(fposmod(atan2(HOLE_DIR_GAL[1], HOLE_DIR_GAL[0]), TAU)), rad_to_deg(asin(HOLE_DIR_GAL[2]))],
			"facing_note": "from the Sun's side along the hole's line to the Sun (hole.ail holeDir)",
			"spin_axis_galactic": [r_z[0], r_z[1], r_z[2]],
			"spin_axis_note": "across the line of sight, towards galactic north (assumed: canon does not orient it); the observer in the equator; screen up is the spin axis, screen right the hole's direction of rotation"
		},
		"trace": {"u": U_TRACE, "step": Kerr.DEFAULT_STEP, "scaling": "pixels by impact parameter b = r sin(psi) / sqrt(1 - 2M/r)",
			"captured_px": r_captured, "critical_px": r_critical, "failed_px": r_failed},
		"camera": {
			"aperture_m": APERTURE_M, "psf": "Gaussian sigma %.2f lambda/D (the Airy core)" % PSF_SIGMA_LD, "wavelengths_m": WAVELENGTHS_M,
			"psf_sigma_px": sigmas, "frame_gm_c2": 2.0 * half_width, "frame_arcsec": frame_rad * ARCSEC_PER_RAD,
			"pixel_gm_c2": m_per_px,
			"shadow_diameter_arcsec_schwarzschild": 2.0 * b_c_schw * m_metres / r_obs_m * ARCSEC_PER_RAD
		},
		"sky": {"png": SKY_PNG, "from": "data/raw/background/noirlab_10k.tif, sha256 %s (sips -s format png)" % SKY_TIF_SHA256,
			"png_sha256": FileAccess.get_sha256(SKY_PNG),
			"sampling": "bilinear; sRGB decoded to linear light, blurred in linear light, sRGB encoded; no exposure change"},
		"checks": checks,
		"failures": failures
	}
	var jf := FileAccess.open(out_dir.path_join("hole_telescope_true.json"), FileAccess.WRITE)
	jf.store_string(JSON.stringify(manifest, "  ") + "\n")
	jf.close()
	print("hole-picture: %s sha256 %s (%.0f s)" % [png_path, sha, (Time.get_ticks_msec() - t0) / 1000.0])
	print("hole-picture: 1 frame, %d checks, %d failures" % [checks.size(), failures])
	quit(0 if failures == 0 else 1)


func _check(id: String, what: String, got: float, want: float, tol: float) -> void:
	var ok := absf(got - want) <= tol
	if not ok:
		failures += 1
	checks.append({"id": id, "what": what, "got": got, "want": want, "tol": tol, "ok": ok})
	print("hole-picture: %s %s: got %s want %s (tol %s) %s" % [id, what, str(got), str(want), str(tol), "ok" if ok else "FAIL"])


## b of a screen angle psi at u (GM/c^2): b = r sin(psi) / sqrt(1 - 2M/r), and back.
func _b_of_psi(psi: float) -> float:
	return sin(psi) * U_TRACE / sqrt(1.0 - 2.0 / U_TRACE)


func _psi_of_b(b: float) -> float:
	return asin(b * sqrt(1.0 - 2.0 / U_TRACE) / U_TRACE)


func _check_shadow_zero_spin() -> void:
	_check("C1", "zero-spin shadow edge b (GM/c^2)", _b_of_psi(Kerr.boundary_angle(U_TRACE, 0.0, 0.7)), 3.0 * sqrt(3.0), 1.0e-6)


func _check_shadow_bardeen() -> void:
	var lam_pro: float = Kerr.shadow_lambda_eta(2.0 * Kerr.photon_orbit_pro(SPIN), SPIN)["lambda"]
	var lam_ret: float = Kerr.shadow_lambda_eta(2.0 * Kerr.photon_orbit_ret(SPIN), SPIN)["lambda"]
	_check("C2a", "prograde shadow edge b (screen left)", _b_of_psi(Kerr.boundary_angle(U_TRACE, SPIN, PI)), absf(lam_pro), 1.0e-4)
	_check("C2b", "retrograde shadow edge b (screen right)", _b_of_psi(Kerr.boundary_angle(U_TRACE, SPIN, 0.0)), absf(lam_ret), 1.0e-4)


func _check_weak_field() -> void:
	var b := 100.0
	var psi := _psi_of_b(b)
	var ray := Kerr.trace_lens(U_TRACE, 0.0, Kerr.screen_dir(psi, 0.5 * PI))
	var bend: float = Kerr.lens_angles(ray, psi)["bend"] if ray.get("ok", false) else -1.0
	var series := 4.0 / b + 15.0 * PI / (4.0 * b * b) + 128.0 / (3.0 * b * b * b) + 3465.0 * PI / (64.0 * b * b * b * b)
	_check("C3", "bending at b = 100 GM/c^2 (rad)", bend, series, 2.0e-7)


## The camera's frame in galactic coordinates: e_r from the hole towards the ship, z the spin
## axis, e_phi = z x e_r (screen right; screen up is z).
func _basis() -> Dictionary:
	var d := PackedFloat64Array(HOLE_DIR_GAL)
	var dn := sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2])
	d = PackedFloat64Array([d[0] / dn, d[1] / dn, d[2] / dn])
	var er := PackedFloat64Array([-d[0], -d[1], -d[2]])
	var k := d[2]
	var z := PackedFloat64Array([-k * d[0], -k * d[1], 1.0 - k * d[2]])
	var zn := sqrt(z[0] * z[0] + z[1] * z[1] + z[2] * z[2])
	z = PackedFloat64Array([z[0] / zn, z[1] / zn, z[2] / zn])
	var ephi := PackedFloat64Array([z[1] * er[2] - z[2] * er[1], z[2] * er[0] - z[0] * er[2], z[0] * er[1] - z[1] * er[0]])
	return {"er": er, "ephi": ephi, "z": z}


## Linear RGB, size x size x 3, one ray per pixel (the telescope's blur, five pixels and more,
## averages far more than supersampling would).
func _render(basis: Dictionary, size: int) -> PackedFloat32Array:
	r_size = size
	r_er = basis["er"]
	r_ephi = basis["ephi"]
	r_z = basis["z"]
	r_rows = []
	r_rows.resize(size)
	r_t0 = Time.get_ticks_msec()
	var threads := _threads()
	print("hole-picture: tracing %d x %d rays on %d threads ..." % [size, size, threads])
	var id := WorkerThreadPool.add_group_task(_row, size, threads, true)
	WorkerThreadPool.wait_for_group_task_completion(id)
	var lin := PackedFloat32Array()
	lin.resize(size * size * 3)
	for py in size:
		var row: PackedFloat32Array = r_rows[py]
		for i in size * 3:
			lin[py * size * 3 + i] = row[i]
	return lin


func _row(py: int) -> void:
	var size := r_size
	var step := 2.0 * half_width / float(size)
	var row := PackedFloat32Array()
	row.resize(size * 3)
	var failed := 0
	var critical := 0
	var captured := 0
	var y := half_width - (float(py) + 0.5) * step
	for px in size:
		var x := (float(px) + 0.5) * step - half_width
		var psi := _psi_of_b(sqrt(x * x + y * y))
		var chi := atan2(-y, x)
		var ray := Kerr.trace_lens(U_TRACE, SPIN, Kerr.screen_dir(psi, chi))
		if not ray["ok"]:
			match str(ray["error"]):
				"captured": captured += 1
				"critical": critical += 1
				_: failed += 1
			continue
		var ang := Kerr.lens_angles(ray, psi)
		var s := Kerr.sky_from_angles(U_TRACE, SPIN, psi, chi, ang["bend"], ang["twist"])
		var g0 := r_er[0] * s[0] + r_ephi[0] * s[1] + r_z[0] * s[2]
		var g1 := r_er[1] * s[0] + r_ephi[1] * s[1] + r_z[1] * s[2]
		var g2 := r_er[2] * s[0] + r_ephi[2] * s[1] + r_z[2] * s[2]
		var c := _sky(g0, g1, g2)
		row[px * 3] = c.r
		row[px * 3 + 1] = c.g
		row[px * 3 + 2] = c.b
	r_mutex.lock()
	r_rows[py] = row
	r_failed += failed
	r_critical += critical
	r_captured += captured
	r_done += 1
	if r_done % 64 == 0:
		print("hole-picture: %d / %d rows (%.0f s)" % [r_done, size, (Time.get_ticks_msec() - r_t0) / 1000.0])
	r_mutex.unlock()


## ------------------------------------------------------------------ the model view (Processed)

## A corner sample's status, in the Color's alpha: sky, captured (the shadow, black), failed.
const S_SKY := 1.0
const S_DARK := 0.0
const S_FAILED := -1.0


func _finish_model(out_dir: String, size: int, basis: Dictionary, t0: int) -> void:
	var lin := _render_model(basis, size)
	_check("C4", "rays that failed to integrate", float(r_failed), 0.0, 0.0)
	var bytes := PackedByteArray()
	bytes.resize(size * size * 3)
	for i in size * size * 3:
		bytes[i] = int(round(clampf(_lin_to_srgb(lin[i]), 0.0, 1.0) * 255.0))
	var img := Image.create_from_data(size, size, false, Image.FORMAT_RGB8, bytes)
	var png_path := out_dir.path_join("hole_model_processed.png")
	img.save_png(png_path)
	var sha := FileAccess.get_sha256(png_path)
	var m_per_px := 2.0 * half_width / float(size)
	var r_obs_m := R_OBS_RS * Kerr.rs_metres(MASS_MSUN)
	var m_metres := 0.5 * Kerr.rs_metres(MASS_MSUN)
	var frame_rad := 2.0 * half_width * m_metres / r_obs_m
	var blur_px := []
	for c in 3:
		blur_px.append(PSF_SIGMA_LD * float(WAVELENGTHS_M[c]) / APERTURE_M * r_obs_m / m_metres / m_per_px)
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var manifest := {
		"schema": "hole-picture-render/1",
		"tool": "tools/hole_picture_render.gd",
		"size": size,
		"renderer": "CPU float64, Kerr.trace_lens at every pixel corner and centre, and on a twice finer grid where the shadow's edge crosses a pixel (physics/kerr.gd, the sunholo/relativity 0.14.0 kerr_trace mirror)",
		"mode": "Processed",
		"view": "model",
		"png": png_path.get_file(),
		"sha256": sha,
		"hole": {"mass_msun": MASS_MSUN, "spin": SPIN, "source": "sim/loop/hole.ail holeMassSun, holeSpin"},
		"observer": {
			"r_rs": R_OBS_RS, "r_au": r_obs_m / AU_M, "r_m": r_obs_m,
			"source": "sim/loop/lens.ail holeRadiusM (observe lens.freeFallStartRs, D-196): the observing radius",
			"frame": "hovering (static): blueshift 1 + %s, not applied (below one pixel value)" % str(1.0 / sqrt(1.0 - 1.0 / R_OBS_RS) - 1.0),
			"facing_galactic": HOLE_DIR_GAL,
			"facing_lb_deg": [rad_to_deg(fposmod(atan2(HOLE_DIR_GAL[1], HOLE_DIR_GAL[0]), TAU)), rad_to_deg(asin(HOLE_DIR_GAL[2]))],
			"facing_note": "from the Sun's side along the hole's line to the Sun (hole.ail holeDir)",
			"spin_axis_galactic": [r_z[0], r_z[1], r_z[2]],
			"spin_axis_note": "across the line of sight, towards galactic north (assumed: canon does not orient it); the observer in the equator; screen up is the spin axis, screen right the hole's direction of rotation"
		},
		"trace": {"u": U_TRACE, "step": Kerr.DEFAULT_STEP, "scaling": "pixels by impact parameter b = r sin(psi) / sqrt(1 - 2M/r)",
			"rays": r_rays, "refined_px": r_refined, "captured_samples": r_captured, "critical_samples": r_critical, "failed_samples": r_failed,
			"pixel": "the mean over the pixel's square: its 4 corners (shared with its neighbours) 1/8 each and its centre 1/2 (quincunx); where the shadow's edge crosses it (its samples not all sky or all dark), the trapezoid rule on its 3 x 3 grid (corners 1/16, edge midpoints 1/8, centre 1/4)"},
		"camera": {
			"kind": "model", "psf": "none: the ship's model of what is there, not what a telescope records",
			"telescope_blur_not_applied_px": blur_px, "frame_gm_c2": 2.0 * half_width, "frame_arcsec": frame_rad * ARCSEC_PER_RAD,
			"pixel_gm_c2": m_per_px
		},
		"sky": {"png": SKY_PNG, "from": "data/raw/background/noirlab_10k.tif, sha256 %s (sips -s format png)" % SKY_TIF_SHA256,
			"png_sha256": FileAccess.get_sha256(SKY_PNG),
			"sampling": "bilinear; sRGB decoded to linear light, averaged in linear light, sRGB encoded; no exposure change"},
		"render_seconds": secs,
		"checks": checks,
		"failures": failures
	}
	var jf := FileAccess.open(out_dir.path_join("hole_model_processed.json"), FileAccess.WRITE)
	jf.store_string(JSON.stringify(manifest, "  ") + "\n")
	jf.close()
	print("hole-picture: %s sha256 %s (%.0f s, %d rays, %d of %d pixels on the shadow's edge refined)" % [png_path, sha, secs, r_rays, r_refined, size * size])
	print("hole-picture: 1 frame, %d checks, %d failures" % [checks.size(), failures])
	quit(0 if failures == 0 else 1)


## One ray at impact-parameter coordinates (x right, y up, GM/c^2): the sky's linear colour, alpha
## its status. Pure: the same place gives the same colour on any thread.
func _sample(x: float, y: float) -> Color:
	var psi := _psi_of_b(sqrt(x * x + y * y))
	var chi := atan2(-y, x)
	var ray := Kerr.trace_lens(U_TRACE, SPIN, Kerr.screen_dir(psi, chi))
	if not ray["ok"]:
		match str(ray["error"]):
			"captured": return Color(0, 0, 0, S_DARK)
			"critical": return Color(0, 0, 0, S_DARK - 0.5)
			_: return Color(0, 0, 0, S_FAILED)
	var ang := Kerr.lens_angles(ray, psi)
	var s := Kerr.sky_from_angles(U_TRACE, SPIN, psi, chi, ang["bend"], ang["twist"])
	var c := _sky(r_er[0] * s[0] + r_ephi[0] * s[1] + r_z[0] * s[2], r_er[1] * s[0] + r_ephi[1] * s[1] + r_z[1] * s[2], r_er[2] * s[0] + r_ephi[2] * s[1] + r_z[2] * s[2])
	c.a = S_SKY
	return c


func _tally(samples: Array) -> void:
	var failed := 0
	var critical := 0
	var captured := 0
	for c: Color in samples:
		if c.a == S_FAILED:
			failed += 1
		elif c.a == S_DARK - 0.5:
			critical += 1
		elif c.a == S_DARK:
			captured += 1
	r_failed += failed
	r_critical += critical
	r_captured += captured
	r_rays += samples.size()


func _render_model(basis: Dictionary, size: int) -> PackedFloat32Array:
	r_size = size
	r_er = basis["er"]
	r_ephi = basis["ephi"]
	r_z = basis["z"]
	r_corner = []
	r_corner.resize(size + 1)
	r_rows = []
	r_rows.resize(size)
	r_done = 0
	r_t0 = Time.get_ticks_msec()
	var threads := _threads()
	print("hole-picture: model view, tracing %d x %d pixel corners on %d threads ..." % [size + 1, size + 1, threads])
	var id := WorkerThreadPool.add_group_task(_corner_row, size + 1, threads, true)
	WorkerThreadPool.wait_for_group_task_completion(id)
	print("hole-picture: corners done (%.0f s); now the pixel centres, and the shadow's edge finer ..." % [(Time.get_ticks_msec() - r_t0) / 1000.0])
	r_done = 0
	id = WorkerThreadPool.add_group_task(_model_row, size, threads, true)
	WorkerThreadPool.wait_for_group_task_completion(id)
	var lin := PackedFloat32Array()
	lin.resize(size * size * 3)
	for py in size:
		var row: PackedFloat32Array = r_rows[py]
		for i in size * 3:
			lin[py * size * 3 + i] = row[i]
	return lin


func _corner_row(j: int) -> void:
	var size := r_size
	var step := 2.0 * half_width / float(size)
	var y := half_width - float(j) * step
	var row := []
	row.resize(size + 1)
	for i in size + 1:
		row[i] = _sample(float(i) * step - half_width, y)
	r_mutex.lock()
	r_corner[j] = row
	_tally(row)
	r_done += 1
	if r_done % 64 == 0:
		print("hole-picture: corners %d / %d rows (%.0f s)" % [r_done, size + 1, (Time.get_ticks_msec() - r_t0) / 1000.0])
	r_mutex.unlock()


## The shadow's edge crosses the pixel: its samples are not all sky or all dark.
func _mixed(cs: Array, ctr: Color) -> bool:
	for c: Color in cs:
		if c.a != ctr.a:
			return true
	return false


func _model_row(py: int) -> void:
	var size := r_size
	var step := 2.0 * half_width / float(size)
	var top: Array = r_corner[py]
	var bot: Array = r_corner[py + 1]
	var row := PackedFloat32Array()
	row.resize(size * 3)
	var extra := []
	var refined := 0
	var y0 := half_width - float(py) * step
	var h := 0.5 * step
	for px in size:
		var x0 := float(px) * step - half_width
		var cs := [top[px], top[px + 1], bot[px], bot[px + 1]]
		var ctr := _sample(x0 + h, y0 - h)
		extra.append(ctr)
		var out := Color(0, 0, 0)
		if _mixed(cs, ctr):
			refined += 1
			var mids := [_sample(x0 + h, y0), _sample(x0 + h, y0 - step), _sample(x0, y0 - h), _sample(x0 + step, y0 - h)]
			extra.append_array(mids)
			for ch in 3:
				var sc := 0.0
				for c: Color in cs:
					sc += c[ch]
				var sm := 0.0
				for c: Color in mids:
					sm += c[ch]
				out[ch] = sc / 16.0 + sm / 8.0 + ctr[ch] / 4.0
		else:
			for ch in 3:
				var sc := 0.0
				for c: Color in cs:
					sc += c[ch]
				out[ch] = sc / 8.0 + ctr[ch] / 2.0
		row[px * 3] = out.r
		row[px * 3 + 1] = out.g
		row[px * 3 + 2] = out.b
	r_mutex.lock()
	r_rows[py] = row
	_tally(extra)
	r_refined += refined
	r_done += 1
	if r_done % 64 == 0:
		print("hole-picture: pixels %d / %d rows (%.0f s)" % [r_done, size, (Time.get_ticks_msec() - r_t0) / 1000.0])
	r_mutex.unlock()


func _load_sky() -> bool:
	if not FileAccess.file_exists(SKY_PNG):
		return false
	var img := Image.load_from_file(SKY_PNG)
	if img == null or img.is_empty():
		return false
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	sky_w = img.get_width()
	sky_h = img.get_height()
	sky_data = img.get_data()
	return true


## The panorama at a galactic direction, bilinear, in linear light. Its layout is the game's
## (the sky and slice-B shaders): galactic longitude grows to the left from the centre.
func _sky(gx: float, gy: float, gz: float) -> Color:
	var lon := atan2(gy, gx)
	var lat := asin(clampf(gz, -1.0, 1.0))
	var fx := fposmod(0.5 - lon / TAU, 1.0) * float(sky_w) - 0.5
	var fy := clampf((0.5 - lat / PI) * float(sky_h) - 0.5, 0.0, float(sky_h - 1))
	var ix := int(floor(fx))
	var iy := int(floor(fy))
	var tx := fx - float(ix)
	var ty := fy - float(iy)
	var x0 := posmod(ix, sky_w)
	var x1 := posmod(ix + 1, sky_w)
	var y1 := mini(iy + 1, sky_h - 1)
	var out := Color(0, 0, 0)
	for c in 3:
		var a := _srgb_to_lin(sky_data[(iy * sky_w + x0) * 3 + c] / 255.0)
		var b := _srgb_to_lin(sky_data[(iy * sky_w + x1) * 3 + c] / 255.0)
		var d := _srgb_to_lin(sky_data[(y1 * sky_w + x0) * 3 + c] / 255.0)
		var e := _srgb_to_lin(sky_data[(y1 * sky_w + x1) * 3 + c] / 255.0)
		out[c] = lerpf(lerpf(a, b, tx), lerpf(d, e, tx), ty)
	return out


func _srgb_to_lin(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


func _lin_to_srgb(v: float) -> float:
	return v * 12.92 if v <= 0.0031308 else 1.055 * pow(v, 1.0 / 2.4) - 0.055


## Separable Gaussian per channel (sigma in pixels), edges clamped.
func _blur(lin: PackedFloat32Array, size: int, sigmas: Array) -> void:
	for c in 3:
		var sigma: float = sigmas[c]
		var r := int(ceil(3.5 * sigma))
		var w := PackedFloat64Array()
		w.resize(2 * r + 1)
		var tot := 0.0
		for k in range(-r, r + 1):
			w[k + r] = exp(-0.5 * float(k * k) / (sigma * sigma))
			tot += w[k + r]
		for k in 2 * r + 1:
			w[k] /= tot
		var tmp := PackedFloat64Array()
		tmp.resize(size * size)
		for y in size:
			for x in size:
				var acc := 0.0
				for k in range(-r, r + 1):
					acc += w[k + r] * lin[(y * size + clampi(x + k, 0, size - 1)) * 3 + c]
				tmp[y * size + x] = acc
		for y in size:
			for x in size:
				var acc := 0.0
				for k in range(-r, r + 1):
					acc += w[k + r] * tmp[clampi(y + k, 0, size - 1) * size + x]
				lin[(y * size + x) * 3 + c] = acc


## Worker threads: HOLE_PICTURE_THREADS, default 4 (2026-12-17: a render on 14 of the Studio's 16
## cores made the game Mark was playing lag; slower is fine). Each pixel is a pure function of its
## place, so the count changes only the time, never a byte of the PNG.
func _threads() -> int:
	var env := OS.get_environment("HOLE_PICTURE_THREADS")
	var n := int(env) if env.is_valid_int() else 4
	return clampi(n, 1, maxi(1, OS.get_processor_count() - 2))
