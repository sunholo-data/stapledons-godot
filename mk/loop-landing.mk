# R3-LOOP-LANDING-CONTACT M2/M3/M4 (design_docs/planned/r3/loop-landing-contact.md; AC4-AC7, AC12-AC13, AC17):
# m_eff floor/ceiling (HB-150, D-69, D-207), at-rest rule (D-203), altitude validation, landing ladder,
# lift-off without drive below float, D-21 landing card, resting physics (socket/wind/crush/water),
# ActEvidence v2 + reachAt + contact records, and contact_rules versioning/replay on the strict VM.

.PHONY: loop-landing-test

loop-landing-test: ## R3-LOOP-LANDING-CONTACT M2-M4: landing/contact named checks on the strict VM
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry landingVm --args-json 0 sim/loop/landing_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "landing-ok" || { echo "loop-landing-test: FAIL"; exit 1; }
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test $(LOOP_TEST_FLAGS) loop/landing_test.ail > $(abspath $(SCRATCH))/loop-landing-test.log 2>&1 || { tail -40 $(abspath $(SCRATCH))/loop-landing-test.log; echo "loop-landing-test: FAIL"; exit 1; }
	@echo "loop-landing-test: $$(grep -E 'tests:' $(SCRATCH)/loop-landing-test.log) on the $(LOOP_TEST_ENGINE)"

ci-loop: loop-landing-test
