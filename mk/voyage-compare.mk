# Local, offline comparison only. The transport gate is quick. The full paired
# comparison uses both binaries, with independent caches and no GPU or network.
VOYAGE_RESULTS ?= $(SCRATCH)/voyage-rewrite/comparison
VOYAGE_REPEATS ?= 3
.PHONY: voyage-rewrite-transport voyage-rewrite-compare-test voyage-rewrite-compare voyage-rewrite-arm

voyage-rewrite-transport: import
	@$(SCRIPT_GATE) voyage-rewrite-transport $(SCRATCH)/voyage-transport.log 90 '^voyage-transport: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_voyage_transport.gd

voyage-rewrite-compare-test: import
	@$(SCRIPT_GATE) voyage-rewrite-compare-test $(SCRATCH)/voyage-compare-test.log 90 '^voyage-compare-test: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_voyage_compare.gd
	@sh tests/test_voyage_matrix.sh "$(SCRATCH)/voyage-matrix-test"

voyage-rewrite-compare: voyage-rewrite-compare-test
	@MAKE="$(MAKE)" sh tools/voyage_matrix.sh "$(VOYAGE_PREVIOUS)" "$(RUNTIME)/bin/ailang" "$(VOYAGE_RESULTS)" "$(VOYAGE_REPEATS)"

# Internal, called for each arm by voyage_matrix.sh.
voyage-rewrite-arm:
	@test -x "$(ARM_BIN)" && test -n "$(ARM_BASE)" && test -n "$(ARM_CACHE)"
	@$(SCRIPT_GATE) voyage-rewrite-arm "$(ARM_BASE).log" 1200 '^voyage-compare: 2425 ticks, 2 arrivals, 0 failures$$' -- env -u AI_LIVE AILANG_BIN="$(ARM_BIN)" AILANG_CACHE_DIR="$(ARM_CACHE)" VOYAGE_SNAPSHOT="$(ARM_SNAPSHOT)" $(GODOT) --headless --path . --script tools/voyage_compare.gd -- "$(ARM_MODE)" "$(ARM_PACE)" "$(ARM_BASE).json"

.PHONY: voyage-rewrite-boundaries
voyage-rewrite-boundaries: import
	@$(SCRIPT_GATE) voyage-rewrite-boundaries $(SCRATCH)/voyage-boundaries.log 90 '^voyage-boundaries: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_voyage_boundaries.gd

test: late-reply-test voyage-rewrite-transport voyage-rewrite-boundaries voyage-rewrite-compare-test

VOYAGE_SNAPSHOTS ?= $(VOYAGE_RESULTS)/flight.ndjson
VOYAGE_REFERENCE ?= $(VOYAGE_RESULTS)/1-1-A.json
VOYAGE_VIEW ?= decoded
VOYAGE_PACE ?= 1
VOYAGE_VIEW_ARGS ?= --headless
VOYAGE_VIEW_OUT ?= $(VOYAGE_RESULTS)/$(VOYAGE_VIEW)-$(VOYAGE_PACE)
.PHONY: voyage-rewrite-playback-test voyage-rewrite-playback voyage-rewrite-views

voyage-rewrite-playback-test: import
	@$(SCRIPT_GATE) voyage-rewrite-playback-test $(SCRATCH)/voyage-playback-test.log 90 '^voyage-playback-test: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_voyage_playback.gd
	@sh tests/test_voyage_views.sh "$(SCRATCH)/voyage-views-test"

voyage-rewrite-views: voyage-rewrite-playback-test ## Compare matched views of the recorded voyage (headless by default)
	@MAKE="$(MAKE)" sh tools/voyage_views.sh "$(VOYAGE_RESULTS)/views" "$(VOYAGE_REPEATS)" "$(VOYAGE_REFERENCE)"

# VOYAGE_VIEW=empty|minimal|decoded|raw. Set VOYAGE_VIEW_ARGS= for a native run.
voyage-rewrite-playback: voyage-rewrite-playback-test
	@$(SCRIPT_GATE) voyage-rewrite-playback "$(VOYAGE_VIEW_OUT).log" 600 '^voyage-playback: 2425 scheduled ticks, [1-9][0-9]* intervals, 0 failures$$' -- env -u AI_LIVE $(GODOT) $(AUDIO_OFF) $(VOYAGE_VIEW_ARGS) --path . --script tools/voyage_playback.gd -- "$(VOYAGE_SNAPSHOTS)" "$(VOYAGE_REFERENCE)" "$(VOYAGE_VIEW)" "$(VOYAGE_PACE)" "$(VOYAGE_VIEW_OUT).json"

test: voyage-rewrite-playback-test

VOYAGE_APP ?= build/voyage-r0/Stapledons Voyage.app
.PHONY: voyage-rewrite-review
voyage-rewrite-review: ## Test the staged R0 macOS app with a fresh profile and no external AILANG
	@sh tools/voyage_review.sh "$(VOYAGE_APP)"

.PHONY: voyage-rewrite-launch-test voyage-rewrite-pack
voyage-rewrite-launch-test:
	@mkdir -p "$(SCRATCH)"
	@sh tests/test_voyage_launch.sh "$(abspath $(SCRATCH))"

voyage-rewrite-pack: voyage-rewrite-launch-test ## Bundle the reviewed private build and local report viewer
	@sh tools/voyage_pack.sh

test: voyage-rewrite-launch-test
