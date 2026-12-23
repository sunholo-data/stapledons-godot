# Wave 8 Slice 1 (R3-INNER-OUTER-PLAY IO1): Small-Town Bubble Governance,
# 4 Generational Education Curricula, Commons Biodome Curation, Strict D-11 Blueprint Registry,
# and Mark's 4-Tier Unauthorized Escalation Ladder (AC1, AC2, AC4).

.PHONY: town-governance-parity town-perf-test town-governance-test

town-governance-parity: ## Wave 8 IO1 (AC1, AC2): blueprints & town_governance strict-VM == interpreter bit-identical parity
	@mkdir -p $(SCRATCH)/town-governance
	@$(AILANG) check sim/blueprints.ail > $(SCRATCH)/town-governance/check.log 2>&1 || { cat $(SCRATCH)/town-governance/check.log; exit 1; }
	@$(AILANG) check sim/blueprints_test.ail >> $(SCRATCH)/town-governance/check.log 2>&1 || { cat $(SCRATCH)/town-governance/check.log; exit 1; }
	@$(AILANG) check sim/town_governance.ail >> $(SCRATCH)/town-governance/check.log 2>&1 || { cat $(SCRATCH)/town-governance/check.log; exit 1; }
	@$(AILANG) check sim/town_governance_test.ail >> $(SCRATCH)/town-governance/check.log 2>&1 || { cat $(SCRATCH)/town-governance/check.log; exit 1; }
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry blueprintsVm --args-json 0 sim/blueprints_test.ail > $(SCRATCH)/town-governance/blueprintsVm-vm.txt
	@env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry blueprintsVm --args-json 0 sim/blueprints_test.ail > $(SCRATCH)/town-governance/blueprintsVm-interp.txt
	@cmp $(SCRATCH)/town-governance/blueprintsVm-vm.txt $(SCRATCH)/town-governance/blueprintsVm-interp.txt
	@test "$$(cat $(SCRATCH)/town-governance/blueprintsVm-vm.txt)" = blueprints-ok || { echo "town-governance-parity: FAIL blueprintsVm: $$(cat $(SCRATCH)/town-governance/blueprintsVm-vm.txt)"; exit 1; }
	@for e in townGovernanceVm townGovernanceProbe; do \
	  env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 sim/town_governance_test.ail > $(SCRATCH)/town-governance/$$e-vm.txt || { echo "town-governance-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 sim/town_governance_test.ail > $(SCRATCH)/town-governance/$$e-interp.txt || { echo "town-governance-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/town-governance/$$e-vm.txt $(SCRATCH)/town-governance/$$e-interp.txt || { echo "town-governance-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	done; \
	test "$$(cat $(SCRATCH)/town-governance/townGovernanceVm-vm.txt)" = town-governance-ok || { echo "town-governance-parity: FAIL townGovernanceVm: $$(cat $(SCRATCH)/town-governance/townGovernanceVm-vm.txt)"; exit 1; }; \
	cd sim && $(AILANG) test --strict-bytecode town_governance_test.ail > ../$(SCRATCH)/town-governance/town-governance-test.log 2>&1; rc=$$?; cd ..; test $$rc = 0 || { cat $(SCRATCH)/town-governance/town-governance-test.log; exit 1; }; \
	echo "town-governance-parity: blueprintsVm blueprints-ok; townGovernanceVm town-governance-ok; townGovernanceProbe $$(wc -c < $(SCRATCH)/town-governance/townGovernanceProbe-vm.txt | tr -d ' ') bytes identical (strict VM = interpreter)"

town-perf-test: ## Wave 8 IO1 (AC4): 30-year skip at 100 vs 1,000 vs 100,000 headcount runs in < 50 ms per skip with O(1) timing parity (median of 3 runs)
	@mkdir -p $(SCRATCH)/town-governance
	@printf '%s\n' \
	  'import statistics, subprocess, sys, time' \
	  'ailang = sys.argv[1]' \
	  'def run(entry, pop):' \
	  '    t0 = time.perf_counter()' \
	  '    out = subprocess.check_output([ailang, "run", "--quiet", "--bytecode", "--strict-bytecode", "--package-dir", "sim", "--entry", entry, "--args-json", str(pop), "sim/town_governance_test.ail"], text=True).strip()' \
	  '    return (time.perf_counter() - t0) * 1000.0, out' \
	  'run("townPerfSkip", 1000)' \
	  'per_skip = {}' \
	  'for pop in (100, 1000, 100000):' \
	  '    samples = []' \
	  '    last_out = ""' \
	  '    for _ in range(3):' \
	  '        t1, out1 = run("townPerfSkip", pop)' \
	  '        assert "ok=true" in out1, f"townPerfSkip({pop}) failed: {out1}"' \
	  '        t20, out20 = run("townPerfBatch20", pop)' \
	  '        assert f"headcount={pop}" in out20, f"townPerfBatch20({pop}) failed: {out20}"' \
	  '        samples.append(max(0.01, (t20 - t1) / 19.0))' \
	  '        last_out = out1' \
	  '    ms = statistics.median(samples)' \
	  '    per_skip[pop] = ms' \
	  '    print(f"town-perf-test: pop={pop} skip30={ms:.2f}ms (median of 3: {[round(s, 2) for s in samples]}; {last_out})")' \
	  '    assert ms < 50.0, f"AC4 FAIL: pop={pop} took {ms:.2f}ms >= 50ms"' \
	  'delta = abs(per_skip[100000] - per_skip[1000])' \
	  'print(f"town-perf-test: PASS O(1) scaling 100={per_skip[100]:.2f}ms 1k={per_skip[1000]:.2f}ms 100k={per_skip[100000]:.2f}ms (delta={delta:.2f}ms)")' \
	  'assert delta < 15.0, f"AC4 FAIL: non-O(1) scaling delta {per_skip}"' \
	  | python3 - "$(AILANG)"

town-governance-test: town-governance-parity town-perf-test ## Wave 8 IO1 full gate: strict-VM tests, VM == interpreter parity, AC2 D-11 zero mass, AC4 O(1) perf
	@mkdir -p $(SCRATCH)/town-governance
	@cd sim && $(AILANG) test --strict-bytecode blueprints_test.ail > ../$(SCRATCH)/town-governance/blueprints-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:|bytecode:' $(SCRATCH)/town-governance/blueprints-test.log; test $$rc = 0
	@cd sim && $(AILANG) test --strict-bytecode town_governance_test.ail > ../$(SCRATCH)/town-governance/town-governance-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:|bytecode:' $(SCRATCH)/town-governance/town-governance-test.log; test $$rc = 0
	@echo "town-governance-test: PASS"

strict parity: town-governance-parity
test: town-governance-test
