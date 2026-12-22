# R3-LOOP-LAB (design_docs/planned/r3/loop-lab.md; sprint loop-lab-sprint.md L0a-L1b): the loop
# kernel's headless gates. The kernel is sim/loop/ (pure, strict-bytecode); its client contract is
# sim/loop/CONTRACT.md. Every gate here is CPU-only and quick.

LOOP_RUN = env -u AI_LIVE $(AILANG) run --quiet --package-dir sim
# AILANG as a command that works after `cd sim`: a path (runtime/bin/ailang) made absolute, a bare
# command name on PATH (CI's `ailang`) left alone.
LOOP_AILANG_CD = $(if $(findstring /,$(AILANG)),$(abspath $(AILANG)),$(AILANG))
LOOP_PARITY := loop/loop_test:loopVm:loop-ok loop/loop_test:replayVm:replay-ok loop/hunt_test:huntVm:hunt-ok loop/counsel_test:counselVm:counsel-ok

# D-186 (Mark, 2026-12-16): "the whole idea was quick iteration ... then when we push to git we can
# run the checks". loop-test and loop-parity take minutes to hours and several at once froze his live
# game, so they refuse to run by hand: before play, run make play-quick. They run on GitHub (CI is set
# there), inside make test / ci-fast / ci-loop (the nightly rig), or with LONG=1.
LOOP_LONG_OK = $(or $(CI),$(LONG),$(filter test ci-fast ci-loop strict parity,$(MAKECMDGOALS)))

# D-218 (Mark, 2026-12-18: "this needs to be fixed, fast iteration is needed"): the loop's named
# tests run on the strict bytecode VM (ailang test --strict-bytecode: a body the VM cannot run fails
# its test). On GitHub's runner the interpreter took 1h38m for loop_test alone; the VM a few minutes.
# LOOP_TEST_FLAGS= (empty) runs them on the interpreter: loop-interp-test, nightly.
LOOP_TEST_FLAGS ?= --bytecode --strict-bytecode
LOOP_TEST_ENGINE = $(if $(strip $(LOOP_TEST_FLAGS)),strict VM,interpreter)
LOOP_LONG_GUARD = $(if $(LOOP_LONG_OK),:,{ echo "$@: not run here. The long loop suite runs on GitHub after you push, and nightly (D-186); before play run make play-quick. LONG=1 runs it here anyway."; exit 2; })

.PHONY: loop-test loop-parity loop-replay-test loop-canon-golden loop-rules-print loop-rules-refusal loop-rules-bump loop-one-rule loop-firewall loop-interp-test ci-loop

loop-rules-bump: ## R3-LOOP-ONE-RULE-SET OR-9 (D-224): changed committed fingerprint requires a kernel version bump
	@sh tools/loop_rules_bump.sh

loop-one-rule: ## R3-LOOP-ONE-RULE-SET OR-11/OR-16 (D-224): read-only structural guards against folded legacy branches and retired catalogue rules
	@sh tools/loop_one_rule.sh noLegacyBranches

loop-test: ## R3-LOOP-LAB L0-L1: ailang check --package sim, then the kernel's named checks on the strict VM (ailang test --strict-bytecode sim/loop/loop_test.ail; D-218)
	@$(LOOP_LONG_GUARD)
	@mkdir -p $(SCRATCH)
	@$(AILANG) check --package sim > $(SCRATCH)/loop-check.log 2>&1 || { tail -20 $(SCRATCH)/loop-check.log; echo "loop-test: FAIL ailang check --package sim"; exit 1; }
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test $(LOOP_TEST_FLAGS) loop/loop_test.ail loop/counsel_test.ail > $(abspath $(SCRATCH))/loop-test.log 2>&1 || { tail -40 $(abspath $(SCRATCH))/loop-test.log; echo "loop-test: FAIL"; exit 1; }
	@pin=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry selectionPinVm --args-json 0 sim/loop/loop_test.ail); test "$$pin" = "selection-pin-ok" || { echo "$$pin"; echo "loop-test: FAIL the pinned selection probability"; exit 1; }
	@echo "loop-test: $$(grep -E 'tests:' $(SCRATCH)/loop-test.log) on the $(LOOP_TEST_ENGINE) (ailang check --package sim clean; the pinned 1-in-N is the package's)"

