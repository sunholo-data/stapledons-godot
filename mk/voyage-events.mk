# Wave 9 Slice 5 (W9-5): Crusader Kings / Civ-Style General Events, Discovery Announcements,
# Living Crew-Reaction System & Validated AI-Growable Event Library.
.PHONY: voyage-events-sim-test voyage-events-ui-test voyage-events-test

voyage-events-sim-test: ## W9-5 pure AILANG check, --strict-bytecode unit tests, and strict VM == interpreter parity (voyageEventsVm)
	@mkdir -p $(SCRATCH)/voyage-events
	@$(AILANG) check sim/voyage_events.ail
	@$(AILANG) check sim/voyage_events_test.ail
	@$(AILANG) test --strict-bytecode sim/voyage_events_test.ail
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry voyageEventsVm --args-json 0 sim/voyage_events_test.ail > $(SCRATCH)/voyage-events/vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry voyageEventsVm --args-json 0 sim/voyage_events_test.ail > $(SCRATCH)/voyage-events/interp.txt
	@cmp $(SCRATCH)/voyage-events/vm.txt $(SCRATCH)/voyage-events/interp.txt || { echo "voyage-events-sim-test: FAIL strict VM != interpreter"; exit 1; }
	@grep -q '^voyage-events-ok:' $(SCRATCH)/voyage-events/vm.txt || { echo "voyage-events-sim-test: FAIL unexpected output: $$(cat $(SCRATCH)/voyage-events/vm.txt)"; exit 1; }
	@echo "voyage-events-sim-test: $$(cat $(SCRATCH)/voyage-events/vm.txt) (strict VM = interpreter)"

voyage-events-ui-test: import ## W9-5 headless Godot UI test for VoyageEventDeck, living crew portraits, Console Dispatch Ticker, and AI-growable event library
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) voyage-events-ui-test $(SCRATCH)/voyage-events-ui-test.log 120 '^voyage-events: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_voyage_events.gd

voyage-events-test: voyage-events-sim-test voyage-events-ui-test ## W9-5 full targeted gate (AILANG strict-bytecode + parity + headless Godot UI)
test: voyage-events-test

.PHONY: dispatch-fixture dispatch-ui-test dispatch-visible-run dispatch-roundtrip-test dispatch-chain-test dispatch-personas-test dispatch-capture

dispatch-fixture:
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry dispatchFixture --args-json 0 sim/protocol_civic_test.ail > $(SCRATCH)/dispatch-fixture.json
	@jq -e 'length == 4 and .[3].events.pending[0].event.template_id == "watch_debrief" and .[1].events.last_order.choice_id == "leave_diagnostics_open" and .[2].events.pending[0].event.template_id == "read_trace"' $(SCRATCH)/dispatch-fixture.json > /dev/null

dispatch-ui-test: dispatch-fixture import
	@$(SCRIPT_GATE) dispatch-flow $(SCRATCH)/dispatch-flow.log 120 '^dispatch-flow: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_dispatch_flow.gd

dispatch-visible-run: dispatch-ui-test
dispatch-roundtrip-test: protocol-221-test
dispatch-chain-test: voyage-events-sim-test dispatch-fixture
	@$(AILANG) run --quiet --package-dir sim --entry dispatchFixture --args-json 0 sim/protocol_civic_test.ail > $(SCRATCH)/dispatch-interp.json
	@cmp $(SCRATCH)/dispatch-interp.json $(SCRATCH)/dispatch-fixture.json

dispatch-personas-test:
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry dispatchMatrix --args-json 0 sim/tools/dispatch_eval.ail > $(SCRATCH)/dispatch-matrix.json
	@jq -e 'length == 56 and (group_by(.persona) | length == 7 and all(length == 8))' $(SCRATCH)/dispatch-matrix.json
	@jq -r 'group_by(.persona)[] | [.[0].persona, (group_by(.status) | map([.[0].status, length])), ([.[].orders[].pick] | group_by(.) | map([.[0], length]))] | @json' $(SCRATCH)/dispatch-matrix.json

dispatch-capture: dispatch-fixture import
	@$(SCRIPT_GATE) dispatch-capture $(SCRATCH)/dispatch-capture.log 120 '^dispatch-flow: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) $(AUDIO_OFF) --path . --script tests/test_dispatch_flow.gd -- --dispatch-capture

test: dispatch-ui-test dispatch-chain-test dispatch-personas-test

.PHONY: dispatch-sweep-test
dispatch-personas-test: dispatch-sweep-test
dispatch-sweep-test:
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry dispatchSweep --args-json 0 sim/tools/dispatch_eval.ail > $(SCRATCH)/dispatch-sweep.json
	@jq -e 'length == 448 and all(.[]; (.orders | to_entries | all(.[]; ((.key % 2 == 0) == (.value.offer == "spire_archive_crosstalk")))))' $(SCRATCH)/dispatch-sweep.json
	@jq '[.[].orders[].pick] | group_by(.) | map([.[0],length])' $(SCRATCH)/dispatch-sweep.json

.PHONY: dispatch-review-data dispatch-review dispatch-review-test
dispatch-review-data:
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry dispatchReview --args-json 0 sim/protocol_civic_test.ail > $(SCRATCH)/dispatch-review.json
	@jq -e '(.branches | length == 2) and ([.branches[].next.branches[].receipt.events.last_order.choice_id] | length == 4)' $(SCRATCH)/dispatch-review.json > /dev/null

dispatch-review: dispatch-review-data import ## Play the two-watch Spire incident locally without a save or API key
	@$(SCRIPT_GATE) dispatch-preview $(SCRATCH)/dispatch-preview.log 3600 '^dispatch-preview: 2 orders ready$$' -- $(GODOT) $(AUDIO_OFF) --path . --resolution 1280x720 -- --dispatch-review

dispatch-review-test: dispatch-review-data import
	@$(SCRIPT_GATE) dispatch-review $(SCRATCH)/dispatch-review.log 120 '^dispatch-review: 4 paths passed$$' -- $(GODOT) --headless --path . -- --dispatch-review --dispatch-check
test: dispatch-review-test

.PHONY: dispatch-review-bundle
dispatch-review-bundle: runtime
	@$(RUNTIME)/bin/ailang run --quiet --bytecode --strict-bytecode --package-dir sim --entry dispatchReview --args-json 0 sim/protocol_civic_test.ail > $(RUNTIME)/dispatch-review.json
	@jq -e '.branches | length == 2' $(RUNTIME)/dispatch-review.json > /dev/null
export-macos: dispatch-review-bundle

.PHONY: dispatch-export-smoke
dispatch-export-smoke: export-macos
	@exe=$$(defaults read "$(CURDIR)/$(APP)/Contents/Info.plist" CFBundleExecutable); \
	"$(APP)/Contents/MacOS/$$exe" --headless -- --dispatch-review --dispatch-check > $(SCRATCH)/dispatch-export.log 2>&1 && \
	grep -qx 'dispatch-review: 4 paths passed' $(SCRATCH)/dispatch-export.log && ! grep -q 'SCRIPT ERROR' $(SCRATCH)/dispatch-export.log && echo 'dispatch-export: 4 paths passed'
publish-dev: dispatch-export-smoke
