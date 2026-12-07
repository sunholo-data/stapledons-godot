class_name ReachRegistry
extends RefCounted
## R3-REACH RE1d1: 100 pc (326 ly) columnar binary star registry loader.
##
## Reads data/starmap/reach_100pc.bin and its JSON sidecar produced by
## sim/tools/reach_registry.ail. Keeps float64 galactic truth coordinates for
## navigation/planning precision (gate 5) and precomputes float32 Godot world
## positions via SkyFrame.to_world() for drawing (D-28).
##
## Columnar binary layout (56 bytes/row, all little-endian):
##   Block 0: xyz_f64       (24 * N bytes = 3 * N float64 LE: galactic x, y, z ly)
##   Block 1: phot_f32      (12 * N bytes = 3 * N float32 LE: V mag, Teff K, flags)
##   Block 2: id_hilo_f64   (16 * N bytes = 2 * N float64 LE: hi32, lo32 of Gaia DR3 id)
##   Block 3: id_order_f32  ( 4 * N bytes =     N float32 LE: row indices sorted by Gaia id)

const FORMAT_VERSION := 1
const RECORD_BYTES := 56
const DEFAULT_LEAF_SIZE_LY := 40.0

const FLAG_WD := 1
const FLAG_MISSING_PHOT := 2
const FLAG_WD_BLACKBODY := 4
const FLAG_HIP := 8
const FLAG_OUT_OF_RANGE := 16
const FLAG_DESTINATION := 32
const FLAG_RUWE_FAIL := 64
const FLAG_PARALLAX_FAIL := 128
const FLAG_NO_COLOUR := 256

static var last_error := ""

var sidecar: Dictionary = {}
var count := 0
var leaf_size_ly := DEFAULT_LEAF_SIZE_LY
var load_ms := 0.0

## Float64 galactic truth coordinates: 3 * count entries [x, y, z, ...].
var pos_gal_f64 := PackedFloat64Array()
## Float32 Godot world coordinates (SkyFrame.to_world): count entries.
var pos_world_f32 := PackedVector3Array()
## Float32 photometry and flags: 3 * count entries [vmag, teff, flags, ...].
var phot_f32 := PackedFloat32Array()
## Float64 Gaia DR3 source_id (hi32, lo32) pairs: 2 * count entries.
var id_hilo_f64 := PackedFloat64Array()
## Float32 row indices sorted by (hi32, lo32) ascending for O(log N) id lookup.
var id_order_f32 := PackedFloat32Array()

## Leaf index: Vector3i(cx, cy, cz) -> Vector2i(start_row, row_count).
var leaves: Dictionary = {}
var leaf_coords: Array[Vector3i] = []
var leaf_starts := PackedInt32Array()
var leaf_counts := PackedInt32Array()
## World-space centers of each leaf (parallel to leaf_coords) for fast cell culling/picking.
var leaf_world_centers := PackedVector3Array()
var leaf_min_vmag := PackedFloat32Array()
## Coarse 4x4x4 parent cells (160 ly) accelerating cell picking to < 0.5 ms.
var parent_size_ly := DEFAULT_LEAF_SIZE_LY * 4.0
var parent_world_centers := PackedVector3Array()
var parent_min_vmag := PackedFloat32Array()
var parent_leaf_lists: Array = []

## Non-Gaia truth-relabeled star ids (e.g. CNS5:65) mapped by row index and by id.
var id_overrides: Dictionary = {}
var override_by_id: Dictionary = {}


static func _little_endian_host() -> bool:
	return PackedFloat32Array([1.0]).to_byte_array() == PackedByteArray([0, 0, 0x80, 0x3f])


static func _refuse(msg: String) -> ReachRegistry:
	last_error = msg
	return null


static func load_default(dir := "res://data/starmap") -> ReachRegistry:
	return load_files("%s/reach_100pc.bin" % dir, "%s/reach_100pc.json" % dir)


