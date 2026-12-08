class_name RhythmRoadRenderer
extends RefCounted

## RhythmRoadRenderer: Shared zero-seam spatial-chunked rhythm road renderer,
## parallel vertex-colored soil strata, slope-rotated markings, curved pothole patches,
## calm-pad scenery planner, and chunk culling across all Indian Roads V2 states.

const CHUNK_WIDTH := 4000.0
const MIN_WORLD_X := -1200.0

const ProfileData = preload("res://scripts/modes/indian_roads/IndianRoadProfileData.gd")
const SignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")

static var _soft_glow_tex: Texture2D = null

class RhythmRoadChunk:
	extends Node2D
	var ribbons: Array[Dictionary] = []
	var stones_dark: Array[PackedVector2Array] = []
	var stones_light: Array[PackedVector2Array] = []
	var stone_dark_col: Color = Color(0.32, 0.25, 0.20, 0.85)
	var stone_light_col: Color = Color(0.54, 0.44, 0.36, 0.70)
	var pothole_patches: Array[Dictionary] = []
	var speed_breakers: Array[float] = []
	var terrain_ref: IndianRoadTerrainV2 = null

	func _draw() -> void:
		for r in ribbons:
			var p_deep: PackedVector2Array = r["deep"]
			var p_mid: PackedVector2Array = r["mid"]
			var p_top: PackedVector2Array = r["top"]
			var p_verge: PackedVector2Array = r["verge"]
			var v_line: PackedVector2Array = r["verge_line"]
			var curb_poly: PackedVector2Array = r["curb_poly"]
			var asphalt_poly: PackedVector2Array = r["asphalt_poly"]
			var sheen_poly: PackedVector2Array = r["sheen_poly"]
			var edge_t_poly: PackedVector2Array = r["edge_t_poly"]
			var edge_b_poly: PackedVector2Array = r["edge_b_poly"]

			if p_deep.size() >= 3:
				draw_polygon(p_deep, r["deep_cols"])
			if p_mid.size() >= 3:
				draw_polygon(p_mid, r["mid_cols"])
			if p_top.size() >= 3:
				draw_polygon(p_top, r["top_cols"])

			for i in range(stones_dark.size()):
				draw_colored_polygon(stones_dark[i], stone_dark_col)
				draw_colored_polygon(stones_light[i], stone_light_col)

			if p_verge.size() >= 3:
				draw_polygon(p_verge, r["verge_cols"])
			if v_line.size() >= 2:
				draw_polyline(v_line, r["verge_line_col"], 2.6, true)

			if curb_poly.size() >= 3:
				draw_polygon(curb_poly, r["curb_cols"])
			if asphalt_poly.size() >= 3:
				draw_polygon(asphalt_poly, r["asphalt_cols"])
			if sheen_poly.size() >= 3:
				draw_polygon(sheen_poly, r["sheen_cols"])

			var rain_quads: Array = r.get("rain_sheen_quads", [])
			for rq in rain_quads:
				draw_colored_polygon(rq, Color(0.68, 0.80, 0.88, 0.24))

			if edge_t_poly.size() >= 3:
				draw_colored_polygon(edge_t_poly, Color(0.95, 0.94, 0.90, 0.88))
			if edge_b_poly.size() >= 3:
				draw_colored_polygon(edge_b_poly, Color(0.92, 0.90, 0.86, 0.78))

			var dash_quads: Array = r["dash_quads"]
			var dash_cols: Array = r["dash_cols"]
			for di in range(dash_quads.size()):
				draw_colored_polygon(dash_quads[di], dash_cols[di])

		for p_dict in pothole_patches:
			var bowl_poly: PackedVector2Array = p_dict["bowl"]
			var rim_line: PackedVector2Array = p_dict["rim"]
			var lip_line: PackedVector2Array = p_dict["lip"]
			if bowl_poly.size() >= 3:
				draw_colored_polygon(bowl_poly, p_dict["bowl_col"])
			if rim_line.size() >= 2:
				draw_polyline(rim_line, p_dict["rim_col"], 2.8, true)
			if lip_line.size() >= 2:
				draw_polyline(lip_line, p_dict["lip_col"], 2.4, true)
			var pebbles: Array = p_dict.get("pebbles", [])
			var peb_col: Color = p_dict.get("peb_col", Color(0.55, 0.50, 0.44, 0.95))
			for pb in pebbles:
				draw_colored_polygon(pb, peb_col)

		if terrain_ref:
			for sb_x in speed_breakers:
				for off: float in [-16.0, -8.0, 0.0, 8.0, 16.0]:
					var px := sb_x + off
					var py := terrain_ref.get_height_at(px)
					draw_line(Vector2(px, py + 1.0), Vector2(px, py + 19.0), Color(1.0, 0.82, 0.18, 0.95), 3.0)

