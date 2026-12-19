# R3-LOOP-SEARCH H11, H12 & H15 (design_docs/planned/r3/loop-search-and-advisors.md §B5, AC-H13, AC-H14, AC-H17, AC-H19):
# pure sim/loop/interject.ail and sim/loop_bots.ail strict-VM checks and illumination sample.

.PHONY: loop-interject-test loop-interject-bots

loop-interject-test: ## R3-LOOP-SEARCH H11/H12/H15: interjections, D-113 Memory Health, smudged recalls, and advisor bots on the strict VM
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry interjectVm --args-json 0 sim/loop/interject_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "interject-ok" || { echo "loop-interject-test: FAIL"; exit 1; }
	@echo "loop-interject-test: ok (strict VM)"

loop-interject-bots: ## R3-LOOP-SEARCH H15: print sample MAP-Elites illumination output for FollowTrusted, FollowAnalyst, IgnoreCounsel
	@$(LOOP_RUN) --bytecode --strict-bytecode --entry botIlluminationDemo --args-json 0 sim/loop/interject_test.ail
