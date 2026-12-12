#!/bin/sh
# Use make voyage-rewrite-compare. This records host-boundary time, not FPS.
set -eu
old=$1 new=$2 out=$3 repeats=$4
case $repeats in ''|*[!0-9]*|0) echo 'VOYAGE_REPEATS must be a positive integer' >&2; exit 2 ;; esac
test -x "$old" && test -x "$new" || { echo 'Set VOYAGE_PREVIOUS to rc.5 and stage the release' >&2; exit 2; }
unset AI_LIVE
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
(cd tests/replays/scene && shasum -a 256 -c m4_scene_session.input.sha256)
for release in old new; do
    binary=$new
    expected=32083c851ac1938a6a23f580893b5ad7881d5f8a
    if test "$release" = old; then
        binary=$old
        expected=109f1198307f6e328395e6089e3b067b00537527
    fi
    "$binary" --version > "$out/$release.version"
    grep -Fxq "Full:   $expected" "$out/$release.version" || { echo "$release is the wrong compiler" >&2; exit 1; }
    shasum -a 256 "$binary"
    printf '%s\n' '{"v":2,"type":"hello","want":{"major":2,"minor":21}}' '{"v":2,"type":"quit"}' |
        AILANG_CACHE_DIR="$out/$release-cache" "$binary" run --quiet --bytecode --package-dir "$PWD/sim" --caps IO --entry main "$PWD/sim/ship.ail" > "$out/$release.warm"
    jq -es 'length == 1 and .[0].proto.minor == 21' "$out/$release.warm" > /dev/null
done
# Use a unique set of reports. Never count leftover files from an earlier run.
set --
i=1
while test "$i" -le "$repeats"; do
    arms="A B D C"
    speeds="1 4"
    if test $((i % 2)) -eq 0; then arms="C D B A"; speeds="4 1"; fi
    for pace in $speeds; do
        for arm in $arms; do
            case $arm in
                A) release=old mode=blocking ;;
                B) release=new mode=blocking ;;
                C) release=old mode=poll ;;
                D) release=new mode=poll ;;
            esac
            binary=$new
            if test "$release" = old; then binary=$old; fi
            base="$out/$i-$pace-$arm"
            snap=""
            if test "$i-$pace-$arm" = 1-1-A; then snap="$out/flight.ndjson"; fi
            printf '%s %s\n' "$(date -u '+%FT%TZ')" "$base"
            "${MAKE:-make}" --no-print-directory voyage-rewrite-arm ARM_BIN="$binary" ARM_BASE="$base" ARM_CACHE="$out/$release-cache" ARM_MODE="$mode" ARM_PACE="$pace" ARM_SNAPSHOT="$snap"
            jq -e --arg arm "$arm" --arg runtime "$release" --arg mode "$mode" --argjson pace "$pace" --argjson pair "$i" '
                select(.pace == $pace and .mode == $mode) | . + {arm:$arm, runtime:$runtime, pair:$pair}
            ' "$base.json" > "$base.result.json"
            set -- "$@" "$base.result.json"
            jq -c '[.arm, .pace, .ticks_per_second, .heartbeat.p99_ms, .late_slots, .orders.p50_ms]' "$base.result.json"
        done
    done
    i=$((i + 1))
done
jq -L tools -es --argjson repeats "$repeats" -f tools/voyage_matrix.jq "$@" > "$out/results.json"
echo "voyage-compare: all $((8 * repeats)) hosts agree. Results in $out/results.json"
