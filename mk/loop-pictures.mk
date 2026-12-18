# D-193 (loop-lab §4.1 "Pictures of worlds"; Mark, 2026-12-14): generated pictures of the worlds the
# ship arrives at, from a shared, content-addressed corpus. The key is the sha256 of the world's
# picture conditions (sim/loop/picture.ail), so the same conditions show the same picture in every
# game; the corpus's blobs live in the public bucket, sha256-pinned (tools/picture_assets.sh).

PICTURES_SEEDS ?= 16
PICTURES_UNIVERSE ?= select
.PHONY: loop-pictures pictures-assets pictures-verify pictures-bake pictures-publish loop-pictures-test

loop-pictures: ## D-193 step 0: the living worlds over PICTURES_SEEDS seeds, their picture buckets and distinct keys (a finding, not a gate)
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO --max-recursion-depth 1000000 --package-dir sim --entry main --args-json '{"seeds":$(PICTURES_SEEDS),"universe":"$(PICTURES_UNIVERSE)","near":100.0}' sim/tools/loop_pictures.ail

pictures-assets: ## D-193: fetch the shared world pictures (data/pictures/SHA256SUMS) into PICTURES_DIR and bake them for the terminal
	@GODOT=$(GODOT) sh tools/picture_assets.sh fetch $(PICTURES_DIR)

pictures-verify: ## D-193: the world pictures here match their pins
	@sh tools/picture_assets.sh verify $(PICTURES_DIR)

pictures-bake: ## D-193: bake every world picture in PICTURES_DIR without a bake (Godot headless: .cells, .six and the page's .web.jpg)
	@GODOT=$(GODOT) sh tools/picture_assets.sh bake-missing $(PICTURES_DIR)

pictures-publish: ## D-193 maintainers (gcloud): share the pictures painted here: secret scan, upload to the public bucket, add to the index and pins
	@sh tools/picture_assets.sh publish $(PICTURES_DIR)

# The rogue black hole's picture (loop-lab §1.7; Mark, 2026-12-17: "we didnt get a image for the
# rougue black hole ... everyone will need it"). Rendered, never painted: one float64 Kerr ray per
# pixel on the CPU (tools/hole_picture_render.gd, Godot headless, worker threads; about 10 minutes
# on the Studio's shared cores), the real sky behind it (the pinned NOIRLab panorama with its stars), the 10 m
# telescope's blur, True. sim/tools/hole_picture.ail checks the render against the kernel's hole
# and adds it to PICTURES_DIR's own corpus under the key the loop asks for; make pictures-publish
# shares it. The PNG is deterministic, so a maintainer's render reproduces the shared blob.
HOLE_PICTURE_OUT ?= $(SCRATCH)/hole-picture
HOLE_PICTURE_SIZE ?= 512
# About 10 min measured at 512 px on 4 threads; allow 1 hour ceiling for shared-host load.
HOLE_PICTURE_TIMEOUT_S ?= 3600
SKY_RAW := data/raw/background
.PHONY: hole-picture
hole-picture: ## loop-lab §1.7: render the rogue black hole as the 10 m telescope sees it from the observing radius (CPU float64 Kerr, True; HOLE_PICTURE_THREADS, default 4) and add it to PICTURES_DIR's corpus
	@sh tools/sky_assets.sh fetch inputs 'noirlab_10k\.tif$$' >/dev/null
	@if [ ! -f $(SKY_RAW)/noirlab_10k.png ] || [ $(SKY_RAW)/noirlab_10k.tif -nt $(SKY_RAW)/noirlab_10k.png ]; then sips -s format png $(SKY_RAW)/noirlab_10k.tif --out $(SKY_RAW)/noirlab_10k.png >/dev/null; fi
	@mkdir -p $(HOLE_PICTURE_OUT)
	@$(SCRIPT_GATE) hole-picture $(HOLE_PICTURE_OUT)/render.log $(HOLE_PICTURE_TIMEOUT_S) '^hole-picture: 1 frame, [1-9][0-9]* checks, 0 failures$$' -- nice -n 20 $(GODOT) --headless --path . --script tools/hole_picture_render.gd -- $(abspath $(HOLE_PICTURE_OUT)) $(HOLE_PICTURE_SIZE)
	@grep '^hole-picture:' $(HOLE_PICTURE_OUT)/render.log | grep -v ' rows (' || true
	@$(LOOP_RUN) --caps IO,FS --entry main --args-json '{"dir":"$(PICTURES_DIR)","render":"$(HOLE_PICTURE_OUT)","view":"true"}' sim/tools/hole_picture.ail
	@GODOT=$(GODOT) sh tools/picture_assets.sh bake-missing $(PICTURES_DIR)