## Pre-plans roadside scenery inside CALM/REST/approach windows outside landmarks, waypoints,
## warnings, obstacles & bridges, calling slot_builder(cursor, win_end, is_slot_clear, rng).
static func plan_scenery_slots(
	terrain: IndianRoadTerrainV2,
	bridge_min_x: float,
	bridge_max_x: float,
	landmark_x_positions: Array[float],
	sections: Array[Dictionary],
	warnings: Array[Dictionary],
	obs_layout: Array[Dictionary],
	rng_seed: int,
	meta_key: String,
	slot_builder: Callable,
	opts: Dictionary = {}
) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var has_bridge := bridge_max_x > bridge_min_x
	var bridge_clear_pad := float(opts.get("bridge_clear_pad", 450.0))
	var min_wp_gap := float(opts.get("min_wp_gap", 1100.0))
	var start_min_x := float(opts.get("start_min_x", 400.0))
	var end_margin_px := float(opts.get("end_margin_px", 1600.0))

	var is_slot_clear := func(check_x: float, min_lm_gap: float = 1000.0) -> bool:
		if check_x < start_min_x or check_x > terrain.total_length_px - end_margin_px:
			return false
		if has_bridge and check_x >= bridge_min_x - bridge_clear_pad and check_x <= bridge_max_x + bridge_clear_pad:
			return false
		for lx in landmark_x_positions:
			if absf(check_x - float(lx)) < min_lm_gap:
				return false
		if terrain.active_route != null:
			for wp in terrain.active_route.waypoints:
				if absf(check_x - wp.distance_m * 100.0) < min_wp_gap:
					return false
				if wp.waypoint_type == WaypointData.WaypointType.CHECKPOINT:
					var is_toll: bool = wp.get_meta("is_toll_plaza", false) if wp.has_meta("is_toll_plaza") else ("toll" in wp.title.to_lower() or "toll" in wp.subtitle.to_lower())
					if is_toll and absf(check_x - wp.distance_m * 100.0) < 1200.0:
						return false
					var cp_sign_x := maxf(wp.distance_m * 100.0 - 2800.0, 500.0)
					if absf(check_x - cp_sign_x) < 600.0:
						return false
		for w_raw in warnings:
			var wx := float((w_raw as Dictionary).get("x", -9999.0))
			if absf(check_x - wx) < 340.0:
				return false
		for o_raw in obs_layout:
			var ox := float((o_raw as Dictionary).get("x", -9999.0))
			if absf(check_x - ox) < 420.0:
				return false
		for hx in terrain.hazard_zone_x_positions:
			if absf(check_x - float(hx)) < 850.0:
				return false
		return true

	var scenic_windows: Array[Vector2] = []
	for s_raw in sections:
		var s: Dictionary = s_raw
		var pmode := String(s.get("phase_mode", "RHYTHM"))
		if pmode == "PROTECTED_BRIDGE":
			var b_s0 := float(s.get("min_m", 0.0)) * 100.0
			if has_bridge and b_s0 > 600.0:
				scenic_windows.append(Vector2(maxf(450.0, b_s0 - 1000.0), maxf(800.0, bridge_min_x - 350.0)))
			elif b_s0 <= 600.0:
				scenic_windows.append(Vector2(1100.0, 2100.0))
			continue
		if pmode == "FINAL_REST":
			var r_fin: Array = s["rest_m"]
			var f0 := float(r_fin[0]) * 100.0 + 250.0
			var f1 := float(r_fin[1]) * 100.0 - 600.0
			if f1 - f0 >= 300.0:
				scenic_windows.append(Vector2(f0, f1))
			continue
		var c_arr: Array = s["calm_m"]
		var r_arr: Array = s["rest_m"]
		var c0 := float(c_arr[0]) * 100.0 + 180.0
		var c1 := float(c_arr[1]) * 100.0 - 150.0
		if c1 - c0 >= 300.0:
			scenic_windows.append(Vector2(c0, c1))
		var r0 := float(r_arr[0]) * 100.0 + 260.0
		var r1 := float(r_arr[1]) * 100.0 - 150.0
		if r1 - r0 >= 300.0:
			scenic_windows.append(Vector2(r0, r1))

	var slots: Array[Dictionary] = []
	var pads: Array[Dictionary] = []

	for win in scenic_windows:
		var cursor := win.x + rng.randf_range(60.0, 180.0)
		while cursor <= win.y:
			if not is_slot_clear.call(cursor, 950.0):
				cursor += 420.0
				continue
			var res: Dictionary = slot_builder.call(cursor, win.y, is_slot_clear, rng)
			var out_slots: Array = res.get("slots", [])
			var out_pads: Array = res.get("pads", [])
			for sl in out_slots:
				slots.append(sl)
			for pd in out_pads:
				pads.append(pd)
			cursor += maxf(240.0, float(res.get("advance", 540.0)))

	terrain.set_meta(meta_key, slots)
	return pads

