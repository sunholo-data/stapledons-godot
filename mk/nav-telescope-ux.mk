# Wave 9 Slice 2 (W9-2): Interactive Sky Survey / Movable Live Telescope,
# 4-Bay Strategy Console Bar, Reason Card Burn Profiles & 1-Click Plot,
# Loading/Computing Indicators, and Biosignature Discovery Spotlight.
.PHONY: nav-telescope-ux-test
nav-telescope-ux-test: import ## Wave 9 W9-2: Telescope sky survey / movable live controls, GalaxyMap Reason Card 1-click plot, 4-bay StrategyDock, loading indicators & bio spotlight
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) nav-telescope-ux-test $(SCRATCH)/nav-telescope-ux-test.log 600 '^nav-telescope-ux: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_nav_telescope_ux.gd
test: nav-telescope-ux-test
