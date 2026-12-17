#!/usr/bin/env python3
"""R3-LOOP-LANDING-M0: independent stdlib oracle for where a relativistic pocket's energy lands in air.

Role: oracle (tools/python-allowlist.txt). Standard library only; run with `python3 -I`.
Covers M0.1 (atmosphere, entry controls, pressure side check), and will extend through M0.5.
"""
import math
import sys

# --- Top-level single-line numeric inputs (targeted by G2 mutation drills) ---
C_LIGHT = 299792458.0          # m/s (higgs-bubble §1)
GRAVITY = 9.80665              # m/s^2 (standard gravity, US 1976 / higgs-bubble §1)
P_REF_BAR = 1.01325            # bar (biosphere 0.1.1 airDensityRel reference, V7)

# --- Canon and atmosphere constants ---
R_BUBBLE = 100.0               # m (HB-1)
AREA_BUBBLE = math.pi * R_BUBBLE * R_BUBBLE
VOL_BUBBLE = (4.0 / 3.0) * math.pi * (R_BUBBLE ** 3)
R_STAR = 8314.32               # J/(kmol K), US 1976
M0_AIR = 28.9644               # kg/kmol, US 1976 sea-level molar mass
R_EARTH_76 = 6356.766          # km, US 1976 effective Earth radius for geopotential height
P0_PA = 101325.0               # Pa, US 1976 sea-level pressure (1.01325 bar)
T0_K = 288.15                  # K, US 1976 sea-level temperature
RHO0_KG_M3 = P0_PA * M0_AIR / (R_STAR * T0_K)  # 1.2250 kg/m^3
T_BIO_REF = 288.0              # K, biosphere 0.1.1 airDensityRel reference (V7)
RHO_BIO_REF = 1.225            # kg/m^3, §2.1 touchdown mass reference
FREE_MASS_MAX_KG = 50000.0     # kg, 50 t free mass (HB-164)
M_HEAVY_ROUNDED = 6892.0       # kg, rounded F/phi (HB-164)
V_STOP_PROXY = 1000.0          # m/s (1 km/s stop proxy, §4.3)
MT_TNT_J = 4.184e15            # J/Mt (HB-161)

# --- US Standard Atmosphere 1976 knots (0–86 km COESA exact layers + 90–200 km PDAS/NASA TM-X-74335) ---
_COESA_LAYERS = [
    # (H_base_km, T_base_K, L_K_per_km)
    (0.0, 288.15, -6.5),
    (11.0, 216.65, 0.0),
    (20.0, 216.65, 1.0),
    (32.0, 228.65, 2.8),
    (47.0, 270.65, 0.0),
    (51.0, 270.65, -2.8),
    (71.0, 214.65, -2.0),
]

_UPPER_76_KNOTS = [
    # (z_km, T_K, p_Pa, rho_kg_m3) from US Standard Atmosphere 1976 (NASA TM-X-74335 / PDAS bigtables)
    (90.0, 186.87, 1.8359e-1, 3.416e-6),
    (100.0, 195.08, 3.2011e-2, 5.604e-7),
    (110.0, 240.00, 7.1042e-3, 9.708e-8),
    (120.0, 360.00, 2.5382e-3, 2.222e-8),
    (130.0, 469.27, 1.2505e-3, 8.152e-9),
    (140.0, 559.63, 7.2028e-4, 3.831e-9),
    (150.0, 634.39, 4.5422e-4, 2.076e-9),
    (160.0, 696.29, 3.0395e-4, 1.233e-9),
    (170.0, 747.57, 2.1210e-4, 7.815e-10),
    (180.0, 790.07, 1.5271e-4, 5.194e-10),
    (190.0, 825.54, 1.1266e-4, 3.581e-10),
    (200.0, 854.56, 8.4736e-5, 2.541e-10),
]


