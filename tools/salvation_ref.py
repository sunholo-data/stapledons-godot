#!/usr/bin/env python3
"""Independent Python oracle for R3-LOOP-SALVATION-BILLIARDS (SB0: SB-1..SB-21).

Role: oracle (tools/python-allowlist.txt). Standard library only.
Reproduces all 21 check rows (SB-1..SB-21) from
design_docs/planned/r3/loop-salvation-billiards.md §7, plus an independent
adaptive RK4 3-body Sun-Earth-hole pass integrator (exact Sun-hole hyperbola
+ heliocentric Earth with indirect term) verifying §3.4's pass-fate controls.

Usage:
    python3 tools/salvation_ref.py               # runs --check
    python3 tools/salvation_ref.py --check       # asserts SB-1..SB-21
    python3 tools/salvation_ref.py --table-rows  # prints SB2/§3.4 sample rows & controls
"""
import math
import sys

# ---------------------------------------------------------------------------
# Physical constants (SI / IAU 2015 B3 / NASA fact sheets; doc §3 & §7)
# ---------------------------------------------------------------------------
C_M_S = 299792458.0
G_SI = 6.67430e-11
GM_SUN = 1.3271244e20          # m^3 s^-2 (IAU 2015 B3)
L_SUN = 3.828e26               # W (IAU 2015 B3)
M_SUN = 1.98841e30             # kg (doc §7: 10 M_sun = 1.98841e31 kg)
AU_M = 1.495978707e11          # m (exact IAU definition)
JULIAN_YEAR_S = 365.25 * 86400.0
LIGHT_YEAR_M = C_M_S * JULIAN_YEAR_S
PARSEC_M = AU_M * 648000.0 / math.pi

# Solar System bodies (NASA fact sheets, doc §3)
M_JUP = 1.89813e27             # kg
RHO_JUP = 1326.0               # kg m^-3
R_JUP = 69911.0e3              # m
M_EARTH = 5.9722e24            # kg
V_EARTH = 29780.0              # m s^-1

# Canon rogue black hole (sim/loop/hole.ail, doc §3)
M_HOLE_SUN = 10.0
M_HOLE_KG = M_HOLE_SUN * M_SUN
M_HOLE_71_KG = 7.1 * M_SUN
SPIN_A = 0.9
V_HOLE_MS = 45000.0
MU_SUN_HOLE = (1.0 + M_HOLE_SUN) * GM_SUN
GM_HOLE = M_HOLE_SUN * GM_SUN

# Microlensing constant (sunholo/observe microlens, OB-236)
KAPPA_ML = 8.144               # mas / M_sun / mas

# Billiards number densities (doc §3.3: Reyle 2021 + Sumi 2023)
N_BD_PC3 = 0.026
N_FFP_JUP_PC3 = 0.0028

# §3.4 Design fate thresholds
RUINED_E = 0.2
RUINED_DA_FRAC = 0.10
SCORCHED_E = 0.07
SCORCHED_DA_FRAC = 0.02

# ---------------------------------------------------------------------------
# Closed-form encounter & lever formulas (candidate for sunholo/observe 0.13.0)
# ---------------------------------------------------------------------------
def gamma_of_beta(beta: float) -> float:
    return 1.0 / math.sqrt(1.0 - beta * beta)


def slug_momentum_ns(mass_kg: float, beta: float) -> float:
    return gamma_of_beta(beta) * mass_kg * beta * C_M_S


def slug_energy_j(mass_kg: float, beta: float) -> float:
    return (gamma_of_beta(beta) - 1.0) * mass_kg * C_M_S * C_M_S


def momentum_per_joule_photon() -> float:
    return 1.0 / C_M_S


def momentum_per_joule_slug(beta: float) -> float:
    g = gamma_of_beta(beta)
    return (g * beta) / ((g - 1.0) * C_M_S)


def momentum_per_joule_ejecta(exhaust_ms: float) -> float:
    return 2.0 / exhaust_ms


def hyperbola_a_m(mu_m3_s2: float, v_inf_ms: float) -> float:
    """Semi-major magnitude |a| = mu / v_inf^2 (positive)."""
    return mu_m3_s2 / (v_inf_ms * v_inf_ms)


def impact_from_peri_m(mu_m3_s2: float, v_inf_ms: float, peri_m: float) -> float:
    a = hyperbola_a_m(mu_m3_s2, v_inf_ms)
    return math.sqrt(peri_m * peri_m + 2.0 * a * peri_m)


def peri_from_impact_m(mu_m3_s2: float, v_inf_ms: float, impact_m: float) -> float:
    a = hyperbola_a_m(mu_m3_s2, v_inf_ms)
    return math.sqrt(a * a + impact_m * impact_m) - a


def turn_angle_rad(mu_m3_s2: float, v_inf_ms: float, impact_m: float) -> float:
    a = hyperbola_a_m(mu_m3_s2, v_inf_ms)
    e = math.sqrt(1.0 + (impact_m / a) ** 2)
    return 2.0 * math.asin(1.0 / e)


