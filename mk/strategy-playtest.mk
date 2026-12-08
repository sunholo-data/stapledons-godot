# Wave 5 Track 4: "150-Year Campaign in 3 Minutes" Strategy Playtest Workbench.
# Real AILANG relativistic & world-belief pack generator + Tailscale-ready browser deck.

STRATEGY_PLAYTEST_PACK := data/lab/strategy_playtest_pack.json
STRATEGY_PLAYTEST_SEED ?= 42
STRATEGY_WORKBENCH_DIR := tools/strategy_workbench

.PHONY: strategy-playtest-gen strategy-playtest-check strategy-playtest-parity

strategy-playtest-gen: ## Generate data/lab/strategy_playtest_pack.json deterministically via AILANG strict VM
	@mkdir -p data/lab $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --caps IO --package-dir sim --entry main --args-json $(STRATEGY_PLAYTEST_SEED) sim/tools/strategy_playtest.ail > $(SCRATCH)/strategy_playtest_pack.json.tmp
	@test -s $(SCRATCH)/strategy_playtest_pack.json.tmp || { echo "strategy-playtest-gen: FAIL empty pack"; exit 1; }
	@jq -e '.format == "stapledon-strategy-playtest-pack-1" and (.stars | length) >= 24 and (.presets | length) == 4 and (.burn_profiles | length) == 3 and (.dilemmas | length) == 12' $(SCRATCH)/strategy_playtest_pack.json.tmp > /dev/null || { echo "strategy-playtest-gen: FAIL invalid JSON schema"; exit 1; }
	@mv $(SCRATCH)/strategy_playtest_pack.json.tmp $(STRATEGY_PLAYTEST_PACK)
	@echo "strategy-playtest-gen: wrote $(STRATEGY_PLAYTEST_PACK) ($$(wc -c < $(STRATEGY_PLAYTEST_PACK) | tr -d ' ') bytes, sha256 $$(shasum -a 256 $(STRATEGY_PLAYTEST_PACK) | cut -d' ' -f1))"

strategy-playtest-parity: ## Verify sim/tools/strategy_playtest*.ail runs wholly on strict VM and matches interpreter byte for byte
	@mkdir -p $(SCRATCH)/strategy-playtest
	@for e in playtestVm playtestProbe; do \
	  $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 sim/tools/strategy_playtest_test.ail > $(SCRATCH)/strategy-playtest/$$e-vm.txt || { echo "strategy-playtest-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 sim/tools/strategy_playtest_test.ail > $(SCRATCH)/strategy-playtest/$$e-interp.txt || { echo "strategy-playtest-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/strategy-playtest/$$e-vm.txt $(SCRATCH)/strategy-playtest/$$e-interp.txt || { echo "strategy-playtest-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	done
	@test "$$(cat $(SCRATCH)/strategy-playtest/playtestVm-vm.txt)" = "strategy-playtest-ok" || { echo "strategy-playtest-parity: FAIL playtestVm: $$(cat $(SCRATCH)/strategy-playtest/playtestVm-vm.txt)"; exit 1; }
	@$(AILANG) run --quiet --bytecode --strict-bytecode --caps IO --package-dir sim --entry main --args-json $(STRATEGY_PLAYTEST_SEED) sim/tools/strategy_playtest.ail > $(SCRATCH)/strategy-playtest/pack-vm.json
	@$(AILANG) run --quiet --caps IO --package-dir sim --entry main --args-json $(STRATEGY_PLAYTEST_SEED) sim/tools/strategy_playtest.ail > $(SCRATCH)/strategy-playtest/pack-interp.json
	@cmp $(SCRATCH)/strategy-playtest/pack-vm.json $(SCRATCH)/strategy-playtest/pack-interp.json || { echo "strategy-playtest-parity: FAIL pack VM != interpreter"; exit 1; }
	@cmp $(SCRATCH)/strategy-playtest/pack-vm.json $(STRATEGY_PLAYTEST_PACK) || { echo "strategy-playtest-parity: FAIL $(STRATEGY_PLAYTEST_PACK) out of date (run make strategy-playtest-gen)"; exit 1; }
	@echo "strategy-playtest-parity: ok ($$(cat $(SCRATCH)/strategy-playtest/playtestProbe-vm.txt); strict VM == interpreter == committed pack)"

strategy-playtest-check: strategy-playtest-parity ## Run AILANG unit tests, pack schema checks, and Tailscale relative-URL guard for tools/strategy_workbench/
	@mkdir -p $(SCRATCH)/strategy-playtest
	@cd sim && $(AILANG) test tools/strategy_playtest_test.ail > ../$(SCRATCH)/strategy-playtest/test.log 2>&1; rc=$$?; cd ..; grep -E '(tests:|FAIL|PASS|passed|failed)' $(SCRATCH)/strategy-playtest/test.log || true; test $$rc = 0 || { cat $(SCRATCH)/strategy-playtest/test.log; exit 1; }
	@jq -e '.format == "stapledon-strategy-playtest-pack-1" and (.stars | length) >= 24 and (.presets | length) == 4 and (.burn_profiles | length) == 3 and (.dilemmas | length) == 12 and ([.burn_profiles[].flight_table[] | (.earth_years > .ship_years and .ship_years > 0 and .mass_kg > 0)] | all)' $(STRATEGY_PLAYTEST_PACK) > /dev/null || { echo "strategy-playtest-check: FAIL pack schema or relativistic positivity"; exit 1; }
	@test -f $(STRATEGY_WORKBENCH_DIR)/index.html && test -f $(STRATEGY_WORKBENCH_DIR)/style.css && test -f $(STRATEGY_WORKBENCH_DIR)/app.js || { echo "strategy-playtest-check: FAIL missing workbench files"; exit 1; }
	@if grep -nE '(href|src)=["'\'']/|fetch\(["'\'']/|url\(["'\'']?/|https?://(localhost|127\.0\.0\.1)' $(STRATEGY_WORKBENCH_DIR)/index.html $(STRATEGY_WORKBENCH_DIR)/style.css $(STRATEGY_WORKBENCH_DIR)/app.js; then \
	  echo "strategy-playtest-check: FAIL absolute / or localhost URL found in $(STRATEGY_WORKBENCH_DIR)/ (violates Tailscale relative-URL rule)"; exit 1; \
	fi
	@echo "strategy-playtest-check: ok (AILANG tests passed, VM == interpreter == pack, schema valid, 0 absolute/localhost URLs)"
