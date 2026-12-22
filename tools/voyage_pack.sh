#!/bin/sh
# Stage the private comparison, verify a clean extraction and leave the
# shared build/macos and distribution targets alone.
set -eu
folder=build/voyage-r0
app='Stapledons Voyage.app'
page='Flight review.html'
recorder='Flight results.html'
test -d "$folder/$app"
codesign --verify --deep --strict "$folder/$app"
mkdir -p .godot/tmp
work=$(mktemp -d "$PWD/.godot/tmp/voyage-pack.XXXXXX")
echo "Checking private package in $work"
for action in 'Fly trial' 'Fly control' 'Show reports' 'Try the Spire'; do
    install -m 755 tools/voyage_launch.command "$folder/$action.command"
done
sed 's/href="voyage-r0-results\.html/href="Flight%20results.html/g' design_docs/reports/voyage-r0-review.html > "$folder/$page"
# Keep the offline recorder self-contained. Use the same medic portrait as Crew.
base64 < data/crew/portraits/medic_sad.png > "$work/portrait"
awk '
  NR==FNR {portrait=portrait $0; next}
  {sub(/href="voyage-r0-review\.html"/, "href=\"Flight%20review.html\"")}
  {sub(/src="[^"]*medic_sad\.png"/, "src=\"data:image/png;base64," portrait "\"")}
  {print}
' "$work/portrait" design_docs/reports/voyage-r0-results.html > "$folder/$recorder"
# Include only the reviewed files, even if Finder or a previous run left
# extra files in the local staging directory.
mkdir "$work/voyage-r0"
for f in "$app" "$page" "$recorder" 'Fly trial.command' 'Fly control.command' 'Show reports.command' 'Try the Spire.command'; do
    ditto --norsrc "$folder/$f" "$work/voyage-r0/$f"
done
ditto -c -k --norsrc --keepParent "$work/voyage-r0" "$work/voyage-r0.zip"
ditto -x -k "$work/voyage-r0.zip" "$work/extracted"
restored="$work/extracted/voyage-r0"
codesign --verify --deep --strict "$restored/$app"
cmp "$restored/$page" "$folder/$page"
cmp "$restored/$recorder" "$folder/$recorder"
grep -Fq 'href="Flight%20results.html"' "$restored/$page"
grep -Fq 'href="Flight%20results.html#watch"' "$restored/$page"
grep -Fq 'href="Flight%20review.html"' "$restored/$recorder"
grep -Fq 'src="data:image/png;base64,' "$restored/$recorder"
for action in 'Fly trial' 'Fly control' 'Show reports' 'Try the Spire'; do
    test -x "$restored/$action.command"
    cmp "$restored/$action.command" tools/voyage_launch.command
done
mv "$work/voyage-r0.zip" "$folder.zip"
(cd build && shasum -a 256 voyage-r0.zip > voyage-r0.zip.sha256 && shasum -a 256 -c voyage-r0.zip.sha256)
# The two temporary app bundles alone cost about 1.5 GiB per run.
# Keep a failed staging area for diagnosis. On success only the ZIP and
# installed review in build/ are needed.
rm -rf -- "${work:?}"
echo "voyage-pack: private app, guide, flight recorder, four launchers and signature verified"
