class_name MapLod
extends RefCounted
## R3-REACH RE1d2: Pure level-of-detail rules, leaf-accelerated star picking,
## mark clustering (finder marks never culled), and search by name or id.
##
## Ready for direct wiring into ui/galaxy_map.gd without coupling to scene nodes.

const LOCAL_MAX_LY := 100.0
const REGIONAL_MAX_LY := 700.0
const MAX_WIDTH_LY := 3000.0
const IMAGING_RADIUS_LY := 59.0
const CORE_RADIUS_LY := 81.5391
const RADIO_RADIUS_LY := 168.0
const REACH_RADIUS_LY := 326.1564


## Pure function of view width (ly): returns the complete LOD rule table.
## Marks are NEVER culled at any scale (`marks_culled` is always false).
static func rules_for_width(view_width_ly: float) -> Dictionary:
	var w := maxf(view_width_ly, 0.1)
	if w <= LOCAL_MAX_LY:
		return {
			"view_width_ly": w,
			"band": "local",
			"measured_mode": "all",
			"vmag_limit": 99.0,
			"synth_mode": "leaves",
			"label_mode": "names_and_ids",
			"show_probable_binary_badge": true,
			"marks_culled": false,
			"rings_ly": [10.0, 25.0, 50.0, IMAGING_RADIUS_LY, CORE_RADIUS_LY],
		}
	if w <= REGIONAL_MAX_LY:
		var t := clampf((w - LOCAL_MAX_LY) / (REGIONAL_MAX_LY - LOCAL_MAX_LY), 0.0, 1.0)
		var vcut := lerpf(15.5, 8.5, pow(t, 0.65))
		return {
			"view_width_ly": w,
			"band": "regional",
			"measured_mode": "mag_cut",
			"vmag_limit": vcut,
			"synth_mode": "haze",
			"label_mode": "named_and_landmarks",
			"show_probable_binary_badge": w <= 350.0,
			"marks_culled": false,
			"rings_ly": [IMAGING_RADIUS_LY, CORE_RADIUS_LY, RADIO_RADIUS_LY, REACH_RADIUS_LY],
		}
	var t2 := clampf((w - REGIONAL_MAX_LY) / (MAX_WIDTH_LY - REGIONAL_MAX_LY), 0.0, 1.0)
	var vcut_far := clampf(lerpf(8.5, 6.0, t2), 6.0, 8.5)
	return {
		"view_width_ly": w,
		"band": "sector",
		"measured_mode": "bright_and_glow",
		"vmag_limit": vcut_far,
		"synth_mode": "haze",
		"label_mode": "landmarks_and_rings",
		"show_probable_binary_badge": false,
		"marks_culled": false,
		"rings_ly": [RADIO_RADIUS_LY, REACH_RADIUS_LY, 1000.0, 3000.0],
	}


## Pure visibility predicate for one star under `rules`. A star with a finder
## mark is NEVER culled regardless of view width, brightness or photometry.
static func star_visible(vmag: float, is_named: bool, has_mark: bool, rules: Dictionary) -> bool:
	if has_mark:
		return true
	if vmag >= 99.0:
		return false
	if str(rules.get("measured_mode", "")) == "all":
		return true
	if is_named:
		return true
	return vmag <= float(rules.get("vmag_limit", 99.0))


## Pure mark survival & screen-space clustering: every input mark survives into
## exactly one cluster so the sum of cluster counts always equals marks.size().
static func cluster_marks(marks: Array, cluster_radius_px: float, _view_width_ly: float) -> Array:
	var r2 := cluster_radius_px * cluster_radius_px
	var clusters: Array = []
	for m in marks:
		var pos: Vector2 = m.get("screen_pos", Vector2.ZERO)
		var mid := str(m.get("id", ""))
		var placed := false
		for c in clusters:
			var cp: Vector2 = c["screen_pos"]
			if cp.distance_squared_to(pos) <= r2:
				var n: int = c["count"]
				c["screen_pos"] = (cp * float(n) + pos) / float(n + 1)
				c["count"] = n + 1
				(c["ids"] as Array).append(mid)
				placed = true
				break
		if not placed:
			clusters.append({
				"screen_pos": pos,
				"count": 1,
				"ids": [mid],
				"primary_id": mid,
				"label": str(m.get("label", mid)),
				"kind": str(m.get("kind", "signal")),
			})
	return clusters


