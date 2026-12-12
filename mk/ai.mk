# AI service foundation (sprint R1-AI-FOUNDATION, design ai-service-foundation).
# Included from the Makefile by its last line; every AI target lives here so the
# sprint changes one Makefile line. Uses AILANG and SCRATCH from the Makefile.

.PHONY: ai-loopback ai-key-check ai-relay replay-noai ai-session-record ai-test strict-ai markers-mutants deps-ai ai-pkg-test ai-stub ai-stub-record ai-mutants ai-adapter ai-adapter-record replay-compat record-mutants ai-godot ai-bridge-mutants

test: ai-test

ai-test: deps-ai strict-ai ai-pkg-test ai-stub ai-adapter ai-loopback ai-key-check replay-compat ai-godot ai-relay replay-noai   ## AI foundation checks that run without a GPU window or a key

# AC7 (part): the pure marker grammar runs entirely on the bytecode VM and prints
# byte for byte what the interpreter prints; its last line is markers-ok. The
# emotion list it prints must equal the keys of data/ai/emotion_styles.json, in order.
strict-ai:         ## AI pure modules on the strict VM == interpreter (markersVm, aiVm)
	@mkdir -p $(SCRATCH)
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry markersVm --args-json 0 sim/markers_test.ail > $(SCRATCH)/markers-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry markersVm --args-json 0 sim/markers_test.ail > $(SCRATCH)/markers-interp.txt
	@cmp $(SCRATCH)/markers-vm.txt $(SCRATCH)/markers-interp.txt && test "$$(tail -1 $(SCRATCH)/markers-vm.txt)" = "markers-ok" && \
	  echo "strict markersVm: $$(tail -1 $(SCRATCH)/markers-vm.txt), $$(wc -l < $(SCRATCH)/markers-vm.txt | tr -d ' ') lines, digest $$(shasum -a 256 $(SCRATCH)/markers-vm.txt | cut -c1-16) (strict VM = interpreter)"
	@want=$$(sed -n 's/^emotions //p' $(SCRATCH)/markers-vm.txt); \
	got=$$(python3 -c "import json; d=json.load(open('data/ai/emotion_styles.json')); assert all(isinstance(v, str) and v.strip() for v in d.values()); print(','.join(d))"); \
	echo "emotion_styles.json keys: $$got"; [ -n "$$want" ] && [ "$$got" = "$$want" ]
	@# aiVm (AI.2, AI.3): open, cancel, expiry, ids, seeds and record validation over a scripted 2.1 session; last line ai-ok
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry aiVm --args-json 0 sim/ai_test.ail > $(SCRATCH)/ai-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry aiVm --args-json 0 sim/ai_test.ail > $(SCRATCH)/ai-interp.txt
	@cmp $(SCRATCH)/ai-vm.txt $(SCRATCH)/ai-interp.txt && test "$$(tail -1 $(SCRATCH)/ai-vm.txt)" = "ai-ok" && \
	  echo "strict aiVm: $$(tail -1 $(SCRATCH)/ai-vm.txt), $$(wc -l < $(SCRATCH)/ai-vm.txt | tr -d ' ') lines, digest $$(shasum -a 256 $(SCRATCH)/ai-vm.txt | cut -c1-16) (strict VM = interpreter)"
	@# aiWireVm (AI.4, AI.5): the service's pure modules (key, route, wire, prompt, spend, reply, voice, stub handler); last line ai-wire-ok
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir ai --entry aiWireVm --args-json 0 ai/vm_test.ail > $(SCRATCH)/ai-wire-vm.txt
	@$(AILANG) run --quiet --package-dir ai --entry aiWireVm --args-json 0 ai/vm_test.ail > $(SCRATCH)/ai-wire-interp.txt
	@cmp $(SCRATCH)/ai-wire-vm.txt $(SCRATCH)/ai-wire-interp.txt && test "$$(tail -1 $(SCRATCH)/ai-wire-vm.txt)" = "ai-wire-ok" && \
	  echo "strict aiWireVm: $$(tail -1 $(SCRATCH)/ai-wire-vm.txt), $$(wc -l < $(SCRATCH)/ai-wire-vm.txt | tr -d ' ') lines, digest $$(shasum -a 256 $(SCRATCH)/ai-wire-vm.txt | cut -c1-16) (strict VM = interpreter)"

# ---------------------------------------------------------------- AI.4: the ai/ service package
# The service is its own package with its own lock (it imports nothing from sim/, ailang#1498).
# Runs first in ai-test: on a clean machine `ailang lock` also fills the package cache (gemini_live).
deps-ai:           ## ai/ailang.lock is current (cd ai && ailang lock changes nothing but generated_at)
	cd ai && $(AILANG) lock
	@git diff --exit-code -I '"generated_at"' ai/ailang.lock; rc=$$?; git checkout -q ai/ailang.lock 2>/dev/null; exit $$rc

