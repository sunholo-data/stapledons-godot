# Wave 10 Slice 5 (W10-4): Generational Arc (0 -> 100 Ship Yr), Earth's 100,000-Yr
# Rogue Black Hole Fate, Spire W4 Endgame Climax (D-68 Unsealing) & Cross-Run Chronicle.
.PHONY: endgame-generations-ail-test endgame-generations-ui-test endgame-generations-test

endgame-generations-ail-test: ## Wave 10 Slice 5: pure AILANG endgame_chronicle strict-bytecode tests + VM == interpreter parity
	@mkdir -p $(SCRATCH)/endgame-generations
	@$(AILANG) check sim/endgame_chronicle.ail
	@$(AILANG) check sim/endgame_chronicle_test.ail
	@$(AILANG) test --strict-bytecode sim/endgame_chronicle_test.ail
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry endgameVm --args-json 0 sim/endgame_chronicle_test.ail > $(SCRATCH)/endgame-generations/endgameVm-vm.txt || { echo "endgame-generations-ail-test: FAIL endgameVm (strict VM)"; exit 1; }
	@env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry endgameVm --args-json 0 sim/endgame_chronicle_test.ail > $(SCRATCH)/endgame-generations/endgameVm-interp.txt || { echo "endgame-generations-ail-test: FAIL endgameVm (interpreter)"; exit 1; }
	@cmp $(SCRATCH)/endgame-generations/endgameVm-vm.txt $(SCRATCH)/endgame-generations/endgameVm-interp.txt || { echo "endgame-generations-ail-test: FAIL endgameVm: strict VM != interpreter"; exit 1; }
	@grep -q '^endgame-ok:' $(SCRATCH)/endgame-generations/endgameVm-vm.txt || { echo "endgame-generations-ail-test: FAIL endgameVm printed $$(cat $(SCRATCH)/endgame-generations/endgameVm-vm.txt)"; exit 1; }
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry sampleChronicleJson --args-json 424242 sim/endgame_chronicle_test.ail > $(SCRATCH)/endgame-generations/sample-chronicle.json || { echo "endgame-generations-ail-test: FAIL sampleChronicleJson"; exit 1; }
	@echo "endgame-generations-ail-test: $$(cat $(SCRATCH)/endgame-generations/endgameVm-vm.txt) (strict VM = interpreter)"

endgame-generations-ui-test: import ## Wave 10 Slice 5: headless Godot SpireEndgamePanel + TitleScreen Archived Chronicles test
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) endgame-generations-ui-test $(SCRATCH)/endgame-generations-ui-test.log 300 '^endgame-generations: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_endgame_generations.gd

endgame-generations-test: endgame-generations-ail-test endgame-generations-ui-test ## Wave 10 Slice 5 full headless gate (AILANG parity + Godot UI & TitleScreen drawer)
	@echo "endgame-generations-test: PASS"
