# Wave 5 Track 1: Strategy-First Mouse & Hotkey Command Dock.
.PHONY: strategy-dock-test
strategy-dock-test: import
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) strategy-dock-test $(SCRATCH)/strategy-dock-test.log 600 '^strategy-dock: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_strategy_dock.gd
test: strategy-dock-test