## Project a Godot world position with a pinhole perspective camera (looks down -Z).
## Returns Vector3(screen_x, screen_y, depth), with depth <= near_clip when behind camera.
static func project_point(
	world_pos: Vector3,
	cam_pos: Vector3,
	cam_right: Vector3,
	cam_up: Vector3,
	cam_back: Vector3,
	focal_px: float,
	half_w: float,
	half_h: float
) -> Vector3:
	var rel := world_pos - cam_pos
	var depth := -rel.dot(cam_back)
	if depth <= 0.0:
		return Vector3(0.0, 0.0, depth)
	var inv_d := focal_px / depth
	var sx := half_w + rel.dot(cam_right) * inv_d
	var sy := half_h - rel.dot(cam_up) * inv_d
	return Vector3(sx, sy, depth)


## Leaf-accelerated star picking over ReachRegistry (2-level 160 ly parent -> 40 ly leaf).
## Uses an exact triangle-inequality 3D ray-cone test on parent cells and leaves
## (no near-camera blow-up), guaranteeing 100% agreement with pick_star_exhaustive()
## on every camera pose and click coordinate in <= 2 ms.
## Returns row index in `reg`, or -1 if no star lies within `pick_radius_px`.
static func pick_star(
	reg: ReachRegistry,
	cam_pos: Vector3,
	cam_basis: Basis,
	fov_y_deg: float,
	viewport_size: Vector2,
	click_px: Vector2,
	pick_radius_px: float,
	vmag_limit := 99.0,
	near_clip := 0.05
) -> int:
	if reg == null or reg.count == 0:
		return -1
	var half_w := 0.5 * viewport_size.x
	var half_h := 0.5 * viewport_size.y
	var focal := half_h / tan(deg_to_rad(fov_y_deg * 0.5))
	var cpx := cam_pos.x
	var cpy := cam_pos.y
	var cpz := cam_pos.z
	var crx := cam_basis.x.x
	var cry := cam_basis.x.y
	var crz := cam_basis.x.z
	var cux := cam_basis.y.x
	var cuy := cam_basis.y.y
	var cuz := cam_basis.y.z
	var cbx := cam_basis.z.x
	var cby := cam_basis.z.y
	var cbz := cam_basis.z.z
	var click_x := click_px.x
	var click_y := click_px.y
	var click_u := (click_x - half_w) / focal
	var click_v := -(click_y - half_h) / focal
	# Unit 3D cursor ray in world space.
	var rdx := crx * click_u + cux * click_v - cbx
	var rdy := cry * click_u + cuy * click_v - cby
	var rdz := crz * click_u + cuz * click_v - cbz
	var inv_rn := 1.0 / sqrt(rdx * rdx + rdy * rdy + rdz * rdz)
	rdx *= inv_rn
	rdy *= inv_rn
	rdz *= inv_rn
	# Strict conservative cone slope: screen pixel step at any (u, v) subtends
	# angle <= (pick_radius_px + 0.05) / focal.
	var tan_cone := (pick_radius_px + 0.05) / focal
	var r2_max := pick_radius_px * pick_radius_px
	# Exact half-diagonals + float32 margin.
	var leaf_r := 0.5 * sqrt(3.0) * reg.leaf_size_ly + 0.02
	var leaf_r_pad := leaf_r * (1.0 + tan_cone)
	var parent_r := 0.5 * sqrt(3.0) * reg.parent_size_ly + 0.05
	var parent_r_pad := parent_r * (1.0 + tan_cone)

	var best_idx := -1
	var best_d2 := INF
	var best_depth := INF

	var w_pos := reg.pos_world_f32
	var phot := reg.phot_f32
	var lf_centers := reg.leaf_world_centers
	var lf_starts := reg.leaf_starts
	var lf_counts := reg.leaf_counts
	var lf_min_v := reg.leaf_min_vmag
	var has_lf_min := lf_min_v.size() == lf_centers.size()
	var check_vmag := vmag_limit < 98.5

	# Level 1: cull 160 ly parent cells by ray-cone + min vmag.
	var p_centers := reg.parent_world_centers
	var p_count := p_centers.size()
	var p_min_v := reg.parent_min_vmag
	var p_lists := reg.parent_leaf_lists

	if p_count > 0:
		for pi in p_count:
			if check_vmag and p_min_v[pi] > vmag_limit:
				continue
			var pc := p_centers[pi]
			var px := pc.x - cpx
			var py := pc.y - cpy
			var pz := pc.z - cpz
			var pt := px * rdx + py * rdy + pz * rdz
			if pt + parent_r <= 0.0:
				continue
			var p_lim := (pt if pt > 0.0 else 0.0) * tan_cone + parent_r_pad
			if (px * px + py * py + pz * pz - pt * pt) > p_lim * p_lim:
				continue
			var p_leaves: PackedInt32Array = p_lists[pi]
			for li in p_leaves:
				if check_vmag and has_lf_min and lf_min_v[li] > vmag_limit:
					continue
				var lc := lf_centers[li]
				var lx := lc.x - cpx
				var ly := lc.y - cpy
				var lz := lc.z - cpz
				var lt := lx * rdx + ly * rdy + lz * rdz
				if lt + leaf_r <= 0.0:
					continue
				var l_lim := (lt if lt > 0.0 else 0.0) * tan_cone + leaf_r_pad
				if (lx * lx + ly * ly + lz * lz - lt * lt) > l_lim * l_lim:
					continue
				var st := lf_starts[li]
				var en := st + lf_counts[li]
				for i in range(st, en):
					if check_vmag and phot[3 * i] > vmag_limit:
						continue
					var sw := w_pos[i]
					var rx := sw.x - cpx
					var ry := sw.y - cpy
					var rz := sw.z - cpz
					var sd := -(rx * cbx + ry * cby + rz * cbz)
					if sd <= near_clip:
						continue
					var inv_d := focal / sd
					var dx := half_w + (rx * crx + ry * cry + rz * crz) * inv_d - click_x
					var dy := half_h - (rx * cux + ry * cuy + rz * cuz) * inv_d - click_y
					var d2 := dx * dx + dy * dy
					if d2 <= r2_max:
						if d2 < best_d2 or (d2 == best_d2 and (sd < best_depth or (sd == best_depth and i < best_idx))):
							best_d2 = d2
							best_depth = sd
							best_idx = i
	else:
		for li in lf_centers.size():
			if check_vmag and has_lf_min and lf_min_v[li] > vmag_limit:
				continue
			var lc := lf_centers[li]
			var lx := lc.x - cpx
			var ly := lc.y - cpy
			var lz := lc.z - cpz
			var lt := lx * rdx + ly * rdy + lz * rdz
			if lt + leaf_r <= 0.0:
				continue
			var l_lim := (lt if lt > 0.0 else 0.0) * tan_cone + leaf_r_pad
			if (lx * lx + ly * ly + lz * lz - lt * lt) > l_lim * l_lim:
				continue
			var st := lf_starts[li]
			var en := st + lf_counts[li]
			for i in range(st, en):
				if check_vmag and phot[3 * i] > vmag_limit:
					continue
				var sw := w_pos[i]
				var rx := sw.x - cpx
				var ry := sw.y - cpy
				var rz := sw.z - cpz
				var sd := -(rx * cbx + ry * cby + rz * cbz)
				if sd <= near_clip:
					continue
				var inv_d := focal / sd
				var dx := half_w + (rx * crx + ry * cry + rz * crz) * inv_d - click_x
				var dy := half_h - (rx * cux + ry * cuy + rz * cuz) * inv_d - click_y
				var d2 := dx * dx + dy * dy
				if d2 <= r2_max:
					if d2 < best_d2 or (d2 == best_d2 and (sd < best_depth or (sd == best_depth and i < best_idx))):
						best_d2 = d2
						best_depth = sd
						best_idx = i
	return best_idx


