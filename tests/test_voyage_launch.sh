#!/bin/sh
# Source the same four .command files with a fake open. Never open a UI in CI.
set -eu
destination=$(mktemp -d "$1/launch.XXXXXX")
dir="$destination/A captain's review"
mkdir -p "$dir/Stapledons Voyage.app"
export HOME="$dir/Offline profile"
for action in 'Fly trial' 'Fly control' 'Show reports' 'Try the Spire'; do
    launcher="$dir/$action.command"
    install -m 755 tools/voyage_launch.command "$launcher"
    sh -n "$launcher"
    # Keep every test offline, including this stub. Require the explicit
    # cleanup even when the parent environment is already clean.
    grep -Fxq 'unset AI_LIVE' "$launcher"
    sh -eu -c '
        open() {
            if printenv AI_LIVE >/dev/null; then exit 1; fi
            printf "<%s>\n" "$@"
        }
        . "$0"
    ' "$launcher" > "$dir/observed"
    if test "$action" = 'Show reports'; then
        reports="$HOME/Library/Application Support/Godot/app_userdata/Stapledon's Voyage/voyage_traces"
        test -d "$reports"
        printf '<%s>\n' "$reports" > "$dir/expected"
    elif test "$action" = 'Try the Spire'; then
        printf '<%s>\n' -n "$dir/Stapledons Voyage.app" --args --resolution 1280x720 -- --dispatch-review > "$dir/expected"
    else
        printf '<%s>\n' -n "$dir/Stapledons Voyage.app" --args -- --ship-demo --voyage-trace > "$dir/expected"
        if test "$action" = 'Fly control'; then printf '<--voyage-control>\n' >> "$dir/expected"; fi
    fi
    diff -u "$dir/expected" "$dir/observed"
done
guide=design_docs/reports/voyage-r0-review.html
recorder=design_docs/reports/voyage-r0-results.html
if command -v node > /dev/null; then
    node tests/test_voyage_summary.mjs "$guide"
fi
grep -Fq 'Try the Spire.command' "$guide"
grep -Fq 'href="voyage-r0-results.html"' "$guide"
grep -Fq 'href="voyage-r0-review.html"' "$recorder"
# Compare the last received beam, which freezes on the return, with the
# separate clocks. All four samples come from protocol 2.21 on the same tape.
sed -n 's/^const checkpoints=\(.*\);$/\1/p' "$guide" |
    jq -es 'length==1 and .[0] == [
        [0.30786068185682514,2.1823513236033687,0.021833275832214394,true],
        [0.61572136054484,4.364702644037912,0.043657898470579326,true],
        [0.9128068628240905,6.470670754457202,0.28253204908519614,false],
        [1.2314423591208195,8.729402731793552,8.729386870261232,true]]' >/dev/null
grep -Fq 'id="beamTime"' "$guide"
grep -Fq 'id="burnReadings"' "$guide"
# Timings for an actual watch, measured from first receipt of the hold.
# A different seed, role or playback speed changes what the captain sees.
grep -Fq 'href="voyage-r0-results.html#watch"' "$guide"
grep -Fq 'id="watch"' "$recorder"
grep -Fq 'src="../../data/crew/portraits/medic_sad.png"' "$recorder"
test -s data/crew/portraits/medic_sad.png
sed -n 's/^const watchTimes=\(.*\);$/\1/p' "$recorder" |
    jq -es --rawfile watch design_docs/reports/voyage-r0/watch-days.tsv '
        ($watch | split("\n")[1:-1] | map(split("\t"))) as $rows |
        length == 1 and (.[0] | length) == 41 and
        .[0] == [$rows[][1] | tonumber] and
        [$rows[][0] | tonumber] == [range(241;282)] and
        .[0][0] == 0 and .[0][19] == 1817137 and .[0][-1] == 4050604 and
        all(range(1;41) as $i | (.[0][$i] > .[0][$i-1]); .) and
        all($rows[]; .[4] == "h241-breakdown-medic" and
            .[5] == (if (.[0]|tonumber) < 260 then "issue-q-t241a8-medic" else "-" end))
    ' > /dev/null
# Every trace shown in the recorder must have six complete seconds and
# the slow-frame counts from the six native flights in the R0 report.
sed -n '/^const flights=\[$/,/^\];$/ { s/^const flights=//; s/;$/ /; p; }' "$recorder" |
    jq -e '
        def intervals($mode; $pace): [.[][$mode][$pace][][0]];
        def counts($mode; $pace):
            intervals($mode; $pace) | [length, (map(select(. > 50000))|length)];
        length == 3 and
        all(.[] | (.trial, .control) | (.["1"], .["4"]);
            all(.[]; length == 2 and .[0] > 0 and .[1] >= 0) and
            (map(.[0])|add) >= 6000000) and
        counts("control"; "1") == [1040,36] and counts("trial"; "1") == [1386,0] and
        counts("control"; "4") == [78,75] and counts("trial"; "4") == [2462,1]
    ' > /dev/null
echo "voyage-launch: 4 launchers and 2 offline pages passed, 0 failures"
