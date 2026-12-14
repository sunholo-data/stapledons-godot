#!/bin/sh
# W16-2 M3: tools/pull_playtest_log.sh against a fake gcloud written into a private temp dir. No network, no real
# gcloud, no real pull. Every refusal row asserts: nonzero rc, no consumer marker, the prior destination
# byte-identical, staging removed, and no candidate value in the helper's stdout+stderr.
# PULL_HELPER (test-only) points the suite at a mutated scratch copy of the helper (its tools/ dir must hold the guard).
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd -P)
HELPER=${PULL_HELPER:-$HERE/tools/pull_playtest_log.sh}
T=$(mktemp -d "${TMPDIR:-/tmp}/pull-playtest.XXXXXX") || exit 2
trap 'rm -rf "$T"' EXIT
pass=0; fail=0
check() { # check "name" cmd...   (cmd run with eval)
  if (eval "$2"); then pass=$((pass + 1)); else fail=$((fail + 1)); printf 'FAIL: %s\n' "$1"; fi
}

SECRET='zq9-NotARegexShape-7731-fixture'
JQBIN=$(command -v jq) || { echo "pull-playtest-log: jq not found on PATH; the suite needs it (refusing to run)"; exit 2; }

# The pointer tools/../ui/playtest_exporter.gd really wrote (M2.6 success_unset scratch,
# .godot/tmp/playtest-exporter/success_unset/exports/latest.json, 117 bytes, no trailing newline; keys sorted).
printf '%s' '{"created_utc":"2026-12-13T17:09:25Z","id":"20261213T101501-ab12cd","prefix":"playtest-logs/20261213T101501-ab12cd/"}' > "$T/pointer.compact"
cat > "$T/pointer.pretty" <<'EOF'
{
  "created_utc"  :  "2026-12-13T17:09:25Z",
  "id" :   "20261213T101501-ab12cd",
    "prefix" : "playtest-logs/20261213T101501-ab12cd/"
}
EOF
ID=20261213T101501-ab12cd

# Bundles: the four files the exporter writes. The PNG is real (8-byte signature); the dirty one embeds the candidate.
mkbundle() { # mkbundle dir dirty(0|1)
  mkdir -p "$1"
  printf '\211PNG\r\n\032\n\0\0\0\rIHDR\0\0\0\1\0\0\0\1' > "$1/screenshot.png"
  [ "$2" = 0 ] || printf '\0tEXt%s\0' "$SECRET" >> "$1/screenshot.png"
  printf '{"captain":"fixture","tick":42}\n' > "$1/state.json"
  printf '{"t":1}\n{"t":2}\n' > "$1/sim_trace.ndjson"
  printf 'godot tail line one\nline two\n' > "$1/godot_tail.log"
}
mkbundle "$T/clean" 0
mkbundle "$T/dirty" 1
mkbundle "$T/short" 0; rm "$T/short/state.json"

# The fake gcloud: logs argv, copies fixtures, never touches a network. Modes via FAKE_MODE.
cat > "$T/gcloud" <<'EOF'
#!/bin/sh
printf 'ARGV' >> "$FAKE_LOG"; for a in "$@"; do printf ' %s' "$a" >> "$FAKE_LOG"; done; printf '\n' >> "$FAKE_LOG"
for a in "$@"; do src=$dst; dst=$a; done
case "$src" in
  */latest.json)
    [ "$FAKE_MODE" != fail_pointer ] || { echo "ERROR: pointer" >&2; exit 1; }
    [ "$FAKE_MODE" != sleep ] || exec sleep 30
    cp "$FAKE_POINTER" "$dst"
    [ "$FAKE_MODE" != fail_after_pointer ] || { echo "ERROR: late" >&2; exit 1; } ;;
  */\*)
    [ "$FAKE_MODE" != fail_bundle ] || { echo "ERROR: bundle" >&2; exit 1; }
    cp "$FAKE_BUNDLE"/* "$dst" ;;
  *) exit 9 ;;
esac
EOF
chmod +x "$T/gcloud"
mkdir "$T/fakebin"
cat > "$T/fakebin/mv" <<'EOF'
#!/bin/sh
# Fails chosen renames, otherwise the real mv. FAKE_MV: publish | publish_restore | prior | term.
for a in "$@"; do src=${src:-$a}; dst=$a; done
case "$FAKE_MV" in
  publish) [ "$dst" != "$PLAYTEST_PULL_DEST" ] || case "$src" in */bundle) exit 1 ;; esac ;;
  publish_restore) [ "$dst" != "$PLAYTEST_PULL_DEST" ] || exit 1 ;;
  prior) [ "$src" != "$PLAYTEST_PULL_DEST" ] || exit 1 ;;
  term) if [ "$src" = "$PLAYTEST_PULL_DEST" ]; then /bin/mv "$@"; kill -TERM $PPID; exit 0; fi ;;