## Spawns Spatial Road & Prop chunks, Pothole Advance Warnings, Roadwork Zones, and Pre-planned Slots.
static func spawn_chunked_world(
	terrain: IndianRoadTerrainV2,
	state_id: String,
	meta_prefix: String,
	landmark_x_positions: Array[float],
	bridge_min_x: float = 0.0,
	bridge_max_x: float = -1.0,
	opts: Dictionary = {}
) -> Dictionary:
	var props_container: Node2D = terrain.props_container
	if not is_instance_valid(props_container):
		return {}

	if is_instance_valid(terrain.road_canvas):
		for rc in terrain.road_canvas.get_children():
			rc.queue_free()

	var max_world_x := terrain.total_length_px + 1200.0
	var num_chunks := int(ceilf((max_world_x - MIN_WORLD_X) / CHUNK_WIDTH)) + 1
	var road_chunks: Array[RhythmRoadChunk] = []
	var prop_chunks: Array[Node2D] = []

	var chunk_opts := opts.duplicate()
	chunk_opts["bridge_min_x"] = bridge_min_x
	chunk_opts["bridge_max_x"] = bridge_max_x
	var prop_prefix := String(opts.get("prop_chunk_prefix", state_id.capitalize() + "PropChunk"))

	for c in range(num_chunks):
		var c_min := MIN_WORLD_X + float(c) * CHUNK_WIDTH
		var c_max := c_min + CHUNK_WIDTH
		var rc := build_road_chunk(terrain, state_id, c_min, c_max, chunk_opts)
		rc.name = "%sRoadChunk_%02d" % [state_id.capitalize(), c]
		terrain.road_canvas.add_child(rc)
		road_chunks.append(rc)

		var pc := Node2D.new()
		pc.name = "%s_%02d" % [prop_prefix, c]
		props_container.add_child(pc)
		prop_chunks.append(pc)

	terrain.set_meta("_" + meta_prefix + "_road_chunks", road_chunks)
	terrain.set_meta("_" + meta_prefix + "_prop_chunks", prop_chunks)
	terrain.set_meta("_" + meta_prefix + "_last_chunk", -999)

	var get_prop_chunk := func(x: float) -> Node2D:
		var idx := clampi(int(floorf((x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, prop_chunks.size() - 1)
		return prop_chunks[idx]

	var has_bridge := bridge_max_x > bridge_min_x
	var is_clear := func(check_x: float, min_gap: float = 950.0) -> bool:
		if has_bridge and check_x >= bridge_min_x - 400.0 and check_x <= bridge_max_x + 400.0:
			return false
		for lx in landmark_x_positions:
			if absf(check_x - lx) < min_gap:
				return false
		if terrain.active_route != null:
			for wp in terrain.active_route.waypoints:
				if absf(check_x - wp.distance_m * 100.0) < 1100.0:
					return false
		return true

	# Pothole advance warning signboards (seated on calm pads)
	var pt_warnings: Array = terrain.get_meta("terrain_pothole_warnings", [])
	for w_raw in pt_warnings:
		var w: Dictionary = w_raw
		var wx: float = float(w.get("x", 0.0))
		if wx < 300.0 or wx > terrain.total_length_px - 300.0:
			continue
		if has_bridge and wx >= bridge_min_x - 200.0 and wx <= bridge_max_x + 200.0:
			continue
		var wb := SignBoardScript.new()
		var cnt := int(w.get("count", 1))
		var title := "POTHOLES AHEAD" if cnt > 1 else "POTHOLE AHEAD"
		wb.configure(SignBoardScript.SignType.WARNING, title, "", "", "", SignBoardScript.WarningKind.POTHOLE, false, -88.0, 0.0)
		wb.position = Vector2(wx, terrain.get_height_at(wx))
		get_prop_chunk.call(wx).add_child(wb)

	# Road work / construction zones
	var tex_barricade := load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_road_barricade_yellow_black.png")
	var tex_cone := load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_traffic_cone.png")
	for hz_x in terrain.hazard_zone_x_positions:
		if is_clear.call(hz_x, 950.0):
			if tex_cone:
				for off: float in [-1300.0, -650.0, 650.0, 1300.0]:
					var cx: float = hz_x + off
					if is_clear.call(cx, 300.0):
						add_sprite(get_prop_chunk.call(cx), tex_cone, 30.0, cx, terrain.get_height_at(cx), -1)
			if tex_barricade:
				add_sprite(get_prop_chunk.call(hz_x), tex_barricade, 50.0, hz_x, terrain.get_height_at(hz_x), -1)

	# Instantiate pre-planned scenery slots on calm level pads (y from get_height_at)
	var slots: Array = terrain.get_meta("_" + meta_prefix + "_scenery_slots", [])
	for sl_raw in slots:
		var sl: Dictionary = sl_raw
		var sx: float = float(sl["x"])
		var tex_node: Texture2D = sl["tex"] as Texture2D
		var sh: float = float(sl["h"])
		var sz: int = int(sl["z"])
		var spr := add_sprite(get_prop_chunk.call(sx), tex_node, sh, sx, terrain.get_height_at(sx), sz)
		if spr and bool(sl.get("flip_h", false)):
			spr.flip_h = true

	return {"prop_chunks": prop_chunks, "get_prop_chunk": get_prop_chunk}

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2, meta_prefix: String) -> void:
	var prop_meta := "_" + meta_prefix + "_prop_chunks"
	if not is_instance_valid(terrain) or not terrain.has_meta(prop_meta) or not is_instance_valid(terrain.props_container):
		return
	var prop_chunks: Array = terrain.get_meta(prop_meta)
	if prop_chunks.is_empty():
		return

	var to_move: Array[Node2D] = []
	for child in terrain.props_container.get_children():
		if child is Coin or child is FuelPickup:
			to_move.append(child)

	for item in to_move:
		var idx := clampi(int(floorf((item.global_position.x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, prop_chunks.size() - 1)
		var target_chunk: Node2D = prop_chunks[idx]
		var saved_pos := item.position
		terrain.props_container.remove_child(item)
		target_chunk.add_child(item)
		item.position = saved_pos

	terrain.set_meta("_" + meta_prefix + "_last_chunk", -999)
	update_visible_chunks(terrain, 0.0, meta_prefix)

static func update_visible_chunks(
	terrain: IndianRoadTerrainV2,
	cam_x: float,
	meta_prefix: String,
	bridge_canvas_meta: String = "",
	bridge_min_x: float = 0.0,
	bridge_max_x: float = -1.0
) -> void:
	var road_meta := "_" + meta_prefix + "_road_chunks"
	var prop_meta := "_" + meta_prefix + "_prop_chunks"
	var last_meta := "_" + meta_prefix + "_last_chunk"
	if not is_instance_valid(terrain) or not terrain.has_meta(road_meta):
		return
	var road_chunks: Array = terrain.get_meta(road_meta)
	var prop_chunks: Array = terrain.get_meta(prop_meta)
	var num_chunks := road_chunks.size()
	if num_chunks == 0:
		return

	var center_chunk := clampi(int(floorf((cam_x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, num_chunks - 1)
	var last_chunk := int(terrain.get_meta(last_meta, -999))
	if center_chunk == last_chunk:
		return
	terrain.set_meta(last_meta, center_chunk)

	var min_c := maxi(0, center_chunk - 1)
	var max_c := mini(num_chunks - 1, center_chunk + 1)

	for i in range(num_chunks):
		var active := (i >= min_c and i <= max_c)
		var rc: Node2D = road_chunks[i]
		if is_instance_valid(rc) and rc.visible != active:
			rc.visible = active
		var pc: Node2D = prop_chunks[i]
		if is_instance_valid(pc):
			if pc.visible != active:
				pc.visible = active
			var pmode := Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
			if pc.process_mode != pmode:
				pc.process_mode = pmode

	if bridge_canvas_meta != "" and terrain.has_meta(bridge_canvas_meta):
		var bridge_canvas = terrain.get_meta(bridge_canvas_meta, null)
		if is_instance_valid(bridge_canvas):
			bridge_canvas.visible = (cam_x >= bridge_min_x - 4500.0 and cam_x <= bridge_max_x + 4500.0)

## Builds one exact-boundary chunk from terrain.road_points (zero overlap, 0.00px boundary seam).
static func build_road_chunk(
	terrain: IndianRoadTerrainV2,
	state_id: String,
	c_min: float,
	c_max: float,
	opts: Dictionary = {}
) -> RhythmRoadChunk:
	var rc := RhythmRoadChunk.new()
	rc.terrain_ref = terrain
	if opts.has("stone_dark_col"):
		rc.stone_dark_col = opts["stone_dark_col"]
	if opts.has("stone_light_col"):
		rc.stone_light_col = opts["stone_light_col"]

	var rpts: PackedVector2Array = terrain.road_points
	var rnorms: PackedVector2Array = terrain.road_normals
	var n := rpts.size()
	if n < 2:
		return rc

	var b_min := float(opts.get("bridge_min_x", 0.0))
	var b_max := float(opts.get("bridge_max_x", -1.0))
	var has_bridge := b_max > b_min

	var step_px := maxf(10.0, rpts[1].x - rpts[0].x)
	var min_x := rpts[0].x
	var i0 := clampi(int(roundf((c_min - min_x) / step_px)), 0, n - 1)
	var i1 := clampi(int(roundf((c_max - min_x) / step_px)), 0, n - 1)

	var seg_ranges: Array[Vector2i] = []
	var cur_start := -1
	for i in range(i0, i1 + 1):
		var px := rpts[i].x
		var on_road := (not has_bridge) or (px <= b_min + 0.5) or (px >= b_max - 0.5)
		if on_road:
			if cur_start == -1:
				cur_start = i
		else:
			if cur_start != -1 and i - 1 > cur_start:
				seg_ranges.append(Vector2i(cur_start, i - 1))
			cur_start = -1
	if cur_start != -1 and i1 > cur_start:
		seg_ranges.append(Vector2i(cur_start, i1))

	for sr in seg_ranges:
		var pts := rpts.slice(sr.x, sr.y + 1)
		var norms := rnorms.slice(sr.x, sr.y + 1) if rnorms.size() == n else PackedVector2Array()
		if pts.size() >= 2:
			rc.ribbons.append(build_ribbon_dict(terrain, state_id, pts, norms, opts))

	# Sparse subsurface rocks following soil depth
	var rock_step := float(opts.get("rock_step", 340.0))
	var rx := ceilf(c_min / rock_step) * rock_step
	while rx < c_max - 80.0:
		if (not has_bridge) or rx < b_min or rx > b_max:
			var base_ry := terrain.get_height_at(rx)
			var sv := absf(sin(rx * 0.0173))
			var sv2 := absf(cos(rx * 0.0291))
			_append_stone_pair(rc, Vector2(rx + sv * 80.0, base_ry + 90.0 + sv2 * 45.0), 12.0 + sv * 10.0)
			_append_stone_pair(rc, Vector2(rx + 130.0 + sv2 * 90.0, base_ry + 215.0 + sv * 60.0), 15.0 + sv2 * 13.0)
		rx += rock_step

	var profile: Dictionary = ProfileData.get_state_profile(state_id)
	var terrain_pts: Array = terrain.get_meta("terrain_potholes", [])
	for pt_raw in terrain_pts:
		var pt: Dictionary = pt_raw
		var px_c: float = float(pt.get("x", 0.0))
		var x0: float = float(pt.get("x_start", px_c - 200.0))
		var x1: float = float(pt.get("x_lip", px_c + 180.0))
		var x_end: float = float(pt.get("x_end", x1 + 120.0))
		if x_end < c_min or x0 > c_max:
			continue
		if has_bridge and px_c >= b_min - 100.0 and px_c <= b_max + 100.0:
			continue

		var pal_p: Dictionary = ProfileData.eval_palette_at(profile, px_c * 0.01)
		var max_thick: float = clampf(float(pal_p.get("asphalt_width", 20.0)) - 2.0, 12.0, 20.0)
		var patch_x0 := x0 + 28.0
		var patch_x1 := float(pt.get("x_bot_end", px_c + 80.0)) + (x1 - float(pt.get("x_bot_end", px_c + 80.0))) * 0.65
		var samples := 20
		var top_arc := PackedVector2Array()
		var bot_arc := PackedVector2Array()
		for si in range(samples + 1):
			var u := float(si) / float(samples)
			var sx := lerpf(patch_x0, patch_x1, u)
			var sy := terrain.get_height_at(sx)
			var n_vec := normal_at(terrain, sx)
			var bell := sin(PI * u)
			top_arc.append(Vector2(sx, sy) + n_vec * 0.8)
			bot_arc.append(Vector2(sx, sy) + n_vec * (2.2 + max_thick * bell))
		var bowl_poly := PackedVector2Array()
		bowl_poly.append_array(top_arc)
		for bi in range(bot_arc.size() - 1, -1, -1):
			bowl_poly.append(bot_arc[bi])

		var lip_line := PackedVector2Array()
		var lip_lx0 := float(pt.get("x_bot_end", px_c + 80.0))
		var lip_lx1 := x_end - 20.0
		for li in range(11):
			var lu := float(li) / 10.0
			var lx := lerpf(lip_lx0, lip_lx1, lu)
			lip_line.append(Vector2(lx, terrain.get_height_at(lx)) + normal_at(terrain, lx) * 2.0)

		var pebbles: Array[PackedVector2Array] = []
		var xb1 := float(pt.get("x_bot_end", px_c + 70.0))
		for pi in range(5):
			var pu := (float(pi) + 0.5) / 5.0
			var sx_p := lerpf(xb1 - 35.0, x1 + 25.0, pu)
			var sy_p := terrain.get_height_at(sx_p)
			var rad := 3.5 + fmod(absf(sin(sx_p * 0.13)), 1.0) * 3.0
			pebbles.append(PackedVector2Array([
				Vector2(sx_p - rad * 1.2, sy_p + 0.5),
				Vector2(sx_p - rad * 0.4, sy_p - rad * 0.75),
				Vector2(sx_p + rad * 0.6, sy_p - rad * 0.65),
				Vector2(sx_p + rad * 1.15, sy_p + 0.5),
			]))

		var style: String = String(pt.get("patch_style", "cracked_rim"))
		var style_cols := _pothole_style_colors(style)
		rc.pothole_patches.append({
			"bowl": bowl_poly,
			"rim": top_arc,
			"lip": lip_line,
			"pebbles": pebbles,
			"bowl_col": style_cols["bowl"],
			"rim_col": style_cols["rim"],
			"lip_col": style_cols["lip"],
			"peb_col": style_cols["peb"],
		})

	for sb_x in terrain.speed_breaker_x_positions:
		if sb_x >= c_min and sb_x < c_max and ((not has_bridge) or sb_x < b_min or sb_x > b_max):
			rc.speed_breakers.append(sb_x)

	return rc

static func build_ribbon_dict(
	terrain: IndianRoadTerrainV2,
	state_id: String,
	pts: PackedVector2Array,
	norms_in: PackedVector2Array,
	opts: Dictionary = {}
) -> Dictionary:
	var n := pts.size()
	var profile: Dictionary = ProfileData.get_state_profile(state_id)
	var bottom_y := terrain.base_y + terrain.bottom_depth + 400.0
	var rain_min := float(opts.get("rain_sheen_min_m", 0.0))
	var rain_max := float(opts.get("rain_sheen_max_m", -1.0))

	var norms := PackedVector2Array()
	norms.resize(n)
	for i in range(n):
		if i < norms_in.size() and norms_in[i].y > 0.05:
			norms[i] = norms_in[i]
		else:
			var p_prev := pts[maxi(0, i - 1)]
			var p_next := pts[mini(n - 1, i + 1)]
			var t_vec := (p_next - p_prev).normalized()
			norms[i] = Vector2(-t_vec.y, t_vec.x)

	var top_cols_pts: Array[Color] = []
	var mid_cols_pts: Array[Color] = []
	var deep_cols_pts: Array[Color] = []
	var verge_cols_pts: Array[Color] = []
	var curb_cols_pts: Array[Color] = []
	var asphalt_cols_pts: Array[Color] = []
	var sheen_cols_pts: Array[Color] = []
	var asphalt_ws: PackedFloat32Array = PackedFloat32Array()
	var curb_ws: PackedFloat32Array = PackedFloat32Array()
	var dash_cols_pts: Array[Color] = []

	top_cols_pts.resize(n)
	mid_cols_pts.resize(n)
	deep_cols_pts.resize(n)
	verge_cols_pts.resize(n)
	curb_cols_pts.resize(n)
	asphalt_cols_pts.resize(n)
	sheen_cols_pts.resize(n)
	asphalt_ws.resize(n)
	curb_ws.resize(n)
	dash_cols_pts.resize(n)

	for i in range(n):
		var pal := ProfileData.eval_palette_at(profile, pts[i].x * 0.01)
		top_cols_pts[i] = pal["soil_top"]
		mid_cols_pts[i] = pal["soil_mid"]
		deep_cols_pts[i] = pal["soil_deep"]
		verge_cols_pts[i] = pal["verge"]
		curb_cols_pts[i] = pal["curb"]
		asphalt_cols_pts[i] = pal["asphalt"]
		sheen_cols_pts[i] = pal["sheen"]
		dash_cols_pts[i] = pal["stripe"]
		asphalt_ws[i] = float(pal["asphalt_width"])
		curb_ws[i] = float(pal["curb_width"])

	var poly_deep := PackedVector2Array()
	var col_deep := PackedColorArray()
	poly_deep.append_array(pts)
	for i in range(n):
		col_deep.append(deep_cols_pts[i])
	for i in range(n - 1, -1, -1):
		poly_deep.append(Vector2(pts[i].x, bottom_y))
		col_deep.append(deep_cols_pts[i])

	var poly_mid := PackedVector2Array()
	var col_mid := PackedColorArray()
	poly_mid.append_array(pts)
	for i in range(n):
		col_mid.append(mid_cols_pts[i])
	for i in range(n - 1, -1, -1):
		var y_m := pts[i].y + 165.0 + sin(pts[i].x * 0.0045) * 10.0
		poly_mid.append(Vector2(pts[i].x, minf(y_m, bottom_y)))
		col_mid.append(mid_cols_pts[i])

	var poly_top := PackedVector2Array()
	var col_top := PackedColorArray()
	poly_top.append_array(pts)
	for i in range(n):
		col_top.append(top_cols_pts[i])
	for i in range(n - 1, -1, -1):
		var y_t := pts[i].y + 60.0 + cos(pts[i].x * 0.0065) * 6.0
		poly_top.append(Vector2(pts[i].x, minf(y_t, bottom_y)))
		col_top.append(top_cols_pts[i])

	var poly_verge := PackedVector2Array()
	var col_verge := PackedColorArray()
	var verge_line := PackedVector2Array()
	for i in range(n):
		var v_off := asphalt_ws[i] + 2.5
		poly_verge.append(pts[i] + norms[i] * v_off)
		col_verge.append(verge_cols_pts[i])
		verge_line.append(pts[i] + norms[i] * (v_off + 1.5))
	for i in range(n - 1, -1, -1):
		var v_off := asphalt_ws[i] + 2.5 + 12.0 + sin(pts[i].x * 0.015) * 3.5
		poly_verge.append(pts[i] + norms[i] * v_off)
		col_verge.append(verge_cols_pts[i])

	var curb_poly := PackedVector2Array()
	var curb_cols := PackedColorArray()
	var asphalt_poly := PackedVector2Array()
	var asphalt_cols := PackedColorArray()
	var sheen_poly := PackedVector2Array()
	var sheen_cols := PackedColorArray()
	var edge_t_poly := PackedVector2Array()
	var edge_b_poly := PackedVector2Array()

	for i in range(n):
		curb_poly.append(pts[i] + norms[i] * 2.0)
		curb_cols.append(curb_cols_pts[i])
		asphalt_poly.append(pts[i])
		asphalt_cols.append(asphalt_cols_pts[i])
		sheen_poly.append(pts[i] + norms[i] * 2.0)
		sheen_cols.append(sheen_cols_pts[i])
		edge_t_poly.append(pts[i] + norms[i] * 0.6)
		edge_b_poly.append(pts[i] + norms[i] * (asphalt_ws[i] - 2.2))
	for i in range(n - 1, -1, -1):
		curb_poly.append(pts[i] + norms[i] * curb_ws[i])
		curb_cols.append(curb_cols_pts[i])
		asphalt_poly.append(pts[i] + norms[i] * asphalt_ws[i])
		asphalt_cols.append(asphalt_cols_pts[i])
		sheen_poly.append(pts[i] + norms[i] * 6.5)
		sheen_cols.append(sheen_cols_pts[i])
		edge_t_poly.append(pts[i] + norms[i] * 2.8)
		edge_b_poly.append(pts[i] + norms[i] * (asphalt_ws[i] - 0.2))

	var dash_quads: Array = []
	var dash_cols: Array = []
	var rain_sheen_quads: Array = []
	for i in range(n - 1):
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var seg_dir := (p2 - p1).normalized()
		var seg_norm := Vector2(-seg_dir.y, seg_dir.x)
		if fmod(absf(p1.x) + 100000.0, 72.0) < 40.0:
			var mid_off := asphalt_ws[i] * 0.48
			dash_quads.append(PackedVector2Array([
				p1 + seg_norm * (mid_off - 1.5),
				p2 + seg_norm * (mid_off - 1.5),
				p2 + seg_norm * (mid_off + 1.5),
				p1 + seg_norm * (mid_off + 1.5),
			]))
			dash_cols.append(dash_cols_pts[i])
		if rain_max > rain_min:
			var d_m := p1.x * 0.01
			if d_m >= rain_min and d_m <= rain_max and fmod(absf(p1.x) + 50000.0, 96.0) < 52.0:
				rain_sheen_quads.append(PackedVector2Array([
					p1 + seg_norm * 4.0,
					p2 + seg_norm * 4.0,
					p2 + seg_norm * 7.2,
					p1 + seg_norm * 7.2,
				]))

	var mid_pal := ProfileData.eval_palette_at(profile, pts[n / 2].x * 0.01)
	return {
		"deep": poly_deep,
		"mid": poly_mid,
		"top": poly_top,
		"deep_cols": col_deep,
		"mid_cols": col_mid,
		"top_cols": col_top,
		"verge_cols": col_verge,
		"verge": poly_verge,
		"verge_line": verge_line,
		"verge_line_col": mid_pal["verge_line"],
		"curb_poly": curb_poly,
		"curb_cols": curb_cols,
		"asphalt_poly": asphalt_poly,
		"asphalt_cols": asphalt_cols,
		"sheen_poly": sheen_poly,
		"sheen_cols": sheen_cols,
		"edge_t_poly": edge_t_poly,
		"edge_b_poly": edge_b_poly,
		"dash_quads": dash_quads,
		"dash_cols": dash_cols,
		"rain_sheen_quads": rain_sheen_quads,
	}

static func normal_at(terrain: IndianRoadTerrainV2, x_px: float) -> Vector2:
	var y1 := terrain.get_height_at(x_px - 10.0)
	var y2 := terrain.get_height_at(x_px + 10.0)
	var dir := Vector2(20.0, y2 - y1).normalized()
	return Vector2(-dir.y, dir.x)

static func _pothole_style_colors(style: String) -> Dictionary:
	match style:
		"sand_edge":
			return {"bowl": Color(0.13, 0.12, 0.11, 0.94), "rim": Color(0.88, 0.78, 0.56, 0.90), "lip": Color(0.92, 0.82, 0.60, 0.68), "peb": Color(0.74, 0.62, 0.42, 0.95)}
		"wet_sand":
			return {"bowl": Color(0.11, 0.10, 0.10, 0.95), "rim": Color(0.60, 0.41, 0.28, 0.90), "lip": Color(0.75, 0.56, 0.40, 0.70), "peb": Color(0.56, 0.36, 0.24, 0.95)}
		"cracked_rim":
			return {"bowl": Color(0.09, 0.10, 0.12, 0.96), "rim": Color(0.72, 0.64, 0.55, 0.90), "lip": Color(0.62, 0.52, 0.45, 0.70), "peb": Color(0.58, 0.48, 0.38, 0.95)}
		"clay_rim":
			return {"bowl": Color(0.10, 0.10, 0.12, 0.95), "rim": Color(0.66, 0.40, 0.28, 0.90), "lip": Color(0.72, 0.48, 0.35, 0.70), "peb": Color(0.52, 0.38, 0.28, 0.95)}
		"patched_tar":
			return {"bowl": Color(0.08, 0.09, 0.11, 0.96), "rim": Color(0.58, 0.57, 0.53, 0.88), "lip": Color(0.49, 0.50, 0.52, 0.72), "peb": Color(0.48, 0.48, 0.46, 0.95)}
		_:
			return {"bowl": Color(0.08, 0.09, 0.11, 0.96), "rim": Color(0.70, 0.67, 0.62, 0.90), "lip": Color(0.54, 0.55, 0.58, 0.74), "peb": Color(0.52, 0.50, 0.48, 0.95)}

static func _append_stone_pair(rc: RhythmRoadChunk, center: Vector2, rad: float) -> void:
	rc.stones_dark.append(PackedVector2Array([
		center + Vector2(-rad * 1.15, rad * 0.15),
		center + Vector2(-rad * 0.65, -rad * 0.68),
		center + Vector2(rad * 0.25, -rad * 0.82),
		center + Vector2(rad * 1.10, -rad * 0.22),
		center + Vector2(rad * 0.95, rad * 0.58),
		center + Vector2(-rad * 0.25, rad * 0.72)
	]))
	rc.stones_light.append(PackedVector2Array([
		center + Vector2(-rad * 0.65, -rad * 0.58),
		center + Vector2(rad * 0.22, -rad * 0.72),
		center + Vector2(rad * 0.82, -rad * 0.18),
		center + Vector2(rad * 0.05, rad * 0.08)
	]))

static func get_soft_glow_texture() -> Texture2D:
	if _soft_glow_tex != null:
		return _soft_glow_tex
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size - 1) * 0.5
	for y in range(size):
		for x in range(size):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var dist := sqrt(dx * dx + dy * dy)
			var alpha := clampf(1.0 - dist, 0.0, 1.0)
			alpha = alpha * alpha * (3.0 - 2.0 * alpha)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_soft_glow_tex = ImageTexture.create_from_image(img)
	return _soft_glow_tex

static func spawn_ambient_motes(parent: Node2D, pos_x: float, pos_y: float, col: Color = Color(1.0, 0.90, 0.65, 0.16)) -> void:
	if not is_instance_valid(parent):
		return
	var motes := CPUParticles2D.new()
	motes.texture = get_soft_glow_texture()
	motes.position = Vector2(pos_x, pos_y)
	motes.z_index = -1
	motes.amount = 8
	motes.lifetime = 3.4
	motes.preprocess = 1.2
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(260.0, 42.0)
	motes.direction = Vector2(-1.0, -0.06)
	motes.spread = 20.0
	motes.initial_velocity_min = 10.0
	motes.initial_velocity_max = 22.0
	motes.gravity = Vector2.ZERO
	motes.scale_amount_min = 0.8
	motes.scale_amount_max = 1.5
	motes.color = col
	parent.add_child(motes)

static func offset_pts(pts: PackedVector2Array, offset_y: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	res.resize(pts.size())
	for i in range(pts.size()):
		res[i] = Vector2(pts[i].x, pts[i].y + offset_y)
	return res

static func load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

static func load_list(paths: Array[String]) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for p in paths:
		var t := load_tex(p)
		if t:
			out.append(t)
	return out

static func pick_non_repeat(rng: RandomNumberGenerator, size: int, last_idx: int) -> int:
	if size <= 1:
		return 0
	var idx := rng.randi() % size
	if idx == last_idx:
		idx = (idx + 1) % size
	return idx

static func add_sprite(parent: Node2D, tex: Texture2D, target_height: float, pos_x: float, road_y: float, z_idx: int) -> Sprite2D:
	if not tex or not is_instance_valid(parent):
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	var th := float(tex.get_height())
	if th > 0.0:
		var s := target_height / th
		spr.scale = Vector2(s, s)
	spr.centered = true
	spr.position = Vector2(pos_x, road_y + 3.0 - (target_height * 0.5))
	spr.z_index = z_idx
	parent.add_child(spr)
	return spr

## Spawns foreground grass/rock tufts along the lower verge (+21px) outside bridges and pothole bowls.
static func spawn_foreground_verge(
	terrain: IndianRoadTerrainV2,
	get_prop_chunk: Callable,
	textures: Array[Texture2D],
	seed_val: int,
	start_x: float = 340.0,
	step_range: Vector2 = Vector2(460.0, 780.0),
	height_range: Vector2 = Vector2(36.0, 50.0),
	bridge_min_x: float = 0.0,
	bridge_max_x: float = -1.0
) -> void:
	if textures.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var holes: Array = terrain.get_meta("terrain_potholes", [])
	var has_bridge := bridge_max_x > bridge_min_x
	var fg_x := start_x
	var last_idx := -1
	while fg_x < terrain.total_length_px - 300.0:
		var blocked := has_bridge and fg_x >= bridge_min_x - 140.0 and fg_x <= bridge_max_x + 140.0
		if not blocked:
			for h_raw in holes:
				var h: Dictionary = h_raw
				if fg_x >= float(h.get("x_start", 0.0)) - 60.0 and fg_x <= float(h.get("x_end", 0.0)) + 60.0:
					blocked = true
					break
		if not blocked:
			last_idx = pick_non_repeat(rng, textures.size(), last_idx)
			var tex := textures[last_idx]
			if tex != null:
				var fy := terrain.get_height_at(fg_x) + 21.0
				var fg_h := rng.randf_range(height_range.x, height_range.y)
				var spr := Sprite2D.new()
				spr.texture = tex
				var th := float(tex.get_height())
				if th > 0.0:
					var s := fg_h / th
					spr.scale = Vector2(s, s)
				spr.centered = true
				spr.flip_h = (rng.randf() < 0.5)
				spr.position = Vector2(fg_x, fy - fg_h * 0.25)
				spr.z_index = 2
				get_prop_chunk.call(fg_x).add_child(spr)
		fg_x += rng.randf_range(step_range.x, step_range.y)