# The ship's model of the same hole (Mark, 2026-12-17: "the black hole picture I see on the desktop
# is very low res"): the same geometry, sky and frame without the telescope's blur, Processed, at
# 1024 pixels (about two rays a pixel, more on the shadow's edge: 2.1 million rays, 65 minutes on
# 14 of the Studio's threads; on the default 4 (HOLE_PICTURE_THREADS) some hours, at nice 20 so a
# game on the Studio stays smooth). Its own key (picture.holeModelConds); the companion page offers it
# beside the True picture, a tap switching between them. make pictures-publish shares it.
HOLE_MODEL_OUT ?= $(SCRATCH)/hole-model
HOLE_MODEL_SIZE ?= 1024
# Hours on the default 4 threads at 1024 px; allow 8 hours ceiling.
HOLE_MODEL_TIMEOUT_S ?= 28800
.PHONY: hole-model
hole-model: ## loop-lab §1.7: render the ship's model of the rogue hole (no telescope blur, Processed, 1024 px; hours on the default 4 threads) and add it to PICTURES_DIR's corpus
	@sh tools/sky_assets.sh fetch inputs 'noirlab_10k\.tif$$' >/dev/null
	@if [ ! -f $(SKY_RAW)/noirlab_10k.png ] || [ $(SKY_RAW)/noirlab_10k.tif -nt $(SKY_RAW)/noirlab_10k.png ]; then sips -s format png $(SKY_RAW)/noirlab_10k.tif --out $(SKY_RAW)/noirlab_10k.png >/dev/null; fi
	@mkdir -p $(HOLE_MODEL_OUT)
	@$(SCRIPT_GATE) hole-model $(HOLE_MODEL_OUT)/render.log $(HOLE_MODEL_TIMEOUT_S) '^hole-picture: 1 frame, [1-9][0-9]* checks, 0 failures$$' -- nice -n 20 $(GODOT) --headless --path . --script tools/hole_picture_render.gd -- $(abspath $(HOLE_MODEL_OUT)) $(HOLE_MODEL_SIZE) 24.0 model
	@grep '^hole-picture:' $(HOLE_MODEL_OUT)/render.log | grep -v ' rows (' || true
	@$(LOOP_RUN) --caps IO,FS --entry main --args-json '{"dir":"$(PICTURES_DIR)","render":"$(HOLE_MODEL_OUT)","view":"model"}' sim/tools/hole_picture.ail
	@GODOT=$(GODOT) sh tools/picture_assets.sh bake-missing $(PICTURES_DIR)