## Exhaustive O(N) reference picker for verification tests (AC9).
static func pick_star_exhaustive(
	reg: ReachRegistry,
	cam_pos: Vector3,
	cam_basis: Basis,
	fov_y_deg: float,
	viewport_size: Vector2,
	click_px: Vector2,
	pick_radius_px: float,
	vmag_limit := 99.0,
	near_clip := 0.05
) -> int:
	if reg == null or reg.count == 0:
		return -1
	var half_w := 0.5 * viewport_size.x
	var half_h := 0.5 * viewport_size.y
	var focal := half_h / tan(deg_to_rad(fov_y_deg * 0.5))
	var cam_right := cam_basis.x
	var cam_up := cam_basis.y
	var cam_back := cam_basis.z
	var r2_max := pick_radius_px * pick_radius_px
	var best_idx := -1
	var best_d2 := INF
	var best_depth := INF
	var w_pos := reg.pos_world_f32
	var phot := reg.phot_f32
	var check_vmag := vmag_limit < 98.5
	for i in reg.count:
		if check_vmag and phot[3 * i] > vmag_limit:
			continue
		var srel := w_pos[i] - cam_pos
		var sd := -srel.dot(cam_back)
		if sd <= near_clip:
			continue
		var inv_d := focal / sd
		var dx := half_w + srel.dot(cam_right) * inv_d - click_px.x
		var dy := half_h - srel.dot(cam_up) * inv_d - click_px.y
		var d2 := dx * dx + dy * dy
		if d2 <= r2_max:
			if d2 < best_d2 or (d2 == best_d2 and (sd < best_depth or (sd == best_depth and i < best_idx))):
				best_d2 = d2
				best_depth = sd
				best_idx = i
	return best_idx


