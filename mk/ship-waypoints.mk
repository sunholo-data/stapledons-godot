# Wave 5 Track 2: Authored Diorama Waypoint Graph & Zero-Collision Glide Engine.
.PHONY: ship-waypoints-test

ship-waypoints-test: import ## Verify Bridge & Commons waypoint graph walkability (0.25 m edge sampling, <35 m max path), station/scenic coverage, click snapping, and zero-physics glide + CaptainAnim integration
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) ship-waypoints-test $(SCRATCH)/ship-waypoints-test.log 300 '^ship-waypoints: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_ship_waypoints.gd
test: ship-waypoints-test
