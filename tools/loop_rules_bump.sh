#!/bin/sh
# LL-21 OR-9: exercise the HEAD/base guard with planted literals and no real Git writes.

self_test() (
  failed=0
  fixture() {
    printf 'export pure func kernelVersion() -> string = "%s"\n' "$1"
    printf 'export pure func rulesFingerprint() -> string = "%s"\n' "$2"
  }
  git() {
    case "$*" in
      'show HEAD:sim/loop/types.ail') fixture "$head_version" bbbbbbbbbbbbbbbb ;;
      'show base:sim/loop/types.ail') fixture loop-kernel-0.2.0 "$base_rules" ;;
      'show-ref --verify --quiet refs/remotes/origin/play/loop-lab')
        test "$CI" != true ;;
      'merge-base HEAD origin/play/loop-lab')
        test "$CI" != true && echo base ;;
      'fetch --no-tags --depth=200 origin play/loop-lab:refs/remotes/origin/play/loop-lab'|'fetch --no-tags --deepen=200')
        echo "stub: git $*" >&2; return 1 ;;
      *) echo "unexpected git command: $*" >&2; return 128 ;;
    esac
  }
  expect() {
    rc=0
    output=$(guard 2>&1) || rc=$?
    if [ "$rc" = "$2" ] &&
      { [ "$CI" != true ] || {
        printf '%s\n' "$output" | grep -Fxq 'loop-rules-bump: FAIL cannot find the base under CI' &&
        printf '%s\n' "$output" | grep -Fxq 'stub: git fetch --no-tags --depth=200 origin play/loop-lab:refs/remotes/origin/play/loop-lab' &&
        printf '%s\n' "$output" | grep -Fxq 'stub: git fetch --no-tags --deepen=200'
      }; }; then
      echo "loop-rules-bump: $1 ok (rc $rc)"
    else
      echo "loop-rules-bump: $1 FAIL (rc $rc, expected $2): $output" >&2
      failed=1
    fi
  }
  CI=false; base_rules=aaaaaaaaaaaaaaaa; head_version=loop-kernel-0.2.0
  expect 'changed rules without bump' 1
  head_version=loop-kernel-0.3.0
  expect 'changed rules with bump' 0
  head_version=loop-kernel-0.2.0; base_rules=bbbbbbbbbbbbbbbb
  expect 'neither changed' 0
  CI=true
  expect 'CI missing base' 1
  exit "$failed"
)

# Read the committed file successfully before interpreting its literals.
fail() { echo "loop-rules-bump: FAIL $*" >&2; return 1; }

read_pair() {
  source=$(git show "$1:sim/loop/types.ail") || { fail "cannot read $1:sim/loop/types.ail"; return 1; }
  printf '%s\n' "$source" | awk -v allow_old="$2" '
    /^[[:space:]]*--/ { next }
    /(^|[^[:alnum:]_])kernelVersion([^[:alnum:]_]|$)/ {
      versions++
      if ($0 ~ /^[[:space:]]*export pure func kernelVersion\(\) -> string = "loop-kernel-0\.[0-9]+\.0"[[:space:]]*$/) {
        split($0, parts, "\""); version = parts[2]
      }
    }
    /(^|[^[:alnum:]_])rulesFingerprint([^[:alnum:]_]|$)/ {
      fingerprints++
      if ($0 ~ /^[[:space:]]*export pure func rulesFingerprint\(\) -> string = "[0-9a-f]+"[[:space:]]*$/) {
        split($0, parts, "\""); rules = parts[2]
      }
    }
    END {
      if (versions != 1 || version == "") exit 1
      if (allow_old == "yes" && fingerprints == 0 && version == "loop-kernel-0.1.0") rules = "none"
      else if (fingerprints != 1 || length(rules) != 16) exit 1
      print version, rules
    }' || fail "invalid kernel version or fingerprint literal at $1"
}

resolve_base() {
  git show-ref --verify --quiet refs/remotes/origin/play/loop-lab &&
    git merge-base HEAD origin/play/loop-lab
}

guard() {
  current=$(read_pair HEAD no) || return 1
  if ! base=$(resolve_base); then
    if [ "${CI:-}" = true ]; then
      git fetch --no-tags --depth=200 origin play/loop-lab:refs/remotes/origin/play/loop-lab || :
      git fetch --no-tags --deepen=200 || :
      base=$(resolve_base) || { fail 'cannot find the base under CI'; return 1; }
    else
      ref_rc=0
      git show-ref --verify --quiet refs/remotes/origin/play/loop-lab || ref_rc=$?
      if [ "$ref_rc" = 1 ]; then
        echo 'loop-rules-bump: skipped (no origin/play/loop-lab)'
        return 0
      fi
      fail 'cannot find the merge base of HEAD and origin/play/loop-lab'
      return 1
    fi
  fi
  previous=$(read_pair "$base" yes) || return 1
  if [ "${previous#* }" != none ] && [ "${previous#* }" != "${current#* }" ] &&
    [ "${previous% *}" = "${current% *}" ]; then
    fail 'rules changed without a kernelVersion() bump (D-224)'
    return 1
  fi
  echo "loop-rules-bump: ok ($previous -> $current)"
}

case "${1:-}" in
  --self-test) self_test ;;
  '') guard ;;
  *) echo 'usage: sh tools/loop_rules_bump.sh [--self-test]' >&2; exit 1 ;;
esac
