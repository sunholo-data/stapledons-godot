# Wave-11 Slice 1 (W11-1): Pure AILANG "ergosphere_escape" scenario (4.0 ly Kerr
# emergence -> Neptune -> Saturn -> Jupiter -> Mars -> Earth 50,000 km -> canonical
# campaign handoff via finish_escape_prologue).

.PHONY: ergosphere-escape-parity ergosphere-escape-test

ergosphere-escape-parity: ## W11-1: ergosphere_escape strict-VM == interpreter parity + 2.21 NDJSON stdio session parity
	@mkdir -p $(SCRATCH)/ergosphere-escape
	@$(AILANG) check sim/solar_departure.ail
	@$(AILANG) check sim/protocol.ail
	@$(AILANG) check sim/ergosphere_escape_test.ail
	@for e in ergosphereEscapeVm ergosphereEscapeProbe; do \
	  env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 sim/ergosphere_escape_test.ail > $(SCRATCH)/ergosphere-escape/$$e-vm.txt || { echo "ergosphere-escape-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 sim/ergosphere_escape_test.ail > $(SCRATCH)/ergosphere-escape/$$e-interp.txt || { echo "ergosphere-escape-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/ergosphere-escape/$$e-vm.txt $(SCRATCH)/ergosphere-escape/$$e-interp.txt || { echo "ergosphere-escape-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	done
	@test "$$(cat $(SCRATCH)/ergosphere-escape/ergosphereEscapeVm-vm.txt)" = ergosphere-escape-ok || { echo "ergosphere-escape-parity: FAIL ergosphereEscapeVm: $$(cat $(SCRATCH)/ergosphere-escape/ergosphereEscapeVm-vm.txt)"; exit 1; }
	@printf '%s\n' \
	  '{"v":2,"type":"hello","want":{"major":2,"minor":21}}' \
	  '{"v":2,"type":"new_game","seed":42,"scenario":"ergosphere_escape","diag":false}' \
	  '{"v":2,"type":"input","tick":1,"dtau":0,"intents":[{"k":"plan","target":{"kind":"body","id":"neptune"},"cruise_phi":2.6466524123622457,"approach":{"mode":"stop"},"timing":{"boost_s":8,"cruise_s":500000,"approach_s":8,"approach_deg":5}}]}' \
	  '{"v":2,"type":"input","tick":2,"dtau":0,"intents":[{"k":"commit","plan_id":1}]}' \
	  '{"v":2,"type":"input","tick":3,"dtau":0.005,"intents":[]}' \
	  '{"v":2,"type":"input","tick":4,"dtau":0,"intents":[{"k":"finish_escape_prologue"}]}' \
	  '{"v":2,"type":"input","tick":5,"dtau":0,"intents":[{"k":"plan","target":{"index":1,"id":"CNS5:3627","pos":{"x":3.094521,"y":-3.015404,"z":-0.051608}},"cruise_phi":2.6466524123622457}]}' \
	  '{"v":2,"type":"quit"}' \
	  > $(SCRATCH)/ergosphere-escape/session.input.ndjson
	@env -u AI_LIVE $(AILANG) run $(SIMFLAGS) --bytecode --strict-bytecode $(SIM) < $(SCRATCH)/ergosphere-escape/session.input.ndjson > $(SCRATCH)/ergosphere-escape/session-vm.ndjson
	@env -u AI_LIVE $(AILANG) run $(SIMFLAGS) $(SIM) < $(SCRATCH)/ergosphere-escape/session.input.ndjson > $(SCRATCH)/ergosphere-escape/session-interp.ndjson
	@cmp $(SCRATCH)/ergosphere-escape/session-vm.ndjson $(SCRATCH)/ergosphere-escape/session-interp.ndjson || { echo "ergosphere-escape-parity: FAIL 2.21 NDJSON session: strict VM != interpreter"; exit 1; }
	@printf '%s\n' \
	  'import json, math, sys' \
	  'lines = [json.loads(l) for l in open(sys.argv[1]) if l.strip()]' \
	  'assert lines[0]["proto"]["minor"] == 21, lines[0]' \
	  'ng = lines[1]["changes"]' \
	  'esc = ng["ergosphere_escape"]' \
	  'assert esc["emergence_ly"] == 4 and esc["rogue_mass_msun"] == 10 and esc["rogue_spin"] == 0.9, esc' \
	  'assert [l["id"] for l in esc["legs"]] == ["neptune", "saturn", "jupiter", "mars", "earth"], esc["legs"]' \
	  'p0 = ng["ship"]["pos"]' \
	  'r0 = math.sqrt(p0["x"]**2 + p0["y"]**2 + p0["z"]**2)' \
	  'assert abs(r0 - 4.0) < 1e-9, r0' \
	  'assert lines[2]["refused"] == [] and lines[3]["refused"] == []' \
	  'gmid = lines[4]["changes"]["ship"]["gamma"]' \
	  'assert gmid > 5.0 and lines[4]["changes"]["ship"]["phase"] == "cruising"' \
	  'ho = lines[5]["changes"]' \
	  'assert lines[5]["tick"] == 4 and lines[5]["refused"] == []' \
	  'assert ho["ship"]["phase"] == "at_rest" and ho["journey"]["state"] == "idle"' \
	  'assert ho["params"]["boost_g"] == 750000 and ho["params"]["m_eff_kg"] == 1' \
	  'assert ho["ledger"]["available_kg"] == 20000 and ho["ledger"]["boost_j"] == 0 and ho["ledger"]["drag_j"] == 0' \
	  'for sec in ("system", "earth", "worlds", "evidence", "civic"):' \
	  '  assert sec in ho, f"missing {sec}"' \
	  'assert lines[6]["refused"] == [] and lines[6]["changes"]["journey"]["state"] == "planned"' \
	  'print(f"ergosphere-escape-parity: {len(lines)} NDJSON replies byte-identical (r0={r0:.3f} ly, gamma_mid={gmid:.1f})")' \
	  | python3 - $(SCRATCH)/ergosphere-escape/session-vm.ndjson

ergosphere-escape-test: ergosphere-escape-parity ## W11-1 full gate: strict-bytecode unit tests + VM==interpreter parity
	@mkdir -p $(SCRATCH)/ergosphere-escape
	@cd sim && $(AILANG) test --strict-bytecode ergosphere_escape_test.ail > ../$(SCRATCH)/ergosphere-escape/unit.log 2>&1; rc=$$?; cd ..; grep -E 'tests:|bytecode:' $(SCRATCH)/ergosphere-escape/unit.log; test $$rc = 0
	@echo "ergosphere-escape-test: PASS"

strict parity: ergosphere-escape-parity
test: ergosphere-escape-test
