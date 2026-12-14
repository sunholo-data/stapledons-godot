# R3-LOOP-LAB A1 (design_docs/planned/r3/loop-lab.md §6; sprint loop-lab-sprint.md A1a-A1c): agent
# captains. They play the screens a person sees through the TUI's machine step mode
# (`loop_play --entry step`) and think aloud; ai/tools/loop_agent.ail is the harness. This sprint
# runs only the in-repo stub provider: no network, no spend. Live models are A3 (OQ6); PROVIDER and
# MODEL are the seam, and any provider but stub or replay is refused before the first step.
#
#   make loop-step-test                        A1a: stepEqualsInteractive, with the step round trip
#   make loop-agent-test                       A1b (AC12): unit checks, a stub captain plays seed 7
#                                              to an ending, then replays offline byte for byte
#   make loop-agents SEEDS=7 BRIEFS=all        a batch: decision logs and playtest-<commit>.md
#   make loop-agent-replay LOG=<decisions>     replay one recorded run with no provider
#   make loop-screens A=default B=lean SEEDS=1..16 PROVIDER=stub
#                                              A1c (AC13): the screen experiment, screens-<commit>.md
#   make loop-screens-check                    A1c: two experiments write byte-identical reports
#
# Every target is headless and CPU only. A step call replays the run file from the start, about 2 s
# on the Studio (mostly compiling the sim package), so batches run JOBS captains at once.

LOOP_AGENT_AILANG := $(if $(filter ailang,$(AILANG)),$(or $(wildcard $(CURDIR)/runtime/bin/ailang),$(AILANG)),$(AILANG))
LOOP_AGENT_RUN = env -u AI_LIVE $(LOOP_AGENT_AILANG) run --quiet --package-dir ai --caps IO,FS,Process,Clock --process-timeout 300s
LOOP_AGENT_TOOL := ai/tools/loop_agent.ail
LOOP_AGENT_DIR := design_docs/playtests/loop-lab
LOOP_AGENT_TMP = $(SCRATCH)/loop-agent
LOOP_AGENT_FIX := tests/fixtures/loop
LOOP_BRIEFS_ALL := beacon-sprinter ark-shepherd earth-tethered archive-loyalist archive-skeptic adaptive-opportunist first-timer
PROVIDER ?= stub
MODEL ?=
BRIEFS ?= all
SEEDS ?= 7
MAX_STEPS ?= 150
JOBS ?= 8
DATE ?= $(shell date +%Y%m%d)
A ?= default
B ?= lean
LOOP_AGENT_COMMIT = $(shell git rev-parse --short HEAD)
LOOP_AGENT_STDERR = grep -v -e VER001 -e 'stdlib version skew' -e 'regenerate the lock'

# SEEDS is a list ("1 2 7") or a range ("1..16"); BRIEFS is a list or "all".
loop_seeds = $(if $(findstring ..,$(SEEDS)),$(shell seq $(word 1,$(subst .., ,$(SEEDS))) $(word 2,$(subst .., ,$(SEEDS)))),$(SEEDS))
loop_briefs = $(if $(filter all,$(BRIEFS)),$(LOOP_BRIEFS_ALL),$(BRIEFS))
comma := ,
empty :=
space := $(empty) $(empty)
loop_json_ints = [$(subst $(space),$(comma),$(strip $(1)))]
loop_json_strs = [$(subst $(space),$(comma),$(patsubst %,"%",$(strip $(1))))]

# One captain: $(1) brief, $(2) seed, $(3) profile, $(4) run dir, $(5) decision log, $(6) provider, $(7) recorded log (replay)
loop_agent_args = {"ailang":"$(LOOP_AGENT_AILANG)","seed":$(2),"setup":"standard","profile":"$(3)","brief":"$(1)","briefs":"data/loop/briefs","provider":"$(6)","model":"$(MODEL)","stub":"$(LOOP_AGENT_FIX)/agent_stub.json","fields":"$(LOOP_AGENT_FIX)/agent_fields.json","replay":"$(7)","out":"$(4)","log":"$(5)","timings":"$(4)/$(1)-$(2)-$(3).timings.tsv","max_steps":$(MAX_STEPS)}

.PHONY: loop-step-test loop-step-recovery loop-agent-unit loop-agent-test loop-agents loop-agent-replay loop-screens loop-agent-one

