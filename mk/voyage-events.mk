# Wave 9 Slice 5 (W9-5): Crusader Kings / Civ-Style General Events, Discovery Announcements,
# Living Crew-Reaction System & Validated AI-Growable Event Library.
.PHONY: voyage-events-sim-test voyage-events-ui-test voyage-events-test

voyage-events-sim-test: ## W9-5 pure AILANG check, --strict-bytecode unit tests, and strict VM == interpreter parity (voyageEventsVm)
	@mkdir -p $(SCRATCH)/voyage-events
	@$(AILANG) check sim/voyage_events.ail > $(SCRATCH)/voyage-events/check.log 2>&1 || { cat $(SCRATCH)/voyage-events/check.log; exit 1; }
	@$(AILANG) check sim/voyage_events_test.ail >> $(SCRATCH)/voyage-events/check.log 2>&1 || { cat $(SCRATCH)/voyage-events/check.log; exit 1; }
	@$(AILANG) test --strict-bytecode sim/voyage_events_test.ail > $(SCRATCH)/voyage-events/test.log 2>&1 || { cat $(SCRATCH)/voyage-events/test.log; exit 1; }
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry voyageEventsVm --args-json 0 sim/voyage_events_test.ail > $(SCRATCH)/voyage-events/vm.txt
	@env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry voyageEventsVm --args-json 0 sim/voyage_events_test.ail > $(SCRATCH)/voyage-events/interp.txt
	@cmp $(SCRATCH)/voyage-events/vm.txt $(SCRATCH)/voyage-events/interp.txt || { echo "voyage-events-sim-test: FAIL strict VM != interpreter"; exit 1; }
	@grep -q '^voyage-events-ok:' $(SCRATCH)/voyage-events/vm.txt || { echo "voyage-events-sim-test: FAIL unexpected output: $$(cat $(SCRATCH)/voyage-events/vm.txt)"; exit 1; }
	@echo "voyage-events-sim-test: $$(cat $(SCRATCH)/voyage-events/vm.txt) (strict VM = interpreter)"

strict parity: voyage-events-sim-test

voyage-events-ui-test: import ## W9-5 headless Godot UI test for VoyageEventDeck, living crew portraits, Console Dispatch Ticker, and AI-growable event library
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) voyage-events-ui-test $(SCRATCH)/voyage-events-ui-test.log 120 '^voyage-events: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_voyage_events.gd

voyage-events-test: voyage-events-sim-test voyage-events-ui-test ## W9-5 full targeted gate (AILANG strict-bytecode + parity + headless Godot UI)
test: voyage-events-test
