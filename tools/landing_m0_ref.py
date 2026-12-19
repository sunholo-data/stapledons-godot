#!/usr/bin/env python3
"""R3-LOOP-LANDING-M0: independent stdlib oracle for where a relativistic pocket's energy lands in air.

Role: oracle (tools/python-allowlist.txt). Standard library only; run with `python3 -I`.
Covers M0.1 (atmosphere, entry controls, pressure side check), and will extend through M0.5.
"""
import math
import pathlib
import re
import sys

# --- Top-level single-line numeric inputs (targeted by G2 mutation drills) ---
C_LIGHT = 299792458.0          # m/s (higgs-bubble §1)
GRAVITY = 9.80665              # m/s^2 (standard gravity, US 1976 / higgs-bubble §1)
P_REF_BAR = 1.01325            # bar (biosphere 0.1.1 airDensityRel reference, V7)
SWEEP_FACTOR = 1.0             # M_trans = E / (SWEEP_FACTOR * c^2); exact 1D u_cm=1 gives sqrt(2)+1=2.414
SKIN_COUNT = 50.0              # shock formation length in relativistic ion skin depths (V28: 10..50, bracket 10..300)
SHEET_FACTOR = 1.0             # head-on 1D pile-up multiplier on gamma^2*(1+beta^2)
PROTON_GEV = 0.93827208816     # GeV (m_p c^2 = 938.272 MeV, higgs-bubble §1)
PROFILE_SCALE = 70.0           # g/cm^2 (Gaisser-Hillas lambda, V26)
LATERAL_SCALE = 80.0           # m (air shower Moliere radius scale at sea level, secondary/from memory)
INTERACTION_DEPTH = 45.0       # g/cm^2 (N-14 nuclear interaction length in air, secondary/from memory)
EXIT_U = 7.017923929582526     # u_0 = gamma*beta for 0.99c preset escape launch (§4.5)
BASK_RATE = 0.0203             # kg/yr basking free-mass rate at a Sun-like star (CONTRACT "Basking", V6)
EPSILON = 1.0e-10              # wall inelastic glow conversion fraction (HB-111)
RADIATED_SHARE = 0.30          # Design radiated fraction of strike energy (OQ-L11)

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
EPS0 = 8.8541878128e-12        # F/m
E_CHARGE = 1.602176634e-19     # C
AMU_KG = 1.66053906660e-27     # kg (atomic mass unit)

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


# --- M0.2: Bound A (driven shell & reflected plasma sheet) ---
def snowplow_cm_u(e_j: float, p_kg_m_s: float, m_swept_kg: float) -> float:
    """Exact relativistic energy-momentum snowplow bulk four-velocity u_cm = gamma_cm * beta_cm."""
    e_tot = e_j + m_swept_kg * (C_LIGHT ** 2)
    pc = p_kg_m_s * C_LIGHT
    m_inv_c2 = math.sqrt(max(0.0, e_tot * e_tot - pc * pc))
    return pc / m_inv_c2 if m_inv_c2 > 0.0 else float("inf")


def shell_transition_altitude_km(e_j: float, z_launch_km: float, tan_theta: float = 0.0) -> tuple[float, float]:
    """Solve int A_eff(z) dSigma = E / (SWEEP_FACTOR * c^2) downward from z_launch_km.

    Returns (z_trans_km, sigma_trans_kg_m2). When tan_theta == 0, reduces exactly to fixed-area A.
    """
    m_target = e_j / (SWEEP_FACTOR * (C_LIGHT ** 2))
    sig_launch = column_above_kg_m2(z_launch_km)
    if tan_theta == 0.0:
        sig_trans = sig_launch + m_target / AREA_BUBBLE
        z_t, _ = altitude_for_column_km(sig_trans)
        return (0.0 if z_t is None else z_t), sig_trans

    # Fine trapezoidal integration in dSigma downward from z_launch_km
    dz = 0.05  # km
    z_curr = z_launch_km
    sig_prev = sig_launch
    m_acc = 0.0
    while z_curr > 0.0:
        z_next = max(0.0, z_curr - dz)
        sig_next = column_above_kg_m2(z_next)
        dsig = sig_next - sig_prev
        z_mid = 0.5 * (z_curr + z_next)
        r_eff = R_BUBBLE + tan_theta * (z_launch_km - z_mid) * 1000.0
        a_eff = math.pi * r_eff * r_eff
        dm = a_eff * dsig
        if m_acc + dm >= m_target:
            frac = (m_target - m_acc) / dm if dm > 0 else 0.0
            z_hit = z_curr - frac * (z_curr - z_next)
            return z_hit, column_above_kg_m2(z_hit)
        m_acc += dm
        sig_prev = sig_next
        z_curr = z_next
    return 0.0, column_above_kg_m2(0.0)


def sheet_density_ratio(phi: float, dilution: float = 1.0) -> float:
    """Lab-frame reflected-to-ambient number density ratio: SHEET_FACTOR * cosh(2*phi) * dilution.

    Exact identity: beta / (beta_r - beta) = cosh(2*phi) = gamma^2 * (1 + beta^2) (no 1-beta cancellation).
    """
    return SHEET_FACTOR * math.cosh(2.0 * phi) * dilution


def sheet_thickness_m(track_length_m: float, phi: float) -> float:
    """Head-on lab-frame sheet thickness ahead of pocket after track_length_m: L / cosh(2*phi)."""
    return track_length_m / math.cosh(2.0 * phi)


def ion_skin_depth_m(rho: float, mass_amu: float = 28.0, charge_z: float = 1.0, f_ion: float = 1.0) -> float:
    """Ambient-frame ion skin depth c / omega_pi for species mass_amu, charge Z, ionisation fraction f_ion."""
    m_i = mass_amu * AMU_KG
    n_i = f_ion * (rho / m_i)
    omega_pi = math.sqrt(n_i * ((charge_z * E_CHARGE) ** 2) / (EPS0 * m_i))
    return C_LIGHT / omega_pi


def shock_formation_length_m(
    rho: float,
    gamma_rel: float,
    mass_amu: float = 28.0,
    charge_z: float = 1.0,
    f_ion: float = 1.0,
    skin_count: float | None = None,
) -> float:
    """Weibel-mediated relativistic ion shock formation length: N_skin * sqrt(gamma_rel) * (c / omega_pi)."""
    n_skin = SKIN_COUNT if skin_count is None else skin_count
    return n_skin * math.sqrt(gamma_rel) * ion_skin_depth_m(rho, mass_amu, charge_z, f_ion)


# --- M0.3: Bound B (air showers) & Discriminator ---
def reflected_nucleon_gev(phi: float, total: bool = True, sphere_mean: bool = False) -> float:
    """Reflected nucleon energy in GeV (lab frame).

    Pole kinetic = 2*sinh^2(phi)*m_p*c^2; sphere-averaged kinetic = sinh^2(phi)*m_p*c^2 (<cos^2 a> = 1/2).
    """
    sh = math.sinh(phi)
    ke = (1.0 if sphere_mean else 2.0) * sh * sh * PROTON_GEV
    return (ke + PROTON_GEV) if total else ke


