# Row 7x (clause 5, suite hygiene): one pass predicate for every Godot --script gate, and a ratchet.
# Godot 4.7 exits 0 when a --script test fails to parse, and hangs when a runtime error stops _init before
# quit(), so a gate on rc alone passes a test that never ran. $(SCRIPT_GATE) passes only on rc, no
# SCRIPT ERROR, the test's own summary line and an exit inside the timeout (tools/script_gate.sh).
SG_TOOLS ?= tools
SG_FIX ?= tests/fixtures/script_gate
SCRIPT_GATE = sh $(SG_TOOLS)/script_gate.sh
# Rows of tools/script-gate-baseline.txt: the --script invocations not yet through $(SCRIPT_GATE). A migration
# deletes its rows and lowers this pin with them; script-gate-lint fails on any mismatch, so it never rises
# unseen. 237 at the 7x snapshot (78f390c0), 232 after its five gates, 204 after B2a (28 rows in nine mk files),
# 175 after B3a (29 rows in mk/levels.mk, mk/m5.mk, mk/ai.mk), 119 after B4a (56 rows in the Makefile at line 1080 and below it), 118 after row 7aa (sim-pipeline-test).
SCRIPT_GATE_BASELINE_ROWS := 118
SG_LINT = SCRIPT_GATE_BASELINE_ROWS=$(SCRIPT_GATE_BASELINE_ROWS) sh $(SG_TOOLS)/script_gate_lint.sh
# Gates whose test needs fetched assets keep the target that fetches them (B3; iteration 70 judge survivor:
# constellation-test without starmap-assets was red in a fresh clone, unseen). Checked in make -p by script-gate-lint.
# B4: ship-console-test reads build/ship-baseline (make ship-baseline); without it the test is red in a fresh clone.
# 7ap: the 7ah/7al guard targets keep their ci-fast edges (a dropped edge leaves the fast tier green).
SG_PREREQS := constellation-test:starmap-assets planets-test:planet-assets planet-textures-check:planet-assets ship-console-test:ship-baseline ci-fast:replay-map-index ci-fast:similar-main-guard ci-fast:similar-guard-controls ci-fast:session-minor-guard ci-fast:session-minor-guard-controls
# Pairs in SG_PREREQS, distinct (B4; iteration 71 judge survivor: dropping a pair passed, because the negative control
# and the real check both read the list). script-gate-lint fails on any mismatch; the pin moves with the pairs, and only up.
SG_PREREQS_PAIRS := 9
# Outer deadline for the self-tests (round-2 amendment A2): the same process-group supervisor as tools/script_gate.sh,
# It also reaps the child group on HUP, INT or TERM. Usage: $(SG_SUP) SECS command...
SG_SUP = perl -e 'use POSIX qw(:sys_wait_h :signal_h); use Time::HiRes (); my $$secs = shift; my ($$pid, $$busy); sub reap { $$busy = 1; my $$g = Time::HiRes::time() + shift; kill "TERM", -$$pid; while (Time::HiRes::time() < $$g) { last if waitpid($$pid, WNOHANG) == $$pid; select(undef, undef, undef, 0.05) } kill "KILL", -$$pid; waitpid($$pid, 0); kill "KILL", -$$pid } my %sn = (HUP => 1, INT => 2, TERM => 15); for my $$s (keys %sn) { $$SIG{$$s} = sub { return if $$busy; reap(0.5) if $$pid; exit 128 + $$sn{$$s} } } my ($$set, $$old) = (POSIX::SigSet->new(SIGHUP, SIGINT, SIGTERM), POSIX::SigSet->new); sigprocmask(SIG_BLOCK, $$set, $$old); $$pid = fork; die "fork: $$!" unless defined $$pid; if ($$pid == 0) { setpgrp(0, 0); sigprocmask(SIG_SETMASK, $$old); exec @ARGV or exit 127; } setpgrp($$pid, $$pid); sigprocmask(SIG_SETMASK, $$old); my $$end = time + $$secs; my $$st; while (1) { my $$r = waitpid($$pid, WNOHANG); if ($$r == $$pid) { $$st = $$?; last } if (time >= $$end) { reap(2); exit 142 } select(undef, undef, undef, 0.1) } exit($$st & 127 ? 128 + ($$st & 127) : $$st >> 8)'

.PHONY: script-gate-lint script-gate-selftest script-gate-drill script-gate-inventory
test: script-gate-lint script-gate-selftest script-gate-drill
ci-fast: script-gate-lint script-gate-selftest

script-gate-inventory: ## every --script invocation in the Makefile and mk/*.mk: file:line, target, script, gated/ungated/other, inline rc/SCRIPT ERROR/summary/timeout pieces
	@$(SG_LINT) --inventory

