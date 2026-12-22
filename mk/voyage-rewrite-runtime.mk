# R0, A1. Compare a previous release with the game runtime on a recorded
# two-leg session. Check the recorded golden as well as byte equality.
# Give each compiler its own cache to avoid invalidating sim/.ailang
# while developers or the rig are running the release in parallel.
# Keep a copy of the preceding binary before staging the new runtime,
# or point VOYAGE_PREVIOUS at an extracted v1.0.0-rc.5 release.
.PHONY: voyage-rewrite-runtime
VOYAGE_PREVIOUS ?= $(SCRATCH)/voyage-rewrite/rc5/ailang
VOYAGE_R0_WORK ?= $(SCRATCH)/voyage-rewrite/runtime
voyage-rewrite-runtime: ## R0 A1: compare VOYAGE_PREVIOUS (rc.5) and the bundled release on the recorded two-leg voyage
	@set -e; \
	old='$(VOYAGE_PREVIOUS)'; new='$(RUNTIME)/bin/ailang'; work='$(VOYAGE_R0_WORK)'; \
	test -x "$$old" || { echo "Set VOYAGE_PREVIOUS to the v1.0.0-rc.5 binary"; exit 1; }; \
	test -x "$$new" || { echo "Stage the v1.0.0 release at $$new"; exit 1; }; \
	mkdir -p "$$work"; work=$$(cd "$$work" && pwd -P); \
	"$$old" --version > "$$work/old.version"; "$$new" --version > "$$work/new.version"; \
	grep -Fxq 'AILANG v1.0.0-rc.5' "$$work/old.version" && \
	grep -Fxq 'Full:   109f1198307f6e328395e6089e3b067b00537527' "$$work/old.version" && \
	grep -Fxq 'AILANG v1.0.0' "$$work/new.version" && \
	grep -Fxq 'Full:   32083c851ac1938a6a23f580893b5ad7881d5f8a' "$$work/new.version" && \
	test '$(AILANG_RELEASE)' = v1.0.0 && \
	grep -Eq '^[[:space:]]*AILANG_VERSION:[[:space:]]+v1\.0\.0[[:space:]]*$$' .github/workflows/ci.yml && \
	grep -Fxq 'v1.0.0' '$(RUNTIME)/VERSION' && \
	jq -se 'length == 2 and all(.[]; .ailang_version == "v1.0.0" and .generator == "ailang lock v1.0.0")' sim/ailang.lock tools/kerr_table/ailang.lock >/dev/null || \
	  { echo 'voyage-rewrite-runtime: release pin mismatch'; exit 1; }; \
	shasum -a 256 "$$old" "$$new"; \
	(cd tests/replays/scene && shasum -a 256 -c m4_scene_session.input.sha256); \
	for tag in old new; do \
	  bin="$$new"; if test "$$tag" = old; then bin="$$old"; fi; \
	  cmd=$$(python3 -c 'import shlex, sys; print(shlex.quote(sys.argv[1]))' "$$bin"); \
	  env -u AI_LIVE AILANG="$$cmd" AILANG_CACHE_DIR="$$work/$$tag/cache" python3 tools/replay.py --sim-only --vm-only --positive-control \
	    --scratch "$$work/$$tag" --session tests/replays/scene/m4_scene_session.ndjson; \
	done; \
	cmp "$$work/old/m4_scene_session.vm.ndjson" "$$work/new/m4_scene_session.vm.ndjson"; \
	shasum -a 256 "$$work/new/m4_scene_session.vm.ndjson"; \
	echo 'voyage-rewrite-runtime: release pins and recorded scene VM bytes match'
