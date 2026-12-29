#!/bin/sh
# macOS release check. Use only a temporary profile, with no external compiler,
# package cache, provider credentials or player data in the environment.
set -eu
app=$1
case "$app" in /*) ;; *) app="$PWD/$app";; esac
expected=$(cat runtime/build_version.txt)
test -n "$expected"
codesign --verify --deep --strict "$app"
name=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist")
exe="$app/Contents/MacOS/$name"
test -x "$exe"
mkdir -p .godot/tmp
out=$(mktemp -d "$PWD/.godot/tmp/voyage-review.XXXXXX")
mkdir -p "$out/home" "$out/scratch"
user="$out/home/Library/Application Support/Godot/app_userdata/Stapledon's Voyage"
echo "Local review logs in $out"
run_app() {
    tag=$1 frames=$2 marker=$3 limit=$4
    shift 4
    sh tools/script_gate.sh "app-$tag" "$out/$tag.log" "$limit" '^app-probe: 1 exit, 0 failures$' -- \
        env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$out/home" TMPDIR="$out/scratch/" \
        /bin/sh -c 'cd "$HOME" && /usr/bin/time -p "$@" && echo "app-probe: 1 exit, 0 failures"' \
        sh "$exe" --headless --audio-driver Dummy --quit-after "$frames" -- "$@"
    grep -F "$marker" "$out/$tag.log" || { echo "Missing $marker"; exit 1; }
    if grep -E '^((current-ship|ship-demo|painted-levels|sound-smoke).*FAIL|SCRIPT ERROR)' "$out/$tag.log"; then exit 1; fi
}
run_app title 12 'title-screen: OK' 120 --voyage-trace
grep -Fq "build $expected" "$out/title.log"
run_app cold 120 'current-ship-startup: OK' 300 --ship-demo --voyage-trace
set -- "$user"/runtime-*/runtime/bin/ailang
test "$#" = 1 && test -x "$1"
"$1" --version | grep -Fx 'Full:   32083c851ac1938a6a23f580893b5ad7881d5f8a'
cmp runtime/bin/ailang "$1"
run_app control 120 'current-ship-startup: OK' 300 --ship-demo --voyage-trace --voyage-control
jq -es --arg build "$expected" '
   (length == 2) and (map(.blocking_control) | sort == [false, true]) and
   all(.[]; .build == $build and .seed == 424242 and .native == false and .local_only and
       .chart_input_before_shortcuts == true and .display_changes == 0 and .presentation == null and
       .has_reach_section and .has_reach == false and .registry_count == 0 and
       (.slow_frames | type == "array") and
       .frames >= 100 and .bridge.receipt.samples > 0 and (.phases | length) > 0)
' "$user"/voyage_traces/*.json > /dev/null
run_app painted 1200 'painted-levels-export-smoke: OK' 180 --painted-levels-smoke
run_app sound 1200 'sound-smoke: OK' 120 --sound-smoke
run_app dispatch 600 'dispatch-review: 4 paths passed' 120 --dispatch-review --dispatch-check
run_app voyage 100000 'ship-demo-export-smoke: OK' 1200 --ship-demo-smoke
grep -F 'ship-demo-smoke-stage arrival: true' "$out/voyage.log"
# Keep both traces and all logs. Release the private runtime and cache in
# the freshly allocated test profile only after every gate has passed.
mv "$user/voyage_traces" "$out/"
rm -rf -- "${out:?}/home" "$out/scratch"
echo "voyage-review: release startup, control, traces, assets, sound, Spire decisions and arrival verified for $expected"