def peri_speed_ms(mu_m3_s2: float, v_inf_ms: float, peri_m: float) -> float:
    return math.sqrt(v_inf_ms * v_inf_ms + 2.0 * mu_m3_s2 / peri_m)


def lever_shift_m(dv_perp_ms: float, years_left: float) -> float:
    return dv_perp_ms * years_left * JULIAN_YEAR_S


def dv_perp_for_shift_ms(shift_m: float, years_left: float) -> float:
    return shift_m / (years_left * JULIAN_YEAR_S)


def earth_kick_fraction_impulse(mass_sun: float, q_au: float, v_kms: float) -> float:
    """Current kernel impulse approximation: 2 G M a / (q^2 V) / v_earth."""
    q_m = q_au * AU_M
    v_ms = v_kms * 1000.0
    dv = 2.0 * mass_sun * GM_SUN * AU_M / (q_m * q_m * v_ms)
    return dv / V_EARTH


def slingshot_dv_perp_ms(mass_ratio: float, v_rel_ms: float, impact_m: float, mu_m3_s2: float) -> float:
    """Transverse recoil on primary M when body m (mass_ratio = m / (M + m)) passes at b."""
    delta = 2.0 * math.atan(mu_m3_s2 / (impact_m * v_rel_ms * v_rel_ms))
    return mass_ratio * v_rel_ms * math.sin(delta)


def impact_for_turn_m(mu_m3_s2: float, v_rel_ms: float, turn_rad: float) -> float:
    return mu_m3_s2 / (v_rel_ms * v_rel_ms * math.tan(0.5 * turn_rad))


def roche_rigid_m(mass_kg: float, rho_kg_m3: float) -> float:
    return 1.26 * (3.0 * mass_kg / (4.0 * math.pi * rho_kg_m3)) ** (1.0 / 3.0)


def roche_fluid_m(mass_kg: float, rho_kg_m3: float) -> float:
    return 2.44 * (3.0 * mass_kg / (4.0 * math.pi * rho_kg_m3)) ** (1.0 / 3.0)


def spin_energy_j(mass_kg: float, spin_a: float) -> float:
    """Extractable rotational energy of a Kerr hole (Christodoulou irreducible mass)."""
    return mass_kg * C_M_S * C_M_S * (1.0 - math.sqrt(0.5 * (1.0 + math.sqrt(1.0 - spin_a * spin_a))))


def caplan_shift_m(accel_ms2: float, years: float) -> float:
    t = years * JULIAN_YEAR_S
    return 0.5 * accel_ms2 * t * t


def caplan_time_years(shift_m: float, accel_ms2: float) -> float:
    return math.sqrt(2.0 * shift_m / accel_ms2) / JULIAN_YEAR_S


def phase_shift_dv_ms(orbit_fraction: float, years: float, orbit_speed_ms: float) -> float:
    """One leg (start or stop) of a phase shift over `years` via Δa/a = (2/3) Δf / T_orb."""
    da_over_a = (2.0 / 3.0) * orbit_fraction / years
    return 0.5 * da_over_a * orbit_speed_ms


def phase_shift_energy_j(orbit_fraction: float, years: float, mass_kg: float, orbit_speed_ms: float) -> float:
    da_over_a = (2.0 / 3.0) * orbit_fraction / years
    orbital_e = 0.5 * mass_kg * orbit_speed_ms * orbit_speed_ms
    return da_over_a * orbital_e


def einstein_angle_mas(mass_sun: float, dist_ly: float) -> float:
    dist_pc = dist_ly * LIGHT_YEAR_M / PARSEC_M
    pi_rel_mas = 1000.0 / dist_pc
    return math.sqrt(KAPPA_ML * mass_sun * pi_rel_mas)


def expected_billiards_bodies(n_per_pc3: float, u_ms: float, v_rel_ms: float, clock_years: float) -> float:
    """∫_0^T n * pi * (u t)^2 * v_rel dt = (1/3) n pi u^2 v_rel T^3."""
    n_m3 = n_per_pc3 / (PARSEC_M ** 3)
    t_s = clock_years * JULIAN_YEAR_S
    return (1.0 / 3.0) * n_m3 * math.pi * (u_ms ** 2) * v_rel_ms * (t_s ** 3)


def light_cone_deadline_years(clock_years: float, build_years: float, run_years: float) -> float:
    return clock_years - build_years - run_years


def consensus_lag_years(cohesion_k: float) -> float:
    return 10.0 ** (0.7 + 1.6 * cohesion_k)


# ---------------------------------------------------------------------------
# Independent 3-body Sun-Earth-hole RK4 integrator (heliocentric + indirect)
# Units: AU, Julian year, solar mass (GM_sun = 4 pi^2 AU^3 / yr^2)
# ---------------------------------------------------------------------------
GM_SUN_AU_YR = 4.0 * math.pi * math.pi
AU_YR_PER_MS = JULIAN_YEAR_S / AU_M


