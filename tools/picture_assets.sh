#!/bin/sh
# D-193 (loop-lab §4.1, "Pictures of worlds"): the shared, content-addressed corpus of generated
# world pictures, in the public bucket like the sky (D-18).
#
#   tools/picture_assets.sh verify  [dir]     every pinned picture present in <dir>/blobs matches its pin
#   tools/picture_assets.sh fetch   [dir]     download the pinned pictures missing from <dir>/blobs (anonymous
#                                             HTTPS, sha256-checked), then bake them for the terminal
#   tools/picture_assets.sh bake-missing [dir]  bake every blob without a bake (Godot, tools/picture_bake.gd);
#                                             a no-op without Godot or with nothing to bake
#   tools/picture_assets.sh has-all [dir]       exit 0 when every pinned picture's blob is in <dir>/blobs (by
#                                             name, no hashing: make play fetches only when one is missing)
#   tools/picture_assets.sh publish [dir]     maintainers (gcloud auth): fold the player's own pictures
#                                             (<dir>/local.ndjson) into the shared index and pins, scan them
#                                             for secret values (tools/evidence_secret_guard.sh), then upload
#                                             each to gs://$BUCKET/pictures/<sha256>.png (never overwrites)
#
# Layout. Tracked: data/pictures/index.ndjson (one line per picture: key, the conditions' canonical
# text, sha256, model, seed, prompt sha256, "generated": true) and data/pictures/SHA256SUMS
# ("<sha256>  pictures/<sha256>.png" or ".jpg": Gemini answers world pictures as JPEG). Untracked
# (<dir>, default data/raw/pictures): blobs/<sha256>.png|.jpg,
# baked/<sha256>.cells|.six, local.ndjson (pictures painted on this machine, not yet published).
# A picture's key is the sha256 of its conditions (sim/loop/picture.ail); its blob is named by the
# PNG's own sha256, so a blob can never be swapped under a key.
set -eu

DIR="${2:-data/raw/pictures}"
INDEX=data/pictures/index.ndjson
SUMS=data/pictures/SHA256SUMS
BUCKET="${PICTURES_BUCKET:-stapledons-voyage-assets}"
BASE="${PICTURES_BASE_URL:-https://storage.googleapis.com/$BUCKET}"
GODOT="${GODOT:-godot}"

# One pinned picture per line: "<sha256> <png|jpg>".
pins() { [ -f "$SUMS" ] && grep -E '^[0-9a-f]{64}  pictures/[0-9a-f]{64}\.(png|jpg)$' "$SUMS" | sed -E 's/^([0-9a-f]{64})  pictures\/[0-9a-f]{64}\.(png|jpg)$/\1 \2/' || true; }
digest() { shasum -a 256 "$1" | cut -d' ' -f1; }

verify() {
    tally=$(mktemp); trap 'rm -f "$tally"' EXIT; n=0
    pins | while read -r sum ext; do
        f="$DIR/blobs/$sum.$ext"; [ -f "$f" ] || continue
        n=$((n + 1))
        [ "$(digest "$f")" = "$sum" ] || { echo "  MISMATCH $f"; echo x >> "$tally"; }
    done
    bad=$(wc -l < "$tally" | tr -d ' ')
    [ "$bad" -eq 0 ] || { echo "pictures-verify: $bad pictures differ from their pins"; return 1; }
    echo "pictures-verify: the pinned pictures here match $SUMS ($(pins | wc -l | tr -d ' ') pinned)"
}

has_all() {
    pins | while read -r sum ext; do [ -f "$DIR/blobs/$sum.$ext" ] || { echo missing; break; }; done | grep -q missing && return 1
    return 0
}

