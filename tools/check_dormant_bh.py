#!/usr/bin/env python3
"""Oracle for data/blackholes/dormant_bh.json (CLAUDE.md "Python": oracle).

Checks the curated file against the pinned Gaia DR4 table it was transcribed from:
  * the raw file's sha256 matches the pin recorded in dormant_bh.json;
  * every transcribed value (ids, position, parallax, bias, proper motion, masses,
    period, systemic velocity) equals the raw row;
  * every DR4 row with confidence_level 1 inside the mission sphere is present, and
    the nearest confirmed one beyond it;
  * distances follow distance_rule and positions the galactic frame (recomputed here
    with spherical trigonometry, not the rotation matrix the file was built with);
  * no object can come within 10 ly of the Sun inside 24,000 years.

Usage: python3 tools/check_dormant_bh.py [dormant_bh.json] [raw dir]
The raw dir defaults to data/raw/gaia_dr4 (fetched by tools/gaia_dr4_fetch.sh).
"""
import csv
import gzip
import hashlib
import json
import math
import os
import sys

LY_PER_PC = 3.261563777
C_KM_S = 299792.458
# North Galactic pole and the longitude of the north celestial pole (ICRS, J2000)
RA_GP, DEC_GP, L_NCP = math.radians(192.85948), math.radians(27.12825), math.radians(122.93192)


def fail(msg):
    print("FAIL", msg)
    sys.exit(1)


def close(a, b, rel=1e-6, what=""):
    if a is None or b is None:
        if a != b:
            fail(f"{what}: {a} != {b}")
        return
    if abs(a - b) > rel * max(1.0, abs(a), abs(b)):
        fail(f"{what}: {a} != {b}")


def num(s):
    return float(s) if s not in ("", None) else None