def _build_ussa76_knots() -> list[tuple[float, float, float, float]]:
    """Build geometric-altitude knots (z_km, T_K, p_Pa, rho_kg_m3) for 0..200 km."""
    g0_m_r = 9.80665 * M0_AIR / R_STAR  # K/m (with L in K/m)
    # Precompute base pressures at each geopotential layer boundary
    base_p = [P0_PA]
    for i in range(len(_COESA_LAYERS) - 1):
        hb, tb, lb = _COESA_LAYERS[i]
        hn = _COESA_LAYERS[i + 1][0]
        dh_m = (hn - hb) * 1000.0
        if lb == 0.0:
            pn = base_p[-1] * math.exp(-g0_m_r * dh_m / tb)
        else:
            lm = lb / 1000.0
            tn = tb + lm * dh_m
            pn = base_p[-1] * ((tb / tn) ** (g0_m_r / lm))
        base_p.append(pn)

    knots = []
    for z_int in range(0, 88, 2):  # 0, 2, ..., 86 km (matches atmosTable1SI.html 2 km grid)
        z = float(z_int)
        h_geo = R_EARTH_76 * z / (R_EARTH_76 + z)
        idx = 0
        for i, (hb, _, _) in enumerate(_COESA_LAYERS):
            if h_geo >= hb:
                idx = i
        hb, tb, lb = _COESA_LAYERS[idx]
        dh_m = (h_geo - hb) * 1000.0
        if lb == 0.0:
            t = tb
            p = base_p[idx] * math.exp(-g0_m_r * dh_m / tb)
        else:
            lm = lb / 1000.0
            t = tb + lm * dh_m
            p = base_p[idx] * ((tb / t) ** (g0_m_r / lm))
        rho = p * M0_AIR / (R_STAR * t)
        knots.append((z, t, p, rho))
    knots.extend(_UPPER_76_KNOTS)
    return knots


ATMOS_KNOTS = _build_ussa76_knots()
ATMOS_Z = [k[0] for k in ATMOS_KNOTS]
ATMOS_T = [k[1] for k in ATMOS_KNOTS]
ATMOS_P = [k[2] for k in ATMOS_KNOTS]
ATMOS_RHO = [k[3] for k in ATMOS_KNOTS]
Z_MIN_KM = ATMOS_Z[0]
Z_MAX_KM = ATMOS_Z[-1]


def _log_interp(xs: list[float], ys: list[float], x: float) -> float:
    if x < xs[0] or x > xs[-1]:
        raise ValueError(f"x={x} outside [{xs[0]}, {xs[-1]}]")
    if x == xs[0]:
        return ys[0]
    if x == xs[-1]:
        return ys[-1]
    for i in range(len(xs) - 1):
        if xs[i] <= x <= xs[i + 1]:
            f = (x - xs[i]) / (xs[i + 1] - xs[i])
            return math.exp(math.log(ys[i]) + f * (math.log(ys[i + 1]) - math.log(ys[i])))
    return ys[-1]


def _inv_log_interp(xs: list[float], ys: list[float], y: float) -> float | None:
    """Invert strictly decreasing table ys(xs) using log interpolation. None if outside range."""
    if y > ys[0] or y < ys[-1]:
        return None
    if y == ys[0]:
        return xs[0]
    if y == ys[-1]:
        return xs[-1]
    ly = math.log(y)
    for i in range(len(ys) - 1):
        if ys[i] >= y >= ys[i + 1]:
            ly0, ly1 = math.log(ys[i]), math.log(ys[i + 1])
            f = (ly - ly0) / (ly1 - ly0)
            return xs[i] + f * (xs[i + 1] - xs[i])
    return xs[-1]


def pressure_pa(z_km: float) -> float:
    return _log_interp(ATMOS_Z, ATMOS_P, z_km)


def density_kg_m3(z_km: float) -> float:
    return _log_interp(ATMOS_Z, ATMOS_RHO, z_km)


def altitude_for_pressure_km(p_pa: float) -> float | None:
    return _inv_log_interp(ATMOS_Z, ATMOS_P, p_pa)


def altitude_for_density_km(rho: float) -> float | None:
    return _inv_log_interp(ATMOS_Z, ATMOS_RHO, rho)


def column_above_kg_m2(z_km: float) -> float:
    """Vertical column above altitude z_km under constant-g hydrostatic relation Sigma = p/g."""
    return pressure_pa(z_km) / GRAVITY


