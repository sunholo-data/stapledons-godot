# R3-LOOP-LAB (design_docs/planned/r3/loop-lab.md §4, §7; sprint L0d, L0e, L1c): the loop lab's
# terminal client. The kernel's own gates (loop-test, loop-parity, loop-firewall,
# loop-replay-test) live in mk/loop.mk; this file holds the TUI's: play, play-replay and
# loop-tui-test. Kept in its own file so the kernel and the TUI can move in parallel.
#
#   make play SEED=7                 play in this terminal (native: raw keys, colour; line mode
#                                    without raw keys; plain when redirected). n leaves a note,
#                                    q quits; the run goes to playtests/runs/<date>-<seed>.*
#   make play-replay RUN=<file>      re-feed a run's keys and check every screen and input match
#   make loop-tui-test               the TUI's named checks, goldens and a scripted game
#
# The shell runs on the bytecode VM (--bytecode). terminal_ui's adapter keeps IO @limit budgets,
# which the VM hands to the evaluator through the bridge (package AGENT.md), so the shell is not
# --strict-bytecode; the pure modules it drives (draw, screens, tui, session) are, and agree
# with the interpreter (loop-tui-parity).

# The pinned runtime (runtime/bin/ailang, v1.0.0) unless AILANG names another binary (the
# Makefile overrides AILANG, so its origin cannot tell): a newer ailang on PATH is not what the goldens were made with.
LOOP_TUI_AILANG := $(if $(filter ailang,$(AILANG)),$(or $(wildcard $(CURDIR)/runtime/bin/ailang),$(AILANG)),$(AILANG))
LOOP_TUI_RUN = $(LOOP_TUI_AILANG) run --quiet --bytecode --max-recursion-depth 1000000 --package-dir sim --caps IO,FS
SEED ?= 7
PACE ?= 90
MODE ?= auto
PROFILE ?= default
SETUP ?= standard
LOOP_RUNS ?= playtests/runs
LOOP_TUI_FIX := tests/fixtures/loop

# The shell's stderr (the package's TC_MATCH_005 warning and the VM's bridge notes) goes to a
# log, so nothing lands on the alternate screen; the shell's own last line is shown after.
LOOP_TUI_QUIET = grep -v -e 'TC_MATCH_005' -e 'JNumber arm' -e 'Fix: add a .JInt' -e 'evaluator-only' -e 'bytecode: ' -e 'not yet wired' -e '^ *std/fs' -e '^ *sim/tools/loop_play'

