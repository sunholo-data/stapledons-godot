#!/bin/sh
# The local review shortcuts share a signed app and ordinary user data.
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset AI_LIVE
here=$(cd "$(dirname "$0")" && pwd -P)
app="$here/Stapledons Voyage.app"
test -d "$app" || { echo "Keep the review shortcuts beside Stapledons Voyage.app"; exit 1; }
case ${0##*/} in
    'Fly trial.command')   open -n "$app" --args -- --ship-demo --voyage-trace ;;
    'Fly control.command') open -n "$app" --args -- --ship-demo --voyage-trace --voyage-control ;;
    'Try the Spire.command') open -n "$app" --args --resolution 1280x720 -- --dispatch-review ;;
    'Show reports.command')
        reports="$HOME/Library/Application Support/Godot/app_userdata/Stapledon's Voyage/voyage_traces"
        mkdir -p "$reports"
        open "$reports"
        ;;
    *) echo "Use Fly trial, Fly control, Try the Spire or Show reports in the review folder."; exit 2 ;;
esac
