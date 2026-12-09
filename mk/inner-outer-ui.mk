# Wave 8 Slice 3 (IO4): In-Engine 3D Godot Interior <-> Exterior UI headless gate.
.PHONY: inner-outer-ui-test
inner-outer-ui-test: import ## Wave 8 IO4 AC6+AC7: Telescope sky survey -> 3D chart handoff, Commons Town Council, 5-pane Contact Console, D-11 firewall, StrategyDock [G]/[X], and TitleScreen cosmos-rule selector
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) inner-outer-ui-test $(SCRATCH)/inner-outer-ui-test.log 600 '^inner-outer-ui: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_inner_outer_ui.gd
test: inner-outer-ui-test
