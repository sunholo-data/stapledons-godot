#!/bin/sh
# One pass predicate for every Godot --script gate (row 7x). Godot 4.7 exits 0 when the script fails
# to parse, and never exits when a runtime error stops _init before quit(), so rc alone proves nothing.
# usage: sh tools/script_gate.sh NAME LOG TIMEOUT_S SUMMARY_ERE [WANT_RC] -- command [args...]
# Passes only on all four: an exit inside TIMEOUT_S wall seconds with rc == WANT_RC (default 0); no
# 'SCRIPT ERROR' in the log; a line matching SUMMARY_ERE (which must start with ^). The command runs
# through env, so a leading VAR=value (as $(GODOT_SIM) expands) and `env -u X` both work. All output
# goes to LOG. A pass prints one line; a failure prints the log's non-ok lines (last 40) and every reason.
# An independent Perl supervisor runs the command in its own process group. At the deadline it
# sends TERM, waits up to 2 s, then KILLs the group and exits 142. On HUP, INT or TERM it uses
# a 0.5 s grace and exits 128+signal. A child that calls setsid or setpgrp escapes group cleanup.
# No --script gate does that today.
set -u
usage() { echo "script-gate: usage: script_gate.sh NAME LOG TIMEOUT_S SUMMARY_ERE [WANT_RC] -- command [args...]"; exit 2; }
[ $# -ge 6 ] || usage
name=$1 log=$2 limit=$3 summary=$4
shift 4
want=0
if [ "$1" != -- ]; then want=$1; shift; fi
[ $# -ge 2 ] && [ "$1" = -- ] || usage
shift
case $limit in '' | *[!0-9]*) echo "script-gate: $name: TIMEOUT_S must be whole seconds, got '$limit'"; exit 2 ;; esac
[ "$limit" -ge 1 ] || { echo "script-gate: $name: TIMEOUT_S must be at least 1"; exit 2; }
case $want in '' | *[!0-9]*) echo "script-gate: $name: WANT_RC must be a number, got '$want'"; exit 2 ;; esac
case $summary in '^'?*) ;; *) echo "script-gate: $name: SUMMARY_ERE must start with ^ (got '$summary')"; exit 2 ;; esac
mkdir -p "$(dirname "$log")"
start=$(date +%s)
perl -e 'use POSIX qw(:sys_wait_h :signal_h); use Time::HiRes (); my $secs = shift; my ($pid, $busy); sub reap { $busy = 1; my $g = Time::HiRes::time() + shift; kill "TERM", -$pid; while (Time::HiRes::time() < $g) { last if waitpid($pid, WNOHANG) == $pid; select(undef, undef, undef, 0.05) } kill "KILL", -$pid; waitpid($pid, 0); kill "KILL", -$pid } my %sn = (HUP => 1, INT => 2, TERM => 15); for my $s (keys %sn) { $SIG{$s} = sub { return if $busy; reap(0.5) if $pid; exit 128 + $sn{$s} } } my ($set, $old) = (POSIX::SigSet->new(SIGHUP, SIGINT, SIGTERM), POSIX::SigSet->new); sigprocmask(SIG_BLOCK, $set, $old); $pid = fork; die "fork: $!" unless defined $pid; if ($pid == 0) { setpgrp(0, 0); sigprocmask(SIG_SETMASK, $old); exec @ARGV or exit 127; } setpgrp($pid, $pid); sigprocmask(SIG_SETMASK, $old); my $end = time + $secs; my $st; while (1) { my $r = waitpid($pid, WNOHANG); if ($r == $pid) { $st = $?; last } if (time >= $end) { reap(2); exit 142 } select(undef, undef, undef, 0.1) } exit($st & 127 ? 128 + ($st & 127) : $st >> 8)' "$limit" env "$@" > "$log" 2>&1
rc=$?
secs=$(($(date +%s) - start))
why=""
if [ "$rc" -eq 142 ]; then why="$why; timeout after $limit s (rc 142): a runtime error before quit() leaves Godot running"
elif [ "$rc" -ne "$want" ]; then why="$why; rc $rc, want $want"; fi
se=$(grep -c 'SCRIPT ERROR' "$log")
[ "$se" -eq 0 ] || why="$why; $se SCRIPT ERROR line(s) (Godot exits 0 on a parse error)"
line=$(grep -E -- "$summary" "$log" | tail -n 1)
[ -n "$line" ] || why="$why; no summary line matching $summary (rc $rc with no summary is a load failure, not a result)"
# Zero probe (row 7x B2, judge survivor 2; per count after B2 quorum r1): a positive gate (WANT_RC 0) passes only on
# a summary with a nonzero standalone number, and only when SUMMARY_ERE refuses each variant of the line with ONE
# such number zeroed, so neither a loose ERE (^.) nor one loose count beside a bound one ([0-9]* pairs) passes.
# Numbers already 0 (0 failures) are not probed. Negative controls (WANT_RC > 0) are exempt.
if [ -n "$line" ] && [ "$want" -eq 0 ]; then
  n=$(printf '%s\n' "$line" | grep -oE '[0-9]+' | grep -c .)
  k=1 counted=0
  while [ "$k" -le "$n" ]; do
    v=$(printf '%s\n' "$line" | sed -E "s/(^|[^A-Za-z0-9_.-])[0-9]+/\\10/$k")
    if [ "$v" != "$line" ]; then
      counted=1
      if printf '%s\n' "$v" | grep -qE -- "$summary"; then why="$why; SUMMARY_ERE also matches '$v' (count $k zeroed; bind it: [1-9][0-9]*)"; break; fi
    fi
    k=$((k + 1))
  done
  [ "$counted" = 1 ] || why="$why; summary '$line' carries no nonzero count (print one, e.g. N passed, 0 failures)"
fi
if [ -n "$why" ]; then
  grep -v -E '^[[:space:]]*ok[[:space:]]' "$log" | tail -n 40
  echo "script-gate: $name FAIL$why (log $log)"
  exit 1
fi
echo "script-gate: $name ok: $line (rc $rc, no SCRIPT ERROR, $secs s of $limit s)"
