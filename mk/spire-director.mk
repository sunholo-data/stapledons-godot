# Wave 6 SD2 + diegetic SD3 cues: Pure AILANG Spire-Coupled AI Event Director, "director" AI purpose,
# and diegetic Spire resonance coupling on ArchivePresenceView.
.PHONY: orchestrator-replay-test spire-director-ui-test spire-director-test

orchestrator-replay-test: ## Wave 6 SD2 (AC1/AC5): strict-bytecode + VM == interpreter parity over 12-beat seeded campaign + unit tests for orchestrator, ai, and prompt
	@mkdir -p $(SCRATCH)/spire-director
	@$(AILANG) check sim/orchestrator.ail
	@$(AILANG) check sim/orchestrator_test.ail
	@$(AILANG) check sim/ai.ail
	@$(AILANG) check sim/ai_test.ail
	@$(AILANG) check ai/prompt.ail
	@$(AILANG) check ai/prompt_test.ail
	@for e in orchestratorVm orchestratorCampaignVm; do \
	  $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 sim/orchestrator_test.ail > $(SCRATCH)/spire-director/$$e-vm.txt || { echo "orchestrator-replay-test: FAIL $$e (strict VM)"; exit 1; }; \
	  $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 sim/orchestrator_test.ail > $(SCRATCH)/spire-director/$$e-interp.txt || { echo "orchestrator-replay-test: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/spire-director/$$e-vm.txt $(SCRATCH)/spire-director/$$e-interp.txt || { echo "orchestrator-replay-test: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	done; \
	test "$$(cat $(SCRATCH)/spire-director/orchestratorVm-vm.txt)" = orchestrator-ok || { echo "orchestrator-replay-test: FAIL orchestratorVm: $$(cat $(SCRATCH)/spire-director/orchestratorVm-vm.txt)"; exit 1; }; \
	echo "orchestrator-replay-test: orchestratorVm orchestrator-ok; orchestratorCampaignVm $$(wc -l < $(SCRATCH)/spire-director/orchestratorCampaignVm-vm.txt | tr -d ' ') beats / $$(wc -c < $(SCRATCH)/spire-director/orchestratorCampaignVm-vm.txt | tr -d ' ') bytes identical (strict VM = interpreter)"
	@cd sim && $(AILANG) test orchestrator_test.ail ai_test.ail > ../$(SCRATCH)/spire-director/sim-tests.log 2>&1; rc=$$?; cd ..; grep -E 'tests:|passed|failed' $(SCRATCH)/spire-director/sim-tests.log | tail -5; test $$rc = 0
	@cd ai && $(AILANG) test prompt_test.ail > ../$(SCRATCH)/spire-director/ai-prompt-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:|passed|failed' $(SCRATCH)/spire-director/ai-prompt-test.log | tail -5; test $$rc = 0

spire-director-ui-test: import ## Wave 6 SD3 (AC6/AC7): headless Godot UI test for SpireResonanceCue, ArchivePresenceView, and non-blocking StrategyDock
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) spire-director-ui-test $(SCRATCH)/spire-director-ui-test.log 120 '^spire-director-ui: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_spire_director_ui.gd

spire-director-test: orchestrator-replay-test spire-director-ui-test archive-npc-ui-test ui-theme-check in-world-voice-check uid-guard script-gate-lint ## Wave 6 SD2+SD3 full targeted gate
