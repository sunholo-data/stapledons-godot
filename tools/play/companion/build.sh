#!/bin/sh
# D-195 (loop-lab §4.3): build the companion page, ttyd 1.7.7's own web client with the game's
# picture-and-sound panel spliced in. ttyd serves it with `-I tools/play/companion/index.html`.
#
#   sh tools/play/companion/build.sh          write tools/play/companion/index.html
#   sh tools/play/companion/build.sh --check  fail if index.html is not what the sources build
#
# The vendored page (vendor/ttyd-1.7.7/index.html) is used unchanged: companion.css goes in a
# <style> before </head>, companion.js in a <script> before </body>, after ttyd's own script, so
# ttyd's client (its websocket protocol, renderer, reconnect and flow control) is exactly ttyd's.
# The title is the game's; no viewport tag is added, so a phone lays the page out as ttyd's own
# page (the terminal's columns do not change). Shell glue only: no Python, nothing fetched.
set -eu
here=$(cd "$(dirname "$0")" && pwd -P)
src="$here/vendor/ttyd-1.7.7/index.html"
want_sha=dea8c4fd372afc6984abe3857438421cc2ef3eb37a5ac5306a9080b5403a2140
got_sha=$(shasum -a 256 "$src" | cut -d' ' -f1)
[ "$got_sha" = "$want_sha" ] || { echo "companion-page: $src is not ttyd 1.7.7's page (sha256 $got_sha)" >&2; exit 1; }
for marker in '</head>' '</body>' '<title>ttyd - Terminal</title>'; do
    grep -qF "$marker" "$src" || { echo "companion-page: $marker not found in $src" >&2; exit 1; }
done

out=$(mktemp "${TMPDIR:-/tmp}/companion-page.XXXXXX")
trap 'rm -f "$out" "$out.css" "$out.js"' EXIT
{ printf '<style type="text/css">/* stapledon companion */\n'; cat "$here/companion.css"; printf '</style>'; } > "$out.css"
{ printf '<script type="text/javascript">/* stapledon companion */\n'; cat "$here/companion.js"; printf '</script>'; } > "$out.js"
# Spliced by byte offsets (grep -bo, head -c, tail -c): the page holds control bytes and one very
# long line, so no line or record tool touches it.
title='<title>ttyd - Terminal</title>'
at() { LC_ALL=C grep -boF "$1" "$src" | cut -d: -f1; }
t=$(at "$title" | head -1); h=$(at '</head>' | head -1); b=$(at '</body>' | tail -1)
size=$(wc -c < "$src" | tr -d ' ')
[ "$t" -lt "$h" ] && [ "$h" -lt "$b" ] || { echo "companion-page: unexpected layout in $src" >&2; exit 1; }
{
    head -c "$t" "$src"
    printf '%s' "<title>Stapledon's Voyage</title>"
    tail -c "+$((t + ${#title} + 1))" "$src" | head -c "$((h - t - ${#title}))"
    cat "$out.css"
    tail -c "+$((h + 1))" "$src" | head -c "$((b - h))"
    cat "$out.js"
    tail -c "+$((b + 1))" "$src"
} > "$out"
[ "$(wc -c < "$out" | tr -d ' ')" -eq "$((size - ${#title} + $(printf '%s' "<title>Stapledon's Voyage</title>" | wc -c) + $(wc -c < "$out.css") + $(wc -c < "$out.js")))" ] || { echo "companion-page: splice size mismatch" >&2; exit 1; }

if [ "${1:-}" = "--check" ]; then
    cmp -s "$out" "$here/index.html" || { echo "companion-page: tools/play/companion/index.html is stale: run sh tools/play/companion/build.sh" >&2; exit 1; }
    echo "companion-page: index.html is ttyd 1.7.7's page with the companion spliced in ($(wc -c < "$out" | tr -d ' ') bytes)"
else
    cp "$out" "$here/index.html"
    echo "companion-page: wrote tools/play/companion/index.html ($(wc -c < "$out" | tr -d ' ') bytes)"
fi