ai-pkg-test:       ## the service package type-checks and its tests pass (key, route, wire, stub, spend, prompt, reply, voice, live); no sim import, no key text
	@# kept beside test --package for its STRICT_FALLBACK_001 (empty-Ok) gate
	$(AILANG) check --package ai
	cd ai && $(AILANG) test --package .
	@! grep -nE '^import .*(\.\./sim|stapledons/sim)' ai/*.ail || { echo "ai/ must not import sim/ (ailang#1498)"; exit 1; }
	@! grep -rnE --exclude-dir=.ailang 'AIza|sk-or-' ai data/ai tests/ai || { echo "key-shaped text (AIza, sk-or-) in the AI service files"; exit 1; }
	@echo "ai-pkg-test: ai/ imports nothing from sim/; no AIza or sk-or- text in ai/, data/ai/, tests/ai/"

# AC8: the stub service with --caps IO,FS only (it cannot read env, reach the network or call a
# model) over tests/ai/requests.ndjson, once per key set: both keys, Gemini only, none, both in
# text-only mode, and both at the player's minimum ceiling (budget; entry `session`). Each run's
# stdout must equal its golden (the hello's cache_dir is written as $AI_S, so the goldens do not
# depend on SCRATCH); VM and interpreter must print the same bytes and write the same cache; the
# cache (blobs, index.ndjson, usage.ndjson) must equal tests/ai/cache.SHA256SUMS with no extra
# file. Cache invariants: no *.tmp left; one index line and one usage line (provider, route,
# model) per ok result. requests.ndjson holds two blank lines mid-stream: they are skipped.
# AC6 part: every text blob's name is its body's sha256 by `shasum -a 256` (an independent
# reference), and every text result's sha256 names one of those blobs.
AI_S := $(SCRATCH)/ai
AI_SETS := both gemini none textonly budget
AI_RUN = $(AILANG) run --quiet --package-dir ai --caps IO,FS
ai_comma := ,
ai_keys = $(if $(filter both textonly budget,$(1)),"gemini"$(ai_comma)"openrouter",$(if $(filter gemini,$(1)),"gemini"))
ai_cfg = {"provider":"$(2)","keys_present":[$(call ai_keys,$(1))],"text_only":$(if $(filter textonly,$(1)),true,false),"cache_dir":"$(AI_S)/cache/$(1)","routing":"data/ai/routing.json","fixtures":"ai/fixtures"$(if $(filter budget,$(1)),$(ai_comma)"ceiling_usd":0.05$(ai_comma)"spent":[])}
# Runs every key set on the VM (stdout, cache moved to vm/) then on the interpreter (cache/).
define ai_stub_runs
	@rm -rf $(AI_S) && mkdir -p $(AI_S)/vm
	@$(foreach s,$(AI_SETS),printf '%s' '$(call ai_cfg,$(s),stub)' > $(AI_S)/$(s).json;)
	@printf '%s' '$(call ai_cfg,both,gemini)' > $(AI_S)/live.json
	@for s in $(AI_SETS); do \
	  e=main; [ $$s = budget ] && e=session; \
	  env -u AI_LIVE $(AI_RUN) --entry $$e --bytecode --args-file $(AI_S)/$$s.json ai/service.ail < tests/ai/requests.ndjson > $(AI_S)/$$s.vm.out || exit 1; \
	  mv $(AI_S)/cache/$$s $(AI_S)/vm/$$s; \
	  env -u AI_LIVE $(AI_RUN) --entry $$e --args-file $(AI_S)/$$s.json ai/service.ail < tests/ai/requests.ndjson > $(AI_S)/$$s.interp.out || exit 1; \
	  sed 's|"cache_dir":"$(AI_S)/|"cache_dir":"$$AI_S/|' $(AI_S)/$$s.vm.out > $(AI_S)/$$s.norm.out; \
	done
endef
ai-stub:           ## AC8 + AC6 part: stub service over five key sets, goldens, cache sums and invariants, VM == interpreter
	$(ai_stub_runs)
	@for s in $(AI_SETS); do \
	  cmp $(AI_S)/$$s.vm.out $(AI_S)/$$s.interp.out && diff -r $(AI_S)/vm/$$s $(AI_S)/cache/$$s || { echo "ai-stub $$s: VM and interpreter differ"; exit 1; }; \
	  cmp $(AI_S)/$$s.norm.out tests/ai/results.$$s.golden.ndjson || { echo "ai-stub $$s: stdout differs from tests/ai/results.$$s.golden.ndjson"; exit 1; }; \
	  echo "ai-stub $$s: $$(wc -l < $(AI_S)/$$s.vm.out | tr -d ' ') lines == golden; routes $$(grep -o '"route":"[a-z]*"' $(AI_S)/$$s.vm.out | sort | uniq -c | tr -s ' ' | tr '\n' ' ')(VM = interpreter)"; \
	  ok=$$(grep -c '"status":"ok"' $(AI_S)/$$s.vm.out); d=$(AI_S)/cache/$$s; \
	  test -z "$$(find $$d -name '*.tmp')" || { echo "ai-stub $$s: a .tmp file is left in the cache"; exit 1; }; \
	  test "$$(cat $$d/index.ndjson 2>/dev/null | wc -l | tr -d ' ')" = "$$ok" || { echo "ai-stub $$s: index lines != $$ok ok results"; exit 1; }; \
	  test "$$(cat $$d/usage.ndjson 2>/dev/null | grep -c '"provider":"stub","route":"[a-z]*","model":"[^"]*"')" = "$$ok" || { echo "ai-stub $$s: usage lines != $$ok ok results"; exit 1; }; \
	done
	@echo "ai-stub cache: no .tmp left; one index line and one usage line (provider, route, model) per ok result in every set"
	@b=$(AI_S)/budget.vm.out; grep -q '"code":"budget","meta":{"provider":"stub","route":"gemini"}' $$b || { echo "ai-stub budget: no budget refusal"; exit 1; }; \
	  echo "ai-stub budget: $$(grep -c '"code":"budget"' $$b) requests refused budget at the 0.05 USD ceiling; last usage $$(tail -1 $(AI_S)/cache/budget/usage.ndjson | grep -o '"totals":{[^}]*}')"
	@cd $(AI_S)/cache && shasum -a 256 -c --quiet "$(CURDIR)/tests/ai/cache.SHA256SUMS" && \
	  test "$$(find . -type f | wc -l | tr -d ' ')" = "$$(wc -l < "$(CURDIR)/tests/ai/cache.SHA256SUMS" | tr -d ' ')" && \
	  echo "ai-stub cache: $$(find . -type f | wc -l | tr -d ' ') files == tests/ai/cache.SHA256SUMS, no extra file ($$(find . -name '*.ogg' | wc -l | tr -d ' ') voice clips)"
	@n=0; for f in $$(find $(AI_S)/cache -name '*.txt'); do \
	  h=$$(shasum -a 256 "$$f" | cut -c1-64); test "$$h" = "$$(basename $$f .txt)" || { echo "AC6: $$f hashes to $$h"; exit 1; }; n=$$((n+1)); done; \
	for h in $$(cat $(AI_S)/*.vm.out | grep -o '"kind":"text","sha256":"[0-9a-f]*"' | cut -d'"' -f8 | sort -u); do \
	  test -n "$$(find $(AI_S)/cache -name "$$h.txt")" || { echo "AC6: text result $$h has no blob"; exit 1; }; done; \
	echo "ai-stub AC6: $$n text blobs: the service's sha256 == shasum -a 256 for every one, incl. non-ASCII"
	@out=$$(printf '' | $(AI_RUN) --entry main --args-file $(AI_S)/both.json ai/service.ail); test -z "$$out" || { echo "service printed before any input: $$out"; exit 1; }
	@out=$$(printf '\n\n' | $(AI_RUN) --entry main --args-file $(AI_S)/live.json ai/service.ail); test -z "$$out" || { echo "bad config printed with no input: $$out"; exit 1; }
	@out=$$(printf '{"v":1,"type":"hello","want":{"major":1}}\n' | $(AI_RUN) --entry main --args-file $(AI_S)/live.json ai/service.ail); \
	  test "$$out" = '{"v":1,"type":"fatal","code":"config","detail":"config: provider gemini needs the live entry (--entry live)"}' || { echo "live provider not refused by the stub entry: $$out"; exit 1; }; \
	  echo "ai-stub: silent until the first input (also on a bad config); the stub entry refuses --provider gemini"

ai-stub-record:    ## regenerate the ai-stub goldens and cache sums (a reviewed diff; never in make test)
	$(ai_stub_runs)
	@for s in $(AI_SETS); do cp $(AI_S)/$$s.norm.out tests/ai/results.$$s.golden.ndjson; done
	@cd $(AI_S)/vm && find . -type f | sort | xargs shasum -a 256 > "$(CURDIR)/tests/ai/cache.SHA256SUMS"
	@echo "recorded: $$(ls tests/ai/results.*.golden.ndjson | tr '\n' ' ') and tests/ai/cache.SHA256SUMS ($$(wc -l < tests/ai/cache.SHA256SUMS | tr -d ' ') files)"

# AC9 (AI.5): the adapters without a network or a key. The lane runs under --ai-stub with
# --caps IO,FS,AI (no Net, no Env) and no key in its environment: the Gemini text adapter turns
# {"kind":"Wait"} into bad_output after three attempts, the image adapter turns the 1x1 PNG into a
# valid descriptor, the OpenRouter and TTS parsers decode the committed fixtures. Its stdout must
# equal tests/ai/adapter.golden.txt, and the prompts it writes tests/ai/prompts/*.golden.txt.
# Then the live entry's refusals with its declared --caps IO,FS,Env,Net,AI and --ai-no-adc.
# Clear both provider keys and AI_LIVE to check no GOOGLE_API_KEY, no OPENROUTER_API_KEY,
# neither key, and a fixture key without AI_LIVE=1.
AI_A := $(SCRATCH)/ai-adapter
AI_PURPOSES := line news archive probe crew_reply
AI_NOKEYS = env -u GOOGLE_API_KEY -u OPENROUTER_API_KEY -u AI_LIVE GOOGLE_APPLICATION_CREDENTIALS=/nonexistent
define ai_adapter_run
	@rm -rf $(AI_A) && mkdir -p $(AI_A)
	@printf '%s' '{"routing":"data/ai/routing.json","fixtures":"ai/fixtures","requests":"tests/ai/requests.ndjson","out":"$(AI_A)"}' > $(AI_A)/lane.json
	@$(AI_NOKEYS) $(AILANG) run --quiet --package-dir ai --caps IO,FS,AI --ai-stub --entry lane --args-file $(AI_A)/lane.json ai/adapter_lane.ail > $(AI_A)/lane.out
endef
ai_live = printf '{"v":1,"type":"hello","want":{"major":1}}\n' | $(AI_NOKEYS) $(1) $(AILANG) run --quiet --package-dir ai --caps IO,FS,Env,Net,AI --ai-no-adc --entry live --args-file $(AI_A)/$(2).json ai/service.ail
ai_fatal = {"v":1,"type":"fatal","code":"config","detail":"config: $(1)"}
ai-adapter:        ## AC9: adapters under --ai-stub (no Net), parsers on fixtures, prompt goldens, live refusals without keys
	$(ai_adapter_run)
	@cat $(AI_A)/lane.out; test "$$(tail -1 $(AI_A)/lane.out)" = "adapter-ok" && cmp $(AI_A)/lane.out tests/ai/adapter.golden.txt || { echo "ai-adapter: lane output differs from tests/ai/adapter.golden.txt"; exit 1; }
	@for p in $(AI_PURPOSES); do cmp $(AI_A)/prompts/$$p.txt tests/ai/prompts/$$p.golden.txt || { echo "ai-adapter: prompt $$p differs from its golden"; exit 1; }; done; \
	  echo "ai-adapter: prompts $(AI_PURPOSES) == tests/ai/prompts/*.golden.txt"
	@$(foreach p,gemini openrouter live,printf '%s' '{"provider":"$(p)","keys_present":[],"text_only":false,"cache_dir":"$(AI_A)/live","routing":"data/ai/routing.json","fixtures":"ai/fixtures","ceiling_usd":0.5,"spent":[]}' > $(AI_A)/$(p).json;)
	@out=$$($(call ai_live,,gemini)); test "$$out" = '$(call ai_fatal,provider gemini refused: GOOGLE_API_KEY is empty)' || { echo "live gemini without GOOGLE_API_KEY: $$out"; exit 1; }
	@out=$$($(call ai_live,,openrouter)); test "$$out" = '$(call ai_fatal,provider openrouter refused: OPENROUTER_API_KEY is empty)' || { echo "live openrouter without OPENROUTER_API_KEY: $$out"; exit 1; }
	@out=$$($(call ai_live,,live)); test "$$out" = '$(call ai_fatal,live needs GOOGLE_API_KEY or OPENROUTER_API_KEY)' || { echo "live without keys: $$out"; exit 1; }
	@out=$$($(call ai_live,GOOGLE_API_KEY=fixture-not-a-key,gemini)); test "$$out" = '$(call ai_fatal,live provider refused: AI_LIVE=1 is not set (attended sessions only))' || { echo "live without AI_LIVE=1: $$out"; exit 1; }
	@test ! -e $(AI_A)/live || { echo "a refused live start created its cache"; exit 1; }
	@echo "ai-adapter: live refused before any call without GOOGLE_API_KEY, without OPENROUTER_API_KEY, without both, and without AI_LIVE=1 (caps IO,FS,Env,Net,AI; keys cleared)"

# AI.7 (carried from the AI.5 evaluation): the std/net halves of the adapters, OpenRouter
# chat completions and Gemini TTS, against tests/fixtures/ai_loopback.py on 127.0.0.1 with fake
# keys in the env (cleared of anything real) and --caps IO,FS,Net,Env --net-allow-localhost
# --net-allow-http: no AI capability, no provider host allowed. The harness checks the URL paths,
# the Bearer and x-goog-api-key headers, the bodies, one retry after the "Wait" fixture, and
# that neither key reached the lane's stdout, stderr or any cache file (blobs, index, usage).
AI_L := $(SCRATCH)/ai-loopback
AI_FAKE_G := loopback-fake-gemini-7f3a
AI_FAKE_O := loopback-fake-openrouter-c41d
ai-loopback:       ## AI.5 leftover: OpenRouter + TTS POST halves against a loopback fixture server, fake keys never logged
	@rm -rf $(AI_L) && mkdir -p $(AI_L)
	@python3 tests/fixtures/ai_loopback.py serve $(AI_L) & \
	for i in $$(seq 100); do [ -f $(AI_L)/port ] && break; sleep 0.1; done; \
	printf '{"routing":"data/ai/routing.json","fixtures":"ai/fixtures","requests":"tests/ai/requests.ndjson","out":"$(AI_L)","base":"http://127.0.0.1:%s"}' "$$(cat $(AI_L)/port)" > $(AI_L)/lane.json; \
	env -u AI_LIVE GOOGLE_APPLICATION_CREDENTIALS=/nonexistent GOOGLE_API_KEY=$(AI_FAKE_G) OPENROUTER_API_KEY=$(AI_FAKE_O) \
	  $(AILANG) run --quiet --package-dir ai --caps IO,FS,Net,Env --net-allow-localhost --net-allow-http --entry loopback --args-file $(AI_L)/lane.json ai/loopback_lane.ail > $(AI_L)/lane.out 2> $(AI_L)/lane.err; rc=$$?; \
	touch $(AI_L)/stop; wait; cat $(AI_L)/lane.out | cut -c1-160; test $$rc = 0 && test "$$(tail -1 $(AI_L)/lane.out)" = "loopback-done"
	@python3 tests/fixtures/ai_loopback.py check $(AI_L) $(AI_FAKE_G) $(AI_FAKE_O)

# R3-AI-PANEL-V2 P1 (AC7): the key check (ai/check.ail) against the loopback: a good, a bad and an
# empty key per provider, and a closed port. Runs the same way AiBridge.check_plan() does, with env -i.
AI_K := $(SCRATCH)/ai-key-check
AI_FAKE_BAD := loopback-fake-bad-9e2b
AI_CLOSED := http://127.0.0.1:1
ai-key-check:      ## R3-AI-PANEL-V2: the free key check (ok, rejected, offline, no_key per provider); no files written, keys never printed
	@rm -rf $(AI_K) && mkdir -p $(AI_K)
	@printf '%s\n%s\n' $(AI_FAKE_G) $(AI_FAKE_O) > $(AI_K)/good_keys
	@printf '%s' $(AI_FAKE_G) > $(AI_K)/key_good_g; printf '%s' $(AI_FAKE_O) > $(AI_K)/key_good_o; \
	  printf '%s' $(AI_FAKE_BAD) > $(AI_K)/key_bad; : > $(AI_K)/key_empty; chmod 600 $(AI_K)/key_*
	@python3 tests/fixtures/ai_loopback.py serve $(AI_K) & \
	for i in $$(seq 100); do [ -f $(AI_K)/port ] && break; sleep 0.1; done; \
	base="http://127.0.0.1:$$(cat $(AI_K)/port)"; rc=0; \
	run() { env -i PATH="$$PATH" HOME="$$HOME" GOOGLE_APPLICATION_CREDENTIALS=/nonexistent \
	  $(AILANG) run --quiet --bytecode --package-dir ai --caps IO,FS,Net --net-allow-localhost --net-allow-http \
	  --entry check --args-json "{\"provider\":\"$$2\",\"key_file\":\"$(AI_K)/$$3\",\"base\":\"$$4\"}" ai/check.ail \
	  > $(AI_K)/$$1.out 2> $(AI_K)/$$1.err || rc=1; }; \
	run gemini_good gemini key_good_g $$base; run gemini_bad gemini key_bad $$base; \
	run gemini_closed gemini key_good_g $(AI_CLOSED); run gemini_empty gemini key_empty $$base; \
	run openrouter_good openrouter key_good_o $$base; run openrouter_bad openrouter key_bad $$base; \
	run openrouter_closed openrouter key_good_o $(AI_CLOSED); run openrouter_empty openrouter key_empty $$base; \
	touch $(AI_K)/stop; wait; test $$rc = 0 || { echo "ai-key-check: a check exited non-zero"; tail -3 $(AI_K)/*.err; exit 1; }
	@python3 tests/fixtures/ai_loopback.py checkkeys $(AI_K) $(AI_FAKE_G) $(AI_FAKE_O) $(AI_FAKE_BAD)

ai-adapter-record: ## regenerate tests/ai/adapter.golden.txt and the prompt goldens (a reviewed diff; never in make test)
	$(ai_adapter_run)
	@cp $(AI_A)/lane.out tests/ai/adapter.golden.txt; mkdir -p tests/ai/prompts
	@for p in $(AI_PURPOSES); do cp $(AI_A)/prompts/$$p.txt tests/ai/prompts/$$p.golden.txt; done
	@echo "recorded: tests/ai/adapter.golden.txt and tests/ai/prompts/{$(AI_PURPOSES)}.golden.txt"

# AI.4 and AI.5 mutation check (as markers-mutants): each mutant of the service's pure modules, applied to a
# scratch copy of ai/, must fail its named test.
ai-mutants:        ## AI.4, AI.5, AI.8, AI.9: route, key, stub, cache order, acts order, budget, wire, screen, prompt, live guard, core verify; each fails a named test
	@set -e; A=$$(command -v $(AILANG)); case "$$A" in /*) ;; *) A="$$PWD/$$A";; esac; \
	for m in \
	  'route.ail@else if !serves(h.provider, kind) then@else if false then@AI.4 routing config errors refused at start@route_test.ail' \
	  'check.ail@(code == 400 || code == 401 || code == 403) then "rejected"@(code == 400 || code == 401) then "rejected"@P1 gemini status: 200 ok, 400/401/403 rejected, else offline@check_test.ail' \
	  'check.ail@if provider != "gemini" && provider != "openrouter" then "offline"@if false then "offline"@P1 an unknown provider is never ok@check_test.ail' \
	  'route.ail@if member(h.provider, keys) && serves(h.provider, kind) then Via(h)@if serves(h.provider, kind) then Via(h)@AI.4 text routes to OpenRouter, else Gemini, else no_key@route_test.ail' \
	  'route.ail@if textOnly && isMedia(kind) then@if false then@AI.4 portrait, avatar and voice route to Gemini or no_key, never OpenRouter; text_only@route_test.ail' \
	  'key.ail@n >= 1 && n <= 32 &&@n >= 1 && n <= 33 &&@AI.4 cache key validation refuses each bad field@key_test.ail' \
	  'provider.ail@let n = if r.constraints.noNumerals then spelled(r.req) else r.req;@let n = r.req;@AI.4 stub text: words for numbers, first allowed emotion, trimmed, fixture cases@stub_test.ail' \
	  'provider.ail@pure func resultMeta(j: Job, prov: string, n: int, ms: int) -> Meta = { provider: prov, route: j.hop.provider,@pure func resultMeta(j: Job, prov: string, n: int, ms: int) -> Meta = { provider: prov, route: "stub",@AI.4 stub answers every route and stamps meta.route@stub_test.ail' \
	  'cache.ail@(if present then [] else [Write(tmp), Rename(tmp, path)])@(if present then [] else [Write(path)])@AI.5 blob writes: temp file, rename, then the index line@stub_test.ail' \
	  'provider.ail@{ acts: [blob, usage, result], ledger: after }@{ acts: [result, blob, usage], ledger: after }@AI.5 acts: blob and usage before the result@stub_test.ail' \
	  'provider.ail@if r.kind == "text" then 3 * cost(@if r.kind == "text" then cost(@AI.5 budget refused once the total would pass the ceiling@stub_test.ail' \
	  'spend.ail@estimate >= 0 && estimate <= l.ceiling - total(l)@0 <= l.ceiling - total(l)@AI.5 ledger per provider plus total; refused once the total would pass the ceiling@spend_test.ail' \
	  'wire.ail@"no_key", "text_only", "budget"@"no_key", "budget"@AI.4 ai/1 codecs round-trip every fixture both ways@wire_test.ail' \
	  'reply.ail@else if c.noNumerals && anyDigit(body) then Some("numeral")@else if false then Some("numeral")@AI.5 screen: grammar, palette, brackets, digits, display length@reply_test.ail' \
	  'prompt.ail@"Describe and feel; never judge the player'"'"'s choices or say whether a decision was right or wrong."@"Describe and feel."@AI.5 prompts carry the no-verdict guardrail, the palette, no_numerals and the cap@prompt_test.ail' \
	  'prompt.ail@"Speak in-world (D-67): @"Speak (D-67): @AI.5 prompts carry the no-verdict guardrail, the palette, no_numerals and the cap@prompt_test.ail' \
	  'reply.ail@else if outOfWorld(body) then Some("out_of_world")@else if false then Some("out_of_world")@R1-ARCHIVE-VOICE screen: frame breaks are out_of_world; in-world words and theories of its own pass@reply_test.ail' \
	  'reply.ail@["game", "games", "gameplay",@["simulation", "multiverse", "game", "games", "gameplay",@R1-ARCHIVE-VOICE screen: frame breaks are out_of_world; in-world words and theories of its own pass@reply_test.ail' \
	  'prompt.ail@Ok(sn) => if r.purpose == "archive" then@Ok(sn) => if false then@R1-ARCHIVE-VOICE the Archive prompt is its in-world boot record: persona, bounds, sensors, the question, no meta words@prompt_test.ail' \
	  'service.ail@else if !aiLive then Some(@else if false then Some(@AI.5 live refused without its key, without any key, or without AI_LIVE=1@live_test.ail' \
	  'provider.ail@{ acts: used ++ [Say(errOut(j.r, code, prov, j.hop.provider))], ledger: after }@{ acts: used ++ [Say(errOut(j.r, code, prov, j.hop.provider))], ledger: l }@AI.5 a failed live call is charged and logged before its error@stub_test.ail' \
	  'spend.ail@usd * 1000000000.0 + 0.5@usd * 1000000000.0@AI.5 prices and ceilings round to the nearest nano-dollar@spend_test.ail' \
	  'spend.ail@x * scale + 0.5@x * scale@AI.5 prices and ceilings round to the nearest nano-dollar@spend_test.ail' \
	  'reply.ail@ || contains(s, "7")@@AI.5 screen: grammar, palette, brackets, digits, display length@reply_test.ail' \
	  'reply.ail@Ok(j) => match get(j, "error") { Some(_) => None, None => Some({ tokensIn: inputTokensOf(body)@Ok(j) => match get(j, "error") { Some(_) => Some({ tokensIn: 0, tokensOut: 0 }), None => Some({ tokensIn: inputTokensOf(body)@AI.9 an unparsable but billed reply reports its tokens; error bodies are not billed@reply_test.ail' \
	  'tools/core_import.ail@cf("width", intToStr(a.w)), cf("height", intToStr(a.h))@cf("width", intToStr(a.h)), cf("height", intToStr(a.w))@AI.8 an index line from a fixture PNG: key, sha256, bytes, size, prompt hash, pinned source@tools/core_import_test.ail' \
	  'tools/core_import.ail@w: s.w, h: s.h,@w: s.h, h: s.w,@AI.8 an index line from a fixture PNG: key, sha256, bytes, size, prompt hash, pinned source@tools/core_import_test.ail' \
	  'tools/core_import.ail@else if e.n <= 0 then@else if e.n < 0 then@AI.8 verify: each bad index line is refused with its line and reason@tools/core_import_test.ail' \
	  'tools/core_import.ail@(coreNat(j, "width") <= 0 || coreNat(j, "height") <= 0)@(coreNat(j, "width") <= 0)@AI.8 verify: each bad index line is refused with its line and reason@tools/core_import_test.ail' \
	  'tools/core_import.ail@length(s) > 50 &&@length(s) > 49 &&@AI.8 verify: each bad index line is refused with its line and reason@tools/core_import_test.ail' \
	  'tools/core_import.ail@isLowerHex(substring(s, 8, 48), 40) &&@true &&@AI.8 verify: each bad index line is refused with its line and reason@tools/core_import_test.ail' \
	  'tools/core_import.ail@Some(x) => Err(x),@Some(_) => Ok(e),@AI.8 verify: each bad index line is refused with its line and reason@tools/core_import_test.ail' \
	  'tools/core_import.ail@if member(canonical(e.key), seen) then@if false then@AI.8 verify: each bad index line is refused with its line and reason@tools/core_import_test.ail' \
	  'tools/core_import.ail@else if coreStr(j, "origin") != "core" then@else if false then@AI.8 verify: each bad index line is refused with its line and reason@tools/core_import_test.ail' \
	  'tools/core_import.ail@Ok(es) => if sums == concat(@Ok(es) => if true || sums == concat(@AI.8 verify: SHA256SUMS must list exactly the index blobs and the index@tools/core_import_test.ail' \
	  'tools/core_import.ail@cf("input_sha256", cq(a.inputSha))@cf("input_sha256", cq(a.sha))@AI.8 an index line from a fixture PNG: key, sha256, bytes, size, prompt hash, pinned source@tools/core_import_test.ail' \
  'spend.ail@x :: r => charge(ledgerFrom(ceilingUsd, r), x.provider, x.nusd)@x :: r => ledgerFrom(ceilingUsd, r)@AI.9 a relaunched service starts its ledger from the session'"'"'s spend@spend_test.ail' \
  'spend.ail@else if x.nusd < 0 then@else if false then@AI.9 a relaunched service starts its ledger from the session'"'"'s spend@spend_test.ail' \
  'spend.ail@estimate >= 0 && estimate <= l.ceiling - total(l)@total(l) + estimate <= l.ceiling@AI.9 an absurd carried spend fails closed; admit never wraps@spend_test.ail' \
  'spend.ail@[] => [{ provider: p, nusd: capped(n) }]@[] => [{ provider: p, nusd: n }]@AI.9 an absurd carried spend fails closed; admit never wraps@spend_test.ail' \
  'spend.ail@nusd: capped(capped(x.nusd) + capped(n)) }@nusd: x.nusd + n }@AI.9 an absurd carried spend fails closed; admit never wraps@spend_test.ail' \
  'provider.ail@units: { tokensIn: 0, tokensOut: 0, calls: 0 }, nusd: j.est, ms: 0 }, charge(l, j.hop.provider, j.est))@units: { tokensIn: 0, tokensOut: 0, calls: 0 }, nusd: 0, ms: 0 }, charge(l, j.hop.provider, 0))@AI.9 a sent but unanswered call is charged at its cap; the reservation is the worst case@stub_test.ail' \
  'provider.ail@tokensOut: textCap(j.r), calls: 1 }@tokensOut: 0, calls: 1 }@AI.9 a sent but unanswered call is charged at its cap; the reservation is the worst case@stub_test.ail' \
  'provider.ail@originOf(j, prov, None, Some({ durationMs: c.durationMs, segmentsMs: c.segmentsMs, wavSha256: sha256Bytes(c.wav) }))@originOf(j, prov, None, None)@AI.10a a voice index line carries duration_ms and segments_ms; a WAV playback copy@stub_test.ail' \
  'provider.ail@side: Some({ ext: "wav", data: c.wav })@side: None@AI.10a a voice index line carries duration_ms and segments_ms; a WAV playback copy@stub_test.ail' \
  'tools/core_import.ail@(if e.wav == "" then "" else coreSumLine(e.wav, blobPath(e.sha, "wav")))@""@AI.10a a core voice ships its WAV playback copy: wav_sha256, SHA256SUMS, refusals@tools/core_import_test.ail' \
  'tools/core_import.ail@else if e.ext == "ogg" && (!isLowerHex(e.wav, 64) || e.ms <= 0) then@else if false then@AI.10a a core voice ships its WAV playback copy: wav_sha256, SHA256SUMS, refusals@tools/core_import_test.ail' \
  'tools/playback_verify.ail@if sha256Bytes(wav) != wavSha then@if false then@AI.10a the WAV playback copy re-encodes to its Ogg blob@tools/playback_verify_test.ail' \
  'tools/playback_verify.ail@Ok(ogg) => if sha256Bytes(ogg) != sha then@Ok(ogg) => if false then@AI.10a the WAV playback copy re-encodes to its Ogg blob@tools/playback_verify_test.ail' \
  'tools/playback_verify.ail@if durationMs(n, 24000, 1, 16) != ms then@if false then@AI.10a the WAV playback copy re-encodes to its Ogg blob@tools/playback_verify_test.ail' \
  'provider.ail@wavSha256: sha256Bytes(c.wav) }@wavSha256: sha256Bytes(c.ogg) }@AI.10a a voice index line carries duration_ms and segments_ms; a WAV playback copy@stub_test.ail' \
  'cache.ail@(match b.side { Some(sd) => sideOps(concat([dir, "/", blobPath(b.sha256, sd.ext)])), None => [] }) ++@@AI.5 blob writes: temp file, rename, then the index line@stub_test.ail'; do \
	  file=$${m%%@*}; rest=$${m#*@}; from=$${rest%%@*}; rest=$${rest#*@}; to=$${rest%%@*}; rest=$${rest#*@}; name=$${rest%%@*}; tfile=$${rest#*@}; \
	  rm -rf $(MUTANT_DIR) && mkdir -p $(MUTANT_DIR) && cp -R ai $(MUTANT_DIR)/ai; \
	  FROM="$$from" TO="$$to" perl -0pi -e 's/\Q$$ENV{FROM}\E/$$ENV{TO}/ or die "anchor not found: $$ENV{FROM}\n"' $(MUTANT_DIR)/ai/$$file; \
	  if (cd $(MUTANT_DIR)/ai && "$$A" test --no-color $$tfile > ../out.txt 2>&1); then \
	    echo "mutant SURVIVED: $$to"; exit 1; fi; \
	  grep -F "✗ $$name" $(MUTANT_DIR)/out.txt > /dev/null || { echo "mutant '$$to' did not fail '$$name'"; cat $(MUTANT_DIR)/out.txt; exit 1; }; \
	  echo "mutant killed: $$file '$$to' fails '$$name'"; \
	done

# AI.1 mutation check: each mutant of sim/markers.ail, applied to a scratch copy
# of sim/, must fail its named test. A mutant whose anchor no longer matches fails
# the target too, so the check cannot rot silently.
MUTANT_DIR := $(SCRATCH)/mutants
markers-mutants:   ## AI.1/AI.3: drop the [ ] refusal, the merge, the 16-segment cap, the invisible-only check; each fails a named test
	@set -e; A=$$(command -v $(AILANG)); case "$$A" in /*) ;; *) A="$$PWD/$$A";; esac; \
	for m in \
	  'if contains(line, "[") || contains(line, "]") then@if false then@AI.1 [ and ] refused anywhere' \
	  'if p.emotion == s.emotion then@if false then@AI.1 adjacent equal markers merge' \
	  'maxSegments() -> int = 16@maxSegments() -> int = 17@AI.1 at most 16 segments, counted after merging' \
	  'if tt == "" || invisibleOnly(tt) then@if tt == "" then@AI.3 a segment of invisible characters only is empty_segment'; do \
	  from=$${m%%@*}; rest=$${m#*@}; to=$${rest%%@*}; name=$${rest#*@}; \
	  rm -rf $(MUTANT_DIR) && mkdir -p $(MUTANT_DIR) && cp -R sim $(MUTANT_DIR)/sim; \
	  FROM="$$from" TO="$$to" perl -0pi -e 's/\Q$$ENV{FROM}\E/$$ENV{TO}/ or die "anchor not found: $$ENV{FROM}\n"' $(MUTANT_DIR)/sim/markers.ail; \
	  if (cd $(MUTANT_DIR)/sim && "$$A" test --no-color markers_test.ail > ../out.txt 2>&1); then \
	    echo "mutant SURVIVED: $$to"; exit 1; fi; \
	  grep -F "✗ $$name" $(MUTANT_DIR)/out.txt > /dev/null || { echo "mutant '$$to' did not fail '$$name'"; cat $(MUTANT_DIR)/out.txt; exit 1; }; \
	  echo "mutant killed: '$$to' fails test '$$name' ($$(grep -c '✗ AI.' $(MUTANT_DIR)/out.txt) AI tests fail)"; \
	done

# AC13 (AI.3): protocol 2.1 changed only the first lines of every 2.0 golden.
# Every log whose input is unchanged since the freeze (tests/replays/compat-2.0/)
# runs on the VM and the interpreter; with exactly the new fields stripped (hello
# minor, the params keys ai_max_open/ai_ttl_ticks, the full state's ai section)
# its bytes must equal the frozen 2.0 golden. Harness: tools/replay.py --compat.
replay-compat:     ## AC13: 2.1 output minus the new fields == the frozen 2.0 goldens (TICKS=2000 for the PR-sized session)
	AILANG="$(AILANG)" python3 tools/replay.py --compat $(if $(TICKS),--ticks $(TICKS))

# AI.3 mutation check (not in make test): each mutant of sim/ai.ail, applied to a
# scratch copy of sim/, must fail its named test in sim/ai_test.ail.
AI3_REFUSALS := AC3 record refusals fire on their fixtures and close the request (ai_unknown_req closes nothing)
record-mutants:    ## AI.3: voice variant compared, no numeral check, 65 lines, no dedupe, offsets not strict; each fails a named test
	@set -e; A=$$(command -v $(AILANG)); case "$$A" in /*) ;; *) A="$$PWD/$$A";; esac; \
	for m in \
	  'if want.kind == "voice" then getString(k, "variant") != None else@if false then true else@$(AI3_REFUSALS)' \
	  'c.noNumerals && hasDigit(r.body)@false@$(AI3_REFUSALS)' \
	  'contains(s, "5") || @@$(AI3_REFUSALS)' \
	  ' || contains(s, "9")@@$(AI3_REFUSALS)' \
	  'segments: x.segments})}, _ => st }@segments: x.segments})}, _ => {st | lines: keepLine(st.lines, {req: o.req, entityId: o.key.entityId, segments: []})} }@ai.lines keeps the last 64 accepted lines; ai_stale past them' \
	  'maxLines() -> int = 64@maxLines() -> int = 65@ai.lines keeps the last 64 accepted lines; ai_stale past them' \
	  'Some(es) => dedupe(es, [])@Some(es) => es@ai_open refusal order holds with a full queue; emotions deduplicated' \
	  'v > prev && v < dur@v >= prev && v < dur@$(AI3_REFUSALS)'; do \
	  from=$${m%%@*}; rest=$${m#*@}; to=$${rest%%@*}; name=$${rest#*@}; \
	  rm -rf $(MUTANT_DIR) && mkdir -p $(MUTANT_DIR) && cp -R sim $(MUTANT_DIR)/sim; \
	  FROM="$$from" TO="$$to" perl -0pi -e 's/\Q$$ENV{FROM}\E/$$ENV{TO}/ or die "anchor not found: $$ENV{FROM}\n"' $(MUTANT_DIR)/sim/ai.ail; \
	  if (cd $(MUTANT_DIR)/sim && "$$A" test --no-color ai_test.ail > ../out.txt 2>&1); then \
	    echo "mutant SURVIVED: $$to"; exit 1; fi; \
	  grep -F "✗ $$name" $(MUTANT_DIR)/out.txt > /dev/null || { echo "mutant '$$to' did not fail '$$name'"; tail -20 $(MUTANT_DIR)/out.txt; exit 1; }; \
	  echo "mutant killed: '$$to' fails test '$$name'"; \
	done

# ---------------------------------------------------------------- AI.6: AiBridge in Godot
# AC11 (bridge half): the real stub (--caps IO,FS) for the happy path, then the fake service
# (ai/tools/fake_service.ail, --caps IO) hanging, crashing, printing garbage or half lines, answering
# late or with the wrong major. Timeouts and backoffs are shortened in the test; defaults asserted.
ai-godot: import   ## AC11 bridge half: lazy launch, non-blocking relay, priority, timeouts, backoff, service_down
	@$(SCRIPT_GATE) ai-godot $(SCRATCH)/ai-godot.log 600 '^ai bridge: ok \([1-9][0-9]* passed, 0 failures; with faults\)$$' -- $(GODOT_SIM) --headless --path . --script tests/test_ai_bridge.gd -- --faults

ai-bridge-mutants: import   ## AI.6: AiBridge mutants (priority, timeout kill, backoff, window, assembly, ...); each fails a named check
	AILANG_BIN="$$(command -v $(AILANG))" sh tests/ai_bridge_mutants.sh "$(GODOT)" "$(SCRATCH)/bridge-mutants"

# ---------------------------------------------------------------- AI.7: AiRelay, AiCache, end to end
# AC10, AC14, AC18 and the routes check: the sim, AiRelay and the stub service (--caps IO,FS) record
# tests/replays/ai_stub_session.ndjson again through the tee and must reproduce it byte for byte; a
# cache hit records with no launch; the live launch (key files, no AI_LIVE) refuses at hello and no
# fixture key text reaches argv (ps), stdout, stderr, the session log or the library.
ai-relay: import   ## AC10/AC14/AC18: relay + cache end to end on the stub, key hygiene, routes
	@$(SCRIPT_GATE) ai-relay $(SCRATCH)/ai-relay.log 600 '^ai relay: ok \([1-9][0-9]* passed, 0 failures; [a-z0-9_, ]+\)$$' -- $(GODOT_SIM) --headless --path . --script tests/test_ai_relay.gd -- --news --key-hygiene --routes

# AC12 part: the visual replay path. Godot replays ai_stub_session through SimBridge with the relay in
# replay mode; every state line must equal this arch's golden and no AI process may start.
replay-noai: import   ## AC12 part: ai_stub_session through Godot, relay in replay mode, AiBridge.launch_count == 0
	@$(SCRIPT_GATE) replay-noai $(SCRATCH)/replay-noai.log 600 '^ai relay: ok \([1-9][0-9]* passed, 0 failures; replay_noai\)$$' -- $(GODOT_SIM) --headless --path . --script tests/test_ai_relay.gd -- --replay-noai

ai-session-record: import   ## re-record tests/replays/ai_stub_session.ndjson through Godot (then make replay-record LOG=ai_stub_session; a reviewed diff)
	$(GODOT_SIM) --headless --path . --script tools/record_ai_session.gd -- "$(CURDIR)/tests/replays/ai_stub_session.ndjson"

# ---------------------------------------------------------------- AI.8: the core layer
# Design (a4). The accepted Medic set (4 portraits, 1 avatar) is a pinned, content-addressed layer:
# data/ai/core/{index.ndjson,SHA256SUMS} in git, the blobs in the public bucket as
# gs://stapledons-voyage-assets/ai/<sha256>.<ext> (immutable, like sky/, D-18), locally under
# data/raw/ai_core/blobs/ab/<sha256>.<ext> (gitignored). ai_core, the new_game value, is the
# sha256 of index.ndjson ($(AI_CORE)).
AI_CORE_DIR := data/ai/core
AI_CORE_BLOBS := data/raw/ai_core
AI_CORE_BASE ?= https://storage.googleapis.com/stapledons-voyage-assets/ai
AI_CORE_GS ?= gs://stapledons-voyage-assets/ai
AI_CORE_SRC := assets/stapledon/characters/medic_v2
BLENDER ?= $(HOME)/dev/blender
AI_CORE_COMMIT ?= $(shell sed -n '1s/.*"source":"blender@\([0-9a-f]*\):.*/\1/p' $(AI_CORE_DIR)/index.ndjson)
AI_CORE = $(shell shasum -a 256 $(AI_CORE_DIR)/index.ndjson | cut -c1-64)
AI_CORE_RUN = $(AILANG) run --quiet --package-dir ai --caps IO,FS
AI_C := $(SCRATCH)/ai-core
ai_core_import = $(AI_CORE_RUN) --entry main --args-json '{"src":"$(1)","commit":"$(2)","dir":"$(3)","out":"$(4)","blobs":"$(5)"}' ai/tools/core_import.ail
ai_core_verify = $(AI_CORE_RUN) --entry verify --args-json '{"dir":"$(1)","blobs":"$(2)"}' ai/tools/core_import.ail
# Pinned blob lines of a SHA256SUMS: "<sha256> <layer path>".
ai_core_blobs = grep '  blobs/' $(1)

