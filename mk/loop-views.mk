# R3-LOOP-VIEW-BANK M1 (design_docs/planned/r3/loop-view-bank.md §0): the paint protocol. A paint
# never blocks play or swallows a key, a late answer is adopted at the tick it lands, every `none`
# records why, and a paid picture left orphaned in a run's voices cache is adopted into the corpus.

.PHONY: views-adopt loop-views-test loop-views-smoke

views-adopt: ## view-bank M1: adopt RUN=<run>.ndjson's answered world pictures (its .voices cache) that PICTURES_DIR lacks, with their key, conditions, prompt sha256 and cost; then bake them
	@test -n "$(RUN)" || { echo "views-adopt: give RUN=<run>.ndjson (its <run>.voices holds the answers)"; exit 2; }
	@mkdir -p $(SCRATCH); env -u AI_LIVE $(LOOP_TUI_RUN) --entry adopt --args-json '{"run":"$(RUN)","pictures":"$(PICTURES_DIR)"}' sim/tools/loop_play.ail 2> $(SCRATCH)/views-adopt.log; rc=$$?; \
	$(LOOP_TUI_QUIET) $(SCRATCH)/views-adopt.log; \
	GODOT=$(GODOT) sh tools/picture_assets.sh bake-missing $(PICTURES_DIR) >/dev/null 2>&1 || true; exit $$rc

