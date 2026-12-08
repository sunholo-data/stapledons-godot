# Wave 5 Track 3: High-Stakes Strategic Decisions & Relativistic Burn-Profile Trade-Offs.
.PHONY: strategy-decisions-test strategy-decisions-parity strategy-decisions-ui-test

strategy-decisions-parity: ## Wave 5 Track 3: sim/strategy_decisions.ail runs strictly on the bytecode VM and matches interpreter byte-for-byte
	@mkdir -p $(SCRATCH)/strategy-decisions
	@$(AILANG) check sim/strategy_decisions.ail
	@$(AILANG) check sim/strategy_decisions_test.ail
	@for e in strategyDecisionsVm strategyDecisionsProbe; do \
	  $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 sim/strategy_decisions_test.ail > $(SCRATCH)/strategy-decisions/$$e-vm.txt || { echo "strategy-decisions-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 sim/strategy_decisions_test.ail > $(SCRATCH)/strategy-decisions/$$e-interp.txt || { echo "strategy-decisions-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/strategy-decisions/$$e-vm.txt $(SCRATCH)/strategy-decisions/$$e-interp.txt || { echo "strategy-decisions-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	done; \
	test "$$(cat $(SCRATCH)/strategy-decisions/strategyDecisionsVm-vm.txt)" = strategy-decisions-ok || { echo "strategy-decisions-parity: FAIL strategyDecisionsVm: $$(cat $(SCRATCH)/strategy-decisions/strategyDecisionsVm-vm.txt)"; exit 1; }; \
	echo "strategy-decisions-parity: strategyDecisionsVm strategy-decisions-ok; strategyDecisionsProbe $$(wc -c < $(SCRATCH)/strategy-decisions/strategyDecisionsProbe-vm.txt | tr -d ' ') bytes identical (strict VM = interpreter)"

strategy-decisions-ui-test: import ## Wave 5 Track 3: headless Godot UI test for BurnProfilePicker, StrategyDecisionCard, and ReasonCard backward compatibility
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) strategy-decisions-ui-test $(SCRATCH)/strategy-decisions-ui-test.log 120 '^strategy-decisions-ui: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_strategy_decisions_ui.gd

strategy-decisions-test: strategy-decisions-parity strategy-decisions-ui-test ui-theme-check ## Wave 5 Track 3 full targeted gate: AILANG check + strict VM parity + >=18 AILANG tests + headless Godot UI tests + StapledonTheme check
	@mkdir -p $(SCRATCH)
	@cd sim && $(AILANG) test strategy_decisions_test.ail > ../$(SCRATCH)/strategy-decisions-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:' $(SCRATCH)/strategy-decisions-test.log; test $$rc = 0
