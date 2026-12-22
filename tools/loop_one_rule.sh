#!/bin/sh
# LL-21 M2 (R3-LOOP-ONE-RULE-SET-M2): source and pin guards.
# Run A implements fingerprintStable (OR-12) and noBuildProject (OR-14).
# Run D adds sweepOnlyGeneral (OR-13).
# Run E adds society (society selector cleanup).
# Run H adds noLegacyBranches (OR-11).
# M3b Run H extends noLegacyBranches with the one-measured-catalogue guard (OR-16).

set -u

BASE_COMMIT="3de0522d"

fail() {
  echo "loop-one-rule: FAIL $*" >&2
  exit 1
}

check_fingerprint_stable() {
  target="${1:-sim/loop/types.ail}"
  [ -r "$target" ] || fail "fingerprintStable cannot read $target"

  base_src=$(git show "${BASE_COMMIT}:sim/loop/types.ail") || fail "fingerprintStable cannot read ${BASE_COMMIT}:sim/loop/types.ail"
  base_lines=$(printf '%s\n' "$base_src" | grep -nE '(kernelVersion|rulesFingerprint)\(\)') || fail "fingerprintStable missing base literals"
  work_lines=$(grep -nE '(kernelVersion|rulesFingerprint)\(\)' "$target") || fail "fingerprintStable missing literals in $target"

  expected=$(printf '%s\n%s' \
    '21:export pure func kernelVersion() -> string = "loop-kernel-0.2.0"' \
    '24:export pure func rulesFingerprint() -> string = "a529491958e80445"')

  if [ "$base_lines" != "$expected" ]; then
    echo "loop-one-rule: FAIL fingerprintStable base mismatch:" >&2
    printf 'expected:\n%s\nbase:\n%s\n' "$expected" "$base_lines" >&2
    exit 1
  fi

  if [ "$work_lines" != "$base_lines" ]; then
    echo "loop-one-rule: FAIL fingerprintStable literal drift in $target:" >&2
    printf 'expected:\n%s\ngot:\n%s\n' "$base_lines" "$work_lines" >&2
    exit 1
  fi

  printf '%s\n' "$work_lines"
  echo "loop-one-rule: fingerprintStable ok ($target)"
}

check_no_build_project() {
  ctrl1_rc=0
  git grep -nP '\blegal\b' -- sim/loop/actions.ail >/dev/null || ctrl1_rc=$?
  [ "$ctrl1_rc" -eq 0 ] || fail "noBuildProject positive control failed: legal not found in sim/loop/actions.ail (rc $ctrl1_rc)"

  ctrl2_rc=0
  git grep -nP '\bstepVoice\b' -- sim/loop/step.ail >/dev/null || ctrl2_rc=$?
  [ "$ctrl2_rc" -eq 0 ] || fail "noBuildProject positive control failed: stepVoice not found in sim/loop/step.ail (rc $ctrl2_rc)"

  # Note: sim/loop/actions.ail imports buildActions from stapledons/sim/loop/tech (R3-LOOP-TECH);
  # the retired hot-radiators build project remains forbidden (buildAction/buildKey/buildRadiators/
  # radiatorsOnline anywhere in actions.ail or step.ail, buildActions in step.ail, local func
  # buildActions in actions.ail, or importing buildActions from anything other than sim/loop/tech).
  rc=0
  hits=$(git grep -nP '\b(buildAction|buildKey|buildRadiators|radiatorsOnline)\b' -- sim/loop/actions.ail sim/loop/step.ail) || rc=$?
  [ "$rc" -le 1 ] || fail "noBuildProject git grep error (rc $rc)"

  rc2=0
  hits2=$(git grep -nP '\bbuildActions\b' -- sim/loop/step.ail) || rc2=$?
  [ "$rc2" -le 1 ] || fail "noBuildProject git grep error (rc $rc2)"

  rc3=0
  hits3=$(git grep -nP '\bfunc[[:space:]]+buildActions\b' -- sim/loop/actions.ail) || rc3=$?
  [ "$rc3" -le 1 ] || fail "noBuildProject git grep error (rc $rc3)"

  rc4=0
  hits4=$(git grep -nP '\bimport[[:space:]].*\bbuildActions\b' -- sim/loop/actions.ail) || rc4=$?
  [ "$rc4" -le 1 ] || fail "noBuildProject git grep error (rc $rc4)"
  if [ -n "$hits4" ]; then
    hits4=$(printf '%s\n' "$hits4" | grep -v 'stapledons/sim/loop/tech' || true)
  fi

  all_hits=$(printf '%s\n%s\n%s\n%s\n' "$hits" "$hits2" "$hits3" "$hits4" | sed '/^$/d')
  if [ -n "$all_hits" ]; then
    echo "loop-one-rule: FAIL noBuildProject found radiator-project identifiers:" >&2
    printf '%s\n' "$all_hits" >&2
    exit 1
  fi
  echo "loop-one-rule: noBuildProject ok (controls: legal, stepVoice)"
  return 0
}