def track_energy_weighted_mean_gev(phi0: float, sphere_mean: bool = True) -> float:
    """Energy-loss-weighted mean reflected kinetic energy per nucleon along deceleration from phi0 to rest.

    Exact analytical integral: <u^2>_E = (gamma0 - 1)*(gamma0 + 2) / 3.
    """
    g0 = math.cosh(phi0)
    u2_mean = (g0 - 1.0) * (g0 + 2.0) / 3.0
    return (1.0 if sphere_mean else 2.0) * u2_mean * PROTON_GEV


def xmax_superposition_g_cm2(e_nuc_gev: float, mass_a: int = 14) -> float:
    """Heitler-Matthews superposition X_max anchored to V26 Auger/MC proton scale (780 g/cm^2 at 10^18 eV, D_e=60)."""
    e_per_n = e_nuc_gev / float(mass_a)
    return 780.0 + 60.0 * math.log10(e_per_n / 1.0e9)


def gh_pdf(x_g_cm2: float, x0_g_cm2: float, xmax_g_cm2: float) -> float:
    """Normalized Gaisser-Hillas longitudinal calorimetric deposition PDF (Gamma(a+1, lambda))."""
    if x_g_cm2 <= x0_g_cm2:
        return 0.0
    a = (xmax_g_cm2 - x0_g_cm2) / PROFILE_SCALE
    t = (x_g_cm2 - x0_g_cm2) / PROFILE_SCALE
    if a <= 0.0:
        return 0.0
    log_p = a * math.log(t) - t - math.lgamma(a + 1.0) - math.log(PROFILE_SCALE)
    return math.exp(log_p) if log_p > -700.0 else 0.0


def _simpson_integrate(fn, lo: float, hi: float, n: int = 400) -> float:
    if hi <= lo:
        return 0.0
    if n % 2 == 1:
        n += 1
    h = (hi - lo) / n
    s = fn(lo) + fn(hi)
    for i in range(1, n):
        s += (4.0 if i % 2 == 1 else 2.0) * fn(lo + i * h)
    return s * h / 3.0


def shower_ground_fraction(x_inj_g_cm2: float, x_max_g_cm2: float, x_ground_g_cm2: float) -> float:
    """Remaining calorimetric shower energy fraction reaching x >= x_ground (1 - CDF of normalized GH)."""
    if x_ground_g_cm2 <= x_inj_g_cm2:
        return 1.0
    cdf = _simpson_integrate(lambda x: gh_pdf(x, x_inj_g_cm2, x_inj_g_cm2 + x_max_g_cm2), x_inj_g_cm2, x_ground_g_cm2, 600)
    return max(0.0, min(1.0, 1.0 - cdf))


def shower_pencil_radius_m(z_inj_km: float, gamma_eff: float, lateral_k: float = 1.5) -> float:
    """Ground containment radius (m): quadrature of mirror R, reflection angle ~1/gamma_eff, and EM lateral spread."""
    r_ang = (z_inj_km * 1000.0) / gamma_eff
    r_lat = lateral_k * LATERAL_SCALE
    return math.sqrt(R_BUBBLE * R_BUBBLE + r_ang * r_ang + r_lat * r_lat)


def nuclear_interaction_length_m(rho: float) -> float:
    """Hadronic interaction length in metres: (INTERACTION_DEPTH [g/cm^2] * 10 [kg/m^2 per g/cm^2]) / rho."""
    return (INTERACTION_DEPTH * 10.0) / rho


def local_scale_height_m(z_km: float) -> float:
    """Local atmospheric density scale height -dz / d(ln rho) in metres."""
    dz = 0.5
    z0 = max(Z_MIN_KM, z_km - dz)
    z1 = min(Z_MAX_KM, z_km + dz)
    return ((z1 - z0) * 1000.0) / math.log(density_kg_m3(z0) / density_kg_m3(z1))


# --- M0.4: Escape after stop (§4.5) ---
M_TRUE_KG = 200000.0           # kg (200 t ship contents ceiling (c) floor, §1)
V_ESC_EARTH = 11186.0          # m/s (HB-181)
A_CANON_DRIVE = 7.5e5 * 9.80665  # m/s^2 (higgs-bubble §5 canon drive, m_eff=1 kg)


def residual_u_after_column(m_eff: float, u0: float, sigma_kg_m2: float) -> float:
    """Overflow-safe inverse of §4.3: u1 = 1 / sinh(asinh(1/u0) + Sigma * A / m_eff)."""
    if sigma_kg_m2 <= 0.0:
        return u0
    s = math.asinh(1.0 / u0) + sigma_kg_m2 * AREA_BUBBLE / m_eff
    if s > 700.0:
        return 0.0
    if s > 20.0:
        return 2.0 * math.exp(-s)
    return 1.0 / math.sinh(s)


def kinetic_energy_from_u(m_eff: float, u: float) -> float:
    """Stable kinetic energy (gamma - 1) m c^2 = u^2 / (sqrt(1+u^2) + 1) * m c^2."""
    gm1 = (u * u) / (math.hypot(1.0, u) + 1.0)
    return gm1 * m_eff * (C_LIGHT ** 2)


def redeposited_energy_j(m_eff: float, u0: float, sigma_kg_m2: float) -> float:
    """Energy re-deposited into air by a failed launch over column sigma_kg_m2."""
    u1 = residual_u_after_column(m_eff, u0, sigma_kg_m2)
    return kinetic_energy_from_u(m_eff, u0) - kinetic_energy_from_u(m_eff, u1)


def launch_column_to_u(m_eff: float, u0: float, u_target: float = 1.0) -> float:
    delta = math.asinh(1.0 / u_target) - math.asinh(1.0 / u0)
    return (m_eff / AREA_BUBBLE) * delta


def min_mass_for_u_exit(sigma_path: float, u0: float, u_target: float = 1.0) -> float:
    """Minimum m_eff to retain u >= u_target after traversing column sigma_path."""
    delta = math.asinh(1.0 / u_target) - math.asinh(1.0 / u0)
    return sigma_path * AREA_BUBBLE / delta


def drive_hold_u_max(m_eff: float, a_m_s2: float, rho: float) -> float:
    """Maximum u = gamma*beta whose specular drag equals thrust m_eff * a (higgs-bubble §5)."""
    return math.sqrt((m_eff * a_m_s2) / (rho * (C_LIGHT ** 2) * AREA_BUBBLE))


def basking_years_for_mass(mass_kg: float) -> float:
    return mass_kg / BASK_RATE


# --- M0.5: Glow & prompt external light ---
F_IN_GLOW = 0.5                # inward fraction of wall glow (higgs-bubble §6)
SIGMA_SB = 5.670374419e-8      # W m^-2 K^-4 (Stefan-Boltzmann)
TAU_FLASH_S = 100.0            # s (OQ-L11 Design flash duration)
BURN_THRESHOLD_J_M2 = 1.0e5    # J/m^2 (§4.5 Design thermal burn threshold)
ETCH_THRESHOLD_J_M2 = 1.0e4    # J/m^2 (§4.5 Design soft X-ray dome etching threshold)
DOC_PATH = pathlib.Path("design_docs/planned/r3/loop-landing-contact.md")


def glow_inward_energy_gal_j(e_j: float) -> float:
    """§4.5 document galaxy-frame inward glow energy: eps * f_in * E_gal."""
    return EPSILON * F_IN_GLOW * e_j


