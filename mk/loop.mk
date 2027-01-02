# R3-LOOP-LAB (design_docs/planned/r3/loop-lab.md; sprint loop-lab-sprint.md L0a-L1b): the loop
# kernel's headless gates. The kernel is sim/loop/ (pure, strict-bytecode); its client contract is
# sim/loop/CONTRACT.md. Every gate here is CPU-only and quick.

LOOP_RUN = env -u AI_LIVE $(AILANG) run --quiet --package-dir sim
# AILANG as a command that works after `cd sim`: a path (runtime/bin/ailang) made absolute, a bare
# command name on PATH (CI's `ailang`) left alone.
LOOP_AILANG_CD = $(if $(findstring /,$(AILANG)),$(abspath $(AILANG)),$(AILANG))
LOOP_PARITY := loop/loop_test:loopVm:loop-ok loop/loop_test:replayVm:replay-ok exposure_test:exposureVm:exposure-ok

.PHONY: loop-test loop-parity loop-replay-test loop-firewall

loop-test: ## R3-LOOP-LAB L0-L1: ailang check --package sim, then the kernel's named checks (ailang test sim/loop/loop_test.ail)
	@mkdir -p $(SCRATCH)
	@$(AILANG) check --package sim > $(SCRATCH)/loop-check.log 2>&1 || { tail -20 $(SCRATCH)/loop-check.log; echo "loop-test: FAIL ailang check --package sim"; exit 1; }
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test loop/loop_test.ail > $(abspath $(SCRATCH))/loop-test.log 2>&1 || { tail -40 $(abspath $(SCRATCH))/loop-test.log; echo "loop-test: FAIL"; exit 1; }
	@pin=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry selectionPinVm --args-json 0 sim/loop/loop_test.ail); test "$$pin" = "selection-pin-ok" || { echo "$$pin"; echo "loop-test: FAIL the pinned selection probability"; exit 1; }
	@echo "loop-test: $$(grep -E 'tests:' $(SCRATCH)/loop-test.log) (ailang check --package sim clean; the pinned 1-in-N is the package's)"

