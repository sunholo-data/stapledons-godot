.PHONY: voyage-rewrite-trace
# The headless gate checks instrumentation and artifacts. Use -- --voyage-trace in
# a normal app launch to measure the real, attended, native session.
voyage-rewrite-trace: import
	@mkdir -p $(SCRATCH)/voyage-trace-test
	@$(SCRIPT_GATE) voyage-rewrite-trace $(SCRATCH)/voyage-trace-test/test.log 120 '^voyage-trace: [1-9][0-9]* passed, 0 failures$$' -- HOME="$(abspath $(SCRATCH)/voyage-trace-test)" $(GODOT) --headless --path . --log-file $(SCRATCH)/voyage-trace-test/engine.log --script tests/test_voyage_trace.gd -- --voyage-trace
	@grep '^voyage-trace-overhead: ' $(SCRATCH)/voyage-trace-test/test.log
test: voyage-rewrite-trace