# AC15 for pictures: a scripted game (seed 126, the Sol start: one push to Tau Ceti's HZ world, which
# has complex life) in plain mode with a fixture corpus: the arrival's picture is the corpus's (exact
# key), recorded in the run file by key and sha256; its replay reproduces every screen and input
# offline; with the exact picture missing, the nearest that may stand in (the same life and star
# class) is shown and labelled, and records why (`skipped`: no painter in plain mode); with pictures off nothing is asked or recorded and the inputs are
# the same. Never live: AI_LIVE is dropped and no voices directory is given. Each run gets a fresh
# directory under SCRATCH.
LOOP_PIC_FIX := tests/fixtures/loop/pictures
LOOP_PIC_KEY := 8ee8d5d99c983e86e65a89b5cc4e377b0aa46995b7f43eba22703c9b8d8701b8
loop-pictures-test: ## D-193: a scripted arrival shows the corpus's picture (exact, then nearest), recorded by key and sha256; replays offline; pictures off changes no input
	@mkdir -p $(SCRATCH); d=$$(mktemp -d $(abspath $(SCRATCH))/loop-pictures.XXXXXX); printf '1p\ny\n1\nq\n' > $$d/script.txt; \
	for case in exact near off; do \
	  mkdir -p $$d/$$case/pics; cp -R $(LOOP_PIC_FIX)/blobs $$d/$$case/pics/; \
	  if [ $$case != off ]; then cp $(LOOP_PIC_FIX)/$$case.ndjson $$d/$$case/pics/local.ndjson; pics=$$d/$$case/pics; else pics=; fi; \
	  env -u AI_LIVE $(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":126,\"mode\":\"plain\",\"date\":\"pic\",\"pace\":0,\"cols\":100,\"rows\":30,\"out\":\"$$d/$$case\",\"profile\":\"default\",\"setup\":\"standard\",\"universe\":\"select\",\"build\":\"golden\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"$$pics\",\"graphics\":\"cells\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"embedded\"}" sim/tools/loop_play.ail < $$d/script.txt > $$d/$$case/stdout.txt 2> $$d/$$case/stderr.txt || { tail -3 $$d/$$case/stderr.txt; echo "loop-pictures-test: FAIL the $$case game"; exit 1; }; \
	done; \
	sha=$$(ls $(LOOP_PIC_FIX)/blobs | head -1 | cut -c1-64); \
	grep -q "\"kind\":\"picture\",\"after\":2,\"key\":\"$(LOOP_PIC_KEY)\",\"sha256\":\"$$sha\",\"via\":\"corpus\"" $$d/exact/pic-126.ndjson || { cat $$d/exact/pic-126.ndjson; echo "loop-pictures-test: FAIL the exact picture is not recorded by key and sha256"; exit 1; }; \
	grep -q '"via":"nearest","shown":"0000000000000000000000000000000000000000000000000000000000000001"' $$d/near/pic-126.ndjson || { cat $$d/near/pic-126.ndjson; echo "loop-pictures-test: FAIL the nearest picture (same life, a K star) did not stand in"; exit 1; }; \
	grep -q 'a similar world' $$d/near/pic-126.md || { echo "loop-pictures-test: FAIL the stand-in is not labelled"; exit 1; }; \
	grep -q '"via":"nearest",.*"why":"skipped"' $$d/near/pic-126.ndjson || { cat $$d/near/pic-126.ndjson; echo "loop-pictures-test: FAIL the stand-in does not record why the key's own picture is missing (view-bank M1)"; exit 1; }; \
	! grep -q '"via":"corpus",.*"why"' $$d/exact/pic-126.ndjson || { echo "loop-pictures-test: FAIL the corpus's own picture records a reason"; exit 1; }; \
	! grep -q '"kind":"picture"' $$d/off/pic-126.ndjson || { echo "loop-pictures-test: FAIL pictures off recorded a picture"; exit 1; }; \
	test "$$(grep '"kind":"input"' $$d/exact/pic-126.ndjson)" = "$$(grep '"kind":"input"' $$d/off/pic-126.ndjson)" || { echo "loop-pictures-test: FAIL pictures changed the inputs (AC15)"; exit 1; }; \
	for case in exact near; do $(MAKE) --no-print-directory play-replay RUN=$$d/$$case/pic-126.ndjson || { echo "loop-pictures-test: FAIL the $$case run does not replay offline"; exit 1; }; done; \
	echo "loop-pictures-test: the arrival at a living world shows the corpus's picture (key $$(echo $(LOOP_PIC_KEY) | cut -c1-8)…, png $$(echo $$sha | cut -c1-8)…); the nearest stands in, labelled, when it is missing; pictures off records nothing and changes no input; both runs replay offline"
