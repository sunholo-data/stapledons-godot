# R3-LOOP-LAB (design_docs/planned/r3/loop-lab.md; sprint loop-lab-sprint.md L0a-L1b): the loop
# kernel's headless gates. The kernel is sim/loop/ (pure, strict-bytecode); its client contract is
# sim/loop/CONTRACT.md. Every gate here is CPU-only and quick.

LOOP_RUN = env -u AI_LIVE $(AILANG) run --quiet --package-dir sim
LOOP_PARITY := loop/loop_test:loopVm:loop-ok loop/loop_test:replayVm:replay-ok
# Client modules: they may only see the View (D-68). Later slices add theirs here.
LOOP_CLIENTS = $(wildcard sim/loop/view.ail sim/loop/screens*.ail sim/tools/loop_play.ail ai/tools/loop_agent.ail)
LOOP_TRUTH_PAT := import[^(]*loop/truth|stateAt|pkg/sunholo/worlds/history
LOOP_HISTORY_PAT := stateAt|pkg/sunholo/worlds/history

.PHONY: loop-test loop-parity loop-replay-test loop-firewall

loop-test: ## R3-LOOP-LAB L0-L1: ailang check --package sim, then the kernel's named checks (ailang test sim/loop/loop_test.ail)
	@mkdir -p $(SCRATCH)
	@$(AILANG) check --package sim > $(SCRATCH)/loop-check.log 2>&1 || { tail -20 $(SCRATCH)/loop-check.log; echo "loop-test: FAIL ailang check --package sim"; exit 1; }
	@cd sim && env -u AI_LIVE $(abspath $(AILANG)) test loop/loop_test.ail > $(abspath $(SCRATCH))/loop-test.log 2>&1 || { tail -40 $(abspath $(SCRATCH))/loop-test.log; echo "loop-test: FAIL"; exit 1; }
	@echo "loop-test: $$(grep -E 'tests:' $(SCRATCH)/loop-test.log) (ailang check --package sim clean)"

# Each entry on the strict VM and on the interpreter, byte for byte; its last line must be the
# verdict. In make strict and make parity (so ci-fast).
loop-parity: ## R3-LOOP-LAB L0a (AC1): the loop checks run wholly on the strict VM and agree with the interpreter byte for byte
	@mkdir -p $(SCRATCH)
	@for spec in $(LOOP_PARITY); do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; want=$${rest#*:}; \
	  $(LOOP_RUN) --bytecode --strict-bytecode --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-$$e-vm.txt || { echo "loop-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  $(LOOP_RUN) --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-$$e-interp.txt || { echo "loop-parity: FAIL $$e (interpreter)"; exit 1; }; \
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

# AC3: the D-68 firewall, structurally. (1) No client module imports the truth, stateAt or
# worlds/history. (2) The contract's types (sim/loop/types.ail) import only std, so no View field
# can hold a truth type. (3) Inside the kernel only truth.ail names stateAt or worlds/history.
# Each rule has a control that must trip it. The behavioural half is viewHasNoTruth in loop-test.
loop-firewall: ## R3-LOOP-LAB L0a/L1a (AC3): no client imports truth, View types import only std, only truth.ail reads histories (with failing controls)
	@mkdir -p $(SCRATCH)/loop
	@for f in $(LOOP_CLIENTS); do \
	  if awk '!/^[[:space:]]*--/' $$f | grep -En '$(LOOP_TRUTH_PAT)'; then echo "loop-firewall: FAIL $$f reaches the truth"; exit 1; fi; \
	done
	@if grep -E '^import ' sim/loop/types.ail | grep -vE '^import std/'; then echo "loop-firewall: FAIL sim/loop/types.ail imports beyond std"; exit 1; fi
	@for f in $(filter-out sim/loop/truth.ail,$(wildcard sim/loop/*.ail)); do \
	  if awk '!/^[[:space:]]*--/' $$f | grep -En '$(LOOP_HISTORY_PAT)'; then echo "loop-firewall: FAIL $$f reads world histories outside truth.ail"; exit 1; fi; \
	done
	@printf 'import stapledons/sim/loop/truth (Truth)\n' > $(SCRATCH)/loop/firewall-control1.ail
	@awk '!/^[[:space:]]*--/' $(SCRATCH)/loop/firewall-control1.ail | grep -Eq '$(LOOP_TRUTH_PAT)' || { echo "loop-firewall: FAIL control 1 (truth import) not caught"; exit 1; }
	@printf 'import pkg/sunholo/worlds/history (History)\n' > $(SCRATCH)/loop/firewall-control2.ail
	@grep -E '^import ' $(SCRATCH)/loop/firewall-control2.ail | grep -vqE '^import std/' || { echo "loop-firewall: FAIL control 2 (non-std type import) not caught"; exit 1; }
	@printf 'let x = stateAt(h, t)\n' > $(SCRATCH)/loop/firewall-control3.ail
	@awk '!/^[[:space:]]*--/' $(SCRATCH)/loop/firewall-control3.ail | grep -Eq '$(LOOP_HISTORY_PAT)' || { echo "loop-firewall: FAIL control 3 (stateAt) not caught"; exit 1; }
	@# A1b: the agent harness is a client (it must be in LOOP_CLIENTS, not dropped by the wildcard),
	@# imports nothing from sim/ at all (it reaches the game only through loop_play's step mode), and a
	@# copy of it with a truth import added is caught.
	@test -f ai/tools/loop_agent.ail && echo ' $(LOOP_CLIENTS) ' | grep -q ' ai/tools/loop_agent.ail ' || { echo "loop-firewall: FAIL ai/tools/loop_agent.ail is not checked as a client"; exit 1; }
	@if awk '!/^[[:space:]]*--/' ai/tools/loop_agent.ail | grep -En '^import[[:space:]]+stapledons/sim/'; then echo "loop-firewall: FAIL the agent harness imports sim/ (it may only exec loop_play's step mode)"; exit 1; fi
	@{ cat ai/tools/loop_agent.ail; printf 'import stapledons/sim/loop/truth (Truth)\n'; } > $(SCRATCH)/loop/firewall-control4.ail
	@awk '!/^[[:space:]]*--/' $(SCRATCH)/loop/firewall-control4.ail | grep -Eq '$(LOOP_TRUTH_PAT)' || { echo "loop-firewall: FAIL control 4 (the agent harness with a truth import) not caught"; exit 1; }
	@awk '!/^[[:space:]]*--/' $(SCRATCH)/loop/firewall-control4.ail | grep -Eq '^import[[:space:]]+stapledons/sim/' || { echo "loop-firewall: FAIL control 4 (the agent harness importing sim/) not caught"; exit 1; }
	@echo "loop-firewall: PASS (clients clean: $(LOOP_CLIENTS); types.ail imports only std; only truth.ail reads histories; the agent harness imports nothing from sim/; 4 controls caught)"

# Gate 7 finding, not a gate: over seeds 1..16 and every destination offered from Sol, each burn
# profile's ship years, Earth years and mass as a fraction of free mass (median and range), and how
# often the push is the crew's fastest and costs under 1% of the free mass. Nothing is retuned.
.PHONY: loop-dominance
loop-dominance: ## R3-LOOP-LAB gate 7: the burn profiles measured over 16 seeds (a finding for Mark, not a gate)
	@$(LOOP_RUN) --entry dominanceProbe --args-json 0 sim/loop/loop_test.ail

ci-fast: loop-test loop-parity loop-firewall loop-replay-test
test: loop-test loop-parity loop-firewall loop-replay-test