# Eval F1: the run record (.ndjson) is authoritative. A step call never resets a run, never
# shortens its record and never writes over a transcript it does not reproduce: a lost key log is
# rebuilt from the record's inputs, a key log that disagrees with the record is refused, and a
# refusal writes nothing. Cases: (a) a completed run with its transcript and no .keys, (b) the same
# without the transcript, (c) a stale .keys, (d) a run cut short (no .keys) continues where it was.
# Each run gets a fresh scratch directory (recovery-<pid>), so nothing is cleaned up first.
loop-step-recovery: ## R3-LOOP-LAB eval F1: step against a run with a missing or stale .keys continues it or refuses; never resets, shortens or overwrites it
	@d=$(LOOP_AGENT_TMP)/recovery-$$$$; mkdir -p $$d; g=$(LOOP_TUI_FIX)/tui_golden; fail() { echo "loop-step-recovery: FAIL $$* (files in $$d)"; exit 1; }; \
	step() { $(LOOP_TUI_RUN) --entry step --args-json "{\"run\":\"$$1\",\"key\":\"$$2\",\"seed\":7,\"setup\":\"standard\",\"profile\":\"default\",\"any\":$$3}" sim/tools/loop_play.ail 2>> $$d/stderr.txt; }; \
	cp $$g.ndjson $$d/a.ndjson; cp $$g.md $$d/a.md; \
	out=$$(step $$d/a.ndjson "" false); echo "$$out" | grep -q '"ended":true' || fail "(a) a completed run with no .keys did not answer as ended: $$(echo "$$out" | cut -c1-200)"; \
	echo "$$out" | grep -q 'chronicle' || fail "(a) the screen is not the run's ending"; \
	cmp -s $$d/a.ndjson $$g.ndjson && cmp -s $$d/a.md $$g.md && test ! -e $$d/a.keys || fail "(a) a read-only step changed the run files"; \
	out=$$(step $$d/a.ndjson "b" true); \
	cmp -s $$d/a.ndjson $$g.ndjson && cmp -s $$d/a.md $$g.md && test ! -e $$d/a.keys || fail "(a) a step overwrote a transcript the rebuilt key log does not reproduce"; \
	echo "$$out" | grep -q '"error"' || fail "(a) writing over an unreproduced transcript was not refused: $$(echo "$$out" | cut -c1-200)"; \
	cp $$g.ndjson $$d/b.ndjson; \
	out=$$(step $$d/b.ndjson "" false); echo "$$out" | grep -q '"ended":true' || fail "(b) no .keys and no transcript: not answered as ended"; \
	out=$$(step $$d/b.ndjson "b" true); echo "$$out" | grep -q '"ended":true' || fail "(b) a look after the ending: $$(echo "$$out" | cut -c1-200)"; \
	cmp -s $$d/b.ndjson $$g.ndjson || fail "(b) the run record changed"; test -s $$d/b.keys || fail "(b) the key log was not rebuilt"; \
	out=$$(step $$d/b.ndjson "" false); echo "$$out" | grep -q '"ended":true' || fail "(b) the rebuilt key log does not replay to the ending"; \
	cp $$g.ndjson $$d/c.ndjson; cp $$g.md $$d/c.md; printf '"1"\n"c"\n' > $$d/c.keys; \
	out=$$(step $$d/c.ndjson "" false); echo "$$out" | grep -q '"error"' || fail "(c) a stale .keys was not refused: $$(echo "$$out" | cut -c1-200)"; \
	cmp -s $$d/c.ndjson $$g.ndjson && cmp -s $$d/c.md $$g.md || fail "(c) a refused step changed the run files"; \
	head -5 $$g.ndjson > $$d/d.ndjson; cp $$d/d.ndjson $$d/d-before.ndjson; \
	out=$$(step $$d/d.ndjson "" false); echo "$$out" | grep -q '"ended":false' || fail "(d) a run cut short is not active"; \
	echo "$$out" | grep -q '"key":"2","kind":"survey"' || fail "(d) the run did not resume at its arrival (no survey keys): $$(echo "$$out" | cut -c1-300)"; \
	out=$$(step $$d/d.ndjson "2" false); head -5 $$d/d.ndjson > $$d/d-head.ndjson; cmp -s $$d/d-head.ndjson $$d/d-before.ndjson || fail "(d) the record's history was rewritten"; \
	test "$$(wc -l < $$d/d.ndjson | tr -d ' ')" = 6 && tail -1 $$d/d.ndjson | grep -q '"key":"2"' || fail "(d) the accepted key did not extend the record: $$(cat $$d/d.ndjson)"; \
	echo "loop-step-recovery: PASS (a) completed run, no .keys: answered as ended, nothing written, an unreproduced transcript never overwritten; (b) key log rebuilt from the record, record unchanged; (c) stale .keys refused, nothing written; (d) a run cut short continues and its record only grows"

