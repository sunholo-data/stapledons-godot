# R2-KERR: Spinning Kerr black holes (K1.2 precision boundary-fixed lens table,
# K1.3 float64 CPU mirror, deterministic CPU visual preview renders).
# Uses standalone AILANG package tools/kerr_table/ pinning sunholo/relativity 0.14.0
# until sunholo/observe 0.2.1 bumps its transitive relativity pin from 0.12.0 to 0.14.0.

.PHONY: kerr-table-test kerr-physics-test kerr-preview-capture

kerr-table-test: ## R2-KERR K1.2: type-check, strict-bytecode tests, and strict-VM == interpreter parity for boundary-fixed Kerr lens tables over sunholo/relativity 0.14.0
	@mkdir -p $(SCRATCH)/kerr-table
	$(AILANG) check --package tools/kerr_table
	cd tools/kerr_table && $(AILANG) test --strict-bytecode kerr_table_test.ail
	$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir tools/kerr_table --entry kerrParityProbe --args-json 16 tools/kerr_table/kerr_table_test.ail > $(SCRATCH)/kerr-table/vm.txt
	$(AILANG) run --quiet --package-dir tools/kerr_table --entry kerrParityProbe --args-json 16 tools/kerr_table/kerr_table_test.ail > $(SCRATCH)/kerr-table/interp.txt
	cmp $(SCRATCH)/kerr-table/vm.txt $(SCRATCH)/kerr-table/interp.txt
	@cat $(SCRATCH)/kerr-table/vm.txt
	@echo "kerr-table-test: ok (strict VM == interpreter, <1.2e-4 rad, 0 false captures)"

kerr-physics-test: ## R2-KERR K1.3: float64 CPU mirror (physics/kerr.gd) vs RK-1..RK-18, RK-Q1, V33 frame, DI-10 Weyl tides, near-critical probes & K1.2 lens tables
	@$(SCRIPT_GATE) kerr-physics-test $(SCRATCH)/kerr-physics-test.log 300 '^kerr-physics: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_kerr_physics.gd

kerr-preview-capture: ## R2-KERR visual preview: deterministic CPU 1280x720 PNG renders + JSON accuracy/preflight table -> renders/kerr_preview/
	@$(SCRIPT_GATE) kerr-preview-capture $(SCRATCH)/kerr-preview-capture.log 600 '^kerr-preview-capture: 7 frames, 0 failures$$' -- $(GODOT) --headless --path . --script tools/kerr_preview_capture.gd
