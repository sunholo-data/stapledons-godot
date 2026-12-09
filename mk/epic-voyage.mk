# Wave 7 Slice 3: Honest 1-in-N Anthropic Selection (`sim/universe.ail`) &
# 3,000 ly / 100,000 Earth-yr Multi-Leg Campaign Illumination (`sim/epic_campaign.ail`).

EPIC_VOYAGE_JSON := data/lab/epic_3000ly_runs.json
EPIC_VOYAGE_MD := data/lab/epic_3000ly_report.md

.PHONY: epic-voyage-test epic-voyage-parity epic-voyage-gen epic-voyage-report-check

epic-voyage-parity: ## Wave 7 Slice 3: universe.ail & epic_campaign.ail strict-VM == interpreter parity + D-68 policy firewall audit
	@mkdir -p $(SCRATCH)/epic-voyage
	@$(AILANG) check sim/universe.ail
	@$(AILANG) check sim/universe_test.ail
	@$(AILANG) check sim/epic_campaign.ail
	@$(AILANG) check sim/epic_campaign_test.ail
	@$(AILANG) check sim/tools/epic_eval.ail
	@for spec in 'sim/universe_test.ail:universeVm:universe-ok' 'sim/epic_campaign_test.ail:epicCampaignVm:epic-campaign-ok'; do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; prefix=$${rest#*:}; \
	  env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 $$f > $(SCRATCH)/epic-voyage/$$e-vm.txt || { echo "epic-voyage-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 $$f > $(SCRATCH)/epic-voyage/$$e-interp.txt || { echo "epic-voyage-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/epic-voyage/$$e-vm.txt $(SCRATCH)/epic-voyage/$$e-interp.txt || { echo "epic-voyage-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  grep -q "^$$prefix" $(SCRATCH)/epic-voyage/$$e-vm.txt || { echo "epic-voyage-parity: FAIL $$e printed $$(cat $(SCRATCH)/epic-voyage/$$e-vm.txt)"; exit 1; }; \
	  echo "epic-voyage-parity: $$e $$(cat $(SCRATCH)/epic-voyage/$$e-vm.txt) (strict VM = interpreter)"; \
	done
	@# D-68 Policy Information Firewall audit on Section 1 of sim/epic_campaign.ail (+ negative-control mutant)
	@pat='\.history|\bstateAt\b|\bPlanetState\b|\bSectorWorld\b|\bSelectedUniverse\b|\bdrawIndexN\b|\bexpectedOneInN\b|\bluckOver'; \
	  sec1=$$(sed -n '/Section 1:/,/Section 2:/p' sim/epic_campaign.ail | awk '!/^[[:space:]]*--/'); \
	  if printf '%s\n' "$$sec1" | grep -En "$$pat"; then echo "epic-voyage-parity: FAIL D-68 policy firewall violation in sim/epic_campaign.ail Section 1"; exit 1; fi; \
	  printf 'pure func badEpicPolicy(w: SectorWorld) -> PlanetState = stateAt(w.history, 0.0)\n' > $(SCRATCH)/epic-voyage/mutant-epic.ail; \
	  awk '!/^[[:space:]]*--/' $(SCRATCH)/epic-voyage/mutant-epic.ail | grep -Eq "$$pat" || { echo "epic-voyage-parity: FAIL negative-control mutant was not caught"; exit 1; }; \
	  echo "epic-voyage-parity: D-68 policy firewall PASS (0 hidden-truth references in Section 1; negative-control mutant caught)"

epic-voyage-gen: ## Wave 7 Slice 3: regenerate data/lab/epic_3000ly_runs.json & data/lab/epic_3000ly_report.md
	@mkdir -p data/lab $(SCRATCH)/epic-voyage
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO,FS --package-dir sim --entry generateReport --args-json '{"jsonOut":"$(EPIC_VOYAGE_JSON)","mdOut":"$(EPIC_VOYAGE_MD)"}' sim/tools/epic_eval.ail

epic-voyage-report-check: ## Wave 7 Slice 3: verify committed 3,000 ly / 100,000 Earth-yr evaluation artifacts & D-153 ledger
	@test -s $(EPIC_VOYAGE_JSON) && test -s $(EPIC_VOYAGE_MD) || { echo "epic-voyage-report-check: FAIL missing committed artifacts (run make epic-voyage-gen)"; exit 1; }
	@jq -e '.format == "stapledon-epic-3000ly-1" and .d153_ledger_valid == true and .total_physics_violations == 0 and .total_soft_locks == 0 and .anthropic_setting.hz_worlds_3000ly > 20000000 and .anthropic_setting.expected_one_in_n > 2 and .modes.select.max_radius_ly >= 1500 and .modes.select.max_earth_years >= 5000 and .modes.pure.soft_locks == 0 and .modes.pure.max_radius_ly >= 300 and (.d153_ledger | length) >= 10' $(EPIC_VOYAGE_JSON) > /dev/null || { echo "epic-voyage-report-check: FAIL JSON schema or acceptance invariants"; exit 1; }
	@grep -q "D-153 (3)" $(EPIC_VOYAGE_MD) && grep -q "Physics-vs-Design Ledger" $(EPIC_VOYAGE_MD) || { echo "epic-voyage-report-check: FAIL missing D-153 ledger in markdown report"; exit 1; }
	@echo "epic-voyage-report-check: PASS ($(EPIC_VOYAGE_JSON) + $(EPIC_VOYAGE_MD) verified)"

epic-voyage-test: epic-voyage-parity epic-voyage-report-check ## Wave 7 Slice 3 full headless gate
	@$(AILANG) test --strict-bytecode sim/universe_test.ail sim/epic_campaign_test.ail
	@echo "epic-voyage-test: PASS"
