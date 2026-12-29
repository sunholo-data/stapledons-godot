# R3. Live survey, acknowledgement and one light-lagged reply.
.PHONY: arrival-survey-test contact-reply-fixture contact-reply-test arrival-contact-test arrival-flight-test arrival-rehearsal-test arrival-moving-reply-test

arrival-survey-test: import
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) $@ $(SCRATCH)/$@.log 180 '^arrival-survey: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_arrival_survey.gd

contact-reply-fixture: import ## Explicit regeneration, never during the test tier
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) $@ $(SCRATCH)/$@.log 300 '^contact-reply-fixture: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tools/contact_reply_fixture.gd

contact-reply-test: import
	@mkdir -p $(SCRATCH)
	@set -e; for engine in interp vm; do \
	  flags=""; if [ "$$engine" = vm ]; then flags="--bytecode --strict-bytecode"; fi; \
	  $(AILANG) run --quiet $$flags --package-dir sim --entry exchangeVm --args-json 0 sim/contact_exchange_test.ail > $(SCRATCH)/$@-$$engine.txt; \
	done; cmp $(SCRATCH)/$@-interp.txt $(SCRATCH)/$@-vm.txt; grep -Fx 'contact-exchange-ok' $(SCRATCH)/$@-vm.txt
	@$(SCRIPT_GATE) $@ $(SCRATCH)/$@.log 300 '^contact-reply-bridge: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_contact_reply_bridge.gd

arrival-contact-test: import
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) $@ $(SCRATCH)/$@.log 180 '^arrival-contact: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_arrival_contact.gd

arrival-flight-test: import ## Fly the quiet, biological and communicating orbits through the live ship
	@mkdir -p $(SCRATCH)
	@set -e; for flight in quiet bio radio; do \
	  $(SCRIPT_GATE) $@-$$flight $(SCRATCH)/$@-$$flight.log 900 '^arrival-flight: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_arrival_flight.gd -- --ship-demo --arrival-case=$$flight; \
	done

arrival-rehearsal-test: import ## Repeat the same decisions from each seeded orbit without a paced crossing
	@mkdir -p $(SCRATCH)
	@set -e; for flight in radio quiet bio; do \
	  $(SCRIPT_GATE) $@-$$flight $(SCRATCH)/$@-$$flight.log 300 '^arrival-flight: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_arrival_flight.gd -- --arrival-case=$$flight --from-orbit; \
	done

arrival-moving-reply-test: import ## Outrun the original listening window and review the eventual answer while flying to Alpha
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) $@ $(SCRATCH)/$@.log 300 '^arrival-flight: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_arrival_flight.gd -- --arrival-case=radio --from-orbit --leave-before-reply

test: arrival-survey-test contact-reply-test arrival-contact-test
