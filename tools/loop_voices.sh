#!/bin/sh
# R3-LOOP-LAB A2 (design loop-lab.md §6.3): live voices for the loop lab, `make play VOICES=live`.
# Attended only. Runs the game's unchanged ai service (ai/service.ail --entry live, the Godot Live AI
# panel's own service) beside the TUI, and the TUI talks to it through two files: it appends a
# request line to <dir>/requests.ndjson and reads the answer from <dir>/out.ndjson.
#
# Keys, as the Godot app takes them (ui/settings/ai_settings.gd, AiBridge.live_plan):
#   - a key saved in the app (~/Library/Application Support/Godot/app_userdata/Stapledon's Voyage/
#     ai_key_gemini, ai_key_openrouter) wins over the environment's GOOGLE_API_KEY /
#     OPENROUTER_API_KEY (W16-1, file > env); an env key is copied to a 0600 file in <dir>, which
#     is removed when the game ends. The service gets key FILES, never key text on a command line.
#   - the service runs under `env -i` with only PATH and HOME, Vertex and gcloud credentials fenced
#     off, `--ai-no-adc`, and the two provider hosts (LIVE_WRAP's rules, tools/ai_live_guard.sh F).
#   - AI_LIVE=1 reaches the service only when this script was asked for live voices, both ends are
#     a terminal (an attended game, not a test or a pipe) and a key exists; otherwise the service
#     is not started, and every voice in the game is the offline line.
# Spend: the per-game ceiling (CEILING, US$, default 2.00; OQ6) is the service's own ledger, kept in
# <dir>/cache/usage.ndjson; the TUI shows the running total beside the build.
# This script never prints, logs or writes a key anywhere but the 0600 file it removes.
#
# Usage: tools/loop_voices.sh <dir> <ailang> <ceiling> -- <the TUI command...>
#   The TUI command gets "voices":"<dir>" in its arguments from make; this script only starts the
#   service, runs the TUI in the foreground, and stops the service after.
#
# Live counsel smoke check (W3.5, attended only, capped at US$0.50 — DO NOT run in CI/sandbox):
#   tools/loop_voices.sh .godot/tmp/counsel-smoke runtime/bin/ailang 0.50 -- \
#     runtime/bin/ailang run --bytecode --package-dir sim --caps IO,FS \
#     --entry main sim/tools/loop_play.ail --args-json '{"seed":7,"voices":".godot/tmp/counsel-smoke","ceiling":0.50}'
#   (Batched card counsel uses sim/loop/voice.ail counselBatchAsk / applyCounselBatch; each voice
#    shows its authored calibrated line first and swaps in the live line only if validateCounselReply passes.)
set -u
dir=$1; ailang=$2; ceiling=$3; shift 3
[ "${1:-}" = "--" ] && shift
umask 077
mkdir -p "$dir/cache" && chmod 700 "$dir" || exit 2
: > "$dir/requests.ndjson"; : > "$dir/out.ndjson"
root=$(pwd -P)
appdir="$HOME/Library/Application Support/Godot/app_userdata/Stapledon's Voyage"

# A provider's key file: the app's saved key, else the environment's copied to a 0600 file.
keyfile() {
	p=$1; var=$2
	if [ -s "$appdir/ai_key_$p" ]; then printf '%s' "$appdir/ai_key_$p"; return; fi
	eval "v=\${$var:-}"
	if [ -n "$v" ]; then
		f="$dir/.key_$p"; : > "$f"; chmod 600 "$f"; printf '%s' "$v" > "$f"; printf '%s' "$f"
	fi
	v=
}
g=$(keyfile gemini GOOGLE_API_KEY); o=$(keyfile openrouter OPENROUTER_API_KEY)
cleanup() { rm -f "$dir/.key_gemini" "$dir/.key_openrouter" "$dir/in.fifo"; [ -n "${feed:-}" ] && kill "$feed" 2>/dev/null; [ -n "${svc:-}" ] && kill "$svc" 2>/dev/null; [ -n "${baker:-}" ] && kill "$baker" 2>/dev/null; return 0; }
trap cleanup EXIT INT TERM HUP

