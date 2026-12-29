# Wave-10 Slice 4 (W10-3): Full Live Sidecar Unification — Protocol 2.21 (CIVIC_MINOR = 21).

.PHONY: protocol-221-parity protocol-221-test

protocol-221-parity: ## W10-3: protocol_civic strict-VM == interpreter parity + full 2.21 NDJSON stdio session parity
	@mkdir -p $(SCRATCH)/protocol-221
	@$(AILANG) check sim/protocol_civic.ail
	@$(AILANG) check sim/protocol_civic_test.ail
	@for e in protocolCivicVm protocolCivicProbe; do \
	  env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 sim/protocol_civic_test.ail > $(SCRATCH)/protocol-221/$$e-vm.txt || { echo "protocol-221-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 sim/protocol_civic_test.ail > $(SCRATCH)/protocol-221/$$e-interp.txt || { echo "protocol-221-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/protocol-221/$$e-vm.txt $(SCRATCH)/protocol-221/$$e-interp.txt || { echo "protocol-221-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	done
	@test "$$(cat $(SCRATCH)/protocol-221/protocolCivicVm-vm.txt)" = protocol-civic-ok || { echo "protocol-221-parity: FAIL protocolCivicVm: $$(cat $(SCRATCH)/protocol-221/protocolCivicVm-vm.txt)"; exit 1; }
	@printf '%s\n' \
	  '{"v":2,"type":"hello","want":{"major":2,"minor":21}}' \
	  '{"v":2,"type":"new_game","seed":42,"scenario":"sol","diag":false}' \
	  '{"v":2,"type":"input","tick":1,"dtau":0,"intents":[{"k":"civic_curriculum","primary":"xenolinguistics_philosophy"},{"k":"civic_fabricate","blueprint_id":"bp_lincos_correlator"},{"k":"civic_beam_earth","payload_id":"alien_gr_science"},{"k":"civic_contact_action","host_id":"tau_ceti","action":"decode","arg":"deep"},{"k":"civic_contact_action","host_id":"tau_ceti","action":"stance","arg":"share_map"}]}' \
	  '{"v":2,"type":"input","tick":2,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":3,"dtau":0,"intents":[{"k":"civic_event_choice","event_id":"ev_disc_1","choice_id":"commission_immediately"}]}' \
	  '{"v":2,"type":"input","tick":4,"dtau":0,"intents":[{"k":"civic_birth_policy","policy":"conserve"},{"k":"civic_beds","food":85,"oxygen":10,"medicine":0,"memorial":5},{"k":"civic_contact_action","host_id":"tau_ceti","action":"stance","arg":"silent"}]}' \
	  '{"v":2,"type":"input","tick":5,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":6,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":7,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":8,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":9,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":10,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":11,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":12,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":13,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":14,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":15,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"input","tick":16,"dtau":1.0,"intents":[]}' \
	  '{"v":2,"type":"quit"}' \
	  > $(SCRATCH)/protocol-221/session.input.ndjson
	@env -u AI_LIVE $(AILANG) run $(SIMFLAGS) --bytecode --strict-bytecode $(SIM) < $(SCRATCH)/protocol-221/session.input.ndjson > $(SCRATCH)/protocol-221/session-vm.ndjson
	@env -u AI_LIVE $(AILANG) run $(SIMFLAGS) $(SIM) < $(SCRATCH)/protocol-221/session.input.ndjson > $(SCRATCH)/protocol-221/session-interp.ndjson
	@cmp $(SCRATCH)/protocol-221/session-vm.ndjson $(SCRATCH)/protocol-221/session-interp.ndjson || { echo "protocol-221-parity: FAIL 2.21 NDJSON session: strict VM != interpreter"; exit 1; }
	@printf '%s\n' \
	  'import json, sys' \
	  'lines = [json.loads(l) for l in open(sys.argv[1]) if l.strip()]' \
	  'assert lines[0]["proto"]["minor"] == 21, lines[0]' \
	  'assert lines[1]["changes"]["civic"]["town"]["total_headcount"] == 1000' \
	  'assert lines[2]["refused"] == [] and lines[2]["changes"]["civic"]["town"]["primary_curriculum"] == "xenolinguistics_philosophy"' \
	  'assert "bp_lincos_correlator" in lines[3]["changes"]["civic"]["town"]["blueprints"]["fabricated"]' \
	  'assert lines[3]["changes"]["civic"]["contact"]["sol_beams_delivered"] == 1' \
	  'assert lines[4]["refused"] == [], lines[4]' \
	  'civics = [ln["changes"]["civic"] for ln in lines if "changes" in ln and "civic" in ln["changes"]]' \
	  'assert civics, "no civic sections emitted"' \
	  'final_civic = civics[-1]' \
	  'd = final_civic["town"]["total_defiance_acts"]' \
	  'r = final_civic["town"]["total_rogue_broadcasts"]' \
	  'assert d > 0 and r > 0, final_civic["town"]' \
	  'assert final_civic["contact"]["external_mass_transferred_kg"] == 0.0' \
	  'print(f"protocol-221-parity: 2.21 NDJSON session {len(lines)} replies byte-identical (defiance={d}, rogue={r})")' \
	  | python3 - $(SCRATCH)/protocol-221/session-vm.ndjson

protocol-221-test: protocol-221-parity ## W10-3 full gate: strict-bytecode unit tests, 2.21 VM==interpreter NDJSON parity, live SimBridge Godot test
	@mkdir -p $(SCRATCH)/protocol-221
	@cd sim && $(AILANG) test --strict-bytecode protocol_civic_test.ail > ../$(SCRATCH)/protocol-221/civic-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:|bytecode:' $(SCRATCH)/protocol-221/civic-test.log; test $$rc = 0
	@$(SCRIPT_GATE) protocol-221-test $(SCRATCH)/protocol-221/godot-test.log 600 '^protocol-221: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_protocol_221.gd
	@echo "protocol-221-test: PASS"

strict parity: protocol-221-parity
test: protocol-221-test

# Recorded with main's simulation at b96de298, before 2.23 changed the Spire card. The captain takes
# the old third choice (joint_archive_review) and flies on. One SHA-256 per reply line; a failure names the line.
.PHONY: protocol-221-frozen
ci-fast test protocol-221-test: protocol-221-frozen
protocol-221-frozen: ## A recorded 2.21 voyage still replays to the same bytes, line by line
	@mkdir -p $(SCRATCH)/protocol-221
	@grep -q '"joint_archive_review"' tests/fixtures/protocol_221_spire.input.ndjson
	@env -u AI_LIVE $(AILANG) run $(SIMFLAGS) --bytecode --strict-bytecode $(SIM) < tests/fixtures/protocol_221_spire.input.ndjson > $(SCRATCH)/protocol-221/spire.ndjson
	@while IFS= read -r l; do printf '%s\n' "$$l" | shasum -a 256 | cut -d' ' -f1; done < $(SCRATCH)/protocol-221/spire.ndjson > $(SCRATCH)/protocol-221/spire.sha256
	@diff tests/fixtures/protocol_221_spire.sha256 $(SCRATCH)/protocol-221/spire.sha256 > $(SCRATCH)/protocol-221/spire.diff || { echo "protocol-221-frozen: FAIL, first changed reply line:"; head -1 $(SCRATCH)/protocol-221/spire.diff; exit 1; }
	@echo "protocol-221-frozen: $$(wc -l < tests/fixtures/protocol_221_spire.sha256 | tr -d ' ') replies byte-identical to the recording"
