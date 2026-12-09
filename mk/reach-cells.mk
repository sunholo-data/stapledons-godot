# R3-REACH RE2 (1,000 ly) & RE3 (3,000 ly): 40 ly deterministic thin-disc cell
# generator (sim/cells.ail), VM/interpreter parity, and far-field 3,000 ly map LOD.
# Headless and CPU only. Every Godot --script target runs through $(SCRIPT_GATE).

.PHONY: reach-cells-test reach-cells-vm reach-cells-map-test

reach-cells-vm: ## RE2/RE3: 40 ly two-layer Poisson cell generator, inner cut <= 326.156 ly, thinning equivalence, disc density, D-68 IDs (strict VM = interpreter)
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry cellsVm --args-json 0 sim/cells_test.ail > $(SCRATCH)/reach-cells-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry cellsVm --args-json 0 sim/cells_test.ail > $(SCRATCH)/reach-cells-interp.txt
	@cmp $(SCRATCH)/reach-cells-vm.txt $(SCRATCH)/reach-cells-interp.txt && test "$$(cat $(SCRATCH)/reach-cells-vm.txt)" = "cells-ok"
	@echo "reach-cells-vm: $$(cat $(SCRATCH)/reach-cells-vm.txt) (strict VM = interpreter)"

reach-cells-map-test: import ## RE2/RE3: headless FarFieldMapLod & GalaxyMap 3,000 ly zoom, rings, doom horizon, haze ramp, and synthesised provenance tests
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) reach-cells-map-test $(SCRATCH)/reach-cells-map-test.log 300 '^reach-cells-test: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_reach_cells.gd

reach-cells-test: reach-cells-vm reach-cells-map-test ## RE2/RE3: full cell generator + far-field 3,000 ly map test gate
	@echo "reach-cells-test: PASS"