def glow_mean_fluence_j_m2(e_j: float) -> float:
    """§4.5 document inward glow mean fluence over inner wall 4*pi*R^2 (forward pole = 4x)."""
    return glow_inward_energy_gal_j(e_j) / (4.0 * math.pi * R_BUBBLE * R_BUBBLE)


def glow_ship_proper_inward_energy_j(m_eff: float, phi0: float) -> float:
    """Literal ship-frame proper-time integral: eps * f_in * int K A dtau = eps * f_in * m c^2 ln((gamma0+1)/2)."""
    g0 = math.cosh(phi0)
    return EPSILON * F_IN_GLOW * m_eff * (C_LIGHT ** 2) * math.log(0.5 * (g0 + 1.0))


def glow_ship_proper_mean_fluence_j_m2(m_eff: float, phi0: float) -> float:
    return glow_ship_proper_inward_energy_j(m_eff, phi0) / (4.0 * math.pi * R_BUBBLE * R_BUBBLE)


def impact_temperature_k(rho: float, phi: float) -> float:
    """HB-180 greybody impact temperature T = (K / sigma)^(1/4), K = rho * u * (gamma - 1) * c^3."""
    u = math.sinh(phi)
    gm1 = 2.0 * (math.sinh(0.5 * phi) ** 2)
    k_flux = rho * u * gm1 * (C_LIGHT ** 3)
    return (k_flux / SIGMA_SB) ** 0.25


def safe_standoff_m(e_j: float, threshold_j_m2: float = BURN_THRESHOLD_J_M2) -> float:
    """Isotropic standoff radius for total radiated energy RADIATED_SHARE * E to fall to threshold."""
    return math.sqrt((RADIATED_SHARE * e_j) / (4.0 * math.pi * threshold_j_m2))


def prompt_fluence_j_m2(e_j: float, dist_m: float, dt_s: float, tau_flash_s: float = TAU_FLASH_S) -> float:
    """Stationary isotropic fluence over dt_s under uniform-rate release RADIATED_SHARE * E / tau_flash_s."""
    p_rad = RADIATED_SHARE * e_j / tau_flash_s
    return (p_rad * dt_s) / (4.0 * math.pi * dist_m * dist_m)


def ideal_escape_ship_fluence_j_m2(e_j: float, d0_m: float, beta: float, tau_flash_s: float = TAU_FLASH_S) -> float:
    """Ship-frame integrated fluence for an idealized instantaneous escape at speed beta away from a constant-power source.

    Includes relativistic Doppler dimming D^2 = (1-beta)/(1+beta) and inverse-square dilution along r(t) = d0 + beta*c*t.
    """
    p_rad = RADIATED_SHARE * e_j / tau_flash_s
    d_sq = (1.0 - beta) / (1.0 + beta)
    # Integral of dt / (d0 + v*t)^2 from 0 to tau = (1/v) * (1/d0 - 1/(d0 + v*tau))
    v = beta * C_LIGHT
    geom_int = (1.0 / v) * (1.0 / d0_m - 1.0 / (d0_m + v * tau_flash_s))
    return d_sq * (p_rad / (4.0 * math.pi)) * geom_int


def _parse_value_str(s: str) -> float:
    """Parse §9 numeric table strings like '4.189 × 10⁶', '1.000e6', '5,064', '0.02845'."""
    t = s.strip().replace(",", "").replace(" ", "")
    t = t.replace("−", "-")
    sup_map = str.maketrans("⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺", "0123456789-+")
    m = re.match(r"^([+-]?[0-9.]+)[×x]10([⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺]+)$", t)
    if m:
        return float(m.group(1)) * (10.0 ** int(m.group(2).translate(sup_map)))
    return float(t)


