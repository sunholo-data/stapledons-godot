# W9-1: Zero-lag star selection byte-identity & latency gate (sim/finder.ail, sim/protocol.ail).
.PHONY: finder-perf-test finder-perf-parity

FINDER_PERF_CLICKS ?= 25
FINDER_PERF_BUDGET_MS ?= 10.0

finder-perf-parity: ## W9-1: PreparedFinderCache & cached Session byte-identity on strict VM == interpreter
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry finderPerfVm --args-json 0 sim/finder_perf_test.ail > $(SCRATCH)/finder-perf-vm.txt || { echo "finder-perf-parity: FAIL (strict VM)"; exit 1; }
	@$(AILANG) run --quiet --package-dir sim --entry finderPerfVm --args-json 0 sim/finder_perf_test.ail > $(SCRATCH)/finder-perf-interp.txt || { echo "finder-perf-parity: FAIL (interpreter)"; exit 1; }
	@cmp $(SCRATCH)/finder-perf-vm.txt $(SCRATCH)/finder-perf-interp.txt || { echo "finder-perf-parity: FAIL strict VM != interpreter"; exit 1; }
	@test "$$(cat $(SCRATCH)/finder-perf-vm.txt)" = finder-perf-ok || { echo "finder-perf-parity: FAIL $$(cat $(SCRATCH)/finder-perf-vm.txt)"; exit 1; }
	@echo "finder-perf-parity: finderPerfVm finder-perf-ok (strict VM = interpreter)"

finder-perf-test: finder-perf-parity ## W9-1: 25 consecutive IPlan star clicks + speed drags at minor 20: 100% byte-identical AND < 10 ms/click on strict VM
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry finderPerfFull25 --args-json 0 sim/finder_perf_test.ail > $(SCRATCH)/finder-perf-25.txt || { echo "finder-perf-test: FAIL finderPerfFull25"; exit 1; }
	@test "$$(cat $(SCRATCH)/finder-perf-25.txt)" = finder-perf-25-ok || { echo "finder-perf-test: FAIL $$(cat $(SCRATCH)/finder-perf-25.txt)"; exit 1; }
	@echo "finder-perf-test: finderPerfFull25 finder-perf-25-ok (25 clicks + idle + time-advance byte-identical)"
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --caps IO --package-dir sim --entry finderPerfBench --args-json $(FINDER_PERF_CLICKS) sim/finder_perf_test.ail | \
	  perl -MTime::HiRes=time -ne 'chomp; my $$t = time; if (/^start$$/) { $$s = $$t; next } if (/^done (\d+) (\d+)$$/) { my ($$n, $$b) = ($$1, $$2); my $$ms = ($$t - $$s) * 1000.0; my $$avg = $$n > 0 ? $$ms / $$n : 999999.0; printf "finder-perf-test session: %d clicks in %.1f ms (%.2f ms/click, %d wire bytes; budget < %.1f ms/click)\n", $$n, $$ms, $$avg, $$b, $(FINDER_PERF_BUDGET_MS); exit((defined $$s && $$n == $(FINDER_PERF_CLICKS) && $$b > 0 && $$avg < $(FINDER_PERF_BUDGET_MS)) ? 0 : 1) } END { exit 1 unless defined $$s }'
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --strict-bytecode --caps IO --package-dir sim --entry finderEvidenceBench --args-json $(FINDER_PERF_CLICKS) sim/finder_perf_test.ail | \
	  perl -MTime::HiRes=time -ne 'chomp; my $$t = time; if (/^start$$/) { $$s = $$t; next } if (/^done (\d+) (\d+)$$/) { my ($$n, $$b) = ($$1, $$2); my $$ms = ($$t - $$s) * 1000.0; my $$avg = $$n > 0 ? $$ms / $$n : 999999.0; printf "finder-perf-test evidence: %d encodes in %.1f ms (%.2f ms/click, %d bytes; budget < %.1f ms/click)\n", $$n, $$ms, $$avg, $$b, $(FINDER_PERF_BUDGET_MS); exit((defined $$s && $$n == $(FINDER_PERF_CLICKS) && $$b > 0 && $$avg < $(FINDER_PERF_BUDGET_MS)) ? 0 : 1) } END { exit 1 unless defined $$s }'

test: finder-perf-test
strict parity: finder-perf-parity