def galactic(ra_deg, dec_deg):
    ra, dec = math.radians(ra_deg), math.radians(dec_deg)
    sin_b = math.sin(dec) * math.sin(DEC_GP) + math.cos(dec) * math.cos(DEC_GP) * math.cos(ra - RA_GP)
    b = math.asin(sin_b)
    y = math.cos(dec) * math.sin(ra - RA_GP)
    x = math.sin(dec) * math.cos(DEC_GP) - math.cos(dec) * math.sin(DEC_GP) * math.cos(ra - RA_GP)
    l = L_NCP - math.atan2(y, x)
    return l, b


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "data/blackholes/dormant_bh.json"
    raw_dir = sys.argv[2] if len(sys.argv) > 2 else "data/raw/gaia_dr4"
    doc = json.load(open(path))
    raw = os.path.join(raw_dir, "bh_two_body_orbit.csv.gz")
    if not os.path.exists(raw):
        print(f"SKIP: {raw} missing (run tools/gaia_dr4_fetch.sh {raw_dir} bh_two_body_orbit)")
        return
    sha = hashlib.sha256(open(raw, "rb").read()).hexdigest()
    if sha != doc["raw_inputs"]["bh_two_body_orbit.csv.gz"]:
        fail(f"raw sha256 {sha} != pinned {doc['raw_inputs']['bh_two_body_orbit.csv.gz']}")
    rows = {r["source_id"]: r for r in csv.DictReader(gzip.open(raw, "rt"))}
    sphere = doc["mission_sphere_ly"]
    checked = 0
    groups = doc["within_sphere"] + doc["nearest_beyond_sphere"] + doc["candidates_within_sphere"]
    for e in groups:
        r = rows.get(e["gaia_dr4_source_id"]) or fail(f"{e['candidate_id']} not in raw table")
        w = e["candidate_id"]
        if r["gaia_black_hole_candidate_id"] != w:
            fail(f"{w}: candidate id {r['gaia_black_hole_candidate_id']}")
        if int(r["confidence_level"]) != e["confidence_level"]:
            fail(f"{w}: confidence level")
        for key, col in (("ra_deg", "ra"), ("dec_deg", "dec")):
            close(e["position"][key], num(r[col]), 1e-9, f"{w} {key}")
        close(e["parallax_mas"], num(r["parallax"]), 1e-8, f"{w} parallax")
        close(e["tentative_parallax_bias_mas"], num(r["tentative_parallax_bias"]), 1e-8, f"{w} bias")
        close(e["pm_mas_yr"]["pmra"], num(r["pmra"]), 1e-8, f"{w} pmra")
        close(e["pm_mas_yr"]["pmdec"], num(r["pmdec"]), 1e-8, f"{w} pmdec")
        close(e["bh_mass_msun"]["value"], num(r["m2"]), 1e-8, f"{w} m2")
        close(e["bh_mass_msun"]["p16"], num(r["m2_lower"]), 1e-8, f"{w} m2_lower")
        close(e["bh_mass_msun"]["p84"], num(r["m2_upper"]), 1e-8, f"{w} m2_upper")
        close(e["companion"]["mass_msun"]["value"], num(r["m1"]), 1e-8, f"{w} m1")
        close(e["orbit"]["period_d"], num(r["period"]), 1e-8, f"{w} period")
        if e["radial_velocity_source"] and e["radial_velocity_source"].startswith("bh_two_body_orbit"):
            close(e["radial_velocity_km_s"], num(r["center_of_mass_velocity"]), 1e-8, f"{w} rv")
        # distance from the corrected parallax (the minus sign is the DR4 convention)
        pc = num(r["parallax"]) - num(r["tentative_parallax_bias"])
        if pc / num(r["parallax_error"]) < 10:
            fail(f"{w}: parallax/error {pc / num(r['parallax_error']):.1f} < 10, distance_rule needs a prior")
        d = 1000.0 / pc * LY_PER_PC
        close(e["distance_ly"], d, 1e-7, f"{w} distance")
        l, b = galactic(num(r["ra"]), num(r["dec"]))
        xyz = [d * math.cos(b) * math.cos(l), d * math.cos(b) * math.sin(l), d * math.sin(b)]
        for i in range(3):
            if abs(e["xyz_ly_galactic"][i] - xyz[i]) > 1e-4 * d:
                fail(f"{w} xyz[{i}] {e['xyz_ly_galactic'][i]} vs {xyz[i]}")
        need = (d - 10.0) / 24000.0 * C_KM_S
        if need < 1000.0:
            fail(f"{w} could reach the Sun within 24,000 yr at {need:.0f} km/s")
        close(e["kinematics"]["speed_needed_km_s"], need, 1e-6, f"{w} speed needed")
        checked += 1
    # completeness: every confirmed row inside the sphere, and the nearest beyond
    conf = sorted((1000.0 / (num(r["parallax"]) - num(r["tentative_parallax_bias"])) * LY_PER_PC, sid)
                  for sid, r in rows.items() if r["confidence_level"] == "1")
    want_in = [sid for d, sid in conf if d <= sphere]
    got_in = [e["gaia_dr4_source_id"] for e in doc["within_sphere"]]
    if got_in != want_in:
        fail(f"within_sphere {got_in} != {want_in}")
    beyond = [sid for d, sid in conf if d > sphere][:1]
    if [e["gaia_dr4_source_id"] for e in doc["nearest_beyond_sphere"]] != beyond:
        fail("nearest_beyond_sphere")
    want_c = sorted(sid for sid, r in rows.items() if r["confidence_level"] == "2"
                    and 1000.0 / (num(r["parallax"]) - num(r["tentative_parallax_bias"])) * LY_PER_PC <= sphere)
    if sorted(e["gaia_dr4_source_id"] for e in doc["candidates_within_sphere"]) != want_c:
        fail("candidates_within_sphere")
    if doc["counts"]["confirmed"] != len(conf):
        fail("confirmed count")
    for e in doc["isolated"]:
        if e["speed_needed_km_s"] < 1000.0:
            fail(f"{e['name']} could reach the Sun")
    print(f"ok: {checked} DR4 rows match the pinned table (sha {sha[:12]}), "
          f"{len(want_in)} confirmed inside {sphere:g} ly, none can pass within 10 ly in 24,000 yr")


if __name__ == "__main__":
    main()