def compute_m0_rows() -> list[tuple[str, float, str]]:
    """Return authoritative (HB-ID, value, unit) list for all M0 check values (HB-183..HB-240)."""
    phi99 = rapidity_from_one_minus_beta(1e-2)
    phi6 = rapidity_from_one_minus_beta(1e-6)
    u0_6 = math.sinh(phi6)
    u0_99 = math.sinh(phi99)
    g6 = math.cosh(phi6)
    g99 = math.cosh(phi99)
    e_99 = strike_energy(1.0, phi99)
    e_1kg6 = strike_energy(1.0, phi6)
    e_heavy = strike_energy(M_HEAVY_ROUNDED, phi6)

    rel_1bar = air_density_rel(1.00000, 288.0)
    td_1bar = RHO_BIO_REF * rel_1bar * VOL_BUBBLE
    u_e99_6 = u_for_energy_remaining(phi6, 0.01)
    c175_ex = stop_column(1.0, R_BUBBLE, u0_6, u_e99_6)
    z176_10, _ = altitude_for_column_km(stop_column(1.0, R_BUBBLE, u0_6, 1.0))
    c_99_stop = stop_column(1.0, R_BUBBLE, u0_99, V_STOP_PROXY / C_LIGHT)
    z_99_stop, _ = altitude_for_column_km(c_99_stop)

    tan15 = math.tan(math.radians(15.0))
    z_a_99_f, _ = shell_transition_altitude_km(e_99, 167.7, 0.0)
    z_a_99_s, _ = shell_transition_altitude_km(e_99, 167.7, tan15)
    z_a_1k_f, _ = shell_transition_altitude_km(e_1kg6, 200.0, 0.0)
    z_a_1k_s, _ = shell_transition_altitude_km(e_1kg6, 200.0, tan15)
    z_a_hv_f, _ = shell_transition_altitude_km(e_heavy, 87.2, 0.0)
    z_a_hv_s, _ = shell_transition_altitude_km(e_heavy, 87.2, tan15)

    rho70 = density_kg_m3(70.0)
    rho150 = density_kg_m3(150.0)
    e_tr_6 = track_energy_weighted_mean_gev(phi6, True)
    e_tr_99 = track_energy_weighted_mean_gev(phi99, True)
    xm_6_tr = xmax_superposition_g_cm2(14.0 * e_tr_6, 14)
    xm_6_pl = xmax_superposition_g_cm2(14.0 * reflected_nucleon_gev(phi6, False, False), 14)
    z_xm_6, _ = altitude_for_column_km(xm_6_tr * 10.0)
    x_gnd = column_above_kg_m2(0.0) * 0.1
    fg_6_tr = shower_ground_fraction(0.003, xm_6_tr, x_gnd)
    fg_6_pl = shower_ground_fraction(0.003, xm_6_pl, x_gnd)

    s58 = column_above_kg_m2(58.0)
    s76 = column_above_kg_m2(76.0)
    s87 = column_above_kg_m2(87.0)
    s115 = column_above_kg_m2(115.2)
    sd58 = column_above_kg_m2(0.0) - s58
    sig_u1_99 = launch_column_to_u(1.0, EXIT_U, 1.0)
    u_esc = V_ESC_EARTH / C_LIGHT
    m_115_u1 = min_mass_for_u_exit(s115, EXIT_U, 1.0)
    m_58_u1 = min_mass_for_u_exit(s58, EXIT_U, 1.0)
    boost_58_u1 = m_58_u1 * math.asinh(EXIT_U)
    m_58_esc = min_mass_for_u_exit(s58, EXIT_U, u_esc)
    dz_restop_58 = launch_column_to_u(1.0, EXIT_U, V_STOP_PROXY / C_LIGHT) / density_kg_m3(58.0)
    m_dn_58 = min_mass_for_u_exit(sd58, EXIT_U, 1.0)

    return [
        ("HB-183", rel_1bar, "—"),
        ("HB-184", td_1bar, "kg"),
        ("HB-185", float_altitude_scaled_km(1.0, rel_1bar), "km"),
        ("HB-186", float_altitude_scaled_km(1e3, rel_1bar), "km"),
        ("HB-187", float_altitude_scaled_km(M_HEAVY_ROUNDED, rel_1bar), "km"),
        ("HB-188", float_altitude_scaled_km(2e5, rel_1bar), "km"),
        ("HB-189", c175_ex, "kg/m²"),
        ("HB-190", z176_10, "km"),
        ("HB-191", c_99_stop, "kg/m²"),
        ("HB-192", z_99_stop, "km"),
        ("HB-193", math.sqrt(2.0) - 1.0, "—"),
        ("HB-194", z_a_99_f, "km"),
        ("HB-195", z_a_99_s, "km"),
        ("HB-196", z_a_1k_f, "km"),
        ("HB-197", z_a_1k_s, "km"),
        ("HB-198", z_a_hv_f, "km"),
        ("HB-199", z_a_hv_s, "km"),
        ("HB-200", sheet_density_ratio(phi6, 1.0), "—"),
        ("HB-201", sheet_density_ratio(phi99, 1.0), "—"),
        ("HB-202", ion_skin_depth_m(rho70, 28.0, 1.0, 1.0), "m"),
        ("HB-203", shock_formation_length_m(rho70, g6, 28.0, 1.0, 1.0), "m"),
        ("HB-204", shock_formation_length_m(rho70, g6, 28.0, 1.0, 1e-4), "m"),
        ("HB-205", shock_formation_length_m(rho150, g6, 14.0, 1.0, 1.0), "m"),
        ("HB-206", e_tr_6, "GeV"),
        ("HB-207", e_tr_99, "GeV"),
        ("HB-208", xm_6_tr, "g/cm²"),
        ("HB-209", xm_6_pl, "g/cm²"),
        ("HB-210", z_xm_6, "km"),
        ("HB-211", fg_6_tr, "—"),
        ("HB-212", fg_6_pl, "—"),
        ("HB-213", shower_pencil_radius_m(87.2, g6), "m"),
        ("HB-214", shower_pencil_radius_m(162.8, g6), "m"),
        ("HB-215", shower_pencil_radius_m(167.7, g99) / 1000.0, "km"),
        ("HB-216", nuclear_interaction_length_m(rho70), "m"),
        ("HB-217", s58, "kg/m²"),
        ("HB-218", s76, "kg/m²"),
        ("HB-219", s87, "kg/m²"),
        ("HB-220", sig_u1_99, "kg/m²"),
        ("HB-221", residual_u_after_column(1.0, EXIT_U, s115) * C_LIGHT, "m/s"),
        ("HB-222", m_115_u1, "kg"),
        ("HB-223", m_58_u1, "kg"),
        ("HB-224", boost_58_u1, "kg"),
        ("HB-225", m_58_esc, "kg"),
        ("HB-226", dz_restop_58, "m"),
        ("HB-227", m_dn_58, "kg"),
        ("HB-228", drive_hold_u_max(1.0, A_CANON_DRIVE, density_kg_m3(58.0)) * C_LIGHT, "m/s"),
        ("HB-229", drive_hold_u_max(1.0, A_CANON_DRIVE, density_kg_m3(115.2)) * C_LIGHT, "m/s"),
        ("HB-230", basking_years_for_mass(phi99), "yr"),
        ("HB-231", basking_years_for_mass(m_115_u1 * phi99), "yr"),
        ("HB-232", basking_years_for_mass(boost_58_u1), "yr"),
        ("HB-233", glow_ship_proper_mean_fluence_j_m2(1.0, phi6), "J/m²"),
        ("HB-234", glow_ship_proper_mean_fluence_j_m2(M_HEAVY_ROUNDED, phi6), "J/m²"),
        ("HB-235", prompt_fluence_j_m2(e_heavy, 5.3e4, 1e-3, TAU_FLASH_S), "J/m²"),
        ("HB-236", prompt_fluence_j_m2(e_heavy, 1.0e3, 1e-3, TAU_FLASH_S), "J/m²"),
        ("HB-237", prompt_fluence_j_m2(e_1kg6, 1.1e5, 1e-3, TAU_FLASH_S), "J/m²"),
        ("HB-238", prompt_fluence_j_m2(e_1kg6, 1.0e3, 1e-3, TAU_FLASH_S), "J/m²"),
        ("HB-239", ideal_escape_ship_fluence_j_m2(e_heavy, 5.3e4, 0.99, TAU_FLASH_S), "J/m²"),
        ("HB-240", ideal_escape_ship_fluence_j_m2(e_heavy, 1.0e3, 0.99, TAU_FLASH_S), "J/m²"),
    ]