def altitude_for_column_km(sigma_kg_m2: float) -> tuple[float | None, str]:
    """Return (altitude_km, limit_note). If sigma < p(200 km)/g, returns (None, '>200 km')."""
    p = sigma_kg_m2 * GRAVITY
    if p < ATMOS_P[-1]:
        return None, f">{Z_MAX_KM:.0f} km"
    if p > ATMOS_P[0]:
        return None, f"<{Z_MIN_KM:.0f} km (surface)"
    return altitude_for_pressure_km(p), "in-table"


# --- Relativistic kinematics & §4.3 specular entry ---
def rapidity_from_one_minus_beta(one_minus_beta: float) -> float:
    """Stable rapidity phi = 0.5 * ln((2 - d) / d) where d = 1 - beta."""
    return 0.5 * math.log((2.0 - one_minus_beta) / one_minus_beta)


def strike_energy(m_eff: float, phi: float) -> float:
    """Stable kinetic energy E = 2 sinh^2(phi/2) m_eff c^2 (higgs-bubble §1)."""
    sh = math.sinh(0.5 * phi)
    return 2.0 * sh * sh * m_eff * (C_LIGHT ** 2)


def energy_per_free_kg(phi: float) -> float:
    return strike_energy(1.0, phi) / phi


def stop_column(m_eff: float, r: float, u0: float, u1: float) -> float:
    """Exact §4.3 column Sigma(u1) = (m_eff / A) * [asinh(1/u1) - asinh(1/u0)]."""
    area = math.pi * r * r
    return (m_eff / area) * (math.asinh(1.0 / u1) - math.asinh(1.0 / u0))


def u_for_energy_remaining(phi0: float, frac_remaining: float) -> float:
    """Exact u = gamma*beta where (gamma - 1) = frac_remaining * (gamma0 - 1)."""
    gm1 = frac_remaining * (2.0 * (math.sinh(0.5 * phi0) ** 2))
    return math.sqrt(gm1 * (gm1 + 2.0))


# --- Pressure / biosphere 0.1.1 side check ---
def air_density_rel(p_bar: float, t_k: float) -> float:
    """V7 biosphere 0.1.1 normalization: (pBar / P_REF_BAR) * (288 / T)."""
    return (p_bar / P_REF_BAR) * (T_BIO_REF / t_k)


def float_altitude_scaled_km(m_eff: float, scale: float) -> float | None:
    """Float altitude where (scale * rho_1976(h)) * V = m_eff."""
    rho_needed_unscaled = (m_eff / VOL_BUBBLE) / scale
    return altitude_for_density_km(rho_needed_unscaled)


def isothermal_float_km(rho_ground: float, t_k: float, m_eff: float) -> float:
    h_scale_km = (R_STAR * t_k / (M0_AIR * GRAVITY)) / 1000.0
    return h_scale_km * math.log((rho_ground * VOL_BUBBLE) / m_eff)


# --- Preset definitions ---
PRESETS = [
    ("1 kg @ 0.99c", 1.0, 1e-2),
    ("1 kg @ 0.999999c", 1.0, 1e-6),
    ("6,892 kg @ 0.999999c", M_HEAVY_ROUNDED, 1e-6),
]


