extends SceneTree

const Compare := preload("res://tools/voyage_compare.gd")
var failures := 0
var passed := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1
	else:
		passed += 1

func _initialize() -> void:
	var tape := Compare.read_tape()
	check(tape.size() == 2425 and tape[3].intents[0].k == "commit", "recorded two-leg voyage")
	var source := Compare.original_lines()
	check(source.size() == 2428 and source[0].ends_with('"minor":23}}'), "only negotiate the current protocol")
	check(source[2].contains("1.5844043907014474e-09") and source[5].contains('"plan_id":3}'), "preserve exact float and integer tokens")
	var bridge := Compare.ReplayBridge.new()
	bridge.prepare(source)
	check(bridge.wire_line(2, bridge.requests[2]) == source[2], "replay exact tick from original tape")
	check(bridge.wire_line(2, bridge.requests[3]) == "", "refuse reordered writes")
	check(bridge.wire_line(4, "bad") == "", "refuse invented writes")
	bridge.sent_at = 1000000
	bridge.record_receipt(4, 1019000)
	bridge.sent_at = 1020000
	bridge.record_receipt(5, 1130000)
	check(bridge.order_receipts == [19.] and bridge.beat_receipts == [110.], "write to confirmed tick classified by the input, without late polls")
	check(bridge.is_order.size() == 2425 and bridge.is_order.count(true) == 9, "no startup or quit in receipt counts")
	check(not Compare.valid_tape(tape.slice(1)), "reject missing first tick")
	check(not Compare.valid_tape(tape.slice(0, 1206)), "reject silent truncation")
	var stats := Compare.stats([0., 1., 20., 33.4, 50.1, 150.])
	check(stats.over_33 == 3 and stats.over_50 == 2 and stats.over_100 == 1, "long waits")
	check(stats.p99_ms == 150. and stats.maximum_ms == 150., "retain tail")
	check(Compare.digest(source) == "6facd1de6a694a0a636a027cadf4da6e478e2ba406aa89e1aa03e8d44d95e5e1", "full current-protocol input SHA-256")
	check(Compare.digest(Compare.original_lines(SimBridge.CIVIC_MINOR)) == "c169113acf68959e41a83a42a0a85c0367b8ce71243e243b1b509f619eaf71f4", "R0 input unchanged at 2.21")
	print("voyage-compare-test: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)