## Search stars by common name (case-insensitive substring, prefix first) or
## catalogue id (exact match in ReachRegistry, accepting bare Gaia digits too).
static func search(reg: ReachRegistry, names_by_id: Dictionary, query: String, max_results := 16) -> Array:
	var q := query.strip_edges()
	if q.is_empty():
		return []
	var results: Array = []
	var seen := {}
	if reg != null:
		var cand_id := "Gaia DR3 " + q if q.is_valid_int() else q
		var idx := reg.index_of_id(cand_id)
		if idx >= 0:
			var sid := reg.id_of(idx)
			seen[sid] = true
			results.append({
				"id": sid,
				"name": str(names_by_id.get(sid, "")),
				"index": idx,
				"source": "registry",
				"match": "exact_id",
			})
	var q_low := q.to_lower()
	var prefix_hits: Array = []
	var sub_hits: Array = []
	for sid_var in names_by_id:
		var sid := str(sid_var)
		if seen.has(sid):
			continue
		var nm := str(names_by_id[sid_var])
		var nm_low := nm.to_lower()
		var sid_low := sid.to_lower()
		if nm_low.begins_with(q_low) or sid_low.begins_with(q_low):
			prefix_hits.append({"id": sid, "name": nm, "index": reg.index_of_id(sid) if reg != null else -1, "source": "names", "match": "prefix"})
		elif nm_low.contains(q_low) or sid_low.contains(q_low):
			sub_hits.append({"id": sid, "name": nm, "index": reg.index_of_id(sid) if reg != null else -1, "source": "names", "match": "substring"})
	prefix_hits.sort_custom(func(a, b): return str(a["name"]) < str(b["name"]))
	sub_hits.sort_custom(func(a, b): return str(a["name"]) < str(b["name"]))
	for h in prefix_hits:
		if results.size() >= max_results:
			break
		results.append(h)
	for h in sub_hits:
		if results.size() >= max_results:
			break
		results.append(h)
	return results