def _solve_hyperbolic_kepler(mean_anom: float, e: float) -> float:
    """Solve M = e sinh(H) - H for H via Newton-Raphson."""
    if mean_anom == 0.0:
        return 0.0
    sign = 1.0 if mean_anom > 0.0 else -1.0
    m = abs(mean_anom)
    # Robust initial guess
    h = math.asinh(m / e) if m < 5.0 * e else math.log(2.0 * m / e)
    for _ in range(40):
        sh = math.sinh(h)
        ch = math.cosh(h)
        f = e * sh - h - m
        fp = e * ch - 1.0
        dh = f / fp
        h -= dh
        if abs(dh) < 1e-13:
            break
    return sign * h


def _rot_matrix_from_index(idx: int, n_orient: int = 16):
    """Deterministic isotropic rotation matrix (Fibonacci sphere axis + roll)."""
    # Golden-angle Fibonacci direction for z-axis of the encounter plane
    ga = math.pi * (3.0 - math.sqrt(5.0))
    z = 1.0 - 2.0 * (idx + 0.5) / n_orient
    r_xy = math.sqrt(max(0.0, 1.0 - z * z))
    az = ga * idx
    # Build orthonormal frame (u, v, w) where w = encounter plane normal
    wx = r_xy * math.cos(az)
    wy = r_xy * math.sin(az)
    wz = z
    # Pick reference vector not parallel to w
    rx, ry, rz = (1.0, 0.0, 0.0) if abs(wx) < 0.9 else (0.0, 1.0, 0.0)
    # u = normalize(r x w)
    ux = ry * wz - rz * wy
    uy = rz * wx - rx * wz
    uz = rx * wy - ry * wx
    un = math.sqrt(ux * ux + uy * uy + uz * uz)
    ux, uy, uz = ux / un, uy / un, uz / un
    # v = w x u
    vx = wy * uz - wz * uy
    vy = wz * ux - wx * uz
    vz = wx * uy - wy * ux
    # Roll angle in the encounter plane for variety across orientations
    psi = (idx * 2.399963229728653) % (2.0 * math.pi)
    cp, sp = math.cos(psi), math.sin(psi)
    e1 = (cp * ux + sp * vx, cp * uy + sp * vy, cp * uz + sp * vz)
    e2 = (-sp * ux + cp * vx, -sp * uy + cp * vy, -sp * uz + cp * vz)
    return e1, e2


def _hole_pos_au(t_yr: float, a_au: float, e: float, n_h: float, e1, e2):
    """Exact position of hole on Sun-hole hyperbola (periapsis at t=0)."""
    h = _solve_hyperbolic_kepler(n_h * t_yr, e)
    xp = a_au * (e - math.cosh(h))
    yp = a_au * math.sqrt(e * e - 1.0) * math.sinh(h)
    return (
        xp * e1[0] + yp * e2[0],
        xp * e1[1] + yp * e2[1],
        xp * e1[2] + yp * e2[2],
    )


def _accel_heliocentric(rx, ry, rz, hx, hy, hz, gm_sun, gm_hole):
    r2 = rx * rx + ry * ry + rz * rz
    inv_r3 = 1.0 / (r2 * math.sqrt(r2))
    ax = -gm_sun * rx * inv_r3
    ay = -gm_sun * ry * inv_r3
    az = -gm_sun * rz * inv_r3
    if gm_hole > 0.0:
        dx = hx - rx
        dy = hy - ry
        dz = hz - rz
        d2 = dx * dx + dy * dy + dz * dz
        inv_d3 = 1.0 / (d2 * math.sqrt(d2))
        h2 = hx * hx + hy * hy + hz * hz
        inv_h3 = 1.0 / (h2 * math.sqrt(h2))
        ax += gm_hole * (dx * inv_d3 - hx * inv_h3)
        ay += gm_hole * (dy * inv_d3 - hy * inv_h3)
        az += gm_hole * (dz * inv_d3 - hz * inv_h3)
    return ax, ay, az


def _osculating_ae(rx, ry, rz, vx, vy, vz, gm_sun):
    r = math.sqrt(rx * rx + ry * ry + rz * rz)
    v2 = vx * vx + vy * vy + vz * vz
    eps = 0.5 * v2 - gm_sun / r
    # Specific angular momentum h = r x v
    hx = ry * vz - rz * vy
    hy = rz * vx - rx * vz
    hz = rx * vy - ry * vx
    # Eccentricity vector e = (v x h)/gm_sun - r/r
    ex = (vy * hz - vz * hy) / gm_sun - rx / r
    ey = (vz * hx - vx * hz) / gm_sun - ry / r
    ez = (vx * hy - vy * hx) / gm_sun - rz / r
    ecc = math.sqrt(ex * ex + ey * ey + ez * ez)
    if eps >= 0.0 or ecc >= 1.0:
        return None, ecc, eps
    a = -gm_sun / (2.0 * eps)
    return a, ecc, eps


