# R3-UNIVERSE-LAB (design_docs/planned/r3/universe-lab.md): the scenario runner's headless gates.

# UL0a: the speed probes that need no detector (sim/tools/lab_probe.ail), timed from outside by
# tools/lab_probe.py on whatever $(AILANG) is: use the pinned runtime
# (PATH=$$PWD/runtime/bin:$$PATH, or AILANG=runtime/bin/ailang). A few minutes; it starts up
# to 12 processes for a few seconds at a time. Never in make test or ci-fast: a timing is not
# a gate. Values that differ between runs, or between the strict VM and the interpreter, fail
# it; a missed budget is printed and recorded, and is a stop for the owner (sprint plan,
# pause 1), not a failure of this command.
.PHONY: lab-probe lab-probe-parity lab-probe-check
lab-probe: ## R3-UNIVERSE-LAB UL0a: draw loop, quadrature, order-statistic intervals, a 500,000-row filter and 1/4/8/12 processes, three runs each with the host load -> data/lab/probe.json
	@AILANG="$(AILANG)" python3 -I tools/lab_probe.py --out data/lab/probe.json

# The committed measurements say what their own runs say: each file's budgets are re-derived
# from its recorded runs under the harness's rules (every budget on its worst run, never the
# mean) and must equal what is stored, and each records the host's core layout. Measures
# nothing; in make test.
lab-probe-check: ## R3-UNIVERSE-LAB UL0a: data/lab/probe*.json carry the budgets their recorded runs give, each judged on its worst run
	@AILANG="$(AILANG)" python3 -I tools/lab_probe.py --verify $(sort $(wildcard data/lab/probe*.json))
test: lab-probe-check

