#!/bin/sh
# Stage the private comparison, verify a clean extraction and leave the
# shared build/macos and distribution targets alone.
set -eu
folder=build/voyage-r0
app='Stapledons Voyage.app'
page='Flight review.html'
test -d "$folder/$app"
codesign --verify --deep --strict "$folder/$app"
mkdir -p .godot/tmp
work=$(mktemp -d "$PWD/.godot/tmp/voyage-pack.XXXXXX")
echo "Checking private package in $work"
for action in 'Fly trial' 'Fly control' 'Show reports'; do
    install -m 755 tools/voyage_launch.command "$folder/$action.command"
done
install -m 644 design_docs/reports/voyage-r0-review.html "$folder/$page"
# Include only the reviewed files, even if Finder or a previous run left
# extra files in the local staging directory.
mkdir "$work/voyage-r0"
for f in "$app" "$page" 'Fly trial.command' 'Fly control.command' 'Show reports.command'; do
    ditto --norsrc "$folder/$f" "$work/voyage-r0/$f"
done
ditto -c -k --norsrc --keepParent "$work/voyage-r0" "$work/voyage-r0.zip"
ditto -x -k "$work/voyage-r0.zip" "$work/extracted"
restored="$work/extracted/voyage-r0"
codesign --verify --deep --strict "$restored/$app"
cmp "$restored/$page" design_docs/reports/voyage-r0-review.html
for action in 'Fly trial' 'Fly control' 'Show reports'; do
    test -x "$restored/$action.command"
    cmp "$restored/$action.command" tools/voyage_launch.command
done
mv "$work/voyage-r0.zip" "$folder.zip"
(cd build && shasum -a 256 voyage-r0.zip > voyage-r0.zip.sha256 && shasum -a 256 -c voyage-r0.zip.sha256)
echo "voyage-pack: private app, guide, three launchers and signature verified"
