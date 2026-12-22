# R3-LOOP-WORLD-MINDS WM1-WM6 (design_docs/planned/r3/loop-world-minds.md §14-§15; D-206, D-208, D-198, D-220):
# pure sim/loop/society.ail, sim/loop/world_web.ail & sim/loop/cohorts.ail strict-VM checks. Fast local gate.

.PHONY: loop-society-test loop-society-parity loop-society-probe

loop-society-test: ## R3-LOOP-WORLD-MINDS WM1-WM6: society.ail (WM1-WM4), world_web.ail (WM5), and cohorts.ail (WM6) checks on the strict VM
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry societyVm --args-json 0 sim/loop/society_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "society-ok" || { echo "loop-society-test: FAIL (societyVm)"; exit 1; }
	@wout=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry worldWebVm --args-json 0 sim/loop/world_web_test.ail); \
	  echo "$$wout"; \
	  test "$$(echo "$$wout" | tail -1)" = "world-web-ok" || { echo "loop-society-test: FAIL (worldWebVm)"; exit 1; }
	@cout=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry cohortsVm --args-json 0 sim/loop/cohorts_test.ail); \
	  echo "$$cout"; \
	  test "$$(echo "$$cout" | tail -1)" = "cohorts-ok" || { echo "loop-society-test: FAIL (cohortsVm)"; exit 1; }
	@echo "loop-society-test: ok (strict VM)"

loop-society-parity: ## R3-LOOP-WORLD-MINDS WM1-WM6 (AC-W8): societyVm, worldWebVm and cohortsVm agree byte for byte between strict VM and interpreter
	@mkdir -p $(SCRATCH)
	@env -u AI_LIVE $(LOOP_RUN) --bytecode --strict-bytecode --entry societyVm --args-json 0 sim/loop/society_test.ail > $(SCRATCH)/loop-society-vm.txt || { echo "loop-society-parity: FAIL (society strict VM)"; exit 1; }
	@env -u AI_LIVE $(LOOP_RUN) --entry societyVm --args-json 0 sim/loop/society_test.ail > $(SCRATCH)/loop-society-interp.txt || { echo "loop-society-parity: FAIL (society interpreter)"; exit 1; }
	@cmp $(SCRATCH)/loop-society-vm.txt $(SCRATCH)/loop-society-interp.txt || { echo "loop-society-parity: FAIL society strict VM != interpreter"; exit 1; }
	@test "$$(tail -1 $(SCRATCH)/loop-society-vm.txt)" = "society-ok" || { cat $(SCRATCH)/loop-society-vm.txt; echo "loop-society-parity: FAIL (society)"; exit 1; }
	@env -u AI_LIVE $(LOOP_RUN) --bytecode --strict-bytecode --entry worldWebVm --args-json 0 sim/loop/world_web_test.ail > $(SCRATCH)/loop-world-web-vm.txt || { echo "loop-society-parity: FAIL (world_web strict VM)"; exit 1; }
	@env -u AI_LIVE $(LOOP_RUN) --entry worldWebVm --args-json 0 sim/loop/world_web_test.ail > $(SCRATCH)/loop-world-web-interp.txt || { echo "loop-society-parity: FAIL (world_web interpreter)"; exit 1; }
	@cmp $(SCRATCH)/loop-world-web-vm.txt $(SCRATCH)/loop-world-web-interp.txt || { echo "loop-society-parity: FAIL world_web strict VM != interpreter"; exit 1; }
	@test "$$(tail -1 $(SCRATCH)/loop-world-web-vm.txt)" = "world-web-ok" || { cat $(SCRATCH)/loop-world-web-vm.txt; echo "loop-society-parity: FAIL (world_web)"; exit 1; }
	@env -u AI_LIVE $(LOOP_RUN) --bytecode --strict-bytecode --entry cohortsVm --args-json 0 sim/loop/cohorts_test.ail > $(SCRATCH)/loop-cohorts-vm.txt || { echo "loop-society-parity: FAIL (cohorts strict VM)"; exit 1; }
	@env -u AI_LIVE $(LOOP_RUN) --entry cohortsVm --args-json 0 sim/loop/cohorts_test.ail > $(SCRATCH)/loop-cohorts-interp.txt || { echo "loop-society-parity: FAIL (cohorts interpreter)"; exit 1; }
	@cmp $(SCRATCH)/loop-cohorts-vm.txt $(SCRATCH)/loop-cohorts-interp.txt || { echo "loop-society-parity: FAIL cohorts strict VM != interpreter"; exit 1; }
	@test "$$(tail -1 $(SCRATCH)/loop-cohorts-vm.txt)" = "cohorts-ok" || { cat $(SCRATCH)/loop-cohorts-vm.txt; echo "loop-society-parity: FAIL (cohorts)"; exit 1; }
	@echo "loop-society-parity: ok (strict VM = interpreter)"

loop-society-probe: ## R3-LOOP-WORLD-MINDS WM2 (AC-W13, SD-16): cap-saturating cost probe verifying C1-C4 on the strict VM
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry societyProbeVm --args-json 0 sim/loop/society_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "probe-ok" || { echo "loop-society-probe: FAIL"; exit 1; }
	@echo "loop-society-probe: ok (strict VM)"
