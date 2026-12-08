class_name Kerr
extends RefCounted
## Float64 CPU mirror of sunholo/relativity 0.14.0 (`kerr`, `kerr_shadow`, `kerr_geodesic`,
## `kerr_radial`, `kerr_frame`, `kerr_tides`, `kerr_events`, `kerr_sphere`, `kerr_trace`)
## and the R2-KERR K1.2 precision boundary-fixed equatorial lens-table format.
##
## Conventions (package & relativity-spec §3b):
## - c = 1; scalar radii (horizon_r, static_limit_r, photon_orbit_*, isco_*) in r_s = 2GM/c^2.
## - Kerr coordinate u = r / (GM/c^2) = 2 * r_rs; frequencies in c^3/(GM); spin s in [0, 1).
## - Vectors in ZAMO basis (e_r, e_theta, e_phi) use PackedFloat64Array([x, y, z]) to retain
##   full IEEE-754 float64 precision (Godot Vector3 is float32).
## - Screen source direction n_Z points TOWARD the source:
##     n_Z = (-cos(psi), sin(psi)*sin(chi), sin(psi)*cos(chi)).

const CAPTURE_CAPTURED := 0
const CAPTURE_ESCAPED := 1
const CAPTURE_CRITICAL := 2
const CAPTURE_INVALID := 3

const TIDE_ZAMO := 0
const TIDE_HOVER := 1
const TIDE_RADIAL := 2
const TIDE_ORBIT := 3

const GM_SUN_SI := 1.3271244e20 # IAU 2015 nominal GM_sun, m^3/s^2
const C_SI := 299792458.0       # m/s, exact
const G0_SI := 9.80665          # standard gravity, m/s^2
const RS_PER_MSUN_M := 2.0 * GM_SUN_SI / (C_SI * C_SI)
const X_MIN := -18.420680743952367 # ln(1e-8)
const EDGE_EPS := 1.0e-8
const DEFAULT_ALPHA := 40.0
const DEFAULT_STEP := 0.005


# ---------------------------------------------------------------- helpers