esac
exec /bin/mv "$@"
EOF
chmod +x "$T/fakebin/mv"
cat > "$T/consumer" <<'EOF'
#!/bin/sh
# Records what the destination looked like at the moment the consumer ran.
{ (cd "$1" && cat godot_tail.log screenshot.png sim_trace.ndjson state.json | cksum); } > "$CONSUMER_MARKER"
EOF
chmod +x "$T/consumer"

tree_sum() { if [ -d "$1" ]; then (cd "$1" && find . -type f -exec cksum {} + | sort | cksum); else echo absent; fi; }

# run_case NAME POINTERFILE BUNDLEDIR MODE [extra env assignments...]; sets rc, out, work dir, call log.
run_case() {
  name=$1; ptr=$2; bun=$3; mode=$4; shift 4
  W="$T/w.$name"; rm -rf "$W"; mkdir -p "$W/out/latest"
  printf 'old payload\n' > "$W/out/latest/old.txt"
  before=$(tree_sum "$W/out/latest")
  : > "$W/calls.log"; rm -f "$W/marker"
  env -i PATH=/usr/bin:/bin HOME="$W" GCLOUD="$T/gcloud" JQ="$JQBIN" \
    PLAYTEST_PULL_DEST="$W/out/latest" PLAYTEST_PULL_CONSUMER="$T/consumer" CONSUMER_MARKER="$W/marker" \
    FAKE_LOG="$W/calls.log" FAKE_POINTER="$ptr" FAKE_BUNDLE="$bun" FAKE_MODE="$mode" \
    PLAYTEST_TEST_API_KEY="$SECRET" "$@" sh "$HELPER" > "$W/output" 2>&1
  rc=$?
}
calls() { grep -c '^ARGV' "$W/calls.log"; }
# The refusal contract shared by every row.
refused() { # refused NAME [REASON]
  check "$1: helper exits nonzero" '[ "$rc" != 0 ]'
  check "$1: no consumer marker" '[ ! -e "$W/marker" ]'
  check "$1: prior destination byte-identical" '[ "$(tree_sum "$W/out/latest")" = "$before" ]'
  check "$1: staging removed" '[ "$(ls -A "$W/out")" = latest ]'
  check "$1: no candidate value in stdout+stderr" '! grep -qF -- "$SECRET" "$W/output"'
  [ -z "${2:-}" ] || check "$1: honest reason '$2' in the output" "grep -qF -- '$2' \"\$W/output\""
}

# ---- M3.1 clean pull guards then publishes the exact latest bundle (compact and pretty-printed pointers)
for variant in compact pretty; do
  run_case clean_$variant "$T/pointer.$variant" "$T/clean" ok
  check "M3.1 [$variant] helper rc 0" '[ "$rc" = 0 ]'
  check "M3.1 [$variant] exactly two downloads: pointer then the exact bundle prefix" \
    '[ "$(calls)" = 2 ] && sed -n 1p "$W/calls.log" | grep -q " gs://stapledons-voyage-dev-builds/playtest-logs/latest.json " && sed -n 2p "$W/calls.log" | grep -q " gs://stapledons-voyage-dev-builds/playtest-logs/$ID/\* "'
  check "M3.1 [$variant] destination is exactly the four exporter files" \
    '[ "$(LC_ALL=C ls -A "$W/out/latest" | tr "\n" " ")" = "godot_tail.log screenshot.png sim_trace.ndjson state.json " ]'
  check "M3.1 [$variant] every destination file is byte-identical to the fixture (cmp)" \
    'for f in godot_tail.log screenshot.png sim_trace.ndjson state.json; do cmp -s "$T/clean/$f" "$W/out/latest/$f" || exit 1; done'
  check "M3.1 [$variant] the prior destination content is gone" '[ ! -e "$W/out/latest/old.txt" ]'
  check "M3.1 [$variant] the consumer ran after publish and saw the complete bundle" \
    '[ -f "$W/marker" ] && [ "$(cat "$W/marker")" = "$(cat "$T/clean/godot_tail.log" "$T/clean/screenshot.png" "$T/clean/sim_trace.ndjson" "$T/clean/state.json" | cksum)" ]'
  check "M3.1 [$variant] staging removed and no candidate value printed" '[ "$(ls -A "$W/out")" = latest ] && ! grep -qF -- "$SECRET" "$W/output"'
  check "M3.1 [$variant] the fixture PNG has the PNG signature" '[ "$(head -c 8 "$W/out/latest/screenshot.png" | od -An -tx1 | tr -d " \n")" = 89504e470d0a1a0a ]'
