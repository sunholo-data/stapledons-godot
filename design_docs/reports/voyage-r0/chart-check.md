# From selecting a star to getting the course back

[Findings](../voyage-rewrite-r0.md#the-chart-arrival-and-opening) · [Every plot](chart-plots.tsv) · [Every shortcut](chart-presses.tsv) · [Trip orders](review-trip-orders.tsv)

## What the tests measured

The local recorder on the first review app was called after the chart's shortcut handler. It could observe an already closed window, and the handler's cost would be missing from the result. At `45e9c9a7` the window reports a press before handling it. In a headless regression test, a 30 ms delay on closing the chart was missing before this change. Now the test sees it and detects all three changes of view. A report that lacks `chart_input_before_shortcuts: true` and contains press samples gets a warning in the guide.

On the M4 Max, eight fresh 1920 × 1080 windows used 335,189 stars, the standard menu Crew panel, seed 424242 and the bundled release on the normal `main` route. Each opened, paused, resumed, closed and reopened the chart. The script selected Barnard's Star and Alpha Centauri A alternately four times with the clock running and four times while paused. Half of the runs began paused. Two of each four used the blocking control. All 48 pause, resume and close presses had exactly one recorder row each, with a matching change of view. In all 64 selections, immediate confirmation of the old plan failed, the game accepted the requested star, the plan ID increased, and the subsequent review showed that same plan. No departure order was sent.

The clock starts immediately before `GalaxyMap.select_by_id`, after any pointer targeting a human would do. The [plot table](chart-plots.tsv) records these times in milliseconds.

| Column | Meaning |
|---|---|
| `local_ms` | Time to select the star locally and check that the earlier plan cannot be signed |
| `receipt_ms` | The separate recorder interval from sending the plot until its reply is applied. Includes reading and decoding |
| `applied_ms` | Selection to observing the accepted plan at `stepped`. Includes scheduling before sending |
| `first_draw_ms` | Selection to the next `frame_post_draw` |
| `confirmed_draw_ms` | Selection to the first `frame_post_draw` after application |
| `draw_before_apply` | 1 if a frame was submitted while the plan was still pending. The frame contents were not read back |

A submission is a timing proxy. It cannot say when the pixels appeared or what the player saw. The columns overlap. The chart driver samples the initial draw and confirmed draw separately, so a draw satisfying both can differ by a few microseconds. The [key table](chart-presses.tsv) reports time in the synthetic shortcut call and the recorder's press-to-submission interval. The event goes to the chart window, without passing through a physical keyboard. No typed text, credentials, or press contents are stored by the game. The scripted actions are known from the test.

The medians in the report pool 16 selections per clock and layer setting, averaging the middle pair. Shortcuts use eight samples per action per layer. The visible batch ran first. CPU work was in progress for part of the test. A preflight reading of 22% GPU use delayed one hidden launch. We resumed after three idle readings and performed another check at each launch. All actual preflight readings were below 15%. Remote display processes disqualify scoring. These small samples describe where a wait occurred. Use the separate frozen-world [layer measurements](chart-layer.tsv) for drawing cost in isolation.

In a separate headless run of the [two-leg flight](flight-probe.md), use this revision and add `--voyage-trace` after `--ship-demo` to repeat the check. It passed 33 checks. All 2,743 sends matched the recorder on tick and number of intents, including a final empty heartbeat received on shutdown after the flight probe had disconnected. Each of the [seven orders](review-trip-orders.tsv) had one receipt. There were 15 monthly marks and two arrivals at rest, on days 224 and 449. The first and last tick IDs vary with test timing.

## Repeat the chart test

Use the [disposable project setup](flight-probe.md#extract-in-a-disposable-copy) from the root of this checkout. Change `base=dd22e650` to `base=45e9c9a7` before extracting. Keep that shell's `out`, `project` and `bin` for the next commands. The first 39 lines of the trip driver supply the common launcher, constants, input, check and wait functions.

```sh
book="$PWD/design_docs/reports/voyage-r0/chart-check.md"
sed -n '1,39p' "$out/trip.gd" > "$out/chart.gd"
awk '/^```gdscript$/{p=1;next} /^```$/{p=0} p' "$book" >> "$out/chart.gd"
awk '/^```diff$/{p=1;next} /^```$/{p=0} p' "$book" > "$out/hidden.diff"
patch -s -o "$out/chart-hidden.gd" "$out/chart.gd" < "$out/hidden.diff"
(cd "$out" && shasum -a 256 -c <<'DIGESTS'
fbfbf0731e59265a89442d41a481ba857d5f38c9df0abccd4744a61e2242d82f  chart.gd
26566e2a32d1ce0d7faf8b3c215587837e8a22190c118ae4ee71c8b6e369e21a  chart-hidden.gd
DIGESTS
)
cp "$out/chart.gd" "$out/chart-hidden.gd" "$project/.godot/tmp/"
```

On an idle Mac, run each check separately. The examples below use zsh. The output JSON includes a path to the raw local journal. For each plot, match the tick and the single intent against a `replies` entry. Compare the receipt times exactly. Match each scripted shortcut's submission time to the entry in `press_and_submit_ms`. Check for any script errors and for the 64 or 68 check summary before using a run. Keep each run's home separate.

```sh
run_voyage_chart() {
  local name="chart-$1" driver="$2" paused="$3"
  local -a flags
  flags=()
  if [ "$4" = control ]; then flags=(--voyage-control); fi
  local profile="$out/$name-home"
  test ! -e "$profile" || return 1
  local gpu=$(ioreg -r -d 1 -c IOAccelerator | grep -o '"Device Utilization %"=[0-9]*' | head -1 | cut -d= -f2)
  [[ "$gpu" == <-> ]] && (( gpu < 15 )) || return 1
  mkdir -p "$profile/.ailang"
  cp -cR runtime/cache "$profile/.ailang/"
  /usr/bin/open -nW --stdout "$out/$name.stdout" --stderr "$out/$name.stderr" \
    --env HOME="$profile" --env TMPDIR="${TMPDIR:-/tmp}" --env AI_LIVE= \
    --env AILANG_BIN="$bin" --env AILANG_CACHE_DIR="$out/cache" \
    --env FLIGHT_BASE="$out/$name" --env PAUSED_FIRST="$paused" /Applications/Godot.app --args \
    --resolution 1920x1080 --rendering-method forward_plus --audio-driver Dummy \
    --path "$project" --script ".godot/tmp/$driver.gd" -- --ship-demo --voyage-trace "${flags[@]}"
  if grep 'SCRIPT ERROR\|^FAIL ' "$out/$name.stdout" "$out/$name.stderr"; then return 1; fi
  grep -E '^review-chart: (64|68) checks, 0 failures$' "$out/$name.stdout"
  jq -e '(.failures==0 and .native and .seed==424242 and .stars==335189 and
    (.orders|length)==8 and (.presses|length)==6 and all(.presses[]; .attribution) and
    all(.orders[]; .plan_id==(.prior+1) and .expected==.target))' "$out/$name.json"
}
run_voyage_chart a chart 0 trial
run_voyage_chart b chart 0 control
run_voyage_chart c chart 1 control
run_voyage_chart d chart 1 trial
run_voyage_chart e chart-hidden 1 trial
run_voyage_chart f chart-hidden 1 control
run_voyage_chart g chart-hidden 0 control
run_voyage_chart h chart-hidden 0 trial
```

## Chart driver after the shared first 39 lines

```gdscript
var trace: Node
var native := false
var presses := []
var orders := []
var measuring := {}

func elapsed() -> float:
	return (Time.get_ticks_usec() - measuring.begin) / 1000.0

func submitted() -> void:
	if measuring.is_empty(): return
	if not measuring.has("first_draw_ms"): measuring.first_draw_ms = elapsed()
	if measuring.has("tick") and not measuring.has("confirmed_draw_ms"):
		measuring.confirmed_draw_ms = elapsed()

func received(_events: Array) -> void:
	if measuring.is_empty() or measuring.has("tick"): return
	var id := int(sim.world.journey.plan_id)
	if id == measuring.prior: return
	var tick := int(sim.world.tick)
	var receipt: Array = trace.replies[-1]
	var request: Dictionary = sim.sent_log[-1]
	measuring.applied_ms = elapsed()
	measuring.receipt_ms = receipt[3]
	measuring.plan_id = id
	measuring.tick = tick
	measuring.target = str(helm.field_value(sim.world,"journey.plan.target.id"))
	check(tick == int(receipt[1]) and tick == int(request.tick) and request.intents.size() == 1 and int(receipt[2]) == 1, "matched receipt")
	check(request.intents[0].k == "plan" and request.intents[0].target.id == measuring.expected and measuring.target == measuring.expected and sim.last_refused.is_empty(),"exact accepted plan")

func chart_key(code: Key, label: String, expect_paused: bool, expect_open: bool) -> void:
	var start := Time.get_ticks_usec()
	var samples: int = trace._submit.size()
	press(code)
	press(code,false)
	var handler := (Time.get_ticks_usec()-start)/1000.0
	await process_frame
	await process_frame
	check(demo.is_time_paused() == expect_paused and demo.navigation_window.visible == expect_open,label+" state")
	var row := {"action":label,"handler_ms":handler}
	if native:
		if check(trace._submit.size() == samples+1,label+" counted once"):
			var result: Array = trace._submit[samples]
			row.submit_ms = result[1]
			row.attribution = result[2]
			check(result[2] == true and result[1] >= handler - 0.25,label+" change includes handler")
	presses.append(row)
	await settle(180)

func switch_target(id: String) -> bool:
	var start := Time.get_ticks_usec()
	measuring = {"begin":start,"expected":id,"prior":int(sim.world.journey.plan_id),"paused":demo.is_time_paused()}
	if not check(helm.select_by_id(id) and not helm.open_commit_dialog(),"no confirmation of old plan"):return false
	measuring.return_ms = elapsed()
	var cutoff := start+7500000
	while not measuring.has("confirmed_draw_ms") and Time.get_ticks_usec()<cutoff and sim.last_error.is_empty():
		await process_frame
		if not native: submitted()
	if not check(measuring.has("confirmed_draw_ms") and measuring.has("applied_ms") and sim.last_error.is_empty(),"received plot"):return false
	if not check(helm.open_commit_dialog() and helm.dialog_plan_id == measuring.plan_id,"same confirmed plan"):return false
	helm.close_commit_dialog()
	measuring.erase("begin")
	orders.append(measuring)
	print("PLOT ", JSON.stringify(measuring))
	measuring={}
	await settle(200)
	return true

func run() -> void:
	source = OS.get_environment("FLIGHT_BASE")
	Engine.max_fps=60
	root.size=Vector2i(1920,1080)
	var launcher:=Launcher.new()
	launcher.set_process(false)
	root.add_child(launcher)
	native=DisplayServer.get_name()!="headless"
	launcher._start_current_ship(true, {"ai":false,"from_menu":true,"opening_mode":"direct","seed":424242,"size":root.size})
	demo=current_scene
	demo.frame_check.upload_enabled=false
	var ready:Dictionary=await ShipReviewReadiness.wait(demo,60000)
	if not check(ready.ok and demo.ready_ok and demo.journey_sim!=null,"real bridge"): finish();return
	sim=demo.journey_sim
	helm=demo.journey_map
	trace=demo.get_node_or_null("VoyageTrace")
	if not check(trace!=null and not sim.reach.meta.registry_loaded and demo.ai_session==null and demo.sky.starfield.count==335189,"real route"):finish();return
	sim.record_sent=true
	sim.stepped.connect(received)
	if native:RenderingServer.frame_post_draw.connect(submitted)
	await settle(1000)
	press(KEY_M)
	await settle(350)
	if not check(helm.mode=="helm" and demo.navigation_window.visible and not demo.is_time_paused(),"helm visible"):finish();return
	await chart_key(KEY_P,"pause",true,true)
	await chart_key(KEY_P,"resume",false,true)
	await chart_key(KEY_ESCAPE,"close",false,false)
	press(KEY_M)
	await settle(350)
	if not check(helm.mode=="helm" and demo.navigation_window.visible,"reopened"):finish();return
	for pass_index in 2:
		var paused_first := OS.get_environment("PAUSED_FIRST") == "1"
		var paused := (pass_index==0)==paused_first
		if paused != demo.is_time_paused():
			await chart_key(KEY_P,"pause" if paused else "resume",paused,true)
		await settle(300)
		for id in [B,A,B,A]:
			if not await switch_target(id):finish();return
	if demo.is_time_paused():await chart_key(KEY_P,"resume",false,true)
	await chart_key(KEY_ESCAPE,"close",false,false)
	check(orders.size()==8 and presses.size()==6 and not demo.live_journey and not helm.dialog.visible and not helm.armed,"all actions")
	check(sim.sent_log.all(func(req):return req.intents.all(func(i):return i.k!="commit")),"no departure")
	finish()

func finish() -> void:
	if RenderingServer.frame_post_draw.is_connected(submitted):RenderingServer.frame_post_draw.disconnect(submitted)
	if sim != null:
		if sim.stepped.is_connected(received):sim.stepped.disconnect(received)
		var f:=FileAccess.open(source+".json",FileAccess.WRITE)
		f.store_line(JSON.stringify({"native":native,"stars":demo.sky.starfield.count,"seed":sim.last_seed,"control":sim.blocking_control,"checks":n,"failures":failed,"presses":presses,"orders":orders,"trace":trace.base_path}))
		f.close()
	print("review-chart: %d checks, %d failures" % [n,failed])
	quit(1 if failed>0 else 0)

```

## Same test with D pressed once

```diff
--- chart.gd
+++ chart-hidden.gd
@@ -107,0 +108,10 @@
+func hide_gas() -> void:
+	var event := InputEventKey.new()
+	event.keycode=KEY_D
+	event.physical_keycode=KEY_D
+	event.pressed=true
+	check(helm.ism_layer.visible,"gas starts visible")
+	helm._unhandled_input(event)
+	check(not helm.ism_layer.visible,"D hides the gas")
+	await settle(350)
+
@@ -131,0 +142 @@
+	await hide_gas()
@@ -137,0 +149 @@
+	check(not helm.ism_layer.visible,"gas remains hidden")
@@ -147,0 +160 @@
+	check(not helm.ism_layer.visible,"hidden throughout")
```
