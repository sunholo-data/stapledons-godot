# UL2 Physics-Derived Long-Range Sensing: Signature Ladder, D-153 (3) Provenance & D-68 Light-Cone Cues.
# Headless and pure. Uses sunholo/observe@0.2.2 + sunholo/worlds@0.3.1 pinned in sim/ailang.toml.
SIGNATURE_LADDER_RUN = $(AILANG) run --quiet --package-dir sim
.PHONY: signature-ladder-test signature-ladder-parity

signature-ladder-test: signature-ladder-parity ## UL2: SI dwell/beacon/mid-IR reach budgets, Remnant persistence, D-68 firewall, light-cone causality (strict VM)
	@$(AILANG) test --strict-bytecode sim/signature_ladder_test.ail

signature-ladder-parity: ## UL2: signatureLadderVm and signatureLadderProbe byte-identical on strict VM and interpreter
	@mkdir -p $(SCRATCH)/signature-ladder
	@for entry in signatureLadderVm signatureLadderProbe; do \
	  env -u AI_LIVE $(SIGNATURE_LADDER_RUN) --bytecode --strict-bytecode --entry $$entry sim/signature_ladder_test.ail > $(SCRATCH)/signature-ladder/$$entry-vm.txt || { echo "signature-ladder-parity: FAIL $$entry (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(SIGNATURE_LADDER_RUN) --entry $$entry sim/signature_ladder_test.ail > $(SCRATCH)/signature-ladder/$$entry-interpreter.txt || { echo "signature-ladder-parity: FAIL $$entry (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/signature-ladder/$$entry-vm.txt $(SCRATCH)/signature-ladder/$$entry-interpreter.txt || { echo "signature-ladder-parity: FAIL $$entry differs"; exit 1; }; \
	  echo "signature-ladder-parity: $$entry $$(wc -c < $(SCRATCH)/signature-ladder/$$entry-vm.txt | tr -d ' ') bytes (strict VM = interpreter)"; done
	@test "$$(cat $(SCRATCH)/signature-ladder/signatureLadderVm-vm.txt)" = signature-ladder-ok || { echo "signature-ladder-parity: FAIL $$(cat $(SCRATCH)/signature-ladder/signatureLadderVm-vm.txt)"; exit 1; }

strict parity: signature-ladder-parity
test: signature-ladder-test
