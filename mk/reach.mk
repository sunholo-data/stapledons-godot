# R3-REACH (design_docs/planned/r3/reach-sprint.md): RE0 probes + RE1 326 ly Gaia Reach
# registry builder, pure queries, budgets, Godot loader/LOD tests, and preview captures.
# Headless and CPU only. Every Godot --script target runs through $(SCRIPT_GATE).
REACH_RUNS ?= 3
REACH_BIN := data/starmap/reach_100pc.bin
REACH_JSON := data/starmap/reach_100pc.json
REACH_PARITY_ROWS ?= 2500
REACH_AGREE_ROWS ?= 2000

.PHONY: reach-probe reach-probe-io reach-probe-inputs gaia-counts \
	reach-registry reach-registry-test reach-registry-parity \
	reach-test reach-agree reach-budget \
	map-registry-test map-lod-test reach-capture

reach-probe-inputs:
	@test -f data/raw/gcns.csv || sh tools/sky_assets.sh fetch inputs 'data/raw/gcns\.csv$$'
	@sh tools/sky_assets.sh verify inputs 'data/raw/gcns\.csv$$'
reach-probe: reach-probe-inputs   ## RE0a: keyed-draw rate, the one-draw gate, full population and the rare query, timed on the VM -> data/reach/probe.json
	@AILANG="$(AILANG)" python3 tools/reach_probe.py vm --runs $(REACH_RUNS) --out data/reach/probe.json
reach-probe-io: reach-probe-inputs   ## RE0b: reading a 14.5 MB float64 registry stand-in, leaf-cell star counts, the pinned Gaia counts -> data/reach/probe_io.json
	@AILANG="$(AILANG)" python3 tools/reach_probe.py io --runs $(REACH_RUNS) --out data/reach/probe_io.json
gaia-counts:   ## RE0b: re-count Gaia DR3 beyond 100 pc at the public archive (network; anonymous) -> data/reach/gaia_counts.json
	@mkdir -p data/reach $(SCRATCH) && sh tools/gaia_count.sh > $(SCRATCH)/gaia_counts.json && mv $(SCRATCH)/gaia_counts.json data/reach/gaia_counts.json

reach-registry-test: ## RE1a1: 100 pc registry builder pure checks (flags, truth exclusion, duplicate refusal, columnar bytes, leaf coords); strict VM = interpreter
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry reachRegistryVm --args-json 0 sim/tools/reach_registry_test.ail > $(SCRATCH)/reach-registry-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry reachRegistryVm --args-json 0 sim/tools/reach_registry_test.ail > $(SCRATCH)/reach-registry-interp.txt
	@cmp $(SCRATCH)/reach-registry-vm.txt $(SCRATCH)/reach-registry-interp.txt && test "$$(cat $(SCRATCH)/reach-registry-vm.txt)" = "reach-registry-ok"
	@echo "reach-registry-test: $$(cat $(SCRATCH)/reach-registry-vm.txt) (strict VM = interpreter)"

reach-registry: ## RE1a2: build the 100 pc (326 ly) columnar binary star registry + sidecar JSON from table1c.dat, gcns.csv, truth, companions, stars.json
	@test -f data/raw/table1c.dat && test -f data/raw/gcns.csv || { echo "reach-registry: FAIL missing data/raw/table1c.dat or data/raw/gcns.csv"; exit 1; }
	@$(AILANG) run --quiet --bytecode --caps IO,FS --package-dir sim --entry main \
	  --args-json '{"table1c":"data/raw/table1c.dat","gcns":"data/raw/gcns.csv","truth":"data/starmap/truth/positions.csv","companions":"data/starmap/companions/companions.csv","starsJson":"data/starmap/stars.json","outDir":"data/starmap"}' \
	  sim/tools/reach_registry.ail

