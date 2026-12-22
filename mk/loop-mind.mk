# R3-LOOP-ALIEN-TEMPERAMENT AM0/AM1/AM2 (design_docs/planned/r3/loop-alien-temperament.md §7.1, §10):
# Python oracle, pure sim/loop/mind.ail + truth-side sim/loop/mind_truth.ail checks on the strict VM.

.PHONY: loop-mind-test

loop-mind-test: ## R3-LOOP-ALIEN-TEMPERAMENT AM0-AM2: AT oracle, strict-VM mind_test, and bit-for-bit oracle parity
	@mkdir -p $(SCRATCH)
	@python3 tools/alien_temperament_oracle.py --check
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry mindVm --args-json 0 sim/loop/mind_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "mind-ok" || { echo "loop-mind-test: FAIL (mindVm)"; exit 1; }
	@$(LOOP_RUN) --bytecode --strict-bytecode --entry mindOracleDump --args-json 0 sim/loop/mind_test.ail > $(SCRATCH)/loop-mind-dump.txt
	@python3 tools/alien_temperament_oracle.py --verify-sim $(SCRATCH)/loop-mind-dump.txt
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test --bytecode --strict-bytecode loop/mind_test.ail
	@echo "loop-mind-test: ok (strict VM = Python oracle)"