# Each entry on the strict VM and on the interpreter, byte for byte; its last line must be the
# verdict. D-218: an engine comparison, so not per PR: nightly on play/loop-lab
# (.github/workflows/loop-nightly.yml on main) and in make test.
loop-parity: ## R3-LOOP-LAB L0a (AC1): the loop checks run wholly on the strict VM and agree with the interpreter byte for byte
	@$(LOOP_LONG_GUARD)
	@mkdir -p $(SCRATCH)
	@for spec in $(LOOP_PARITY); do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; want=$${rest#*:}; \
	  env -u AI_LIVE $(LOOP_RUN) --bytecode --strict-bytecode --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-$$e-vm.txt || { echo "loop-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(LOOP_RUN) --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-$$e-interp.txt || { echo "loop-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/loop-$$e-vm.txt $(SCRATCH)/loop-$$e-interp.txt || { echo "loop-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  test "$$(tail -1 $(SCRATCH)/loop-$$e-vm.txt)" = "$$want" || { cat $(SCRATCH)/loop-$$e-vm.txt; echo "loop-parity: FAIL $$e"; exit 1; }; \
	  echo "loop-parity: $$e: $$(paste -sd' ' $(SCRATCH)/loop-$$e-vm.txt) (strict VM = interpreter)"; \
	done

# AC2: a two-leg run replays byte for byte from seed and inputs (whole state, View, events),
# notes change nothing, and the NDJSON run file round-trips (sim/loop/record.ail).
loop-replay-test: ## R3-LOOP-LAB L0c (AC2): two-leg runs replay byte-identically from seed and inputs on the strict VM; notes change nothing
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry replayVm --args-json 0 sim/loop/loop_test.ail); \
	  test "$$(echo "$$out" | tail -1)" = "replay-ok" || { echo "$$out"; echo "loop-replay-test: FAIL"; exit 1; }; \
	  echo "loop-replay-test: $$(echo "$$out" | paste -sd' ' -) (two-leg runs, seeds 7 and 11, strict VM)"

# OR-8 (LL-21, D-224): check the direct child's status, not make's recipe status.
loop-rules-refusal: ## R3-LOOP-ONE-RULE-SET OR-8: old games are refused before sidecar access; real mismatches still exit 1
	@set -eu; mkdir -p $(SCRATCH); d=$$(mktemp -d $(abspath $(SCRATCH))/loop-rules-refusal.XXXXXX); \
	  fix=$(LOOP_TUI_FIX); mkdir "$$d/trio" "$$d/lone" "$$d/lone/pictures"; \
	  cp $$fix/old_kernel.* "$$d/trio/"; cp $$fix/old_kernel.ndjson "$$d/lone/"; \
	  cp -R "$$d/trio" "$$d/trio-before"; cp -R "$$d/lone" "$$d/lone-before"; \
	  kernel=$$(sed -n 's/^export pure func kernelVersion() -> string = "\([^"]*\)"$$/\1/p' sim/loop/types.ail); \
	  rules=$$(sed -n 's/^export pure func rulesFingerprint() -> string = "\([^"]*\)"$$/\1/p' sim/loop/types.ail); \
	  refusal="recorded on loop-kernel-0.1.0 (rules none); this build is $$kernel (rules $$rules): the loop lab replays only runs from its own kernel (D-224). Its transcript (.md) still reads as played."; \
	  run() { rc=0; env -u AI_LIVE $(LOOP_TUI_RUN) --entry "$$1" --args-json "$$2" sim/tools/loop_play.ail > "$$d/$$3.out" 2> "$$d/$$3.err" || rc=$$?; }; \
	  expect() { if test "$$rc" != "$$1" || ! grep -Fxq "$$2" "$$d/$$3"; then echo "loop-rules-refusal: FAIL $$3 (child rc $$rc, expected $$1); logs in $$d"; tail -5 "$$d/$$3"; exit 1; fi; }; \
	  for name in trio lone; do \
	    file="$$d/$$name/old_kernel.ndjson"; \
	    run replay "{\"run\":\"$$file\",\"profile\":\"default\",\"setup\":\"sol\"}" "$$name"; \
	    expect 3 "play-replay: $$file: $$refusal" "$$name.err"; \
	    if grep -Fq MISMATCH "$$d/$$name.out" "$$d/$$name.err"; then echo "loop-rules-refusal: FAIL $$name reported MISMATCH"; exit 1; fi; \
	    echo "loop-rules-refusal: $$name refused (child rc 3)"; \
	  done; \
	  run step "{\"run\":\"$$file\",\"key\":\"\",\"seed\":7,\"setup\":\"sol\",\"profile\":\"default\",\"any\":false}" step; \
	  expect 1 "{\"error\":\"$$file: $$refusal\"}" step.out; \
	  run adopt "{\"run\":\"$$file\",\"pictures\":\"$$d/lone/pictures\"}" adopt; \
	  expect 1 "views-adopt: $$file: $$refusal" adopt.err; \
	  diff -r "$$d/trio-before" "$$d/trio"; diff -r "$$d/lone-before" "$$d/lone"; \
	  echo "loop-rules-refusal: step and adopt refused (child rc 1); old run files unchanged"; \
	  head -4 $$fix/tui_golden.ndjson > "$$d/current.ndjson"; \
	  n=$$(grep -n '^## [0-9]* · note' $$fix/tui_golden.md | head -1 | cut -d: -f1); head -$$((n - 2)) $$fix/tui_golden.md > "$$d/current-original.md"; \
	  cp $$fix/old_kernel.keys "$$d/current.keys"; cp "$$d/current-original.md" "$$d/current.md"; \
	  echo 'planted transcript mismatch' >> "$$d/current.md"; \
	  run replay "{\"run\":\"$$d/current.ndjson\",\"profile\":\"default\",\"setup\":\"sol\"}" current; \
	  expect 1 "play-replay: $$d/current.ndjson: MISMATCH (screens differ, inputs same, run file same, kernel replay agrees)" current.err; \
	  cmp "$$d/current-original.md" "$$d/current.replayed.md"; \
	  echo "loop-rules-refusal: current transcript mismatch (child rc 1)"; \
	  $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry corpus --args-json '{"seeds":1,"runs":[]}' $(LOOP_VOICES) > "$$d/seeded.out" 2> "$$d/seeded.err"; \
	  rc=0; $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry corpus --args-json "{\"seeds\":1,\"runs\":[\"$$file\",\"$$fix/voices_run.ndjson\"]}" $(LOOP_VOICES) > "$$d/corpus.out" 2> "$$d/corpus.err" || rc=$$?; \
	  expect 0 "loop-corpus: $$file: $$refusal" corpus.err; \
	  before=$$(sed -n 's/^voices heard: \([0-9][0-9]*\);.*/\1/p' "$$d/seeded.out"); \
	  after=$$(sed -n 's/^voices heard: \([0-9][0-9]*\);.*/\1/p' "$$d/corpus.out"); \
	  test "$$after" -gt "$$before" || { echo "loop-rules-refusal: FAIL corpus did not include current run voices ($$before -> $$after)"; exit 1; }; \
	  echo "loop-rules-refusal: corpus refused old run and included current voices ($$before -> $$after); logs in $$d"

# OR-1 (LL-21, D-224): measure the rules probe and print a checked header for the requested setup.
loop-rules-print: ## R3-LOOP-ONE-RULE-SET: print the computed fingerprint and a current recording header
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry rulesProbe --args-json '{"seed":$(SEED),"setup":"$(SETUP)","stars":"$(STARS)","universe":"$(UNIVERSE)"}' sim/loop/loop_test.ail) || exit 1; \
	  if ! printf '%s\n' "$$out" | head -1 | grep -Eq '^[0-9a-f]{16}$$' || ! printf '%s\n' "$$out" | tail -1 | grep -Eq '^[{]"kind":"header",'; then \
	    printf '%s\n' "$$out" >&2; exit 1; \
	  fi; \
	  printf '%s\n' "$$out"

# OR-10 (LL-21, D-224): the scripted canon game (plain mode, seed 7, canon-standard, embedded)
# equals its committed golden transcript and run file byte for byte. Never auto-updates.
loop-canon-golden: ## R3-LOOP-ONE-RULE-SET OR-10 (AC-3): scripted canon game equals canon_golden.{md,ndjson} byte for byte
	@mkdir -p $(SCRATCH); out=$$(mktemp -d $(abspath $(SCRATCH))/loop-canon.XXXXXX); \
	  env -u AI_LIVE $(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"canon\",\"pace\":0,\"cols\":100,\"rows\":30,\"out\":\"$$out\",\"profile\":\"default\",\"setup\":\"canon-standard\",\"universe\":\"select\",\"build\":\"golden\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"embedded\"}" sim/tools/loop_play.ail < $(LOOP_TUI_FIX)/canon_script.txt > $$out/stdout.txt 2> $$out/stderr.txt || { tail -5 $$out/stderr.txt; echo "loop-canon-golden: FAIL the scripted canon game failed"; exit 1; }; \
	  cmp $$out/canon-7.md $(LOOP_TUI_FIX)/canon_golden.md || { diff $$out/canon-7.md $(LOOP_TUI_FIX)/canon_golden.md | head -20; echo "loop-canon-golden: FAIL transcript differs from $(LOOP_TUI_FIX)/canon_golden.md"; exit 1; }; \
	  cmp $$out/canon-7.ndjson $(LOOP_TUI_FIX)/canon_golden.ndjson || { diff $$out/canon-7.ndjson $(LOOP_TUI_FIX)/canon_golden.ndjson | head -20; echo "loop-canon-golden: FAIL run file differs from $(LOOP_TUI_FIX)/canon_golden.ndjson"; exit 1; }; \
	  echo "loop-canon-golden: ok ($$(wc -l < $$out/canon-7.md | tr -d ' ') transcript lines, $$(wc -l < $$out/canon-7.ndjson | tr -d ' ') run lines identical)"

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

.PHONY: loop-bask
loop-bask: ## R3-LOOP-LAB §1.4: what a bask gains at every embedded star (a finding for Mark, not a gate)
	@$(LOOP_RUN) --bytecode --entry baskTable --args-json 0 sim/loop/loop_test.ail

# Universe finding, not a gate (design loop-lab.md §1 "Universe modes"; Mark's Playtest 1, "minds 0%"):
# per seed, the candidates offered from Sol with minds in their light or now (truth), the largest
# chance of minds the View shows, the universe's prior share of minds among living worlds, the
# minds worlds the truth holds within Earth's clock, how many the captain could reach alive, and
# how many are in radio reach of Sol. Reads the hidden truth, so it is an offline evaluator
# (sim/tools/loop_minds.ail), never a client. MINDS_SEEDS=16; MINDS_UNIVERSES is a JSON list;
# MINDS_SETUPS a JSON list of setup ids ("sol"; "canon-standard","canon-hard","canon-harshest" for N, §1.7).
MINDS_SEEDS ?= 16
MINDS_UNIVERSES ?= "select","pure","dial:stapledon"
MINDS_SETUPS ?= "sol"
# The second table (loop-lab §1.6): beacons heard and found, and a lens look, per seed.
BEACON_UNIVERSES ?= "select","pure"
.PHONY: loop-minds
loop-minds: ## R3-LOOP-LAB: minds in reach per seed and universe mode (a finding for Mark, not a gate)
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry main --args-json '{"seeds":$(MINDS_SEEDS),"universes":[$(MINDS_UNIVERSES)],"setups":[$(MINDS_SETUPS)]}' sim/tools/loop_minds.ail
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry mainBeacons --args-json '{"seeds":$(MINDS_SEEDS),"universes":[$(BEACON_UNIVERSES)],"setups":[$(MINDS_SETUPS)]}' sim/tools/loop_minds.ail

.PHONY: loop-harm
loop-harm: ## R3-LOOP-ALIEN-TEMPERAMENT AM10: headless harm/strike/lure report by year t and galaxy darkness (a finding for Mark, not a gate)
	@$(LOOP_RUN) --bytecode --strict-bytecode --entry main --caps IO sim/tools/loop_harm.ail

.PHONY: loop-sweep-learn
loop-sweep-learn: ## D-200: how far a G1 or G2 sweep's absences move the ship's minds estimate, seeds 1-8, select and pure; a finding, not a gate
	@for u in select pure; do env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry main --args-json "{\"from\":1,\"to\":8,\"universe\":\"$$u\"}" sim/tools/loop_sweep_learn.ail; done

.PHONY: loop-survey
loop-survey: ## D-196: the deep survey's finds (G from Sol, the lensable ceiling, the hole's blind sweep G1-G3), select and pure; a finding, not a gate
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry mainSurvey --args-json '{"seeds":$(MINDS_SEEDS),"universes":[$(BEACON_UNIVERSES)],"setups":[$(MINDS_SETUPS)]}' sim/tools/loop_minds.ail
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry mainLensable --args-json '{"seeds":$(MINDS_SEEDS),"universes":[$(BEACON_UNIVERSES)],"setups":[$(MINDS_SETUPS)]}' sim/tools/loop_minds.ail
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry mainHole --args-json '{"seeds":$(MINDS_SEEDS),"universes":[$(BEACON_UNIVERSES)],"setups":[$(MINDS_SETUPS)]}' sim/tools/loop_minds.ail

HOLES_SEEDS ?= 16
HOLES_UNIVERSES ?= "select","pure"
.PHONY: loop-holes
loop-holes: ## R3-LOOP-SEARCH H5 (AC-H7): lone-hole counts, watch finds from Sol and 300 ly out, nearest found, and G1 from nearest found hole beyond 200 ly (a finding for Mark, not a gate)
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry main --args-json '{"seeds":$(HOLES_SEEDS),"universes":[$(HOLES_UNIVERSES)]}' sim/tools/loop_holes.ail

BIO_SEEDS ?= [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,200]
.PHONY: loop-biospheres
loop-biospheres: ## D-194: how varied the seeded biospheres are (living worlds, distinct keys, worlds per bucket, examples); a finding, not a gate
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry main --args-json '{"seeds":$(BIO_SEEDS)}' sim/tools/loop_biospheres.ail

# D-218: the per-PR loop tier (strict VM only) is ci-loop, a parallel job on GitHub; ci-fast is the
# core tier plus ci-loop (CI_NO_LOOP=1 leaves ci-loop out: the core job; CI_SKIP_LOOP_TEST=1 leaves
# loop-test out of ci-loop: the second loop shard). The engine comparisons
# (loop-parity, loop-tui-parity, loop-chart-parity) and the named tests on the interpreter
# (loop-interp-test) run nightly on play/loop-lab and in make test; nothing is dropped.
ci-loop: loop-rules-bump loop-one-rule $(if $(CI_SKIP_LOOP_TEST),,loop-test) loop-firewall loop-replay-test
ci-fast: $(if $(CI_NO_LOOP),,ci-loop)
test: loop-test loop-parity loop-firewall loop-replay-test loop-interp-test

LOOP_INTERP_TESTS := loop/loop_test.ail loop/draw_test.ail loop/screens_test.ail loop/session_test.ail loop/chart_test.ail
loop-interp-test: ## D-218 nightly: the loop's named tests (loop, draw, screens, session, chart) on the interpreter (about 2 h on GitHub)
	@$(LOOP_LONG_GUARD)
	@mkdir -p $(SCRATCH)
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test $(LOOP_INTERP_TESTS) > $(abspath $(SCRATCH))/loop-interp-test.log 2>&1 || { grep -B1 -A3 'expected\|✗' $(abspath $(SCRATCH))/loop-interp-test.log | head -60; tail -20 $(abspath $(SCRATCH))/loop-interp-test.log; echo "loop-interp-test: FAIL"; exit 1; }
	@echo "loop-interp-test: $$(grep -E 'tests:' $(SCRATCH)/loop-interp-test.log) on the interpreter"

# D-186 quick tier: what must pass before a change goes into Mark's play clone (under a minute): the
# loop's modules and the shell type-check (their import graph only, not all of sim), and every named
# kernel check passes on the strict bytecode VM (loopVm, about 25 s; the interpreter takes minutes).
# The full play gates (package check, the interpreter run and VM = interpreter parity, goldens,
# replay, step and agent runs) follow in the background before the merge to main.
.PHONY: loop-hunt-test
loop-hunt-test: ## R3-LOOP-SEARCH (D-217): the hunt for lone holes' named checks on the strict VM (about 40 s; in loop-parity on GitHub)
	@mkdir -p .godot/tmp
	@$(LOOP_RUN) --bytecode --strict-bytecode --entry huntVm --args-json 0 sim/loop/hunt_test.ail > .godot/tmp/loop-hunt-vm.log 2>&1; test "$$(tail -1 .godot/tmp/loop-hunt-vm.log)" = "hunt-ok" || { grep -v ' ok$$' .godot/tmp/loop-hunt-vm.log | tail -20; echo "loop-hunt-test: FAIL"; exit 1; }
	@echo "loop-hunt-test: ok ($$(grep -c ' ok$$' .godot/tmp/loop-hunt-vm.log) named checks on the strict VM)"

.PHONY: play-quick
play-quick: loop-rules-bump loop-one-rule ## D-186: the under-a-minute check before a change reaches Mark's next game
	@mkdir -p .godot/tmp; ls sim/loop/*.ail sim/tools/loop_play.ail | xargs -P 6 -n 1 $(AILANG) check > .godot/tmp/play-quick-check.log 2>&1 || { tail -20 .godot/tmp/play-quick-check.log; echo "play-quick: FAIL (type check)"; exit 1; }
	@$(LOOP_RUN) --bytecode --strict-bytecode --entry loopVm --args-json 0 sim/loop/loop_test.ail > .godot/tmp/play-quick-vm.log 2>&1; test "$$(tail -1 .godot/tmp/play-quick-vm.log)" = "loop-ok" || { grep -v ' ok$$' .godot/tmp/play-quick-vm.log | tail -20; echo "play-quick: FAIL (named checks on the strict VM)"; exit 1; }
	@$(LOOP_RUN) --bytecode --strict-bytecode --entry counselVm --args-json 0 sim/loop/counsel_test.ail >> .godot/tmp/play-quick-vm.log 2>&1; test "$$(tail -1 .godot/tmp/play-quick-vm.log)" = "counsel-ok" || { grep -v ' ok$$' .godot/tmp/play-quick-vm.log | tail -20; echo "play-quick: FAIL (the counsel's named checks on the strict VM)"; exit 1; }
	@echo "play-quick: ok ($$(grep -c ' ok$$' .godot/tmp/play-quick-vm.log) named checks on the strict VM); the full play gates run in the background before main"

# D-217 (R3-LOOP-SEARCH H9, H13): the crew's counsel, its named checks on the strict VM (also in
# play-quick) and what the crew say on the first cards from Sol and the search cards at the hole.
.PHONY: loop-counsel-test loop-counsel
loop-counsel-test: ## D-217: the crew's counsel (legal picks, the guard, trust bands, twin truths, heed, the words) on the strict VM
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry counselVm --args-json 0 sim/loop/counsel_test.ail); echo "$$out"; test "$$(echo "$$out" | tail -1)" = "counsel-ok"
loop-counsel: ## D-217: what the crew say on the first cards from Sol and the search cards at the hole (SEED=7; a finding, not a gate)
	@$(LOOP_RUN) --bytecode --entry counselDemo --args-json $(or $(SEED),7) sim/loop/counsel_test.ail

# ------------------------------------------------------------------ A2: voices (loop-lab.md §6.3, §6.4)
# Never live: the ai service runs on its stub provider; AI_LIVE is dropped from every command.
LOOP_VOICES = sim/tools/loop_voices_check.ail
LOOP_VOICE_RUNS ?= tests/fixtures/loop/voices_run.ndjson tests/fixtures/loop/tui_golden.ndjson
.PHONY: loop-voices-test loop-archive-leak loop-corpus
loop-voices-test: ## R3-LOOP-LAB A2: a question to the Archive goes through the ai service (stub) and back; the reply is heard, recorded and replays offline; the loop screens out-of-world words exactly as ai/reply.ail does
	@a=$$(sed -n '/^export pure func outOfWorldPhrases/,/]$$/p' ai/reply.ail | grep -o '"[^"]*"'); \
	  b=$$(sed -n '/^export pure func outOfWorldPhrases/,/]$$/p' sim/loop/voice.ail | grep -o '"[^"]*"'); \
	  test -n "$$a" && test "$$a" = "$$b" || { echo "loop-voices-test: FAIL sim/loop/voice.ail outOfWorldPhrases differs from ai/reply.ail"; exit 1; }
	@d=$(abspath $(SCRATCH))/loop-voices-$$$$; mkdir -p $$d; \
	  $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry request --args-json 7 $(LOOP_VOICES) > $$d/req.ndjson 2> $$d/req.err || { tail -3 $$d/req.err; echo "loop-voices-test: FAIL no request"; exit 1; }; \
	  cfg="{\"provider\":\"stub\",\"keys_present\":[\"gemini\",\"openrouter\"],\"text_only\":true,\"cache_dir\":\"$$d/cache\",\"routing\":\"$(abspath data/ai/routing.json)\",\"fixtures\":\"$(abspath ai/fixtures)\",\"ceiling_usd\":2.0,\"spent\":[]}"; \
	  env -u AI_LIVE $(AILANG) run --quiet --bytecode --package-dir ai --caps IO,FS --entry session --args-json "$$cfg" ai/service.ail < $$d/req.ndjson > $$d/out.ndjson 2> $$d/svc.err || { tail -3 $$d/svc.err; echo "loop-voices-test: FAIL the stub service"; exit 1; }; \
	  $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry hear --args-json "{\"seed\":7,\"out\":\"$$d/out.ndjson\"}" $(LOOP_VOICES) 2> $$d/hear.err || { tail -3 $$d/hear.err; exit 1; }

loop-archive-leak: ## R3-LOOP-LAB A2 (AC14, D-68): every recorded reply in LOOP_VOICE_RUNS against its run's own truth: none that names it, a figure or out-of-world words was heard; a planted control is caught
	@mkdir -p $(SCRATCH); runs=$$(for f in $(LOOP_VOICE_RUNS); do printf '"%s",' "$$f"; done); \
	  $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry leak --args-json "{\"runs\":[$${runs%,}]}" $(LOOP_VOICES) 2> $(SCRATCH)/loop-leak.err || { tail -5 $(SCRATCH)/loop-leak.err; exit 1; }

LOOP_CORPUS_SEEDS ?= 8
loop-corpus: ## R3-LOOP-LAB A2 (§6.4): which crew cards and offline voice lines LOOP_CORPUS_SEEDS seeded voyages reach; evidence for writing or cutting, never a target or a gate
	@mkdir -p $(SCRATCH); runs=$$(for f in $(LOOP_VOICE_RUNS); do printf '"%s",' "$$f"; done); \
	  $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry corpus --args-json "{\"seeds\":$(LOOP_CORPUS_SEEDS),\"runs\":[$${runs%,}]}" $(LOOP_VOICES) 2> $(SCRATCH)/loop-corpus.err || { tail -5 $(SCRATCH)/loop-corpus.err; exit 1; }

# D-217/D-218: the hunt's and the counsel's named checks, strict VM only, per PR (their
# strict-VM-vs-interpreter comparison stays in LOOP_PARITY, nightly).
ci-loop: loop-hunt-test loop-counsel-test

# R3-LOOP-EXPOSURE-REPORT X3 (design_docs/planned/r3/loop-exposure-report.md §6, §7):
# Offline measured-truth exposure report (a finding, not a gate; not in ci-loop, make test or nightly).
# Uses --bytecode (not --strict-bytecode) because std/fs builtins are evaluator-only in AILANG v1.0.0
# (BC001, same as loop_chart_probe and loop_voices_check); the pure core sim/exposure.ail stays strict-VM clean.
EXPOSURE_SEEDS ?= 1 2 3 4 5 6 7 8 9 10 11 12
EXPOSURE_CHECKS ?= 0
EXPOSURE_OUT ?= $(SCRATCH)/loop-exposure
EXPOSURE_EMPTY :=
EXPOSURE_SPACE := $(EXPOSURE_EMPTY) $(EXPOSURE_EMPTY)
EXPOSURE_COMMA := ,
EXPOSURE_SEED_TARGETS = $(addprefix loop-exposure-seed-,$(EXPOSURE_SEEDS))
EXPOSURE_SEEDS_JSON = [$(subst $(EXPOSURE_SPACE),$(EXPOSURE_COMMA),$(strip $(EXPOSURE_SEEDS)))]

.PHONY: loop-exposure
loop-exposure-seed-%:
	@mkdir -p $(EXPOSURE_OUT)
	@$(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json '{"seed":$*,"out":"$(EXPOSURE_OUT)","checks":"$(EXPOSURE_CHECKS)"}' sim/tools/loop_exposure.ail

loop-exposure: $(EXPOSURE_SEED_TARGETS) ## R3-LOOP-EXPOSURE-REPORT: per-seed exposure tables and summary over EXPOSURE_SEEDS (a finding, not a gate)
	@$(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry summary --args-json '{"seeds":$(EXPOSURE_SEEDS_JSON),"out":"$(EXPOSURE_OUT)"}' sim/tools/loop_exposure.ail