# AC9 and the plain-mode half of AC8 (stub answers, never live; AI_LIVE dropped; nothing reaches
# the network). Each case gets a fresh directory under SCRATCH.
#   adoptOrphan  the Lalande 21185 case (run 20261216-105052-7, key b85af35c…, request 1000002, from
#                before requests carried their conditions; the 620 KB JPEG is swapped for the 140-byte
#                pictures fixture, its answer's sha256 with it): views-adopt replays the run to find the
#                conditions, adds the key, its canonical text (which hashes to the key), the prompt's
#                sha256 and the cost to local.ndjson, and the blob; a second run adopts nothing new.
#   adoptAtStart a game's start adopts an earlier game's answered request that carries its conditions
#                (plain mode, no service), and names the views-adopt command for one that does not (its
#                key altered so that no replay could place it).
#   lateAdopt    the native half (a key pressed while painting reaches the game; the late answer is
#                adopted and replays): tools/loop_views_smoke.sh in tmux, skipped without tmux.
LOOP_VIEWS_FIX := tests/fixtures/loop/views
LOOP_VIEWS_RUN := 20261216-105052-7
LOOP_VIEWS_KEY := b85af35cf9987b5b2cd46ddeb0fa96ce0345487d1355ea9c09be8cab1d757d67
LOOP_VIEWS_SHA := 8976b7f3272ddb0aefac9ed00c3012ac0a79c5c75d4fe3e11429e19bbb04c731
loop-views-test: ## view-bank M1: an orphaned paid picture is adopted with its provenance (the Lalande case); a game's start adopts earlier answers; a key pressed while painting reaches the game and the late answer is adopted (tmux)
	@mkdir -p $(SCRATCH); d=$$(mktemp -d $(abspath $(SCRATCH))/loop-views.XXXXXX); \
	mkdir -p $$d/orphan/runs $$d/orphan/pics; cp -R $(LOOP_VIEWS_FIX)/. $$d/orphan/runs/; \
	$(MAKE) --no-print-directory views-adopt RUN=$$d/orphan/runs/$(LOOP_VIEWS_RUN).ndjson PICTURES_DIR=$$d/orphan/pics GODOT=/nonexistent > $$d/orphan/adopt.txt 2>&1 || { cat $$d/orphan/adopt.txt; echo "loop-views-test: FAIL adoptOrphan: views-adopt failed"; exit 1; }; \
	l=$$(cat $$d/orphan/pics/local.ndjson); \
	echo "$$l" | grep -q '"key":"$(LOOP_VIEWS_KEY)","canonical":"world-picture/3|' || { echo "$$l"; echo "loop-views-test: FAIL adoptOrphan: no index line for the key with its conditions"; exit 1; }; \
	c=$$(echo "$$l" | sed -n 's/.*"canonical":"\([^"]*\)".*/\1/p'); test "$$(printf '%s' "$$c" | shasum -a 256 | cut -c1-64)" = $(LOOP_VIEWS_KEY) || { echo "loop-views-test: FAIL adoptOrphan: the conditions do not hash to the key"; exit 1; }; \
	echo "$$l" | grep -q '"sha256":"$(LOOP_VIEWS_SHA)","ext":"png","model":"gemini-nano-banana-3","seed":7,"prompt_sha256":"[0-9a-f]\{64\}","usd":0.039,"generated":true,"source":"adopted","run":"$(LOOP_VIEWS_RUN)","req":"1000002"' || { echo "$$l"; echo "loop-views-test: FAIL adoptOrphan: provenance (sha256, model, prompt sha256, cost, run) missing"; exit 1; }; \
	test "$$(shasum -a 256 $$d/orphan/pics/blobs/$(LOOP_VIEWS_SHA).png | cut -c1-64)" = $(LOOP_VIEWS_SHA) || { echo "loop-views-test: FAIL adoptOrphan: the blob is not in the corpus"; exit 1; }; \
	$(MAKE) --no-print-directory views-adopt RUN=$$d/orphan/runs/$(LOOP_VIEWS_RUN).ndjson PICTURES_DIR=$$d/orphan/pics GODOT=/nonexistent > $$d/orphan/again.txt 2>&1 && grep -q '0 adopted, 1 already' $$d/orphan/again.txt && test $$(wc -l < $$d/orphan/pics/local.ndjson) -eq 1 || { cat $$d/orphan/again.txt; echo "loop-views-test: FAIL adoptOrphan: a second run is not a no-op"; exit 1; }; \
	echo "loop-views-test: adoptOrphan ok ($$(grep 'request 1000002' $$d/orphan/adopt.txt | sed 's/^views-adopt: //'))"; \
	mkdir -p $$d/start/runs/earlier-1.voices $$d/start/runs/older-2.voices $$d/start/pics; \
	cp -R $(LOOP_VIEWS_FIX)/$(LOOP_VIEWS_RUN).voices/. $$d/start/runs/older-2.voices/; cp -R $(LOOP_VIEWS_FIX)/$(LOOP_VIEWS_RUN).voices/. $$d/start/runs/earlier-1.voices/; \
	sed "s@\"context\":{@\"context\":{\"canonical\":\"$$c\",@" $(LOOP_VIEWS_FIX)/$(LOOP_VIEWS_RUN).voices/requests.ndjson > $$d/start/runs/earlier-1.voices/requests.ndjson; \
	sed 's/"conditions":"$(LOOP_VIEWS_KEY)"/"conditions":"c0ffee$(shell printf '%058d' 0)"/' $(LOOP_VIEWS_FIX)/$(LOOP_VIEWS_RUN).voices/requests.ndjson > $$d/start/runs/older-2.voices/requests.ndjson; \
	printf 'q\n' | env -u AI_LIVE $(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"start\",\"pace\":0,\"cols\":100,\"rows\":30,\"out\":\"$$d/start/runs\",\"profile\":\"default\",\"setup\":\"standard\",\"universe\":\"select\",\"build\":\"golden\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"$$d/start/pics\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"embedded\"}" sim/tools/loop_play.ail > $$d/start/stdout.txt 2> $$d/start/stderr.txt || { tail -3 $$d/start/stderr.txt; echo "loop-views-test: FAIL adoptAtStart: the game failed"; exit 1; }; \
	grep -q '"key":"$(LOOP_VIEWS_KEY)".*"source":"adopted","run":"earlier-1"' $$d/start/pics/local.ndjson || { cat $$d/start/stderr.txt; echo "loop-views-test: FAIL adoptAtStart: the earlier game's answer was not adopted"; exit 1; }; \
	grep -q 'loop_play: earlier-1 request 1000002: adopted key b85af35cf9987b5b' $$d/start/stderr.txt || { echo "loop-views-test: FAIL adoptAtStart: the adoption is not reported"; exit 1; }; \
	grep -q "loop_play: older-2 has a paid picture its request cannot place: make views-adopt RUN=$$d/start/runs/older-2.ndjson" $$d/start/stderr.txt || { cat $$d/start/stderr.txt; echo "loop-views-test: FAIL adoptAtStart: an orphan without its conditions does not name views-adopt"; exit 1; }; \
	test $$(wc -l < $$d/start/pics/local.ndjson) -eq 1 || { echo "loop-views-test: FAIL adoptAtStart: an orphan without its conditions was adopted"; exit 1; }; \
	echo "loop-views-test: adoptAtStart ok (an earlier game's answer adopted at the start; one without its conditions names make views-adopt)"; \
	sh tools/loop_views_smoke.sh $$d/late $(LOOP_TUI_RUN); rc=$$?; \
	if [ $$rc = 3 ]; then echo "loop-views-test: lateAdopt skipped (no tmux)"; elif [ $$rc != 0 ]; then echo "loop-views-test: FAIL lateAdopt (see $$d/late)"; exit 1; else echo "loop-views-test: lateAdopt ok"; fi

loop-views-smoke: ## view-bank M1: the native half alone (tmux): a key pressed while a picture paints reaches the game; the late answer is adopted, recorded and replays
	@mkdir -p $(SCRATCH); d=$$(mktemp -d $(abspath $(SCRATCH))/loop-views-smoke.XXXXXX); sh tools/loop_views_smoke.sh $$d $(LOOP_TUI_RUN)
