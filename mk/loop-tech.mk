# R3-LOOP-TECH T1 / T2 / T2s (design_docs/planned/r3/loop-tech.md; D-197, D-198, D-21, D-68):
# pure sim/loop/tech.ail & sim/loop/tech_screens.ail strict-VM checks. Fast local gate.

.PHONY: loop-tech-test

loop-tech-test: ## R3-LOOP-TECH T1/T2/T2s: BEAM-1..11, TECH-1..15, SUP-1..5, delivery, shared gap, D-68 hiding, 48-160 col screen checks on the strict VM
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry techVm --args-json 0 sim/loop/tech_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "tech-ok" || { echo "loop-tech-test: FAIL"; exit 1; }
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test $(LOOP_TEST_FLAGS) loop/tech_test.ail > $(abspath $(SCRATCH))/loop-tech-test.log 2>&1 || { tail -40 $(abspath $(SCRATCH))/loop-tech-test.log; echo "loop-tech-test: FAIL"; exit 1; }
	@echo "loop-tech-test: $$(grep -E 'tests:' $(SCRATCH)/loop-tech-test.log) on the $(LOOP_TEST_ENGINE)"

ci-loop: loop-tech-test