done
# First pull with no prior destination also publishes.
run_case firstpull "$T/pointer.compact" "$T/clean" ok
rm -rf "$W/out/latest"; : > "$W/calls.log"
env -i PATH=/usr/bin:/bin HOME="$W" GCLOUD="$T/gcloud" JQ="$JQBIN" PLAYTEST_PULL_DEST="$W/out/latest" FAKE_LOG="$W/calls.log" \
  FAKE_POINTER="$T/pointer.compact" FAKE_BUNDLE="$T/clean" FAKE_MODE=ok PLAYTEST_TEST_API_KEY="$SECRET" sh "$HELPER" > "$W/output" 2>&1
check "M3.1 a first pull with no prior destination publishes the bundle" '[ $? = 0 ] && cmp -s "$T/clean/state.json" "$W/out/latest/state.json"'

# ---- M3.2 dirty PNG pull is refused before any consumer (guard rc 1)
run_case dirty "$T/pointer.compact" "$T/dirty" ok
refused "M3.2 dirty PNG" "secret guard rc 1"
check "M3.2 the guard refused with rc 1 (helper returns the guard's rc)" '[ "$rc" = 1 ]'
check "M3.2 the guard named the variable and file, not the value" 'grep -q "PLAYTEST_TEST_API_KEY value is in" "$W/output"'
check "M3.2 old destination file survives" '[ "$(cat "$W/out/latest/old.txt")" = "old payload" ]'

# ---- M3.3 bad pointer or missing CLI cannot select another path (no bundle fetch)
n=0
bad() { # bad LABEL JSON REASON
  n=$((n + 1)); printf '%s' "$2" > "$T/bad.$n"
  run_case "bad$n" "$T/bad.$n" "$T/clean" ok
  refused "M3.3 $1" "$3"
  check "M3.3 $1: only the pointer was fetched" '[ "$(calls)" = 1 ]'
}
bad 'traversal id and prefix' '{"id":"../escape","prefix":"playtest-logs/../escape/"}' "plain bundle id"
bad 'dot-dot inside the id'   '{"id":"a..b/../c","prefix":"playtest-logs/a..b/../c/"}' "plain bundle id"
bad 'absolute id'             '{"id":"/etc","prefix":"playtest-logs//etc/"}' "plain bundle id"
bad 'absolute prefix'         '{"id":"20261213T101501-ab12cd","prefix":"/playtest-logs/20261213T101501-ab12cd/"}' "exactly playtest-logs"
bad 'other bucket prefix'     '{"id":"20261213T101501-ab12cd","prefix":"other-logs/20261213T101501-ab12cd/"}' "exactly playtest-logs"
bad 'prefix names another id' '{"id":"20261213T101501-ab12cd","prefix":"playtest-logs/20261213T101501-ffffff/"}' "exactly playtest-logs"
bad 'prefix without slash'    '{"id":"20261213T101501-ab12cd","prefix":"playtest-logs/20261213T101501-ab12cd"}' "exactly playtest-logs"
bad 'empty id'                '{"id":"","prefix":"playtest-logs//"}' "plain bundle id"
bad 'missing id'              '{"prefix":"playtest-logs/20261213T101501-ab12cd/"}' "no string id"
bad 'non-string id'           '{"id":7,"prefix":"playtest-logs/7/"}' "no string id"
bad 'missing prefix'          '{"id":"20261213T101501-ab12cd"}' "no string prefix"
bad 'malformed JSON'          '{"id":"20261213T101501-ab12cd","prefix":' "not valid JSON"
bad 'not JSON at all'         "not json $SECRET" "not valid JSON"
run_case nocli "$T/pointer.compact" "$T/clean" ok GCLOUD="$T/does-not-exist"
refused "M3.3 nonexistent injected CLI" "no gcloud CLI"
check "M3.3 nonexistent CLI: nothing was fetched" '[ "$(calls)" = 0 ]'

