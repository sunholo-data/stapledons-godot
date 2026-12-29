# Wave 8 Slice 3 (IO4) + Wave 9 Slice 4 (W9-4): In-Engine 3D Godot Interior <-> Exterior UI headless gates.
.PHONY: inner-outer-ui-test arrival-illustration-test
arrival-illustration-test: import ## Receiver and inspector illustration requests, fallback and stale responses
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) $@ $(SCRATCH)/$@.log 180 '^arrival-illustration: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_arrival_illustration.gd
inner-outer-ui-test: arrival-illustration-test
inner-outer-ui-test: import ## Wave 8 IO4 + Wave 9 W9-4: Telescope sky survey -> 3D chart handoff, 3-step Commons Town Cards, Situation-Assignment Crew Decisions, Context-Aware Contact Console, D-11 firewall, StrategyDock [G]/[X], and TitleScreen cosmos-rule selector
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) inner-outer-ui-test $(SCRATCH)/inner-outer-ui-test.log 600 '^inner-outer-ui: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_inner_outer_ui.gd
	@$(SCRIPT_GATE) town-crew-contact-ux $(SCRATCH)/town-crew-contact-ux.log 600 '^town-crew-contact-ux: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_town_crew_contact_ux.gd
test: inner-outer-ui-test