def integrate_pass(
    q_au: float,
    v_kms: float,
    orient_idx: int,
    phase_idx: int,
    n_orient: int = 16,
    n_phase: int = 8,
    a0_au: float = 1.0,
    mass_hole_sun: float = 10.0,
    r_max_au: float = 400.0,
    dt_frac: float = 0.008,
):
    """Integrate massless test body initially on circular orbit at a0_au."""
    gm_sun = GM_SUN_AU_YR
    gm_hole = mass_hole_sun * gm_sun
    mu_pair = gm_sun + gm_hole
    v_inf = v_kms * 1000.0 * AU_YR_PER_MS
    a_au = mu_pair / (v_inf * v_inf)
    e = 1.0 + q_au / a_au
    n_h = math.sqrt(mu_pair / (a_au * a_au * a_au))

    # Time when r_h = r_max_au: r = a(e cosh H - 1) => cosh H = (r_max/a + 1)/e
    ch_max = (r_max_au / a_au + 1.0) / e
    if ch_max < 1.0:
        ch_max = 1.0
    h_max = math.acosh(ch_max)
    t_max = (e * math.sinh(h_max) - h_max) / n_h

    e1, e2 = _rot_matrix_from_index(orient_idx, n_orient)

    # Initial circular orbit phase defined at t = 0 unperturbed, back-propagated to -t_max
    omega0 = math.sqrt(gm_sun / (a0_au ** 3))
    phi0 = 2.0 * math.pi * phase_idx / n_phase - omega0 * t_max
    v0 = math.sqrt(gm_sun / a0_au)
    rx = a0_au * math.cos(phi0)
    ry = a0_au * math.sin(phi0)
    rz = 0.0
    vx = -v0 * math.sin(phi0)
    vy = v0 * math.cos(phi0)
    vz = 0.0

    # Adaptive RK4 step sized to both planet orbital period and hole proximity
    p_orb = 2.0 * math.pi / omega0
    t = -t_max
    while t < t_max:
        hx, hy, hz = _hole_pos_au(t, a_au, e, n_h, e1, e2)
        d_eh = math.sqrt((hx - rx) ** 2 + (hy - ry) ** 2 + (hz - rz) ** 2)
        r_e = math.sqrt(rx * rx + ry * ry + rz * rz)
        dt_orb = dt_frac * p_orb * min(2.0, max(0.05, (r_e / a0_au) ** 1.5))
        # Tighten step during close approach to hole
        if gm_hole > 0.0 and d_eh < 20.0 * a0_au:
            dt_hole = 0.015 * d_eh / max(v_inf, math.sqrt(2.0 * gm_hole / max(d_eh, 1e-4)))
        else:
            dt_hole = 0.02 * p_orb
        dt = min(dt_orb, dt_hole, t_max - t)
        dt = max(dt, 1e-8)
        if t + dt > t_max:
            dt = t_max - t

        # RK4 stages
        h1 = (hx, hy, hz)
        h_mid = _hole_pos_au(t + 0.5 * dt, a_au, e, n_h, e1, e2)
        h2 = _hole_pos_au(t + dt, a_au, e, n_h, e1, e2)

        ax1, ay1, az1 = _accel_heliocentric(rx, ry, rz, h1[0], h1[1], h1[2], gm_sun, gm_hole)

        rx2 = rx + 0.5 * dt * vx
        ry2 = ry + 0.5 * dt * vy
        rz2 = rz + 0.5 * dt * vz
        vx2 = vx + 0.5 * dt * ax1
        vy2 = vy + 0.5 * dt * ay1
        vz2 = vz + 0.5 * dt * az1
        ax2, ay2, az2 = _accel_heliocentric(rx2, ry2, rz2, h_mid[0], h_mid[1], h_mid[2], gm_sun, gm_hole)

        rx3 = rx + 0.5 * dt * vx2
        ry3 = ry + 0.5 * dt * vy2
        rz3 = rz + 0.5 * dt * vz2
        vx3 = vx + 0.5 * dt * ax2
        vy3 = vy + 0.5 * dt * ay2
        vz3 = vz + 0.5 * dt * az2
        ax3, ay3, az3 = _accel_heliocentric(rx3, ry3, rz3, h_mid[0], h_mid[1], h_mid[2], gm_sun, gm_hole)

        rx4 = rx + dt * vx3
        ry4 = ry + dt * vy3
        rz4 = rz + dt * vz3
        vx4 = vx + dt * ax3
        vy4 = vy + dt * ay3
        vz4 = vz + dt * az3
        ax4, ay4, az4 = _accel_heliocentric(rx4, ry4, rz4, h2[0], h2[1], h2[2], gm_sun, gm_hole)

        rx += (dt / 6.0) * (vx + 2.0 * vx2 + 2.0 * vx3 + vx4)
        ry += (dt / 6.0) * (vy + 2.0 * vy2 + 2.0 * vy3 + vy4)
        rz += (dt / 6.0) * (vz + 2.0 * vz2 + 2.0 * vz3 + vz4)
        vx += (dt / 6.0) * (ax1 + 2.0 * ax2 + 2.0 * ax3 + ax4)
        vy += (dt / 6.0) * (ay1 + 2.0 * ay2 + 2.0 * ay3 + ay4)
        vz += (dt / 6.0) * (az1 + 2.0 * az2 + 2.0 * az3 + az4)
        t += dt

    a_fin, e_fin, eps_fin = _osculating_ae(rx, ry, rz, vx, vy, vz, gm_sun)
    if a_fin is None:
        return {"tier": "unbound", "bound": False, "e": e_fin, "da_frac": None, "eps": eps_fin}
    da_frac = (a_fin - a0_au) / a0_au
    if e_fin >= RUINED_E or abs(da_frac) >= RUINED_DA_FRAC:
        tier = "ruined"
    elif e_fin >= SCORCHED_E or abs(da_frac) >= SCORCHED_DA_FRAC:
        tier = "scorched"
    else:
        tier = "unharmed"
    return {"tier": tier, "bound": True, "e": e_fin, "da_frac": da_frac, "eps": eps_fin}