# ---- Download and shape failures
run_case failptr "$T/pointer.compact" "$T/clean" fail_pointer
refused "M3.5 pointer download failure" "pointer download failed"
check "M3.5 pointer failure: one call, no bundle fetch" '[ "$(calls)" = 1 ]'
run_case failbun "$T/pointer.compact" "$T/clean" fail_bundle
refused "M3.6 bundle download failure" "bundle download failed"
check "M3.6 bundle failure: both calls were made" '[ "$(calls)" = 2 ]'
run_case short "$T/pointer.compact" "$T/short" ok
refused "M3.7 incomplete bundle (three files)" "exactly the four exporter files"

# ---- M3.4 no candidate values refuses rather than publishing (guard rc 2): env -i with only PATH/HOME/GCLOUD/JQ
W="$T/w.nocand"; rm -rf "$W"; mkdir -p "$W/out/latest"; printf 'old payload\n' > "$W/out/latest/old.txt"
before=$(tree_sum "$W/out/latest"); : > "$W/calls.log"; rm -f "$W/marker"
FAKE_LOG="$W/calls.log" FAKE_POINTER="$T/pointer.compact" FAKE_BUNDLE="$T/clean" FAKE_MODE=ok \
  env -i PATH=/usr/bin:/bin HOME="$W" GCLOUD="$T/gcloud" JQ="$JQBIN" \
  PLAYTEST_PULL_DEST="$W/out/latest" PLAYTEST_PULL_CONSUMER="$T/consumer" CONSUMER_MARKER="$W/marker" \
  FAKE_LOG="$W/calls.log" FAKE_POINTER="$T/pointer.compact" FAKE_BUNDLE="$T/clean" FAKE_MODE=ok sh "$HELPER" > "$W/output" 2>&1
rc=$?
refused "M3.4 no candidate values refuses rather than publishing" "secret guard rc 2"
check "M3.4 the guard refused with rc 2 and said why" '[ "$rc" = 2 ] && grep -q "no candidate secret values" "$W/output"'
check "M3.4 both downloads happened before the refusal (the guard was the gate)" '[ "$(calls)" = 2 ]'

# ---- Missing JSON tool and a hung CLI
run_case nojq "$T/pointer.compact" "$T/clean" ok JQ="$T/no-jq"
refused "M3.8 missing JSON tool" "no JSON tool"
check "M3.8 missing JSON tool: nothing was fetched" '[ "$(calls)" = 0 ]'
start=$(date +%s)
run_case hung "$T/pointer.compact" "$T/clean" sleep PLAYTEST_PULL_ALARM=1
elapsed=$(( $(date +%s) - start ))
refused "M3.9 hung CLI" "download failed"
check "M3.9 the hung CLI is bounded by the injected 1 s alarm (took ${elapsed}s)" '[ "$elapsed" -lt 15 ]'

# ---- M3.10 a pointer download that writes the file and still exits nonzero is refused
run_case lateptr "$T/pointer.compact" "$T/clean" fail_after_pointer
refused "M3.10 pointer written but CLI rc nonzero" "pointer download failed"
check "M3.10 no bundle fetch" '[ "$(calls)" = 1 ]'

