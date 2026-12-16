#!/bin/sh
# view-bank M1 (design_docs/planned/r3/loop-view-bank.md §0, AC8): a paint never swallows a key and
# a late answer is adopted. Native mode only (plain mode never paints), so this drives the TUI in a
# detached tmux pane. No ai service and no network: the voices directory is a stub this script
# answers by hand, the way tools/loop_voices.sh's service would (an out.ndjson line and a blob in
# its cache). Seed 126 arrives at Tau Ceti's HZ world (complex life) after `1p` `y`.
#
#   1. `1` `p` `y`: the arrival asks for a picture (a request line appears); the corpus is empty.
#   2. While it paints, `1` is pressed: it must reach the game (a third input) and the arrival is
#      recorded `none` with why `pending`.
#   3. The answer lands: within a few ticks it is adopted, `via live`, `late: true`, after 3
#      inputs, and the picture is in the corpus's local.ndjson.
#   4. `q` ends the game; `play-replay` of the run must reproduce it byte for byte.
#
# Usage: tools/loop_views_smoke.sh <scratch dir> <ailang command...>
# Exit 0 on success, 1 on failure, 3 when tmux is missing (skipped).
set -u
d=$1; shift
command -v tmux >/dev/null 2>&1 || { echo "loop-views-smoke: skipped (no tmux)"; exit 3; }
mkdir -p "$d/run" "$d/pics"
d=$(cd "$d" && pwd -P)
v="$d/run/smoke-126.voices"
mkdir -p "$v/cache/blobs/89"
: > "$v/requests.ndjson"; : > "$v/out.ndjson"
fix=tests/fixtures/loop/pictures/blobs
sha=8976b7f3272ddb0aefac9ed00c3012ac0a79c5c75d4fe3e11429e19bbb04c731
args="{\"seed\":126,\"mode\":\"native\",\"date\":\"smoke\",\"pace\":0,\"cols\":100,\"rows\":40,\"out\":\"$d/run\",\"profile\":\"default\",\"setup\":\"standard\",\"universe\":\"select\",\"build\":\"smoke\",\"voices\":\"$v\",\"ceiling\":2.0,\"pictures\":\"$d/pics\",\"graphics\":\"cells\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"embedded\"}"
printf '%s\n' "$args" > "$d/args.json"
sess="views-smoke-$$"
fail() { echo "loop-views-smoke: FAIL $1"; tmux capture-pane -p -t "$sess" > "$d/screen.txt" 2>/dev/null; tmux kill-session -t "$sess" 2>/dev/null; exit 1; }
# Wait up to $2 seconds for the shell test $1.
waitfor() { n=0; while [ $n -lt $(($2 * 5)) ]; do eval "$1" && return 0; sleep 0.2; n=$((n + 1)); done; return 1; }

tmux new-session -d -s "$sess" -c "$(pwd -P)" -x 100 -y 40 "env -u AI_LIVE $* --entry play --args-json \"\$(cat '$d/args.json')\" sim/tools/loop_play.ail 2> '$d/stderr.txt'; echo exited > '$d/exited'" || fail "tmux"
waitfor '[ -f "$d/run/smoke-126.ndjson" ]' 120 || fail "the game did not start"
sleep 2
tmux send-keys -t "$sess" 1; sleep 1; tmux send-keys -t "$sess" p; sleep 2; tmux send-keys -t "$sess" y
waitfor '[ -s "$v/requests.ndjson" ]' 60 || fail "no picture request after the arrival"
grep -q '"canonical":"world-picture/3|' "$v/requests.ndjson" || fail "the request does not carry its conditions"
sleep 1
# The player plays on while it paints.
tmux send-keys -t "$sess" 1
waitfor 'grep -q "\"why\":\"pending\"" "$d/run/smoke-126.ndjson"' 20 || fail "the arrival was not recorded pending"
waitfor '[ "$(grep -c "\"kind\":\"input\"" "$d/run/smoke-126.ndjson")" = 3 ] && grep -q "^\"1\"$" "$d/run/smoke-126.keys"' 20 || fail "the key pressed while painting did not reach the game"
grep -A3 '"why":"pending"' "$d/run/smoke-126.keys" | grep -q '^"1"$' || fail "the key after the pending picture is not in the key log"
# The answer lands.
cp "$fix/$sha.png" "$v/cache/blobs/89/$sha.png"
printf '%s\n' "{\"v\":1,\"type\":\"result\",\"req\":\"1000002\",\"status\":\"ok\",\"kind\":\"world\",\"sha256\":\"$sha\",\"body\":\"{}\",\"asset\":{\"path\":\"blobs/89/$sha.png\",\"mime\":\"image/png\",\"bytes\":140},\"meta\":{\"provider\":\"stub\",\"route\":\"gemini\",\"model\":\"stub-image\",\"ms\":0,\"usd\":0.039}}" >> "$v/out.ndjson"
waitfor 'grep -q "\"late\":true" "$d/run/smoke-126.ndjson"' 15 || fail "the late answer was not adopted"
grep -q "\"kind\":\"picture\",\"after\":3,.*\"sha256\":\"$sha\",\"via\":\"live\".*\"late\":true" "$d/run/smoke-126.ndjson" || fail "the late picture line is not live, after 3, late"
grep -q "\"sha256\":\"$sha\".*\"late\":true" "$d/pics/local.ndjson" || fail "the late picture is not in the corpus"
[ -f "$d/pics/blobs/$sha.png" ] || fail "the late picture's blob is not in the corpus"
tmux send-keys -t "$sess" q
waitfor '[ -f "$d/exited" ]' 20 || fail "the game did not end on q"
tmux kill-session -t "$sess" 2>/dev/null
"$@" --entry replay --args-json "{\"run\":\"$d/run/smoke-126.ndjson\",\"profile\":\"default\",\"setup\":\"\"}" sim/tools/loop_play.ail > "$d/replay.log" 2>&1 || { tail -3 "$d/replay.log"; fail "the run does not replay"; }
echo "loop-views-smoke: a key pressed while painting reached the game (3 inputs), the arrival is recorded pending, the late answer was adopted (live, late, after 3) into the corpus, and the run replays: $(tail -1 "$d/replay.log" | cut -c1-120)"
