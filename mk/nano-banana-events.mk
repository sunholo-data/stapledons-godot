# Wave 10 Slice 1 (W10-1 + Nano Banana 3): Gemini Nano Banana 3 Image Service,
# Sprite-Sheet Fine-Tuning CLI, Native-Alpha QA, and 156-Event Library Expansion.
.PHONY: sprite-sheet-test event-library-validate event-library-test event-library-expand

sprite-sheet-test: import ## W10-1 Nano Banana 3 strict-bytecode tests, VM == interp parity, offline CLI fixture check, and headless Godot native-alpha QA
	@mkdir -p $(SCRATCH)/nano-banana
	@$(AILANG) check --package ai
	@$(AILANG) test --strict-bytecode ai/sprite_sheet_test.ail
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir ai --entry spriteSheetVm --args-json 0 ai/sprite_sheet_test.ail > $(SCRATCH)/nano-banana/vm.txt
	@$(AILANG) run --quiet --package-dir ai --entry spriteSheetVm --args-json 0 ai/sprite_sheet_test.ail > $(SCRATCH)/nano-banana/interp.txt
	@cmp $(SCRATCH)/nano-banana/vm.txt $(SCRATCH)/nano-banana/interp.txt || { echo "sprite-sheet-test: FAIL strict VM != interpreter"; exit 1; }
	@grep -q '^sprite-sheet-ok$$' $(SCRATCH)/nano-banana/vm.txt || { echo "sprite-sheet-test: FAIL unexpected output: $$(cat $(SCRATCH)/nano-banana/vm.txt)"; exit 1; }
	@$(AILANG) run --quiet --bytecode --package-dir ai --caps IO,FS --entry check --args-json '{"fixture":"ai/fixtures/responses/gemini_image.json"}' ai/tools/sprite_sheet_cli.ail
	@$(SCRIPT_GATE) sprite-sheet-qa $(SCRATCH)/nano-banana/qa.log 180 '^sprite-sheet-qa: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tools/sprite_sheet_qa.gd

event-library-validate: ## W10-1 / W16-4 validate 172+ unique in-world voyage_event_library/1 dispatches (VM == interp)
	@mkdir -p $(SCRATCH)/nano-banana
	@env -u AI_LIVE $(AILANG) run --quiet --bytecode --package-dir ai --caps IO,FS --entry validate --args-json '{"library":"data/ai/event_library.json","min_events":172}' ai/tools/event_library_expand.ail > $(SCRATCH)/nano-banana/evlib-vm.txt
	@env -u AI_LIVE $(AILANG) run --quiet --package-dir ai --caps IO,FS --entry validate --args-json '{"library":"data/ai/event_library.json","min_events":172}' ai/tools/event_library_expand.ail > $(SCRATCH)/nano-banana/evlib-interp.txt
	@cmp $(SCRATCH)/nano-banana/evlib-vm.txt $(SCRATCH)/nano-banana/evlib-interp.txt || { echo "event-library-validate: FAIL VM != interpreter"; exit 1; }
	@grep -q '^event-library: ok ' $(SCRATCH)/nano-banana/evlib-vm.txt || { cat $(SCRATCH)/nano-banana/evlib-vm.txt; exit 1; }
	@cat $(SCRATCH)/nano-banana/evlib-vm.txt

strict parity: event-library-validate

event-library-test: event-library-validate ## W10-1 validate voyage_event_library/1 dispatches (VM == interp) and event_author sim/ai tests
	@$(AILANG) test --strict-bytecode sim/ai_test.ail ai/prompt_test.ail ai/stub_test.ail

event-library-expand: ## W10-1 validate event_library.json offline (or mint & merge one AI event when attended with key)
	@$(AILANG) run --quiet --bytecode --package-dir ai --caps IO,FS,Env,Net --net-allow-domains generativelanguage.googleapis.com --entry expand --args-json '{"library":"data/ai/event_library.json","category":"commons_town","context":"mid-crossing aboard the relativistic Commons vessel","base":"","dry_run":false}' ai/tools/event_library_expand.ail