# ---- M3.11 the prior destination survives every failed publish step (fake mv first on PATH)
MVPATH="$T/fakebin:/usr/bin:/bin"
run_case mv_publish "$T/pointer.compact" "$T/clean" ok PATH="$MVPATH" FAKE_MV=publish
refused "M3.11a publish fails, restore succeeds" "cannot publish the destination"
run_case mv_both "$T/pointer.compact" "$T/clean" ok PATH="$MVPATH" FAKE_MV=publish_restore
kept=$(sed -n 's/.*prior copy was left at //p' "$W/output")
check "M3.11b publish and restore fail: nonzero, no marker, the message names where the prior copy was left" '[ "$rc" != 0 ] && [ ! -e "$W/marker" ] && [ -n "$kept" ]'
check "M3.11b the prior copy still exists at that path, byte-identical" '[ -d "$kept" ] && [ "$(tree_sum "$kept")" = "$before" ]'
check "M3.11b staging was removed but the prior copy was not" '[ "$(ls -A "$W/out")" = "$(basename "$kept")" ]'
check "M3.11b no candidate value in the output" '! grep -qF -- "$SECRET" "$W/output"'
run_case mv_prior "$T/pointer.compact" "$T/clean" ok PATH="$MVPATH" FAKE_MV=prior
refused "M3.11c moving the prior copy aside fails" "cannot move the prior destination aside"
run_case mv_term "$T/pointer.compact" "$T/clean" ok PATH="$MVPATH" FAKE_MV=term
check "M3.11d TERM right after the prior copy is parked: exit 143, prior destination restored by cleanup, staging removed, no marker" '[ "$rc" = 143 ] && [ "$(tree_sum "$W/out/latest")" = "$before" ] && [ "$(ls -A "$W/out")" = latest ] && [ ! -e "$W/marker" ]'

# ---- M4.7 a stale parking path (same pid) is refused: not nested, not deleted, the prior destination untouched
W="$T/w.stale"; rm -rf "$W"; mkdir -p "$W/out/latest"; printf 'old payload\n' > "$W/out/latest/old.txt"
before=$(tree_sum "$W/out/latest"); : > "$W/calls.log"; rm -f "$W/marker"
env -i PATH=/usr/bin:/bin HOME="$W" GCLOUD="$T/gcloud" JQ="$JQBIN" HELPER="$HELPER" STALE_PARENT="$W/out" \
  PLAYTEST_PULL_DEST="$W/out/latest" PLAYTEST_PULL_CONSUMER="$T/consumer" CONSUMER_MARKER="$W/marker" \
  FAKE_LOG="$W/calls.log" FAKE_POINTER="$T/pointer.compact" FAKE_BUNDLE="$T/clean" FAKE_MODE=ok PLAYTEST_TEST_API_KEY="$SECRET" \
  sh -c 'mkdir "$STALE_PARENT/.playtest-prior.$$" && printf "stale keep\n" > "$STALE_PARENT/.playtest-prior.$$/kept.txt" && exec sh "$HELPER"' > "$W/output" 2>&1
rc=$?
stale=$(ls -d "$W"/out/.playtest-prior.* 2>/dev/null | head -n 1)
check "M4.7 stale parking: nonzero rc, no consumer, honest reason" '[ "$rc" != 0 ] && [ ! -e "$W/marker" ] && grep -qF "prior parking path already exists" "$W/output"'
check "M4.7 stale parking: the old destination is byte-identical" '[ "$(tree_sum "$W/out/latest")" = "$before" ]'
check "M4.7 stale parking: the stale tree is intact, with no nested destination" '[ -n "$stale" ] && [ "$(ls -A "$stale")" = kept.txt ] && [ "$(cat "$stale/kept.txt")" = "stale keep" ]'
check "M4.7 stale parking: staging removed, no candidate value" '[ "$(ls -A "$W/out" | wc -l | tr -d " ")" = 2 ] && ! grep -qF -- "$SECRET" "$W/output"'

# ---- M4.8 both fetches run under the default 120 s alarm (a fake perl first on PATH records its alarm argument)
cat > "$T/fakebin/perl" <<'EOF'
#!/bin/sh
printf '%s\n' "$3" >> "$PERL_ALARM_LOG"
exec /usr/bin/perl "$@"
EOF
chmod +x "$T/fakebin/perl"
run_case alarm "$T/pointer.compact" "$T/clean" ok PATH="$MVPATH" PERL_ALARM_LOG="$T/w.alarm/perl.log"
check "M4.8 default alarm is 120 for both fetches (rc 0)" '[ "$rc" = 0 ] && [ "$(cat "$T/w.alarm/perl.log")" = "$(printf "120\n120")" ]'

printf 'pull-playtest-log: %d passed, %d failures\n' "$pass" "$fail"
[ "$fail" = 0 ]