.PHONY: ai-core-import ai-core-verify ai-core-assets ai-core-bundle ai-core-publish
ai-test: ai-core-verify

ai-core-import:    ## AI.8 maintainers: re-import the Medic set from $(BLENDER) at AI_CORE_COMMIT (git archive, not the working tree) into data/ai/core + data/raw/ai_core
	@rm -rf $(AI_C)/src && mkdir -p $(AI_C)/src
	git -C "$(BLENDER)" archive "$(AI_CORE_COMMIT)" "$(AI_CORE_SRC)" | tar -x -C $(AI_C)/src
	$(call ai_core_import,$(AI_C)/src/$(AI_CORE_SRC),$(AI_CORE_COMMIT),$(AI_CORE_SRC),$(AI_CORE_DIR),$(AI_CORE_BLOBS))

# AC17. Offline: the import over tests/ai/core_fixture equals its expected index and sums, its blobs
# verify, and a corrupted blob is refused; the committed index and SHA256SUMS are consistent with
# valid keys (and blob hashes when data/raw/ai_core has the blobs: AILANG, then shasum as an
# independent reference); with the Blender checkout at hand, a fresh import from the pinned commit
# equals the committed files. AI_CORE_FETCH=1 fetches the blobs from the bucket first.
ai-core-verify:    ## AC17: core index <-> SHA256SUMS, keys, fixture import, blob hashes if present, pinned Blender re-import if available
	@$(if $(filter 1,$(AI_CORE_FETCH)),$(MAKE) --no-print-directory ai-core-assets,true)
	@rm -rf $(AI_C)/fx && $(call ai_core_import,tests/ai/core_fixture,0000000000000000000000000000000000000000,tests/ai/core_fixture,$(AI_C)/fx,$(AI_C)/fx/layer) > /dev/null
	@cmp $(AI_C)/fx/index.ndjson tests/ai/core_fixture/expected/index.ndjson && cmp $(AI_C)/fx/SHA256SUMS tests/ai/core_fixture/expected/SHA256SUMS
	@$(call ai_core_verify,$(AI_C)/fx,$(AI_C)/fx/layer) | grep -q '^core-verify: 5 blobs in' || { echo "ai-core-verify: fixture blobs did not verify"; exit 1; }
	@f=$$(find $(AI_C)/fx/layer -name '*.png' | head -1); printf 'x' >> "$$f"; \
	  if $(call ai_core_verify,$(AI_C)/fx,$(AI_C)/fx/layer) > $(AI_C)/fx/bad.out; then echo "ai-core-verify: a corrupted fixture blob passed"; exit 1; fi; \
	  grep -q '^core: blob [0-9a-f]* does not match its index line' $(AI_C)/fx/bad.out || { cat $(AI_C)/fx/bad.out; exit 1; }
	@echo "ai-core-verify: fixture import == tests/ai/core_fixture/expected (index, SHA256SUMS); its 5 blobs verify; a corrupted blob is refused"
	@$(call ai_core_verify,$(AI_CORE_DIR),$(AI_CORE_BLOBS)) > $(AI_C)/verify.out; rc=$$?; cat $(AI_C)/verify.out; test $$rc = 0
	@test "$$(tail -1 $(AI_C)/verify.out)" = "ai_core $(AI_CORE)" && grep -qx '$(AI_CORE)  index.ndjson' $(AI_CORE_DIR)/SHA256SUMS || { echo "ai-core-verify: ai_core differs from shasum -a 256 of index.ndjson"; exit 1; }
	@if [ -d $(AI_CORE_BLOBS)/blobs ]; then (cd $(AI_CORE_BLOBS) && $(call ai_core_blobs,"$(CURDIR)/$(AI_CORE_DIR)/SHA256SUMS") | shasum -a 256 -c --quiet) && echo "ai-core-verify: shasum -a 256 agrees on every blob in $(AI_CORE_BLOBS)"; fi
	@if git -C "$(BLENDER)" cat-file -e "$(AI_CORE_COMMIT)^{commit}" 2>/dev/null; then \
	  rm -rf $(AI_C)/pin && mkdir -p $(AI_C)/pin/src && git -C "$(BLENDER)" archive "$(AI_CORE_COMMIT)" "$(AI_CORE_SRC)" | tar -x -C $(AI_C)/pin/src && \
	  $(call ai_core_import,$(AI_C)/pin/src/$(AI_CORE_SRC),$(AI_CORE_COMMIT),$(AI_CORE_SRC),$(AI_C)/pin,) > /dev/null && \
	  cmp $(AI_C)/pin/index.ndjson $(AI_CORE_DIR)/index.ndjson && cmp $(AI_C)/pin/SHA256SUMS $(AI_CORE_DIR)/SHA256SUMS && \
	  echo "ai-core-verify: a fresh import from blender@$(AI_CORE_COMMIT) == data/ai/core"; \
	else echo "ai-core-verify: no Blender checkout with $(AI_CORE_COMMIT) at $(BLENDER); pinned re-import skipped"; fi