static func load_files(bin_path: String, json_path: String) -> ReachRegistry:
	last_error = ""
	var t0 := Time.get_ticks_usec()
	if not _little_endian_host():
		return _refuse("host is not little-endian")
	if not FileAccess.file_exists(json_path):
		return _refuse("missing sidecar %s" % json_path)
	if not FileAccess.file_exists(bin_path):
		return _refuse("missing binary %s" % bin_path)
	var text := FileAccess.get_file_as_string(json_path)
	if text.is_empty():
		return _refuse("empty sidecar %s" % json_path)
	var meta: Variant = JSON.parse_string(text)
	if typeof(meta) != TYPE_DICTIONARY:
		return _refuse("sidecar %s is not a JSON object" % json_path)
	var m: Dictionary = meta
	if int(m.get("format_version", -1)) != FORMAT_VERSION:
		return _refuse("format_version %s, want %d" % [m.get("format_version"), FORMAT_VERSION])
	if str(m.get("layout", "")) != "columnar":
		return _refuse("layout %s, want columnar" % str(m.get("layout", "")))
	if int(m.get("record_bytes", -1)) != RECORD_BYTES:
		return _refuse("record_bytes %s, want %d" % [m.get("record_bytes"), RECORD_BYTES])
	var n := int(m.get("count", -1))
	if n < 0:
		return _refuse("sidecar has invalid count")
	var shas: Variant = m.get("sha256", {})
	var want_sha := str(shas.get("bin", "")) if typeof(shas) == TYPE_DICTIONARY else ""
	if want_sha.length() != 64:
		return _refuse("sidecar missing 64-hex sha256.bin")
	var raw := FileAccess.get_file_as_bytes(bin_path)
	var expect_bytes := n * RECORD_BYTES
	if raw.size() != expect_bytes:
		return _refuse("%s is %d B, sidecar count %d needs %d B" % [bin_path, raw.size(), n, expect_bytes])
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	if raw.size() > 0:
		ctx.update(raw)
	var got_sha := ctx.finish().hex_encode()
	if got_sha != want_sha:
		return _refuse("sha256(bin) %s != sidecar %s" % [got_sha, want_sha])

	var reg := ReachRegistry.new()
	reg.sidecar = m
	reg.count = n
	reg.leaf_size_ly = float(m.get("leaf_size_ly", DEFAULT_LEAF_SIZE_LY))
	if reg.leaf_size_ly <= 0.0:
		return _refuse("invalid leaf_size_ly %s" % str(reg.leaf_size_ly))

	var off_xyz := 0
	var off_phot := 24 * n
	var off_ids := 36 * n
	var off_ord := 52 * n
	if n > 0:
		reg.pos_gal_f64 = raw.slice(off_xyz, off_phot).to_float64_array()
		reg.phot_f32 = raw.slice(off_phot, off_ids).to_float32_array()
		reg.id_hilo_f64 = raw.slice(off_ids, off_ord).to_float64_array()
		reg.id_order_f32 = raw.slice(off_ord, expect_bytes).to_float32_array()
		reg.pos_world_f32.resize(n)
		var g := reg.pos_gal_f64
		var w := reg.pos_world_f32
		for i in n:
			var k := 3 * i
			w[i] = SkyFrame.to_world(Vector3(g[k], g[k + 1], g[k + 2]))

	var ov_raw: Variant = m.get("id_overrides", [])
	if ov_raw is Array:
		for item in ov_raw:
			if item is Array and item.size() == 2:
				var idx := int(item[0])
				var oid := str(item[1])
				if idx >= 0 and idx < n and not oid.is_empty():
					reg.id_overrides[idx] = oid
					reg.override_by_id[oid] = idx

	var lf_raw: Variant = m.get("leaves", [])
	if not (lf_raw is Array):
		return _refuse("sidecar missing leaves array")
	var leaf_sum := 0
	var lf_count := (lf_raw as Array).size()
	reg.leaf_starts.resize(lf_count)
	reg.leaf_counts.resize(lf_count)
	reg.leaf_world_centers.resize(lf_count)
	var L := reg.leaf_size_ly
	for li in lf_count:
		var entry: Variant = lf_raw[li]
		if not (entry is Array) or entry.size() != 5:
			return _refuse("malformed leaf entry at %d" % li)
		var cx := int(entry[0])
		var cy := int(entry[1])
		var cz := int(entry[2])
		var st := int(entry[3])
		var cnt := int(entry[4])
		if st < 0 or cnt < 0 or st + cnt > n:
			return _refuse("leaf range [%d, +%d) out of bounds for %d rows" % [st, cnt, n])
		var c := Vector3i(cx, cy, cz)
		reg.leaves[c] = Vector2i(st, cnt)
		reg.leaf_coords.append(c)
		reg.leaf_starts[li] = st
		reg.leaf_counts[li] = cnt
		reg.leaf_world_centers[li] = SkyFrame.to_world(Vector3((cx + 0.5) * L, (cy + 0.5) * L, (cz + 0.5) * L))
		leaf_sum += cnt
	if leaf_sum != n:
		return _refuse("leaf row sum %d != count %d" % [leaf_sum, n])

	reg.rebuild_pick_accel()
	reg.load_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	return reg


