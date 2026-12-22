# R3 arrival. Real pointer and keyboard delivery on a compact helm.
.PHONY: arrival-course-test
arrival-course-test: import
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) arrival-course-test $(SCRATCH)/arrival-course.log 90 '^arrival-course: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT) --headless --path . --script tests/test_arrival_course.gd

test: arrival-course-test
