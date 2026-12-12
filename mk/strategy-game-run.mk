# Wave 6 SD4: Real Godot Headless Autonomous Strategy Bot, Think-Aloud Persona Diaries,
# Design Critic Synthesis, and Tailscale Run Explorer (AC8).

BOT_RUN_OUT := $(SCRATCH)/strategy-game-bot-test
STRATEGY_RUNS_DATA := data/lab/think_aloud_runs.json
STRATEGY_RUNS_VIEWER_DIR := tools/strategy_runs_viewer

.PHONY: strategy-game-run strategy-runs-viewer-check

strategy-runs-viewer-check: ## Verify data/lab/think_aloud_runs.json schema and strictly relative URLs in tools/strategy_runs_viewer/
	@test -f $(STRATEGY_RUNS_DATA) || { echo "strategy-runs-viewer-check: FAIL missing $(STRATEGY_RUNS_DATA)"; exit 1; }
	@jq -e '.format == "stapledon-think-aloud-runs-1" and (.runs | length) == 4 and ([.runs[] | ((.legs | length) >= 3 and .firewall_audit.hidden_truth_reads == 0 and .session_ends_with_quit == true)] | all) and (.design_critic.executive_summary | length) > 40' $(STRATEGY_RUNS_DATA) > /dev/null || { echo "strategy-runs-viewer-check: FAIL invalid $(STRATEGY_RUNS_DATA) schema"; exit 1; }
	@test -f $(STRATEGY_RUNS_VIEWER_DIR)/index.html && test -f $(STRATEGY_RUNS_VIEWER_DIR)/style.css && test -f $(STRATEGY_RUNS_VIEWER_DIR)/app.js || { echo "strategy-runs-viewer-check: FAIL missing viewer files"; exit 1; }
	@if grep -nE '(href|src)=["'\'']/|fetch\(["'\'']/|url\(["'\'']?/|https?://(localhost|127\.0\.0\.1)' $(STRATEGY_RUNS_VIEWER_DIR)/index.html $(STRATEGY_RUNS_VIEWER_DIR)/style.css $(STRATEGY_RUNS_VIEWER_DIR)/app.js; then \
	  echo "strategy-runs-viewer-check: FAIL absolute / or localhost URL found in $(STRATEGY_RUNS_VIEWER_DIR)/"; exit 1; \
	fi
	@echo "strategy-runs-viewer-check: ok (4 persona runs valid, 0 hidden-truth reads, 0 absolute/localhost URLs)"

strategy-game-run: import strategy-runs-viewer-check ## AC8: run 3-leg headless Godot autonomous bot via StrategyDock + SimBridge and verify VM replay via replay.py
	@mkdir -p $(BOT_RUN_OUT) $(SCRATCH)/bot-replay
	@$(SCRIPT_GATE) strategy-game-run $(SCRATCH)/strategy-game-run.log 600 '^strategy-game-bot-test: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_strategy_game_bot.gd -- --out=$(BOT_RUN_OUT)
	@set -e; \
	  arch=$$(uname -m); case "$$arch" in aarch64) arch=arm64;; amd64) arch=x86_64;; esac; \
	  reach_flag=; set -- --caps IO --entry main; \
	  if test -f data/starmap/reach_100pc.bin && test -f data/starmap/reach_100pc.json; then \
	    reach_flag=--with-reach; set -- --caps IO,FS --entry mainReach --args-json '{"bin":"data/starmap/reach_100pc.bin","sidecar":"data/starmap/reach_100pc.json","starsJson":"data/starmap/stars.json"}'; \
	  fi; \
	  $(AILANG) run --quiet --bytecode --package-dir sim "$$@" sim/ship.ail < $(BOT_RUN_OUT)/session.ndjson > $(BOT_RUN_OUT)/vm_check.ndjson; \
	  live_last=$$(jq -r '.final_state_line' $(BOT_RUN_OUT)/live_replay_check.json); \
	  vm_last=$$(tail -n 1 $(BOT_RUN_OUT)/vm_check.ndjson); \
	  test -n "$$live_last" && test "$$live_last" = "$$vm_last" || { echo "strategy-game-run: FAIL live SimBridge final state != standalone VM replay"; exit 1; }; \
	  sha=$$(shasum -a 256 $(BOT_RUN_OUT)/vm_check.ndjson | awk '{print $$1}'); \
	  echo "$$sha  session.state.ndjson" > $(BOT_RUN_OUT)/session.state.$${arch}.sha256; \
	  AILANG=$(AILANG) python3 tools/replay.py --sim-only --vm-only $$reach_flag --scratch $(SCRATCH)/bot-replay --session $(BOT_RUN_OUT)/session.ndjson; \
	  echo "strategy-game-run: PASS (3-leg StrategyDock+SimBridge bot, 0 hidden-truth reads, live==VM replay sha256=$$sha)"