## Precompute per-leaf min vmag and 4x4x4 (160 ly) parent-cell index for sub-ms picking.
func rebuild_pick_accel() -> void:
	var lf_count := leaf_coords.size()
	leaf_min_vmag.resize(lf_count)
	parent_size_ly = leaf_size_ly * 4.0
	var pmap: Dictionary = {}
	for li in lf_count:
		var st := leaf_starts[li]
		var en := st + leaf_counts[li]
		var mv := 99.0
		for i in range(st, en):
			var vm := phot_f32[3 * i]
			if vm < mv:
				mv = vm
		leaf_min_vmag[li] = mv
		var c := leaf_coords[li]
		var pc := Vector3i(int(floor(float(c.x) / 4.0)), int(floor(float(c.y) / 4.0)), int(floor(float(c.z) / 4.0)))
		if not pmap.has(pc):
			pmap[pc] = PackedInt32Array()
		var arr: PackedInt32Array = pmap[pc]
		arr.append(li)
		pmap[pc] = arr
	var pcount := pmap.size()
	parent_world_centers.resize(pcount)
	parent_min_vmag.resize(pcount)
	parent_leaf_lists.clear()
	var pi := 0
	var P := parent_size_ly
	for pc: Vector3i in pmap:
		var lst: PackedInt32Array = pmap[pc]
		parent_leaf_lists.append(lst)
		parent_world_centers[pi] = SkyFrame.to_world(Vector3((float(pc.x) + 0.5) * P, (float(pc.y) + 0.5) * P, (float(pc.z) + 0.5) * P))
		var pmv := 99.0
		for li in lst:
			if leaf_min_vmag[li] < pmv:
				pmv = leaf_min_vmag[li]
		parent_min_vmag[pi] = pmv
		pi += 1


func truth_position_ly(i: int) -> PackedFloat64Array:
	var k := 3 * i
	return PackedFloat64Array([pos_gal_f64[k], pos_gal_f64[k + 1], pos_gal_f64[k + 2]])


func world_position(i: int) -> Vector3:
	return pos_world_f32[i]


func distance_ly(i: int) -> float:
	var k := 3 * i
	var x := pos_gal_f64[k]
	var y := pos_gal_f64[k + 1]
	var z := pos_gal_f64[k + 2]
	return sqrt(x * x + y * y + z * z)


func vmag(i: int) -> float:
	return phot_f32[3 * i]


func teff(i: int) -> float:
	return phot_f32[3 * i + 1]


func flags(i: int) -> int:
	return int(phot_f32[3 * i + 2])


func is_destination(i: int) -> bool:
	return (flags(i) & FLAG_DESTINATION) != 0


func is_probable_binary(i: int) -> bool:
	var f := flags(i)
	return (f & FLAG_DESTINATION) != 0 and (f & FLAG_RUWE_FAIL) != 0


func is_parallax_fail(i: int) -> bool:
	return (flags(i) & FLAG_PARALLAX_FAIL) != 0


func is_no_colour(i: int) -> bool:
	return (flags(i) & FLAG_NO_COLOUR) != 0


func is_white_dwarf(i: int) -> bool:
	return (flags(i) & FLAG_WD) != 0


func provenance_label(i: int) -> String:
	var f := flags(i)
	if (f & FLAG_DESTINATION) != 0 and (f & FLAG_RUWE_FAIL) != 0:
		return "probable binary"
	if (f & FLAG_PARALLAX_FAIL) != 0:
		return "measured (parallax-fail)"
	if (f & FLAG_NO_COLOUR) != 0:
		return "measured (no colour)"
	return "measured"


