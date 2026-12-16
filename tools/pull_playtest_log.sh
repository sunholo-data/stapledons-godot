#!/bin/sh
# W16-2 M3: pull the newest playtest bundle (ui/playtest_exporter.gd) from the dev bucket to the Studio.
# Pointer first (playtest-logs/latest.json), then exactly playtest-logs/<id>/ into private staging, then the
# UNCHANGED tools/evidence_secret_guard.sh (--require-candidates, as tools/evidence_publish.sh does) over the staged
# bundle, and only a clean guard replaces the destination. Every refusal leaves the prior destination untouched,
# removes staging and never prints a candidate value (CLI output goes to staging files, never to the terminal).
# Injectable for tests: GCLOUD, JQ, PLAYTEST_PULL_BUCKET, PLAYTEST_PULL_DEST, PLAYTEST_PULL_ALARM (s, default 120),
# PLAYTEST_PULL_CONSUMER (optional command, run with the destination only after a clean publish).
set -eu
umask 077
GCLOUD=${GCLOUD:-gcloud}
JQ=${JQ:-jq}
BUCKET=${PLAYTEST_PULL_BUCKET:-gs://stapledons-voyage-dev-builds}
DEST=${PLAYTEST_PULL_DEST:-.godot/tmp/playtest-latest}
ALARM=${PLAYTEST_PULL_ALARM:-120}
FILES='godot_tail.log screenshot.png sim_trace.ndjson state.json'
SELF=$(cd "$(dirname "$0")" && pwd -P)
stage=
prior=
# The prior destination is parked beside DEST, never inside staging, so no exit path (refusal, set -e, INT, TERM)
# can delete it: cleanup puts it back, and if that fails it says where the copy is.
cleanup() {
  if [ -n "$prior" ] && [ -d "$prior" ] && [ ! -e "$DEST" ]; then
    mv "$prior" "$DEST" 2>/dev/null || printf 'pull-playtest-log: FAILED to restore the prior destination; the prior copy was left at %s\n' "$prior" >&2
  fi
  [ -z "$stage" ] || rm -rf "$stage"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
refuse() { printf 'pull-playtest-log: refused: %s; destination untouched\n' "$1" >&2; exit "${2:-2}"; }

case "$ALARM" in ''|*[!0-9]*) ALARM=120 ;; esac
command -v "$GCLOUD" >/dev/null 2>&1 || refuse 'no gcloud CLI'
command -v "$JQ" >/dev/null 2>&1 || refuse 'no JSON tool (jq)'

parent=$(dirname "$DEST")
mkdir -p "$parent" || refuse 'cannot create the destination directory'
stage=$(mktemp -d "$parent/.playtest-stage.XXXXXX") || refuse 'cannot create staging'

# One bounded CLI call: the Perl alarm survives exec, and output goes to a staging file (not the terminal).
fetch() {
  frc=0
  perl -e 'alarm shift; exec @ARGV; exit 127;' "$ALARM" "$GCLOUD" storage cp --quiet "$1" "$2" >"$stage/cli.out" 2>&1 || frc=$?
  return 0
}

fetch "$BUCKET/playtest-logs/latest.json" "$stage/latest.json"
[ "$frc" = 0 ] && [ -f "$stage/latest.json" ] || refuse "pointer download failed (rc $frc)"

"$JQ" -e . "$stage/latest.json" >/dev/null 2>&1 || refuse 'pointer is not valid JSON'
id=$("$JQ" -er 'if (.id|type)=="string" then .id else error("id") end' "$stage/latest.json" 2>/dev/null) || refuse 'pointer has no string id'
prefix=$("$JQ" -er 'if (.prefix|type)=="string" then .prefix else error("prefix") end' "$stage/latest.json" 2>/dev/null) || refuse 'pointer has no string prefix'
case "$id" in
  ''|*[!ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-]*) refuse 'pointer id is not a plain bundle id' ;;
esac
[ "$prefix" = "playtest-logs/$id/" ] || refuse 'pointer prefix is not exactly playtest-logs/<id>/'

mkdir "$stage/bundle"
fetch "$BUCKET/playtest-logs/$id/*" "$stage/bundle/"
[ "$frc" = 0 ] || refuse "bundle download failed (rc $frc)"
have=$(cd "$stage/bundle" && LC_ALL=C ls -A | tr '\n' ' ')
[ "$have" = "$(printf '%s ' $FILES)" ] || refuse 'bundle is not exactly the four exporter files'

grc=0
sh "$SELF/evidence_secret_guard.sh" --require-candidates -- "$stage/bundle" >"$stage/guard.out" 2>&1 || grc=$?
if [ "$grc" != 0 ]; then
  cat "$stage/guard.out" >&2 # the guard names variables and files, never values
  refuse "secret guard rc $grc" "$grc"
fi

if [ -e "$DEST" ]; then
  parked="$parent/.playtest-prior.$$"
  # A leftover from a crashed run that reused this pid is not ours to nest into, restore or delete.
  [ ! -e "$parked" ] && [ ! -L "$parked" ] || refuse 'prior parking path already exists'
  prior=$parked # tracked before the move so a signal in between cannot lose it
  mv "$DEST" "$parked" || { prior=; refuse 'cannot move the prior destination aside'; }
fi
if ! mv "$stage/bundle" "$DEST"; then
  if [ -n "$prior" ]; then
    if mv "$prior" "$DEST"; then prior=
    else
      kept=$prior; prior= # cleanup must not retry or mention it again
      printf 'pull-playtest-log: FAILED: cannot publish and cannot restore the prior destination; the prior copy was left at %s\n' "$kept" >&2
      exit 2
    fi
  fi
  refuse 'cannot publish the destination'
fi
[ -z "$prior" ] || { rm -rf "$prior"; prior=; }
printf 'pull-playtest-log: guard clean; %s published to %s (%s)\n' "$id" "$DEST" "$(printf '%s' "$FILES")"
if [ -n "${PLAYTEST_PULL_CONSUMER:-}" ]; then "$PLAYTEST_PULL_CONSUMER" "$DEST"; fi
