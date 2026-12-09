# Wave 9 Slice 3 (W9-3): Canonical Ergosphere Emergence Intro, Diegetic Spire-Guided
# Onboarding, and Persistent Top-Center Voyage Directive Compass.
.PHONY: spire-prologue-ail-test spire-prologue-ui-test spire-prologue-test

spire-prologue-ail-test: ## Wave 9 Slice 3: pure AILANG prologue_tutorial strict-bytecode tests + VM == interpreter parity
	@mkdir -p $(SCRATCH)/spire-prologue
	@$(AILANG) check sim/prologue_tutorial.ail
	@$(AILANG) check sim/prologue_tutorial_test.ail
	@$(AILANG) test --strict-bytecode sim/prologue_tutorial_test.ail
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry prologueVm --args-json 0 sim/prologue_tutorial_test.ail > $(SCRATCH)/spire-prologue/prologueVm-vm.txt || { echo "spire-prologue-ail-test: FAIL prologueVm (strict VM)"; exit 1; }
	@env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry prologueVm --args-json 0 sim/prologue_tutorial_test.ail > $(SCRATCH)/spire-prologue/prologueVm-interp.txt || { echo "spire-prologue-ail-test: FAIL prologueVm (interpreter)"; exit 1; }
	@cmp $(SCRATCH)/spire-prologue/prologueVm-vm.txt $(SCRATCH)/spire-prologue/prologueVm-interp.txt || { echo "spire-prologue-ail-test: FAIL prologueVm: strict VM != interpreter"; exit 1; }
	@grep -q '^prologue-ok:' $(SCRATCH)/spire-prologue/prologueVm-vm.txt || { echo "spire-prologue-ail-test: FAIL prologueVm printed $$(cat $(SCRATCH)/spire-prologue/prologueVm-vm.txt)"; exit 1; }
	@echo "spire-prologue-ail-test: $$(cat $(SCRATCH)/spire-prologue/prologueVm-vm.txt) (strict VM = interpreter)"

spire-prologue-ui-test: import ## Wave 9 Slice 3: headless Godot 6-stage Spire Emergence Intro + Compass + TitleScreen toggle test
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) spire-prologue-ui-test $(SCRATCH)/spire-prologue-ui-test.log 300 '^spire-prologue: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_spire_prologue.gd

spire-prologue-test: spire-prologue-ail-test spire-prologue-ui-test ## Wave 9 Slice 3 full headless gate (AILANG parity + Godot 6-stage UI)
	@echo "spire-prologue-test: PASS"