def build_checks() -> list:
    checks = []

    def add(name: str, fn) -> None:
        checks.append((name, fn))

    def assert_rel(actual: float, expected: float, rel_tol: float, label: str = ""):
        if not math.isfinite(actual):
            return False, f"{label} nonfinite ({actual})"
        err = abs(actual - expected) / abs(expected) if expected != 0 else abs(actual)
        ok = err <= rel_tol
        return ok, f"{actual:.6g} vs {expected:.6g} (rel={err:.2e}, tol={rel_tol:.1e})"

    def assert_abs(actual: float, expected: float, abs_tol: float, label: str = ""):
        if not math.isfinite(actual):
            return False, f"{label} nonfinite ({actual})"
        err = abs(actual - expected)
        ok = err <= abs_tol
        return ok, f"{actual:.6g} vs {expected:.6g} (abs={err:.3g}, tol={abs_tol:.3g})"

    # --- Atmosphere monotonicity, round-trip, coverage ---
    def check_atmos_monotone():
        p_dec = all(ATMOS_P[i] > ATMOS_P[i + 1] for i in range(len(ATMOS_P) - 1))
        r_dec = all(ATMOS_RHO[i] > ATMOS_RHO[i + 1] for i in range(len(ATMOS_RHO) - 1))
        finite = all(math.isfinite(x) for x in ATMOS_Z + ATMOS_P + ATMOS_RHO + ATMOS_T)
        ok = p_dec and r_dec and finite and ATMOS_Z[0] == 0.0 and ATMOS_Z[-1] == 200.0
        return ok, f"{len(ATMOS_KNOTS)} knots 0..200 km, p_dec={p_dec}, rho_dec={r_dec}"

    def check_atmos_roundtrip():
        max_err = 0.0
        for z in [0.0, 12.5, 23.9, 46.5, 58.0, 62.0, 76.0, 86.0, 87.0, 104.9, 115.0, 150.0, 165.0, 200.0]:
            zp = altitude_for_pressure_km(pressure_pa(z))
            zr = altitude_for_density_km(density_kg_m3(z))
            if zp is None or zr is None:
                return False, f"None at z={z}"
            max_err = max(max_err, abs(zp - z), abs(zr - z))
        return max_err < 1e-9, f"max round-trip err={max_err:.2e} km"

    def check_atmos_sea_level():
        p0 = pressure_pa(0.0)
        r0 = density_kg_m3(0.0)
        col0 = column_above_kg_m2(0.0)
        ok = abs(p0 - 101325.0) < 1e-6 and abs(r0 - 1.2250) < 1e-4 and abs(col0 - 10332.27) < 0.1
        return ok, f"p0={p0:.1f} Pa, rho0={r0:.5f} kg/m^3, Sigma0={col0:.2f} kg/m^2"

    # --- Entry energy & canon controls (HB-160, HB-163, HB-165) ---
    def check_entry_energy():
        phi99 = rapidity_from_one_minus_beta(1e-2)
        phi6 = rapidity_from_one_minus_beta(1e-6)
        e6 = strike_energy(1.0, phi6)
        e_free = energy_per_free_kg(phi6)
        m_exact = FREE_MASS_MAX_KG / phi6
        e_heavy_exact = strike_energy(m_exact, phi6)
        e_heavy_round = strike_energy(M_HEAVY_ROUNDED, phi6)
        e99 = strike_energy(1.0, phi99)
        ok1, d1 = assert_rel(e6, 6.346e19, 1e-3, "HB-160")
        ok2, d2 = assert_rel(e_free, 8.748e18, 1e-3, "HB-163")
        ok3, d3 = assert_rel(e_heavy_exact, 4.374e23, 1e-3, "HB-165(exact)")
        ok4, d4 = assert_rel(e_heavy_round, 4.374e23, 1e-3, "HB-165(6892)")
        ok5, d5 = assert_rel(e99, 5.472e17, 1e-3, "HB-162")
        ok = ok1 and ok2 and ok3 and ok4 and ok5
        return ok, f"HB-160={e6:.4e}, HB-163={e_free:.4e}, HB-165 exact/round={e_heavy_exact:.4e}/{e_heavy_round:.4e}, HB-162={e99:.4e}"

    # --- Air columns and altitudes (HB-175..HB-178) ---
    def check_air_column():
        phi6 = rapidity_from_one_minus_beta(1e-6)
        u0_6 = math.sinh(phi6)
        u_stop = V_STOP_PROXY / C_LIGHT
        # HB-175: 1 kg, u0/100 marker vs exact 99% energy loss (gamma-1 = 0.01*(gamma0-1))
        c175 = stop_column(1.0, R_BUBBLE, u0_6, u0_6 / 100.0)
        z175, note175 = altitude_for_column_km(c175)
        u_e99 = u_for_energy_remaining(phi6, 0.01)
        c175_exact = stop_column(1.0, R_BUBBLE, u0_6, u_e99)
        # HB-176: 1 kg, u = 1 (10 km US 1976 knots give 162.8 km; 150-200 km coarse knot gives 165.0 km)
        c176 = stop_column(1.0, R_BUBBLE, u0_6, 1.0)
        z176, _ = altitude_for_column_km(c176)
        z176_coarse = _inv_log_interp([150.0, 200.0], [pressure_pa(150.0), pressure_pa(200.0)], c176 * GRAVITY)
        # HB-177: 1 kg, 1 km/s
        c177 = stop_column(1.0, R_BUBBLE, u0_6, u_stop)
        z177, _ = altitude_for_column_km(c177)
        # HB-178: 6,892 kg: u0/100, u=1, 1 km/s
        c178_99 = stop_column(M_HEAVY_ROUNDED, R_BUBBLE, u0_6, u0_6 / 100.0)
        z178_99, _ = altitude_for_column_km(c178_99)
        c178_u1 = stop_column(M_HEAVY_ROUNDED, R_BUBBLE, u0_6, 1.0)
        z178_u1, _ = altitude_for_column_km(c178_u1)
        c178_st = stop_column(M_HEAVY_ROUNDED, R_BUBBLE, u0_6, u_stop)
        z178_st, _ = altitude_for_column_km(c178_st)

        ok = (
            abs(c175 - 4.442e-6) / 4.442e-6 < 2e-3 and z175 is None and note175 == ">200 km"
            and abs(c175_exact - 3.920e-6) / 3.920e-6 < 2e-3
            and abs(c176 - 2.801e-5) / 2.801e-5 < 2e-3
            and z176 is not None and abs(z176 - 162.8) < 0.4
            and z176_coarse is not None and abs(z176_coarse - 165.0) < 0.3
            and abs(c177 - 4.234e-4) / 4.234e-4 < 2e-3 and z177 is not None and abs(z177 - 115.2) < 0.4
            and abs(c178_99 - 0.03062) / 0.03062 < 2e-3 and z178_99 is not None and abs(z178_99 - 87.2) < 0.4
            and abs(c178_u1 - 0.1931) / 0.1931 < 2e-3 and z178_u1 is not None and abs(z178_u1 - 76.4) < 0.4
            and abs(c178_st - 2.918) / 2.918 < 2e-3 and z178_st is not None and abs(z178_st - 58.0) < 0.4
        )
        return ok, (
            f"HB-175={c175:.3e}(exact99%={c175_exact:.3e},{note175}), "
            f"HB-176={c176:.3e}(10km={z176:.1f}km/50km={z176_coarse:.1f}km,res={z176-165.0:+.1f}km), "
            f"HB-177={c177:.3e}({z177:.1f}km), HB-178={c178_99:.4f}/{c178_u1:.3f}/{c178_st:.2f} "
            f"({z178_99:.1f}/{z178_u1:.1f}/{z178_st:.1f}km)"
        )

    def check_preset_099c_entry():
        phi99 = rapidity_from_one_minus_beta(1e-2)
        u0 = math.sinh(phi99)
        u_stop = V_STOP_PROXY / C_LIGHT
        u_e99 = u_for_energy_remaining(phi99, 0.01)
        c_u100 = stop_column(1.0, R_BUBBLE, u0, u0 / 100.0)
        c_e99 = stop_column(1.0, R_BUBBLE, u0, u_e99)
        c_u1 = stop_column(1.0, R_BUBBLE, u0, 1.0)
        c_st = stop_column(1.0, R_BUBBLE, u0, u_stop)
        z_u1, _ = altitude_for_column_km(c_u1)
        z_st, _ = altitude_for_column_km(c_st)
        # Note at 0.99c, u0/100 is far below u(99% energy shed)!
        ok = (
            c_u100 > c_e99 > c_u1 > 0
            and z_u1 is not None and 160.0 < z_u1 < 175.0
            and z_st is not None and 110.0 < z_st < 120.0
        )
        return ok, f"0.99c 1kg: u=1->{c_u1:.3e}({z_u1:.1f}km), 99%E->{c_e99:.3e}, u0/100->{c_u100:.3e}, 1km/s->{c_st:.3e}({z_st:.1f}km)"

    # --- Pressure side check (1.00000 bar vs 1.01325 bar at 288 K vs native 1976) ---
    def check_float_height():
        # Native unscaled 1976 (1.01325 bar, 288.15 K)
        h_1_nat = float_altitude_scaled_km(1.0, 1.0)
        h_1t_nat = float_altitude_scaled_km(1e3, 1.0)
        h_200t_nat = float_altitude_scaled_km(2e5, 1.0)
        h_heavy_nat = float_altitude_scaled_km(M_HEAVY_ROUNDED, 1.0)
        m_td_nat = RHO0_KG_M3 * VOL_BUBBLE

        # Biosphere 0.1.1 scaled at 1.01325 bar, 288 K (airRel = 1.0000) vs 1.00000 bar, 288 K (airRel = 0.98692)
        rel_std = air_density_rel(1.01325, 288.0)
        rel_1bar = air_density_rel(1.00000, 288.0)
        h_1_std = float_altitude_scaled_km(1.0, rel_std)
        h_1_1bar = float_altitude_scaled_km(1.0, rel_1bar)
        m_td_std = RHO_BIO_REF * rel_std * VOL_BUBBLE
        m_td_1bar = RHO_BIO_REF * rel_1bar * VOL_BUBBLE
        h_iso_std = isothermal_float_km(RHO_BIO_REF * rel_std, 288.0, 1.0)

        ok = (
            h_1_nat is not None and abs(h_1_nat - 104.9) < 0.2
            and h_1t_nat is not None and abs(h_1t_nat - 62.0) < 0.3
            and h_200t_nat is not None and abs(h_200t_nat - 23.9) < 0.3
            and h_heavy_nat is not None and abs(h_heavy_nat - 46.5) < 0.3
            and h_1_std is not None and abs(h_1_std - 104.9) < 0.2
            and h_1_1bar is not None and h_1_1bar < h_1_std and abs(h_1_std - h_1_1bar) < 0.2
            and abs(m_td_nat / 1e3 - 5131.0) < 2.0
            and abs(m_td_1bar / 1e3 - 5064.0) < 3.0
            and abs(h_iso_std - 130.0) < 1.5
        )
        return ok, (
            f"native/1.01325bar: 1kg={h_1_std:.2f}km, 1t={h_1t_nat:.2f}km, 200t={h_200t_nat:.2f}km, "
            f"6892kg={h_heavy_nat:.2f}km, td={m_td_std/1e3:.1f}t | "
            f"1.00000bar(rel={rel_1bar:.5f}): 1kg={h_1_1bar:.2f}km, td={m_td_1bar/1e3:.1f}t | iso={h_iso_std:.1f}km"
        )

    add("atmos.monotone", check_atmos_monotone)
    add("atmos.roundtrip", check_atmos_roundtrip)
    add("atmos.sea_level", check_atmos_sea_level)
    add("entry.energy", check_entry_energy)
    add("air.column", check_air_column)
    add("entry.preset_099c", check_preset_099c_entry)
    add("float.height", check_float_height)
    return checks