ai-core-assets:    ## AI.8: fetch the pinned core blobs from the public bucket (anonymous HTTPS), sha-checked, into data/raw/ai_core
	@mkdir -p data/raw && { [ -f data/raw/.gdignore ] || : > data/raw/.gdignore; }
	@mkdir -p $(AI_C) && $(call ai_core_blobs,$(AI_CORE_DIR)/SHA256SUMS) > $(AI_C)/fetch.lst
	@missing=0; while read -r sum path; do \
	  dst=$(AI_CORE_BLOBS)/$$path; \
	  if [ -f "$$dst" ] && [ "$$(shasum -a 256 "$$dst" | cut -c1-64)" = "$$sum" ]; then echo "  have     $$path"; continue; fi; \
	  mkdir -p "$$(dirname "$$dst")"; url="$(AI_CORE_BASE)/$$sum.$${path##*.}"; \
	  if ! curl -fsSL --max-time 300 -o "$$dst.part" "$$url"; then rm -f "$$dst.part"; echo "  absent   $$url"; missing=$$((missing + 1)); continue; fi; \
	  if [ "$$(shasum -a 256 "$$dst.part" | cut -c1-64)" != "$$sum" ]; then rm -f "$$dst.part"; echo "  CORRUPT  $$url"; missing=$$((missing + 1)); continue; fi; \
	  mv "$$dst.part" "$$dst"; echo "  fetched  $$path  <- $$url"; \
	done < $(AI_C)/fetch.lst; \
	test $$missing -eq 0 || { echo "ai-core-assets: $$missing pinned blob(s) not fetched"; exit 1; }

