# W16-3 M2: real-sim Contact fixture (protocol 2.23) and the AC6b bridge suite.
# The fixture is recorded by tools/contact_reply_fixture.gd from the real SimBridge, never typed; the bridge
# test is part of `make test` (it needs Godot and the sim, so it is not in the no-Godot ci-fast tier).
.PHONY: contact-reply-fixture contact-reply-bridge-test

contact-reply-fixture: import ## W16-3 M2: record tests/fixtures/contact_reply/{sol_standby,en_route,orbital_reply}.ndjson from the real 2.23 sim (review the diff)
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) contact-reply-fixture $(SCRATCH)/contact-reply-fixture.log 300 '^contact-reply-fixture: [1-9][0-9]* files, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tools/contact_reply_fixture.gd

contact-reply-bridge-test: import ## W16-3 M2 (AC6b): production Contact forwarder + real SimBridge at 2.23, refusal matrix, dedupe, fixture determinism
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) contact-reply-bridge-test $(SCRATCH)/contact-reply-bridge.log 180 '^contact-reply-bridge: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_contact_reply_bridge.gd

test: contact-reply-bridge-test
