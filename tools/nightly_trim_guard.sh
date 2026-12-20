#!/bin/sh
# D-232 B guard (row 7cd): main's nightly, make test with LOOP_SUITES=off (tools/rig_check.sh), runs no loop-lab
# suite: no loop-* target in its closure (the closure the profiler records) and no sim/loop/ test in make sim.
# Controls, every run: a planted loop target is caught by the same detector; the unset closure still has loop-*
# targets (so the variable, not their absence, is what trims); the sim list is non-empty and equals an independent
# find of sim/**/*_test.ail minus sim/loop/ (a new test file anywhere else is in it).
# Its own test: hook sits under ifeq LOOP_SUITES off: in the nightly closure, absent from the unset one (play's make test).
#   sh tools/nightly_trim_guard.sh [extra make args, e.g. -f Makefile -f planted.mk]
set -eu
unset MAKELEVEL MAKEFLAGS MFLAGS MAKEOVERRIDES GNUMAKEFLAGS MAKE_TERMOUT MAKE_TERMERR LOOP_SUITES   # a guard run inside the nightly (make LOOP_SUITES=off -k test) must not hand its variables to the queries
M=${NTG_MAKE:-make}; SP=${SUITE_PROFILE:-tools/suite_profile.sh}; SP=$(cd "$(dirname "$SP")" && pwd -P)/$(basename "$SP"); fails=0
fail() { echo "nightly-trim-guard: FAIL $*"; fails=$((fails + 1)); }
loops() { grep -E '^loop-' || true; }
T=$(mktemp -d "${TMPDIR:-/tmp}/nightly-trim-guard.XXXXXX"); trap 'rm -rf "$T"' EXIT
# 0. Detector control: a planted loop prerequisite of test is caught.
printf 'test: sim loop-planted\nsim:\nloop-planted:\n' > "$T/plant.mk"
(cd "$T" && sh "$SP" closure --make "$M" -- -f plant.mk test) > "$T/plant.txt"
[ -n "$(loops < "$T/plant.txt")" ] || fail "control: the detector missed a planted loop-planted"
# 1. The nightly's closure.
sh "$SP" closure --make "$M" -- "$@" LOOP_SUITES=off test > "$T/night.txt"
for t in test sim strict; do grep -qx "$t" "$T/night.txt" || fail "the nightly closure lacks $t (query broken?)"; done
grep -qx nightly-trim-guard "$T/night.txt" || fail "the nightly closure lacks nightly-trim-guard (its test: hook, ifeq LOOP_SUITES off, is gone)"
bad=$(loops < "$T/night.txt" | tr '\n' ' '); [ -z "$bad" ] || fail "loop targets in the nightly closure: ${bad}(gate their mk file inside the Makefile's LOOP_SUITES block; D-232 B)"
sh "$SP" closure --make "$M" -- "$@" test > "$T/day.txt"
grep -qx nightly-trim-guard "$T/day.txt" && fail "the unset closure runs nightly-trim-guard (keep its test: hook inside ifeq LOOP_SUITES off; play's make test would fail)"
[ -n "$(loops < "$T/day.txt")" ] || fail "control: the unset closure has no loop-* target (retire this guard if loop-lab left main)"
# 2. make sim's package test, as the nightly would run it.
"$M" -n --no-print-directory "$@" sim LOOP_SUITES=off 2>/dev/null | sed -n 's/^cd sim && [^ ]* test //p' | tr ' ' '\n' | sed '/^$/d' > "$T/simnight.txt"
(cd sim && find . -name '*_test.ail' | sed 's|^\./||' | grep -v '^loop/' | LC_ALL=C sort) > "$T/want.txt"
[ -s "$T/simnight.txt" ] || fail "make sim (LOOP_SUITES=off) runs no test file"
grep -q -e '--package' "$T/simnight.txt" && fail "make sim (LOOP_SUITES=off) still runs ailang test --package (sim/loop/ included)"
bad=$(grep '^loop/' "$T/simnight.txt" | tr '\n' ' ' || true); [ -z "$bad" ] || fail "sim/loop tests in the nightly's make sim: $bad"
cmp -s "$T/simnight.txt" "$T/want.txt" || fail "make sim's list differs from find sim -name '*_test.ail' minus loop/: $(diff "$T/want.txt" "$T/simnight.txt" | grep '^[<>]' | head -5 | tr '\n' ' ')"
"$M" -n --no-print-directory "$@" sim 2>/dev/null | grep -q '^cd sim && [^ ]* test --package \.$' || fail "control: unset, make sim no longer runs ailang test --package ."
if [ "$fails" = 0 ]; then echo "nightly-trim-guard: ok ($(wc -l < "$T/night.txt" | tr -d ' ') targets in the nightly closure, no loop-*; make sim runs $(wc -l < "$T/simnight.txt" | tr -d ' ') test files, none under sim/loop/)"; else exit 1; fi
