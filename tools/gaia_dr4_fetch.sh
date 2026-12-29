#!/usr/bin/env bash
# Fetch Gaia DR4 tables for the star tiers, the worlds model and the exoplanet list
# (design_docs/planned/r3/gaia-dr4.md). Shell glue for downloads only (CLAUDE.md
# "Python"): every query runs as an async ADQL job on the ESA Gaia archive TAP
# service, the result is written gzip-compressed (gzip -n, so the bytes are
# reproducible for the same rows), and one provenance line per file is appended to
# PROVENANCE.tsv: name, UTC date, service URL, rows, bytes, sha256, ADQL.
#
# Usage: tools/gaia_dr4_fetch.sh [OUTDIR] [name ...]
#   OUTDIR defaults to data/raw/gaia_dr4 (untracked: data/raw is gitignored)
#   names default to every query below; pass names to fetch a subset.
#   COUNTS=1 runs only the count queries and prints them as JSON lines.
#
# The archive identifies no user: requests carry a generic client name only.
set -euo pipefail

TAP="${GAIA_TAP:-https://gea.esac.esa.int/tap-server/tap}"
UA="starmap-client/1.0"
OUT="${1:-data/raw/gaia_dr4}"; shift || true
mkdir -p "$OUT"
PROV="$OUT/PROVENANCE.tsv"
[ -f "$PROV" ] || printf 'name\tdate_utc\tservice\trows\tbytes\tsha256\tadql\n' > "$PROV"

