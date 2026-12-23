# Wave 9 Slice 5 (W9-5): Crusader Kings / Civ-Style General Events, Discovery Announcements,
# Living Crew-Reaction System & Validated AI-Growable Event Library.
.PHONY: voyage-events-sim-test voyage-events-ui-test voyage-events-test

voyage-events-sim-test: ## W9-5 + W16-4 pure AILANG check, --strict-bytecode unit tests, strict VM == interpreter parity (voyageEventsVm), and 172-event library validation
	@mkdir -p $(SCRATCH)/voyage-events
	@$(AILANG) check sim/voyage_events.ail
	@$(AILANG) check sim/voyage_events_test.ail
	@env -u AI_LIVE $(AILANG) test --strict-bytecode sim/voyage_events_test.ail
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry voyageEventsVm --args-json 0 sim/voyage_events_test.ail > $(SCRATCH)/voyage-events/vm.txt
	@env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry voyageEventsVm --args-json 0 sim/voyage_events_test.ail > $(SCRATCH)/voyage-events/interp.txt
	@cmp $(SCRATCH)/voyage-events/vm.txt $(SCRATCH)/voyage-events/interp.txt || { echo "voyage-events-sim-test: FAIL strict VM != interpreter"; exit 1; }
	@grep -q '^voyage-events-ok:' $(SCRATCH)/voyage-events/vm.txt || { echo "voyage-events-sim-test: FAIL unexpected output: $$(cat $(SCRATCH)/voyage-events/vm.txt)"; exit 1; }
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --package-dir ai --caps IO,FS --entry validate --args-json '{"library":"data/ai/event_library.json","min_events":172}' ai/tools/event_library_expand.ail > $(SCRATCH)/voyage-events/evlib-vm.txt
	@env -u AI_LIVE $(AILANG) run --quiet --package-dir ai --caps IO,FS --entry validate --args-json '{"library":"data/ai/event_library.json","min_events":172}' ai/tools/event_library_expand.ail > $(SCRATCH)/voyage-events/evlib-interp.txt
	@cmp $(SCRATCH)/voyage-events/evlib-vm.txt $(SCRATCH)/voyage-events/evlib-interp.txt || { echo "voyage-events-sim-test: FAIL event_library VM != interpreter"; exit 1; }
	@grep -q '^event-library: ok ' $(SCRATCH)/voyage-events/evlib-vm.txt || { cat $(SCRATCH)/voyage-events/evlib-vm.txt; exit 1; }
	@echo "voyage-events-sim-test: $$(cat $(SCRATCH)/voyage-events/vm.txt) · $$(cat $(SCRATCH)/voyage-events/evlib-vm.txt) (strict VM = interpreter)"

voyage-events-ui-test: import ## W9-5 headless Godot UI test for VoyageEventDeck, living crew portraits, Console Dispatch Ticker, and AI-growable event library
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) voyage-events-ui-test $(SCRATCH)/voyage-events-ui-test.log 120 '^voyage-events: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_voyage_events.gd

voyage-events-test: voyage-events-sim-test voyage-events-ui-test ## W9-5 full targeted gate (AILANG strict-bytecode + parity + headless Godot UI)
strict parity: voyage-events-sim-test
test: voyage-events-test
