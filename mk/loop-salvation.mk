# R3-LOOP-SALVATION-BILLIARDS SB0 (design_docs/planned/r3/loop-salvation-billiards.md §7):
# pure sim/loop/salvation.ail strict-VM checks against tools/salvation_ref.py.

.PHONY: loop-salvation-test

loop-salvation-test: ## R3-LOOP-SALVATION-BILLIARDS SB0: SB-1..SB-16, SB-21, LC-1 & integer milli-AU checks on the strict VM
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry salvationVm --args-json 0 sim/loop/salvation_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "salvation-ok" || { echo "loop-salvation-test: FAIL"; exit 1; }
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test $(LOOP_TEST_FLAGS) loop/salvation_test.ail > $(abspath $(SCRATCH))/loop-salvation-test.log 2>&1 || { tail -40 $(abspath $(SCRATCH))/loop-salvation-test.log; echo "loop-salvation-test: FAIL"; exit 1; }
	@echo "loop-salvation-test: $$(grep -E 'tests:' $(SCRATCH)/loop-salvation-test.log) on the $(LOOP_TEST_ENGINE)"

ci-loop: loop-salvation-test
