# D-195 (loop-lab §4.3; Mark, 2026-12-15): the companion page. The terminal game, run with
# MEDIA=osc, sends each picture and sound cue as a private OSC 7690 message; the page (ttyd 1.7.7's
# own client with a picture-and-sound panel spliced in) shows the picture sharp and plays the cue.
# The files it fetches are served read-only on loopback by `ailang serve-api --static`.

COMPANION_DIR = tools/play/companion
MEDIA_PORT ?= 7691
.PHONY: companion-page companion-page-check companion-sounds companion-sounds-check media-serve companion-test

companion-page: ## D-195: build the companion page (ttyd 1.7.7's client + companion.css/js) into tools/play/companion/index.html
	@sh $(COMPANION_DIR)/build.sh

companion-page-check: ## D-195: the committed companion page is what its sources build, from ttyd 1.7.7's pinned page
	@sh $(COMPANION_DIR)/build.sh --check

# The companion's own sounds (the lens ring, the world-signal voices). Rendered by sunholo/audio
# 0.6.2 (0.6.0 and 0.6.1 do not compile on AILANG v1.0.0); tools/audio pins 0.6.0 until 0.6.2 is
# published, so this target takes the package directory as COMPANION_AUDIO_PKG.
COMPANION_AUDIO_PKG ?= tools/audio
companion-sounds: ## D-195: render data/audio/companion_recipes.json into assets/audio/companion (needs sunholo/audio >= 0.6.2)
	@mkdir -p assets/audio/companion
	@$(AILANG) run --quiet --bytecode --caps IO,FS --package-dir $(COMPANION_AUDIO_PKG) --entry main --args-json '{"recipes":"data/audio/companion_recipes.json","out":"assets/audio/companion","part":"data/audio/assets_companion.json","lock":"$(COMPANION_AUDIO_PKG)/ailang.lock"}' $(COMPANION_AUDIO_PKG)/synth_main.ail | tail -1

# Every pinned sound matches its sha256, and every sample sim/loop/media.ail names is pinned.
companion-sounds-check: ## D-195: every sound a cue names is tracked and matches its pinned sha256
	@mkdir -p $(SCRATCH); n=0; \
	for m in data/audio/assets_synth.json data/audio/assets_companion.json; do \
	  jq -r '.assets[] | .path + " " + .sha256' $$m > $(SCRATCH)/companion-sounds.txt; \
	  while read -r p s; do got=$$(shasum -a 256 "$$p" | cut -d' ' -f1); [ "$$got" = "$$s" ] || { echo "companion-sounds-check: FAIL $$p (sha256 $$got, pinned $$s)"; exit 1; }; n=$$((n + 1)); done < $(SCRATCH)/companion-sounds.txt; \
	done; \
	for id in $$( { grep -oE 'sample: "[a-z_]+"' sim/loop/media.ail; grep -oE '"signal_[a-z]+"' sim/loop/media.ail; } | grep -oE '"[a-z_]+"$$' | tr -d '"' | sort -u); do \
	  jq -e --arg id $$id '.assets[] | select(.id == $$id)' data/audio/assets_synth.json data/audio/assets_companion.json > /dev/null || { echo "companion-sounds-check: FAIL sim/loop/media.ail names $$id, which no manifest pins"; exit 1; }; \
	done; echo "companion-sounds-check: ok ($$n pinned sounds match their sha256; every sample a cue names is pinned)"

media-serve: ## D-195: serve MEDIA_DIR read-only on 127.0.0.1:MEDIA_PORT for the companion page (Ctrl-C stops it)
	@mkdir -p $(MEDIA_DIR); cp tools/play/media/index.html $(MEDIA_DIR)/index.html
	@a='$(AILANG)'; case "$$a" in /*) ;; */*) a="$(CURDIR)/$$a" ;; esac; cd tools/play/media && "$$a" serve-api --bind 127.0.0.1 --port $(MEDIA_PORT) --routes-only --no-introspection --static "$(abspath $(MEDIA_DIR))" --static-cache immutable --static-header "Access-Control-Allow-Origin: *" media_route.ail

companion-test: companion-page-check companion-sounds-check ## D-195: the companion page and its sounds