# Every probe entry on the strict VM and on the interpreter, byte for byte, at small sizes.
# In make strict and make parity (so ci-fast): the probes stay strict-VM clean.
lab-probe-parity: ## R3-UNIVERSE-LAB UL0a: sim/tools/lab_probe.ail runs wholly on the strict VM and agrees with the interpreter byte for byte
	@mkdir -p $(SCRATCH)
	@for spec in 'draws 2000' 'quadrature 64' 'intervals 2' 'filterSmall 8'; do \
	  set -- $$spec; \
	  $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$1 --args-json $$2 sim/tools/lab_probe.ail > $(SCRATCH)/lab-probe-$$1-vm.txt || { echo "lab-probe-parity: FAIL $$1 (strict VM)"; exit 1; }; \
	  $(AILANG) run --quiet --package-dir sim --entry $$1 --args-json $$2 sim/tools/lab_probe.ail > $(SCRATCH)/lab-probe-$$1-interp.txt || { echo "lab-probe-parity: FAIL $$1 (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/lab-probe-$$1-vm.txt $(SCRATCH)/lab-probe-$$1-interp.txt || { echo "lab-probe-parity: FAIL $$1: strict VM != interpreter"; exit 1; }; \
	  grep -q "^[a-z]* [a-z]*=" $(SCRATCH)/lab-probe-$$1-vm.txt || { echo "lab-probe-parity: FAIL $$1 printed $$(cat $(SCRATCH)/lab-probe-$$1-vm.txt)"; exit 1; }; \
	done; \
	echo "lab-probe-parity: draws, quadrature, intervals, filter identical (strict VM = interpreter)"
strict parity: lab-probe-parity

# UL3a: the scenario format (sim/lab_scenario.ail). lab-test is the lab's unit gate: the named
# checks, then the strict VM against the interpreter, then the committed scenario files. In
# make test. Later lab modules add their test file, their parity entries and, if any of their
# checks cannot run on the strict VM, the entry that names them.
LAB_TESTS := lab_scenario_test.ail lab_stats_test.ail lab_strategy_test.ail lab_source_test.ail lab_voyage_test.ail tools/lab_page_test.ail
LAB_PARITY := lab_scenario_test:scenarioVm:scenario-ok lab_scenario_test:scenarioProbe: lab_stats_test:statsVm:stats-ok lab_stats_test:statsProbe: lab_strategy_test:strategyVm:strategy-ok lab_strategy_test:strategyProbe: lab_source_test:sourceVm:source-ok lab_source_test:sourceProbe: lab_voyage_test:voyageVm:voyage-ok tools/lab_page_test:pageVm:page-ok tools/lab_page_test:pageProbe:
LAB_NOT_STRICT := lab_scenario_test:scenarioNotStrict lab_stats_test:statsNotStrict
LAB_SCENARIOS := $(sort $(wildcard data/lab/scenarios/*.json))
LAB_DEPARTURES := data/lab/baseline_departures.json
LAB_RUN = $(AILANG) run --quiet --package-dir sim
.PHONY: lab-test lab-parity lab-scenarios lab-stats-oracle
lab-test: lab-parity lab-scenarios lab-stats-oracle ## R3-UNIVERSE-LAB UL3: the lab's named checks (scenario format; statistics), strict VM = interpreter, the committed scenario files (AC5) and the statistics oracle
	@mkdir -p $(SCRATCH)
	@cd sim && $(AILANG) test $(LAB_TESTS) > ../$(SCRATCH)/lab-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:' $(SCRATCH)/lab-test.log; test $$rc = 0 || { grep -B1 -A3 'expected' $(SCRATCH)/lab-test.log; exit 1; }
	@# The gap below is a test that passes today and fails at the bump; this line keeps it in sight.
	@grep -q 'KNOWN GAP (v0.56.1' $(SCRATCH)/lab-test.log && echo "lab-test: KNOWN GAP on the pinned AILANG v0.56.1: a scenario file with text after its closing brace is accepted and shares a digest (std/json decode; fixed upstream by v0.60.0; not worked around). Re-check at the next runtime bump: the KNOWN GAP test fails then and is flipped."
test: lab-test

# Each entry on the strict VM and on the interpreter, byte for byte; an entry with a third
# field must print exactly that. The last line names every check that is NOT in a strict-VM
# entry, with its upstream issue, read from the test modules. In make strict and make parity
# (so ci-fast).
lab-parity: ## R3-UNIVERSE-LAB UL3: the lab's pure modules run wholly on the strict VM and agree with the interpreter byte for byte; names the checks that cannot yet
	@mkdir -p $(SCRATCH)
	@for spec in $(LAB_PARITY); do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; want=$${rest#*:}; \
	  env -u AI_LIVE $(LAB_RUN) --bytecode --strict-bytecode --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/lab-$$e-vm.txt || { echo "lab-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(LAB_RUN) --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/lab-$$e-interp.txt || { echo "lab-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/lab-$$e-vm.txt $(SCRATCH)/lab-$$e-interp.txt || { echo "lab-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  test -s $(SCRATCH)/lab-$$e-vm.txt || { echo "lab-parity: FAIL $$e printed nothing"; exit 1; }; \
	  if [ -n "$$want" ]; then test "$$(cat $(SCRATCH)/lab-$$e-vm.txt)" = "$$want" || { echo "lab-parity: FAIL $$e: $$(cat $(SCRATCH)/lab-$$e-vm.txt)"; exit 1; }; fi; \
	  echo "lab-parity: $$e $${want:-$$(wc -c < $(SCRATCH)/lab-$$e-vm.txt | tr -d ' ') bytes} (strict VM = interpreter)"; \
	done
	@: > $(SCRATCH)/lab-not-strict.txt; for spec in $(LAB_NOT_STRICT); do \
	  env -u AI_LIVE $(LAB_RUN) --bytecode --strict-bytecode --entry $${spec#*:} --args-json 0 sim/$${spec%%:*}.ail >> $(SCRATCH)/lab-not-strict.txt || { echo "lab-parity: FAIL $${spec#*:}"; exit 1; }; \
	done; \
	n=$$(tr ',' '\n' < $(SCRATCH)/lab-not-strict.txt | grep -c 'ailang#'); \
	echo "lab-parity: $$n checks NOT on the strict VM (they run under ailang test only; add them back at the fix): $$(paste -sd';' $(SCRATCH)/lab-not-strict.txt | sed 's/;/; /g')"
strict parity: lab-parity

# The committed scenario files through the tool shell (sim/tools/lab_scenarios.ail). It prints
# the registry baseline's own departures from the literature first (the mirror in
# $(LAB_DEPARTURES)), then every scenario: each is accepted, the file name is the id, each names
# the mirror's departures table, and `baseline` has no departures of its own (AC5). Then two
# failing controls, each refused by its own sentence with exit 1: a departure with no reason,
# and a scenario that names another departures table. A tool that accepted everything would
# pass the first half and fail here.
lab-scenarios: ## R3-UNIVERSE-LAB UL3a: the registry baseline's departures, then every data/lab/scenarios/*.json accepted, baseline with none of its own; two refused controls
	@mkdir -p $(SCRATCH)
	@args=$$(printf '"%s",' $(LAB_DEPARTURES) $(LAB_SCENARIOS)); $(LAB_RUN) --caps IO,FS --entry main --args-json "[$${args%,}]" sim/tools/lab_scenarios.ail > $(SCRATCH)/lab-scenarios.txt \
	  || { cat $(SCRATCH)/lab-scenarios.txt; echo "lab-scenarios: FAIL a committed scenario or the departures mirror is refused"; exit 1; }
	@grep -qE '^baseline@[0-9]+ sha256=[0-9a-f]{64} departures=0 \[\]$$' $(SCRATCH)/lab-scenarios.txt || { cat $(SCRATCH)/lab-scenarios.txt; echo "lab-scenarios: FAIL baseline is missing or has departures of its own"; exit 1; }
	@grep -qE '^registry baseline-[0-9.]+: [1-9][0-9]* deliberate departures from the literature' $(SCRATCH)/lab-scenarios.txt || { echo "lab-scenarios: FAIL the registry's departures were not printed"; exit 1; }
	@test "$$(grep -c 'sha256=' $(SCRATCH)/lab-scenarios.txt)" = "$(words $(LAB_SCENARIOS))" || { echo "lab-scenarios: FAIL one line per scenario file expected"; exit 1; }
	@for c in 'no-reason:switch "lifetime_prior" departs from the registry baseline and has no reason' 'other-table:it names the departures table'; do \
	  f=tests/fixtures/lab/refused/$${c%%:*}.json; \
	  if $(LAB_RUN) --caps IO,FS --entry main --args-json "[\"$(LAB_DEPARTURES)\",\"$$f\"]" sim/tools/lab_scenarios.ail > $(SCRATCH)/lab-scenarios-control.txt; then echo "lab-scenarios: FAIL the control $$f was accepted"; exit 1; fi; \
	  grep -qF "REFUSED $$f: $${c#*:}" $(SCRATCH)/lab-scenarios-control.txt || { cat $(SCRATCH)/lab-scenarios-control.txt; echo "lab-scenarios: FAIL the control $$f was refused for another reason"; exit 1; }; \
	done
	@sed 's/^/lab-scenarios: /' $(SCRATCH)/lab-scenarios.txt | cut -c1-200; echo "lab-scenarios: $(words $(LAB_SCENARIOS)) scenarios accepted against the registry baseline's $$(grep -c '^registry departure' $(SCRATCH)/lab-scenarios.txt) listed departures; baseline has none of its own; 2 controls refused (a departure with no reason; another departures table)"

# UL3c: sim/lab_stats.ail against an independent reference in a second language
# (tools/lab_stats_ref.py, role oracle, standard library only): order-statistic ranks for every
# n from 1 to 1,024 at the 10th percentile, the median and the 90th by exact integer binomial
# tails; Student t by the incomplete beta function; mean, spread, standard error, intervals and
# the met / missed / unsettled verdicts on shared samples (n = 0, 1, 2, 5, 8, ties, all equal,
# 64, 128, 1,024); the stopping level (0.05 over the looks a rule allows) with its t points
# and ranks for two rules; and a seeded simulation of the WHOLE rule, 10,000 runs of 16 looks
# with the truth on a band's edge, which fails the gate if a wrong "met" or a wrong "missed"
# exceeds 2.5 %. It also fails if the committed reference is not what the oracle computes.
# The last line is the module's own smaller simulation (a 16-look rule of 8 seeds, 200 runs).
lab-stats-oracle: ## R3-UNIVERSE-LAB UL3c: the lab's statistics equal the Python oracle's committed reference (exact binomial ranks, Student t, verdicts, the stopping level) and the whole stopping rule keeps its error under 2.5 % each way in simulation
	@mkdir -p $(SCRATCH)
	@$(LAB_RUN) --bytecode --strict-bytecode --entry statsOracle --args-json 0 sim/lab_stats_test.ail > $(SCRATCH)/lab-stats-oracle.json || { echo "lab-stats-oracle: FAIL statsOracle (strict VM)"; exit 1; }
	@python3 -I tools/lab_stats_ref.py --check tests/fixtures/lab/stats_reference.json $(SCRATCH)/lab-stats-oracle.json
	@echo "lab-stats-oracle: in the module's own tests, a 16-look rule of 8 seeds: $$($(LAB_RUN) --bytecode --strict-bytecode --entry sequentialCounts --args-json 0 sim/lab_stats_test.ail)"

# UL0b: detector probes over the real 5,685-system registry (Sol's first look agreeing with
# evidence_probe + an 8-stop relativistic voyage inside 81.5 ly).
.PHONY: lab-probe-detect lab-agree lab-one-model lab-determinism lab-pages lab-page-check lab-preview-capture
lab-probe-detect: ## R3-UNIVERSE-LAB UL0b: Sol's first look over 5,685 stars (agrees with evidence_probe) + 8-stop voyage inside 81.5 ly
	@mkdir -p $(SCRATCH)/lab
	@$(LAB_RUN) --bytecode --caps IO,FS --entry solLook --args-json '{"registry":"data/starmap/stars.json","planets":"data/planets/exoplanets.json","seed":0,"preset":"stapledon"}' sim/tools/lab_probe_detect.ail > $(SCRATCH)/lab/probe-sol.json
	@$(LAB_RUN) --bytecode --caps IO,FS --entry funnelAt --args-json '{"registry":"data/starmap/stars.json","planets":"data/planets/exoplanets.json","firstSeed":0,"seeds":1,"x":0,"y":0,"z":0,"year":0,"apertureM":10,"shellLy":60,"dials":[{"id":"stapledon","life":0,"minds":1.25,"tech":1.25,"lifetime":0.25}]}' sim/tools/evidence_probe.ail > $(SCRATCH)/lab/evidence-probe-sol.md
	@python3 -c 'import json, re, sys; d=json.load(open("$(SCRATCH)/lab/probe-sol.json")); txt=open("$(SCRATCH)/lab/evidence-probe-sol.md").read().split("Whole registry")[1]; \
	  grab=lambda pat: int(re.search(pat+r" \| [0-9.]+ \(([0-9]+)-[0-9]+\)", txt).group(1)); \
	  checks=[("planets_populated", grab(r"planets populated \(outside the ship'\''s own system\)")), ("planets_imaged", grab(r"record: planets imaged")), ("planets_transit", grab(r"record: planets seen in transit")), ("oxygen_all", grab(r"record: oxygen detections, all worlds")), ("oxygen_fp", grab(r"record: oxygen detections on sterile worlds \(false positives\)")), ("red_edge_all", grab(r"record: red-edge detections, all worlds")), ("leakage", grab(r"record: leakage detections")), ("worlds_with_bio_or_leakage", grab(r"record: worlds with a biosignature or leakage detection"))]; \
	  bad=[(k, d[k], v) for k, v in checks if d[k] != v]; \
	  assert not bad, f"lab-probe-detect mismatch vs evidence_probe: {bad}"; \
	  print("lab-probe-detect: Sol look agrees with evidence_probe on all 8 counts:", {k: d[k] for k, _ in checks})'
	@$(LAB_RUN) --bytecode --caps IO,FS --entry voyage8 --args-json '{"registry":"data/starmap/stars.json","planets":"data/planets/exoplanets.json","seed":0,"preset":"stapledon"}' sim/tools/lab_probe_detect.ail

# UL4c (AC1): strict VM == interpreter byte-identical observation records between the lab's
# observeStop and a direct call of evidence.observeAtStop (8 seeds x 3 stops), plus real
# 326 ly Gaia Reach registry check when reach_100pc.bin is present.
lab-agree: ## R3-UNIVERSE-LAB UL4c (AC1): lab observeStop == direct evidence.observeAtStop byte-for-byte (strict VM = interpreter + 326 ly Gaia check)
	@mkdir -p $(SCRATCH)/lab
	@env -u AI_LIVE $(LAB_RUN) --bytecode --strict-bytecode --entry voyageAgreeVm --args-json 0 sim/lab_voyage_test.ail > $(SCRATCH)/lab/agree-vm.txt || { echo "lab-agree: FAIL strict VM"; exit 1; }
	@env -u AI_LIVE $(LAB_RUN) --entry voyageAgreeVm --args-json 0 sim/lab_voyage_test.ail > $(SCRATCH)/lab/agree-interp.txt || { echo "lab-agree: FAIL interpreter"; exit 1; }
	@cmp $(SCRATCH)/lab/agree-vm.txt $(SCRATCH)/lab/agree-interp.txt || { echo "lab-agree: FAIL strict VM != interpreter"; exit 1; }
	@! grep -q '^AGREE-FAIL$$' $(SCRATCH)/lab/agree-vm.txt || { echo "lab-agree: FAIL observeStop != direct observeAtStop"; exit 1; }
	@echo "lab-agree: 8 seeds x 3 stops byte-identical ($$(wc -c < $(SCRATCH)/lab/agree-vm.txt | tr -d ' ') bytes, strict VM = interpreter)"
	@if [ -f data/starmap/reach_100pc.bin ] && [ -f data/starmap/reach_100pc.json ]; then \
	  $(LAB_RUN) --bytecode --caps IO,FS --entry realAgree --args-json '{"registry":"data/starmap/stars.json","planets":"data/planets/exoplanets.json","reachBin":"data/starmap/reach_100pc.bin","reachJson":"data/starmap/reach_100pc.json","seed":0,"preset":"stapledon"}' sim/tools/lab_probe_detect.ail; \
	fi

# UL4c (AC2): source guard proving lab modules never import sim/calibrate, Detect.response,
# twinResponse, techWorlds, or localWorlds, with a failing negative control.
lab-one-model: ## R3-UNIVERSE-LAB UL4c (AC2): lab modules import no detector or generator of their own (with failing control)
	@mkdir -p $(SCRATCH)/lab
	@pat='import.*calibrate|\bDetect\b|\btwinResponse\b|\btechWorlds\b|\blocalWorlds\b'; \
	  if awk '!/^[[:space:]]*--/' sim/lab_*.ail sim/tools/lab_*.ail | grep -En "$$pat"; then echo "lab-one-model: FAIL forbidden legacy calibration import/symbol in lab modules"; exit 1; fi; \
	  printf 'import ./calibrate (techWorlds)\n' > $(SCRATCH)/lab/one-model-control.ail; \
	  awk '!/^[[:space:]]*--/' $(SCRATCH)/lab/one-model-control.ail | grep -Eq "$$pat" || { echo "lab-one-model: FAIL negative control did not trigger"; exit 1; }; \
	  echo "lab-one-model: PASS (0 legacy detector/generator references across sim/lab_*.ail + sim/tools/lab_*.ail; negative control caught)"
test: lab-one-model

# UL6a (AC4): 16-seed scenario split into 2 shards run twice on VM, merged in 2 orders
# ([s0,s1] vs [s1,s0]), and compared byte-for-byte against the interpreter.
lab-determinism: ## R3-UNIVERSE-LAB UL6a (AC4): 16-seed deterministic shards, 2 merge orders byte-identical, VM = interpreter
	@mkdir -p $(SCRATCH)/lab-det
	@$(LAB_RUN) --bytecode --caps IO,FS --entry shard --args-json '{"scenario":"data/lab/scenarios/stapledon.json","firstSeed":0,"seeds":8,"shardId":"s0","mode":"fixture_det","stars":"","planets":"","reachBin":"","reachJson":"","maxStops":4,"out":"$(SCRATCH)/lab-det/s0-vm1.json"}' sim/tools/lab_main.ail
	@$(LAB_RUN) --bytecode --caps IO,FS --entry shard --args-json '{"scenario":"data/lab/scenarios/stapledon.json","firstSeed":8,"seeds":8,"shardId":"s1","mode":"fixture_det","stars":"","planets":"","reachBin":"","reachJson":"","maxStops":4,"out":"$(SCRATCH)/lab-det/s1-vm1.json"}' sim/tools/lab_main.ail
	@$(LAB_RUN) --bytecode --caps IO,FS --entry shard --args-json '{"scenario":"data/lab/scenarios/stapledon.json","firstSeed":0,"seeds":8,"shardId":"s0","mode":"fixture_det","stars":"","planets":"","reachBin":"","reachJson":"","maxStops":4,"out":"$(SCRATCH)/lab-det/s0-vm2.json"}' sim/tools/lab_main.ail
	@cmp $(SCRATCH)/lab-det/s0-vm1.json $(SCRATCH)/lab-det/s0-vm2.json || { echo "lab-determinism: FAIL repeated VM shard differs"; exit 1; }
	@$(LAB_RUN) --bytecode --caps IO,FS --entry merge --args-json '{"scenario":"data/lab/scenarios/stapledon.json","shards":["$(SCRATCH)/lab-det/s0-vm1.json","$(SCRATCH)/lab-det/s1-vm1.json"],"out":"$(SCRATCH)/lab-det/merge-ab-vm.json"}' sim/tools/lab_main.ail
	@$(LAB_RUN) --bytecode --caps IO,FS --entry merge --args-json '{"scenario":"data/lab/scenarios/stapledon.json","shards":["$(SCRATCH)/lab-det/s1-vm1.json","$(SCRATCH)/lab-det/s0-vm1.json"],"out":"$(SCRATCH)/lab-det/merge-ba-vm.json"}' sim/tools/lab_main.ail
	@cmp $(SCRATCH)/lab-det/merge-ab-vm.json $(SCRATCH)/lab-det/merge-ba-vm.json || { echo "lab-determinism: FAIL merge order [s0,s1] != [s1,s0]"; exit 1; }
	@$(LAB_RUN) --caps IO,FS --entry shard --args-json '{"scenario":"data/lab/scenarios/stapledon.json","firstSeed":0,"seeds":8,"shardId":"s0","mode":"fixture_det","stars":"","planets":"","reachBin":"","reachJson":"","maxStops":4,"out":"$(SCRATCH)/lab-det/s0-interp.json"}' sim/tools/lab_main.ail
	@$(LAB_RUN) --caps IO,FS --entry shard --args-json '{"scenario":"data/lab/scenarios/stapledon.json","firstSeed":8,"seeds":8,"shardId":"s1","mode":"fixture_det","stars":"","planets":"","reachBin":"","reachJson":"","maxStops":4,"out":"$(SCRATCH)/lab-det/s1-interp.json"}' sim/tools/lab_main.ail
	@$(LAB_RUN) --caps IO,FS --entry merge --args-json '{"scenario":"data/lab/scenarios/stapledon.json","shards":["$(SCRATCH)/lab-det/s1-interp.json","$(SCRATCH)/lab-det/s0-interp.json"],"out":"$(SCRATCH)/lab-det/merge-ba-interp.json"}' sim/tools/lab_main.ail
	@cmp $(SCRATCH)/lab-det/merge-ab-vm.json $(SCRATCH)/lab-det/merge-ba-interp.json || { echo "lab-determinism: FAIL VM != interpreter"; exit 1; }
	@echo "lab-determinism: PASS 16 seeds byte-identical across repeat VM runs, 2 merge orders, and interpreter (sha256=$$(shasum -a 256 $(SCRATCH)/lab-det/merge-ab-vm.json | cut -c1-16))"

# UL6c (AC13): generate and strictly verify all 4 plain-language scenario pages, including
# a 1-digit hand-edit negative control that MUST fail.
LAB_PAGE_SCENARIOS := literature lonely stapledon teeming
lab-pages: ## R3-UNIVERSE-LAB UL6c: regenerate data/lab/pages/{literature,lonely,stapledon,teeming}.md from data/lab/results/*@v1.json
	@mkdir -p data/lab/pages
	@for sc in $(LAB_PAGE_SCENARIOS); do \
	  $(LAB_RUN) --bytecode --caps IO,FS --entry generate --args-json "{\"result\":\"data/lab/results/$$sc@v1.json\",\"out\":\"data/lab/pages/$$sc.md\"}" sim/tools/lab_page.ail || exit 1; \
	done

lab-page-check: ## R3-UNIVERSE-LAB UL6c (AC13): verify every number & label on all 4 scenario pages binds to result JSON (+ 1-digit hand-edit negative control)
	@mkdir -p $(SCRATCH)/lab
	@for sc in $(LAB_PAGE_SCENARIOS); do \
	  $(LAB_RUN) --bytecode --caps IO,FS --entry check --args-json "{\"result\":\"data/lab/results/$$sc@v1.json\",\"page\":\"data/lab/pages/$$sc.md\"}" sim/tools/lab_page.ail || exit 1; \
	done
	@python3 -c 's=open("data/lab/pages/stapledon.md").read(); import re; m=re.search(r"(\d+\.\d)", s); assert m; g=m.group(1); d=str((int(g[-1])+1)%10); open("$(SCRATCH)/lab/stapledon-edited.md","w").write(s[:m.start()]+g[:-1]+d+s[m.end():])'
	@if $(LAB_RUN) --bytecode --caps IO,FS --entry check --args-json '{"result":"data/lab/results/stapledon@v1.json","page":"$(SCRATCH)/lab/stapledon-edited.md"}' sim/tools/lab_page.ail > $(SCRATCH)/lab/page-control.log 2>&1; then \
	  echo "lab-page-check: FAIL 1-digit hand-edit negative control was accepted"; exit 1; \
	fi
	@echo "lab-page-check: PASS 4 pages bound byte-for-byte to result digests; 1-digit hand-edit negative control rejected"

# Slice D Tailscale preview dashboard renders (through $(SCRIPT_GATE), zero GPU).
lab-preview-capture: import ## R3-UNIVERSE-LAB Slice D: render crisp 1280x720 visual dashboard PNGs + summary.json -> renders/slice_d_preview/
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) lab-preview-capture $(SCRATCH)/lab-preview-capture.log 300 '^lab-preview-capture: [1-9][0-9]* renders written, 0 failures' -- $(GODOT) --headless --path . --script tools/lab_preview_capture.gd
