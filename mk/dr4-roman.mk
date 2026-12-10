# Wave-10 Slice 2 (W10-Scope): December 2026 Star Charts & Space Telescopes
# ESA Gaia DR4 Dormant Black Holes / Astrometric Hosts + NASA Roman WFI/CGI Observatory.
.PHONY: dr4-roman-test
dr4-roman-test: import ## Wave 10 W10-Scope: Gaia DR4 & Roman WFI/CGI strict-VM AILANG physics, VM == interpreter parity, multi-observatory Telescope UI & 3D BH beacons
	@mkdir -p $(SCRATCH)/dr4-roman
	@$(AILANG) test --strict-bytecode sim/gaia_dr4_roman_test.ail
	@zsh -eu -c '\
	  out="$(SCRATCH)/dr4-roman"; \
	  "$(AILANG)" run --quiet --package-dir sim --bytecode --strict-bytecode --entry romanDr4SurveyJsonEntry --args-json 0 sim/gaia_dr4_roman_test.ail > "$$out/strict.json"; \
	  "$(AILANG)" run --quiet --package-dir sim --entry romanDr4SurveyJsonEntry --args-json 0 sim/gaia_dr4_roman_test.ail > "$$out/interp.json"; \
	  cmp "$$out/strict.json" "$$out/interp.json"; \
	  jq -c . data/observations/roman_dr4/manifest.json > "$$out/manifest-compact.json"; \
	  jq -c . "$$out/strict.json" > "$$out/strict-compact.json"; \
	  cmp "$$out/strict-compact.json" "$$out/manifest-compact.json"; \
	  echo "dr4-roman-parity: strict VM == interpreter == manifest.json ($$(wc -c < "$$out/strict.json" | tr -d " ") bytes)"; \
	'
	@$(SCRIPT_GATE) dr4-roman-test $(SCRATCH)/dr4-roman/godot.log 600 '^dr4-roman-test: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_dr4_roman_telescope.gd
test: dr4-roman-test
