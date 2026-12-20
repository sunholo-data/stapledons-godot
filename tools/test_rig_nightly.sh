#!/bin/sh
# D-232 B launcher control (row 7cd): tools/rig_nightly.sh supplies RIG_NIGHT_VARS=LOOP_SUITES=off
# to its make test call only, and leaves RIG_NIGHT_VARS unset on its --golden-only call.
# End-to-end stubbed run under a disposable temp root: no launchd, no network, no real gh/rig_check.sh.
#   sh tools/test_rig_nightly.sh [path/to/rig_nightly.sh]
set -eu
ORIG_TMPDIR=${TMPDIR:-/tmp}
ORIG_RIG_DIR=${RIG_DIR:-}
PLIST_LOG=${RIG_NIGHTLY_PLIST_LOG-/Users/voightkampff/Library/Logs/stapledon-rig-nightly.log}
SELF=$(cd "$(dirname "$0")" && pwd -P)
SRC=${1:-$SELF/rig_nightly.sh}
[ -f "$SRC" ] || { echo "rig-nightly control: FAIL missing launcher $SRC"; exit 1; }
LAUNCHER=$(cd "$(dirname "$SRC")" && pwd -P)/$(basename "$SRC")
SIBLING=$(dirname "$LAUNCHER")/rig_check.sh
SHA=0123456789abcdef0123456789abcdef01234567
SHORT=01234567

T=$(mktemp -d "${ORIG_TMPDIR%/}/rig-night.XXXXXX") || exit 1
T=$(cd "$T" && pwd -P)
trap 'rm -rf "$T"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

mkdir "$T/home" "$T/tmp" "$T/bin"
cp "$LAUNCHER" "$T/rig_nightly.sh"

cat > "$T/rig_check.sh" <<'STUB'
#!/bin/sh
printf '%s\n' "$#" "$@" "RIG_NIGHT_VARS=${RIG_NIGHT_VARS-<unset>}" >> "$ROOT/$PHASE.calls"
exit 0
STUB

cat > "$T/bin/gh" <<'STUB'
#!/bin/sh
if [ "$#" = 4 ] && [ "$1" = api ] && [ "$2" = "repos/sunholo-data/stapledons-godot/commits/main" ] && [ "$3" = -q ] && [ "$4" = .sha ]; then
  printf 'commits-main\n' >> "$ROOT/$PHASE.gh.log"
  printf '%s\n' "$SHA"
  exit 0
fi
if [ "$#" = 4 ] && [ "$1" = api ] && [ "$2" = "repos/sunholo-data/stapledons-godot/commits/$SHA/statuses" ] && [ "$3" = -q ]; then
  case "$4" in
    *'"rig/full"'*)
      printf 'status-rig/full\n' >> "$ROOT/$PHASE.gh.log"
      if [ "$PHASE" = golden ]; then printf 'success \n'; else printf ' \n'; fi
      exit 0 ;;
    *'"rig/golden"'*)
      printf 'status-rig/golden\n' >> "$ROOT/$PHASE.gh.log"
      printf ' \n'
      exit 0 ;;
  esac
fi
if [ "$#" = 12 ] && [ "$1" = issue ] && [ "$2" = list ] && [ "$3" = --repo ] && [ "$4" = sunholo-data/stapledons-godot ] && [ "$5" = --label ] && [ "$6" = nightly-rig ] && [ "$7" = --state ] && [ "$8" = open ] && [ "$9" = --json ] && [ "${10}" = number ] && [ "${11}" = -q ] && [ "${12}" = '.[0].number // ""' ]; then
  printf 'issue-list\n' >> "$ROOT/$PHASE.gh.log"
  exit 0
fi
printf 'unexpected gh %s\n' "$*" >> "$ROOT/unexpected"
exit 97
STUB

cat > "$T/bin/mktemp" <<'STUB'
#!/bin/sh
if [ "$#" = 2 ] && [ "$1" = -t ] && { [ "$2" = rig-nightly ] || [ "$2" = rig-nightly-body ]; }; then
  printf '%s\n' "$2" >> "$ROOT/$PHASE.mktemp.log"
  exec /usr/bin/mktemp "$TMPDIR/$2.XXXXXX"
fi
printf 'unexpected mktemp %s\n' "$*" >> "$ROOT/unexpected"
exit 97
STUB

for blocked in curl pgrep sysctl; do
  cat > "$T/bin/$blocked" <<STUB
#!/bin/sh
printf 'unexpected $blocked %s\n' "\$*" >> "\$ROOT/unexpected"
exit 97
STUB
done

chmod +x "$T/rig_check.sh" "$T/bin/gh" "$T/bin/mktemp" "$T/bin/curl" "$T/bin/pgrep" "$T/bin/sysctl"

for tool in gh mktemp curl pgrep sysctl; do
  got=$(PATH="$T/bin:/usr/bin:/bin" command -v "$tool" 2>/dev/null || true)
  [ "$got" = "$T/bin/$tool" ] || { echo "rig-nightly control: FAIL stub $tool resolved to ${got:-none}"; exit 1; }
done