.PHONY: play play-replay loop-tui-test loop-tui-parity loop-tui-golden
play: ## R3-LOOP-LAB: play the loop lab in this terminal (SEED=7 PACE=90 MODE=auto|native|line|plain PROFILE=default|lean); runs saved to playtests/runs/
	@mkdir -p $(SCRATCH); cols=$$(tput cols 2>/dev/null || echo 100); rows=$$(tput lines 2>/dev/null || echo 30); \
	$(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":$(SEED),\"mode\":\"$(MODE)\",\"date\":\"$$(date +%Y%m%d-%H%M%S)\",\"pace\":$(PACE),\"cols\":$$cols,\"rows\":$$rows,\"out\":\"$(LOOP_RUNS)\",\"profile\":\"$(PROFILE)\",\"setup\":\"$(SETUP)\"}" sim/tools/loop_play.ail 2> $(SCRATCH)/play-stderr.log; rc=$$?; \
	$(LOOP_TUI_QUIET) $(SCRATCH)/play-stderr.log; exit $$rc

play-replay: ## R3-LOOP-LAB: re-feed RUN=<run>.ndjson's keys through the same session; every screen (.md) and input (.ndjson) must come out identical
	@test -n "$(RUN)" || { echo "play-replay: give RUN=playtests/runs/<date>-<seed>.ndjson"; exit 2; }
	@mkdir -p $(SCRATCH); $(LOOP_TUI_RUN) --entry replay --args-json "{\"run\":\"$(RUN)\",\"profile\":\"$(PROFILE)\",\"setup\":\"$(SETUP)\"}" sim/tools/loop_play.ail > $(SCRATCH)/play-replay.log 2>&1; rc=$$?; \
	$(LOOP_TUI_QUIET) $(SCRATCH)/play-replay.log; exit $$rc

# The pure TUI modules on the strict VM and on the interpreter, byte for byte; each named-check
# entry must print its ok word. In make strict and make parity (so ci-fast).
LOOP_TUI_PARITY := loop/draw_test:drawVm:draw-ok loop/screens_test:screensVm:screens-ok loop/session_test:sessionVm:session-ok loop/draw_test:drawDemo: loop/screens_test:screensDemo: loop/session_test:sessionDemo:
loop-tui-parity: ## R3-LOOP-LAB: the TUI's pure modules (draw, screens, tui) run wholly on the strict VM and agree with the interpreter
	@mkdir -p $(SCRATCH)
	@for spec in $(LOOP_TUI_PARITY); do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; want=$${rest#*:}; \
	  $(AILANG) run --quiet --strict-bytecode --package-dir sim --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-tui-$$e-vm.txt || { echo "loop-tui-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-tui-$$e-interp.txt || { echo "loop-tui-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp -s $(SCRATCH)/loop-tui-$$e-vm.txt $(SCRATCH)/loop-tui-$$e-interp.txt || { echo "loop-tui-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  if [ -n "$$want" ]; then test "$$(cat $(SCRATCH)/loop-tui-$$e-vm.txt)" = "$$want" || { echo "loop-tui-parity: FAIL $$e: $$(cat $(SCRATCH)/loop-tui-$$e-vm.txt)"; exit 1; }; fi; \
	  echo "loop-tui-parity: $$e $${want:-$$(wc -c < $(SCRATCH)/loop-tui-$$e-vm.txt | tr -d ' ') bytes} (strict VM = interpreter)"; \
	done
strict parity: loop-tui-parity

# The D-68 firewall for the TUI's own modules (the kernel's loop-firewall covers its list):
# none of them may import truth.ail, stateAt or pkg/sunholo/worlds/history. A control file
# that does import truth must be caught, so a grep that matches nothing cannot pass.
LOOP_TUI_CLIENTS := sim/loop/draw.ail sim/loop/screens.ail sim/loop/tui.ail sim/loop/session.ail sim/tools/loop_play.ail
LOOP_TRUTH_RE := ^import[[:space:]].*(loop/truth|\./truth|stateAt|worlds/history)
.PHONY: loop-tui-firewall
loop-tui-firewall: ## R3-LOOP-LAB AC3: no TUI module imports truth, stateAt or worlds/history (with a failing control)
	@mkdir -p $(SCRATCH); printf 'module stapledons/sim/loop/control\nimport ./truth (hidden)\n' > $(SCRATCH)/loop-tui-control.ail; \
	grep -Eq '$(LOOP_TRUTH_RE)' $(SCRATCH)/loop-tui-control.ail || { echo "loop-tui-firewall: FAIL the control was not caught"; exit 1; }; \
	hits=$$(grep -En '$(LOOP_TRUTH_RE)' $(LOOP_TUI_CLIENTS)); \
	if [ -n "$$hits" ]; then echo "$$hits"; echo "loop-tui-firewall: FAIL a TUI module imports truth (D-68)"; exit 1; fi; \
	echo "loop-tui-firewall: $(words $(LOOP_TUI_CLIENTS)) TUI modules import no truth; the control was caught"

# Line-mode goldens: every drawing helper and every screen over the fixture View.
loop-tui-golden: loop-tui-parity ## R3-LOOP-LAB: drawDemo and screensDemo equal their committed goldens (tests/fixtures/loop/*_golden.txt)
	@cmp $(SCRATCH)/loop-tui-drawDemo-vm.txt $(LOOP_TUI_FIX)/draw_golden.txt || { echo "loop-tui-golden: drawDemo differs from $(LOOP_TUI_FIX)/draw_golden.txt"; exit 1; }
	@cmp $(SCRATCH)/loop-tui-screensDemo-vm.txt $(LOOP_TUI_FIX)/screens_golden.txt || { echo "loop-tui-golden: screensDemo differs from $(LOOP_TUI_FIX)/screens_golden.txt"; exit 1; }
	@{ cat $(LOOP_TUI_FIX)/tui_golden.md; echo; } | cmp - $(SCRATCH)/loop-tui-sessionDemo-vm.txt || { echo "loop-tui-golden: the pure session on the strict VM differs from the shell's transcript $(LOOP_TUI_FIX)/tui_golden.md"; exit 1; }
	@echo "loop-tui-golden: draw and screens goldens identical; the pure session (strict VM) plays the key script to the shell's golden transcript"

# AC6: a whole game from a key script through the real shell in plain mode (no TTY), with a
# note, against the golden transcript and run file; then the run replays to the same screens;
# the note is in the run file and the transcript but not among the inputs given to step.
loop-tui-test: loop-tui-firewall loop-tui-golden ## R3-LOOP-LAB AC6: named checks, goldens, a scripted game in line mode against its golden transcript (with a note), and its replay
	@mkdir -p $(SCRATCH)
	@cd sim && $(AILANG) test loop/draw_test.ail loop/screens_test.ail loop/session_test.ail > ../$(SCRATCH)/loop-tui-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:' $(SCRATCH)/loop-tui-test.log; test $$rc = 0 || { grep -B1 -A3 'expected\|✗' $(SCRATCH)/loop-tui-test.log | head -40; exit 1; }
	@out=$(SCRATCH)/loop-tui-runs; mkdir -p $$out; \
	$(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"golden\",\"pace\":0,\"cols\":100,\"rows\":30,\"out\":\"$$out\",\"profile\":\"default\",\"setup\":\"standard\"}" sim/tools/loop_play.ail < $(LOOP_TUI_FIX)/tui_script.txt > $$out/stdout.txt 2> $$out/stderr.txt || { tail -5 $$out/stderr.txt; echo "loop-tui-test: the scripted game failed"; exit 1; }; \
	cmp $$out/golden-7.md $(LOOP_TUI_FIX)/tui_golden.md || { diff $$out/golden-7.md $(LOOP_TUI_FIX)/tui_golden.md | head -20; echo "loop-tui-test: transcript differs from $(LOOP_TUI_FIX)/tui_golden.md"; exit 1; }; \
	cmp $$out/golden-7.ndjson $(LOOP_TUI_FIX)/tui_golden.ndjson || { echo "loop-tui-test: run file differs from $(LOOP_TUI_FIX)/tui_golden.ndjson"; exit 1; }; \
	grep -q '"note":' $$out/golden-7.ndjson || { echo "loop-tui-test: the note is missing from the run file"; exit 1; }; \
	grep -q '· note: ' $$out/golden-7.md || { echo "loop-tui-test: the note is missing from the transcript"; exit 1; }; \
	grep -q "the voyage is over" $$out/golden-7.md || { echo "loop-tui-test: the scripted game did not reach an ending"; exit 1; }; \
	$(MAKE) --no-print-directory play-replay RUN=$$out/golden-7.ndjson || exit 1; \
	echo "loop-tui-test: two-leg scripted game to an ending = golden transcript ($$(grep -c "^## " $$out/golden-7.md) screens, a note), run file = golden, replay identical"
test: loop-tui-test
ci-fast: loop-tui-test
