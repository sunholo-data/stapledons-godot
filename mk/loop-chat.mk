# Handover Roadmap W3.1 & W3.2 (D-185, D-220, D-236, D-237, D-68, D-7):
# pure sim/loop/chat.ail strict-VM checks (crew talk, zero clock, zero morale/trust side-effect,
# View-only D-220 prompt, D-7 reply validation & codec, read-only light-delayed Earth thread).

.PHONY: loop-chat-test

loop-chat-test: ## W3.1/W3.2: crew talk, View-only D-220 prompt, light-delayed Earth thread, CallPanel/ChatsLog on the strict VM
	@mkdir -p $(SCRATCH)
	@out=$$($(LOOP_RUN) --bytecode --strict-bytecode --entry chatVm --args-json 0 sim/loop/chat_test.ail); \
	  echo "$$out"; \
	  test "$$(echo "$$out" | tail -1)" = "chat-ok" || { echo "loop-chat-test: FAIL"; exit 1; }
	@echo "loop-chat-test: ok (strict VM)"