# --- the queries -----------------------------------------------------------------
# Corrected parallax (DR4 docs, dr4-parallax-bias-correction):
#   parallax - tentative_parallax_bias   ("note the minus sign!")
# Small tables drive their joins (a join written from the 2-billion-row side, or an IN
# subquery, times out). exoplanet_* repeat a row when a source has two candidate rows.
# dr3_neighbourhood_8mas links each DR4 source to its DR3 source_id(s); GCNS (DR3 ids)
# is joined to it locally (joining from the DR3 side times out).
# The 8 mas superset mirrors GCNS's own input cut (Gaia Collaboration, Smart et al.
# 2021, A&A 649, A6: parallax > 8 mas before its classifier).
G4=gaiadr4.gaia_source
# DPAC's own rejection (DR4 known issues and the unreliable_astrometry definition): drop
# solutions flagged unreliable and the source-environment secondaries, whose errors are
# underestimated. NSS-origin astrometry (flag null) is kept. Counts of what this drops
# are in tools/gaia_dr4_counts.tsv. CLEAN is not a census cut: 81 of the 359 stars of
# nearest_stars_dynamics (10 pc) fail it (34 unreliable, 12 source-environment
# companions, 30 with their parallax only in the NSS tables), so gaia_source_8mas_flagged
# keeps the rest of the ϖ ≥ 8 mas, ϖ/σ ≥ 5 sources for the census to judge.
CLEAN="(g.unreliable_astrometry = 'False' OR g.unreliable_astrometry IS NULL) AND g.astrometry_origin <> 'gaia_source_environment'"
query_for() {
  case "$1" in
    bh_two_body_orbit) echo "SELECT * FROM gaiadr4.bh_two_body_orbit" ;;
    bh_xmatch) echo "SELECT b.source_id, b.gaia_black_hole_candidate_id, n.dr3_source_id, n.angular_distance, n.probable_match FROM gaiadr4.bh_two_body_orbit AS b JOIN gaiadr4.dr3_neighbourhood AS n ON n.source_id = b.source_id" ;;
    bh_gaia_source) echo "SELECT b.source_id, g.l, g.b, g.ref_epoch, g.radial_velocity, g.radial_velocity_error, g.ruwe, g.teff, g.phot_g_mean_mag, g.astrometry_origin FROM gaiadr4.bh_two_body_orbit AS b JOIN $G4 AS g ON g.source_id = b.source_id" ;;
    nearest_stars_dynamics) echo "SELECT * FROM gaiadr4.nearest_stars_dynamics" ;;
    gaia_source_8mas) echo "SELECT source_id, ref_epoch, ra, dec, ra_error, dec_error, l, b, parallax, parallax_error, parallax_over_error, tentative_parallax_bias, pmra, pmra_error, pmdec, pmdec_error, radial_velocity, radial_velocity_error, phot_g_mean_mag, phot_bp_mean_mag, phot_rp_mean_mag, bp_rp, ruwe, astrometric_excess_noise, astrometric_params, unreliable_astrometry, unreliable_g_photometry, astrometry_origin, teff, logg, mh, ap_origin, ag, distance_gspphot, phot_variable_flag FROM $G4 AS g WHERE g.parallax >= 8 AND $CLEAN AND g.source_id BETWEEN @LO@ AND @HI@" ;;
    gaia_source_8mas_flagged) echo "SELECT source_id, ref_epoch, ra, dec, ra_error, dec_error, l, b, parallax, parallax_error, parallax_over_error, tentative_parallax_bias, pmra, pmra_error, pmdec, pmdec_error, radial_velocity, radial_velocity_error, phot_g_mean_mag, phot_bp_mean_mag, phot_rp_mean_mag, bp_rp, ruwe, astrometric_excess_noise, astrometric_params, unreliable_astrometry, unreliable_g_photometry, astrometry_origin, teff, logg, mh, ap_origin, ag, distance_gspphot, phot_variable_flag FROM $G4 AS g WHERE g.parallax >= 8 AND g.parallax_over_error >= 5 AND NOT ($CLEAN) AND g.source_id BETWEEN @LO@ AND @HI@" ;;
    nss_no_gaia_source_8mas) echo "SELECT o.source_id, o.solution_type, o.ra, o.dec, o.parallax, o.parallax_error, o.pmra, o.pmdec, o.period, o.eccentricity, o.semi_major_axis, o.inclination, o.significance FROM gaiadr4.nss_two_body_orbit AS o LEFT OUTER JOIN $G4 AS g ON g.source_id = o.source_id WHERE o.parallax >= 8 AND g.parallax IS NULL AND o.source_id BETWEEN @LO@ AND @HI@" ;;
    nss_accel_no_gaia_source_8mas) echo "SELECT a.source_id, a.solution_type, a.ra, a.dec, a.parallax, a.parallax_error, a.pmra, a.pmdec, a.significance FROM gaiadr4.nss_acceleration_astro AS a LEFT OUTER JOIN $G4 AS g ON g.source_id = a.source_id WHERE a.parallax >= 8 AND g.parallax IS NULL AND a.source_id BETWEEN @LO@ AND @HI@" ;;
    dr3_neighbourhood_8mas) echo "SELECT n.source_id, n.dr3_source_id, n.angular_distance, n.magnitude_difference, n.proper_motion_propagation, n.probable_match FROM $G4 AS g JOIN gaiadr4.dr3_neighbourhood AS n ON n.source_id = g.source_id WHERE g.parallax >= 8 AND $CLEAN AND g.source_id BETWEEN @LO@ AND @HI@" ;;
    ap_8mas) echo "SELECT x.source_id, x.teff_gspphot, x.logg_gspphot, x.mh_gspphot, x.radius_gspphot, x.mass_gspphot, x.age_gspphot, x.radius_flame, x.radius_flame_lower, x.radius_flame_upper, x.lum_flame, x.lum_flame_lower, x.lum_flame_upper, x.mass_flame, x.mass_flame_lower, x.mass_flame_upper, x.age_flame, x.age_flame_lower, x.age_flame_upper, x.evolstage_flame, x.flags_flame, x.teff_espucd, x.spectraltype_espels FROM gaiadr4.ap_xp AS x JOIN $G4 AS g ON g.source_id = x.source_id WHERE g.parallax >= 8 AND $CLEAN AND x.source_id BETWEEN @LO@ AND @HI@" ;;
    ap_rvs_8mas) echo "SELECT r.source_id, r.teff_gspspec, r.logg_gspspec, r.mh_gspspec, r.feh_gspspec, r.alphafe_gspspec, r.flags_gspspec, r.age_flame_spec, r.age_flame_spec_lower, r.age_flame_spec_upper, r.mass_flame_spec, r.radius_flame_spec, r.lum_flame_spec, r.evolstage_flame_spec FROM gaiadr4.ap_rvs AS r JOIN $G4 AS g ON g.source_id = r.source_id WHERE g.parallax >= 8 AND $CLEAN AND r.source_id BETWEEN @LO@ AND @HI@" ;;
    nss_two_body_8mas) echo "SELECT o.source_id, o.solution_type, o.subtype, o.period, o.period_error, o.eccentricity, o.eccentricity_error, o.semi_major_axis, o.semi_major_axis_error, o.inclination, o.inclination_error, o.arg_periastron, o.pos_ascending_node, o.t_periastron, o.center_of_mass_velocity, o.semi_amplitude_primary, o.semi_amplitude_secondary, o.mass_ratio, o.mass_function, o.significance, o.parallax, o.parallax_error FROM gaiadr4.nss_two_body_orbit AS o WHERE o.parallax >= 8 AND o.source_id BETWEEN @LO@ AND @HI@" ;;
    nss_masses_8mas) echo "SELECT m.source_id, m.combination_method, m.m1, m.m1_lower, m.m1_upper, m.m2, m.m2_lower, m.m2_upper, m.fluxratio, m.exoplanet_candidate_hrd_proba, m.lowmass_candidate_hrd_proba, m.flag FROM gaiadr4.nss_masses AS m JOIN gaiadr4.nss_two_body_orbit AS o ON o.source_id = m.source_id WHERE o.parallax >= 8 AND m.source_id BETWEEN @LO@ AND @HI@" ;;
    exoplanet_candidates) echo "SELECT e.source_id, e.gaia_candidate_id, e.gaia_confirmed_id, e.known_system, e.origin, e.solution_type AS candidate_solution_type, e.comments, g.ra, g.dec, g.parallax, g.parallax_error, g.tentative_parallax_bias, g.phot_g_mean_mag, g.bp_rp, g.teff FROM gaiadr4.gaia_exoplanet_candidates AS e LEFT OUTER JOIN $G4 AS g ON g.source_id = e.source_id" ;;
    exoplanet_orbits) echo "SELECT o.* FROM gaiadr4.gaia_exoplanet_candidates AS e JOIN gaiadr4.nss_two_body_orbit AS o ON o.source_id = e.source_id" ;;
    exoplanet_masses) echo "SELECT m.* FROM gaiadr4.gaia_exoplanet_candidates AS e JOIN gaiadr4.nss_masses AS m ON m.source_id = e.source_id" ;;
    exoplanet_multiple_orbits) echo "SELECT o.* FROM gaiadr4.gaia_exoplanet_candidates AS e JOIN gaiadr4.nss_multiple_orbits AS o ON o.source_id = e.source_id" ;;
    *) return 1 ;;
  esac
}
ORDER=(bh_two_body_orbit bh_xmatch bh_gaia_source nearest_stars_dynamics gaia_source_8mas gaia_source_8mas_flagged nss_no_gaia_source_8mas nss_accel_no_gaia_source_8mas dr3_neighbourhood_8mas ap_8mas ap_rvs_8mas nss_two_body_8mas nss_masses_8mas exoplanet_candidates exoplanet_orbits exoplanet_masses exoplanet_multiple_orbits)

