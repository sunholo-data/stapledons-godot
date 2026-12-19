# R3-LOOP-VIEW-BANK M3/M9/M10 (design_docs/planned/r3/loop-view-bank.md AC4-AC7, AC18-AC21, AC26, D-204, D-216):
# pure viewbank.ail + truth-side viewbank_geo.ail checks on the strict bytecode VM.

.PHONY: loop-viewbank-test loop-viewbank-firewall

loop-viewbank-test: ## view-bank M3/M9/M10: AC4-AC7, AC18-AC21, AC26, OB-218..OB-232, D-216 (strict VM)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry viewbankVm --args-json 0 sim/loop/viewbank_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "viewbank-ok" || { echo "loop-viewbank-test: FAIL"; exit 1; }
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test --bytecode --strict-bytecode loop/viewbank_test.ail

# D-68 boundary check for viewbank.ail (render client) and viewbank_geo.ail (hidden geo surface),
# with synthetic negative controls proving the guard catches any leak across the boundary.
loop-viewbank-firewall: ## view-bank M3/M9/M10: verify D-68 firewall separation between viewbank.ail and viewbank_geo.ail
	@re_client='import[[:space:]]+([^[:space:](]*/)?(truth|viewbank_geo|state|step|actions|view|cells|society)[[:space:](]|(^|[^[:alnum:]_])([Tt]ruth|GeoSurface|drawGeoSurface|surfaceSliceAlbedo|rawLongitudeAlbedos|smoothAlbedoSlices|observeLightCurve|geoDomain)([^[:alnum:]_]|$$)|stateAt|worlds/history|presetOfTruth|priorBeliefOf|priorVec|universeOf|wParams|loneHole|LoneHole|cellStarLookup|CellPool'; \
	  re_geo_bad='import[[:space:]]+([^[:space:](]*/)?(screens|hunt_screens|advice|picture|media|scope|draw|tui|session|loop_play|counsel|society)[[:space:](]|stateAt|worlds/history'; \
	  ! grep -vE '^[[:space:]]*--' sim/loop/viewbank.ail | grep -E "$$re_client" \
	    || { echo "loop-viewbank-firewall: FAIL viewbank.ail leaks hidden state or imports viewbank_geo"; exit 1; }; \
	  ! grep -vE '^[[:space:]]*--' sim/loop/viewbank_geo.ail | grep -E "$$re_geo_bad" \
	    || { echo "loop-viewbank-firewall: FAIL viewbank_geo.ail imports a render module or history"; exit 1; }; \
	  ! grep -lE '^import[[:space:]]+([^[:space:](]*/)?viewbank_geo[[:space:](]' sim/loop/view.ail sim/loop/screens.ail sim/loop/hunt_screens.ail sim/loop/advice.ail sim/loop/picture.ail sim/loop/media.ail sim/loop/scope.ail sim/loop/draw.ail sim/loop/tui.ail sim/loop/session.ail sim/loop/counsel.ail sim/loop/knowledge.ail sim/loop/catalogue.ail sim/loop/hunt.ail sim/tools/loop_play.ail \
	    || { echo "loop-viewbank-firewall: FAIL a client imports viewbank_geo"; exit 1; }; \
	  ctrl_dir=$$(mktemp -d); trap 'rm -rf "$$ctrl_dir"' EXIT; \
	  printf '%s\n' 'import ./viewbank_geo (drawGeoSurface)' > "$$ctrl_dir/ctrl1.ail"; \
	  printf '%s\n' 'let g: GeoSurface = drawGeoSurface(7, "w", "ocean", 0.7, 0.5, 24.0, false)' > "$$ctrl_dir/ctrl2.ail"; \
	  printf '%s\n' 'import ./screens (render)' > "$$ctrl_dir/ctrl3.ail"; \
	  grep -vE '^[[:space:]]*--' "$$ctrl_dir/ctrl1.ail" | grep -qE "$$re_client" \
	    || { echo "loop-viewbank-firewall: FAIL control 1 (viewbank_geo import) not caught"; exit 1; }; \
	  grep -vE '^[[:space:]]*--' "$$ctrl_dir/ctrl2.ail" | grep -qE "$$re_client" \
	    || { echo "loop-viewbank-firewall: FAIL control 2 (GeoSurface/drawGeoSurface) not caught"; exit 1; }; \
	  grep -vE '^[[:space:]]*--' "$$ctrl_dir/ctrl3.ail" | grep -qE "$$re_geo_bad" \
	    || { echo "loop-viewbank-firewall: FAIL control 3 (viewbank_geo importing screens) not caught"; exit 1; }; \
	  echo "loop-viewbank-firewall: PASS (viewbank.ail obeys D-68; hidden geo surface isolated in viewbank_geo.ail; 3 controls caught)"