# A1a: the golden key script through step, call by call, equals the interactive line-mode
# transcript and run file; the round trip per step is printed and kept in timings.tsv.
loop-step-test: loop-step-recovery
loop-step-test: ## R3-LOOP-LAB A1a: stepEqualsInteractive (the golden key script through loop_play --entry step = the line-mode transcript), step round trip timed
	@out=$(LOOP_AGENT_TMP)/stepcheck; rm -rf $$out; mkdir -p $$out; \
	$(LOOP_AGENT_RUN) --entry stepCheck --args-json '{"ailang":"$(LOOP_AGENT_AILANG)","script":"$(LOOP_TUI_FIX)/tui_script.txt","golden":"$(LOOP_TUI_FIX)/tui_golden.md","golden_run":"$(LOOP_TUI_FIX)/tui_golden.ndjson","out":"'$$out'","timings":"'$$out'/timings.tsv"}' $(LOOP_AGENT_TOOL) 2> $$out/stderr.txt; rc=$$?; \
	$(LOOP_AGENT_STDERR) $$out/stderr.txt; exit $$rc

loop-agent-unit: ## R3-LOOP-LAB A1b: ailang check --package ai and the harness's pure checks (prompt, validation, retry, fallback, stub, replay)
	@mkdir -p $(LOOP_AGENT_TMP)
	@$(LOOP_AGENT_AILANG) check --package ai > $(LOOP_AGENT_TMP)/check-ai.log 2>&1 || { tail -20 $(LOOP_AGENT_TMP)/check-ai.log; echo "loop-agent-unit: FAIL ailang check --package ai"; exit 1; }
	@cd ai && env -u AI_LIVE $(LOOP_AGENT_AILANG) test tools/loop_agent_test.ail > ../$(LOOP_AGENT_TMP)/unit.log 2>&1; rc=$$?; cd ..; \
	  grep -E 'tests:' $(LOOP_AGENT_TMP)/unit.log | sed 's/^/loop-agent-unit: /'; test $$rc = 0 || { grep -B1 -A3 '✗' $(LOOP_AGENT_TMP)/unit.log | head -30; exit 1; }

# One captain run (used by the batches): BRIEF, SEED, PROFILE, OUTDIR, LOG, PROVIDER, REPLAY.
loop-agent-one:
	@mkdir -p $(OUTDIR); rm -f $(OUTDIR)/$(BRIEF)-$(SEED)-$(PROFILE).ndjson $(OUTDIR)/$(BRIEF)-$(SEED)-$(PROFILE).md $(OUTDIR)/$(BRIEF)-$(SEED)-$(PROFILE).keys; \
	$(LOOP_AGENT_RUN) --entry play --args-json '$(call loop_agent_args,$(BRIEF),$(SEED),$(PROFILE),$(OUTDIR),$(LOG),$(PROVIDER),$(REPLAY))' $(LOOP_AGENT_TOOL) 2> $(OUTDIR)/$(BRIEF)-$(SEED)-$(PROFILE).stderr; rc=$$?; \
	$(LOOP_AGENT_STDERR) $(OUTDIR)/$(BRIEF)-$(SEED)-$(PROFILE).stderr; exit $$rc