# Each entry on the strict VM and on the interpreter, byte for byte; its last line must be the
# verdict. In make strict and make parity (so ci-fast).
loop-parity: ## R3-LOOP-LAB L0a (AC1): the loop checks run wholly on the strict VM and agree with the interpreter byte for byte
	@mkdir -p $(SCRATCH)
	@for spec in $(LOOP_PARITY); do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; want=$${rest#*:}; \
	  env -u AI_LIVE $(LOOP_RUN) --bytecode --strict-bytecode --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-$$e-vm.txt || { echo "loop-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(LOOP_RUN) --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-$$e-interp.txt || { echo "loop-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/loop-$$e-vm.txt $(SCRATCH)/loop-$$e-interp.txt || { echo "loop-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  test "$$(tail -1 $(SCRATCH)/loop-$$e-vm.txt)" = "$$want" || { cat $(SCRATCH)/loop-$$e-vm.txt; echo "loop-parity: FAIL $$e"; exit 1; }; \
	  echo "loop-parity: $$e: $$(paste -sd' ' $(SCRATCH)/loop-$$e-vm.txt) (strict VM = interpreter)"; \
	done
strict parity: loop-parity

# AC2: a two-leg run replays byte for byte from seed and inputs (whole state, View, events),
# notes change nothing, and the NDJSON run file round-trips (sim/loop/record.ail).
loop-replay-test: ## R3-LOOP-LAB L0c (AC2): two-leg runs replay byte-identically from seed and inputs on the strict VM; notes change nothing
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry replayVm --args-json 0 sim/loop/loop_test.ail); \
	  test "$$(echo "$$out" | tail -1)" = "replay-ok" || { echo "$$out"; echo "loop-replay-test: FAIL"; exit 1; }; \
	  echo "loop-replay-test: $$(echo "$$out" | paste -sd' ' -) (two-leg runs, seeds 7 and 11, strict VM)"
	@mkdir -p $(SCRATCH); legacy=tests/fixtures/loop/legacy_dial_stapledon; \
	  $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json "\"$$legacy.ndjson\"" sim/tools/loop_run_events.ail > $(SCRATCH)/loop-legacy-events.txt 2> $(SCRATCH)/loop-legacy-events.err || { tail -3 $(SCRATCH)/loop-legacy-events.err; echo "loop-replay-test: FAIL the legacy run did not replay"; exit 1; }; \
	  cmp -s $(SCRATCH)/loop-legacy-events.txt $${legacy}_events.txt || { diff $(SCRATCH)/loop-legacy-events.txt $${legacy}_events.txt | head -5; echo "loop-replay-test: FAIL a run recorded before the universe modes no longer replays as played"; exit 1; }; \
	  echo "loop-replay-test: a run recorded before the universe modes (no universe in its header) replays as dial:stapledon to its original $$(wc -l < $${legacy}_events.txt | tr -d ' ') events"

# AC3: the D-68 firewall (eval F2: one guard over every client). tools/loop_firewall.sh checks the
# projection (view.ail) and every rendering client (screens, draw, tui, session, loop_play, the agent
# harness): no truth import by any path (loop/truth, ./truth, truth), the truth never named (no
# s.truth, s.st.truth, record pattern or Truth type), no world history, a GameState only handed back
# to the kernel (stepKey, observe, isEnded), game imports allow-listed, the agent harness importing
# nothing from sim/; plus types.ail importing only std and only truth.ail reading histories. Every
# rule has a control (a known leak) that the same check must catch. AILANG has no opaque types, so
# this is a rule, not a type. The behavioural half is viewHasNoTruth in loop-test.
loop-firewall: ## R3-LOOP-LAB AC3 (eval F2): one D-68 guard over every client (imports by any path, truth fields, GameState use, import allow-list), 18 failing controls
	@sh tools/loop_firewall.sh $(SCRATCH)/loop

# Gate 7 finding, not a gate: over seeds 1..16 and every destination offered from Sol, each burn
# profile's ship years, Earth years and mass as a fraction of free mass (median and range), and how
# often the push is the crew's fastest and costs under 1% of the free mass. Nothing is retuned.
.PHONY: loop-dominance
loop-dominance: ## R3-LOOP-LAB gate 7: the burn profiles measured over 16 seeds (a finding for Mark, not a gate)
	@$(LOOP_RUN) --entry dominanceProbe --args-json 0 sim/loop/loop_test.ail

# Universe finding, not a gate (design loop-lab.md §1 "Universe modes"; Mark's Playtest 1, "minds 0%"):
# per seed, the candidates offered from Sol with minds in their light or now (truth), the largest
# chance of minds the View shows, the universe's prior share of minds among living worlds, the
# minds worlds the truth holds within Earth's clock, how many the captain could reach alive, and
# how many are in radio reach of Sol. Reads the hidden truth, so it is an offline evaluator
# (sim/tools/loop_minds.ail), never a client. MINDS_SEEDS=16; MINDS_UNIVERSES is a JSON list.
MINDS_SEEDS ?= 16
MINDS_UNIVERSES ?= "select","pure","dial:stapledon"
.PHONY: loop-minds
loop-minds: ## R3-LOOP-LAB: minds in reach per seed and universe mode (a finding for Mark, not a gate)
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry main --args-json '{"seeds":$(MINDS_SEEDS),"universes":[$(MINDS_UNIVERSES)]}' sim/tools/loop_minds.ail

# LL-19 (design_docs/planned/r3/universe-lab.md UL-D step 2): who could have heard Earth and the
# ship, and when, over seeds 1..12 with a stated Design receiver (1 km^2 array, 25 K, SNR >= 5).
# Reads hidden truth, so it is an offline report tool (sim/tools/loop_exposure.ail), never a View.
EXPOSURE_SEEDS ?= 12
EXPOSURE_UNIVERSES ?= "select","dial:stapledon"
EXPOSURE_MAX_LEGS ?= 4
.PHONY: loop-exposure exposure-test
loop-exposure: ## R3-UNIVERSE-LAB LL-19 (UL-D step 2): exposure report by galaxy year (500, 1,000, 5,000, 10,000) over 12 seeds (a finding for Mark, not a gate)
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry main --args-json '{"seeds":$(EXPOSURE_SEEDS),"universes":[$(EXPOSURE_UNIVERSES)],"maxLegs":$(EXPOSURE_MAX_LEGS)}' sim/tools/loop_exposure.ail

exposure-test: ## R3-UNIVERSE-LAB LL-19: exposure unit tests, Python check-value oracle (EX-1..EX-14), strict VM = interpreter, D-68 client firewall, and 12-seed report smoke
	@mkdir -p $(SCRATCH)/exposure
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test exposure_test.ail > $(abspath $(SCRATCH))/exposure/test.log 2>&1 || { tail -40 $(abspath $(SCRATCH))/exposure/test.log; echo "exposure-test: FAIL ailang test exposure_test.ail"; exit 1; }
	@env -u AI_LIVE $(LOOP_RUN) --bytecode --strict-bytecode --entry exposureOracleProbe --args-json 0 sim/exposure_test.ail > $(SCRATCH)/exposure/probe-vm.json || { echo "exposure-test: FAIL exposureOracleProbe (strict VM)"; exit 1; }
	@env -u AI_LIVE $(LOOP_RUN) --entry exposureOracleProbe --args-json 0 sim/exposure_test.ail > $(SCRATCH)/exposure/probe-interp.json || { echo "exposure-test: FAIL exposureOracleProbe (interpreter)"; exit 1; }
	@cmp $(SCRATCH)/exposure/probe-vm.json $(SCRATCH)/exposure/probe-interp.json || { echo "exposure-test: FAIL exposureOracleProbe strict VM != interpreter"; exit 1; }
	@python3 -I tools/exposure_ref.py --check $(SCRATCH)/exposure/probe-vm.json > $(SCRATCH)/exposure/oracle.log 2>&1 || { cat $(SCRATCH)/exposure/oracle.log; echo "exposure-test: FAIL Python check-value oracle"; exit 1; }
	@pat='^[[:space:]]*import[[:space:]]+.*(exposure|loop_exposure)([[:space:](]|$$)'; \
	  clients='sim/loop/types.ail sim/loop/view.ail sim/loop/screens.ail sim/loop/draw.ail sim/loop/tui.ail sim/loop/session.ail sim/tools/loop_play.ail ai/tools/loop_agent.ail'; \
	  if awk '!/^[[:space:]]*--/' $$clients | grep -En "$$pat"; then echo "exposure-test: FAIL D-68 client imports truth-reading exposure module"; exit 1; fi; \
	  printf 'import stapledons/sim/exposure (seedExposureOf)\n' > $(SCRATCH)/exposure/firewall-control.ail; \
	  awk '!/^[[:space:]]*--/' $(SCRATCH)/exposure/firewall-control.ail | grep -Eq "$$pat" || { echo "exposure-test: FAIL D-68 firewall negative control did not trigger"; exit 1; }
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO,FS --max-recursion-depth 1000000 --package-dir sim --entry writeReport --args-json '{"seeds":12,"universes":["select","dial:stapledon"],"maxLegs":4,"out":"$(SCRATCH)/exposure/report_12seeds.txt"}' sim/tools/loop_exposure.ail > $(SCRATCH)/exposure/report.log 2>&1 || { cat $(SCRATCH)/exposure/report.log; echo "exposure-test: FAIL 12-seed report generation"; exit 1; }
	@grep -q "year 500" $(SCRATCH)/exposure/report_12seeds.txt && grep -q "year 1,000" $(SCRATCH)/exposure/report_12seeds.txt && grep -q "year 5,000" $(SCRATCH)/exposure/report_12seeds.txt && grep -q "year 10,000" $(SCRATCH)/exposure/report_12seeds.txt || { echo "exposure-test: FAIL missing horizon rows in 12-seed report"; exit 1; }
	@echo "exposure-test: $$(grep -E 'tests:' $(SCRATCH)/exposure/test.log); $$(cat $(SCRATCH)/exposure/oracle.log); D-68 firewall ok; 12-seed report written" > $(SCRATCH)/exposure/verdict.txt
	@cat $(SCRATCH)/exposure/verdict.txt

ci-fast: loop-test loop-parity loop-firewall loop-replay-test exposure-test
test: loop-test loop-parity loop-firewall loop-replay-test exposure-test

# D-186 quick tier: what must pass before a change goes into Mark's play clone (about 40 s): the
# loop's modules and the shell type-check (only their import graph, not all of sim) and the kernel's
# named checks pass. The full play gates (package check, parity, goldens, replay, step and agent
# runs) follow in the background before the merge to main.
.PHONY: play-quick
play-quick: ## D-186: the ~40 s check before a change reaches Mark's next game
	@mkdir -p .godot/tmp; $(AILANG) check sim/loop/*.ail sim/tools/loop_play.ail > .godot/tmp/play-quick-check.log 2>&1 || { tail -20 .godot/tmp/play-quick-check.log; echo "play-quick: FAIL (type check)"; exit 1; }
	@cd sim && $(LOOP_AILANG_CD) test loop/loop_test.ail > ../.godot/tmp/play-quick-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:' .godot/tmp/play-quick-test.log; test $$rc = 0 || { grep -B1 -A3 'expected|✗' .godot/tmp/play-quick-test.log | head -30; echo "play-quick: FAIL (loop tests)"; exit 1; }
	@echo "play-quick: ok; the full play gates run in the background before main"
