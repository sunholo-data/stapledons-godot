# R3-LOOP-VIEW-BANK M3 (design_docs/planned/r3/loop-view-bank.md §1-§4, AC4-AC7, D-204, D-216):
# pure viewbank.ail checks on the strict bytecode VM.

.PHONY: loop-viewbank-test loop-viewbank-firewall

loop-viewbank-test: ## view-bank M3: AC4-AC7, view/master key formats, OB-218..OB-232 wrappers, D-216 1,000 km drag charged (strict VM)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry viewbankVm --args-json 0 sim/loop/viewbank_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "viewbank-ok" || { echo "loop-viewbank-test: FAIL"; exit 1; }
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test --bytecode --strict-bytecode loop/viewbank_test.ail

# Local D-68 boundary check for viewbank.ail (until integrated into tools/loop_firewall.sh).
loop-viewbank-firewall: ## view-bank M3: verify viewbank.ail obeys D-68 (no truth/state/step/actions/view/cells/history imports)
	@! grep -vE '^[[:space:]]*--' sim/loop/viewbank.ail | grep -E 'import[[:space:]]+([^[:space:](]*/)?(truth|state|step|actions|view|cells)[[:space:](]|(^|[^[:alnum:]_])[Tt]ruth[^[:alnum:]_]|stateAt|worlds/history|presetOfTruth|priorBeliefOf|priorVec|universeOf|wParams|loneHole|LoneHole|cellStarLookup|CellPool' \
	  || { echo "loop-viewbank-firewall: FAIL"; exit 1; }
	@echo "loop-viewbank-firewall: ok (sim/loop/viewbank.ail obeys D-68)"
