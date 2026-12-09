# Wave 8 Slice 2 (R3-INNER-OUTER-PLAY IO2 + IO5):
# Track K Orbital Contact, Two-Way Earth R&D Beam (OQ2), Galactic Network Perturbation,
# and Gate 7 Galaxy-Wide Peace-Dividend Illumination (`AC5`).

INNER_OUTER_JSON := data/lab/inner_outer_runs.json
INNER_OUTER_MD := data/lab/inner_outer_report.md

.PHONY: inner-outer-illumination-test inner-outer-parity inner-outer-gen inner-outer-report-check

inner-outer-parity: ## Wave 8 Slice 2: contact_network & inner_outer_runner strict-VM == interpreter parity + D-11 zero-mass + D-68 policy firewall audit
	@mkdir -p $(SCRATCH)/contact-network
	@$(AILANG) check sim/contact_network.ail
	@$(AILANG) check sim/contact_network_test.ail
	@$(AILANG) check sim/inner_outer_runner.ail
	@$(AILANG) check sim/inner_outer_runner_test.ail
	@$(AILANG) check sim/tools/inner_outer_eval.ail
	@for spec in 'sim/contact_network_test.ail:contactNetworkVm:contact-network-ok' 'sim/inner_outer_runner_test.ail:innerOuterVm:inner-outer-ok'; do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; prefix=$${rest#*:}; \
	  env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 $$f > $(SCRATCH)/contact-network/$$e-vm.txt || { echo "inner-outer-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 $$f > $(SCRATCH)/contact-network/$$e-interp.txt || { echo "inner-outer-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/contact-network/$$e-vm.txt $(SCRATCH)/contact-network/$$e-interp.txt || { echo "inner-outer-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  grep -q "^$$prefix" $(SCRATCH)/contact-network/$$e-vm.txt || { echo "inner-outer-parity: FAIL $$e printed $$(cat $(SCRATCH)/contact-network/$$e-vm.txt)"; exit 1; }; \
	  echo "inner-outer-parity: $$e $$(cat $(SCRATCH)/contact-network/$$e-vm.txt) (strict VM = interpreter)"; \
	done
	@# D-68 Policy Information Firewall audit on Section 1 of sim/inner_outer_runner.ail (+ negative-control mutant)
	@pat='\.history|\bstateAt\b|\bPlanetState\b|\bCampaignWorld\b|\bSelectedUniverse\b|\bdrawIndexN\b|\bexpectedOneInN\b|\bluckOver|\bAlienValueProfile\b'; \
	  sec1=$$(sed -n '/Section 1:/,/Section 2:/p' sim/inner_outer_runner.ail | awk '!/^[[:space:]]*--/'); \
	  if printf '%s\n' "$$sec1" | grep -En "$$pat"; then echo "inner-outer-parity: FAIL D-68 policy firewall violation in sim/inner_outer_runner.ail Section 1"; exit 1; fi; \
	  printf 'pure func badContactPolicy(w: CampaignWorld, p: AlienValueProfile) -> PlanetState = stateAt(w.history, p.expansionDrive)\n' > $(SCRATCH)/contact-network/mutant-io.ail; \
	  awk '!/^[[:space:]]*--/' $(SCRATCH)/contact-network/mutant-io.ail | grep -Eq "$$pat" || { echo "inner-outer-parity: FAIL negative-control mutant was not caught"; exit 1; }; \
	  echo "inner-outer-parity: D-68 policy firewall PASS (0 hidden-truth references in Section 1; negative-control mutant caught)"

inner-outer-gen: ## Wave 8 Slice 2: regenerate data/lab/inner_outer_runs.json & data/lab/inner_outer_report.md
	@mkdir -p data/lab $(SCRATCH)/contact-network
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO,FS --package-dir sim --entry generateReport --args-json '{"jsonOut":"$(INNER_OUTER_JSON)","mdOut":"$(INNER_OUTER_MD)"}' sim/tools/inner_outer_eval.ail

inner-outer-report-check: ## Wave 8 Slice 2: verify committed Gate 7 AC5 Peace-Dividend & Curriculum Illumination artifacts
	@test -s $(INNER_OUTER_JSON) && test -s $(INNER_OUTER_MD) || { echo "inner-outer-report-check: FAIL missing committed artifacts (run make inner-outer-gen)"; exit 1; }
	@jq -e '.format == "stapledon-inner-outer-w8-1" and .d11_zero_mass_verified == true and .max_external_mass_kg == 0 and .d153_ledger_valid == true and .total_physics_violations == 0 and .total_soft_locks == 0 and .gdom_passed == true and .map_elites_illuminated_cells >= 4 and .peace_dividend_pairs_won == .paired_comparisons and .summary.select_peaceful.total_political_murders == 0 and .summary.select_peaceful.total_rogue_broadcasts == 0 and .summary.select_peaceful.total_mutiny_coups == 0 and .summary.select_fractured.total_political_murders > 0 and .summary.select_fractured.total_rogue_broadcasts > 0 and .summary.select_fractured.total_sabotage_events > 0 and .summary.select_fractured.total_mutiny_coups > 0 and .summary.select_peaceful.mean_earth_salvation_readiness > .summary.select_fractured.mean_earth_salvation_readiness and .summary.select_peaceful.total_leagues > .summary.select_fractured.total_leagues and (.summary.select_fractured.total_wars_triggered + .summary.select_fractured.total_induced_ecocides + .summary.select_fractured.total_hostile_expansions) > (.summary.select_peaceful.total_wars_triggered + .summary.select_peaceful.total_induced_ecocides + .summary.select_peaceful.total_hostile_expansions)' $(INNER_OUTER_JSON) > /dev/null || { echo "inner-outer-report-check: FAIL JSON schema or Gate 7 AC5 invariants"; exit 1; }
	@grep -q "Paired-Seed Peace Dividend" $(INNER_OUTER_MD) && grep -q "MAP-Elites" $(INNER_OUTER_MD) && grep -q "D-11" $(INNER_OUTER_MD) || { echo "inner-outer-report-check: FAIL missing required sections in markdown report"; exit 1; }
	@echo "inner-outer-report-check: PASS ($(INNER_OUTER_JSON) + $(INNER_OUTER_MD) verified)"

inner-outer-illumination-test: inner-outer-parity inner-outer-report-check ## Wave 8 Slice 2 full headless gate (AC1, AC2, AC5)
	@$(AILANG) test --strict-bytecode sim/contact_network_test.ail sim/inner_outer_runner_test.ail
	@echo "inner-outer-illumination-test: PASS"
