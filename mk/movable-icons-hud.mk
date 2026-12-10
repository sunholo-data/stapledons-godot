# Wave 10 Slice 6 (W10-UX): Draggable & Minimizable Non-Obscuring Windows,
# Icon-First 4-Bay StrategyDock & Hover Popups, CK3/Civ ResourceTopBar,
# Choice-First GalaxyMap, and Top-Right "AI live" -> Speak to the Spire.
.PHONY: movable-icons-hud-test
movable-icons-hud-test: import ## Wave 10 W10-UX: MovableHudWindow, ConsoleIcons + HoverPopup, ResourceTopBar, choice-first GalaxyMap & Spire AI badge
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) movable-icons-hud-test $(SCRATCH)/movable-icons-hud-test.log 600 '^movable-icons-hud: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_movable_icons_hud.gd
test: movable-icons-hud-test
