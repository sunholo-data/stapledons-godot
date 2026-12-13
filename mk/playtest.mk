# W16-2 M3: the playtest exporter suite and the Studio pull helper (tools/pull_playtest_log.sh).
# Both gates are headless. They are part of `make test`, not of the no-Godot `ci-fast`.
.PHONY: playtest-exporter-test pull-playtest-log-test pull-playtest-log
test: playtest-exporter-test pull-playtest-log-test
playtest-exporter-test: import ## W16-2 M1/M2: F9 exporter, secret guard, uploader (fake CLI only)
	@$(SCRIPT_GATE) playtest-exporter-test $(SCRATCH)/playtest-exporter-test.log 180 '^playtest-exporter: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_playtest_exporter.gd
pull-playtest-log-test: ## W16-2 M3: pull helper against a fake gcloud (no network, no real CLI)
	@sh tests/test_pull_playtest_log.sh
pull-playtest-log: ## Studio only: pull the latest playtest bundle to .godot/tmp/playtest-latest (guarded; never a test dependency)
	@sh tools/pull_playtest_log.sh
