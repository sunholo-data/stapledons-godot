# Wave 6 SD1 (design_docs/planned/r3/strategy-playtest-and-spire-director.md §D2, AC1-AC4, OQ4):
# Pure AILANG Multi-Leg Self-Play Runner, Goodhart-Safe Pathology Guardrails, and
# MAP-Elites 2D Persona Illumination Grid.

STRATEGY_ILLUM_JSON := data/lab/strategy_illumination.json
STRATEGY_ILLUM_MD := data/lab/strategy_illumination_report.md

.PHONY: strategy-guardrails strategy-guardrails-parity strategy-illumination-check strategy-illumination-gen

strategy-guardrails-parity: ## Wave 6 SD1 (AC1): strategy_runner & strategy_eval run wholly on --strict-bytecode and match interpreter byte-for-byte
	@mkdir -p $(SCRATCH)/strategy-eval
	@$(AILANG) check sim/strategy_runner.ail
	@$(AILANG) check sim/strategy_runner_test.ail
	@$(AILANG) check sim/tools/strategy_eval.ail
	@$(AILANG) check sim/tools/strategy_eval_test.ail
	@for spec in 'sim/strategy_runner_test.ail:runnerVm:strategy-runner-ok' 'sim/tools/strategy_eval_test.ail:evalTestVm:strategy-eval-test-ok' 'sim/tools/strategy_eval.ail:parityDigest:parity-ok'; do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; prefix=$${rest#*:}; \
	  env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry $$e --args-json 0 $$f > $(SCRATCH)/strategy-eval/$$e-vm.txt || { echo "strategy-guardrails-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(AILANG) run --quiet --package-dir sim --entry $$e --args-json 0 $$f > $(SCRATCH)/strategy-eval/$$e-interp.txt || { echo "strategy-guardrails-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/strategy-eval/$$e-vm.txt $(SCRATCH)/strategy-eval/$$e-interp.txt || { echo "strategy-guardrails-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  grep -q "^$$prefix" $(SCRATCH)/strategy-eval/$$e-vm.txt || { echo "strategy-guardrails-parity: FAIL $$e printed $$(cat $(SCRATCH)/strategy-eval/$$e-vm.txt)"; exit 1; }; \
	  echo "strategy-guardrails-parity: $$e $$(cat $(SCRATCH)/strategy-eval/$$e-vm.txt) (strict VM = interpreter)"; \
	done

strategy-guardrails: ## Wave 6 SD1 (AC2, AC3, OQ4): Layer 1 G-PHYS hard gate, D-68 policy firewall (+ mutant control), and negative-control unit tests
	@mkdir -p $(SCRATCH)/strategy-eval
	@out=$$(env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry guardrailsCheck --args-json 0 sim/tools/strategy_eval.ail); \
	  echo "strategy-guardrails: $$out"; \
	  case "$$out" in strategy-guardrails-ok*) true;; *) echo "strategy-guardrails: FAIL"; exit 1;; esac
	@# D-68 Information Firewall audit on Section 1 policy functions of sim/strategy_runner.ail (+ failing negative-control mutant)
	@pat='\.history|\bstateAt\b|\bTarget\b'; \
	  sec1=$$(sed -n '/Section 1:/,/Section 2:/p' sim/strategy_runner.ail | awk '!/^[[:space:]]*--/'); \
	  if printf '%s\n' "$$sec1" | grep -En "$$pat"; then echo "strategy-guardrails: FAIL D-68 policy firewall violation in sim/strategy_runner.ail Section 1"; exit 1; fi; \
	  printf 'pure func badPolicy(t: Target) -> PlanetState = stateAt(t.history, 0.0)\n' > $(SCRATCH)/strategy-eval/mutant-policy.ail; \
	  awk '!/^[[:space:]]*--/' $(SCRATCH)/strategy-eval/mutant-policy.ail | grep -Eq "$$pat" || { echo "strategy-guardrails: FAIL negative-control mutant was not caught"; exit 1; }; \
	  echo "strategy-guardrails: D-68 policy firewall PASS (0 Target/history/stateAt references in policy section; negative-control mutant caught)"
	@cd sim && $(AILANG) test strategy_runner_test.ail tools/strategy_eval_test.ail > ../$(SCRATCH)/strategy-eval/unit-tests.log 2>&1; rc=$$?; cd ..; \
	  grep -E '(tests:|Passed:|Failed:)' $(SCRATCH)/strategy-eval/unit-tests.log || true; \
	  test $$rc = 0 || { cat $(SCRATCH)/strategy-eval/unit-tests.log; exit 1; }

strategy-illumination-gen: ## Wave 6 SD1: regenerate data/lab/strategy_illumination.json & data/lab/strategy_illumination_report.md
	@mkdir -p data/lab $(SCRATCH)/strategy-eval
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --caps IO,FS --package-dir sim --entry generateReport --args-json '{"jsonOut":"$(STRATEGY_ILLUM_JSON)","mdOut":"$(STRATEGY_ILLUM_MD)"}' sim/tools/strategy_eval.ail
	@jq -e '.format == "stapledon-strategy-illumination-1" and .guardrails.g_phys.passed == true and .stapledon_illumination.ac4_passed == true and .stapledon_illumination.illuminated_cells >= 4' $(STRATEGY_ILLUM_JSON) > /dev/null || { echo "strategy-illumination-gen: FAIL invalid JSON schema or failed AC4"; exit 1; }
	@test -s $(STRATEGY_ILLUM_MD) || { echo "strategy-illumination-gen: FAIL empty report markdown"; exit 1; }

strategy-illumination-check: ## Wave 6 SD1 (AC4): verify Layer 2 MAP-Elites >= 4 illuminated cells on stapledon and BeaconSprinter vs ArkShepherd divergence
	@mkdir -p $(SCRATCH)/strategy-eval
	@out=$$(env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry illuminationCheck --args-json 0 sim/tools/strategy_eval.ail); \
	  echo "strategy-illumination-check: $$out"; \
	  case "$$out" in strategy-illumination-ok*) true;; *) echo "strategy-illumination-check: FAIL"; exit 1;; esac
	@test -s $(STRATEGY_ILLUM_JSON) && test -s $(STRATEGY_ILLUM_MD) || { echo "strategy-illumination-check: FAIL missing committed report artifacts (run make strategy-illumination-gen)"; exit 1; }
	@jq -e '.format == "stapledon-strategy-illumination-1" and .guardrails.g_phys.passed == true and .guardrails.g_phys.physics_violations == 0 and .guardrails.g_phys.resource_violations == 0 and .guardrails.g_phys.history_reads_by_policy == 0 and .stapledon_illumination.ac4_passed == true and .stapledon_illumination.illuminated_cells >= 4' $(STRATEGY_ILLUM_JSON) > /dev/null || { echo "strategy-illumination-check: FAIL committed JSON failed schema/AC4 check"; exit 1; }
	@echo "strategy-illumination-check: PASS (committed JSON + Markdown report verified)"
