# R3-LOOP-LAB (design_docs/planned/r3/loop-lab.md §4, §7; sprint L0d, L0e, L1c): the loop lab's
# terminal client. The kernel's own gates (loop-test, loop-parity, loop-firewall,
# loop-replay-test) live in mk/loop.mk; this file holds the TUI's: play, play-replay and
# loop-tui-test. Kept in its own file so the kernel and the TUI can move in parallel.
#
#   make play DIFFICULTY=hard        canon's opening (emergence at the rogue black hole) with N = 16,000
#                                    (standard 24,000: the default; harshest 10,000); SETUP=sol the old Sol start
#   make play SEED=7 UNIVERSE=select play in this terminal (UNIVERSE: select, the default: an honest
#                                    1-in-N selected universe; pure: the first unselected draw;
#                                    dial:<preset>: a preset dial, e.g. dial:stapledon) (native: raw keys, colour; line mode
#                                    without raw keys; plain when redirected). n leaves a note,
#                                    q quits; the run goes to playtests/runs/<date>-<seed>.*
#   make play VOICES=live            the same, with live voices (the Archive: v; the crew answer
#                                    their cards) through the ai service and your keys, under a
#                                    CEILING=2.00 US$ a game; replays stay offline
#   make play-replay RUN=<file>      re-feed a run's keys and check every screen and input match
#   make loop-tui-test               the TUI's named checks, goldens and a scripted game
#
# The shell runs on the bytecode VM (--bytecode). terminal_ui's adapter keeps IO @limit budgets,
# which the VM hands to the evaluator through the bridge (package AGENT.md), so the shell is not
# --strict-bytecode; the pure modules it drives (draw, screens, tui, session) are (loop-tui-vm, per PR),
# and agree with the interpreter (loop-tui-parity, nightly: D-218).

# The pinned runtime (runtime/bin/ailang, v1.0.0) unless AILANG names another binary (the
# Makefile overrides AILANG, so its origin cannot tell): a newer ailang on PATH is not what the goldens were made with.
LOOP_TUI_AILANG := $(if $(filter ailang,$(AILANG)),$(or $(wildcard $(CURDIR)/runtime/bin/ailang),$(AILANG)),$(AILANG))
LOOP_TUI_RUN = $(LOOP_TUI_AILANG) run --quiet --bytecode --max-recursion-depth 1000000 --package-dir sim --caps IO,FS,Clock
SEED ?= 7
PACE ?= 90
MODE ?= auto
# Spike (spike/tern-surfaces): UI=tern (or MODE=tern) draws the game as Tern's own UI through the
# Tern Surface Protocol, in a Tern pane with tools/play/stapledon-tern.example feeding its input.
UI ?=
LOOP_MODE := $(if $(filter tern,$(UI)),tern,$(MODE))
PROFILE ?= default
# §1.7 (D-192, D-195): canon's opening, emergence at the rogue black hole and Earth's clock N, at
# DIFFICULTY=standard|hard|harshest (N = 24,000 | 16,000 | 10,000 Earth years; the same luck at
# each, so the default is the longest). SETUP=sol plays the start before it (the ship waits at
# Sol, Earth has 100,000 years); SETUP=test-dilemma adds the test dilemma to Sol.
# The five setup ids are canon-standard, canon-hard, canon-harshest, sol and test-dilemma.
# A replay uses its header's setup.
DIFFICULTY ?= standard
# loop-real-chart M4 (design_docs/planned/r3/loop-real-chart-exoplanets.md): the ship's star catalogue.
# reach-100pc-4 (the default): the 302,808 measured stars, radio gate, seeded thin-disc cells beyond
# 326 ly and the pinned exoplanet archive (data/planets/exoplanets.json, exoplanets-2026.11);
# embedded: the 32-star test sky. Starmap files are fetched by sha256 (make starmap-assets) if missing.
# A replay uses its header's catalogue.
STARS ?= reach-100pc-4
SETUP ?= canon-$(DIFFICULTY)
UNIVERSE ?= select
# A2 (design §6.3): VOICES=live lets the Archive and the crew answer through the ai service with
# your keys (tools/loop_voices.sh; attended, native terminal only); CEILING is the game's spend
# ceiling in US$ (OQ6). Anything else: every voice is its offline line, and nothing is sent.
VOICES ?= off
CEILING ?= 2.00
# D-193: pictures of worlds at arrival. PICTURES=cells (24-bit half-block art, any true-colour terminal;
# the default), sixel (a terminal with sixel: ttyd -t enableSixel=true, tmux passing it on) or off
# (the caption only, nothing asked or recorded). The local corpus is PICTURES_DIR (untracked; make
# pictures-assets fetches the shared one); with VOICES=live a missing picture is painted through the
# ai service under the same CEILING, at most 8 a game. View-bank M1: a key pressed while it paints
# plays on (the picture is adopted when it lands); the start of a game adopts earlier games' late
# answers (make views-adopt RUN=… for a run from before M1); a pinned picture missing from
# PICTURES_DIR (the rogue hole's, rendered once and shared) is fetched from the shared corpus first.
PICTURES ?= cells
PICTURES_DIR ?= data/raw/pictures
LOOP_PICTURES_DIR := $(if $(filter off,$(PICTURES)),,$(PICTURES_DIR))
# D-195 (loop-lab §4.3): MEDIA=osc sends each picture and sound cue to the companion page in the
# browser (tools/play/companion/, served by ttyd -I) as a private OSC sequence; inside tmux
# ($$TMUX set) it goes in tmux's passthrough wrapper (the pane needs allow-passthrough on). The
# files the page fetches are copied into MEDIA_DIR under their sha256 (make media-serve serves it
# read-only on loopback). MEDIA=off (the default): nothing is sent or recorded, and every screen is
# the same either way. A plain terminal ignores the sequences.
MEDIA ?= off
MEDIA_DIR ?= data/raw/media
LOOP_MEDIA := $(if $(filter osc,$(MEDIA)),$(if $(TMUX),osc-tmux,osc),)
LOOP_RUNS ?= playtests/runs
LOOP_TUI_FIX := tests/fixtures/loop
# The build shown in the title bar: this clone's short commit (the play clone only moves by fast-forward).
LOOP_BUILD := $(shell git rev-parse --short HEAD 2>/dev/null)