snap_file() {
  p=$1
  if [ -f "$p" ]; then
    h=$(shasum -a 256 "$p" | awk '{print $1}')
    n=$(wc -l < "$p" | tr -d ' ')
    printf 'file\t%s\t%s\t%s\n' "$p" "$h" "$n"
  elif [ -e "$p" ] || [ -L "$p" ]; then
    printf 'other\t%s\n' "$p"
  else
    printf 'absent\t%s\n' "$p"
  fi
}
snap_dir() {
  p=$1
  if [ -d "$p" ]; then printf 'dir\t%s\n' "$p"
  elif [ -e "$p" ] || [ -L "$p" ]; then printf 'other\t%s\n' "$p"
  else printf 'absent\t%s\n' "$p"
  fi
}
snapshot() {
  real_dir=${ORIG_RIG_DIR:-${ORIG_TMPDIR%/}/rig-check/$SHA}
  {
    if [ -n "$PLIST_LOG" ]; then snap_file "$PLIST_LOG"; fi
    snap_file "$LAUNCHER"
    snap_file "$SIBLING"
    if [ "$SELF/rig_check.sh" != "$SIBLING" ]; then snap_file "$SELF/rig_check.sh"; fi
    snap_dir "$real_dir"
    snap_file "$real_dir.log"
    snap_file "$real_dir.golden.log"
    snap_dir "$real_dir.profile"
    snap_file "$real_dir.profile/header.txt"
    snap_file "$real_dir.profile/closure.txt"
    snap_file "$real_dir.profile/profile.tsv"
    snap_file "$real_dir.profile/load.tsv"
  } > "$1"
}

printf 'commits-main\nstatus-rig/full\nstatus-rig/golden\nissue-list\n' > "$T/want.gh"
printf 'rig-nightly\n' > "$T/want.mktemp"
printf '1\n%s\nRIG_NIGHT_VARS=LOOP_SUITES=off\n' "$SHA" > "$T/want.test.calls"
printf '2\n%s\n--golden-only\nRIG_NIGHT_VARS=<unset>\n' "$SHA" > "$T/want.golden.calls"

snapshot "$T/snap.before"

fails=0
fail() { echo "rig-nightly control: FAIL $*"; fails=$((fails + 1)); }

for phase in test golden; do
  : > "$T/$phase.calls"
  : > "$T/$phase.gh.log"
  : > "$T/$phase.mktemp.log"
  rc=0
  (cd "$T" && env -i HOME="$T/home" TMPDIR="$T/tmp" PATH="$T/bin:/usr/bin:/bin" RIG_NIGHTLY_FORCE=1 ROOT="$T" PHASE="$phase" SHA="$SHA" /bin/sh ./rig_nightly.sh) > "$T/$phase.out" 2> "$T/$phase.err" || rc=$?
  [ "$rc" = 0 ] || fail "$phase rc $rc, want 0"
  [ ! -s "$T/$phase.err" ] || fail "$phase unexpected stderr: $(tr '\n' ' ' < "$T/$phase.err")"
  cmp -s "$T/$phase.gh.log" "$T/want.gh" || fail "$phase gh reads differed: $(tr '\n' ' ' < "$T/$phase.gh.log")"
  cmp -s "$T/$phase.mktemp.log" "$T/want.mktemp" || fail "$phase mktemp calls differed: $(tr '\n' ' ' < "$T/$phase.mktemp.log")"
  [ -z "$(ls -A "$T/tmp")" ] || fail "$phase left temp files in $T/tmp: $(ls -A "$T/tmp" | tr '\n' ' ')"
  if [ "$phase" = test ]; then
    got_var=$(sed -n '3p' "$T/test.calls")
    if [ "$got_var" != 'RIG_NIGHT_VARS=LOOP_SUITES=off' ]; then
      fail "test expected RIG_NIGHT_VARS=LOOP_SUITES=off (got ${got_var:-missing})"
    elif ! cmp -s "$T/test.calls" "$T/want.test.calls"; then
      fail "test driver call differed: $(tr '\n' ' ' < "$T/test.calls")"
    fi
    grep -q "main $SHORT make test green\$" "$T/test.out" || fail "test missing green log line"
  else
    got_var=$(sed -n '4p' "$T/golden.calls")
    if [ "$got_var" != 'RIG_NIGHT_VARS=<unset>' ]; then
      fail "golden expected RIG_NIGHT_VARS unset (got ${got_var:-missing})"
    elif ! cmp -s "$T/golden.calls" "$T/want.golden.calls"; then
      fail "golden driver call differed: $(tr '\n' ' ' < "$T/golden.calls")"
    fi
    grep -q "main $SHORT make golden green\$" "$T/golden.out" || fail "golden missing green log line"
  fi
done

[ ! -e "$T/unexpected" ] || fail "unexpected external calls: $(tr '\n' ' ' < "$T/unexpected")"

snapshot "$T/snap.after"
cmp -s "$T/snap.before" "$T/snap.after" || fail "real file snapshot changed: $(diff "$T/snap.before" "$T/snap.after" | grep '^[<>]' | head -6 | tr '\n' ' ')"

if [ "$fails" = 0 ]; then
  echo "rig-nightly control: ok"
  exit 0
fi
exit 1