func id_of(i: int) -> String:
	if id_overrides.has(i):
		return str(id_overrides[i])
	var hi := int(id_hilo_f64[2 * i])
	var lo := int(id_hilo_f64[2 * i + 1])
	return "Gaia DR3 %d" % ((hi << 32) | lo)


func index_of_id(id: String) -> int:
	if override_by_id.has(id):
		return int(override_by_id[id])
	if not id.begins_with("Gaia DR3 "):
		return -1
	var num_s := id.substr(9)
	if not num_s.is_valid_int():
		return -1
	var g := num_s.to_int()
	if g <= 0:
		return -1
	var target_hi := float(g >> 32)
	var target_lo := float(g & 0xffffffff)
	var lo := 0
	var hi := count - 1
	while lo <= hi:
		var mid := (lo + hi) >> 1
		var row := int(id_order_f32[mid])
		var rhi := id_hilo_f64[2 * row]
		var rlo := id_hilo_f64[2 * row + 1]
		if rhi < target_hi or (rhi == target_hi and rlo < target_lo):
			lo = mid + 1
		elif rhi > target_hi or rlo > target_lo:
			hi = mid - 1
		else:
			return row
	return -1


func leaf_of_galactic(x: float, y: float, z: float) -> Vector3i:
	return Vector3i(int(floor(x / leaf_size_ly)), int(floor(y / leaf_size_ly)), int(floor(z / leaf_size_ly)))


func leaf_range(leaf: Vector3i) -> Vector2i:
	return leaves.get(leaf, Vector2i(-1, 0))


func leaves_in_aabb(min_gal: PackedFloat64Array, max_gal: PackedFloat64Array) -> Array[Vector3i]:
	var lo := leaf_of_galactic(min_gal[0], min_gal[1], min_gal[2])
	var hi := leaf_of_galactic(max_gal[0], max_gal[1], max_gal[2])
	var out: Array[Vector3i] = []
	for cx in range(lo.x, hi.x + 1):
		for cy in range(lo.y, hi.y + 1):
			for cz in range(lo.z, hi.z + 1):
				var c := Vector3i(cx, cy, cz)
				if leaves.has(c):
					out.append(c)
	return out


func leaves_in_sphere(center_gal: PackedFloat64Array, radius_ly: float) -> Array[Vector3i]:
	var cx0 := center_gal[0]
	var cy0 := center_gal[1]
	var cz0 := center_gal[2]
	var r2 := radius_ly * radius_ly
	var candidates := leaves_in_aabb(
		PackedFloat64Array([cx0 - radius_ly, cy0 - radius_ly, cz0 - radius_ly]),
		PackedFloat64Array([cx0 + radius_ly, cy0 + radius_ly, cz0 + radius_ly])
	)
	var L := leaf_size_ly
	var out: Array[Vector3i] = []
	for c in candidates:
		var nx := clampf(cx0, float(c.x) * L, float(c.x + 1) * L) - cx0
		var ny := clampf(cy0, float(c.y) * L, float(c.y + 1) * L) - cy0
		var nz := clampf(cz0, float(c.z) * L, float(c.z + 1) * L) - cz0
		if nx * nx + ny * ny + nz * nz <= r2:
			out.append(c)
	return out


func count_by_flag() -> Dictionary:
	var dest := 0
	var pbin := 0
	var pfail := 0
	var nocol := 0
	var wd := 0
	for i in count:
		var f := int(phot_f32[3 * i + 2])
		if (f & FLAG_DESTINATION) != 0:
			dest += 1
			if (f & FLAG_RUWE_FAIL) != 0:
				pbin += 1
		if (f & FLAG_PARALLAX_FAIL) != 0:
			pfail += 1
		if (f & FLAG_NO_COLOUR) != 0:
			nocol += 1
		if (f & FLAG_WD) != 0:
			wd += 1
	return {
		"rows": count,
		"destinations": dest,
		"probable_binary": pbin,
		"parallax_fail": pfail,
		"no_colour": nocol,
		"white_dwarf": wd,
		"leaves": leaves.size(),
	}