# AC12: a stub captain plays seed 7 to an ending; the run then replays from its decision log with
# no provider (provider replay: the stub fixture is not even read), byte for byte (run file,
# transcript, key log and decision log); and the run file replays through the TUI's own
# play-replay with no AI at all.
loop-agent-test: loop-agent-unit ## R3-LOOP-LAB A1b (AC12): a stub captain plays seed 7 to an ending; the run replays offline from its recording byte-identically
	@t=$(LOOP_AGENT_TMP)/agent-test; rm -rf $$t; mkdir -p $$t/live $$t/replay; \
	$(MAKE) --no-print-directory loop-agent-one BRIEF=archive-loyalist SEED=7 PROFILE=default OUTDIR=$$t/live LOG=$$t/live/decisions.ndjson PROVIDER=stub REPLAY= || exit 1; \
	grep -q '"kind":"end".*"ended":true' $$t/live/decisions.ndjson || { echo "loop-agent-test: FAIL the stub captain did not reach an ending"; exit 1; }; \
	grep -q '"provider":"stub"' $$t/live/decisions.ndjson && ! grep '"kind":"decision"' $$t/live/decisions.ndjson | grep -vq '"provider":"stub"' || { echo "loop-agent-test: FAIL a decision line is not labelled provider stub"; exit 1; }; \
	$(MAKE) --no-print-directory loop-agent-one BRIEF=archive-loyalist SEED=7 PROFILE=default OUTDIR=$$t/replay LOG=$$t/replay/decisions.ndjson PROVIDER=replay REPLAY=$$t/live/decisions.ndjson || exit 1; \
	for f in archive-loyalist-7-default.ndjson archive-loyalist-7-default.md archive-loyalist-7-default.keys; do \
	  cmp -s $$t/live/$$f $$t/replay/$$f || { echo "loop-agent-test: FAIL $$f differs between the stub run and its offline replay"; exit 1; }; done; \
	sed 's#/replay/#/live/#' $$t/replay/decisions.ndjson | cmp -s - $$t/live/decisions.ndjson || { echo "loop-agent-test: FAIL the replayed decision log differs from the recording"; exit 1; }; \
	$(MAKE) --no-print-directory play-replay RUN=$$t/live/archive-loyalist-7-default.ndjson > $$t/play-replay.txt 2>&1 || { cat $$t/play-replay.txt; echo "loop-agent-test: FAIL the agent's run file does not replay through play-replay"; exit 1; }; \
	echo "loop-agent-test: PASS stub captain (archive-loyalist, seed 7) reached an ending in $$(grep -c '"kind":"decision"' $$t/live/decisions.ndjson) decisions ($$(grep -o '"ending":"[^"]*"' $$t/live/decisions.ndjson)); offline replay from the decision log = byte-identical run file, transcript, keys and log; play-replay (no AI) identical"

# A batch: every brief on every seed, JOBS at a time. Decision logs go to $(LOOP_AGENT_DIR) as
# decisions-<date>-<brief>-<seed>.ndjson; run files to $(LOOP_AGENT_DIR)/runs/; the report to
# playtest-<commit>.md.
loop-agents: ## R3-LOOP-LAB A1b: a batch of agent captains (SEEDS=7 or 1..16, BRIEFS=all or a list, PROVIDER=stub, JOBS=8); decision logs and playtest-<commit>.md
	@mkdir -p $(LOOP_AGENT_DIR)/runs
	@for s in $(loop_seeds); do for b in $(loop_briefs); do echo "$$b $$s"; done; done | \
	  xargs -P $(JOBS) -n 2 sh -c '$(MAKE) --no-print-directory loop-agent-one BRIEF=$$0 SEED=$$1 PROFILE=default OUTDIR=$(LOOP_AGENT_DIR)/runs LOG=$(LOOP_AGENT_DIR)/decisions-$(DATE)-$$0-$$1.ndjson PROVIDER=$(PROVIDER) REPLAY=' || exit 1
	@cd $(LOOP_AGENT_DIR)/runs && for f in *.stderr; do test -f "$$f" && rm "$$f"; done; true
	@logs="$$(for s in $(loop_seeds); do for b in $(loop_briefs); do printf '"%s",' "$(LOOP_AGENT_DIR)/decisions-$(DATE)-$$b-$$s.ndjson"; done; done)"; \
	$(LOOP_AGENT_RUN) --entry playtest --args-json "{\"logs\":[$${logs%,}],\"out\":\"$(LOOP_AGENT_DIR)/playtest-$(LOOP_AGENT_COMMIT).md\",\"commit\":\"$(LOOP_AGENT_COMMIT)\",\"date\":\"$(DATE)\"}" $(LOOP_AGENT_TOOL) 2>&1 | $(LOOP_AGENT_STDERR)

loop-agent-replay: ## R3-LOOP-LAB A1b: replay LOG=<decision log> with no provider; the run file, transcript and log must come out identical
	@test -n "$(LOG)" || { echo "loop-agent-replay: give LOG=$(LOOP_AGENT_DIR)/decisions-<date>-<brief>-<seed>.ndjson"; exit 2; }
	@end=$$(grep '"kind":"end"' $(LOG)); b=$$(echo "$$end" | sed 's/.*"brief":"\([^"]*\)".*/\1/'); s=$$(echo "$$end" | sed 's/.*"seed":\([0-9]*\).*/\1/'); p=$$(echo "$$end" | sed 's/.*"profile":"\([^"]*\)".*/\1/'); \
	run=$$(echo "$$end" | sed 's/.*"run":"\([^"]*\)".*/\1/'); dir=$$(dirname $$run); t=$(LOOP_AGENT_TMP)/replay-$$b-$$s-$$p; rm -rf $$t; mkdir -p $$t; \
	$(MAKE) --no-print-directory loop-agent-one BRIEF=$$b SEED=$$s PROFILE=$$p OUTDIR=$$t LOG=$$t/decisions.ndjson PROVIDER=replay REPLAY=$(LOG) || exit 1; \
	for x in ndjson md keys; do cmp -s $$t/$$b-$$s-$$p.$$x $$dir/$$b-$$s-$$p.$$x || { echo "loop-agent-replay: FAIL $$b-$$s-$$p.$$x differs from $$dir"; exit 1; }; done; \
	sed "s#$$t/#$$dir/#" $$t/decisions.ndjson | cmp -s - $(LOG) || { echo "loop-agent-replay: FAIL the replayed decision log differs from $(LOG)"; exit 1; }; \
	echo "loop-agent-replay: $(LOG) replayed with no provider: run file, transcript, keys and decision log identical"

# A1c (AC13): every brief on every seed under profiles A and B. Decision logs and run files stay
# in scratch; only the report is kept: screens-<commit>.md. LOOP_SCREENS_OUT overrides the report
# path (the byte-stability check writes two and compares them).
LOOP_SCREENS_OUT ?= $(LOOP_AGENT_DIR)/screens-$(LOOP_AGENT_COMMIT).md
loop-screens: ## R3-LOOP-LAB A1c (AC13): screen experiment A=default B=lean SEEDS=1..16 PROVIDER=stub; writes screens-<commit>.md (decision changes, fields used/never used, wishes, stub-judge explanation check)
	@d=$(LOOP_AGENT_TMP)/screens; rm -rf $$d; mkdir -p $$d; \
	for p in $(A) $(B); do for s in $(loop_seeds); do for b in $(loop_briefs); do echo "$$b $$s $$p"; done; done; done | \
	  xargs -P $(JOBS) -n 3 sh -c '$(MAKE) --no-print-directory loop-agent-one BRIEF=$$0 SEED=$$1 PROFILE=$$2 OUTDIR='$$d' LOG='$$d'/decisions-$$0-$$1-$$2.ndjson PROVIDER=$(PROVIDER) REPLAY= > /dev/null' || exit 1; \
	$(LOOP_AGENT_RUN) --entry screens --args-json '{"a":"$(A)","b":"$(B)","seeds":$(call loop_json_ints,$(loop_seeds)),"briefs":$(call loop_json_strs,$(loop_briefs)),"dir":"'$$d'","fields":"$(LOOP_AGENT_FIX)/agent_fields.json","out":"$(LOOP_SCREENS_OUT)","commit":"$(LOOP_AGENT_COMMIT)"}' $(LOOP_AGENT_TOOL) 2>&1 | $(LOOP_AGENT_STDERR)

# AC13's stability half: the stub's screen report is byte-stable. Two full experiments on the same
# seeds (SEEDS=1..2 unless given) must write byte-identical reports carrying every section.
LOOP_SCREENS_CHECK_SEEDS = $(if $(filter command line,$(origin SEEDS)),$(SEEDS),1..2)
.PHONY: loop-screens-check
loop-screens-check: ## R3-LOOP-LAB A1c (AC13): loop-screens twice (SEEDS=1..2 unless given); the two reports must be byte-identical and carry every section
	@$(MAKE) --no-print-directory loop-screens SEEDS=$(LOOP_SCREENS_CHECK_SEEDS) LOOP_SCREENS_OUT=$(LOOP_AGENT_TMP)/screens-run1.md || exit 1
	@$(MAKE) --no-print-directory loop-screens SEEDS=$(LOOP_SCREENS_CHECK_SEEDS) LOOP_SCREENS_OUT=$(LOOP_AGENT_TMP)/screens-run2.md || exit 1
	@cmp $(LOOP_AGENT_TMP)/screens-run1.md $(LOOP_AGENT_TMP)/screens-run2.md || { echo "loop-screens-check: FAIL the report differs between two runs"; exit 1; }
	@for s in '## Where decisions differ' '## Fields used and never used' '## Wishes' '## Explanation check (stub judge: machinery only)' 'Provider: **stub**' 'never used'; do \
	  grep -qF "$$s" $(LOOP_AGENT_TMP)/screens-run1.md || { echo "loop-screens-check: FAIL the report has no '$$s'"; exit 1; }; done
	@echo "loop-screens-check: PASS two screen experiments wrote byte-identical reports with every section ($$(wc -c < $(LOOP_AGENT_TMP)/screens-run1.md | tr -d ' ') bytes)"
