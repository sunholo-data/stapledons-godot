# Repeat the normal Crew screen and the day-241 decision

[Result](../voyage-rewrite-r0.md) · [Run definitions](reproduce.md) · [Playback](../voyage-r0-results.html#watch)

These are the instruments used for the last two experiments. The lab copy has no separate navigation registry. They run the game with the menu's direct start, AI networking off and the live clock. They send synthetic keys and save the resulting receipts. The ship is real, the news input is recorded and there is no human reaction-time measurement. The pause experiment activates each button through its signal, bypassing mouse hit testing. This is a private test session. Its orders never act on your game.

| Instrument | Seed | Output prefix | Checks in the recorded run |
|---|---:|---|---:|
| Normal Crew and Dispatch | 424242 | `trip` | 33 |
| Read Meera's request, leave time running | 107 | `read` | 33 |
| Pause and try **one** option per voyage | 107 | `medic`, `counselor` or `analyst` | 38 |

I extracted these three instruments into a fresh copy and verified all [five flights](instrument-check.tsv). The unpaused inspection moved from day 257 to day 283 in this repetition. All three paused choices held day 241 and reproduced the same queue and homecoming outcomes. The original observation of day 281 is retained in the recorder.

## Extract in a disposable copy

Start at the repository root with the measurements checked out. These commands create an isolated project from tracked files at `dd22e650`. Do not remove any assets from your working copy. Supply the same local non-Git data as in [the study](reproduce.md). Use `3a4fbc06` for the earlier game. Use Godot 4.7.2, the arm64 AILANG executable under test, and separate caches. The scripts and diffs below are the original measurement copies. They are kept here to preserve exactly what was run, including the historical control. The patches apply only to the extracted test driver.

```sh
set -eu
book="$PWD/design_docs/reports/voyage-r0/flight-probe.md"
out=$(mktemp -d "${TMPDIR:-/tmp}/voyage-probes.XXXXXX")
cd "$out"
awk '/^```gdscript$/{p=1;next} /^```$/{p=0} p' "$book" > trip.gd
for n in 1 2; do
  awk -v n="$n" '/^```diff$/{p=++i==n;next} /^```$/{p=0} p' "$book" > "$n.diff"
done
patch -s -o read.gd trip.gd < 1.diff
patch -s -o pause.gd read.gd < 2.diff
shasum -a 256 -c <<'DIGESTS'
4c1ceb1f388594b9505e53c5db51e8fd0e5ed170b82875b95f22624841841f91  trip.gd
12b2a3acd61032ef2636c40820e1957f8277da7c872977eae0376669d24d5d8b  read.gd
dfe07a30b2c6d02b7b10f425d6293f7be147e96b1bf827827456344c0184df37  pause.gd
DIGESTS
cd - >/dev/null
base=dd22e650
project="$out/source"
bin="$PWD/runtime/bin/ailang"
mkdir -p "$project/.godot/tmp" "$out/cache" "$out/home/.ailang"
git archive "$base" | tar -xf - -C "$project"
cp -cR data runtime areas_bundle audio_bundle observation_bundle planet_bundle \
  ship_commons_bundle ship_demo_bundle sky_bundle "$project/"
cp -cR .godot/imported .godot/global_script_class_cache.cfg .godot/uid_cache.bin "$project/.godot/"
cp -cR runtime/cache "$out/home/.ailang/"
if test -f "$project/data/starmap/reach_100pc.bin"; then
  mv "$project/data/starmap/reach_100pc.bin" "$out/navigation-only.bin"
fi
cp "$out/trip.gd" "$out/read.gd" "$out/pause.gd" "$project/.godot/tmp/"
```

## Repeat one or more flights

Keep the same shell and choose the calls you need. Use a fresh output directory for each series. On the Mac the original runs used Launch Services. The example runs without a window. An unscored display check on an **idle** Mac can replace `--headless` with `--audio-driver Dummy` for the first call. The native version also requires 30 nonempty `clicks` samples. Do not start a GPU run during training. Check the log and output, as `open` alone does not report the game's status.

```sh
run_voyage_probe() {
  test ! -e "$out/$2.json"
  /usr/bin/open -nW --stdout "$out/$2.stdout" --stderr "$out/$2.stderr" \
    --env HOME="$out/home" --env TMPDIR="${TMPDIR:-/tmp}" --env AI_LIVE= \
    --env AILANG_BIN="$bin" --env AILANG_CACHE_DIR="$out/cache" \
    --env FLIGHT_BASE="$out/$2" /Applications/Godot.app --args \
    --headless --path "$project" --script ".godot/tmp/$1.gd" -- --ship-demo
  grep "^review-trip: $3 checks, 0 failures$" "$out/$2.stdout"
  if grep 'SCRIPT ERROR\|^FAIL ' "$out/$2.stdout" "$out/$2.stderr"; then return 1; fi
  jq -e '(.stars == 335189 and (.legs | length) == 2 and
    [.legs[].phase] == ["at_rest","at_rest"] and
    [.legs[].turn] == [224,449] and (.monthly | length) == 15)' "$out/$2.json"
}
run_voyage_probe trip trip 33
run_voyage_probe read read 33
for member in medic counselor analyst; do
  run_voyage_probe pause "$member" 38
done
```

An accepted run records the controlled order of sends and the live reply times. Actual tick IDs and total counts can vary with startup, pressing keys and completing the held departure. Every leg must finish at rest. For the unpaused watch, the dates on which the crew panel opens and the lead card changes are **observations**. For the three paused runs, compare `prior` and `paused` before assessing the option. The first receipt can finish a step already in flight. A later receipt cannot advance either clock. Compare the assignment, queued order and later ship state separately. The app's current gap between the offered and applied outcome is a finding, never an expectation to keep.

- [Normal Crew runs](panel-runs.tsv) · [Timing by phase](panel-phases.tsv) · [All presses](panel-inputs.tsv) · [Conditions](panel-conditions.tsv)
- [Meera's options](crew-buttons.tsv) · [Byte-for-byte comparison](crew-choices.tsv) · [Measured timeline](watch-days.tsv)

## Instrument 1 · Direct start, normal Crew, news reply and return

```gdscript
extends SceneTree
# Simulated input on the regular host loop, including a real held space event.
class Launcher extends "res://main.gd":
	func _ready() -> void: pass

var demo: Node
var helm: GalaxyMap
var sim: SimBridge
var n := 0
var failed := 0
var source := ""
const A := "CNS5:3627"
const B := "Gaia DR3 4472832130942575872"
func check(ok: bool, label: String) -> bool:
	n+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)
	return ok

func press(code: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.pressed=down
	e.physical_keycode=code
	e.keycode=code
	if demo.navigation_window.visible:
		demo.navigation_window.window_input.emit(e)
		helm._input(e)
	else:
		demo._unhandled_input(e)

func settle(delay: int) -> void:
	var until := Time.get_ticks_msec()+delay
	while Time.get_ticks_msec()<until:
		await process_frame

func _initialize() -> void:
	run.call_deferred()

var frames := []
var confirmed := []
var clicks := []
var start_us := 0
var prev_us := 0
var prev_sim := 0.0
var started := 0
var section := "bridge"
var monthly := []
var turn := -1
var legs := []
var sample_click := 0
var native := false
var crew_views := []
var echo_times := []
var prior_tick := -1

func clicked() -> void:
	if sample_click > 0:
		clicks.append((Time.get_ticks_usec()-sample_click)/1000.)
		sample_click=0

func snapshot(_events: Array) -> void:
	var day=int(sim.crew.get("turn",0))
	if day>0 and day!=turn and (day-1)%30==0:
		monthly.append([sim.world.tick,day,section])
	turn=day
	confirmed.append([int(sim.world.tick),(Time.get_ticks_usec()-start_us)/1000.,str(sim.world.ship.phase),section,day])
	if prior_tick >= 0 and prior_tick+1 != int(sim.world.tick):
		check(false, "discontinuity")
	prior_tick=int(sim.world.tick)

func frame() -> void:
	var now:=Time.get_ticks_usec()
	var busy:=sim.send_ms_total
	frames.append([(now-start_us)/1000.,(now-prev_us)/1000.,section,sim.world.ship.phase,int(sim.world.tick),busy-prev_sim])
	prev_us=now
	prev_sim=busy

func stations() -> bool:
	var expected := {KEY_C:"crew",KEY_Y:"archive",KEY_U:"voyage",KEY_X:"contact",KEY_P:"paused"}
	var run := [KEY_C,KEY_U,KEY_X,KEY_Y,KEY_P, KEY_U,KEY_Y,KEY_C,KEY_P,KEY_X, KEY_P,KEY_C,KEY_X,KEY_U,KEY_Y]
	for code in run:
		for opening in [true,false]:
			var e := InputEventKey.new()
			e.physical_keycode=code
			e.keycode=code
			e.pressed=true
			sample_click=Time.get_ticks_usec()
			root.push_input(e,true)
			var release=e.duplicate()
			release.pressed=false
			root.push_input(release,true)
			await process_frame
			var state: String = "paused" if demo.is_time_paused() else ("bridge" if demo.consoles.focused=="" else demo.consoles.focused)
			if code==KEY_C and opening:
				var panel:CrewConsole=demo.consoles.crew_console
				if panel==null or panel.active_view!="decisions" or panel.decision_cards==null:return false
				crew_views.append(panel.decision_cards.get_situations().size())
			if state != (expected[code] if opening else "bridge"):
				print("MENU error ",expected[code]," ",opening," ",state)
				return false
			await settle(145)
	print("INPUTS ",clicks.size())
	return not native or clicks.size()==30

func travel(target: String) -> bool:
	var first=target==A
	var speed=1 if first else 4
	section="review_"+str(speed)
	press(KEY_M)
	await process_frame
	if not check(helm.mode=="helm" and demo.navigation_window.visible,"chart visible"):return false
	if first:
		if not check(helm.field_value(sim.world,"journey.plan.target.id")==A,"Alpha selected"):return false
	else:
		var old:=int(sim.world.journey.get("plan_id",0))
		helm.plan_home()
		var end:=Time.get_ticks_msec()+8000
		while (int(sim.world.journey.get("plan_id",0))==old or helm.journey_state()!="planned") and Time.get_ticks_msec()<end and sim.last_error.is_empty():await process_frame
		print("HOME ",helm.journey_state()," ",sim.last_error," ",helm.field_value(sim.world,"journey.plan.target.id"))
		if not check(helm.field_value(sim.world,"journey.plan.target.id")==target and int(sim.world.journey.get("plan_id",0))!=old,"plot Sol"):return false
	await settle(375)
	press(KEY_ENTER)
	await process_frame
	if not check(helm.dialog.visible,"review"):return false
	var t:=Time.get_ticks_usec()
	press(KEY_SPACE)
	while not demo.live_journey and Time.get_ticks_usec()-t<9000000 and sim.last_error.is_empty():await process_frame
	press(KEY_SPACE,false)
	print("DEPART ",target," ",helm.journey_state()," ",sim.last_error," ",sim.last_refused," ",(Time.get_ticks_usec()-t)/1000.)
	if not check(demo.live_journey and helm.journey_state()=="committed" and Time.get_ticks_usec()-t>=1250000,"held to depart"):return false
	if demo.navigation_window.visible: demo.consoles.leave()
	if not first:demo.consoles.strategy_dock.trigger("fast_pace")
	if not check(int(demo.strategy_pace_mult)==speed,"pace"):return false
	section="out" if first else "home"
	var last: String=""
	var deadline := Time.get_ticks_msec()+255000
	var seen := []
	var takeoff := int(sim.world.tick)
	var begin:=Time.get_ticks_usec()
	while demo.live_journey and Time.get_ticks_msec()<deadline and sim.last_error.is_empty():
		var phase := str(sim.world.ship.phase)
		if last!=phase:
			last=phase
			seen.append(phase)
			print("SHIP ", phase," ",sim.world.tick," time_ms=",Time.get_ticks_msec()," at ",demo.strategy_pace_mult)
		if not sim.crew.get("holds",[]).is_empty():
			print("HELD ",sim.world.tick)
			break
		await process_frame
	var ms:=(Time.get_ticks_usec()-begin)/1000.
	legs.append({"target":target,"pace":speed,"ticks":int(sim.world.tick)-takeoff,"ms":ms,"clock":sim.world.clock.duplicate(true),"turn":turn,"monthly":monthly.size(),"phase":sim.world.ship.phase})
	print("ARRIVE ",target," ",helm.journey_state()," ",sim.world.tick," ",sim.last_error," ",sim.world.clock," ",ms," ",monthly.size())
	if not check(seen.has("boosting") and seen.has("cruising") and seen.has("braking"),"three phases"):return false
	if not check(not demo.live_journey and helm.journey_state()=="arrived" and demo.sky.beta==0. and sim.last_error.is_empty(),"arrival at rest"):return false
	if not check(helm.field_value(sim.world,"journey.plan.target.id")==target,"arrive at selected star"):return false
	section="arrival_"+str(speed)
	await settle(1100)
	demo.dismiss_arrival()
	return true

func examine_arrival() -> bool:
	section="inbox"
	await settle(390)
	var deck:VoyageEventDeck=demo.consoles.voyage_event_deck
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_F6
	key.keycode=KEY_F6
	key.pressed=true
	var start:=Time.get_ticks_usec()
	root.push_input(key,true)
	key=key.duplicate()
	key.pressed=false
	root.push_input(key,true)
	await process_frame
	var ms:=(Time.get_ticks_usec()-start)/1000.
	var card:=deck.get_active_event()
	print("INBOX ",deck.is_card_open()," ",card.get("template_id","-")," ",card.get("order_id","-")," ",deck.get_pending_decision_count()," ",ms," paused=",demo.is_time_paused())
	if not check(deck.is_card_open() and card.get("template_id","-")=="disc_orbital_arrival" and card.has("order_id") and demo.is_time_paused(),"F6 reviews live arrival"):return false
	if not check(card.effects.size()==2 and card.effects[0].choice_id=="begin_orbital_survey" and card.effects[1].choice_id=="rest_and_harvest_first", "two arrival options"):return false
	await settle(400)
	var tau:float=sim.world.clock.tau
	var orders:int=deck.get_pending_decision_count()
	await settle(1800)
	if not check(sim.world.clock.tau==tau and deck.get_pending_decision_count()==orders and deck.is_card_open(),"no answer or time spent"):return false
	deck.dismiss_card()
	await process_frame
	if not check(not demo.is_time_paused() and not deck.is_card_open() and deck.get_pending_decision_count()==orders,"defer and resume"):return false
	print("DEFER ",card.order_id," choices=",card.effects.size()," pending=",orders)
	return true

func replay_news() -> bool:
	section="echo"
	var lines=FileAccess.get_file_as_string("res://tests/replays/scene/m4_scene_session.ndjson").split("\n",false)
	for idx in [1208,1209]:
		var data=JSON.parse_string(lines[idx])
		if not check(data.intents.size()==1 and data.intents[0].k==("ai_open" if idx==1208 else "record"),"recording"):return false
		var t:=Time.get_ticks_usec()
		if not check(sim.send(data.intents, data.dtau) and sim.last_refused.is_empty(),"accepted recorded news"):
			print("NEWS ERROR ",sim.last_error," ",sim.last_refused.size())
			return false
		echo_times.append((Time.get_ticks_usec()-t)/1000.)
		await process_frame
	print("ECHO ",echo_times)
	await settle(300)
	return true

func run() -> void:
	source = OS.get_environment("FLIGHT_BASE")
	Engine.max_fps=60
	root.size=Vector2i(1920,1080)
	var launcher := Launcher.new()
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
	if not check(sim.record_path.is_empty() and not demo.consoles._is_recording_display_audit(),"customer panels"):finish();return
	sim.record_sent=true
	if not check(demo.consoles._event_deck_enabled and not demo.frame_check.upload_enabled and not sim.reach.meta.registry_loaded,"local route"):finish();return
	if not check(demo.journey_auto_tick and sim.last_seed==424242 and demo.ai_session==null, "normal realtime schedule"):finish();return
	print("BEGIN game events=",demo.consoles._event_deck_enabled," ",helm.journey_state()," ",ready.identity.counts," stars ",demo.sky.starfield.count)
	start_us=Time.get_ticks_usec()
	prev_us=start_us
	prev_sim=sim.send_ms_total
	process_frame.connect(frame)
	sim.stepped.connect(snapshot)
	if native:RenderingServer.frame_post_draw.connect(clicked)
	await settle(1500)
	if not check(await stations(),"30 station transitions"):finish();return
	print("CREW VIEWS ",crew_views)
	if not check(crew_views.size()==3 and crew_views.min()>0,"live decisions default"):finish();return
	if not await travel(A):finish();return
	if not await examine_arrival():finish();return
	if not await replay_news():finish();return
	if not await travel("Sol"):finish();return
	check(monthly.size()>=10,"at least ten monthly updates")
	check(legs[0].ms+legs[1].ms>=60000,"at least a minute in transit")
	check(sim.last_error.is_empty() and not demo.live_journey, "complete")
	finish()

func finish() -> void:
	if start_us!=0:
		process_frame.disconnect(frame)
		sim.stepped.disconnect(snapshot)
		if native:RenderingServer.frame_post_draw.disconnect(clicked)
		var f:=FileAccess.open(source+".json",FileAccess.WRITE)
		f.store_line(JSON.stringify({"views":crew_views,"sent":sim.sent_log,"native":native,"stars":demo.sky.starfield.count,"seed":sim.last_seed,"size":[root.size.x,root.size.y],"frames":frames,"confirmed":confirmed,"monthly":monthly,"legs":legs,"echo":echo_times,"clicks":clicks}))
		f.close()
	print("review-trip: %d checks, %d failures" % [n,failed])
	quit(1 if failed>0 else 0)

```

## Instrument 2 · Leave time running while reading

```diff
--- default-trip
+++ regular
@@ -53 +53,3 @@
-var crew_views := []
+var actor: String
+var disposition := {}
+var last_receipt := []
@@ -98 +99,0 @@
-				crew_views.append(panel.decision_cards.get_situations().size())
@@ -105,0 +107,65 @@
+var watch := []
+func capture_hold(state:String) -> void:
+	var c: CrewConsole=demo.consoles.crew_console
+	var situations: Array=[]
+	if demo.consoles.focused=="crew" and c!=null and c.decision_cards!=null:
+		for card in c.decision_cards.get_situations():
+			situations.append(str(card.id))
+	var held:Dictionary=sim.crew.holds[0] if not sim.crew.holds.is_empty() else {}
+	var medic:Dictionary=CrewConsoleModel.member(sim.crew,"medic")
+	var row:Dictionary={"fatigue":medic.indicators.fatigue,"morale":medic.indicators.morale,"trust":medic.trust,"stage":state,"time_ms":Time.get_ticks_msec(),"tick":int(sim.world.tick),"turn":int(sim.crew.turn),"tau":sim.world.clock.tau,"t":sim.world.clock.t,"hold_id":held.get("id","-"),"stress":medic.indicators.stress,"work":medic.work_state,"status":demo.consoles.crew_screen_view().client.crew.status,"console":demo.consoles.focused,"paused":demo.is_time_paused(),"situations":situations}
+	print("WATCH ",JSON.stringify(row))
+	watch.append(row)
+
+func toggle_crew() -> void:
+	var key:=InputEventKey.new()
+	key.physical_keycode=KEY_C
+	key.keycode=KEY_C
+	key.pressed=true
+	root.push_input(key,true)
+	key=key.duplicate()
+	key.pressed=false
+	root.push_input(key,true)
+	await process_frame
+
+func watch_hold() -> bool:
+	capture_hold("first")
+	if not check(watch[0].hold_id=="h241-breakdown-medic","medic hold"):return false
+	var paused:=actor!="read"
+	if paused:
+		demo.consoles.strategy_dock.trigger("pace")
+		if not check(demo.is_time_paused(),"pause with P"):return false
+	else:
+		await settle(1500)
+	capture_hold("bridge")
+	await toggle_crew()
+	capture_hold("open")
+	await settle(2600)
+	capture_hold("after")
+	var c: CrewConsole=demo.consoles.crew_console
+	if not check(watch[3].console=="crew" and c!=null and c.active_view=="decisions","crew opened"):return false
+	if paused:
+		if not check(watch[3].turn==watch[1].turn and watch[3].tau==watch[1].tau,"paused under crew"):return false
+		var board:CrewDecisionCards=c.decision_cards
+		if not check(board!=null and watch[3].situations.has("concern_issue-q-t241a8-medic"),"recovery card"):return false
+		var chosen:String="concern_issue-q-t241a8-medic:"+actor
+		var btn:Button=board.assign_buttons.get(chosen)
+		if not check(btn!=null and not btn.disabled,"option offered"):return false
+		var old:int=sim.sent_log.size()
+		disposition={"member":actor,"control":chosen,"before":sim.queued.duplicate(true)}
+		btn.pressed.emit()
+		disposition["assignments"]=c._decision_assignments.duplicate(true)
+		disposition["queued"]=sim.queued.duplicate(true)
+		disposition["feedback"]=c.last_decision_deltas.duplicate(true)
+		await settle(250)
+		disposition["sent_in_pause"]=sim.sent_log.size()-old
+		disposition["armed"]=c.armed
+		print("CHOICE ",JSON.stringify(disposition))
+	capture_hold("action")
+	await toggle_crew()
+	if paused:demo.consoles.strategy_dock.trigger("pace")
+	await settle(1000)
+	capture_hold("closed")
+	if not check(watch[5].console=="","crew closed"):return false
+	return check(not demo.is_time_paused(),"can continue")
+
@@ -147 +213 @@
-		if not sim.crew.get("holds",[]).is_empty():
+		if not sim.crew.get("holds",[]).is_empty() and watch.is_empty():
@@ -149 +215 @@
-			break
+			if not await watch_hold(): return false
@@ -216 +282 @@
-	launcher._start_current_ship(true, {"ai":false,"from_menu":true,"opening_mode":"direct","seed":424242,"size":root.size})
+	launcher._start_current_ship(true, {"ai":false,"from_menu":true,"opening_mode":"direct","seed":107,"size":root.size})
@@ -222,0 +289 @@
+	actor=source.get_file().get_slice("-",0)
@@ -226 +293 @@
-	if not check(demo.journey_auto_tick and sim.last_seed==424242 and demo.ai_session==null, "normal realtime schedule"):finish();return
+	if not check(demo.journey_auto_tick and sim.last_seed==107 and demo.ai_session==null, "normal realtime schedule"):finish();return
@@ -236,2 +302,0 @@
-	print("CREW VIEWS ",crew_views)
-	if not check(crew_views.size()==3 and crew_views.min()>0,"live decisions default"):finish();return
@@ -240 +305 @@
-	if not await replay_news():finish();return
+
@@ -241,0 +307,2 @@
+	capture_hold("home")
+	check(watch.size()==7,"inspect watch to arrival")
@@ -253 +320 @@
-		f.store_line(JSON.stringify({"views":crew_views,"sent":sim.sent_log,"native":native,"stars":demo.sky.starfield.count,"seed":sim.last_seed,"size":[root.size.x,root.size.y],"frames":frames,"confirmed":confirmed,"monthly":monthly,"legs":legs,"echo":echo_times,"clicks":clicks}))
+		f.store_line(JSON.stringify({"sent":sim.sent_log,"disposition":disposition,"watch":watch,"native":native,"stars":demo.sky.starfield.count,"seed":sim.last_seed,"size":[root.size.x,root.size.y],"frames":frames,"confirmed":confirmed,"monthly":monthly,"legs":legs,"echo":echo_times,"clicks":clicks}))
```

## Instrument 3 · Pause on the first frame and choose once

```diff
--- regular
+++ paused-choice
@@ -55 +55,3 @@
-var last_receipt := []
+var pause_probe := []
+var taking_pause := false
+var at_pause := {}
@@ -64,0 +67 @@
+	if taking_pause:pause_probe.append([sim.world.tick,sim.world.clock.tau,sim.world.clock.t,sim.crew.turn])
@@ -135,0 +139,2 @@
+		at_pause={"pending":sim.in_flight(),"tick":int(sim.world.tick),"sent":int(sim.sent_log[-1].tick),"tau":sim.world.clock.tau,"t":sim.world.clock.t}
+		taking_pause=true
@@ -148 +153,4 @@
-		if not check(watch[3].turn==watch[1].turn and watch[3].tau==watch[1].tau,"paused under crew"):return false
+		taking_pause=false
+		print("PAUSE ",at_pause," steps=",pause_probe.size()," first=",pause_probe[0] if not pause_probe.is_empty() else []," last=",pause_probe[-1] if not pause_probe.is_empty() else [])
+		if not check(watch[3].turn==watch[1].turn and not pause_probe.is_empty() and demo.is_time_paused(),"same day"):return false
+		if not check((pause_probe[0][1]==at_pause.tau or (at_pause.pending and pause_probe[0][0]==at_pause.sent and at_pause.sent==at_pause.tick+1)) and pause_probe.all(func(x):return x[1]==pause_probe[0][1] and x[2]==pause_probe[0][2]),"paused after outstanding receipt"):return false
@@ -320 +328 @@
-		f.store_line(JSON.stringify({"sent":sim.sent_log,"disposition":disposition,"watch":watch,"native":native,"stars":demo.sky.starfield.count,"seed":sim.last_seed,"size":[root.size.x,root.size.y],"frames":frames,"confirmed":confirmed,"monthly":monthly,"legs":legs,"echo":echo_times,"clicks":clicks}))
+		f.store_line(JSON.stringify({"paused":pause_probe,"prior":at_pause,"sent":sim.sent_log,"disposition":disposition,"watch":watch,"native":native,"stars":demo.sky.starfield.count,"seed":sim.last_seed,"size":[root.size.x,root.size.y],"frames":frames,"confirmed":confirmed,"monthly":monthly,"legs":legs,"echo":echo_times,"clicks":clicks}))
```
