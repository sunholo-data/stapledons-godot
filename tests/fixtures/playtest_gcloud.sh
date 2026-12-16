#!/bin/sh
# W16-2 M2 fake gcloud for tests/test_playtest_exporter.gd and tests/test_no_twitch.gd. It never contacts a cloud
# service. It appends the argv and a nonsecret environment receipt to $PLAYTEST_FAKE_GCLOUD_LOG, then behaves per
# $PLAYTEST_FAKE_GCLOUD_MODE: ok (default), auth, permission, exit42 or sleep. $PLAYTEST_FAKE_GCLOUD_FAIL_CP=1|2
# limits the failure to that copy (the directory copy is 1, latest.json is 2); 0 or unset fails every copy.
log="${PLAYTEST_FAKE_GCLOUD_LOG:-/dev/null}"
mode="${PLAYTEST_FAKE_GCLOUD_MODE:-ok}"
fail_cp="${PLAYTEST_FAKE_GCLOUD_FAIL_CP:-0}"
n=0
if [ -f "$log" ]; then n=$(grep -c '^ARGV ' "$log"); fi
n=$((n + 1))
{
	printf 'ARGV'
	for a in "$@"; do printf ' %s' "$a"; done
	printf '\n'
	printf 'ENV CLOUDSDK_CONFIG=%s\n' "${CLOUDSDK_CONFIG-<unset>}"
} >> "$log"
if [ "$mode" = ok ] || { [ "$fail_cp" != 0 ] && [ "$fail_cp" != "$n" ]; }; then
	exit 0
fi
case "$mode" in
	auth)
		echo "ERROR: (gcloud.storage.cp) You do not currently have an active account selected. Please run: gcloud auth login" >&2
		exit 1 ;;
	permission)
		echo "ERROR: (gcloud.storage.cp) HTTPError 403: caller does not have storage.objects.create access to the Google Cloud Storage object." >&2
		exit 1 ;;
	exit42)
		echo "ERROR: fixture failure" >&2
		exit 42 ;;
	sleep)
		exec sleep 30 ;;
esac
exit 0
