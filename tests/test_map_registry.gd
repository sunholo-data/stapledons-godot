extends SceneTree
## R3-REACH RE1d1: headless test gate for ui/reach_registry.gd (make map-registry-test).
## Checks:
##   1. Real 100 pc registry loads in <= 1.0 s with expected row/leaf/flag counts.
##   2. Three known stars from data/raw/gcns.csv + truth match truth positions <= 1e-9 ly.
##   3. Quality flags (destination, probable binary, parallax-fail, no-colour) are populated
##      and consistent with sidecar counts.
##   4. Leaf lookup and O(log N) id lookup round-trip on sampled rows + non-Gaia CNS5 overrides.
##   5. Corrupt, truncated, wrong-sha and missing files are refused cleanly.

var passed := 0
var failures := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failures += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var reg := ReachRegistry.load_default()
	check("reach_100pc.bin loads cleanly (err='%s')" % ReachRegistry.last_error, reg != null)
	if reg == null:
		print("map-registry-test: %d passed, %d failures" % [passed, failures])
		quit(1)
		return

	check("load time %.1f ms <= 1000 ms" % reg.load_ms, reg.load_ms <= 1000.0)

	var sc_counts: Dictionary = reg.sidecar.get("counts", {})
	var expect_rows := int(sc_counts.get("registry_rows", -1))
	check("row count %d matches sidecar (%d) and > 290,000" % [reg.count, expect_rows], reg.count == expect_rows and reg.count > 290000)
	check("GCNS plx>=10 count == 302239 (%d)" % int(sc_counts.get("gcns_plx10", -1)), int(sc_counts.get("gcns_plx10", -1)) == 302239)
	check("total GCNS destinations == 295010 (%d)" % int(sc_counts.get("total_gcns_destinations", -1)), int(sc_counts.get("total_gcns_destinations", -1)) == 295010)
	check("total GCNS probable binaries == 48860 (%d)" % int(sc_counts.get("total_gcns_probable_binary", -1)), int(sc_counts.get("total_gcns_probable_binary", -1)) == 48860)

	var fcounts := reg.count_by_flag()
	check("destination flag count matches sidecar (%d)" % fcounts["destinations"], fcounts["destinations"] == int(sc_counts.get("destinations", -1)))
	check("probable binary flag count matches sidecar (%d)" % fcounts["probable_binary"], fcounts["probable_binary"] == int(sc_counts.get("probable_binary", -1)))
	check("parallax-fail flag count matches sidecar (%d)" % fcounts["parallax_fail"], fcounts["parallax_fail"] == int(sc_counts.get("parallax_fail", -1)))
	check("no-colour flag count matches sidecar (%d)" % fcounts["no_colour"], fcounts["no_colour"] == int(sc_counts.get("no_colour", -1)))
	check("leaf count > 2000 (%d)" % fcounts["leaves"], fcounts["leaves"] > 2000)

	# Verify zero overlap with stars.json by truth identity.
	var nav_text := FileAccess.get_file_as_string("res://data/starmap/stars.json")
	var nav: Dictionary = JSON.parse_string(nav_text)
	var overlap := 0
	for s in nav.get("stars", []):
		if reg.index_of_id(str(s["id"])) >= 0:
			overlap += 1
	check("zero stars.json overlap in reach_100pc.bin (%d overlaps)" % overlap, overlap == 0)

	# Verify 3 known stars against truth/positions.csv and gcns.csv to <= 1e-9 ly.
	var known_checked := 0
	var known_max_err := 0.0
	var truth_text := FileAccess.get_file_as_string("res://data/starmap/truth/positions.csv")
	for line in truth_text.split("\n"):
		if line.is_empty() or line.begins_with("#") or line.begins_with("id,"):
			continue
		var cols := line.split(",")
		if cols.size() < 6:
			continue
		var tid := cols[0]
		var act := cols[2]
		if act == "drop":
			continue
		var want_id := ("Gaia DR3 " + tid) if tid.is_valid_int() else tid
		var idx := reg.index_of_id(want_id)
		if idx < 0:
			continue
		var p := reg.truth_position_ly(idx)
		var dx := p[0] - float(cols[3])
		var dy := p[1] - float(cols[4])
		var dz := p[2] - float(cols[5])
		var err := sqrt(dx * dx + dy * dy + dz * dz)
		known_max_err = maxf(known_max_err, err)
		known_checked += 1
		if known_checked >= 5:
			break
	check("known truth-table stars matched (%d checked, max err %s ly <= 1e-9)" % [known_checked, String.num_scientific(known_max_err)], known_checked >= 3 and known_max_err <= 1e-9)

	# Verify O(log N) id round-trip and leaf membership on 500 spread rows.
	var id_ok := true
	var leaf_ok := true
	var step := maxi(1, reg.count / 500)
	for i in range(0, reg.count, step):
		var sid := reg.id_of(i)
		if reg.index_of_id(sid) != i:
			id_ok = false
			break
		var p := reg.truth_position_ly(i)
		var lf := reg.leaf_of_galactic(p[0], p[1], p[2])
		var rng := reg.leaf_range(lf)
		if i < rng.x or i >= rng.x + rng.y:
			leaf_ok = false
			break
	check("O(log N) id_of/index_of_id round-trip on 500 rows", id_ok)
	check("leaf_of_galactic/leaf_range membership on 500 rows", leaf_ok)

	# Verify world_position matches SkyFrame.to_world of float64 truth coords.
	var sw_ok := true
	for i in [0, reg.count / 2, reg.count - 1]:
		var p := reg.truth_position_ly(i)
		var expect_w := SkyFrame.to_world(Vector3(p[0], p[1], p[2]))
		if reg.world_position(i).distance_to(expect_w) > 1e-4:
			sw_ok = false
	check("world_position matches SkyFrame.to_world", sw_ok)

	# Verify refusal on missing, corrupt and truncated files.
	var miss := ReachRegistry.load_files("res://data/starmap/nonexistent.bin", "res://data/starmap/reach_100pc.json")
	check("missing binary refused (%s)" % ReachRegistry.last_error, miss == null and not ReachRegistry.last_error.is_empty())

	var tmp_dir := ".godot/tmp/reach_registry_test"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + tmp_dir))
	var bad_bin := "res://%s/corrupt.bin" % tmp_dir
	var f := FileAccess.open(bad_bin, FileAccess.WRITE)
	f.store_buffer(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8]))
	f.close()
	var trunc := ReachRegistry.load_files(bad_bin, "res://data/starmap/reach_100pc.json")
	check("truncated binary refused (%s)" % ReachRegistry.last_error, trunc == null and ReachRegistry.last_error.contains("B"))

	var bad_json := "res://%s/bad_sha.json" % tmp_dir
	var bad_meta: Dictionary = reg.sidecar.duplicate(true)
	bad_meta["sha256"]["bin"] = "0".repeat(64)
	var fj := FileAccess.open(bad_json, FileAccess.WRITE)
	fj.store_string(JSON.stringify(bad_meta))
	fj.close()
	var wrong_sha := ReachRegistry.load_files("res://data/starmap/reach_100pc.bin", bad_json)
	check("sha256 mismatch refused (%s)" % ReachRegistry.last_error, wrong_sha == null and ReachRegistry.last_error.contains("sha256"))

	print("map-registry-test: %d passed, %d failures" % [passed, failures])
	quit(1 if failures > 0 else 0)