bake_missing() {
    [ -d "$DIR/blobs" ] || return 0
    need=0
    for f in "$DIR"/blobs/*.png "$DIR"/blobs/*.jpg; do
        [ -f "$f" ] || continue
        b=$(basename "$f"); b=${b%.*}
        [ -f "$DIR/baked/$b.cells" ] && [ -f "$DIR/baked/$b.web.jpg" ] || need=1
    done
    [ "$need" = 1 ] || return 0
    command -v "$GODOT" >/dev/null 2>&1 || { echo "pictures-bake: no Godot ($GODOT); the caption stands in" >&2; return 0; }
    "$GODOT" --headless --path . --script tools/picture_bake.gd -- "$(cd "$DIR" && pwd -P)"
}

fetch() {
    mkdir -p "$DIR/blobs" && { [ -f data/raw/.gdignore ] || { mkdir -p data/raw; : > data/raw/.gdignore; }; }
    tally=$(mktemp); trap 'rm -f "$tally"' EXIT
    pins | while read -r sum ext; do
        f="$DIR/blobs/$sum.$ext"
        if [ -f "$f" ] && [ "$(digest "$f")" = "$sum" ]; then continue; fi
        url="$BASE/pictures/$sum.$ext"
        if ! curl -fsSL --max-time "${CURL_MAX_TIME:-120}" -o "$f.part" "$url"; then
            rm -f "$f.part"; echo "  absent   $url"; echo x >> "$tally"; continue
        fi
        if [ "$(digest "$f.part")" != "$sum" ]; then rm -f "$f.part"; echo "  CORRUPT  $url"; echo x >> "$tally"; continue; fi
        mv "$f.part" "$f"; echo "  fetched  $f"
    done
    bake_missing
    missing=$(wc -l < "$tally" | tr -d ' ')
    [ "$missing" -eq 0 ] || { echo "pictures-assets: $missing pinned picture(s) not fetched"; return 1; }
    echo "pictures-assets: $(pins | wc -l | tr -d ' ') pinned pictures in $DIR/blobs"
}

publish() {
    command -v gcloud >/dev/null || { echo "pictures-publish: needs gcloud (maintainers only)" >&2; exit 1; }
    local_idx="$DIR/local.ndjson"
    [ -s "$local_idx" ] || { echo "pictures-publish: nothing painted here ($local_idx is empty)"; return 0; }
    stage=$(mktemp -d); trap 'rm -rf "$stage"' EXIT
    # Each new picture: its blob must match its sha; its key must not be in the shared index yet.
    : > "$stage/new.ndjson"
    while IFS= read -r line; do
        sha=$(printf '%s' "$line" | sed -n 's/.*"sha256":"\([0-9a-f]\{64\}\)".*/\1/p')
        key=$(printf '%s' "$line" | sed -n 's/.*"key":"\([0-9a-f]\{64\}\)".*/\1/p')
        [ -n "$sha" ] && [ -n "$key" ] || { echo "pictures-publish: a local line without key or sha256" >&2; exit 1; }
        ext=png; [ -f "$DIR/blobs/$sha.jpg" ] && ext=jpg
        [ -f "$DIR/blobs/$sha.$ext" ] && [ "$(digest "$DIR/blobs/$sha.$ext")" = "$sha" ] || { echo "pictures-publish: $sha missing or not matching" >&2; exit 1; }
        if [ -f "$INDEX" ] && grep -q "\"key\":\"$key\"" "$INDEX"; then continue; fi
        grep -q "\"key\":\"$key\"" "$stage/new.ndjson" && continue
        printf '%s\n' "$line" >> "$stage/new.ndjson"
        cp "$DIR/blobs/$sha.$ext" "$stage/$sha.$ext"
    done < "$local_idx"
    [ -s "$stage/new.ndjson" ] || { echo "pictures-publish: every local picture is already shared"; return 0; }
    # Secret values (memory: evidence publish secret guard): the environment's key-like variables and
    # the keys the app saved (copied into this shell's environment for the scan only, never printed).
    appdir="$HOME/Library/Application Support/Godot/app_userdata/Stapledon's Voyage"
    if [ -s "$appdir/ai_key_gemini" ]; then PICTURES_GUARD_GEMINI_KEY=$(cat "$appdir/ai_key_gemini"); export PICTURES_GUARD_GEMINI_KEY; fi
    if [ -s "$appdir/ai_key_openrouter" ]; then PICTURES_GUARD_OPENROUTER_KEY=$(cat "$appdir/ai_key_openrouter"); export PICTURES_GUARD_OPENROUTER_KEY; fi
    sh tools/evidence_secret_guard.sh --require-candidates -- "$stage" || { echo "pictures-publish: refused by the secret guard; nothing uploaded" >&2; exit 1; }
    unset PICTURES_GUARD_GEMINI_KEY PICTURES_GUARD_OPENROUTER_KEY
    for f in "$stage"/*.png "$stage"/*.jpg; do
        [ -f "$f" ] || continue
        name=$(basename "$f"); obj="gs://$BUCKET/pictures/$name"
        if gcloud storage objects describe "$obj" >/dev/null 2>&1; then echo "  exists   $obj"; continue; fi
        gcloud storage cp --no-clobber --cache-control="public, max-age=31536000, immutable" "$f" "$obj"
        echo "  uploaded $obj"
    done
    mkdir -p "$(dirname "$INDEX")"
    cat "$stage/new.ndjson" >> "$INDEX"
    for f in "$stage"/*.png "$stage"/*.jpg; do [ -f "$f" ] || continue; name=$(basename "$f"); echo "${name%.*}  pictures/$name"; done >> "$SUMS"
    sort -u -o "$SUMS" "$SUMS"
    echo "pictures-publish: $(wc -l < "$stage/new.ndjson" | tr -d ' ') picture(s) shared; commit $INDEX and $SUMS"
}

case "${1:-}" in
    verify) verify ;;
    fetch) fetch ;;
    bake-missing) bake_missing ;;
    has-all) has_all ;;
    publish) publish ;;
    *) echo "usage: $0 verify|fetch|bake-missing|has-all|publish [dir]" >&2; exit 2 ;;
esac