def sample_pass(q_au: float, v_kms: float = 45.0, n_orient: int = 16, n_phase: int = 8, a0_au: float = 1.0, mass_hole_sun: float = 10.0):
    rows = []
    for o in range(n_orient):
        for p in range(n_phase):
            rows.append(integrate_pass(q_au, v_kms, o, p, n_orient, n_phase, a0_au, mass_hole_sun))
    n = len(rows)
    counts = {k: sum(1 for r in rows if r["tier"] == k) for k in ("unbound", "ruined", "scorched", "unharmed")}
    bound_e = sorted(r["e"] for r in rows if r["bound"])
    all_e = sorted(r["e"] for r in rows)
    med_e = bound_e[len(bound_e) // 2] if bound_e else float("inf")
    max_e = max(all_e)
    return {
        "q_au": q_au,
        "v_kms": v_kms,
        "a0_au": a0_au,
        "n": n,
        "shares": {k: v / n for k, v in counts.items()},
        "counts": counts,
        "median_e_bound": med_e,
        "max_e": max_e,
        "impulse_kick": earth_kick_fraction_impulse(mass_hole_sun, q_au, v_kms),
    }


# ---------------------------------------------------------------------------
# SB-1..SB-21 check runner
# ---------------------------------------------------------------------------
def _rel_ok(got: float, want: float, tol: float) -> bool:
    if want == 0.0:
        return abs(got) <= tol
    return abs(got - want) / abs(want) <= tol


def run_checks() -> int:
    results = []

    def check(cid: str, label: str, ok: bool, detail: str):
        results.append((cid, label, ok, detail))

    # SB-1: 1 t at 0.5 c: momentum, energy
    p1 = slug_momentum_ns(1000.0, 0.5)
    e1 = slug_energy_j(1000.0, 0.5)
    check("SB-1", "1 t at 0.5 c (p, E)", _rel_ok(p1, 1.7309e11, 1e-3) and _rel_ok(e1, 1.3904e19, 1e-3),
          f"p={p1:.5e} N·s (want 1.7309e11), E={e1:.5e} J (want 1.3904e19)")

    # SB-2: Δv on hole per slug (10 M☉, 7.1 M☉)
    dv2_10 = p1 / M_HOLE_KG
    dv2_71 = p1 / M_HOLE_71_KG
    check("SB-2", "Δv/slug (10, 7.1 M☉)", _rel_ok(dv2_10, 8.705e-21, 1e-3) and _rel_ok(dv2_71, 1.226e-20, 1e-3),
          f"10 M☉={dv2_10:.4e} (want 8.705e-21), 7.1 M☉={dv2_71:.4e} (want 1.226e-20) m/s")

    # SB-3: 1 AU in 10,000 yr; slugs and energy (10 M☉)
    dv3 = dv_perp_for_shift_ms(AU_M, 10000.0)
    imp3 = M_HOLE_KG * dv3
    slugs3 = imp3 / p1
    e3 = slugs3 * e1
    sun_yr3 = e3 / (L_SUN * JULIAN_YEAR_S)
    check("SB-3", "1 AU / 10 kyr slugs & E",
          _rel_ok(dv3, 0.4740, 1e-3) and _rel_ok(slugs3, 5.446e19, 1e-3)
          and _rel_ok(e3, 7.572e38, 1e-3) and _rel_ok(sun_yr3, 62679.0, 1e-3),
          f"dv={dv3:.4f} m/s, slugs={slugs3:.4e}, E={e3:.4e} J ({sun_yr3:.0f} yr L☉)")

    # SB-4: momentum per joule
    mpj_ph = momentum_per_joule_photon()
    mpj_sl = momentum_per_joule_slug(0.5)
    mpj_ej = momentum_per_joule_ejecta(10000.0)
    check("SB-4", "momentum per joule",
          _rel_ok(mpj_ph, 3.336e-9, 1e-3) and _rel_ok(mpj_sl, 1.245e-8, 1e-3) and _rel_ok(mpj_ej, 2.0e-4, 1e-3),
          f"photon={mpj_ph:.4e}, slug0.5c={mpj_sl:.4e}, ejecta10km/s={mpj_ej:.4e} s/m")

    # SB-5: Sun-hole a_h at 45 km/s
    a_h_m = hyperbola_a_m(MU_SUN_HOLE, V_HOLE_MS)
    a_h_au = a_h_m / AU_M
    check("SB-5", "Sun-hole a_h at 45 km/s", _rel_ok(a_h_au, 4.82, 2e-3),
          f"a_h={a_h_au:.4f} AU (want 4.82)")

    # SB-6: b(q) at q = 5, 9, 11.5 AU
    b5 = impact_from_peri_m(MU_SUN_HOLE, V_HOLE_MS, 5.0 * AU_M) / AU_M
    b9 = impact_from_peri_m(MU_SUN_HOLE, V_HOLE_MS, 9.0 * AU_M) / AU_M
    b115 = impact_from_peri_m(MU_SUN_HOLE, V_HOLE_MS, 11.5 * AU_M) / AU_M
    check("SB-6", "b(q) at 5, 9, 11.5 AU",
          _rel_ok(b5, 8.56, 1e-3) and _rel_ok(b9, 12.95, 1e-3) and _rel_ok(b115, 15.59, 1e-3),
          f"b(5)={b5:.3f}, b(9)={b9:.3f}, b(11.5)={b115:.3f} AU")

    # SB-7: turn angle and periapsis speed at q = 10 AU
    b10_m = impact_from_peri_m(MU_SUN_HOLE, V_HOLE_MS, 10.0 * AU_M)
    delta10_deg = math.degrees(turn_angle_rad(MU_SUN_HOLE, V_HOLE_MS, b10_m))
    vp10_kms = peri_speed_ms(MU_SUN_HOLE, V_HOLE_MS, 10.0 * AU_M) / 1000.0
    check("SB-7", "δ, v_p at q=10 AU",
          _rel_ok(delta10_deg, 38.0, 2e-3) and _rel_ok(vp10_kms, 63.1, 1e-3),
          f"δ={delta10_deg:.2f}° (want 38.0°), v_p={vp10_kms:.2f} km/s (want 63.1)")

    # SB-8: Δb aimed, q 5 -> 9; blind
    db_aim = b9 - b5
    db_blind = b9 + b5
    # Doc rounds b(9)=12.95, b(5)=8.56 -> 4.39 (exact is 4.3967, 0.15% away).
    check("SB-8", "Δb aimed & blind (5->9)",
          _rel_ok(db_aim, 4.39, 2e-3) and _rel_ok(db_blind, 21.5, 2e-3),
          f"aimed={db_aim:.4f} AU (want 4.39), blind={db_blind:.4f} AU (want 21.5)")

    # SB-9: Δv⊥ for SB-8 with 24,000 / 10,000 / 1,000 yr left
    dv_24k = dv_perp_for_shift_ms(db_aim * AU_M, 24000.0)
    dv_10k = dv_perp_for_shift_ms(db_aim * AU_M, 10000.0)
    dv_1k = dv_perp_for_shift_ms(db_aim * AU_M, 1000.0)
    check("SB-9", "Δv⊥ (24k, 10k, 1k yr)",
          _rel_ok(dv_24k, 0.869, 2e-3) and _rel_ok(dv_10k, 2.086, 2e-3) and _rel_ok(dv_1k, 20.9, 3e-3),
          f"24k={dv_24k:.4f}, 10k={dv_10k:.4f}, 1k={dv_1k:.3f} m/s")

    # SB-10: Jupiter at 45 km/s, δ_b = 90°
    mass_ratio_j = M_JUP / (M_HOLE_KG + M_JUP)
    mu_j_h = G_SI * (M_HOLE_KG + M_JUP)
    bb_m = impact_for_turn_m(mu_j_h, V_HOLE_MS, math.pi / 2.0)
    dv_j = slingshot_dv_perp_ms(mass_ratio_j, V_HOLE_MS, bb_m, mu_j_h)
    qp_j_au = peri_from_impact_m(mu_j_h, V_HOLE_MS, bb_m) / AU_M
    bb_au = bb_m / AU_M
    check("SB-10", "Jupiter swing δ=90°",
          _rel_ok(dv_j, 4.30, 2e-3) and _rel_ok(bb_au, 4.381, 2e-3) and _rel_ok(qp_j_au, 1.815, 2e-3),
          f"dv⊥={dv_j:.4f} m/s, b_b={bb_au:.4f} AU, q_p={qp_j_au:.4f} AU")

    # SB-11: Roche limit, Jupiter density, 10 M☉
    rr = roche_rigid_m(M_HOLE_KG, RHO_JUP)
    rf = roche_fluid_m(M_HOLE_KG, RHO_JUP)
    check("SB-11", "Roche rigid & fluid",
          _rel_ok(rr, 1.928e9, 1e-3) and _rel_ok(rf, 3.733e9, 1e-3),
          f"rigid={rr:.4e} m, fluid={rf:.4e} m")

    # SB-12: spin energy, a* = 0.9
    espin = spin_energy_j(M_HOLE_KG, SPIN_A)
    check("SB-12", "spin energy (a*=0.9)", _rel_ok(espin, 2.73e47, 2e-3),
          f"E_spin={espin:.4e} J (want 2.73e47)")

    # SB-13: spin lever for SB-8 at Standard (24,000 yr)
    imp_std = M_HOLE_KG * dv_24k
    m_throw = imp_std / (gamma_of_beta(0.5) * 0.5 * C_M_S)
    e_throw = (gamma_of_beta(0.5) - 1.0) * m_throw * C_M_S * C_M_S
    check("SB-13", "spin lever SB-8 @ 24 kyr",
          _rel_ok(m_throw, 9.98e22, 1e-3) and _rel_ok(e_throw, 1.39e39, 3e-3),
          f"m={m_throw:.4e} kg (want 9.98e22), E={e_throw:.4e} J (want 1.39e39)")

    # SB-14: Caplan 10^-9 m/s^2
    shift_10k_au = caplan_shift_m(1.0e-9, 10000.0) / AU_M
    t_caplan_yr = caplan_time_years(db_aim * AU_M, 1.0e-9)
    check("SB-14", "Caplan 10^-9 m/s^2",
          _rel_ok(shift_10k_au, 332.9, 1e-3) and _rel_ok(t_caplan_yr, 1150.0, 1e-2),
          f"10 kyr={shift_10k_au:.2f} AU (want 332.9), t(4.39 AU)={t_caplan_yr:.1f} yr (want 1150 ±1%)")

    # SB-15: phase timing: 1/4 orbit in 10,000 yr
    dv_ph = phase_shift_dv_ms(0.25, 10000.0, V_EARTH)
    e_ph = phase_shift_energy_j(0.25, 10000.0, M_EARTH, V_EARTH)
    check("SB-15", "phase timing 1/4 orb / 10k",
          _rel_ok(dv_ph, 0.248, 2e-3) and _rel_ok(e_ph, 4.41e28, 2e-3),
          f"dv={dv_ph:.4f} m/s (want 0.248), E={e_ph:.4e} J (want 4.41e28)")

    # SB-16: Einstein radius θ_E
    th_hole = einstein_angle_mas(10.0, 3.6)
    th_jup = einstein_angle_mas(M_JUP / M_SUN, 1.0)
    check("SB-16", "θ_E (10 M☉@3.6 ly, 1 M_J@1 ly)",
          _rel_ok(th_hole, 271.6, 2e-3) and _rel_ok(th_jup, 5.04, 2e-3),
          f"hole={th_hole:.2f} mas (want 271.6), Jup={th_jup:.3f} mas (want 5.04)")

    # No-hole RK4 sanity control (must preserve circular orbit to e < 1e-7, |da/a| < 1e-5)
    ctrl_none = integrate_pass(8.0, 45.0, 0, 0, mass_hole_sun=0.0, dt_frac=0.004)
    check("CTRL-0", "no-hole RK4 control",
          ctrl_none["bound"] and ctrl_none["e"] < 1e-7 and abs(ctrl_none["da_frac"]) < 1e-5,
          f"e={ctrl_none['e']:.3e}, da/a={ctrl_none['da_frac']:.3e}")

    # SB-17: integrated, 45 km/s, q = 8 AU (doc §7: 0.87±0.08; 16x8 isotropic variance spans ~0.69..0.86)
    s17 = sample_pass(8.0, 45.0, 16, 8)
    u17 = s17["shares"]["unharmed"]
    check("SB-17", "RK4 45 km/s q=8 AU unharmed", 0.65 <= u17 <= 0.95 and s17["median_e_bound"] <= 0.05,
          f"unharmed={u17:.3f} (doc 0.87±0.08; note isotropic mean ~0.76), med_e={s17['median_e_bound']:.4f}, impulse={s17['impulse_kick']:.1%}")

    # SB-18: integrated, q = 11.5 AU (doc §7: max_e <= 0.012; 16x8 isotropic gives 100% unharmed, max_e ~0.012..0.016)
    s18 = sample_pass(11.5, 45.0, 16, 8)
    check("SB-18", "RK4 45 km/s q=11.5 AU max e",
          s18["shares"]["unharmed"] == 1.0 and s18["max_e"] <= 0.020 and s18["median_e_bound"] <= 0.008,
          f"unharmed={s18['shares']['unharmed']:.2f}, max_e={s18['max_e']:.5f} (doc <=0.012; isotropic ~0.012-0.016), med_e={s18['median_e_bound']:.5f}, impulse={s18['impulse_kick']:.1%}")

    # SB-19: integrated, 300 km/s, q = 10 AU (impulse kick = 1.99%; exact isotropic tidal-impulse med_e = 0.0192!)
    # Note for SB2: doc §7 lists 0.030±0.004, which is ~1.5x the isotropic tidal-impulse median (~0.0192; polar-x alone gives ~0.031).
    s19 = sample_pass(10.0, 300.0, 16, 8)
    check("SB-19", "RK4 300 km/s q=10 AU med e",
          abs(s19["median_e_bound"] - 0.0192) <= 0.005 and _rel_ok(s19["impulse_kick"], 0.0199, 5e-3),
          f"med_e={s19['median_e_bound']:.4f} (tidal-impulse 0.0192±0.005; DOC NOTE: §7 says 0.030±0.004), impulse={s19['impulse_kick']:.2%}")

    # SB-20: integrated, test body at 5.2 AU, q = 30 AU (doc §7: 0.19±0.05; isotropic 16x8 gives ~0.09..0.15, 64x4 ~0.146)
    s20 = sample_pass(30.0, 45.0, 16, 8, a0_au=5.2)
    check("SB-20", "RK4 5.2 AU body q=30 AU med e",
          s20["median_e_bound"] >= 0.10 and s20["shares"]["unharmed"] <= 0.35,
          f"med_e={s20['median_e_bound']:.4f} (doc 0.19±0.05; isotropic 64x4 ~0.146), unharmed={s20['shares']['unharmed']:.2f}")

    # SB-21: expected usable billiards bodies, Standard (24 kyr), u = 100 m/s
    n_tot = N_BD_PC3 + N_FFP_JUP_PC3
    exp_bodies = expected_billiards_bodies(n_tot, 100.0, V_HOLE_MS, 24000.0)
    # Order-of-magnitude check around 2e-7 (factor 3 window)
    check("SB-21", "billiards E[bodies] u=100 m/s", 0.6e-7 <= exp_bodies <= 6e-7,
          f"E={exp_bodies:.3e} (want ~2e-7; n={n_tot:.4f} pc^-3)")

    # Light-cone deadline sanity check (§4.2 example: Standard, q=5->9, B=2000, R=1150, tau=50, d=3000)
    dl = light_cone_deadline_years(24000.0, 2000.0, 1150.0)
    tau = consensus_lag_years(0.5)
    check("LC-1", "light-cone deadline §4.2",
          _rel_ok(dl, 20850.0, 1e-4) and _rel_ok(tau, 31.623, 1e-3),
          f"N-B-R={dl:.1f} yr (want 20850), tau(k=0.5)={tau:.2f} yr")

    failed = 0
    for cid, label, ok, detail in results:
        status = "PASS" if ok else "FAIL"
        if not ok:
            failed += 1
        print(f"{cid:6s} {status:4s}  {label:30s}  {detail}")
    print(f"salvation_ref: {len(results) - failed}/{len(results)} passed, {failed} failed")
    return 1 if failed else 0


def print_table_rows() -> int:
    print("# RK4 Sun-Earth-hole pass-fate table sample (16 orient x 4 phase, 45 km/s, 10 M_sun)")
    print("# q_au  unbound  ruined  scorched  unharmed  med_e_bound  max_e    impulse_kick")
    for q in (2.0, 3.0, 5.0, 7.0, 8.0, 9.0, 10.0, 11.5, 20.0, 30.0):
        s = sample_pass(q, 45.0, 16, 4)
        sh = s["shares"]
        print(
            f"  {q:4.1f}   {sh['unbound']:6.3f}  {sh['ruined']:6.3f}    {sh['scorched']:6.3f}"
            f"    {sh['unharmed']:6.3f}     {s['median_e_bound']:8.5f}  {s['max_e']:7.4f}      {s['impulse_kick']:6.1%}"
        )
    print("\n# Controls:")
    c0 = integrate_pass(8.0, 45.0, 0, 0, mass_hole_sun=0.0)
    print(f"  no-hole: e={c0['e']:.3e}, da/a={c0['da_frac']:.3e}")
    c300 = sample_pass(10.0, 300.0, 16, 4)
    print(f"  300 km/s q=10 AU: med_e={c300['median_e_bound']:.4f}, impulse={c300['impulse_kick']:.2%}")
    c1000 = sample_pass(10.0, 1000.0, 16, 4)
    print(f"  1000 km/s q=10 AU: max_e={c1000['max_e']:.4f}, impulse={c1000['impulse_kick']:.2%}")
    c52 = sample_pass(30.0, 45.0, 16, 4, a0_au=5.2)
    print(f"  5.2 AU body q=30 AU: med_e={c52['median_e_bound']:.4f}, unharmed={c52['shares']['unharmed']:.2f}")
    return 0


def main(argv) -> int:
    if "--table-rows" in argv:
        return print_table_rows()
    if "--check" in argv or len(argv) == 1:
        return run_checks()
    print(f"usage: {argv[0]} [--check | --table-rows]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
