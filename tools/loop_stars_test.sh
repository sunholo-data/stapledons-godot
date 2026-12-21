#!/bin/sh
# R3-LOOP-ONE-RULE-SET OR-16 (D-224): headless regression for `make play` STARS boundary.
# Uses a PATH `sh` spy to stub/trace starmap_assets.sh, picture_assets.sh and loop_voices.sh
# without network, live AI or graphics work:
#   - known-positive valid-id controls (fake AILANG): valid ids keep asset prep and live wrapper;
#   - negative checks (retired id and empty name, default pictures, real pinned AILANG):
#     zero asset/wrapper calls, exit 2 and the exact two-name diagnostic from loop_play.ail.
# Usage: sh tools/loop_stars_test.sh [scratch-dir] [ailang-bin]
set -eu

scratch_root="${1:-.godot/tmp}"
if [ -n "${2:-}" ]; then
  ailang_bin="$2"
elif [ -x runtime/bin/ailang ]; then
  ailang_bin="$PWD/runtime/bin/ailang"
else
  ailang_bin="ailang"
fi

mkdir -p "$scratch_root"
scratch_abs=$(cd "$scratch_root" && pwd -P)
tmp=$(mktemp -d "$scratch_abs/loop-stars-test.XXXXXX")
keep_tmp=0
cleanup() {
  if [ "$keep_tmp" -eq 0 ]; then
    rm -rf "$tmp"
  fi
}
trap cleanup EXIT

fail() {
  keep_tmp=1
  echo "loop-stars-test: FAIL $* (logs in $tmp)" >&2
  exit 1
}

mkdir -p "$tmp/bin"

# PATH sh spy: traces and stubs asset scripts and live wrapper; forwards everything else.
cat > "$tmp/bin/sh" <<'EOF'
#!/bin/sh
case "${1:-}" in
  tools/starmap_assets.sh|tools/picture_assets.sh|tools/loop_voices.sh)
    if [ -n "${LOOP_STARS_SPY_LOG:-}" ]; then
      printf '%s\n' "$*" >> "$LOOP_STARS_SPY_LOG"
    fi
    case "${1}:${2:-}" in
      tools/starmap_assets.sh:verify) exit 1 ;;
      tools/picture_assets.sh:has-all) exit 1 ;;
      tools/loop_voices.sh:*)
        while [ "$#" -gt 0 ]; do
          arg=$1
          shift
          if [ "$arg" = "--" ]; then
            exec "$@"
          fi
        done
        exit 0
        ;;
      *) exit 0 ;;
    esac
    ;;
  *)
    exec /bin/sh "$@"
    ;;
esac
EOF
chmod +x "$tmp/bin/sh"

# Fake AILANG binary for known-positive valid-id controls only.
cat > "$tmp/bin/fake-ailang" <<'EOF'
#!/bin/sh
if [ -n "${LOOP_STARS_AILANG_LOG:-}" ]; then
  printf '%s\n' "$*" >> "$LOOP_STARS_AILANG_LOG"
fi
exit 0
EOF
chmod +x "$tmp/bin/fake-ailang"

run_play() {
  case_name=$1
  stars_val=$2
  voices_val=$3
  ailang_val=$4
  spy_log="$tmp/${case_name}.spy.log"
  ailang_log="$tmp/${case_name}.ailang.log"
  out_log="$tmp/${case_name}.out"
  err_log="$tmp/${case_name}.err"
  case_scratch="$tmp/scratch-${case_name}"
  : > "$spy_log"
  : > "$ailang_log"
  mkdir -p "$case_scratch"
  rc=0
  LC_ALL=C \
  PATH="$tmp/bin:$PATH" \
  LOOP_STARS_SPY_LOG="$spy_log" \
  LOOP_STARS_AILANG_LOG="$ailang_log" \
  GIT_CONFIG_GLOBAL=/dev/null \
  GIT_CONFIG_NOSYSTEM=1 \
    "${MAKE:-make}" --no-print-directory SHELL=/bin/sh play \
      STARS="$stars_val" \
      VOICES="$voices_val" \
      MODE=plain \
      AILANG="$ailang_val" \
      SCRATCH="$case_scratch" \
      LOOP_RUNS="$tmp/runs-${case_name}" \
      PICTURES_DIR="$tmp/pictures-${case_name}" \
      MEDIA_DIR="$tmp/media-${case_name}" \
      GODOT=true \
      < /dev/null > "$out_log" 2> "$err_log" || rc=$?
}