# --- async TAP job ---------------------------------------------------------------
# Anonymous jobs on the ESA archive are aborted after 60 s (measured 2026-12-15:
# "Maximum execution time (60 s) reached"), so a query whose text holds @LO@ and
# @HI@ runs in source_id ranges. A Gaia source_id carries its HEALPix level-12 index
# in bits 35 and up, so the range [k*2^57, (k+1)*2^57) is HEALPix level-1 pixel k
# (48 pixels; GAIA_LEVEL picks the starting level). A range that times out is split into
# its four children, down to GAIA_MAX_LEVEL (10). Rows are sorted by their first column (source_id) so the bytes do not
# depend on the archive's row order or on the split.
# Anonymous results are also capped at 50,000 rows (measured the same day: chunks
# came back with exactly 50,000), so a range that returns the cap is split as well.
P="${GAIA_PARALLEL:-4}"
CAP="${GAIA_ROW_CAP:-50000}"
MAXLVL="${GAIA_MAX_LEVEL:-10}"   # deepest split (level 10: 4^9 ranges per level-1 pixel)
# GAIA_RESUME=1 keeps the chunks of an interrupted run: a range whose CSV exists is not
# fetched again, and a range whose children exist is expanded into them.
run_job() {  # $1 = ADQL, $2 = output CSV; returns 1 on error
  local loc phase
  loc=$(curl -sS -A "$UA" -o /dev/null -w '%{redirect_url}' "$TAP/async" \
    --data-urlencode "REQUEST=doQuery" --data-urlencode "LANG=ADQL" \
    --data-urlencode "FORMAT=csv" --data-urlencode "PHASE=RUN" --data-urlencode "QUERY=$1") || return 1
  [ -n "$loc" ] || return 1
  while :; do
    phase=$(curl -sS -A "$UA" "$loc/phase") || return 1
    case "$phase" in
      COMPLETED) break ;;
      ERROR|ABORTED) return 1 ;;
      *) sleep 3 ;;
    esac
  done
  curl -sS -A "$UA" -L --fail -o "$2" "$loc/results/result"
}

