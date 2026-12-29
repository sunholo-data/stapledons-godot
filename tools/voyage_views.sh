#!/bin/sh
# Replay the exact snapshots from voyage-rewrite-compare with no child.
set -eu
out=$1 repeats=$2 reference=$3
case $repeats in ''|*[!0-9]*|0*) echo 'VOYAGE_REPEATS must be a positive integer' >&2; exit 2 ;; esac
world=$(jq -er 'select(.ticks==2425 and .arrivals==2 and .seed==424242) | .world' "$reference")
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
set --
i=1
while test "$i" -le "$repeats"; do
    modes="decoded minimal raw empty"
    if test $((i % 2)) -eq 0; then modes="empty raw minimal decoded"; fi
    for pace in 4 1; do
        for mode in $modes; do
            base="$out/$i-$pace-$mode"
            printf '%s %s\n' "$(date -u '+%FT%TZ')" "$base"
            "${MAKE:-make}" --no-print-directory voyage-rewrite-playback VOYAGE_VIEW="$mode" VOYAGE_PACE="$pace" VOYAGE_VIEW_OUT="$base"
            jq -e --arg mode "$mode" --argjson pace "$pace" --argjson pair "$i" '
                select(.pace == $pace and .mode == $mode) | . + {pair:$pair}
            ' "$base.json" > "$base.result.json"
            set -- "$@" "$base.result.json"
        done
    done
    i=$((i + 1))
done
jq -L tools -es --argjson repeats "$repeats" --arg world "$world" -f tools/voyage_views.jq "$@" > "$out/results.json"
echo "voyage-views: all $((8 * repeats)) playback runs verified in $out/results.json"