reach-registry-parity: ## RE1a2: VM vs interpreter byte-identical columnar binary + sidecar on a real-data slice
	@mkdir -p $(SCRATCH)/reach-parity/vm $(SCRATCH)/reach-parity/interp
	@test -f data/raw/table1c.dat && test -f data/raw/gcns.csv || { echo "reach-registry-parity: FAIL missing data/raw inputs"; exit 1; }
	@head -n $(REACH_PARITY_ROWS) data/raw/table1c.dat > $(SCRATCH)/reach-parity/table1c.dat
	@head -n $$(( $(REACH_PARITY_ROWS) + 1 )) data/raw/gcns.csv > $(SCRATCH)/reach-parity/gcns.csv
	@$(AILANG) run --quiet --bytecode --caps IO,FS --package-dir sim --entry main \
	  --args-json '{"table1c":"$(SCRATCH)/reach-parity/table1c.dat","gcns":"$(SCRATCH)/reach-parity/gcns.csv","truth":"data/starmap/truth/positions.csv","companions":"data/starmap/companions/companions.csv","starsJson":"data/starmap/stars.json","outDir":"$(SCRATCH)/reach-parity/vm"}' \
	  sim/tools/reach_registry.ail > $(SCRATCH)/reach-parity/vm.out
	@$(AILANG) run --quiet --caps IO,FS --package-dir sim --entry main \
	  --args-json '{"table1c":"$(SCRATCH)/reach-parity/table1c.dat","gcns":"$(SCRATCH)/reach-parity/gcns.csv","truth":"data/starmap/truth/positions.csv","companions":"data/starmap/companions/companions.csv","starsJson":"data/starmap/stars.json","outDir":"$(SCRATCH)/reach-parity/interp"}' \
	  sim/tools/reach_registry.ail > $(SCRATCH)/reach-parity/interp.out
	@cmp $(SCRATCH)/reach-parity/vm/reach_100pc.bin $(SCRATCH)/reach-parity/interp/reach_100pc.bin
	@cmp $(SCRATCH)/reach-parity/vm/reach_100pc.json $(SCRATCH)/reach-parity/interp/reach_100pc.json
	@echo "reach-registry-parity: VM = interpreter byte-identical ($$(wc -c < $(SCRATCH)/reach-parity/vm/reach_100pc.bin | tr -d ' ') B, sha256=$$(shasum -a 256 $(SCRATCH)/reach-parity/vm/reach_100pc.bin | cut -c1-16))"

reach-test: ## RE1b1 (AC5): pure reach queries, leaf round-trip, truth positions <= 1e-9 ly, 326/1000/3000 ly legs, refusals; strict VM = interpreter
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry reachVm --args-json 0 sim/reach_test.ail > $(SCRATCH)/reach-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry reachVm --args-json 0 sim/reach_test.ail > $(SCRATCH)/reach-interp.txt
	@cmp $(SCRATCH)/reach-vm.txt $(SCRATCH)/reach-interp.txt && test "$$(cat $(SCRATCH)/reach-vm.txt)" = "reach-ok"
	@echo "reach-test: $$(cat $(SCRATCH)/reach-vm.txt) (strict VM = interpreter)"

reach-agree: ## RE1b2 (AC6): 168 ly radio one-draw query == filter of full systemFrom byte-for-byte across all 4 presets; VM = interpreter
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry agreeVm --args-json 0 sim/reach_test.ail > $(SCRATCH)/reach-agree-fix-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry agreeVm --args-json 0 sim/reach_test.ail > $(SCRATCH)/reach-agree-fix-interp.txt
	@cmp $(SCRATCH)/reach-agree-fix-vm.txt $(SCRATCH)/reach-agree-fix-interp.txt && test "$$(cat $(SCRATCH)/reach-agree-fix-vm.txt)" = "reach-agree-ok"
	@test -f $(REACH_BIN) && test -f $(REACH_JSON) || { echo "reach-agree: FAIL missing $(REACH_BIN) (run make reach-registry)"; exit 1; }
	@$(AILANG) run --quiet --bytecode --caps IO,FS --package-dir sim --entry agreeMain \
	  --args-json '{"bin":"$(REACH_BIN)","sidecar":"$(REACH_JSON)","starsJson":"data/starmap/stars.json","planets":"data/planets/exoplanets.json","seed":42,"limit":$(REACH_AGREE_ROWS)}' \
	  sim/reach_test.ail > $(SCRATCH)/reach-agree-real-vm.json
	@$(AILANG) run --quiet --caps IO,FS --package-dir sim --entry agreeMain \
	  --args-json '{"bin":"$(REACH_BIN)","sidecar":"$(REACH_JSON)","starsJson":"data/starmap/stars.json","planets":"data/planets/exoplanets.json","seed":42,"limit":200}' \
	  sim/reach_test.ail > $(SCRATCH)/reach-agree-real-interp.json
	@$(AILANG) run --quiet --bytecode --caps IO,FS --package-dir sim --entry agreeMain \
	  --args-json '{"bin":"$(REACH_BIN)","sidecar":"$(REACH_JSON)","starsJson":"data/starmap/stars.json","planets":"data/planets/exoplanets.json","seed":42,"limit":200}' \
	  sim/reach_test.ail > $(SCRATCH)/reach-agree-real-vm200.json
	@cmp $(SCRATCH)/reach-agree-real-vm200.json $(SCRATCH)/reach-agree-real-interp.json
	@echo "reach-agree: PASS (fixture strict VM=interp; real $(REACH_AGREE_ROWS)-star 4-preset VM + 200-star VM=interp)"
	@cat $(SCRATCH)/reach-agree-real-vm.json