check_sweep_only_general() {
  ctrl1_rc=0
  git grep -nP '\bsweepRun\b' -- sim/loop/step.ail >/dev/null || ctrl1_rc=$?
  [ "$ctrl1_rc" -eq 0 ] || fail "sweepOnlyGeneral positive control failed: sweepRun not found in sim/loop/step.ail (rc $ctrl1_rc)"

  ctrl2_rc=0
  git grep -nP '\blensSweepWith\b' -- sim/loop/step.ail >/dev/null || ctrl2_rc=$?
  [ "$ctrl2_rc" -eq 0 ] || fail "sweepOnlyGeneral positive control failed: lensSweepWith not found in sim/loop/step.ail (rc $ctrl2_rc)"

  rc=0
  hits=$(git grep -nP '\b(sweepStepD196|sweptNow|lensSweep)\b' -- sim/loop/step.ail) || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "loop-one-rule: FAIL sweepOnlyGeneral found legacy sweep identifiers in sim/loop/step.ail:" >&2
    printf '%s\n' "$hits" >&2
    exit 1
  elif [ "$rc" -eq 1 ]; then
    echo "loop-one-rule: sweepOnlyGeneral ok (controls: sweepRun, lensSweepWith)"
    return 0
  else
    echo "loop-one-rule: FAIL sweepOnlyGeneral git grep error (rc $rc)" >&2
    exit "$rc"
  fi
}

check_society() {
  ctrl1_rc=0
  git grep -nP '\bscalarAt\b' -- sim/loop/society.ail >/dev/null || ctrl1_rc=$?
  [ "$ctrl1_rc" -eq 0 ] || fail "society positive control failed: scalarAt not found in sim/loop/society.ail (rc $ctrl1_rc)"

  ctrl2_rc=0
  git grep -nP '\bsocietySupportAt\b' -- sim/loop/society.ail >/dev/null || ctrl2_rc=$?
  [ "$ctrl2_rc" -eq 0 ] || fail "society positive control failed: societySupportAt not found in sim/loop/society.ail (rc $ctrl2_rc)"

  rc=0
  hits=$(git grep -nP '\b(societyRulesScalar|societyRulesFactions|societyRulesNow|useFactions|effectiveSigma)\b' -- sim/loop/society.ail) || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "loop-one-rule: FAIL society found legacy selector identifiers in sim/loop/society.ail:" >&2
    printf '%s\n' "$hits" >&2
    exit 1
  elif [ "$rc" -eq 1 ]; then
    echo "loop-one-rule: society ok (controls: scalarAt, societySupportAt)"
    return 0
  else
    echo "loop-one-rule: FAIL society git grep error (rc $rc)" >&2
    exit "$rc"
  fi
}

check_no_legacy_branches() {
  ctrl1_rc=0
  git grep -nP '\.testDilemmaAt\b|\btestDilemmaAt: ' -- sim/loop >/dev/null || ctrl1_rc=$?
  [ "$ctrl1_rc" -eq 0 ] || fail "noLegacyBranches positive control failed: testDilemmaAt not found in sim/loop (rc $ctrl1_rc)"

  ctrl2_rc=0
  git grep -nP '\.setup\.opening\b' -- sim/loop >/dev/null || ctrl2_rc=$?
  [ "$ctrl2_rc" -eq 0 ] || fail "noLegacyBranches positive control failed: setup opening read not found in sim/loop (rc $ctrl2_rc)"

  F='surveyRules|hopSpeeds|chartFinds|sweepCards|voyageView|holeHunt|counselRules|societyRules|contactRules|hotRadiators|beacons'
  rc=0
  hits=$(git grep -nP "\.($F)\b|(?<!loop-far-)\b($F): " -- sim/loop sim/tools mk tools) || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "loop-one-rule: FAIL noLegacyBranches found folded setup fields or readers:" >&2
    printf '%s\n' "$hits" >&2
    exit 1
  elif [ "$rc" -ne 1 ]; then
    echo "loop-one-rule: FAIL noLegacyBranches git grep error (rc $rc)" >&2
    exit "$rc"
  fi

  check_no_build_project
  check_sweep_only_general
  check_society

  ctrl3_rc=0
  git grep -nF 'isMeasured(' -- sim/loop/truth.ail >/dev/null || ctrl3_rc=$?
  [ "$ctrl3_rc" -eq 0 ] || fail "noLegacyBranches positive control failed: isMeasured( not found in sim/loop/truth.ail (rc $ctrl3_rc)"

  ctrl4_rc=0
  git grep -nF 'reach-100pc-4' -- sim/loop/catalogue.ail >/dev/null || ctrl4_rc=$?
  [ "$ctrl4_rc" -eq 0 ] || fail "noLegacyBranches positive control failed: reach-100pc-4 not found in sim/loop/catalogue.ail (rc $ctrl4_rc)"

  cat_rc=0
  cat_hits=$(git grep -nP '\b((radio|cells|planets)Rules|catalogue[A]s|(measured|radio|cells)Id|truth[12]|(radio|cell)check)\b|\breach-100[p]c\b(?!-4\b)' -- sim mk tools) || cat_rc=$?
  if [ "$cat_rc" -eq 0 ]; then
    echo "loop-one-rule: FAIL noLegacyBranches found retired catalogue ids, predicates or probes:" >&2
    printf '%s\n' "$cat_hits" >&2
    exit 1
  elif [ "$cat_rc" -ne 1 ]; then
    echo "loop-one-rule: FAIL noLegacyBranches catalogue git grep error (rc $cat_rc)" >&2
    exit "$cat_rc"
  fi

  echo "loop-one-rule: noLegacyBranches ok (controls: testDilemmaAt, setup opening, isMeasured(, reach-100pc-4; 0 folded/catalogue hits; X/Y/Zs ok)"
}

case "${1:-}" in
  fingerprintStable) check_fingerprint_stable "${2:-}" ;;
  noBuildProject) check_no_build_project ;;
  sweepOnlyGeneral) check_sweep_only_general ;;
  society) check_society ;;
  noLegacyBranches) check_no_legacy_branches ;;
  *) echo "usage: sh tools/loop_one_rule.sh {fingerprintStable [path]|noBuildProject|sweepOnlyGeneral|society|noLegacyBranches}" >&2; exit 1 ;;
esac