script-gate-lint: ## row 7x ratchet: every --script gate runs through $(SCRIPT_GATE) or is a row of tools/script-gate-baseline.txt, the asset prerequisites in SG_PREREQS hold, and the scanned makefiles are closed under include (negative control: tests/fixtures/script_gate/lint_negative.mk.txt fails on exactly its planted rows)
	@mkdir -p $(SCRATCH)/script-gate
	@if SCRIPT_GATE_FILES=$(SG_FIX)/lint_negative.mk.txt SCRIPT_GATE_BASELINE=$(SG_FIX)/lint_negative_baseline.txt SCRIPT_GATE_BASELINE_ROWS=2 \
	    SCRIPT_GATE_ALL_MAKEFILES="$(SG_FIX)/lint_negative.mk.txt tools/stray.mk" sh $(SG_TOOLS)/script_gate_lint.sh > $(SCRATCH)/script-gate/lint-negative.log 2>&1; then \
	    echo "script-gate-lint: FAIL the negative control passed"; exit 1; fi; \
	  L=$(SCRATCH)/script-gate/lint-negative.log; \
	  test "$$(grep -c '^script-gate-lint: unguarded' $$L)" = 3 && grep -q 'not on the baseline: gate-after tests/after.gd$$' $$L && grep -q 'not on the baseline: bare-new tests/y.gd$$' $$L && grep -q 'not on the baseline: mixed tests/m2.gd$$' $$L \
	  && test "$$(grep -c '^script-gate-lint: stale' $$L)" = 1 && grep -q 'SCRIPT_GATE_BASELINE_ROWS: stale tests/gone.gd$$' $$L \
	  && test "$$(grep -c '^script-gate-lint: include outside' $$L)" = 3 && grep -q ' tools/outside.mk$$' $$L && grep -qF ' $$(EXTRA).mk' $$L && grep -q ' \.\./stray.mk$$' $$L \
	  && test "$$(grep -c '^script-gate-lint: makefile not scanned: tools/stray.mk ' $$L)" = 1 \
	  && ! grep -qE 'gated-ok|baselined|comment\.gd|tests/m1\.gd|tests/q\.gd|mk/style\.mk' $$L \
	  || { cat $$L; echo "script-gate-lint: FAIL the negative control flagged the wrong rows"; exit 1; }
	@if SCRIPT_GATE_FILES=$(SG_FIX)/lint_negative.mk.txt SCRIPT_GATE_BASELINE=$(SG_FIX)/lint_negative_baseline.txt SCRIPT_GATE_BASELINE_ROWS=3 \
	    sh $(SG_TOOLS)/script_gate_lint.sh > $(SCRATCH)/script-gate/lint-pin.log 2>&1 \
	    || ! grep -q 'the baseline has 2 rows but SCRIPT_GATE_BASELINE_ROWS is 3' $(SCRATCH)/script-gate/lint-pin.log; then \
	    cat $(SCRATCH)/script-gate/lint-pin.log; echo "script-gate-lint: FAIL the pin control (2 rows, pin 3) was not refused"; exit 1; fi
	@$(SG_LINT)
	@if sh $(SG_TOOLS)/script_gate_prereqs.sh $(SG_FIX)/prereq_negative.mk.txt $(SG_PREREQS) missing-target:x > $(SCRATCH)/script-gate/prereqs-negative.log 2>&1 \
	    || test "$$(grep -c '^script-gate-prereqs: ' $(SCRATCH)/script-gate/prereqs-negative.log)" != 2 \
	    || ! grep -q '^script-gate-prereqs: constellation-test lost its prerequisite starmap-assets ' $(SCRATCH)/script-gate/prereqs-negative.log \
	    || ! grep -q '^script-gate-prereqs: missing-target has no rule' $(SCRATCH)/script-gate/prereqs-negative.log; then \
	    cat $(SCRATCH)/script-gate/prereqs-negative.log; echo "script-gate-lint: FAIL the prerequisite control (constellation-test without starmap-assets) was not refused by name"; exit 1; fi
	@# 7aq (iteration-97 fold-in m33): two rule stanzas for one target read first-match-wins; awk's !seen pins it.
	@if sh $(SG_TOOLS)/script_gate_prereqs.sh $(SG_FIX)/prereq_dupe.mk.txt dupe:wanted-prereq > $(SCRATCH)/script-gate/prereqs-dupe.log 2>&1; then \
	    cat $(SCRATCH)/script-gate/prereqs-dupe.log; echo "script-gate-lint: FAIL the duplicate-rule control passed (first-match-wins is unpinned)"; exit 1; \
	  elif ! grep -q '^script-gate-prereqs: dupe lost its prerequisite wanted-prereq (dupe:: nothing-here)$$' $(SCRATCH)/script-gate/prereqs-dupe.log; then \
	    cat $(SCRATCH)/script-gate/prereqs-dupe.log; echo "script-gate-lint: FAIL the duplicate-rule control named the wrong stanza"; exit 1; fi
	@test "$(words $(SG_PREREQS))" = "$(SG_PREREQS_PAIRS)" && test "$(words $(sort $(SG_PREREQS)))" = "$(SG_PREREQS_PAIRS)" \
	  || { echo "script-gate-lint: SG_PREREQS holds $(words $(SG_PREREQS)) pairs ($(words $(sort $(SG_PREREQS))) distinct) but SG_PREREQS_PAIRS is $(SG_PREREQS_PAIRS): the pin moves with the pairs, and only up"; exit 1; }
	@sh $(SG_TOOLS)/script_gate_prereqs.sh Makefile $(SG_PREREQS)

script-gate-selftest: ## tools/script_gate.sh on stub commands (no Godot): pass, SCRIPT ERROR, hang past the timeout, a command that ignores TERM/ALRM, an orphan child, no summary, a 0 count, wrong rc, env passthrough, bad arguments
	@SCRIPT_GATE_TMP=$(SCRATCH)/script-gate/selftest $(SG_SUP) 120 sh $(SG_TOOLS)/test_script_gate.sh

script-gate-drill: ## + real Godot: the premise (a parse error exits 0), parse-error, runtime-error hang and no-summary fixtures, and make sim's own gate on the parse fixture
	@SCRIPT_GATE_TMP=$(SCRATCH)/script-gate/drill MAKE="$(MAKE)" GODOT="$(GODOT)" $(SG_SUP) 600 sh $(SG_TOOLS)/test_script_gate.sh --godot
