# loop-real-chart (design_docs/planned/r3/loop-real-chart.md): the loop lab's star catalogue is
# the game's measured one (stars.json and the 100 pc registry) in a new game; the 32 embedded
# stars stay for every run recorded before it and for the goldens.
#
#   make loop-chart-test     the catalogue's named checks on the strict VM (fixture catalogue, no data files)
#   make loop-chart-parity   chartVm on the strict VM and the interpreter, byte for byte (nightly, D-218)
#   make loop-real-chart     on the real data: the 29 embedded-to-catalogue pairs against
#                            stars.json, a scripted game on reach-100pc (bridge, chart, card, log) through the real shell in
#                            plain mode (60 columns), its header and its play-replay
#   make loop-chart-probe    the opening's cost on the real data, piece by piece (a measurement,
#                            never a gate)
#   make loop-far-beacons    the far beacon layer (loop-dish-physics-reach §7, DR-12): 24 rows
#                            (seeds 1..12 x select, pure) and a summary, then the pure openings'
#                            cost (farcost, seeds 18 and 34); a report, failed only by its row shape

LOOP_CHART_PARITY := loop/chart_test:chartVm:chart-ok
LOOP_CHART_OUT := $(SCRATCH)/loop-real-chart

.PHONY: loop-chart-test loop-chart-parity loop-real-chart loop-chart-probe loop-far-beacons

loop-chart-test: ## loop-real-chart M1: the catalogue's named checks on the strict VM (ailang test --strict-bytecode sim/loop/chart_test.ail; D-218)
	@mkdir -p $(SCRATCH)
	@cd sim && env -u AI_LIVE $(LOOP_AILANG_CD) test $(LOOP_TEST_FLAGS) loop/chart_test.ail > $(abspath $(SCRATCH))/loop-chart-test.log 2>&1 || { tail -40 $(abspath $(SCRATCH))/loop-chart-test.log; echo "loop-chart-test: FAIL"; exit 1; }
	@echo "loop-chart-test: $$(grep -E 'tests:' $(SCRATCH)/loop-chart-test.log) on the $(LOOP_TEST_ENGINE)"

