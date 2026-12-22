# W2 (D-235, LL-25): One World Card (Model & True views carousel, live SVG evidence panel,
# Orbit always pictured, and Tern Voyage view SVG) strict-VM checks.

.PHONY: loop-world-card-test

loop-world-card-test: ## W2: world_card, world_card_svg, picture Model/Sol/visited-layer helpers & D-68 twin-truth firewall (strict VM)
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry worldCardVm --args-json 0 sim/loop/world_card_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "world-card-ok" || { echo "loop-world-card-test: FAIL"; exit 1; }
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test --bytecode --strict-bytecode loop/world_card_test.ail
