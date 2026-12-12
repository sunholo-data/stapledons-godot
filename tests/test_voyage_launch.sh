#!/bin/sh
# Source the same three .command files with a fake open. Never open a UI in CI.
set -eu
destination=$(mktemp -d "$1/launch.XXXXXX")
dir="$destination/A captain's review"
mkdir -p "$dir/Stapledons Voyage.app"
export HOME="$dir/Offline profile"
for action in 'Fly trial' 'Fly control' 'Show reports'; do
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
    else
        printf '<%s>\n' -n "$dir/Stapledons Voyage.app" --args -- --ship-demo --voyage-trace > "$dir/expected"
        if test "$action" = 'Fly control'; then printf '<--voyage-control>\n' >> "$dir/expected"; fi
    fi
    diff -u "$dir/expected" "$dir/observed"
done
echo "voyage-launch: 3 passed, 0 failures"