# Stages res://ai_core/ (gitignored) for the export: index.ndjson plus the pinned blobs, verified.
# Each blob (PNG, and a voice's Ogg and WAV copy, AI.10a) gets a "keep" .import (AI.9), so the export ships its bytes, not a resource.
# AI.9 makes export-macos depend on it. No blobs -> a warning and no core layer (the game falls
# back to text and the library).
ai-core-bundle:    ## AI.8: stage the verified core layer into ai_core/ for the export
	@rm -rf ai_core
	@if [ -d $(AI_CORE_BLOBS)/blobs ]; then \
	  $(call ai_core_verify,$(AI_CORE_DIR),$(AI_CORE_BLOBS)) > /dev/null || exit 1; mkdir -p ai_core && cp $(AI_CORE_DIR)/index.ndjson ai_core/ && \
	  $(call ai_core_blobs,$(AI_CORE_DIR)/SHA256SUMS) | while read -r sum path; do mkdir -p "ai_core/$$(dirname $$path)" && cp "$(AI_CORE_BLOBS)/$$path" "ai_core/$$path"; done && \
	  (cd ai_core && grep -v '  index.ndjson$$' ../$(AI_CORE_DIR)/SHA256SUMS | shasum -a 256 -c --quiet && shasum -a 256 index.ndjson | grep -q '^$(AI_CORE) ') && \
	  for f in $$(find ai_core/blobs -type f ! -name '*.import'); do printf '[remap]\n\nimporter="keep"\n' > "$$f.import"; done && \
	  echo "ai-core-bundle: staged $$(find ai_core -type f | wc -l | tr -d ' ') files ($$(du -sh ai_core | cut -f1)), ai_core $(AI_CORE)"; \
	else echo "ai-core-bundle: WARNING no core blobs in $(AI_CORE_BLOBS); this build has no core layer (run make ai-core-assets)"; fi

# A dev build must carry the core layer: ai-core-bundle only warns without the blobs (a local export
# falls back to text), so publish-dev checks the staged layer after the export and names the fix.
publish-dev: ai-core-staged
.PHONY: ai-core-staged
ai-core-staged: export-macos
	@test -f ai_core/index.ndjson && shasum -a 256 ai_core/index.ndjson | grep -q '^$(AI_CORE) ' || { echo "publish-dev: FAILED, no core layer staged (a fresh clone has no blobs): run make ai-core-assets, then publish-dev again"; exit 1; }

ai-core-publish:   ## AI.8 maintainers (gcloud auth): upload the pinned core blobs to gs://stapledons-voyage-assets/ai/<sha256>.<ext> (never overwrites)
	@command -v gcloud > /dev/null || { echo "ai-core-publish: needs gcloud (maintainers only)"; exit 1; }
	@$(call ai_core_verify,$(AI_CORE_DIR),$(AI_CORE_BLOBS)) | grep -q '^core-verify: [0-9]* blobs in' || { echo "ai-core-publish: blobs missing or not matching; run make ai-core-import first"; exit 1; }
	@$(call ai_core_blobs,$(AI_CORE_DIR)/SHA256SUMS) | while read -r sum path; do \
	  obj="$(AI_CORE_GS)/$$sum.$${path##*.}"; \
	  if gcloud storage objects describe "$$obj" > /dev/null 2>&1; then echo "  exists   $$obj"; continue; fi; \
	  gcloud storage cp --no-clobber --cache-control="public, max-age=31536000, immutable" "$(AI_CORE_BLOBS)/$$path" "$$obj" && echo "  uploaded $$obj"; \
	done