loop-chart-parity: ## loop-real-chart M1: chartVm runs wholly on the strict VM and agrees with the interpreter byte for byte
	@mkdir -p $(SCRATCH)
	@for spec in $(LOOP_CHART_PARITY); do \
	  f=$${spec%%:*}; rest=$${spec#*:}; e=$${rest%%:*}; want=$${rest#*:}; \
	  env -u AI_LIVE $(LOOP_RUN) --bytecode --strict-bytecode --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-$$e-vm.txt || { echo "loop-chart-parity: FAIL $$e (strict VM)"; exit 1; }; \
	  env -u AI_LIVE $(LOOP_RUN) --entry $$e --args-json 0 sim/$$f.ail > $(SCRATCH)/loop-$$e-interp.txt || { echo "loop-chart-parity: FAIL $$e (interpreter)"; exit 1; }; \
	  cmp $(SCRATCH)/loop-$$e-vm.txt $(SCRATCH)/loop-$$e-interp.txt || { echo "loop-chart-parity: FAIL $$e: strict VM != interpreter"; exit 1; }; \
	  test "$$(tail -1 $(SCRATCH)/loop-$$e-vm.txt)" = "$$want" || { cat $(SCRATCH)/loop-$$e-vm.txt; echo "loop-chart-parity: FAIL $$e"; exit 1; }; \
	  echo "loop-chart-parity: $$e: $$(paste -sd' ' $(SCRATCH)/loop-$$e-vm.txt) (strict VM = interpreter)"; \
	done
# D-218: an engine comparison, so nightly on play/loop-lab and in make test, not per PR.
test: loop-chart-test loop-chart-parity
ci-loop: loop-chart-test

# On the real data (fetched by sha256 if missing). Not in make test: the measured opening runs on
# the shell's evaluator (terminal_ui's IO budgets), about a minute, twice (play, then replay).
loop-real-chart: ## loop-real-chart M1: pairs vs stars.json, a scripted reach-100pc game at 60 columns, its header and its replay
	@mkdir -p $(LOOP_CHART_OUT); rm -f $(LOOP_CHART_OUT)/chart-7.*
	@sh tools/starmap_assets.sh verify >/dev/null 2>&1 || sh tools/starmap_assets.sh fetch >/dev/null || { echo "loop-real-chart: FAIL the starmap assets are missing (make starmap-assets)"; exit 1; }
	@out=$$($(LOOP_RUN) --bytecode --caps IO,FS --entry pairs sim/tools/loop_chart_probe.ail | tail -1); \
	  test "$$out" = "pairs-ok 29" || { echo "$$out"; echo "loop-real-chart: FAIL an embedded star's catalogue id"; exit 1; }; \
	  echo "loop-real-chart: the 29 embedded-to-catalogue pairs match stars.json (V within 0.3, catalogue positions within 0.01 ly)"
	@printf 'b\nm\n1\nl\nq\n' | $(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"chart\",\"pace\":0,\"cols\":60,\"rows\":30,\"out\":\"$(LOOP_CHART_OUT)\",\"profile\":\"default\",\"setup\":\"canon-standard\",\"universe\":\"select\",\"build\":\"chart\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"reach-100pc\"}" sim/tools/loop_play.ail > $(LOOP_CHART_OUT)/stdout.txt 2> $(LOOP_CHART_OUT)/stderr.txt || { tail -5 $(LOOP_CHART_OUT)/stderr.txt; echo "loop-real-chart: FAIL the scripted game"; exit 1; }
	@head -1 $(LOOP_CHART_OUT)/chart-7.ndjson | grep -q '"stars":"reach-100pc"' || { echo "loop-real-chart: FAIL the run's header does not name its catalogue"; exit 1; }
	@grep -q "The ship's star catalogue" $(LOOP_CHART_OUT)/chart-7.md || { echo "loop-real-chart: FAIL no catalogue event at the opening"; exit 1; }
	@! grep -q "far:" $(LOOP_CHART_OUT)/chart-7.md || { echo "loop-real-chart: FAIL a far-field id on the screen"; exit 1; }
	@$(LOOP_TUI_RUN) --entry replay --args-json "{\"run\":\"$(LOOP_CHART_OUT)/chart-7.ndjson\",\"profile\":\"default\",\"setup\":\"\"}" sim/tools/loop_play.ail > $(LOOP_CHART_OUT)/replay.log 2>&1 || { tail -5 $(LOOP_CHART_OUT)/replay.log; echo "loop-real-chart: FAIL the run did not replay"; exit 1; }
	@grep -q "identical" $(LOOP_CHART_OUT)/replay.log || { cat $(LOOP_CHART_OUT)/replay.log; echo "loop-real-chart: FAIL the replay differs"; exit 1; }
	@echo "loop-real-chart: a reach-100pc game (seed 7, canon-standard, 60 columns) records its catalogue and replays to the same screens ($(LOOP_CHART_OUT)/chart-7.md)"
	@mkdir -p $(LOOP_CHART_OUT)/m2; rm -f $(LOOP_CHART_OUT)/m2/chart-7.*
	@printf 'b\nm\n1\nl\nq\n' | $(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"chart\",\"pace\":0,\"cols\":60,\"rows\":30,\"out\":\"$(LOOP_CHART_OUT)/m2\",\"profile\":\"default\",\"setup\":\"canon-standard\",\"universe\":\"select\",\"build\":\"chart\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"reach-100pc-2\"}" sim/tools/loop_play.ail > $(LOOP_CHART_OUT)/m2/stdout.txt 2> $(LOOP_CHART_OUT)/m2/stderr.txt || { tail -5 $(LOOP_CHART_OUT)/m2/stderr.txt; echo "loop-real-chart: FAIL the reach-100pc-2 scripted game"; exit 1; }
	@head -1 $(LOOP_CHART_OUT)/m2/chart-7.ndjson | grep -q '"stars":"reach-100pc-2"' || { echo "loop-real-chart: FAIL the reach-100pc-2 header does not name its catalogue"; exit 1; }
	@grep -q "The ship's star catalogue" $(LOOP_CHART_OUT)/m2/chart-7.md || { echo "loop-real-chart: FAIL no catalogue event at the reach-100pc-2 opening"; exit 1; }
	@! grep -q "far:" $(LOOP_CHART_OUT)/m2/chart-7.md || { echo "loop-real-chart: FAIL a far-field id on the reach-100pc-2 screen"; exit 1; }
	@$(LOOP_TUI_RUN) --entry replay --args-json "{\"run\":\"$(LOOP_CHART_OUT)/m2/chart-7.ndjson\",\"profile\":\"default\",\"setup\":\"\"}" sim/tools/loop_play.ail > $(LOOP_CHART_OUT)/m2/replay.log 2>&1 || { tail -5 $(LOOP_CHART_OUT)/m2/replay.log; echo "loop-real-chart: FAIL the reach-100pc-2 run did not replay"; exit 1; }
	@grep -q "identical" $(LOOP_CHART_OUT)/m2/replay.log || { cat $(LOOP_CHART_OUT)/m2/replay.log; echo "loop-real-chart: FAIL the reach-100pc-2 replay differs"; exit 1; }
	@echo "loop-real-chart: a reach-100pc-2 game (seed 7, canon-standard, 60 columns) records its catalogue and replays to the same screens ($(LOOP_CHART_OUT)/m2/chart-7.md)"
	@out=$$($(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json '{"what":"radiocheck","seed":7}' sim/tools/loop_chart_probe.ail | tail -1); \
	  test "$$out" = "radiocheck in330=3360 in168=521 in59=29 far=29 farIn326=0" || { echo "$$out"; echo "loop-real-chart: FAIL RG-12 radiocheck"; exit 1; }; \
	  echo "loop-real-chart: $$out"
	@mkdir -p $(LOOP_CHART_OUT)/m3; rm -f $(LOOP_CHART_OUT)/m3/chart-7.*
	@printf 'b\nm\n1\nl\nq\n' | $(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"chart\",\"pace\":0,\"cols\":60,\"rows\":30,\"out\":\"$(LOOP_CHART_OUT)/m3\",\"profile\":\"default\",\"setup\":\"canon-standard\",\"universe\":\"select\",\"build\":\"chart\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"reach-100pc-3\"}" sim/tools/loop_play.ail > $(LOOP_CHART_OUT)/m3/stdout.txt 2> $(LOOP_CHART_OUT)/m3/stderr.txt || { tail -5 $(LOOP_CHART_OUT)/m3/stderr.txt; echo "loop-real-chart: FAIL the reach-100pc-3 scripted game"; exit 1; }
	@head -1 $(LOOP_CHART_OUT)/m3/chart-7.ndjson | grep -q '"stars":"reach-100pc-3"' || { echo "loop-real-chart: FAIL the reach-100pc-3 header does not name its catalogue"; exit 1; }
	@grep -q "The ship's star catalogue" $(LOOP_CHART_OUT)/m3/chart-7.md || { echo "loop-real-chart: FAIL no catalogue event at the reach-100pc-3 opening"; exit 1; }
	@! grep -q "far:" $(LOOP_CHART_OUT)/m3/chart-7.md || { echo "loop-real-chart: FAIL a far-field id on the reach-100pc-3 screen"; exit 1; }
	@! grep -q "farbio:" $(LOOP_CHART_OUT)/m3/chart-7.md || { echo "loop-real-chart: FAIL a farbio id on the reach-100pc-3 screen"; exit 1; }
	@! grep -q "syn1:" $(LOOP_CHART_OUT)/m3/chart-7.md || { echo "loop-real-chart: FAIL a raw syn1: id on the reach-100pc-3 screen"; exit 1; }
	@$(LOOP_TUI_RUN) --entry replay --args-json "{\"run\":\"$(LOOP_CHART_OUT)/m3/chart-7.ndjson\",\"profile\":\"default\",\"setup\":\"\"}" sim/tools/loop_play.ail > $(LOOP_CHART_OUT)/m3/replay.log 2>&1 || { tail -5 $(LOOP_CHART_OUT)/m3/replay.log; echo "loop-real-chart: FAIL the reach-100pc-3 run did not replay"; exit 1; }
	@grep -q "identical" $(LOOP_CHART_OUT)/m3/replay.log || { cat $(LOOP_CHART_OUT)/m3/replay.log; echo "loop-real-chart: FAIL the reach-100pc-3 replay differs"; exit 1; }
	@echo "loop-real-chart: a reach-100pc-3 game (seed 7, canon-standard, 60 columns) records its catalogue and replays to the same screens ($(LOOP_CHART_OUT)/m3/chart-7.md)"
	@out=$$($(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json '{"what":"cellcheck","seed":7}' sim/tools/loop_chart_probe.ail | tail -1); \
	  pin="cellcheck far=0 farIds=0 pool=6 heardNow=0 ball400=377"; \
	  case "$$pin" in *PIN*) echo "$$out"; echo "loop-real-chart: FAIL CC-16 cellcheck pin still has placeholder ($$pin)"; exit 1 ;; esac; \
	  test "$$out" = "$$pin" || { echo "$$out"; echo "loop-real-chart: FAIL CC-16 cellcheck"; exit 1; }; \
	  echo "loop-real-chart: $$out"
	@mkdir -p $(LOOP_CHART_OUT)/m4; rm -f $(LOOP_CHART_OUT)/m4/chart-7.*
	@printf 'b\nm\n1\nl\nq\n' | $(LOOP_TUI_RUN) --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"chart\",\"pace\":0,\"cols\":60,\"rows\":30,\"out\":\"$(LOOP_CHART_OUT)/m4\",\"profile\":\"default\",\"setup\":\"canon-standard\",\"universe\":\"select\",\"build\":\"chart\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"reach-100pc-4\"}" sim/tools/loop_play.ail > $(LOOP_CHART_OUT)/m4/stdout.txt 2> $(LOOP_CHART_OUT)/m4/stderr.txt || { tail -5 $(LOOP_CHART_OUT)/m4/stderr.txt; echo "loop-real-chart: FAIL the reach-100pc-4 scripted game"; exit 1; }
	@head -1 $(LOOP_CHART_OUT)/m4/chart-7.ndjson | grep -q '"stars":"reach-100pc-4"' || { echo "loop-real-chart: FAIL the reach-100pc-4 header does not name its catalogue"; exit 1; }
	@grep -q "The ship's star catalogue" $(LOOP_CHART_OUT)/m4/chart-7.md || { echo "loop-real-chart: FAIL no catalogue event at the reach-100pc-4 opening"; exit 1; }
	@tr '\n' ' ' < $(LOOP_CHART_OUT)/m4/chart-7.md | tr -s ' ' | grep -q "It also holds the 1,578 planets astronomers have found around 1,060 of these stars (NASA Exoplanet Archive, November 2026)." || { echo "loop-real-chart: FAIL no planet sentence at the reach-100pc-4 opening"; exit 1; }
	@! grep -q "far:" $(LOOP_CHART_OUT)/m4/chart-7.md || { echo "loop-real-chart: FAIL a far-field id on the reach-100pc-4 screen"; exit 1; }
	@! grep -q "farbio:" $(LOOP_CHART_OUT)/m4/chart-7.md || { echo "loop-real-chart: FAIL a farbio id on the reach-100pc-4 screen"; exit 1; }
	@! grep -q "syn1:" $(LOOP_CHART_OUT)/m4/chart-7.md || { echo "loop-real-chart: FAIL a raw syn1: id on the reach-100pc-4 screen"; exit 1; }
	@! grep -q "nasa-ps:" $(LOOP_CHART_OUT)/m4/chart-7.md || { echo "loop-real-chart: FAIL a raw nasa-ps: id on the reach-100pc-4 screen"; exit 1; }
	@$(LOOP_TUI_RUN) --entry replay --args-json "{\"run\":\"$(LOOP_CHART_OUT)/m4/chart-7.ndjson\",\"profile\":\"default\",\"setup\":\"\"}" sim/tools/loop_play.ail > $(LOOP_CHART_OUT)/m4/replay.log 2>&1 || { tail -5 $(LOOP_CHART_OUT)/m4/replay.log; echo "loop-real-chart: FAIL the reach-100pc-4 run did not replay"; exit 1; }
	@grep -q "identical" $(LOOP_CHART_OUT)/m4/replay.log || { cat $(LOOP_CHART_OUT)/m4/replay.log; echo "loop-real-chart: FAIL the reach-100pc-4 replay differs"; exit 1; }
	@echo "loop-real-chart: a reach-100pc-4 game (seed 7, canon-standard, 60 columns) records its catalogue and replays to the same screens ($(LOOP_CHART_OUT)/m4/chart-7.md)"
	@out=$$($(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json '{"what":"planetcheck","seed":7}' sim/tools/loop_chart_probe.ail | tail -1); \
	  pin="planetcheck planets=1578 hosts=1060 in59=279 band=1299 proxima=proxima-b,proxima-c,proxima-d trappist=7 synthAtHosts=0 uninhabitable=1561"; \
	  test "$$out" = "$$pin" || { echo "$$out"; echo "loop-real-chart: FAIL EX-13 planetcheck"; exit 1; }; \
	  echo "loop-real-chart: $$out"

loop-chart-probe: ## loop-real-chart: the measured opening's cost, piece by piece, on the VM (a measurement, never a gate)
	@sh tools/starmap_assets.sh verify >/dev/null 2>&1 || sh tools/starmap_assets.sh fetch >/dev/null
	@for w in load truth1 truth2 truth targets radio truth4 targets4 radio4 hosts34 cellpool records scan game; do \
	  /usr/bin/time -p $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json "{\"what\":\"$$w\",\"seed\":7}" sim/tools/loop_chart_probe.ail 2> $(SCRATCH)/loop-chart-probe.time | tail -1; \
	  echo "  $$(grep -E '^(real|user)' $(SCRATCH)/loop-chart-probe.time | paste -sd' ' -)"; \
	done

# A report (D-219, controller's list, about 4 min): the shape is checked (DR-12), the numbers are
# read. Every selected universe's list is shorter than the dish's reach, so its region is empty.
loop-far-beacons: ## loop-dish-physics-reach DR-12: far beacon builders and records per seed x {select, pure}, and the pure openings' cost
	@mkdir -p $(SCRATCH)
	@sh tools/starmap_assets.sh verify >/dev/null 2>&1 || sh tools/starmap_assets.sh fetch >/dev/null || { echo "loop-far-beacons: FAIL the starmap assets are missing (make starmap-assets)"; exit 1; }
	@$(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json '{"what":"farbeacons","seed":0}' sim/tools/loop_chart_probe.ail > $(SCRATCH)/loop-far-beacons.txt || { tail -5 $(SCRATCH)/loop-far-beacons.txt; echo "loop-far-beacons: FAIL the probe"; exit 1; }
	@cat $(SCRATCH)/loop-far-beacons.txt
	@n=$$(grep -c '^farbeacons seed=' $(SCRATCH)/loop-far-beacons.txt); \
	  test "$$n" = 24 || { echo "loop-far-beacons: FAIL DR-12: $$n rows, not 24"; exit 1; }; \
	  bad=$$(grep '^farbeacons seed=' $(SCRATCH)/loop-far-beacons.txt | grep ' mode=select ' | grep -v ' region=empty '); \
	  test -z "$$bad" || { echo "$$bad"; echo "loop-far-beacons: FAIL DR-12: a selected universe's region is not empty"; exit 1; }; \
	  tail -1 $(SCRATCH)/loop-far-beacons.txt | grep -q '^farbeacons-summary rows=24 ' || { echo "loop-far-beacons: FAIL DR-12: the last line is not the 24-row summary"; exit 1; }; \
	  echo "loop-far-beacons: DR-12 24 rows and a summary; every selected universe's region is empty"
	@for s in 18 34; do \
	  /usr/bin/time -p $(LOOP_RUN) --bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json "{\"what\":\"farcost\",\"seed\":$$s}" sim/tools/loop_chart_probe.ail 2> $(SCRATCH)/loop-far-cost.time | tail -1; \
	  echo "  $$(grep -E '^(real|user)' $(SCRATCH)/loop-far-cost.time | paste -sd' ' -)"; \
	done