reach-budget: ## RE1b3 (AC7): imaging <= 2.0 s CPU, radio 1x & 10x <= 1.0 s CPU, starById <= 20 ms on real 100 pc registry
	@test -f $(REACH_BIN) && test -f $(REACH_JSON) || { echo "reach-budget: FAIL missing $(REACH_BIN) (run make reach-registry)"; exit 1; }
	@AILANG_CMD="$(AILANG)" REACH_BIN="$(REACH_BIN)" REACH_JSON="$(REACH_JSON)" python3 -c '\
import json, os, subprocess, sys; \
ail = os.environ["AILANG_CMD"]; \
base = {"bin": os.environ["REACH_BIN"], "sidecar": os.environ["REACH_JSON"], "starsJson": "data/starmap/stars.json", "planets": "data/planets/exoplanets.json", "seed": 42}; \
run = lambda mode, k: (lambda p: (lambda out, st_ru: (json.loads(out), st_ru[2].ru_utime + st_ru[2].ru_stime) if os.waitstatus_to_exitcode(st_ru[1]) == 0 else sys.exit(f"reach-budget: FAIL {mode} k={k}: {out}"))(p.stdout.read().decode().strip(), os.wait4(p.pid, 0)))(subprocess.Popen([ail, "run", "--quiet", "--bytecode", "--caps", "IO,FS", "--package-dir", "sim", "--entry", "budgetMain", "--args-json", json.dumps({**base, "mode": mode, "k": k}), "sim/reach_test.ail"], stdout=subprocess.PIPE)); \
load1 = round(os.getloadavg()[0], 2); \
_, b_img = run("imaging", 0); o_img, t_img = run("imaging", 2); img_s = max(0.0, (t_img - b_img) / 2.0); \
_, b_rad = run("radio1x", 0); o_r1, t_r1 = run("radio1x", 3); r1_s = max(0.0, (t_r1 - b_rad) / 3.0); \
o_r10, t_r10 = run("radio10x", 3); r10_s = max(0.0, (t_r10 - b_rad) / 3.0); \
_, b_lk = run("lookup", 0); o_lk, t_lk = run("lookup", 1000); lk_ms = max(0.0, (t_lk - b_lk)); \
print("reach-budget (load1=%.2f): imaging=%.3fs (<=2.0s, %d stars), radio1x=%.3fs (<=1.0s, %d hits/pass), radio10x=%.3fs (<=1.0s, %d hits/pass), lookup=%.3fms/star (<=20ms, %d/%d)" % (load1, img_s, o_img["stars59"], r1_s, o_r1["hits"] // 3, r10_s, o_r10["hits"] // 3, lk_ms, o_lk["found"], o_lk["queries"])); \
sys.exit(0 if (img_s <= 2.0 and r1_s <= 1.0 and r10_s <= 1.0 and lk_ms <= 20.0 and o_lk["found"] == o_lk["queries"]) else 1)'

map-registry-test: import ## RE1d1: Godot ReachRegistry binary loader (row count, truth positions <= 1e-9 ly, flags, refusal on corrupt/sha mismatch, load <= 1 s)
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) map-registry-test $(SCRATCH)/map-registry-test.log 300 '^map-registry-test: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_map_registry.gd

map-lod-test: import ## RE1d2 (AC9): pure LOD rules, 10,000 random clicks cell pick == exhaustive <= 2 ms, marks never culled, search by name/id
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) map-lod-test $(SCRATCH)/map-lod-test.log 300 '^map-lod-test: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_map_lod.gd

reach-capture: import ## RE1d3: render crisp 1280x720 preview stills at 30, 100, and 326 ly + summary.json -> renders/reach_preview/
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) reach-capture $(SCRATCH)/reach-capture.log 300 '^reach-capture: [1-9][0-9]* renders written, 0 failures' -- $(GODOT) --headless --path . --script tools/reach_capture.gd