static func _dot3(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


static func _norm3(a: PackedFloat64Array) -> PackedFloat64Array:
	var m := sqrt(_dot3(a, a))
	if m == 0.0:
		return PackedFloat64Array([0.0, 0.0, 0.0])
	return PackedFloat64Array([a[0] / m, a[1] / m, a[2] / m])


static func _axpy3(a: PackedFloat64Array, h: float, b: PackedFloat64Array) -> PackedFloat64Array:
	return PackedFloat64Array([a[0] + h * b[0], a[1] + h * b[1], a[2] + h * b[2]])


static func vec_dist(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var dx := a[0] - b[0]
	var dy := a[1] - b[1]
	var dz := a[2] - b[2]
	return sqrt(dx * dx + dy * dy + dz * dz)


static func _expm1(u: float) -> float:
	var y := exp(u)
	if y == 1.0:
		return u
	if y - 1.0 == -1.0:
		return -1.0
	return (y - 1.0) * u / log(y)


static func _tanh(u: float) -> float:
	var a := absf(u)
	var t := 1.0
	if a <= 20.0:
		var e := _expm1(2.0 * a)
		t = e / (e + 2.0)
	return -t if u < 0.0 else t


static func singular_log(t: float) -> float:
	return 0.0 if t > 20.0 else log(_tanh(t))


# ---------------------------------------------------------------- kerr.ail scalars

static func valid_spin(s: float) -> bool:
	return not is_nan(s) and s >= 0.0 and s < 1.0


static func _spin_root(s: float) -> float:
	return sqrt((1.0 - s) * (1.0 + s))


## Outer event horizon in r_s (= u_+ / 2). BPT72 eq 2.1.
static func horizon_r(s: float) -> float:
	return (1.0 + _spin_root(s)) * 0.5


## Inner Cauchy horizon in r_s (= u_- / 2), rationalized against cancellation as s -> 0.
static func horizon_inner_r(s: float) -> float:
	return s * s / (2.0 * (1.0 + _spin_root(s)))


## Ergosphere outer boundary (static limit, g_tt = 0) in r_s. Equator (cos_theta=0): 1.0 r_s.
static func static_limit_r(s: float, cos_theta: float) -> float:
	var x := s * cos_theta
	return (1.0 + sqrt((1.0 - x) * (1.0 + x))) * 0.5


## Horizon angular velocity Omega_H = s / (2 u_+) in c^3 / (GM).
static func horizon_omega(s: float) -> float:
	return s / (4.0 * horizon_r(s))


## Boyer-Lindquist Delta(u) factored at both represented roots (DI-05), in M^2.
static func metric_delta(u: float, s: float) -> float:
	return (u - 2.0 * horizon_r(s)) * (u - 2.0 * horizon_inner_r(s))


static func _sigma_scaled(u: float, cos_theta: float, s: float) -> float:
	var x := s / u
	return 1.0 + x * x * cos_theta * cos_theta


static func _a_scaled(u: float, cos_theta: float, s: float) -> float:
	var x := s / u
	var x2 := x * x
	return (1.0 + x2) * (1.0 + x2) - x2 * (1.0 - 2.0 / u + x2) * (1.0 - cos_theta * cos_theta)


## Frame-dragging angular velocity omega = 2 s u / A in c^3 / (GM).
static func frame_drag_omega(u: float, cos_theta: float, s: float) -> float:
	if s == 0.0:
		return 0.0
	return 2.0 * (s / u) / u / u / _a_scaled(u, cos_theta, s)


## ZAMO 3+1 lapse dtau/dt = sqrt(Delta Sigma / A).
static func zamo_clock_rate(u: float, cos_theta: float, s: float) -> float:
	if s == 0.0:
		return sqrt(1.0 - 1.0 / (u * 0.5))
	return sqrt((1.0 - 2.0 * horizon_r(s) / u) * (1.0 - 2.0 * horizon_inner_r(s) / u)
		* _sigma_scaled(u, cos_theta, s) / _a_scaled(u, cos_theta, s))


## Static observer clock rate dtau/dt = sqrt(1 - 2u/Sigma) outside static limit.
## Exact dispatch at s == 0 or equator (cos_theta == 0) per V34.
static func static_clock_rate_kerr(u: float, cos_theta: float, s: float) -> float:
	if s == 0.0 or cos_theta == 0.0:
		var r_rs := u * 0.5
		if r_rs <= 1.0:
			return 0.0 if r_rs == 1.0 else NAN
		return sqrt(1.0 - 1.0 / r_rs)
	var v := 1.0 - 2.0 / u / _sigma_scaled(u, cos_theta, s)
	return 0.0 if v == 0.0 else (sqrt(v) if v > 0.0 else NAN)


## Prograde / retrograde equatorial photon orbit radii in r_s (BPT72 eq 2.18).
static func photon_orbit_pro(s: float) -> float:
	if s == 0.0:
		return Schwarzschild.PHOTON_SPHERE
	return 1.0 + cos((2.0 / 3.0) * acos(-s))


static func photon_orbit_ret(s: float) -> float:
	if s == 0.0:
		return Schwarzschild.PHOTON_SPHERE
	return 1.0 + cos((2.0 / 3.0) * acos(s))


static func _isco_small(s: float, k: float) -> float:
	var x := sqrt(6.0)
	for _i in 4:
		x -= (x * x * x * x - 6.0 * x * x + 8.0 * k * s * x - 3.0 * s * s) / (4.0 * x * x * x - 12.0 * x + 8.0 * k * s)
	return x * x * 0.5


static func _isco_radius(s: float, k: float) -> float:
	if s < 0.01:
		return _isco_small(s, k)
	var q := 1.0 - s
	var z1 := 1.0 + pow(q * (1.0 + s), 1.0 / 3.0) * (pow(1.0 + s, 1.0 / 3.0) + pow(q, 1.0 / 3.0))
	var z2 := sqrt(3.0 * s * s + z1 * z1)
	var d := (3.0 - z1) * (3.0 + z1 + 2.0 * z2)
	return (3.0 + z2 - k * sqrt(maxf(d, 0.0))) * 0.5


## Prograde / retrograde ISCO radii in r_s (BPT72 eq 2.21).
static func isco_pro(s: float) -> float:
	return 3.0 if s == 0.0 else _isco_radius(s, 1.0)


static func isco_ret(s: float) -> float:
	return 3.0 if s == 0.0 else _isco_radius(s, -1.0)


## Circular equatorial orbit angular velocity Omega = k / (u^(3/2) + k s) in c^3 / (GM).
static func orbit_omega_kerr(u: float, s: float, k: float) -> float:
	if s == 0.0:
		var r_rs := u * 0.5
		return k * sqrt(1.0 / (2.0 * r_rs * r_rs * r_rs)) * 0.5
	return k / (u * sqrt(u) + k * s)


## Circular equatorial orbit clock rate dtau/dt (BPT72 eq 2.13).
static func orbit_clock_rate_kerr(u: float, s: float, k: float) -> float:
	if s == 0.0:
		return sqrt(1.0 - 1.5 / (u * 0.5))
	var x := k * (s / u) / sqrt(u)
	return sqrt(1.0 - 3.0 / u + 2.0 * x) / (1.0 + x)


## Signed ZAMO local velocity of a circular equatorial orbit (BPT72 eq 3.10).
static func orbit_local_speed_kerr(u: float, s: float, k: float) -> float:
	if s == 0.0:
		var r_rs := u * 0.5
		return k * sqrt(1.0 / (2.0 * (r_rs - 1.0)))
	return (orbit_omega_kerr(u, s, k) - frame_drag_omega(u, 0.0, s)) * u * sqrt(_a_scaled(u, 0.0, s)) / zamo_clock_rate(u, 0.0, s)


# ---------------------------------------------------------------- kerr_shadow.ail

## Bardeen 1973 critical curve constants (lambda, eta) at spherical photon orbit u in (1, 4].
static func shadow_lambda_eta(u: float, s: float) -> Dictionary:
	var lam := (-u * u * u + 3.0 * u * u - s * s * u - s * s) / (s * (u - 1.0))
	var eta := u * u * u * (4.0 * s * s - u * (u - 3.0) * (u - 3.0)) / (s * s * (u - 1.0) * (u - 1.0))
	return {"lambda": lam, "eta": eta}


## Screen impact coordinates (alpha, beta^2) for an observer at infinity, inclination cos_theta.
static func shadow_alpha_beta(u: float, s: float, cos_theta: float) -> Dictionary:
	var p := shadow_lambda_eta(u, s)
	var sin2 := (1.0 - cos_theta) * (1.0 + cos_theta)
	return {
		"alpha": -p["lambda"] / sqrt(sin2),
		"beta2": p["eta"] + s * s * cos_theta * cos_theta - p["lambda"] * p["lambda"] * cos_theta * cos_theta / sin2
	}


## Nonsingular zero-spin shadow circle at infinity (radius 3*sqrt(3) M).
static func shadow_circle(angle: float) -> Dictionary:
	var radius := 3.0 * sqrt(3.0)
	var beta := radius * sin(angle)
	return {"alpha": -radius * cos(angle), "beta2": beta * beta}


## RK-16 normative uniform-u discrete mean diagnostic on upper equatorial critical arc.
static func shadow_mean(s: float, n: int) -> float:
	var lo := 2.0 * photon_orbit_pro(s)
	var hi := 2.0 * photon_orbit_ret(s)
	var acc := 0.0
	for i in n:
		var u := hi if i == n - 1 else lo + (hi - lo) * float(i) / float(n - 1)
		var p := shadow_lambda_eta(u, s)
		acc += sqrt(p["lambda"] * p["lambda"] + p["eta"])
	return acc / float(n)


# ---------------------------------------------------------------- kerr_radial.ail & kerr_geodesic.ail

static func _two_sum(a: float, b: float) -> PackedFloat64Array:
	var s := a + b
	var v := s - a
	return PackedFloat64Array([s, (a - (s - v)) + (b - v)])


static func _two_prod(a: float, b: float) -> PackedFloat64Array:
	var p := a * b
	var ca := 134217729.0 * a
	var cb := 134217729.0 * b
	var ah := ca - (ca - a)
	var al := a - ah
	var bh := cb - (cb - b)
	var bl := b - bh
	return PackedFloat64Array([p, ((ah * bh - p) + ah * bl + al * bh) + al * bl])


static func _dd_add(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	var p := _two_sum(a[0], b[0])
	return _two_sum(p[0], p[1] + a[1] + b[1])


static func _dd_sub(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	return _dd_add(a, PackedFloat64Array([-b[0], -b[1]]))


static func _dd_mul(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	var p := _two_prod(a[0], b[0])
	return _two_sum(p[0], p[1] + a[0] * b[1] + a[1] * b[0] + a[1] * b[1])


## Double-double radial potential R(u) near double roots (kerr_radial.ail).
static func radial_potential_accurate(u: float, l: float, e: float, s: float) -> float:
	var ud := PackedFloat64Array([u, 0.0])
	var sd := PackedFloat64Array([s, 0.0])
	var ld := PackedFloat64Array([l, 0.0])
	var u2 := _dd_mul(ud, ud)
	var s2 := _dd_mul(sd, sd)
	var p := _dd_sub(_dd_add(u2, s2), _dd_mul(sd, ld))
	var delta := _dd_add(_dd_sub(u2, _dd_mul(PackedFloat64Array([2.0, 0.0]), ud)), s2)
	var q := _dd_sub(ld, sd)
	var r := _dd_sub(_dd_mul(p, p), _dd_mul(delta, _dd_add(PackedFloat64Array([e, 0.0]), _dd_mul(q, q))))
	return r[0] + r[1]


static func _r_scale(u: float, l: float, e: float, s: float) -> float:
	return u * u * (u * u + absf(s * s - l * l - e)) + 2.0 * (e + (l - s) * (l - s)) * u + s * s * e + 1.0


static func radial_potential(u: float, l: float, e: float, s: float) -> float:
	var a := s * s - l * l - e
	var b := 2.0 * (e + (l - s) * (l - s))
	var r := u * u * (u * u + a) + b * u - s * s * e
	if absf(r) < 1.0e-8 * _r_scale(u, l, e, s):
		return radial_potential_accurate(u, l, e, s)
	return r


static func radial_minimum(l: float, e: float, s: float) -> float:
	var a := s * s - l * l - e
	var b := 2.0 * (e + (l - s) * (l - s))
	if a >= 0.0:
		return 0.0
	var t := sqrt(-a / 6.0)
	var top := 8.0 * t * t * t
	if b >= top:
		return 0.0
	return 2.0 * t * cos(acos(-b / top) / 3.0)


## Analytic past-directed capture classifier (kerr_geodesic.ail).
static func classify_capture(u: float, l: float, e: float, s: float, outward: bool) -> int:
	if not (valid_spin(s) and u > 2.0 * horizon_r(s) and u <= 2000000.0
		and absf(l) <= 1.0e50 and e >= 0.0 and e <= 1.0e100):
		return CAPTURE_INVALID
	if radial_potential(u, l, e, s) < -1.0e-13 * _r_scale(u, l, e, s):
		return CAPTURE_INVALID
	var m := radial_minimum(l, e, s)
	var h := 2.0 * horizon_r(s)
	if m <= h:
		return CAPTURE_ESCAPED if outward else CAPTURE_CAPTURED
	var v := radial_potential(m, l, e, s)
	var tol := 1.0e-13 * _r_scale(m, l, e, s)
	if v > tol:
		return CAPTURE_ESCAPED if outward else CAPTURE_CAPTURED
	if v < -tol:
		return CAPTURE_ESCAPED if u > m else CAPTURE_CAPTURED
	if absf(u - m) < 1.0e-12 * m:
		return CAPTURE_CRITICAL
	if u > m:
		return CAPTURE_ESCAPED if outward else CAPTURE_CRITICAL
	return CAPTURE_CRITICAL if outward else CAPTURE_CAPTURED


## Simple outer turning radius by 70 bisections (kerr_events.ail); returns 0.0 if none.
static func outer_turning_radius(u: float, l: float, e: float, s: float) -> float:
	var m := radial_minimum(l, e, s)
	if m <= 0.0 or m >= u or radial_potential(m, l, e, s) >= 0.0:
		return 0.0
	var lo := m
	var hi := u
	for _i in 70:
		var mid := 0.5 * (lo + hi)
		if radial_potential(mid, l, e, s) > 0.0:
			hi = mid
		else:
			lo = mid
	return 0.5 * (lo + hi)


# ---------------------------------------------------------------- kerr_frame.ail

## Equatorial ZAMO metric frame quantities (lapse N, omega, h = sqrt(g_phiphi)).
static func metric_frame(u: float, s: float) -> Dictionary:
	return {
		"lapse": zamo_clock_rate(u, 0.0, s),
		"omega": frame_drag_omega(u, 0.0, s),
		"h": sqrt(u * u + s * s + 2.0 * s * s / u)
	}


static func static_velocity(u: float, s: float) -> PackedFloat64Array:
	var f := metric_frame(u, s)
	return PackedFloat64Array([0.0, 0.0, -f["omega"] * f["h"] / f["lapse"]])


static func radial_velocity(u: float, s: float, b: float) -> PackedFloat64Array:
	var v := static_velocity(u, s)
	return PackedFloat64Array([b * sqrt((1.0 - v[2]) * (1.0 + v[2])), 0.0, v[2]])


static func circular_velocity(u: float, s: float, k: float) -> PackedFloat64Array:
	return PackedFloat64Array([0.0, 0.0, orbit_local_speed_kerr(u, s, k)])


static func gamma_velocity(v: PackedFloat64Array) -> float:
	var b := sqrt(_dot3(v, v))
	return 1.0 / sqrt((1.0 - b) * (1.0 + b))


## Precision-safe 1 - |v| complement via gamma (no catastrophic cancellation near c).
static func one_minus_beta_velocity(v: PackedFloat64Array) -> float:
	var b := sqrt(_dot3(v, v))
	var g := gamma_velocity(v)
	return 1.0 / (g * g * (1.0 + b))


## Schwarzschild radius r_s = 2 G M / c^2 in metres for a given mass in solar masses.
static func rs_metres(mass_msun: float) -> float:
	return mass_msun * RS_PER_MSUN_M


## Equatorial frame-dragging angular velocity omega in SI rad/s.
static func frame_drag_rad_s(r_rs: float, mass_msun: float, s: float) -> float:
	var u := 2.0 * r_rs
	var m_time_s := (mass_msun * GM_SUN_SI) / (C_SI * C_SI * C_SI)
	return frame_drag_omega(u, 0.0, s) / m_time_s


## Exact equatorial static hover proper acceleration |a| in m/s^2:
## |a| = sqrt(g^{rr}) * (1/2) d/dr ln(-g_tt) = 2 * sqrt(Delta(u)) / (u^2 * (u - 2)) in c^2 / r_s.
## Reduces bit-identically to Schwarzschild 1 / (2 r^2 sqrt(1 - 1/r)) at s = 0.
static func hover_accel_si(r_rs: float, mass_msun: float, s: float) -> float:
	var rs := rs_metres(mass_msun)
	if s == 0.0:
		return (C_SI * C_SI / rs) / (2.0 * r_rs * r_rs * sqrt(1.0 - 1.0 / r_rs))
	var u := 2.0 * r_rs
	return (C_SI * C_SI / rs) * (2.0 * sqrt(metric_delta(u, s)) / (u * u * (u - 2.0)))


## Photon-drive hover power per kg of effective bubble mass (W/kg): a_hover * c.
static func hover_power_per_kg(r_rs: float, mass_msun: float, s: float) -> float:
	return hover_accel_si(r_rs, mass_msun, s) * C_SI


## Single pure Lorentz boost of source direction n by velocity v with explicit gamma g.
## Inverse aberration (ship -> ZAMO) calls boost_source(n_ship, -v_Z, g_Z).
static func boost_source(n: PackedFloat64Array, v: PackedFloat64Array, g: float) -> PackedFloat64Array:
	var b := sqrt(_dot3(v, v))
	if b == 0.0:
		return PackedFloat64Array([n[0], n[1], n[2]])
	var d := _dot3(n, v)
	var c := d / b
	var complement := ((1.0 / g) / g) / (1.0 + b)
	var den := g * (complement + b * (1.0 + c) if c < 0.0 else 1.0 + d)
	var f := g * (g / (g + 1.0)) * d + g
	return PackedFloat64Array([(n[0] + f * v[0]) / den, (n[1] + f * v[1]) / den, (n[2] + f * v[2]) / den])


## Carter impact constants (lambda, eta, energy) for a ZAMO source direction n.
static func source_constants(u: float, s: float, n: PackedFloat64Array) -> Dictionary:
	var f := metric_frame(u, s)
	var energy: float = f["lapse"] - f["omega"] * f["h"] * n[2]
	var ny_e := u * n[1] / energy
	return {
		"lambda": (-f["h"] * n[2]) / energy,
		"eta": ny_e * ny_e,
		"energy": energy
	}


## Exact ray-dependent total frequency shift g_total = g_Z * D_SR (kerr_frame.ail).
static func frequency_ratio(u: float, s: float, n: PackedFloat64Array, v: PackedFloat64Array) -> float:
	var f := metric_frame(u, s)
	var c := source_constants(u, s, n)
	return gamma_velocity(v) * (1.0 + _dot3(v, n)) * (1.0 - f["omega"] * c["lambda"]) / f["lapse"]


# ---------------------------------------------------------------- kerr_tides.ail

static func _boost_row(v: PackedFloat64Array, g: float, i: int) -> PackedFloat64Array:
	if i == 0:
		return PackedFloat64Array([g, g * v[0], g * v[1], g * v[2]])
	var vi := v[i - 1]
	var fac := g * g / (g + 1.0)
	return PackedFloat64Array([
		g * vi,
		(1.0 if i == 1 else 0.0) + fac * vi * v[0],
		(1.0 if i == 2 else 0.0) + fac * vi * v[1],
		(1.0 if i == 3 else 0.0) + fac * vi * v[2]
	])


static func _carter_transform(a: PackedFloat64Array, vc: float, gc: float) -> PackedFloat64Array:
	return PackedFloat64Array([gc * (a[0] - vc * a[3]), a[1], a[2], gc * (a[3] - vc * a[0])])


static func _wedge(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	return PackedFloat64Array([
		a[0] * b[1] - a[1] * b[0], # tr
		a[0] * b[2] - a[2] * b[0], # tq
		a[0] * b[3] - a[3] * b[0], # tp
		a[1] * b[2] - a[2] * b[1], # rq
		a[2] * b[3] - a[3] * b[2], # qp
		a[3] * b[1] - a[1] * b[3]  # pr
	])


static func _electric_weyl(a: PackedFloat64Array, b: PackedFloat64Array, obs: PackedFloat64Array, q: float) -> float:
	var x := _wedge(a, obs)
	var y := _wedge(b, obs)
	return q * (-2.0 * (x[0] * y[0] - x[4] * y[4]) + (x[1] * y[1] - x[5] * y[5]) + (x[2] * y[2] - x[3] * y[3]))


## Full equatorial Weyl tidal tensor E_ij = C_{i a j b} U^a U^b in c^2 / r_s^2 (4 / M^2).
static func tidal_tensor(u: float, s: float, v: PackedFloat64Array) -> Dictionary:
	var vc := s * sqrt(metric_delta(u, s)) / (u * u + s * s)
	var gc := 1.0 / sqrt((1.0 - vc) * (1.0 + vc))
	var g := gamma_velocity(v)
	var obs := _carter_transform(_boost_row(v, g, 0), vc, gc)
	var r := _carter_transform(_boost_row(v, g, 1), vc, gc)
	var t := _carter_transform(_boost_row(v, g, 2), vc, gc)
	var p := _carter_transform(_boost_row(v, g, 3), vc, gc)
	var q := 4.0 / (u * u * u)
	return {
		"rr": _electric_weyl(r, r, obs, q),
		"rt": _electric_weyl(r, t, obs, q),
		"rp": _electric_weyl(r, p, obs, q),
		"tt": _electric_weyl(t, t, obs, q),
		"tp": _electric_weyl(t, p, obs, q),
		"pp": _electric_weyl(p, p, obs, q)
	}


## Ship-frame tidal stretch/transverse/polar readouts in c^2 / r_s^2 (exact s=0 legacy dispatch).
static func tidal_readout(u: float, s: float, mode: int, param: float = 0.0) -> Dictionary:
	if s == 0.0:
		var r_rs := u * 0.5
		var t_rad := 1.0 / (r_rs * r_rs * r_rs)
		var t_tr := 0.5 / (r_rs * r_rs * r_rs)
		var stretch := t_rad * (1.0 + 3.0 / (2.0 * r_rs - 3.0)) if mode == TIDE_ORBIT else t_rad
		return {"stretch": stretch, "transverse": t_tr, "polar": stretch - t_tr}
	var v: PackedFloat64Array
	if mode == TIDE_ZAMO:
		v = PackedFloat64Array([0.0, 0.0, 0.0])
	elif mode == TIDE_HOVER:
		v = static_velocity(u, s)
	elif mode == TIDE_RADIAL:
		v = radial_velocity(u, s, param)
	else:
		v = circular_velocity(u, s, param)
	var t := tidal_tensor(u, s, v)
	var d := sqrt((t["rr"] - t["pp"]) * (t["rr"] - t["pp"]) + 4.0 * t["rp"] * t["rp"])
	return {
		"stretch": (d - t["rr"] - t["pp"]) * 0.5,
		"transverse": (d + t["rr"] + t["pp"]) * 0.5,
		"polar": t["tt"]
	}


## Full equatorial Weyl tidal accelerations across a bubble radius (default 100 m) in standard g.
static func tidal_readout_g(r_rs: float, mass_msun: float, s: float, mode: int,
		bubble_radius_m: float = 100.0, param: float = 0.0) -> Dictionary:
	var u := 2.0 * r_rs
	var t := tidal_readout(u, s, mode, param)
	var rs := rs_metres(mass_msun)
	var scale := (C_SI * C_SI) / (rs * rs) * bubble_radius_m / G0_SI
	return {
		"stretch_g": float(t["stretch"]) * scale,
		"transverse_g": float(t["transverse"]) * scale,
		"polar_g": float(t["polar"]) * scale,
		"stretch_rs": float(t["stretch"]),
		"transverse_rs": float(t["transverse"]),
		"polar_rs": float(t["polar"])
	}


# ---------------------------------------------------------------- kerr_trace.ail Cash-Karp 5(4)

static func screen_dir(psi: float, chi: float) -> PackedFloat64Array:
	var sc := sin(chi)
	var s_chi := 0.0 if absf(sc) < 1.0e-15 else sc
	return PackedFloat64Array([-cos(psi), sin(psi) * s_chi, sin(psi) * cos(chi)])


static func is_captured(u: float, s: float, psi: float, chi: float) -> bool:
	var n := screen_dir(psi, chi)
	var c := source_constants(u, s, n)
	return classify_capture(u, c["lambda"], c["eta"], s, n[0] >= 0.0) != CAPTURE_ESCAPED


## Exact equatorial shadow boundary angle psi_b(u, s, chi) via 60 analytic capture bisections.
static func boundary_angle(u: float, s: float, chi: float) -> float:
	var lo := 0.0
	var hi := PI
	for _i in 60:
		var mid := 0.5 * (lo + hi)
		if is_captured(u, s, mid, chi):
			lo = mid
		else:
			hi = mid
	return hi


static func _trace_rates(y: PackedFloat64Array, u0: float, s: float, l: float, e: float,
		rt: float, b_const: float) -> PackedFloat64Array:
	# y = [x, mx, my, mz, vx, vy, vz, drag, time, phase, node] (11 floats)
	var yx := y[0]
	if (rt > 0.0 and absf(yx) >= 1.0) or (rt == 0.0 and yx <= 0.0):
		return PackedFloat64Array()
	var u := rt / ((1.0 - yx) * (1.0 + yx)) if rt > 0.0 else u0 / yx
	var t := (1.0 - yx) * (1.0 + yx)
	var aa := s * s - l * l - e
	var bb := 2.0 * (e + (l - s) * (l - s))
	var q: float
	if rt > 0.0:
		var inv_r2 := 1.0 / (rt * rt)
		q = 1.0 + t + (1.0 + aa * inv_r2) * t * t + (1.0 + aa * inv_r2 + bb * inv_r2 / rt) * t * t * t
	else:
		q = radial_potential(u, l, e, s) / u / u / u / u
	if q < 0.0:
		return PackedFloat64Array()
	var de := u * u - 2.0 * u + s * s
	var p := u * u + s * s - s * l
	var mx := y[1]
	var my := y[2]
	var mz := y[3]
	var vx := y[4]
	var vy := y[5]
	var vz := y[6]
	var sn2 := mx * mx + my * my
	var sb := s / u0
	var lb := l / u0
	var k_norm := lb * lb + (e / u0) / u0
	var sf := -k_norm - 2.0 * sb * sb * mz * mz
	var drag := (-s * (2.0 * u - s * l) / de) / u0
	var c0 := sqrt(b_const + sb * sb)
	var phase := absf(lb) if e == 0.0 else sqrt(b_const + sb * sb * mz * mz)
	var node := drag - (0.0 if e == 0.0 else lb * sb * sb / (c0 * (c0 + phase)))
	var dx := (rt / (2.0 * u0)) * sqrt(q) if rt > 0.0 else -sqrt(q)
	var dtime := (-(u * u + s * s) * p / de - s * (l - s * sn2)) / u0
	return PackedFloat64Array([
		dx,
		vx, vy, vz,
		sf * mx, sf * my, (sf + sb * sb) * mz,
		drag, dtime, phase, node
	])


static func _state_add(y: PackedFloat64Array, h: float, k: PackedFloat64Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(11)
	for i in 11:
		out[i] = y[i] + h * k[i]
	return out


static func _state_err(a: PackedFloat64Array, b: PackedFloat64Array, k_norm: float) -> float:
	var dmx := a[1] - b[1]
	var dmy := a[2] - b[2]
	var dmz := a[3] - b[3]
	var dvx := a[4] - b[4]
	var dvy := a[5] - b[5]
	var dvz := a[6] - b[6]
	return (absf(a[0] - b[0])
		+ sqrt(dmx * dmx + dmy * dmy + dmz * dmz)
		+ sqrt((dvx * dvx + dvy * dvy + dvz * dvz) / (1.0 + k_norm))
		+ absf(a[7] - b[7]) / (1.0 + absf(a[7]))
		+ absf(a[9] - b[9]) / (1.0 + absf(a[9]))
		+ absf(a[10] - b[10]) / (1.0 + absf(a[10])))


## Mirror of sunholo/relativity kerr_trace.traceLens (compact regular radial + sphere Cash-Karp 5(4)).
static func trace_lens(u: float, s: float, n: PackedFloat64Array, step: float = DEFAULT_STEP) -> Dictionary:
	var norm := _dot3(n, n)
	if not (u >= 4.0 and u <= 2000000.0 and s >= 0.0 and s <= 0.998 and step > 0.0 and step <= 0.02 and absf(norm - 1.0) < 1.0e-12):
		return {"ok": false, "error": "invalid_ray"}
	var c := source_constants(u, s, n)
	var l: float = c["lambda"]
	var e: float = c["eta"]
	var cap := classify_capture(u, l, e, s, n[0] >= 0.0)
	if cap != CAPTURE_ESCAPED:
		return {"ok": false, "error": "captured" if cap == CAPTURE_CAPTURED else ("critical" if cap == CAPTURE_CRITICAL else "invalid_ray")}
	var rt := u if n[0] == 0.0 else outer_turning_radius(u, l, e, s)
	var sb := s / u
	var lb := l / u
	var eb := (e / u) / u
	var aa := lb * lb + eb - sb * sb
	var disc := sqrt(aa * aa + 4.0 * sb * sb * eb)
	var b_const := 0.0 if e == 0.0 else ((aa + disc) * 0.5 if aa >= 0.0 else 2.0 * sb * sb * eb / (disc - aa))
	var ci := (-1.0 if lb > 0.0 else (1.0 if lb < 0.0 else 0.0)) if e == 0.0 else -lb / sqrt(b_const + sb * sb)
	var amp := 0.0 if e == 0.0 else sqrt(eb / b_const) * (-1.0 if n[1] > 0.0 else 1.0)
	var x0 := ((-1.0 if n[0] < 0.0 else 1.0) * sqrt(1.0 - rt / u)) if rt > 0.0 else 1.0
	var y := PackedFloat64Array([x0, 1.0, 0.0, 0.0, 0.0, -lb, -n[1] / c["energy"], 0.0, 0.0, 0.0, 0.0])
	var far := maxf(u * 1000.0, 100000.0)
	var xf := sqrt(1.0 - rt / far) if rt > 0.0 else u / far
	var k_norm := lb * lb + eb
	var k_tot := k_norm + sb * sb
	var h := 0.02
	var cap_h := 20.0 * step / sqrt(maxf(k_tot, 1.0e-12))
	var tol := maxf(2.0e-14, 1.0e-13 * pow(step / 0.005, 5.0))
	var steps := 0
	var turns := 0
	var pole_acc := 0.0
	while steps < 20000:
		if absf(y[0] - xf) < 1.0e-15 or (rt > 0.0 and y[0] >= xf) or (rt == 0.0 and y[0] <= xf):
			break
		var d0 := _trace_rates(y, u, s, l, e, rt, b_const)
		if d0.is_empty():
			return {"ok": false, "error": "rate_fail"}
		var h_try := minf(minf(h, cap_h), absf((xf - y[0]) / d0[0]))
		var accepted := false
		var y_next := PackedFloat64Array()
		for _retry in 40:
			var k1 := d0
			var k2 := _trace_rates(_state_add(y, h_try * 0.2, k1), u, s, l, e, rt, b_const)
			if k2.is_empty():
				h_try *= 0.5
				continue
			var y3 := PackedFloat64Array()
			y3.resize(11)
			for j in 11:
				y3[j] = y[j] + h_try * (0.075 * k1[j] + 0.225 * k2[j])
			var k3 := _trace_rates(y3, u, s, l, e, rt, b_const)
			if k3.is_empty():
				h_try *= 0.5
				continue
			var y4 := PackedFloat64Array()
			y4.resize(11)
			for j in 11:
				y4[j] = y[j] + h_try * (0.3 * k1[j] - 0.9 * k2[j] + 1.2 * k3[j])
			var k4 := _trace_rates(y4, u, s, l, e, rt, b_const)
			if k4.is_empty():
				h_try *= 0.5
				continue
			var y5 := PackedFloat64Array()
			y5.resize(11)
			for j in 11:
				y5[j] = y[j] + h_try * ((-11.0 / 54.0) * k1[j] + 2.5 * k2[j] + (-70.0 / 27.0) * k3[j] + (35.0 / 27.0) * k4[j])
			var k5 := _trace_rates(y5, u, s, l, e, rt, b_const)
			if k5.is_empty():
				h_try *= 0.5
				continue
			var y6 := PackedFloat64Array()
			y6.resize(11)
			for j in 11:
				y6[j] = y[j] + h_try * ((1631.0 / 55296.0) * k1[j] + (175.0 / 512.0) * k2[j] + (575.0 / 13824.0) * k3[j] + (44275.0 / 110592.0) * k4[j] + (253.0 / 4096.0) * k5[j])
			var k6 := _trace_rates(y6, u, s, l, e, rt, b_const)
			if k6.is_empty():
				h_try *= 0.5
				continue
			var y_hi := PackedFloat64Array()
			var y_lo := PackedFloat64Array()
			y_hi.resize(11)
			y_lo.resize(11)
			for j in 11:
				y_hi[j] = y[j] + h_try * ((37.0 / 378.0) * k1[j] + (250.0 / 621.0) * k3[j] + (125.0 / 594.0) * k4[j] + (512.0 / 1771.0) * k6[j])
				y_lo[j] = y[j] + h_try * ((2825.0 / 27648.0) * k1[j] + (18575.0 / 48384.0) * k3[j] + (13525.0 / 55296.0) * k4[j] + (277.0 / 14336.0) * k5[j] + 0.25 * k6[j])
			var err := _state_err(y_hi, y_lo, k_norm)
			if err > tol:
				h_try *= maxf(0.2, 0.9 * pow(tol / err, 0.2))
				continue
			y_next = y_hi
			h = h_try * (4.0 if err == 0.0 else minf(4.0, maxf(0.2, 0.9 * pow(tol / err, 0.2))))
			accepted = true
			break
		if not accepted:
			return {"ok": false, "error": "step_refinement"}
		var cross := y[1] * y_next[2] - y[2] * y_next[1]
		var along := y[1] * y_next[1] + y[2] * y_next[2]
		var pa := atan2(absf(cross), along)
		pole_acc += -pa if l > 0.0 else pa
		if y[0] < 0.0 and y_next[0] >= 0.0 and rt > 0.0:
			turns += 1
		if y[6] * y_next[6] < 0.0:
			turns += 1
		y = y_next
		steps += 1
	if steps >= 20000:
		return {"ok": false, "error": "solver_steps"}
	var u_end := rt / ((1.0 - y[0]) * (1.0 + y[0])) if rt > 0.0 else u / y[0]
	var rp := radial_potential(u_end, l, e, s)
	var tail := u * u_end / sqrt(rp)
	var d_end := _trace_rates(y, u, s, l, e, rt, b_const)
	if d_end.is_empty():
		return {"ok": false, "error": "finish_rate"}
	var nu := y[9] + tail * d_end[9]
	var node := y[10] + tail * d_end[10]
	var cn := cos(node)
	var sn := sin(node)
	var cx := cos(nu)
	var yy := ci * sin(nu)
	var sky := _norm3(PackedFloat64Array([cn * cx - sn * yy, sn * cx + cn * yy, amp * sin(nu)]))
	return {
		"ok": true,
		"sky": sky,
		"phi": pole_acc + y[7],
		"time": y[8],
		"steps": steps,
		"turns": turns,
		"phase": nu,
		"node": node
	}


static func lens_angles(ray: Dictionary, psi: float) -> Dictionary:
	return {"bend": float(ray["phase"]) + psi - PI, "twist": float(ray["node"])}


static func sky_from_angles(u: float, s: float, psi: float, chi: float, bend: float, twist: float) -> PackedFloat64Array:
	var n := screen_dir(psi, chi)
	var c := source_constants(u, s, n)
	var l: float = c["lambda"]
	var e: float = c["eta"]
	var sb := s / u
	var lb := l / u
	var eb := (e / u) / u
	var aa := lb * lb + eb - sb * sb
	var disc := sqrt(aa * aa + 4.0 * sb * sb * eb)
	var b_const := 0.0 if e == 0.0 else ((aa + disc) * 0.5 if aa >= 0.0 else 2.0 * sb * sb * eb / (disc - aa))
	var ci := (-1.0 if lb > 0.0 else (1.0 if lb < 0.0 else 0.0)) if e == 0.0 else -lb / sqrt(b_const + sb * sb)
	var amp := 0.0 if e == 0.0 else sqrt(eb / b_const) * (-1.0 if n[1] > 0.0 else 1.0)
	var nu := bend + PI - psi
	var cn := cos(twist)
	var sn := sin(twist)
	var cx := cos(nu)
	var yy := ci * sin(nu)
	return _norm3(PackedFloat64Array([cn * cx - sn * yy, sn * cx + cn * yy, amp * sin(nu)]))


# ---------------------------------------------------------------- K1.2 Precision Lens Table

static func round_f32(x: float) -> float:
	return PackedFloat32Array([x])[0]


## Split float64 boundary angle into exact IEEE-754 float32 hi+lo pair (~48-bit / ~1e-14 rad).
static func split_f32(x: float) -> PackedFloat64Array:
	var hi := round_f32(x)
	var lo := round_f32(x - hi)
	return PackedFloat64Array([hi, lo])


static func delta_from_split(psi: float, sp: PackedFloat64Array) -> float:
	return (psi - sp[0]) - sp[1]


static func coord_u(t: float, alpha: float = DEFAULT_ALPHA) -> float:
	return log(t) + alpha * t


static func u_min_for(psi_b: float, alpha: float = DEFAULT_ALPHA) -> float:
	var tm := EDGE_EPS * psi_b / (PI - psi_b)
	return coord_u(tm, alpha)


static func solve_t(u_target: float, alpha: float = DEFAULT_ALPHA) -> float:
	var t := clampf(u_target / alpha, 1.0e-12, 1.0) if (u_target > 0.0 and alpha > 0.0) else clampf(exp(minf(u_target, 0.0)), 1.0e-15, 1.0)
	for _it in 24:
		var f := log(t) + alpha * t - u_target
		var df := 1.0 / t + alpha
		var step := f / df
		t = clampf(t - step, 1.0e-16, 1.0)
		if absf(step) <= 1.0e-15 * t:
			break
	return t


## 4-point Cubic Lagrange interpolation on a uniform grid: O(du^4) everywhere, including endpoints.
static func cubic_lagrange_f32(arr: PackedFloat32Array, c: float) -> float:
	var n := arr.size()
	var cc := clampf(c, 0.0, float(n - 1))
	var base := clampi(int(floor(cc)) - 1, 0, n - 4)
	var s := cc - float(base + 1)
	var w0 := -s * (s - 1.0) * (s - 2.0) / 6.0
	var w1 := (s + 1.0) * (s - 1.0) * (s - 2.0) * 0.5
	var w2 := -(s + 1.0) * s * (s - 2.0) * 0.5
	var w3 := (s + 1.0) * s * (s - 1.0) / 6.0
	return w0 * float(arr[base]) + w1 * float(arr[base + 1]) + w2 * float(arr[base + 2]) + w3 * float(arr[base + 3])


static func linear_interp_f32(arr: PackedFloat32Array, c: float) -> float:
	var n := arr.size()
	var cc := clampf(c, 0.0, float(n - 1))
	var i0 := mini(int(floor(cc)), n - 2)
	var f := cc - float(i0)
	return float(arr[i0]) * (1.0 - f) + float(arr[i0 + 1]) * f


## Bake one precision boundary-fixed equatorial lens row (F32 channels + split hi+lo F32 boundary
## + boundary-adapted hybrid coordinate u(t) = ln(t) + alpha*t).
static func bake_row(u: float, s: float, chi: float, n_cols: int = 256, step: float = DEFAULT_STEP, alpha: float = DEFAULT_ALPHA) -> Dictionary:
	var psi_exact := boundary_angle(u, s, chi)
	var sp := split_f32(psi_exact)
	var psi_use := sp[0] + sp[1]
	var t1 := 1.0e-6
	var t2 := 1.0e-8
	var r1 := trace_lens(u, s, screen_dir(psi_use + psi_use * t1, chi), step)
	var r2 := trace_lens(u, s, screen_dir(psi_use + psi_use * t2, chi), step)
	if not r1.get("ok", false) or not r2.get("ok", false):
		return {"ok": false, "error": "slope_fit_failed"}
	var a1 := lens_angles(r1, psi_use + psi_use * t1)
	var a2 := lens_angles(r2, psi_use + psi_use * t2)
	var dl := singular_log(t2) - singular_log(t1)
	var a_bend := round_f32(-(float(a2["bend"]) - float(a1["bend"])) / dl)
	var a_twist := round_f32(-(float(a2["twist"]) - float(a1["twist"])) / dl)
	var r_bend := PackedFloat32Array()
	var r_twist := PackedFloat32Array()
	r_bend.resize(n_cols)
	r_twist.resize(n_cols)
	var span := PI - psi_use
	var u_min := u_min_for(psi_use, alpha)
	var u_max := alpha
	for i in n_cols:
		var ui := u_min + (u_max - u_min) * float(i) / float(n_cols - 1)
		var ti := 1.0 if i >= n_cols - 1 else solve_t(ui, alpha)
		var dpsi := span * ti
		var psi := PI if i >= n_cols - 1 else psi_use + dpsi
		var lg := singular_log(dpsi / psi_use)
		var tr := trace_lens(u, s, screen_dir(psi, chi), step)
		if not tr.get("ok", false):
			return {"ok": false, "error": "bake_col_%d_%s" % [i, str(tr.get("error", ""))]}
		var ang := lens_angles(tr, psi)
		r_bend[i] = float(ang["bend"]) + a_bend * lg
		r_twist[i] = float(ang["twist"]) + a_twist * lg
	return {
		"ok": true,
		"u": u,
		"spin": s,
		"chi": chi,
		"n_cols": n_cols,
		"alpha": alpha,
		"psi_b_hi": sp[0],
		"psi_b_lo": sp[1],
		"psi_b_exact": psi_exact,
		"a_bend": a_bend,
		"a_twist": a_twist,
		"r_bend": r_bend,
		"r_twist": r_twist
	}


static func eval_row(row: Dictionary, psi: float) -> Dictionary:
	var sp := PackedFloat64Array([float(row["psi_b_hi"]), float(row["psi_b_lo"])])
	var dpsi := delta_from_split(psi, sp)
	if not (dpsi > 0.0):
		return {"captured": true, "bend": 0.0, "twist": 0.0, "sky": PackedFloat64Array([0.0, 0.0, 0.0])}
	var psi_b := sp[0] + sp[1]
	var alpha: float = float(row.get("alpha", DEFAULT_ALPHA))
	var t_span := clampf(dpsi / (PI - psi_b), 1.0e-16, 1.0)
	var u_min := u_min_for(psi_b, alpha)
	var c := (coord_u(t_span, alpha) - u_min) / (alpha - u_min) * float(int(row["n_cols"]) - 1)
	var lg := singular_log(dpsi / psi_b)
	var bend := cubic_lagrange_f32(row["r_bend"], c) - float(row["a_bend"]) * lg
	var twist := cubic_lagrange_f32(row["r_twist"], c) - float(row["a_twist"]) * lg
	var sky := sky_from_angles(float(row["u"]), float(row["spin"]), psi, float(row["chi"]), bend, twist)
	return {"captured": false, "bend": bend, "twist": twist, "sky": sky}


## Legacy #380 baseline evaluator (single-F32 boundary + linear interpolation).
static func eval_row_legacy_f32(row: Dictionary, psi: float) -> Dictionary:
	var psi_f32 := float(row["psi_b_hi"])
	var dpsi := psi - psi_f32
	if not (dpsi > 0.0):
		return {"captured": true, "bend": 0.0, "twist": 0.0, "sky": PackedFloat64Array([0.0, 0.0, 0.0])}
	var alpha: float = float(row.get("alpha", DEFAULT_ALPHA))
	var t_span := clampf(dpsi / (PI - psi_f32), 1.0e-16, 1.0)
	var u_min := u_min_for(psi_f32, alpha)
	var c := (coord_u(t_span, alpha) - u_min) / (alpha - u_min) * float(int(row["n_cols"]) - 1)
	var lg := singular_log(dpsi / psi_f32)
	var bend := linear_interp_f32(row["r_bend"], c) - float(row["a_bend"]) * lg
	var twist := linear_interp_f32(row["r_twist"], c) - float(row["a_twist"]) * lg
	var sky := sky_from_angles(float(row["u"]), float(row["spin"]), psi, float(row["chi"]), bend, twist)
	return {"captured": false, "bend": bend, "twist": twist, "sky": sky}


## Bake a full periodic equatorial azimuth grid (n_chi rows x n_cols columns) for a fixed (u, s).
## Exploits exact equatorial reflection symmetry chi <-> -chi (only bakes [0, pi], mirrors (pi, 2pi)).
static func bake_equatorial_grid(u: float, s: float, n_chi: int = 96, n_cols: int = 128, step: float = DEFAULT_STEP, alpha: float = DEFAULT_ALPHA) -> Dictionary:
	var half := n_chi / 2
	var rows: Array = []
	rows.resize(n_chi)
	for k in (half + 1):
		var chi := TAU * float(k) / float(n_chi)
		var r := bake_row(u, s, chi, n_cols, step, alpha)
		if not r.get("ok", false):
			return {"ok": false, "error": "grid_row_%d_%s" % [k, str(r.get("error", ""))]}
		rows[k] = r
		if k > 0 and k < half:
			var mirror := r.duplicate(false)
			mirror["chi"] = TAU - chi
			rows[n_chi - k] = mirror
	return {"ok": true, "u": u, "spin": s, "n_chi": n_chi, "n_cols": n_cols, "alpha": alpha, "rows": rows}


static func _periodic_cubic(v0: float, v1: float, v2: float, v3: float, s: float) -> float:
	var w0 := -s * (s - 1.0) * (s - 2.0) / 6.0
	var w1 := (s + 1.0) * (s - 1.0) * (s - 2.0) * 0.5
	var w2 := -(s + 1.0) * s * (s - 2.0) * 0.5
	var w3 := (s + 1.0) * s * (s - 1.0) / 6.0
	return w0 * v0 + w1 * v1 + w2 * v2 + w3 * v3


## Evaluate equatorial grid at any (psi, chi) using periodic 4-point cubic interpolation in chi
## and exact analytic boundary capture (0 false captures everywhere on the sky).
static func eval_equatorial_grid(grid: Dictionary, psi: float, chi: float) -> Dictionary:
	var u: float = float(grid["u"])
	var s: float = float(grid["spin"])
	var n_chi: int = int(grid["n_chi"])
	var n_cols: int = int(grid["n_cols"])
	var alpha: float = float(grid.get("alpha", DEFAULT_ALPHA))
	var rows: Array = grid["rows"]
	var chi_w := fposmod(chi, TAU)
	var fk := chi_w / TAU * float(n_chi)
	var k1 := int(floor(fk)) % n_chi
	var sf: float = fk - float(int(floor(fk)))
	var k0 := (k1 - 1 + n_chi) % n_chi
	var k2 := (k1 + 1) % n_chi
	var k3 := (k1 + 2) % n_chi
	var r0: Dictionary = rows[k0]
	var r1: Dictionary = rows[k1]
	var r2: Dictionary = rows[k2]
	var r3: Dictionary = rows[k3]
	var psi_b := _periodic_cubic(
		float(r0["psi_b_hi"]) + float(r0["psi_b_lo"]),
		float(r1["psi_b_hi"]) + float(r1["psi_b_lo"]),
		float(r2["psi_b_hi"]) + float(r2["psi_b_lo"]),
		float(r3["psi_b_hi"]) + float(r3["psi_b_lo"]), sf)
	# Near the shadow boundary, verify capture with exact analytic classification (0 false captures).
	if psi <= psi_b + 1.0e-3:
		if is_captured(u, s, psi, chi_w):
			return {"captured": true, "bend": 0.0, "twist": 0.0, "sky": PackedFloat64Array([0.0, 0.0, 0.0]), "psi_b": psi_b}
		psi_b = boundary_angle(u, s, chi_w)
	var dpsi := psi - psi_b
	if not (dpsi > 0.0):
		return {"captured": true, "bend": 0.0, "twist": 0.0, "sky": PackedFloat64Array([0.0, 0.0, 0.0]), "psi_b": psi_b}
	var t_span := clampf(dpsi / (PI - psi_b), 1.0e-16, 1.0)
	var u_min := u_min_for(psi_b, alpha)
	var c := (coord_u(t_span, alpha) - u_min) / (alpha - u_min) * float(n_cols - 1)
	var lg := singular_log(dpsi / psi_b)
	var rb := _periodic_cubic(
		cubic_lagrange_f32(r0["r_bend"], c),
		cubic_lagrange_f32(r1["r_bend"], c),
		cubic_lagrange_f32(r2["r_bend"], c),
		cubic_lagrange_f32(r3["r_bend"], c), sf)
	var rt := _periodic_cubic(
		cubic_lagrange_f32(r0["r_twist"], c),
		cubic_lagrange_f32(r1["r_twist"], c),
		cubic_lagrange_f32(r2["r_twist"], c),
		cubic_lagrange_f32(r3["r_twist"], c), sf)
	var ab := _periodic_cubic(float(r0["a_bend"]), float(r1["a_bend"]), float(r2["a_bend"]), float(r3["a_bend"]), sf)
	var at := _periodic_cubic(float(r0["a_twist"]), float(r1["a_twist"]), float(r2["a_twist"]), float(r3["a_twist"]), sf)
	var bend := rb - ab * lg
	var twist := rt - at * lg
	var sky := sky_from_angles(u, s, psi, chi_w, bend, twist)
	return {"captured": false, "bend": bend, "twist": twist, "sky": sky, "psi_b": psi_b}
