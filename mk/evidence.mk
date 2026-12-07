# R3-REASONS RT2a: the ship's detector and the evidence ledger (sim/data/detect.ail, sim/evidence.ail).
# Headless and pure. Uses published sunholo/observe 0.2.0 pinned in sim/ailang.toml.
EVIDENCE_RUN = $(AILANG) run --quiet --package-dir sim
.PHONY: evidence-test evidence-parity evidence-d68
evidence-test:     ## R3-REASONS AC2, AC3: records trace to a world and an instrument; false positives; D-68 groundwork; the light cone; OB thresholds and reach; RT2b beliefs (strict VM)
	@$(AILANG) test --strict-bytecode sim/evidence_test.ail
evidence-d68:      ## R3-REASONS AC4 (D-68): flipping unreachable world truth leaves the evidence wire byte-identical and no hidden field leaks (strict VM = interpreter)
	@mkdir -p $(SCRATCH)/evidence
	@env -u AI_LIVE $(EVIDENCE_RUN) --strict-bytecode --entry evidenceD68 sim/evidence_test.ail > $(SCRATCH)/evidence/d68-vm.txt || { echo "evidence-d68: FAIL (strict VM)"; exit 1; }
	@env -u AI_LIVE $(EVIDENCE_RUN) --entry evidenceD68 sim/evidence_test.ail > $(SCRATCH)/evidence/d68-interpreter.txt || { echo "evidence-d68: FAIL (interpreter)"; exit 1; }
	@cmp $(SCRATCH)/evidence/d68-vm.txt $(SCRATCH)/evidence/d68-interpreter.txt || { echo "evidence-d68: FAIL strict VM != interpreter"; exit 1; }
	@test "$$(cat $(SCRATCH)/evidence/d68-vm.txt)" = evidence-d68-ok || { echo "evidence-d68: FAIL $$(cat $(SCRATCH)/evidence/d68-vm.txt)"; exit 1; }
	@echo "evidence-d68: evidence-d68-ok (strict VM = interpreter)"
evidence-parity:   ## R3-REASONS AC9: evidenceVm and a whole ledger (ledgerVm), strict VM = interpreter byte for byte
	@mkdir -p $(SCRATCH)/evidence
	@for entry in evidenceVm ledgerVm; do \
	  env -u AI_LIVE $(EVIDENCE_RUN) --strict-bytecode --entry $$entry sim/evidence_test.ail > $(SCRATCH)/evidence/$$entry-vm.txt || { echo "evidence-parity: FAIL $$entry (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(EVIDENCE_RUN) --entry $$entry sim/evidence_test.ail > $(SCRATCH)/evidence/$$entry-interpreter.txt || { echo "evidence-parity: FAIL $$entry (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/evidence/$$entry-vm.txt $(SCRATCH)/evidence/$$entry-interpreter.txt || { echo "evidence-parity: FAIL $$entry differs"; exit 1; }; \
	  echo "evidence-parity: $$entry $$(wc -c < $(SCRATCH)/evidence/$$entry-vm.txt | tr -d ' ') bytes (strict VM = interpreter)"; done
	@test "$$(cat $(SCRATCH)/evidence/evidenceVm-vm.txt)" = evidence-ok || { echo "evidence-parity: FAIL $$(cat $(SCRATCH)/evidence/evidenceVm-vm.txt)"; exit 1; }
strict parity: evidence-parity
test: evidence-test evidence-d68