# The shell's stderr (the package's TC_MATCH_005 warning and the VM's bridge notes) goes to a
# log, so nothing lands on the alternate screen; the shell's own last line is shown after.
LOOP_TUI_QUIET = grep -v -e 'TC_MATCH_005' -e 'JNumber arm' -e 'Fix: add a .JInt' -e 'evaluator-only' -e 'bytecode: ' -e 'not yet wired' -e '^ *std/fs' -e '^ *sim/tools/loop_play'

.PHONY: play play-replay loop-tui-test loop-tui-vm loop-tui-parity loop-tui-golden loop-stars-test
play: ## R3-LOOP-LAB: play the loop lab in this terminal (SEED=7 DIFFICULTY=standard|hard|harshest SETUP=canon-standard|canon-hard|canon-harshest|sol|test-dilemma UNIVERSE=select|pure|dial:stapledon STARS=reach-100pc-4|embedded PACE=90 MODE=auto|native|line|plain|tern UI=tern PROFILE=default|lean); runs saved to playtests/runs/
	@mkdir -p $(SCRATCH); cols=$$(tput cols 2>/dev/null || echo 100); rows=$$(tput lines 2>/dev/null || echo 30); d=$$(date +%Y%m%d-%H%M%S); \
	vdir=; wrap=; \
	case "$(STARS)" in \
	  reach-100pc-4|embedded) \
	    if [ "$(STARS)" = reach-100pc-4 ] && ! sh tools/starmap_assets.sh verify >/dev/null 2>&1; then sh tools/starmap_assets.sh fetch >/dev/null 2>&1 || true; fi; \
	    if [ "$(VOICES)" = live ]; then vdir=$(LOOP_RUNS)/$$d-$(SEED).voices; wrap="env LOOP_PICTURES_DIR=$(LOOP_PICTURES_DIR) GODOT=$(GODOT) sh tools/loop_voices.sh $$vdir $(LOOP_TUI_AILANG) $(CEILING) --"; fi; \
	    if [ -n "$(LOOP_PICTURES_DIR)" ] && [ -s data/pictures/SHA256SUMS ] && ! sh tools/picture_assets.sh has-all $(LOOP_PICTURES_DIR); then CURL_MAX_TIME=30 GODOT=$(if $(filter tern,$(LOOP_MODE)),no-godot-in-tern-mode,$(GODOT)) sh tools/picture_assets.sh fetch $(LOOP_PICTURES_DIR) >/dev/null 2>&1 || true; fi; \
	    if [ -n "$(LOOP_PICTURES_DIR)" ] && [ "$(LOOP_MODE)" != tern ]; then GODOT=$(GODOT) sh tools/picture_assets.sh bake-missing $(LOOP_PICTURES_DIR) >/dev/null 2>&1 || true; fi ;; \
	esac; \
	$$wrap env -u AI_LIVE $(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":$(SEED),\"mode\":\"$(LOOP_MODE)\",\"date\":\"$$d\",\"pace\":$(PACE),\"cols\":$$cols,\"rows\":$$rows,\"out\":\"$(LOOP_RUNS)\",\"profile\":\"$(PROFILE)\",\"setup\":\"$(SETUP)\",\"universe\":\"$(UNIVERSE)\",\"build\":\"$(LOOP_BUILD)\",\"voices\":\"$$vdir\",\"ceiling\":$(CEILING),\"pictures\":\"$(LOOP_PICTURES_DIR)\",\"graphics\":\"$(PICTURES)\",\"media\":\"$(LOOP_MEDIA)\",\"mediaDir\":\"$(MEDIA_DIR)\",\"stars\":\"$(STARS)\"}" sim/tools/loop_play.ail 2> $(SCRATCH)/play-stderr.log; rc=$$?; \
	$(LOOP_TUI_QUIET) $(SCRATCH)/play-stderr.log; exit $$rc

play-replay: ## R3-LOOP-LAB: re-feed RUN=<run>.ndjson's keys through the same session; every screen (.md) and input (.ndjson) must come out identical
	@test -n "$(RUN)" || { echo "play-replay: give RUN=playtests/runs/<date>-<seed>.ndjson"; exit 2; }
	@mkdir -p $(SCRATCH); $(LOOP_TUI_RUN) --entry replay --args-json "{\"run\":\"$(RUN)\",\"profile\":\"$(PROFILE)\",\"setup\":\"$(SETUP)\"}" sim/tools/loop_play.ail > $(SCRATCH)/play-replay.log 2>&1; rc=$$?; \
	$(LOOP_TUI_QUIET) $(SCRATCH)/play-replay.log; exit $$rc

# The pure TUI modules on the strict VM: each named-check entry must print its ok word, and the demo
# entries feed the goldens (loop-tui-golden). Per PR (ci-loop through loop-tui-test).
LOOP_TUI_PARITY := loop/draw_test:drawVm:draw-ok loop/screens_test:screensVm:screens-ok loop/session_test:sessionVm:session-ok loop/draw_test:drawDemo: loop/screens_test:screensDemo: loop/session_test:sessionDemo:
loop-tui-vm: ## R3-LOOP-LAB: the TUI's pure modules (draw, screens, session) run wholly on the strict VM; each named-check entry prints its ok word
	@mkdir -p $(SCRATCH)
	@for spec in $(LOOP_TUI_PARITY); do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; want=$${rest#*:}; \
	  env -u AI_LIVE $(AILANG) run --quiet --strict-bytecode --package-dir sim --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-tui-$$e-vm.txt || { echo "loop-tui-vm: FAIL $$e (strict VM)"; exit 1; }; \
	  if [ -n "$$want" ]; then test "$$(cat $(SCRATCH)/loop-tui-$$e-vm.txt)" = "$$want" || { echo "loop-tui-vm: FAIL $$e: $$(cat $(SCRATCH)/loop-tui-$$e-vm.txt)"; exit 1; }; fi; \
	  echo "loop-tui-vm: $$e $${want:-$$(wc -c < $(SCRATCH)/loop-tui-$$e-vm.txt | tr -d ' ') bytes} (strict VM)"; \
	done

# The same entries on the interpreter, byte for byte against the strict VM's. D-218: an engine
# comparison, so nightly on play/loop-lab (.github/workflows/loop-nightly.yml on main) and in make test.
loop-tui-parity: loop-tui-vm ## R3-LOOP-LAB: the TUI's pure modules (draw, screens, session) agree with the interpreter byte for byte (nightly, D-218)
	@for spec in $(LOOP_TUI_PARITY); do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; \
	  env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-tui-$$e-interp.txt || { echo "loop-tui-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp -s $(SCRATCH)/loop-tui-$$e-vm.txt $(SCRATCH)/loop-tui-$$e-interp.txt || { echo "loop-tui-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  echo "loop-tui-parity: $$e $$(wc -c < $(SCRATCH)/loop-tui-$$e-vm.txt | tr -d ' ') bytes (strict VM = interpreter)"; \
	done
test: loop-tui-parity

# The D-68 firewall for the TUI's modules is the kernel's loop-firewall (mk/loop.mk,
# tools/loop_firewall.sh): one guard over every client, so the two lists cannot drift apart.
.PHONY: loop-tui-firewall
loop-tui-firewall: loop-firewall ## R3-LOOP-LAB AC3: the TUI's modules pass the one D-68 guard (loop-firewall)

# Line-mode goldens: every drawing helper and every screen over the fixture View.
loop-tui-golden: loop-tui-vm ## R3-LOOP-LAB: drawDemo and screensDemo equal their committed goldens (tests/fixtures/loop/*_golden.txt)
	@cmp $(SCRATCH)/loop-tui-drawDemo-vm.txt $(LOOP_TUI_FIX)/draw_golden.txt || { echo "loop-tui-golden: drawDemo differs from $(LOOP_TUI_FIX)/draw_golden.txt"; exit 1; }
	@cmp $(SCRATCH)/loop-tui-screensDemo-vm.txt $(LOOP_TUI_FIX)/screens_golden.txt || { echo "loop-tui-golden: screensDemo differs from $(LOOP_TUI_FIX)/screens_golden.txt"; exit 1; }
	@{ cat $(LOOP_TUI_FIX)/tui_golden.md; echo; } | cmp - $(SCRATCH)/loop-tui-sessionDemo-vm.txt || { echo "loop-tui-golden: the pure session on the strict VM differs from the shell's transcript $(LOOP_TUI_FIX)/tui_golden.md"; exit 1; }
	@echo "loop-tui-golden: draw and screens goldens identical; the pure session (strict VM) plays the key script to the shell's golden transcript"

# AC6: a whole game from a key script through the real shell in plain mode (no TTY), with a
# note, against the golden transcript and run file; then the run replays to the same screens;
# the note is in the run file and the transcript but not among the inputs given to step.
loop-tui-test: loop-tui-firewall loop-tui-golden ## R3-LOOP-LAB AC6: named checks on the strict VM (D-218), goldens, a scripted game in line mode against its golden transcript (with a note), and its replay
	@mkdir -p $(SCRATCH)
	@cd sim && $(LOOP_AILANG_CD) test $(LOOP_TEST_FLAGS) loop/draw_test.ail loop/screens_test.ail loop/session_test.ail > ../$(SCRATCH)/loop-tui-test.log 2>&1; rc=$$?; cd ..; grep -E 'tests:' $(SCRATCH)/loop-tui-test.log; test $$rc = 0 || { grep -B1 -A3 'expected\|✗' $(SCRATCH)/loop-tui-test.log | head -40; exit 1; }
	@out=$(SCRATCH)/loop-tui-runs; mkdir -p $$out; \
	$(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"golden\",\"pace\":0,\"cols\":100,\"rows\":30,\"out\":\"$$out\",\"profile\":\"default\",\"setup\":\"sol\",\"universe\":\"select\",\"build\":\"golden\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"embedded\"}" sim/tools/loop_play.ail < $(LOOP_TUI_FIX)/tui_script.txt > $$out/stdout.txt 2> $$out/stderr.txt || { tail -5 $$out/stderr.txt; echo "loop-tui-test: the scripted game failed"; exit 1; }; \
	cmp $$out/golden-7.md $(LOOP_TUI_FIX)/tui_golden.md || { diff $$out/golden-7.md $(LOOP_TUI_FIX)/tui_golden.md | head -20; echo "loop-tui-test: transcript differs from $(LOOP_TUI_FIX)/tui_golden.md"; exit 1; }; \
	cmp $$out/golden-7.ndjson $(LOOP_TUI_FIX)/tui_golden.ndjson || { echo "loop-tui-test: run file differs from $(LOOP_TUI_FIX)/tui_golden.ndjson"; exit 1; }; \
	grep -q '"note":' $$out/golden-7.ndjson || { echo "loop-tui-test: the note is missing from the run file"; exit 1; }; \
	grep -q '· note: ' $$out/golden-7.md || { echo "loop-tui-test: the note is missing from the transcript"; exit 1; }; \
	grep -q "THE VOYAGE IS OVER" $$out/golden-7.md || { echo "loop-tui-test: the scripted game did not reach an ending"; exit 1; }; \
	$(MAKE) --no-print-directory play-replay RUN=$$out/golden-7.ndjson || exit 1; \
	echo "loop-tui-test: two-leg scripted game to an ending = golden transcript ($$(grep -c "^## " $$out/golden-7.md) screens, a note), run file = golden, replay identical"
test: loop-tui-test
ci-loop: loop-tui-test

loop-stars-test: ## R3-LOOP-ONE-RULE-SET OR-16: make play skips asset prep and live wrapper on unknown/empty STARS and lets loop_play emit the two-name diagnostic
	@sh tools/loop_stars_test.sh $(SCRATCH) $(LOOP_TUI_AILANG)
ci-loop: loop-stars-test

# Mark, 2026-12-17 ("do you have a way to track load times?"): a played game's step times, from the
# sidecar loop_play writes beside the run (<run>.timing.ndjson); the slowest steps and each kind's.
.PHONY: play-timings
play-timings: ## the wall-clock times of a played game's steps (RUN=<run id or file>): the slowest, and by kind
	@test -n "$(RUN)" || { echo "play-timings: give RUN=<date>-<seed> (a run in playtests/runs/) or its file"; exit 2; }
	@env -u AI_LIVE $(LOOP_TUI_AILANG) run --quiet --package-dir sim --caps IO,FS --entry main --args-json "{\"run\":\"$(RUN)\"}" sim/tools/loop_timings.ail 2>/dev/null
