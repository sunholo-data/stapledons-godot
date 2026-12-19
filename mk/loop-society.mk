# R3-LOOP-WORLD-MINDS WM1 (design_docs/planned/r3/loop-world-minds.md §14-§15; D-206, D-208, D-198):
# pure sim/loop/society.ail strict-VM checks. Fast local gate.

.PHONY: loop-society-test loop-society-parity

loop-society-test: ## R3-LOOP-WORLD-MINDS WM1: society.ail SD-1..SD-13b, 1-faction D-198 reduction, and Setup.societyRules checks on the strict VM
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry societyVm --args-json 0 sim/loop/society_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "society-ok" || { echo "loop-society-test: FAIL"; exit 1; }
	@echo "loop-society-test: ok (strict VM)"

loop-society-parity: ## R3-LOOP-WORLD-MINDS WM1 (AC-W8): societyVm agrees byte for byte between strict VM and interpreter
	@mkdir -p $(SCRATCH)
	@env -u AI_LIVE $(LOOP_RUN) --bytecode --strict-bytecode --entry societyVm --args-json 0 sim/loop/society_test.ail > $(SCRATCH)/loop-society-vm.txt || { echo "loop-society-parity: FAIL (strict VM)"; exit 1; }
	@env -u AI_LIVE $(LOOP_RUN) --entry societyVm --args-json 0 sim/loop/society_test.ail > $(SCRATCH)/loop-society-interp.txt || { echo "loop-society-parity: FAIL (interpreter)"; exit 1; }
	@cmp $(SCRATCH)/loop-society-vm.txt $(SCRATCH)/loop-society-interp.txt || { echo "loop-society-parity: FAIL strict VM != interpreter"; exit 1; }
	@test "$$(tail -1 $(SCRATCH)/loop-society-vm.txt)" = "society-ok" || { cat $(SCRATCH)/loop-society-vm.txt; echo "loop-society-parity: FAIL"; exit 1; }
	@echo "loop-society-parity: ok (strict VM = interpreter)"