def print_pressure_side_check() -> None:
    print("--- Pressure side check (US 1976 scaled via V7 airDensityRel, T=288 K) ---")
    masses = [("1 kg (OB-229)", 1.0), ("1 t (HB-151)", 1e3), ("6,892 kg (HB-153)", M_HEAVY_ROUNDED), ("200 t (HB-152)", 2e5)]
    for p_bar in (1.01325, 1.00000):
        rel = air_density_rel(p_bar, 288.0)
        td_t = RHO_BIO_REF * rel * VOL_BUBBLE / 1e3
        iso_1kg = isothermal_float_km(RHO_BIO_REF * rel, 288.0, 1.0)
        floats = ", ".join(f"{lbl}={float_altitude_scaled_km(m, rel):.2f}km" for lbl, m in masses)
        print(f"  p={p_bar:.5f} bar (airRel={rel:.5f}): {floats}; touchdown={td_t:.1f} t; iso_1kg={iso_1kg:.1f} km")


def run_cli(argv: list[str]) -> int:
    if "--check" not in argv:
        print("Usage: python3 -I tools/landing_m0_ref.py --check", file=sys.stderr)
        return 2
    print_pressure_side_check()
    checks = build_checks()
    # run checks
    if not checks:
        print("FAIL empty-suite: zero checks registered")
        return 1
    passed = 0
    failed = 0
    for name, fn in checks:
        ok, detail = fn()
        if ok:
            print(f"PASS {name}: {detail}")
            passed += 1
        else:
            print(f"FAIL {name}: {detail}")
            failed += 1
    print(f"{passed} passed, {failed} failed")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    raise SystemExit(run_cli(sys.argv[1:]))