allowed=0
if { [ -t 0 ] || { [ -p 0 ] && [ "${TERM_PROGRAM:-}" = tern ]; }; } && [ -t 1 ] && [ -n "$g$o" ]; then allowed=1; fi
if [ $allowed = 1 ]; then
	# Text only (voices are words), unless pictures are on (D-193): then the image route serves world
	# pictures too; the TUI asks for no other media kind.
	textonly=true; [ -n "${LOOP_PICTURES_DIR:-}" ] && textonly=false
	cfg="{\"provider\":\"live\",\"keys_present\":[],\"text_only\":$textonly,\"cache_dir\":\"$dir/cache\",\"routing\":\"$root/data/ai/routing.json\",\"fixtures\":\"$root/ai/fixtures\",\"ceiling_usd\":$ceiling,\"spent\":[]}"
	image=$(sed -n 's/.*"image": *"\([^"]*\)".*/\1/p' data/ai/models.json | head -1)
	# The service reads requests from a FIFO that tail -f feeds, and answers into out.ndjson.
	rm -f "$dir/in.fifo"; mkfifo "$dir/in.fifo" || exit 2
	tail -n +1 -f "$dir/requests.ndjson" > "$dir/in.fifo" &
	feed=$!
	# LIVE_WRAP's shape (bridge/ai_bridge.gd; tools/ai_live_guard.sh rule F). An image takes 20 to 60 s and a
	# 1K PNG answer is about 2 MB, past std/net's 30 s and 5 MB defaults (D-193).
	l=; [ $allowed = 1 ] && l=AI_LIVE=1; /usr/bin/env -i PATH="$PATH" HOME="$HOME" GOOGLE_APPLICATION_CREDENTIALS=/nonexistent GOOGLE_GENAI_USE_VERTEXAI=false CLOUDSDK_CONFIG=/nonexistent $l /bin/sh -c 'if [ -n "$1" ]; then GOOGLE_API_KEY=$(cat "$1"); export GOOGLE_API_KEY; fi; if [ -n "$2" ]; then OPENROUTER_API_KEY=$(cat "$2"); export OPENROUTER_API_KEY; fi; shift 2; exec "$@"' sh "$g" "$o" "$ailang" run --quiet --bytecode --package-dir ai --caps IO,FS,Env,Net,AI --ai-no-adc ${g:+--ai "$image" --ai-key-file "$g"} --net-allow-domains generativelanguage.googleapis.com,openrouter.ai --net-timeout 120s --net-max-bytes 24MB --entry live --args-json "$cfg" ai/service.ail < "$dir/in.fifo" > "$dir/out.ndjson" 2> "$dir/service.log" &
	svc=$!
	echo "loop_voices: live voices on (keys: ${g:+gemini }${o:+openrouter}; ceiling US\$$ceiling a game)" >&2
else
	if [ -z "$g$o" ]; then why="no key (save one in the app's Live AI panel, or set GOOGLE_API_KEY / OPENROUTER_API_KEY)"; else why="not a terminal"; fi
	echo "loop_voices: live voices off: $why; every voice is its offline line" >&2
	printf '%s\n' '{"v":1,"type":"fatal","code":"config","detail":"live voices off"}' > "$dir/out.ndjson"
fi
# D-193: pictures of worlds. The same service paints a missing world picture (kind world, the
# image route, the same ledger and ceiling); the TUI copies it into the corpus (LOOP_PICTURES_DIR)
# and this loop bakes it for the terminal (Godot headless, tools/picture_bake.gd) within seconds.
if [ $allowed = 1 ] && [ -n "${LOOP_PICTURES_DIR:-}" ]; then
	( while kill -0 $$ 2>/dev/null; do sh tools/picture_assets.sh bake-missing "$LOOP_PICTURES_DIR" > "$dir/bake.log" 2>&1; sleep 2; done ) &
	baker=$!
fi
"$@"