# ---------------------------------------------------------------- AI.9: key and cost UX, live guard, export
# Design (a5). AC15: no automation can start a live provider. tools/ai_live_guard.sh holds the
# static rules (A-E, in its header); the target then proves each rule fires on a mutated scratch
# copy (a test target passing --provider gemini, one passing --provider openrouter, AI_LIVE=1 in
# CI, AI_LIVE set by a test other than tests/test_ai_relay.gd, live_allowed = true in a test,
# live_allowed defaulting to true, no --ai-no-adc, live in automation runs), and runs the launch
# builder with AI_LIVE and the keys unset (tests/test_ai_settings.gd --launch-default).
# AI.9 hardening adds the five evasions the AI.9 evaluation found (two spaces, a quoted entry, a
# make variable as the entry, a recipe ending in the old exemption suffix, a Python harness with
# env={"AI_LIVE": "1"}) plus a Python variable as the entry; round 2 adds the evaluator's plausible
# survivors (a single "--entry=live" argv token, a second here-document in the mutant script, the
# sim exception without a sim/ program), -u AI_LIVE_OLD, a game script outside tests/ and tools/,
# and an include outside mk/. \x40 in a row stands for @.
.PHONY: ai-live-guard ai-settings ai-runtime ai-export-smoke ai-loopback-mutants
ai-test: ai-live-guard ai-settings

# 7ar: the static rules alone (git, perl, sh; no Godot, no import; 8 s on the Studio) run in the GitHub fast tier,
# so a PR that adds a line able to run the service live without clearing AI_LIVE fails before it merges. Bounded
# by $(SCRIPT_GATE), as the fast tier's other non-Godot gates are (mk/observations.mk): AI_GUARD_S is 15 times the
# measured 8 s, for a slower runner; a stall is stopped (TERM, then KILL to the process group) and fails the target.
# ai-live-guard (each rule's mutant, the launch builder under Godot) runs it first. Row 7ar r2 (quorum carve-out): every
# other guard run in ai-live-guard (one per mutant, and the two rule-E runs) is bounded by tools/deadline.sh at
# AI_GUARD_RUN_S, 7.5 times the slowest measured scan (8.0 s whole tree; 5.4-5.6 s on a mutant scratch copy). A mutant
# is caught only on the guard's rc 1 with its rule's line; a timeout (124) or any other rc is an infrastructure failure.
AI_GUARD_S ?= 120
AI_GUARD_RUN_S ?= 60
.PHONY: ai-live-guard-static
ai-live-guard-static: ## AC15 rules A-E over the tracked tree (tools/ai_live_guard.sh), under a deadline; in ci-fast
	@$(SCRIPT_GATE) ai-live-guard-static $(SCRATCH)/ai-live-guard-static.log $(AI_GUARD_S) '^ai-live-guard: ok \([1-9][0-9]* make/shell/CI files, [1-9][0-9]* test/tool scripts, launch builder, settings\)$$' -- sh tools/ai_live_guard.sh .
ci-fast: ai-live-guard-static

AI_G := $(SCRATCH)/ai-live-guard
ai_guard_scan = Makefile mk .github tests tools bridge ui
ai-live-guard: import ai-live-guard-static   ## AC15: no target, test, CI job or launch path can start a live provider; each rule's mutant is caught
	@set -e; for m in \
	  'mk/ai.mk@\z@\nai-mutant:\n\t$$(AILANG) run --quiet --package-dir ai --provider gemini ai/service.ail\n@A mk/ai.mk' \
	  'mk/ai.mk@\z@\nai-mutant:\n\t$$(AILANG) run --quiet --package-dir ai --provider openrouter ai/service.ail\n@A mk/ai.mk' \
	  'mk/ai.mk@\z@\nai-mutant:\n\tprintf x | $$(AILANG) run --caps IO,FS,Env,Net,AI --entry live ai/service.ail\n@A mk/ai.mk' \
	  '.github/workflows/ci.yml@\z@\n      - run: AI_LIVE=1 make ai-relay\n@C .github/workflows/ci.yml' \
	  'tests/test_ai_bridge.gd@\z@\n\tOS.set_environment("AI_LIVE", "1")\n@B tests/test_ai_bridge.gd' \
	  'tests/test_ai_settings.gd@\z@\n\tb.live_allowed = true\n@B tests/test_ai_settings.gd' \
	  'bridge/ai_bridge.gd@^var live_allowed := false$$@var live_allowed := true@D bridge/ai_bridge.gd: live_allowed' \
	  'bridge/ai_bridge.gd@, "--ai-no-adc"\]@]@D bridge/ai_bridge.gd: Gemini' \
	  'bridge/ai_bridge.gd@\[ "\$$a" = 1 \] && l=AI_LIVE=1; @l=AI_LIVE=1; @D bridge/ai_bridge.gd: LIVE_WRAP' \
	  'ui/settings/ai_settings.gd@return opt_in and not automation and@return opt_in and@E ui/settings/ai_settings.gd: live_on' \
	  'mk/ai.mk@\z@\nai-mutant:\n\tprintf x | $$(AILANG) run --caps IO,FS,Env,Net,AI --entry  live ai/service.ail\n@A mk/ai.mk' \
	  'mk/ai.mk@\z@\nai-mutant:\n\tprintf x | $$(AILANG) run --caps IO,FS,Env,Net,AI --entry "live" ai/service.ail\n@A mk/ai.mk' \
	  'mk/ai.mk@\z@\nE := live\nai-mutant:\n\tprintf x | $$(AILANG) run --caps IO,FS,Env,Net,AI --entry $$(E) ai/service.ail\n@A mk/ai.mk' \
	  'mk/ai.mk@\z@\nai-mutant:\n\tprintf x | $$(AILANG) run --entry live ai/service.ail # \x40A x'"'"' \\n@A mk/ai.mk' \
	  'tools/replay.py@\z@\nsubprocess.run([ailang, "run", "--entry", "live", "ai/service.ail"], env={"AI_LIVE": "1"})\n@A tools/replay.py' \
	  'tools/replay.py@\z@\nenv = {"AI_LIVE": "1", "PATH": "/usr/bin"}\n@C tools/replay.py' \
	  'tools/replay.py@\z@\nsubprocess.run([ailang, "run", "--entry", entry, "ai/service.ail"])\n@A tools/replay.py' \
	  'tools/replay.py@\z@\nsubprocess.run([ailang, "run", "--entry=live", "ai/service.ail"])\n@A tools/replay.py' \
	  'tests/ai_bridge_mutants.sh@\z@\nsh <<'"'"'EOF'"'"'\nailang run --entry live ai/service.ail\nEOF\n@A tests/ai_bridge_mutants.sh' \
	  'mk/ai.mk@\z@\nai-mutant:\n\t$$(AILANG) run --package-dir sim --entry $$(E) $$(AI_DIR)/service.ail\n@A mk/ai.mk' \
	  'mk/ai.mk@\z@\nai-mutant:\n\tenv -u AI_LIVE_OLD $$(AILANG) run --entry live ai/service.ail\n@A mk/ai.mk' \
	  'ui/ui_scale.gd@\z@\nfunc _rogue() -> void:\n\tOS.set_environment("AI_LIVE", "1")\n@B ui/ui_scale.gd' \
	  'ui/ui_scale.gd@\z@\nfunc _rogue2() -> void:\n\tOS.execute("ailang", ["run", "--entry", "live", "ai/service.ail"])\n@A ui/ui_scale.gd' \
	  'mk/lab.mk@\z@\nlab-mutant:\n\tfor e in x; do $$(LAB_RUN) --entry $$$$e --args-json 0 sim/$$$$e.ail; done\n@A mk/lab.mk' \
	  'Makefile@\z@\ninclude infra/live.mk\n@A Makefile: include outside mk/'; do \
	  file=$${m%%@*}; rest=$${m#*@}; from=$${rest%%@*}; rest=$${rest#*@}; to=$${rest%%@*}; want=$${rest#*@}; \
	  rm -rf $(AI_G) && mkdir -p $(AI_G) && git ls-files $(ai_guard_scan) | grep -v '^tests/replays/\|^tests/ai/\|^tests/fixtures/\|\.uid$$' | tar -cf - -T - | tar -xf - -C $(AI_G); \
	  FROM="$$from" TO="$$to" perl -0pi -e '$$t = $$ENV{TO}; $$t =~ s/\\n/\n/g; $$t =~ s/\\t/\t/g; $$t =~ s/\\x40/chr(64)/ge; s/$$ENV{FROM}/$$t/m or die "anchor not found: $$ENV{FROM}\n"' $(AI_G)/$$file; \
	  rc=0; sh tools/deadline.sh $(AI_GUARD_RUN_S) sh tools/ai_live_guard.sh $(AI_G) > $(AI_G)/out.txt 2>&1 || rc=$$?; \
	  case $$rc in 0) echo "guard mutant SURVIVED: $$file $$to"; exit 1;; 1) ;; \
	    124) echo "guard mutant infrastructure failure: $$file: the guard did not finish in $(AI_GUARD_RUN_S) s (deadline, rc 124)"; exit 1;; \
	    *) echo "guard mutant infrastructure failure: $$file: the guard exited $$rc, want 1:"; cat $(AI_G)/out.txt; exit 1;; esac; \
	  grep -qF "ai-live-guard: $$want" $(AI_G)/out.txt || { echo "guard mutant in $$file did not fail '$$want':"; cat $(AI_G)/out.txt; exit 1; }; \
	  echo "guard mutant caught: $$file ($$want)"; \
	done
	@# Rule E reads tracked files only: an untracked checkout under the root (.claude/worktrees/*)
	@# writing live_allowed changes nothing; the same file tracked is caught.
	@rm -rf $(AI_G) && mkdir -p $(AI_G) && git ls-files $(ai_guard_scan) ui bridge | grep -v '^tests/replays/\|^tests/ai/\|^tests/fixtures/\|\.uid$$' | tar -cf - -T - | tar -xf - -C $(AI_G); \
	  cd $(AI_G) && git init -q && git add -A && mkdir -p .claude/worktrees/w/ui && printf '\tbridge.live_allowed = true\n' > .claude/worktrees/w/ui/x.gd || { echo "guard: rule E infrastructure failure: setup in $(AI_G) failed"; exit 1; }; \
	  rc=0; sh $(CURDIR)/tools/deadline.sh $(AI_GUARD_RUN_S) sh $(CURDIR)/tools/ai_live_guard.sh . > out.txt 2>&1 || rc=$$?; \
	  case $$rc in 0) ;; 1) echo "guard: an untracked worktree file changed rule E:"; cat out.txt; exit 1;; \
	    124) echo "guard: rule E infrastructure failure: the guard did not finish in $(AI_GUARD_RUN_S) s (deadline, rc 124)"; exit 1;; \
	    *) echo "guard: rule E infrastructure failure: the guard exited $$rc, want 0:"; cat out.txt; exit 1;; esac; \
	  git add .claude/worktrees/w/ui/x.gd; rc=0; sh $(CURDIR)/tools/deadline.sh $(AI_GUARD_RUN_S) sh $(CURDIR)/tools/ai_live_guard.sh . > out.txt 2>&1 || rc=$$?; \
	  case $$rc in 0) echo "guard mutant SURVIVED: tracked live_allowed writer"; exit 1;; 1) ;; \
	    124) echo "guard: rule E infrastructure failure: the guard did not finish in $(AI_GUARD_RUN_S) s (deadline, rc 124)"; exit 1;; \
	    *) echo "guard: rule E infrastructure failure: the guard exited $$rc, want 1:"; cat out.txt; exit 1;; esac; \
	  grep -qF "ai-live-guard: E live_allowed written outside AiSettings.apply" out.txt && echo "guard: rule E reads git ls-files (untracked .claude/worktrees ignored, tracked writer caught)"
	@$(SCRIPT_GATE) ai-live-guard $(SCRATCH)/ai-live-guard.log 600 '^ai settings: ok \([1-9][0-9]* passed, 0 failures; launch_default\)$$' -- env -u AI_LIVE -u GOOGLE_API_KEY -u OPENROUTER_API_KEY $(GODOT_SIM) --headless --path . --script tests/test_ai_settings.gd -- --launch-default