def parse_doc_m0_table(path: pathlib.Path) -> tuple[dict[str, tuple[float, str]], list[str]]:
    """Parse `### M0 check values` rows from design doc; returns ({id: (val, unit)}, errors)."""
    if not path.exists():
        return {}, [f"doc missing: {path}"]
    text = path.read_text(encoding="utf-8")
    marker = "### M0 check values"
    idx = text.find(marker)
    if idx < 0:
        return {}, [f"section '{marker}' not found in {path}"]
    section = text[idx:]
    rows: dict[str, tuple[float, str]] = {}
    errors: list[str] = []
    for line in section.splitlines():
        if line.startswith("| HB-"):
            parts = [p.strip() for p in line.strip("|").split("|")]
            if len(parts) < 4:
                errors.append(f"malformed row: {line}")
                continue
            hb_id, _, val_s, unit = parts[0], parts[1], parts[2], parts[3]
            if hb_id in rows:
                errors.append(f"duplicate ID {hb_id}")
                continue
            try:
                val = _parse_value_str(val_s)
            except ValueError:
                errors.append(f"unparseable value for {hb_id}: {val_s}")
                continue
            if not math.isfinite(val):
                errors.append(f"nonfinite value for {hb_id}")
                continue
            rows[hb_id] = (val, unit)
    return rows, errors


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

    # --- M0.2: Bound A driven shell, sheet density ratio, and shock formation checks ---
    def check_shell_transition():
        phi99 = rapidity_from_one_minus_beta(1e-2)
        phi6 = rapidity_from_one_minus_beta(1e-6)
        # Conservation check: exact 1D snowplow at M=(sqrt(2)-1)*E/c^2 gives u_cm=1; at M=E/c^2 gives u_cm=1/sqrt(3)
        e_ref = 1.0e20
        u_exact_1 = snowplow_cm_u(e_ref, e_ref / C_LIGHT, (math.sqrt(2.0) - 1.0) * e_ref / (C_LIGHT ** 2))
        u_at_ec2 = snowplow_cm_u(e_ref, e_ref / C_LIGHT, e_ref / (C_LIGHT ** 2))
        # Three presets: fixed area, near-zero spread limit, and 15 deg / 30 deg lateral spreading
        e_99 = strike_energy(1.0, phi99)
        e_1kg = strike_energy(1.0, phi6)
        e_heavy = strike_energy(M_HEAVY_ROUNDED, phi6)
        z_99_fix, sig_99 = shell_transition_altitude_km(e_99, 167.7, 0.0)
        z_99_spr, _ = shell_transition_altitude_km(e_99, 167.7, math.tan(math.radians(15.0)))
        z_1kg_fix, sig_1kg = shell_transition_altitude_km(e_1kg, 200.0, 0.0)
        z_1kg_zero, _ = shell_transition_altitude_km(e_1kg, 200.0, 1e-9)
        z_1kg_spr, _ = shell_transition_altitude_km(e_1kg, 200.0, math.tan(math.radians(15.0)))
        z_hvy_fix, sig_hvy = shell_transition_altitude_km(e_heavy, 87.2, 0.0)
        z_hvy_spr, _ = shell_transition_altitude_km(e_heavy, 87.2, math.tan(math.radians(15.0)))
        ok = (
            abs(u_exact_1 - 1.0) < 1e-12
            and abs(u_at_ec2 - 1.0 / math.sqrt(3.0)) < 1e-12
            and abs(sig_99 - 2.173e-4) / 2.173e-4 < 0.03
            and 115.0 < z_99_fix < 126.0 and z_99_spr > z_99_fix
            and abs(sig_1kg - 0.02248) / 0.02248 < 0.02
            and 85.0 < z_1kg_fix < 92.0
            and abs(z_1kg_zero - z_1kg_fix) < 0.05
            and z_1kg_spr > z_1kg_fix
            and abs(sig_hvy - 154.9) / 154.9 < 0.02
            and 25.0 < z_hvy_fix < 32.0
            and z_hvy_spr > z_hvy_fix
        )
        return ok, (
            f"u_cm(0.414E/c2)={u_exact_1:.6f}; "
            f"0.99c: {z_99_fix:.1f}km(spr {z_99_spr:.1f}km); "
            f"1kg@6n: {z_1kg_fix:.1f}km(zero {z_1kg_zero:.1f}km, spr {z_1kg_spr:.1f}km); "
            f"heavy: {z_hvy_fix:.1f}km(spr {z_hvy_spr:.1f}km)"
        )

    def check_sheet_ratio():
        phi99 = rapidity_from_one_minus_beta(1e-2)
        phi6 = rapidity_from_one_minus_beta(1e-6)
        r_99 = sheet_density_ratio(phi99, 1.0)
        r_6 = sheet_density_ratio(phi6, 1.0)
        dz_10km = sheet_thickness_m(1e4, phi6)
        # Diluted spherical factor over 10 km at 5 deg divergence
        r_lat = R_BUBBLE + 1e4 * math.tan(math.radians(5.0))
        dil = (R_BUBBLE / r_lat) ** 2
        r_6_dil = sheet_density_ratio(phi6, dil)
        ok = (
            abs(r_99 - 99.5) / 99.5 < 0.01
            and abs(r_6 - 1.0e6) / 1.0e6 < 0.01
            and abs(dz_10km - 0.010) / 0.010 < 0.01
            and 0 < r_6_dil < r_6
        )
        return ok, f"n_sheet/n_a: 0.99c={r_99:.2f}, 0.999999c={r_6:.4e} (diluted={r_6_dil:.2e}), dz(10km)={dz_10km*100:.2f}cm"

    def check_shock_length():
        rho70 = density_kg_m3(70.0)
        rho150 = density_kg_m3(150.0)
        d_n2_70 = ion_skin_depth_m(rho70, 28.0, 1.0, 1.0)
        d_n_70 = ion_skin_depth_m(rho70, 14.0, 1.0, 1.0)
        d_n2_150 = ion_skin_depth_m(rho150, 28.0, 1.0, 1.0)
        # Check exact rho^(-1/2) density scaling
        scale_ratio = (d_n2_150 / d_n2_70) / math.sqrt(rho70 / rho150)
        # Relativistic shock formation length at gamma=707.107 (70 km and 150 km) and weakly ionised (f_ion=1e-4)
        l_form_70 = shock_formation_length_m(rho70, 707.107, 28.0, 1.0, 1.0)
        l_form_70_weak = shock_formation_length_m(rho70, 707.107, 28.0, 1.0, 1e-4)
        l_form_150 = shock_formation_length_m(rho150, 707.107, 14.0, 1.0, 1.0)
        ok = (
            abs(d_n2_70 - 0.02845) / 0.02845 < 0.02
            and abs(d_n_70 - 0.01422) / 0.01422 < 0.02
            and abs(scale_ratio - 1.0) < 1e-12
            and abs(l_form_70 - 37.82) / 37.82 < 0.02
            and abs(l_form_70_weak / l_form_70 - 100.0) < 1e-9
            and 3500.0 < l_form_150 < 4000.0
        )
        return ok, (
            f"70km N2+: d_i={d_n2_70*100:.2f}cm (N+ {d_n_70*100:.2f}cm), L_form={l_form_70:.1f}m "
            f"(f_ion=1e-4: {l_form_70_weak:.0f}m); 150km N+: L_form={l_form_150:.0f}m; rho^-1/2 ratio={scale_ratio:.12f}"
        )

    # --- M0.3: Bound B & Discriminator checks ---
    def check_reflection_energy():
        phi6 = rapidity_from_one_minus_beta(1e-6)
        phi99 = rapidity_from_one_minus_beta(1e-2)
        e_pole_tot = reflected_nucleon_gev(phi6, total=True, sphere_mean=False)
        e_pole_ke = reflected_nucleon_gev(phi6, total=False, sphere_mean=False)
        e_sph_ke = reflected_nucleon_gev(phi6, total=False, sphere_mean=True)
        e_track_6 = track_energy_weighted_mean_gev(phi6, sphere_mean=True)
        e_track_99 = track_energy_weighted_mean_gev(phi99, sphere_mean=True)
        # Verify energy closure by quadrature: int_0^u0 (u / sqrt(1+u^2)) du == gamma0 - 1
        u0_6 = math.sinh(phi6)
        e_quad = _simpson_integrate(lambda u: u / math.sqrt(1.0 + u * u), 0.0, u0_6, 1000)
        e_exact = 2.0 * (math.sinh(0.5 * phi6) ** 2)
        # Nucleus (N-14, O-16) total energy vs per-nucleon
        e_n14_pole = 14.0 * e_pole_ke
        ok = (
            abs(e_pole_tot - 9.383e5) / 9.383e5 < 2e-3
            and abs(e_pole_tot - e_pole_ke - PROTON_GEV) < 1e-9
            and abs(e_sph_ke / e_pole_ke - 0.5) < 1e-12
            and abs(e_track_6 / e_sph_ke - 1.0 / 3.0) < 5e-3
            and abs(e_quad - e_exact) / e_exact < 1e-5
            and abs(e_n14_pole - 1.314e7) / 1.314e7 < 2e-3
            and 15.0 < e_track_99 < 20.0
        )
        return ok, (
            f"HB-60 pole={e_pole_tot:.4e}GeV, sph_ke={e_sph_ke:.4e}, track_mean_6n={e_track_6:.4e}GeV, "
            f"N14={e_n14_pole:.3e}GeV, track_mean_99={e_track_99:.2f}GeV, closure={abs(e_quad-e_exact)/e_exact:.1e}"
        )

    def check_shower_ground():
        phi6 = rapidity_from_one_minus_beta(1e-6)
        phi99 = rapidity_from_one_minus_beta(1e-2)
        # Check Auger/MC superposition controls at 10^18 eV (p=780, Fe=675 vs V26 680 g/cm^2)
        xm_p18 = xmax_superposition_g_cm2(1e9, 1)
        xm_fe18 = xmax_superposition_g_cm2(1e9, 56)
        # Per-preset N-14 showers (track-weighted sphere mean energy per nucleon)
        xm_6n = xmax_superposition_g_cm2(14.0 * track_energy_weighted_mean_gev(phi6, True), 14)
        xm_6n_pole = xmax_superposition_g_cm2(14.0 * reflected_nucleon_gev(phi6, False, False), 14)
        xm_99 = xmax_superposition_g_cm2(14.0 * track_energy_weighted_mean_gev(phi99, True), 14)
        x_gnd = column_above_kg_m2(0.0) * 0.1  # kg/m^2 -> g/cm^2 = 1033.23
        # Check normalization of GH PDF over [0, 3500] g/cm^2 and limiting depths
        norm_gh = _simpson_integrate(lambda x: gh_pdf(x, 0.0, xm_6n), 0.0, 3500.0, 1200)
        fg_lim0 = shower_ground_fraction(0.0, xm_6n, 0.0)
        fg_lim_inf = shower_ground_fraction(0.0, xm_6n, 4000.0)
        fg_6n = shower_ground_fraction(0.003, xm_6n, x_gnd)
        fg_6n_pole = shower_ground_fraction(0.003, xm_6n_pole, x_gnd)
        fg_99 = shower_ground_fraction(0.0001, xm_99, x_gnd)
        z_max_6n, _ = altitude_for_column_km(xm_6n * 10.0)
        z_max_99, _ = altitude_for_column_km(xm_99 * 10.0)
        ok = (
            abs(xm_p18 - 780.0) < 1e-9
            and abs(xm_fe18 - 675.1) < 1.0
            and abs(norm_gh - 1.0) < 1e-4
            and fg_lim0 == 1.0 and fg_lim_inf < 1e-9
            and 0.025 < fg_6n < 0.045
            and 0.05 < fg_6n_pole < 0.09
            and 0.0 < fg_99 < 0.005
            and z_max_6n is not None and 4.5 < z_max_6n < 5.5
            and z_max_99 is not None and 8.5 < z_max_99 < 9.5
        )
        return ok, (
            f"GH_norm={norm_gh:.6f}, Xgnd={x_gnd:.1f}g/cm2; "
            f"6n_track: Xmax={xm_6n:.1f}g/cm2({z_max_6n:.2f}km), fg={fg_6n:.4f} (pole Xmax={xm_6n_pole:.1f}, fg={fg_6n_pole:.4f}); "
            f"0.99c(extrap): Xmax={xm_99:.1f}({z_max_99:.2f}km), fg={fg_99:.5f}"
        )

    def check_shower_width():
        phi6 = rapidity_from_one_minus_beta(1e-6)
        phi99 = rapidity_from_one_minus_beta(1e-2)
        g6 = math.cosh(phi6)
        g99 = math.cosh(phi99)
        r_heavy = shower_pencil_radius_m(87.2, g6)
        r_1kg6 = shower_pencil_radius_m(162.8, g6)
        r_99 = shower_pencil_radius_m(167.7, g99)
        ok = (
            abs(r_heavy - 199.0) / 199.0 < 0.03
            and abs(r_1kg6 - 278.0) / 278.0 < 0.03
            and abs(r_99 - 23658.0) / 23658.0 < 0.02
        )
        return ok, f"R_pencil: heavy(87km)={r_heavy:.1f}m, 1kg@6n(163km)={r_1kg6:.1f}m, 1kg@0.99c(168km)={r_99/1000:.2f}km"

    def check_regime_length():
        # Discriminator across altitude bins: compare L_form, L_overlap (=H_rho), L_nuc
        rho70 = density_kg_m3(70.0)
        rho150 = density_kg_m3(150.0)
        lnuc_70 = nuclear_interaction_length_m(rho70)
        lnuc_150 = nuclear_interaction_length_m(rho150)
        h_70 = local_scale_height_m(70.0)
        h_150 = local_scale_height_m(150.0)
        lf_70_ion = shock_formation_length_m(rho70, 707.107, 28.0, 1.0, 1.0)
        lf_150_weak = shock_formation_length_m(rho150, 707.107, 14.0, 1.0, 1e-4)
        # Verify BOTH orderings occur:
        # 70 km ionised: L_form < L_overlap << L_nuc (Bound A supported under pre-ionisation)
        # 150 km weakly ionised: L_overlap < L_form << L_nuc (local shock formation fails; streams down / Bound B)
        ok = (
            abs(lnuc_70 - 5.433e6) / 5.433e6 < 0.02
            and lf_70_ion < h_70 < lnuc_70
            and h_150 < lf_150_weak < lnuc_150
        )
        return ok, (
            f"70km(ion): L_form={lf_70_ion:.1f}m < H={h_70:.0f}m << L_nuc={lnuc_70:.2e}m | "
            f"150km(weak): H={h_150:.0f}m < L_form={lf_150_weak:.2e}m << L_nuc={lnuc_150:.2e}m"
        )

    # --- M0.4: Escape after stop (§4.5) checks ---
    def check_escape_columns():
        # Zero-column, inverse §4.3 round-trip, overflow safety, up/down closure, and 58/76/87 km table
        sig_surf = column_above_kg_m2(0.0)
        u_zero = residual_u_after_column(1.0, EXIT_U, 0.0)
        sig_to_u1 = launch_column_to_u(1.0, EXIT_U, 1.0)
        u_rt = residual_u_after_column(1.0, EXIT_U, sig_to_u1)
        u_huge = residual_u_after_column(1.0, EXIT_U, sig_surf)
        # Rounded heights 58, 76, 87 km vs HB-178 (2.92, 0.193, 0.0306)
        s58 = column_above_kg_m2(58.0)
        s76 = column_above_kg_m2(76.0)
        s87 = column_above_kg_m2(87.0)
        sd58 = (pressure_pa(0.0) - pressure_pa(58.0)) / GRAVITY
        closure_err = abs((s58 + sd58) - sig_surf)
        ok = (
            u_zero == EXIT_U
            and abs(u_rt - 1.0) < 1e-12
            and u_huge == 0.0
            and closure_err < 1e-11
            and 2.85 < s58 < 3.00
            and 0.19 < s76 < 0.23
            and 0.030 < s87 < 0.035
        )
        return ok, (
            f"58/76/87km Sigma_up={s58:.3f}/{s76:.4f}/{s87:.4f} kg/m^2 "
            f"(HB-178 stops: 2.92@58.0km, 0.193@76.4km, 0.0306@87.2km); "
            f"closure={closure_err:.1e}, overflow_safe={u_huge}"
        )

    def check_escape_mass():
        phi_exit = math.asinh(EXIT_U)
        sig_u1_99 = launch_column_to_u(1.0, EXIT_U, 1.0)  # ~2.353e-5 kg/m^2
        u_esc = V_ESC_EARTH / C_LIGHT
        sig_esc_99 = launch_column_to_u(1.0, EXIT_U, u_esc)
        e_launch_99 = kinetic_energy_from_u(1.0, EXIT_U)

        # Stops: 115.2 km (1 kg @ 0.999999c), 115.3 km (1 kg @ 0.99c), 58.0 km (6,892 kg @ 0.999999c)
        sig_up_115 = column_above_kg_m2(115.2)
        sig_up_58 = column_above_kg_m2(58.0)
        sig_dn_58 = column_above_kg_m2(0.0) - sig_up_58
        sig_float = column_above_kg_m2(104.87)

        # Residual speeds & re-deposited energy for 1 kg @ 0.99c upward & downward
        v_res_115_up = residual_u_after_column(1.0, EXIT_U, sig_up_115) * C_LIGHT
        v_res_58_up = residual_u_after_column(1.0, EXIT_U, sig_up_58) * C_LIGHT
        redep_58_up = redeposited_energy_j(1.0, EXIT_U, sig_up_58)
        redep_115_dn = redeposited_energy_j(1.0, EXIT_U, column_above_kg_m2(0.0) - sig_up_115)
        # Renewed stop distance at 58 km for 1 kg @ 0.99c upward (column to 1 km/s divided by rho(58 km))
        dz_restop_58_m = launch_column_to_u(1.0, EXIT_U, V_STOP_PROXY / C_LIGHT) / density_kg_m3(58.0)

        # Minimum masses for u >= 1 and for v >= v_esc
        m_up_115_u1 = min_mass_for_u_exit(sig_up_115, EXIT_U, 1.0)
        m_up_115_esc = min_mass_for_u_exit(sig_up_115, EXIT_U, u_esc)
        m_up_58_u1 = min_mass_for_u_exit(sig_up_58, EXIT_U, 1.0)
        m_up_58_esc = min_mass_for_u_exit(sig_up_58, EXIT_U, u_esc)
        m_dn_58_u1 = min_mass_for_u_exit(sig_dn_58, EXIT_U, 1.0)

        # Boost costs (free kg) & brake at u=1 (phi=asinh(1))
        boost_115_u1 = m_up_115_u1 * phi_exit
        brake_115_u1 = m_up_115_u1 * math.asinh(1.0)
        boost_58_u1 = m_up_58_u1 * phi_exit
        boost_58_esc = m_up_58_esc * phi_exit

        # Ceiling (c) at 58 km: max(M_true, 2*rho*V)
        ceil_58 = max(M_TRUE_KG, 2.0 * density_kg_m3(58.0) * VOL_BUBBLE)

        # Canon drive-hold speed limit at 58 km and 115.2 km (m_eff=1 kg, a=7.5e5 g)
        v_hold_58 = drive_hold_u_max(1.0, A_CANON_DRIVE, density_kg_m3(58.0)) * C_LIGHT
        v_hold_115 = drive_hold_u_max(1.0, A_CANON_DRIVE, density_kg_m3(115.2)) * C_LIGHT

        ok = (
            abs(sig_u1_99 - 2.3534e-5) / 2.3534e-5 < 2e-3
            and v_res_115_up < V_ESC_EARTH  # 1 kg fails even at 115.2 km!
            and v_res_58_up == 0.0
            and abs(redep_58_up / e_launch_99 - 1.0) < 1e-12
            and abs(redep_115_dn / e_launch_99 - 1.0) < 1e-12
            and 0.8 < dz_restop_58_m < 1.5
            and abs(m_up_115_u1 - 18.02) / 18.02 < 0.01
            and 1.1 < m_up_115_esc < 1.4
            and abs(m_up_58_u1 - 124460.0) / 124460.0 < 0.01
            and m_up_58_u1 < ceil_58 and boost_58_u1 > FREE_MASS_MAX_KG
            and m_dn_58_u1 > 2000.0 * ceil_58
            and 700.0 < v_hold_58 < 850.0
            and 6.5e4 < v_hold_115 < 8.0e4
            and sig_float > 50.0 * sig_u1_99
        )
        return ok, (
            f"sig_u1(0.99c)={sig_u1_99:.3e}; 115km: v_res={v_res_115_up:.0f}m/s, m_u1={m_up_115_u1:.2f}kg(boost {boost_115_u1:.1f}+brake {brake_115_u1:.1f}kg), m_esc={m_up_115_esc:.2f}kg; "
            f"58km: restop={dz_restop_58_m:.2f}m, m_u1={m_up_58_u1/1e3:.1f}t(boost {boost_58_u1/1e3:.1f}t > 50t), m_esc={m_up_58_esc/1e3:.2f}t(boost {boost_58_esc/1e3:.1f}t), "
            f"down m_u1={m_dn_58_u1/1e3:.0f}t; v_hold(58/115)={v_hold_58:.0f}/{v_hold_115/1e3:.0f}km/s; wake_max={sig_u1_99:.2e}({sig_u1_99/sig_up_58:.1e} of 58km)"
        )

    def check_escape_years():
        phi99 = rapidity_from_one_minus_beta(1e-2)
        yrs_265 = basking_years_for_mass(phi99)
        yrs_53 = basking_years_for_mass(2.0 * phi99)
        m_up_115_u1 = min_mass_for_u_exit(column_above_kg_m2(115.2), EXIT_U, 1.0)
        yrs_115_boost = basking_years_for_mass(m_up_115_u1 * phi99)
        m_up_58_u1 = min_mass_for_u_exit(column_above_kg_m2(58.0), EXIT_U, 1.0)
        yrs_58_boost = basking_years_for_mass(m_up_58_u1 * phi99)
        days_ob232 = basking_years_for_mass(2.458e-5) * 365.25
        ok = (
            abs(yrs_265 - 130.38) < 0.5
            and abs(yrs_53 - 260.76) < 1.0
            and 2200.0 < yrs_115_boost < 2500.0
            and 1.55e7 < yrs_58_boost < 1.70e7
            and 0.3 < days_ob232 < 0.6
        )
        return ok, (
            f"2.65kg={yrs_265:.1f}yr, 5.3kg={yrs_53:.1f}yr, 115km_u1_boost={yrs_115_boost:.0f}yr, "
            f"58km_u1_boost={yrs_58_boost:.0f}yr, OB-232(24.6mg)={days_ob232:.2f}d"
        )

    # --- M0.5: Glow & prompt external light checks ---
    def check_glow_mean():
        phi99 = rapidity_from_one_minus_beta(1e-2)
        phi6 = rapidity_from_one_minus_beta(1e-6)
        e99 = strike_energy(1.0, phi99)
        e1k = strike_energy(1.0, phi6)
        ehv = strike_energy(M_HEAVY_ROUNDED, phi6)
        # Check all three §4.5 inward glow energies, means and 4x bow fluences, plus HB-180 temperature
        f99 = glow_mean_fluence_j_m2(e99)
        f179 = glow_mean_fluence_j_m2(e1k)
        f159 = glow_mean_fluence_j_m2(ehv)
        t180 = impact_temperature_k(density_kg_m3(150.0), phi6)
        # Ship-frame proper-time integral comparison
        f179_ship = glow_ship_proper_mean_fluence_j_m2(1.0, phi6)
        f159_ship = glow_ship_proper_mean_fluence_j_m2(M_HEAVY_ROUNDED, phi6)
        ok = (
            abs(EPSILON - 1.0e-10) < 1e-20  # HB-111 pinned
            and abs(f99 - 217.7) / 217.7 < 5e-3
            and abs(f179 - 2.525e4) / 2.525e4 < 5e-3
            and abs(f159 - 1.740e8) / 1.740e8 < 5e-3
            and abs(t180 - 2.65e7) / 2.65e7 < 5e-3
            and abs(f179_ship - 210.0) / 210.0 < 5e-3
            and abs(f159_ship - 1.448e6) / 1.448e6 < 5e-3
            and f159_ship > ETCH_THRESHOLD_J_M2  # heavy wrecks dome under BOTH frame readings
        )
        return ok, (
            f"gal mean: 0.99c={f99:.1f}, HB-179={f179:.3e}(bow {4*f179:.2e}), HB-159={f159:.3e}(bow {4*f159:.2e}), "
            f"HB-180={t180:.3e}K | ship-proper mean: 1kg={f179_ship:.1f}, heavy={f159_ship:.3e} J/m^2"
        )

    def check_prompt_fluence():
        phi6 = rapidity_from_one_minus_beta(1e-6)
        e1k = strike_energy(1.0, phi6)
        ehv = strike_energy(M_HEAVY_ROUNDED, phi6)
        # Stand-off distances from §4.5 (~3,900 km and ~320,000 km)
        r_safe_1k = safe_standoff_m(e1k) / 1000.0
        r_safe_hv = safe_standoff_m(ehv) / 1000.0
        # Causality: light travel time vs finite-accel motion in 1 ms (0.5 * a * t^2)
        t_light_53km_ms = (5.3e4 / C_LIGHT) * 1000.0
        d_accel_1ms_m = 0.5 * A_CANON_DRIVE * (1e-3 ** 2)
        # First-ms fluences (uniform 30% / 100 s lower bound on early rate)
        f_hv_b = prompt_fluence_j_m2(ehv, 5.3e4, 1e-3, TAU_FLASH_S)
        f_hv_a = prompt_fluence_j_m2(ehv, 1.0e3, 1e-3, TAU_FLASH_S)
        f_1k_b = prompt_fluence_j_m2(e1k, 1.1e5, 1e-3, TAU_FLASH_S)
        f_1k_a = prompt_fluence_j_m2(e1k, 1.0e3, 1e-3, TAU_FLASH_S)
        # Idealized instantaneous 0.99c escape ship-frame fluence (impossible in air per M0.4)
        f_ideal_hv_b = ideal_escape_ship_fluence_j_m2(ehv, 5.3e4, 0.99, TAU_FLASH_S)
        f_ideal_hv_a = ideal_escape_ship_fluence_j_m2(ehv, 1.0e3, 0.99, TAU_FLASH_S)
        # Dilution limit check: fluence falls as 1/d^2
        ratio_dil = prompt_fluence_j_m2(ehv, 2.0e4, 1e-3) / prompt_fluence_j_m2(ehv, 1.0e4, 1e-3)
        ok = (
            abs(r_safe_1k - 3892.0) / 3892.0 < 0.01
            and abs(r_safe_hv - 323081.0) / 323081.0 < 0.01
            and 0.15 < t_light_53km_ms < 0.20
            and 3.0 < d_accel_1ms_m < 4.5
            and abs(ratio_dil - 0.25) < 1e-12
            and abs(f_hv_b - 3.719e7) / 3.719e7 < 0.01
            and f_hv_a > f_hv_b > BURN_THRESHOLD_J_M2
            and f_1k_a > BURN_THRESHOLD_J_M2
            and f_ideal_hv_a > BURN_THRESHOLD_J_M2
            and f_ideal_hv_b < BURN_THRESHOLD_J_M2
        )
        return ok, (
            f"R_safe={r_safe_1k:.0f}/{r_safe_hv:.0f}km, t_light(53km)={t_light_53km_ms:.3f}ms, d_accel(1ms)={d_accel_1ms_m:.2f}m; "
            f"1ms heavy B/A={f_hv_b:.2e}/{f_hv_a:.2e}, 1kg B/A={f_1k_b:.2e}/{f_1k_a:.2e}, "
            f"ideal0.99c heavy B/A={f_ideal_hv_b:.2e}/{f_ideal_hv_a:.2e} J/m^2"
        )

    add("atmos.monotone", check_atmos_monotone)
    add("atmos.roundtrip", check_atmos_roundtrip)
    add("atmos.sea_level", check_atmos_sea_level)
    add("entry.energy", check_entry_energy)
    add("air.column", check_air_column)
    add("entry.preset_099c", check_preset_099c_entry)
    add("float.height", check_float_height)
    add("shell.transition", check_shell_transition)
    add("sheet.ratio", check_sheet_ratio)
    add("shock.length", check_shock_length)
    add("reflection.energy", check_reflection_energy)
    add("shower.ground", check_shower_ground)
    add("shower.width", check_shower_width)
    add("regime.length", check_regime_length)
    add("escape.columns", check_escape_columns)
    add("escape.mass", check_escape_mass)
    add("escape.years", check_escape_years)
    add("glow.mean", check_glow_mean)
    add("prompt.fluence", check_prompt_fluence)

    # --- Per-row cross-check against `### M0 check values` in loop-landing-contact.md ---
    expected_rows = compute_m0_rows()
    doc_rows, parse_errors = parse_doc_m0_table(DOC_PATH)
    expected_ids = {r[0] for r in expected_rows}

    def check_doc_coverage():
        extra = sorted(set(doc_rows.keys()) - expected_ids)
        missing = sorted(expected_ids - set(doc_rows.keys()))
        ok = (not parse_errors) and (not extra) and (not missing) and (len(doc_rows) == len(expected_rows))
        return ok, f"doc_rows={len(doc_rows)}, expected={len(expected_rows)}, missing={missing}, extra={extra}, errs={parse_errors}"

    add("doc.m0_table_coverage", check_doc_coverage)

    for hb_id, exp_val, exp_unit in expected_rows:
        def _make_row_check(hid=hb_id, ev=exp_val, eu=exp_unit):
            def _chk():
                if hid not in doc_rows:
                    return False, f"{hid} missing from doc"
                dv, du = doc_rows[hid]
                if du != eu:
                    return False, f"unit mismatch: doc '{du}' vs oracle '{eu}'"
                if not math.isfinite(ev) or not math.isfinite(dv):
                    return False, f"nonfinite: oracle={ev}, doc={dv}"
                rel = abs(dv - ev) / abs(ev) if ev != 0.0 else abs(dv)
                ok = rel <= 5e-3  # 4-sig-fig table rounding tolerance (0.5%)
                return ok, f"doc={dv:.6g} vs oracle={ev:.6g} {eu} (rel={rel:.2e})"
            return _chk
        add(f"row.{hb_id}", _make_row_check())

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