# expand KEY LO STEP DEPTH DIR: print the ranges still to fetch under KEY (resume)
expand() {
  local key="$1" lo="$2" step="$3" depth="$4" dir="$5" i
  if [ -f "$dir/$key.csv" ]; then return 0; fi
  if ls "$dir/$key".*.csv >/dev/null 2>&1; then
    for i in 0 1 2 3; do expand "$key.$i" $(( lo + i * step / 4 )) $(( step / 4 )) $(( depth + 1 )) "$dir"; done
  else echo "$key:$lo:$step:$depth"; fi
}

# run_chunked TEMPLATE DIR: one CSV per range in DIR (names sort in sky order)
run_chunked() {
  local tpl="$1" dir="$2" todo=() next=() item key lo step depth i n
  mkdir -p "$dir"
  # start at HEALPix level GAIA_LEVEL (0: 12 ranges, 1: 48, 2: 192, 3: 768)
  local lvl="${GAIA_LEVEL:-1}" w=576460752303423488 np=12 j
  for j in $(seq 1 "$lvl"); do w=$(( w / 4 )); np=$(( np * 4 )); done
  for i in $(seq 0 $(( np - 1 ))); do
    if [ "${GAIA_RESUME:-0}" = 1 ]; then
      while IFS= read -r item; do todo+=("$item"); done < <(expand "$(printf '%02d' "$i")" $(( i * w )) "$w" "$lvl" "$dir")
    else todo+=("$(printf '%02d' "$i"):$(( i * w )):$w:$lvl"); fi
  done
  echo "  $(ls "$dir" | grep -c 'csv$') ranges kept, ${#todo[@]} to fetch" >&2
  while [ ${#todo[@]} -gt 0 ]; do
    next=(); n=0
    for item in "${todo[@]}"; do
      IFS=: read -r key lo step depth <<< "$item"
      ( q="${tpl//@LO@/$lo}"; q="${q//@HI@/$(( lo + step - 1 ))}"
        if run_job "$q" "$dir/$key.part" && [ $(( $(wc -l < "$dir/$key.part") - 1 )) -lt "$CAP" ]; then
          mv "$dir/$key.part" "$dir/$key.csv"; else rm -f "$dir/$key.part"; touch "$dir/$key.fail"; fi ) &
      n=$(( n + 1 )); [ $(( n % P )) -eq 0 ] && wait
    done
    wait
    for item in "${todo[@]}"; do
      IFS=: read -r key lo step depth <<< "$item"
      if [ -f "$dir/$key.fail" ]; then
        rm -f "$dir/$key.fail"
        [ "$depth" -lt "$MAXLVL" ] || { echo "range $key still fails at level $MAXLVL" >&2; return 1; }
        echo "  split $key (level $depth timed out or hit the row cap)" >&2
        for i in 0 1 2 3; do next+=("$key.$i:$(( lo + i * step / 4 )):$(( step / 4 )):$(( depth + 1 ))"); done
      fi
    done
    if [ ${#next[@]} -gt 0 ]; then todo=("${next[@]}"); else todo=(); fi
  done
}

# merge DIR OUT: one header, rows sorted by source_id
merge_chunks() {
  local first; first=$(ls "$1"/*.csv | head -1)
  head -1 "$first" > "$2"
  for f in "$1"/*.csv; do tail -n +2 "$f"; done | LC_ALL=C sort -t, -k1,1n -s >> "$2"
}

if [ "${COUNTS:-0}" = 1 ]; then
  # counts file: label<TAB>ADQL, one per line; chunked when the ADQL holds @LO@/@HI@
  exec 3< "${COUNTS_FILE:-tools/gaia_dr4_counts.tsv}"
  while IFS=$'\t' read -r label adql <&3; do
    [ -z "$label" ] && continue
    case "$label" in \#*) continue ;; esac
    d="$OUT/.count.$label"; rm -rf "$d"
    whole="${adql//@LO@/0}"; whole="${whole//@HI@/6917529027641081855}"
    mkdir -p "$d"
    if run_job "$whole" "$d/all.csv"; then :
    elif [[ "$adql" == *@LO@* ]]; then rm -rf "$d"; run_chunked "$adql" "$d" || { echo "{\"label\":\"$label\",\"error\":\"timeout\"}"; continue; }
    else mkdir -p "$d"; run_job "$adql" "$d/all.csv" || { echo "{\"label\":\"$label\",\"error\":\"timeout\"}"; continue; }; fi
    n=0; for f in "$d"/*.csv; do n=$(( n + $(tail -n +2 "$f" | tr -d '\r\n') )); done
    chunks=$(ls "$d"/*.csv | wc -l | tr -d ' ')
    rm -rf "$d"
    printf '{"label":"%s","count":%s,"chunks":%s,"adql":"%s"}\n' "$label" "$n" "$chunks" "$adql"
  done
  exit 0
fi

if [ $# -gt 0 ]; then names=("$@"); else names=("${ORDER[@]}"); fi
for name in "${names[@]}"; do
  adql=$(query_for "$name") || { echo "unknown query $name" >&2; exit 2; }
  tmp="$OUT/.$name.csv"; d="$OUT/.$name.d"; [ "${GAIA_RESUME:-0}" = 1 ] || rm -rf "$d"
  echo "fetch $name ..." >&2
  if [[ "$adql" == *@LO@* ]]; then
    run_chunked "$adql" "$d" || { echo "  $name incomplete; rerun with GAIA_RESUME=1" >&2; exit 1; }
    merge_chunks "$d" "$tmp"; rm -rf "$d"
  else run_job "$adql" "$tmp" || { echo "  $name failed (timeout?)" >&2; exit 1; }; fi
  rows=$(( $(wc -l < "$tmp") - 1 ))
  gzip -n -9 -c "$tmp" > "$OUT/$name.csv.gz"; rm -f "$tmp"
  bytes=$(wc -c < "$OUT/$name.csv.gz" | tr -d ' ')
  sha=$(shasum -a 256 "$OUT/$name.csv.gz" | cut -d' ' -f1)
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name.csv.gz" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    "$TAP/async" "$rows" "$bytes" "$sha" "$adql" >> "$PROV"
  echo "  $name: $rows rows, $bytes bytes, sha256 $sha" >&2
done
