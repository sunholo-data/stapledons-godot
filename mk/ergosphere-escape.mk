# Wave-12 Slice A (W12-Sim): Pure AILANG "ergosphere_escape" scenario (~4.55 ly Kerr
# emergence -> single continuous C1 curved non-stop Grand Tour: Ringed Saturn -> Giant
# Jupiter -> Red Mars -> sunlit Earth 50,000 km -> zero-teleport finish_escape_prologue).

.PHONY: ergosphere-escape-parity ergosphere-escape-test

ergosphere-escape-parity: ## W12-Sim: ergosphere_escape strict-VM == interpreter parity + 2.21 NDJSON stdio session parity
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
	  '{"v":2,"type":"input","tick":1,"dtau":0,"intents":[{"k":"plan","target":{"kind":"body","id":"earth"},"cruise_phi":2.6466524123622457,"approach":{"mode":"stop","standoff_km":50000},"timing":{"boost_s":12,"cruise_s":500000,"approach_s":220000,"approach_deg":0.000325}}]}' \
	  '{"v":2,"type":"input","tick":2,"dtau":0,"intents":[{"k":"commit","plan_id":1}]}' \
	  '{"v":2,"type":"input","tick":3,"dtau":0.005,"intents":[]}' \
	  '{"v":2,"type":"input","tick":4,"dtau":0.01209892924089448,"intents":[]}' \
	  '{"v":2,"type":"input","tick":5,"dtau":0.00237026896848924,"intents":[]}' \
	  '{"v":2,"type":"input","tick":6,"dtau":0.00181255862296236,"intents":[]}' \
	  '{"v":2,"type":"input","tick":7,"dtau":0.00097599310467204,"intents":[]}' \
	  '{"v":2,"type":"input","tick":8,"dtau":0.00055771034563,"intents":[]}' \
	  '{"v":2,"type":"input","tick":9,"dtau":0,"intents":[{"k":"finish_escape_prologue"}]}' \
	  '{"v":2,"type":"input","tick":10,"dtau":0,"intents":[{"k":"plan","target":{"index":1,"id":"CNS5:3627","pos":{"x":3.094521,"y":-3.015404,"z":-0.051608}},"cruise_phi":2.6466524123622457}]}' \
	  '{"v":2,"type":"quit"}' \
	  > $(SCRATCH)/ergosphere-escape/session.input.ndjson
	@env -u AI_LIVE $(AILANG) run $(SIMFLAGS) --bytecode --strict-bytecode $(SIM) < $(SCRATCH)/ergosphere-escape/session.input.ndjson > $(SCRATCH)/ergosphere-escape/session-vm.ndjson
	@env -u AI_LIVE $(AILANG) run $(SIMFLAGS) $(SIM) < $(SCRATCH)/ergosphere-escape/session.input.ndjson > $(SCRATCH)/ergosphere-escape/session-interp.ndjson
	@cmp $(SCRATCH)/ergosphere-escape/session-vm.ndjson $(SCRATCH)/ergosphere-escape/session-interp.ndjson || { echo "ergosphere-escape-parity: FAIL 2.21 NDJSON session: strict VM != interpreter"; exit 1; }
	@printf '%s\n' \
	  'import json, math, sys' \
	  'def norm3(v): return math.sqrt(v["x"]**2 + v["y"]**2 + v["z"]**2)' \
	  'def sub3(a, b): return {"x": a["x"] - b["x"], "y": a["y"] - b["y"], "z": a["z"] - b["z"]}' \
	  'def body(ch, bid): return [b for b in ch["system"]["bodies"] if b["id"] == bid][0]' \
	  'lines = [json.loads(l) for l in open(sys.argv[1]) if l.strip()]' \
	  'assert lines[0]["proto"]["minor"] == 21, lines[0]' \
	  'ng = lines[1]["changes"]' \
	  'esc = ng["ergosphere_escape"]' \
	  'assert esc["emergence_ly"] == 4.55 and esc["rogue_mass_msun"] == 10 and esc["rogue_spin"] == 0.9, esc' \
	  'assert esc["flyby_body"] == "saturn" and esc["flyby_b_km"] == 240000, esc' \
	  'assert esc["flyby_bodies"] == ["saturn", "jupiter", "mars", "earth"], esc' \
	  'assert [l["id"] for l in esc["legs"]] == ["earth"], esc["legs"]' \
	  'p0 = ng["ship"]["pos"]' \
	  'r0 = norm3(p0)' \
	  'assert abs(r0 - 4.55) < 1e-3, r0' \
	  'assert lines[2]["refused"] == [] and lines[3]["refused"] == []' \
	  'gmid = lines[4]["changes"]["ship"]["gamma"]' \
	  'assert gmid > 50.0 and lines[4]["changes"]["ship"]["phase"] == "cruising"' \
	  'sat_ch = lines[5]["changes"]' \
	  'sat_d = norm3(body(sat_ch, "saturn")["rel_km"])' \
	  'sat_beta = sat_ch["ship"]["beta"]' \
	  'assert sat_ch["ship"]["phase"] == "approaching" and 0.0 < sat_beta < 0.12 and sat_d < 300000.0, (sat_ch["ship"], sat_d)' \
	  'jup_ch = lines[6]["changes"]' \
	  'jup_d = norm3(body(jup_ch, "jupiter")["rel_km"])' \
	  'assert jup_ch["ship"]["phase"] == "approaching" and jup_d < 350000.0, (jup_ch["ship"], jup_d)' \
	  'mar_ch = lines[7]["changes"]' \
	  'mar_d = norm3(body(mar_ch, "mars")["rel_km"])' \
	  'assert mar_ch["ship"]["phase"] == "approaching" and mar_d < 45000.0, (mar_ch["ship"], mar_d)' \
	  'sun_ch = lines[8]["changes"]' \
	  'sun_au = norm3(body(sun_ch, "sun")["rel_km"]) / 149597870.7' \
	  'assert sun_au > 0.20, sun_au' \
	  'arr_ch = lines[9]["changes"]' \
	  'assert arr_ch["journey"]["state"] == "arrived" and arr_ch["ship"]["phase"] == "at_rest"' \
	  'arr_e = body(arr_ch, "earth")' \
	  'assert arr_e["phase_deg"] < 45.0, arr_e' \
	  'ho = lines[10]["changes"]' \
	  'assert lines[10]["tick"] == 9 and lines[10]["refused"] == []' \
	  'assert ho["ship"]["phase"] == "at_rest" and ho["journey"]["state"] == "idle"' \
	  'ho_e = body(ho, "earth")' \
	  'assert norm3(sub3(ho["ship"]["pos"], arr_ch["ship"]["pos"])) == 0.0' \
	  'assert abs(ho_e["phase_deg"] - arr_e["phase_deg"]) == 0.0' \
	  'assert ho["params"]["boost_g"] == 750000 and ho["params"]["m_eff_kg"] == 1' \
	  'assert ho["ledger"]["available_kg"] == 20000 and ho["ledger"]["boost_j"] == 0 and ho["ledger"]["drag_j"] == 0' \
	  'for sec in ("system", "earth", "worlds", "evidence", "civic"):' \
	  '  assert sec in ho, f"missing {sec}"' \
	  'assert lines[11]["refused"] == [] and lines[11]["changes"]["journey"]["state"] == "planned"' \
	  'ep = ho_e["phase_deg"]' \
	  'print(f"ergosphere-escape-parity: {len(lines)} NDJSON replies byte-identical (r0={r0:.3f} ly, gamma_mid={gmid:.1f}, sat={sat_d:,.0f}km, jup={jup_d:,.0f}km, mar={mar_d:,.0f}km, sun={sun_au:.2f}AU, earth_phase={ep:.1f}deg, dpos=0.0)")' \
	  | python3 - $(SCRATCH)/ergosphere-escape/session-vm.ndjson

ergosphere-escape-test: ergosphere-escape-parity ## W12-Sim full gate: strict-bytecode unit tests + VM==interpreter parity
	@mkdir -p $(SCRATCH)/ergosphere-escape
	@cd sim && $(AILANG) test --strict-bytecode ergosphere_escape_test.ail > ../$(SCRATCH)/ergosphere-escape/unit.log 2>&1; rc=$$?; cd ..; grep -E 'tests:|bytecode:' $(SCRATCH)/ergosphere-escape/unit.log; test $$rc = 0
	@echo "ergosphere-escape-test: PASS"

strict parity: ergosphere-escape-parity
test: ergosphere-escape-test