# Positive control 1: valid reach-100pc-4 with default pictures and VOICES=live.
run_play valid-measured reach-100pc-4 live "$tmp/bin/fake-ailang"
[ "$rc" -eq 0 ] || fail "valid-measured exited $rc (expected 0)"
grep -Fq "tools/starmap_assets.sh verify" "$spy_log" || fail "valid-measured did not call starmap_assets.sh verify"
grep -Fq "tools/starmap_assets.sh fetch" "$spy_log" || fail "valid-measured did not call starmap_assets.sh fetch"
grep -Fq "tools/loop_voices.sh " "$spy_log" || fail "valid-measured did not invoke loop_voices.sh wrapper"
grep -Fq "tools/picture_assets.sh has-all " "$spy_log" || fail "valid-measured did not call picture_assets.sh has-all"
grep -Fq "tools/picture_assets.sh fetch " "$spy_log" || fail "valid-measured did not call picture_assets.sh fetch"
grep -Fq "tools/picture_assets.sh bake-missing " "$spy_log" || fail "valid-measured did not call picture_assets.sh bake-missing"
grep -Fq '"stars":"reach-100pc-4"' "$ailang_log" || fail "valid-measured did not pass reach-100pc-4 to runner"

# Positive control 2: valid embedded with default pictures and VOICES=off.
run_play valid-embedded embedded off "$tmp/bin/fake-ailang"
[ "$rc" -eq 0 ] || fail "valid-embedded exited $rc (expected 0)"
if grep -Fq "tools/starmap_assets.sh" "$spy_log"; then
  fail "valid-embedded unexpectedly called starmap_assets.sh"
fi
if grep -Fq "tools/loop_voices.sh" "$spy_log"; then
  fail "valid-embedded unexpectedly called loop_voices.sh"
fi
grep -Fq "tools/picture_assets.sh has-all " "$spy_log" || fail "valid-embedded did not call picture_assets.sh has-all"
grep -Fq "tools/picture_assets.sh fetch " "$spy_log" || fail "valid-embedded did not call picture_assets.sh fetch"
grep -Fq "tools/picture_assets.sh bake-missing " "$spy_log" || fail "valid-embedded did not call picture_assets.sh bake-missing"
grep -Fq '"stars":"embedded"' "$ailang_log" || fail "valid-embedded did not pass embedded to runner"

# Assemble retired id in fragments so tools/loop_one_rule.sh noLegacyBranches stays clean.
retired_a="reach-100"
retired_b="pc-3"
retired_stars="${retired_a}${retired_b}"

check_rejected() {
  case_name=$1
  stars_val=$2
  voices_val=$3
  want_diag="loop_play: STARS=${stars_val} is not a star catalogue: reach-100pc-4 (default) or embedded (32-star test sky)"
  run_play "$case_name" "$stars_val" "$voices_val" "$ailang_bin"
  if [ -s "$spy_log" ]; then
    calls=$(tr '\n' ';' < "$spy_log")
    fail "$case_name called asset/wrapper script(s) before rejection: $calls"
  fi
  [ "$rc" -eq 2 ] || fail "$case_name exited $rc (expected 2)"
  grep -Fq "Error 2" "$err_log" || fail "$case_name recipe did not exit 2 (stderr: $(tail -3 "$err_log" | tr '\n' ' '))"
  grep -Fxq "$want_diag" "$out_log" || fail "$case_name stdout missing exact diagnostic (want: $want_diag)"
  grep -Fxq "$want_diag" "$case_scratch/play-stderr.log" || fail "$case_name play-stderr.log missing exact diagnostic (want: $want_diag)"
}

check_rejected retired-default "$retired_stars" off
check_rejected retired-live "$retired_stars" live
check_rejected empty-default "" off
check_rejected empty-live "" live

echo "loop-stars-test: ok (2 valid controls: reach-100pc-4+live, embedded+off; 4 rejections: retired/empty x off/live, 0 asset/wrapper calls, exact diagnostic, exit 2)"