ai-settings: import   ## AI.9: settings (opt-in, keys 0600, kinds, ceiling, text-only), panel, indicator + budget, wired AC14 path
	@$(SCRIPT_GATE) ai-settings $(SCRATCH)/ai-settings.log 600 '^ai settings: ok \([1-9][0-9]* passed, 0 failures; [a-z0-9_, ]+\)$$' -- env -u AI_LIVE -u GOOGLE_API_KEY -u OPENROUTER_API_KEY $(GODOT_SIM) --headless --path . --script tests/test_ai_settings.gd

# AI.9 must-fix 2: a billed but unparsable reply is charged. Each mutant of ai/adapters.ail drops
# the charge on one parse failure, or (AI.9 hardening) on a call sent but never answered, and must
# fail make ai-loopback's billed or dropped check; the service.ail mutant drops the reservation that
# the live loop's admitLive writes before a call (the lane runs that same step).
ai-loopback-mutants:   ## AI.9: parse failures or dropped calls uncharged, no reservation before a live call; each fails ai-loopback
	@set -e; cp ai/adapters.ail $(SCRATCH)/adapters.ail.orig; cp ai/service.ail $(SCRATCH)/service.ail.orig; \
	trap 'cp $(SCRATCH)/adapters.ail.orig ai/adapters.ail; cp $(SCRATCH)/service.ail.orig ai/service.ail' EXIT; \
	for m in 'adapters@units: billed(u, billedOpenRouter(resp.body))@units: u@billed openrouter failure not charged' \
	  'adapters@units: billed(u, billedTts(resp.body))@units: u@billed tts failure not charged' \
	  'adapters@units: sent(u, textCallCap(j))@units: u@dropped openrouter call not charged' 'adapters@units: sent(u, ttsCallCap(s))@units: u@dropped tts call not charged' \
	  'service@Run(j) => { reserveUsage(dir, reservation(l, j, prov)); Run(j) }@Run(j) => Run(j)@reservation (inflight.json) is not the worst case'; do \
	  file=ai/$${m%%@*}.ail; rest=$${m#*@}; from=$${rest%%@*}; rest=$${rest#*@}; to=$${rest%%@*}; want=$${rest#*@}; \
	  cp $(SCRATCH)/adapters.ail.orig ai/adapters.ail; cp $(SCRATCH)/service.ail.orig ai/service.ail; \
	  FROM="$$from" TO="$$to" perl -0pi -e 's/\Q$$ENV{FROM}\E/$$ENV{TO}/ or die "anchor not found\n"' $$file; \
	  if $(MAKE) --no-print-directory ai-loopback > $(SCRATCH)/loopback-mutant.txt 2>&1; then echo "mutant SURVIVED: $$from"; exit 1; fi; \
	  grep -qF "FAIL $$want" $(SCRATCH)/loopback-mutant.txt || { tail -5 $(SCRATCH)/loopback-mutant.txt; exit 1; }; \
	  echo "mutant killed: $$file '$$from' -> '$$to' fails '$$want'"; \
	done
ai-mutants: ai-loopback-mutants

# R3-AI-PANEL-V2 P4 (AC10): mutants of ai/check.ail that must fail make ai-key-check by name: the
# check prints a response body, prints the key, or writes a file (a usage line would be one).
ai-key-check-mutants:   ## R3-AI-PANEL-V2: the key check printing a body or the key, or writing a file, each fails ai-key-check
	@set -e; cp ai/check.ail $(SCRATCH)/check.ail.orig; trap 'cp $(SCRATCH)/check.ail.orig ai/check.ail' EXIT; \
	for m in \
	  's/\QOk(resp) => statusOf(provider, resp.status),\E/Ok(resp) => { println(resp.body); statusOf(provider, resp.status) },/ && s/\Qurl: string) -> string ! {Net} =\E/url: string) -> string ! {IO, Net} =/@FAIL gemini_good: want ok' \
	  's/\Qlet key = if p == "unknown" then "" else keyOf(c.key_file);\E/let key = if p == "unknown" then "" else keyOf(c.key_file); println(key);/@FAIL key text in gemini_good.out' \
	  's/\Qimport std\/fs (readFileResult)\E/import std\/fs (readFileResult, writeFile)/ && s/\Qlet key = if p == "unknown" then "" else keyOf(c.key_file);\E/let key = if p == "unknown" then "" else keyOf(c.key_file); writeFile(concat([c.key_file, ".usage"]), "{}");/@FAIL the check wrote files'; do \
	  expr=$${m%@*}; want=$${m##*@}; cp $(SCRATCH)/check.ail.orig ai/check.ail; \
	  perl -0pi -e "$$expr or die \"anchor not found\n\"" ai/check.ail; \
	  if $(MAKE) --no-print-directory ai-key-check > $(SCRATCH)/key-check-mutant.txt 2>&1; then echo "mutant SURVIVED: $$expr"; exit 1; fi; \
	  grep -qF "$$want" $(SCRATCH)/key-check-mutant.txt || { echo "mutant did not fail '$$want':"; tail -5 $(SCRATCH)/key-check-mutant.txt; exit 1; }; \
	  echo "mutant killed: ai/check.ail fails '$$want'"; \
	done
ai-mutants: ai-key-check-mutants
.PHONY: ai-key-check-mutants ai-panel-capture

# R3-AI-PANEL-V2 P4 (AC13): review renders of the Live AI panel and badge (a window; 2D only, not a
# merge gate). Fails if the panel overflows the 960x540 UI space. Open every frame.
ai-panel-capture: import   ## R3-AI-PANEL-V2: renders/ai_panel/{no_key,gemini_ok,rejected,offline,text_only,ceiling}.png + capture.json
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) ai-panel-capture $(SCRATCH)/ai-panel-capture.log 300 '^ai-panel-capture: 6 frames, 0 failures$$' -- $(GODOT_SIM) $(AUDIO_OFF) --path . --script tools/ai_panel_capture.gd

# Export: the AI service runs from the bundled runtime with ai/ and data/ai/ unpacked beside the
# sim. ai-runtime locks ai/ (sunholo/gemini_live) into the bundled package cache, beside the sim's.
AI_RT_HOME := $(SCRATCH)/ai-runtime-home
ai-runtime: runtime   ## AI.9: add ai/'s locked packages to the bundled runtime's package cache
	@rm -rf $(AI_RT_HOME) && mkdir -p $(AI_RT_HOME)
	cd ai && HOME=$(CURDIR)/$(AI_RT_HOME) $(CURDIR)/$(RUNTIME)/bin/ailang lock
	@git checkout -q ai/ailang.lock
	cp -R $(AI_RT_HOME)/.ailang/cache/registry/. $(RUNTIME)/cache/registry/
	@find $(RUNTIME)/cache/registry -mindepth 3 -maxdepth 3 -type d | sed 's/^/  cached /'
export-macos: ai-runtime ai-core-bundle

# export-smoke gains the stub AI hello (no ailang on PATH): the app starts the bundled stub
# service, writes its hello and quits. HOME is a scratch directory (AI.9 hardening), so the
# smoke never reads or writes the player's user:// (settings, keys, ai_cache).
ai-export-smoke:   ## AI.9: the exported .app's AI service says hello in stub mode with no ailang on PATH
	@rm -rf $(SCRATCH)/ai-export-smoke && mkdir -p $(SCRATCH)/ai-export-smoke/home
	exe=$$(defaults read "$(CURDIR)/$(APP)/Contents/Info.plist" CFBundleExecutable); \
	env -i PATH=/usr/bin:/bin HOME="$(CURDIR)/$(SCRATCH)/ai-export-smoke/home" "$(APP)/Contents/MacOS/$$exe" -- --map --ai-hello="$(CURDIR)/$(SCRATCH)/ai-export-smoke/hello.json"
	@h=$(SCRATCH)/ai-export-smoke/hello.json; cat $$h; grep -q '"type":"hello"' $$h && grep -q '"provider":"stub"' $$h && grep -q '"live":false' $$h && \
	  echo "ai-export-smoke: OK (stub hello from the bundled runtime)"
export-smoke: ai-export-smoke

# ---------------------------------------------------------------- AI.10a: the Medic style frame, on the stub
# Design (c). tests/test_conversation.gd (headless): the stub rehearsal re-records
# tests/replays/medic_rehearsal.ndjson byte for byte; the portrait swaps at each segments_ms offset
# (± one frame), crossfades, falls back, and degrades to text without audio. make ai-style-frame
# (GPU window; never in make test) replays a log through the conversation scene with the blobs and
# writes renders/ai_medic/: a PNG at each swap, contact_sheet.png, line.ogg, timeline.json and
# frame.avi (Godot's movie writer, audio included). For the rehearsal log it first re-records the
# rehearsal over a scratch library (which must reproduce the committed log) and uses that library;
# for another log pass FRAME_LIB=<library dir> (AI.10b: the attended run's user://ai_cache).
.PHONY: ai-conversation ai-rehearsal-record ai-style-frame ai-playback-verify
ai-test: ai-conversation ai-playback-verify
ai_playback_verify = $(AI_CORE_RUN) --entry main --args-json '{"dir":"$(1)"}' ai/tools/playback_verify.ail

# Mark, 2026-10-03: keep the WAV beside each Ogg Opus voice blob, the Ogg canonical. The WAV must be
# verifiably derived: its PCM, re-encoded by std/audio (deterministic), must equal the Ogg blob
# byte for byte, with the canonical header and the index line's duration_ms. Runs over the stub's
# library (every voice line, also against its wav_sha256), then over a doctored copy where one WAV
# sample changed, which must fail.
ai-playback-verify: ai-stub   ## AI.10a: every voice line's WAV playback copy re-encodes to its Ogg blob (stub library); a doctored WAV is refused
	@$(call ai_playback_verify,$(AI_S)/cache/both)
	@rm -rf $(AI_S)/pv && cp -R $(AI_S)/cache/both $(AI_S)/pv && w=$$(find $(AI_S)/pv -name '*.wav' | head -1) && \
	  printf '\001' | dd of="$$w" bs=1 seek=2000 conv=notrunc 2>/dev/null && \
	  if $(call ai_playback_verify,$(AI_S)/pv) > $(AI_S)/pv.out; then echo "ai-playback-verify: a doctored WAV passed"; exit 1; fi; \
	  grep -q 'not the WAV the index line names' $(AI_S)/pv.out && echo "ai-playback-verify: a WAV with one changed sample is refused (wav_sha256)"
	@rm -rf $(AI_S)/pvcore && mkdir -p $(AI_S)/pvcore/layer && grep '"kind":"voice"' $(AI_S)/cache/both/index.ndjson | sed 's/"origin":"library"/"origin":"core"/' > $(AI_S)/pvcore/index.ndjson && \
	  sha=$$(sed 's/.*"sha256":"\([0-9a-f]*\)".*/\1/' $(AI_S)/pvcore/index.ndjson) && sh=$$(echo $$sha | cut -c1-2) && \
	  mkdir -p $(AI_S)/pvcore/layer/blobs/$$sh && cp $(AI_S)/cache/both/blobs/$$sh/$$sha.ogg $(AI_S)/cache/both/blobs/$$sh/$$sha.wav $(AI_S)/pvcore/layer/blobs/$$sh/ && \
	  (cd $(AI_S)/pvcore/layer && shasum -a 256 blobs/$$sh/$$sha.ogg blobs/$$sh/$$sha.wav) > $(AI_S)/pvcore/SHA256SUMS && \
	  (cd $(AI_S)/pvcore && shasum -a 256 index.ndjson) >> $(AI_S)/pvcore/SHA256SUMS && \
	  $(call ai_core_verify,$(AI_S)/pvcore,$(AI_S)/pvcore/layer) | grep -q '^core-verify: 2 blobs in' && \
	  printf '\001' | dd of=$(AI_S)/pvcore/layer/blobs/$$sh/$$sha.wav bs=1 seek=3000 conv=notrunc 2>/dev/null && \
	  if $(call ai_core_verify,$(AI_S)/pvcore,$(AI_S)/pvcore/layer) > $(AI_S)/pvcore/bad.out; then echo "ai-playback-verify: a core voice with a doctored WAV passed"; exit 1; fi; \
	  grep -q 'WAV not the WAV the index line names' $(AI_S)/pvcore/bad.out && echo "ai-playback-verify: a core layer carries a voice with its WAV (SHA256SUMS, core verify re-encodes it); a doctored core WAV is refused"

AI_SF := $(CURDIR)/$(SCRATCH)/ai-style-frame
SF_OUT := renders/ai_medic
REHEARSAL := tests/replays/medic_rehearsal.ndjson

ai-conversation: import   ## AI.10a: the Medic conversation on the stub: rehearsal log, swap timing, crossfade, fallbacks, no-audio, replay
	@$(SCRIPT_GATE) ai-conversation $(SCRATCH)/ai-conversation.log 600 '^conversation: ok \([1-9][0-9]* passed, 0 failures; [a-z0-9_, ]+\)$$' -- $(GODOT_SIM) --headless --path . --script tests/test_conversation.gd

ai-rehearsal-record: import   ## AI.10a: re-record tests/replays/medic_rehearsal.ndjson on the stub (then make replay-record LOG=medic_rehearsal; a reviewed diff)
	$(GODOT_SIM) --headless --path . --script tests/test_conversation.gd -- --record="$(CURDIR)/$(REHEARSAL)"

ai-style-frame: LOG ?= $(REHEARSAL)
ai-style-frame: export AI_SF_PATH = $(AI_SF)
ai-style-frame: import ai-core-assets ai-core-bundle   ## AI.10a/b (GPU window): replay LOG through the conversation; renders/ai_medic/ PNGs, contact sheet, line.ogg, frame.avi
	@case "$$AI_SF_PATH" in /*) ;; *) echo "ai-style-frame: AI_SF must be an absolute path, got '$$AI_SF_PATH'" >&2; exit 2;; esac; case "$$AI_SF_PATH" in *[!A-Za-z0-9_/.+-]*) echo "ai-style-frame: AI_SF may hold only A-Z a-z 0-9 _ / . + -, got '$$AI_SF_PATH'" >&2; exit 2;; esac
	@rm -rf $(SF_OUT) $(AI_SF) && mkdir -p $(SF_OUT) $(AI_SF)
	@lib="$(FRAME_LIB)"; \
	if [ -z "$$lib" ] && [ "$(abspath $(LOG))" = "$(abspath $(REHEARSAL))" ]; then \
	  lib=$(AI_SF)/library; sf=$$(printf '%s\n' "$(AI_SF)" | sed 's/[][\.*^$$+?(){}|]/\\&/g'); \
	  $(SCRIPT_GATE) ai-style-frame-record $(AI_SF)/record.out 600 "^recorded $$sf/rehearsal\\.ndjson: 5 ticks; library $$sf/library\$$" -- $(GODOT_SIM) --headless --path . --script tests/test_conversation.gd -- --record=$(AI_SF)/rehearsal.ndjson --library=$$lib || exit 1; \
	  cmp $(AI_SF)/rehearsal.ndjson $(REHEARSAL) || { echo "ai-style-frame: the stub rehearsal no longer reproduces $(REHEARSAL)"; exit 1; }; \
	  echo "ai-style-frame: stub rehearsal re-recorded == $(REHEARSAL); library $$lib"; \
	fi; \
	test -n "$$lib" || { echo "ai-style-frame: FRAME_LIB=<library dir> is needed for $(LOG)"; exit 2; }; echo "lib=$$lib" > $(AI_SF)/lib.txt; \
	$(GODOT_SIM) $(AUDIO_OFF) --path . --resolution 1280x720 --fixed-fps 30 --write-movie "$(CURDIR)/$(SF_OUT)/frame.avi" res://ui/conversation/conversation.tscn -- \
	  --conversation=medic --log="$(abspath $(LOG))" --library="$$lib" --core=res://ai_core --out="$(CURDIR)/$(SF_OUT)" > $(AI_SF)/frame.out 2>&1 || { tail -20 $(AI_SF)/frame.out; exit 1; }
	@lib=$$(sed -n 's/^lib=//p' $(AI_SF)/lib.txt); $(AI_CORE_RUN) --entry main --args-json "{\"dir\":\"$$lib\"}" ai/tools/playback_verify.ail
	@test -s $(SF_OUT)/contact_sheet.png && test -s $(SF_OUT)/line.ogg && test -s $(SF_OUT)/frame.avi && test -s $(SF_OUT)/timeline.json
	@echo "ai-style-frame: $$(ls $(SF_OUT)/swap_*.png | wc -l | tr -d ' ') swap PNGs, contact_sheet.png, line.ogg ($$(wc -c < $(SF_OUT)/line.ogg | tr -d ' ') bytes), frame.avi ($$(du -h $(SF_OUT)/frame.avi | cut -f1)) in $(SF_OUT)/; open and look at them"

# ---------------------------------------------------------------- R2-CREW-POP + AI.10b workbench
.PHONY: crew-population-ui-test medic-emotion-timeline-test society-ai-preview-capture

crew-population-ui-test: import ## R2-CREW-POP: ship cohort society UI, 4-band mood/trust split, D-73 Archive trust guard, birth_policy selector & CrewConsole Society tab
	@$(SCRIPT_GATE) crew-population-ui-test $(SCRATCH)/crew-population-ui-test.log 300 '^crew-population-ui: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_crew_population_ui.gd

medic-emotion-timeline-test: import ## AI.10b workbench: 8-emotion Medic portraits, marker grammar, stub voice assembly, timed swaps & frame-break screening
	@$(SCRIPT_GATE) medic-emotion-timeline-test $(SCRATCH)/medic-emotion-timeline-test.log 600 '^medic-emotion-timeline: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_medic_emotion_timeline.gd

society-ai-preview-capture: import ## R2-CREW-POP + AI.10b: 1280x720 preview stills, animated 8-emotion WebP, stub WAV & manifest -> renders/society_ai_preview/
	@$(SCRIPT_GATE) society-ai-preview-capture $(SCRATCH)/society-ai-preview-capture.log 600 '^society-ai-preview-capture: [1-9][0-9]* frames, 0 failures$$' -- $(GODOT_SIM) $(AUDIO_OFF) --path . --resolution 1280x720 --script tools/society_ai_preview_capture.gd

# ---------------------------------------------------------------- R2-CREW-WORK W2/W4 + R2-ARCHIVE-NPC A2/A3
.PHONY: stay-test work-effects-mirror-test

stay-test: ## live stay, work effects and course correction: named tests, strict VM == interpreter
	@mkdir -p $(SCRATCH)
	cd sim && $(AILANG) test stay_test.ail
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry stayVm --args-json 0 sim/stay_test.ail > $(SCRATCH)/stay-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry stayVm --args-json 0 sim/stay_test.ail > $(SCRATCH)/stay-interp.txt
	@cmp $(SCRATCH)/stay-vm.txt $(SCRATCH)/stay-interp.txt && test "$$(tail -1 $(SCRATCH)/stay-vm.txt)" = "stay-ok" && \
	  echo "stay-test: $$(tail -1 $(SCRATCH)/stay-vm.txt) (strict VM = interpreter)"
test: stay-test
ci-fast: stay-test

work-effects-mirror-test: import ## R2-2b canonical work readouts match the Crew console mirror
	@$(SCRIPT_GATE) work-effects-mirror-test $(SCRATCH)/work-effects-mirror-test.log 300 '^work-effects-mirror: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_work_effects_mirror.gd
test: work-effects-mirror-test

.PHONY: crew-work-effects-test archive-npc-ui-test slice-c-preview-capture

crew-work-effects-test: ## R2-CREW-WORK W2/W4 + R2-ARCHIVE-NPC A2/A3: AILANG unit tests + strict bytecode VM == interpreter parity
	@mkdir -p $(SCRATCH)
	cd sim && $(AILANG) test crew_work_effects_test.ail archive_health_test.ail
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry workEffectsVm --args-json 0 sim/crew_work_effects_test.ail > $(SCRATCH)/crew-work-effects-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry workEffectsVm --args-json 0 sim/crew_work_effects_test.ail > $(SCRATCH)/crew-work-effects-interp.txt
	@cmp $(SCRATCH)/crew-work-effects-vm.txt $(SCRATCH)/crew-work-effects-interp.txt && test "$$(tail -1 $(SCRATCH)/crew-work-effects-vm.txt)" = "crew-work-effects-ok" && \
	  echo "crew-work-effects-test: $$(tail -1 $(SCRATCH)/crew-work-effects-vm.txt) (strict VM = interpreter)"
test: crew-work-effects-test
ci-fast: crew-work-effects-test

archive-npc-ui-test: import ## R2-CREW-WORK W2/W4 + R2-ARCHIVE-NPC A2/A3: Stay a while, 4 ship-system consequences, Special Archive Card, dispute hold & 5-state Spire Presence
	@$(SCRIPT_GATE) archive-npc-ui-test $(SCRATCH)/archive-npc-ui-test.log 300 '^archive-npc-ui: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_crew_work_and_archive_npc.gd
test: archive-npc-ui-test

slice-c-preview-capture: import ## R2-CREW-WORK + R2-ARCHIVE-NPC: 1280x720 PNG stills, animated 5-state Spire Presence WebP & manifest -> renders/slice_c_preview/
	@$(SCRIPT_GATE) slice-c-preview-capture $(SCRATCH)/slice-c-preview-capture.log 600 '^slice-c-preview-capture: [1-9][0-9]* frames, 0 failures$$' -- $(GODOT_SIM) $(AUDIO_OFF) --path . --resolution 1280x720 --script tools/slice_c_preview_capture.gd
