class_name RhythmRoadRenderer
extends RefCounted

## RhythmRoadRenderer: Shared zero-seam spatial-chunked rhythm road renderer,
## parallel vertex-colored soil strata, slope-rotated markings, curved pothole patches,
## calm-pad scenery planner, and chunk culling across all Indian Roads V2 states.

const CHUNK_WIDTH := 4000.0
const MIN_WORLD_X := -1200.0

const ProfileData = preload("res://scripts/modes/indian_roads/IndianRoadProfileData.gd")
const SignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const ShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")

static var _soft_glow_tex: Texture2D = null

class RhythmRoadChunk:
	extends Node2D
	var ribbons: Array[Dictionary] = []
	var stones_dark: Array[PackedVector2Array] = []
	var stones_light: Array[PackedVector2Array] = []
	var stone_dark_col: Color = Color(0.32, 0.25, 0.20, 0.85)
	var stone_light_col: Color = Color(0.54, 0.44, 0.36, 0.70)
	var pothole_patches: Array[Dictionary] = []
	var storm_gap_walls: Array[Dictionary] = []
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
				draw_polyline(rim_line, p_dict["rim_col"], 3.2, true)
				var crack_l := rim_line[0]
				var crack_r := rim_line[rim_line.size() - 1]
				draw_line(crack_l, crack_l + Vector2(-14.0, 5.0), Color(0.08, 0.08, 0.10, 0.85), 1.8, true)
				draw_line(crack_r, crack_r + Vector2(14.0, 5.0), Color(0.08, 0.08, 0.10, 0.85), 1.8, true)
			if lip_line.size() >= 2:
				draw_polyline(lip_line, p_dict["lip_col"], 2.6, true)
			var pebbles: Array = p_dict.get("pebbles", [])
			var peb_col: Color = p_dict.get("peb_col", Color(0.55, 0.50, 0.44, 0.95))
			for pb in pebbles:
				draw_colored_polygon(pb, peb_col)
			var storm_cracks: Array = p_dict.get("storm_cracks", [])
			for cr in storm_cracks:
				draw_polyline(cr, Color(0.03, 0.03, 0.05, 0.92), 2.1, true)

		for gw in storm_gap_walls:
			var sc_l: PackedVector2Array = gw.get("scorch_l", PackedVector2Array())
			var sc_r: PackedVector2Array = gw.get("scorch_r", PackedVector2Array())
			if sc_l.size() >= 3:
				draw_colored_polygon(sc_l, gw.get("scorch_col", Color(0.06, 0.06, 0.08, 0.55)))
			if sc_r.size() >= 3:
				draw_colored_polygon(sc_r, gw.get("scorch_col", Color(0.06, 0.06, 0.08, 0.55)))
			var lw: PackedVector2Array = gw["left_wall"]
			var rw: PackedVector2Array = gw["right_wall"]
			if lw.size() >= 3:
				draw_colored_polygon(lw, gw["wall_col"])
			if rw.size() >= 3:
				draw_colored_polygon(rw, gw["wall_col"])
			var ltop: PackedVector2Array = gw["left_top"]
			var rtop: PackedVector2Array = gw["right_top"]
			if ltop.size() >= 3:
				draw_colored_polygon(ltop, gw["top_col"])
			if rtop.size() >= 3:
				draw_colored_polygon(rtop, gw["top_col"])
			var lslab: PackedVector2Array = gw.get("left_slab", PackedVector2Array())
			var rslab: PackedVector2Array = gw.get("right_slab", PackedVector2Array())
			if lslab.size() >= 3:
				draw_colored_polygon(lslab, gw.get("slab_col", Color(0.18, 0.20, 0.23)))
			if rslab.size() >= 3:
				draw_colored_polygon(rslab, gw.get("slab_col", Color(0.18, 0.20, 0.23)))
			# Optional makeshift prop ramp variant (planks + bolted steel + sandbags) or broken-road heave seams
			for prop_poly_dict in gw.get("prop_polys", []):
				var ppts: PackedVector2Array = prop_poly_dict["pts"]
				if ppts.size() >= 3:
					draw_colored_polygon(ppts, prop_poly_dict["col"])
					if prop_poly_dict.has("rim"):
						draw_polyline(ppts, prop_poly_dict["rim"], 1.5, true)
			for lc in gw["cracks"]:
				draw_polyline(lc, gw["crack_col"], 2.4, true)
			for st in gw["rubble"]:
				draw_colored_polygon(st, gw["rubble_col"])
			if gw["left_rim"].size() >= 2:
				draw_polyline(gw["left_rim"], gw["rim_col"], 3.2, true)
			if gw["right_rim"].size() >= 2:
				draw_polyline(gw["right_rim"], gw["rim_col"], 3.2, true)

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

	var feat_spans_px: Array[Vector2] = []
	for s_raw in sections:
		var s_f: Dictionary = s_raw
		var fm: Array = s_f.get("feature_m", [0.0, 0.0])
		if fm.size() >= 2 and float(fm[1]) > float(fm[0]) + 0.5:
			feat_spans_px.append(Vector2(float(fm[0]) * 100.0, float(fm[1]) * 100.0))

	var pothole_spans_px: Array[Vector2] = []
	for h_raw in terrain._terrain_potholes:
		var h: Dictionary = h_raw
		pothole_spans_px.append(Vector2(float(h.get("x_start", float(h.get("x", 0.0)) - 200.0)), float(h.get("x_end", float(h.get("x", 0.0)) + 200.0))))

	var is_footprint_clear := func(check_x: float, min_lm_gap: float = 1000.0, half_footprint: float = 180.0) -> bool:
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
		for psp in pothole_spans_px:
			if check_x + half_footprint + 220.0 >= psp.x and check_x - half_footprint - 220.0 <= psp.y:
				return false
		for phx in terrain.pothole_x_positions:
			if absf(check_x - float(phx)) < half_footprint + 260.0:
				return false
		for fsp in feat_spans_px:
			if check_x + half_footprint + 150.0 >= fsp.x and check_x - half_footprint - 150.0 <= fsp.y:
				return false
		for w_raw in warnings:
			var wx := float((w_raw as Dictionary).get("x", -9999.0))
			if absf(check_x - wx) < maxf(340.0, half_footprint + 180.0):
				return false
		for o_raw in obs_layout:
			var ox := float((o_raw as Dictionary).get("x", -9999.0))
			if absf(check_x - ox) < maxf(420.0, half_footprint + 240.0):
				return false
		for hx in terrain.hazard_zone_x_positions:
			if absf(check_x - float(hx)) < 850.0:
				return false
		return true

	var is_slot_clear := func(check_x: float, min_lm_gap: float = 1000.0) -> bool:
		return is_footprint_clear.call(check_x, min_lm_gap, 210.0)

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
			var accepted_xs: Array[float] = []
			for sl in out_slots:
				var sl_d: Dictionary = sl
				var sl_x: float = float(sl_d.get("x", -9999.0))
				var sl_tex: Texture2D = sl_d.get("tex", null) as Texture2D
				var sl_h: float = float(sl_d.get("h", 80.0))
				var sl_w: float = 120.0
				if sl_tex != null and float(sl_tex.get_height()) > 0.0:
					sl_w = float(sl_tex.get_width()) * (sl_h / float(sl_tex.get_height()))
				var half_fp := maxf(70.0, sl_w * 0.56)
				if not is_footprint_clear.call(sl_x, 900.0, half_fp):
					continue
				sl_d["vis_w"] = sl_w
				slots.append(sl_d)
				accepted_xs.append(sl_x)
				if sl_w >= 80.0 or int(sl_d.get("z", 0)) <= -3:
					pads.append({
						"x": sl_x,
						"flat_half": maxf(165.0, sl_w * 0.68 + 45.0),
						"ease": 120.0,
					})
			for pd in out_pads:
				var pd_d: Dictionary = pd
				var pd_x := float(pd_d.get("x", -9999.0))
				var matches_acc := false
				for ax in accepted_xs:
					if absf(ax - pd_x) <= 2.0:
						matches_acc = true
						break
				if matches_acc:
					pads.append(pd_d)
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
	terrain.set_meta("_" + meta_prefix + "_chunk_opts", chunk_opts)
	terrain.set_meta("_active_rhythm_meta_prefix", meta_prefix)
	terrain.set_meta("_" + meta_prefix + "_last_chunk", -999)

	var get_prop_chunk := func(x: float) -> Node2D:
		var idx := clampi(int(floorf((x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, prop_chunks.size() - 1)
		return prop_chunks[idx]

	var has_bridge := bridge_max_x > bridge_min_x
	var slots: Array = terrain.get_meta("_" + meta_prefix + "_scenery_slots", [])
	var obs_layout_chk: Array = terrain.get_meta("indian_obstacle_layout", [])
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
		for h_raw in terrain._terrain_potholes:
			var h_d: Dictionary = h_raw
			if check_x >= float(h_d.get("x_start", 0.0)) - 260.0 and check_x <= float(h_d.get("x_end", 0.0)) + 260.0:
				return false
		for o_raw in obs_layout_chk:
			if absf(check_x - float((o_raw as Dictionary).get("x", -9999.0))) < 340.0:
				return false
		for sl_raw in slots:
			if absf(check_x - float((sl_raw as Dictionary).get("x", -9999.0))) < 240.0:
				return false
		return true

	# Pothole advance warning signboards removed per gameplay update

	# Road work / construction zones (exclusion-checked against potholes, obstacles & buildings, slope-grounded)
	var tex_barricade := load_tex("res://assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_barricade_yellow_black.png")
	var tex_cone := load_tex("res://assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_traffic_cone.png")
	for hz_x in terrain.hazard_zone_x_positions:
		if is_clear.call(hz_x, 950.0):
			if tex_cone:
				for off: float in [-1300.0, -650.0, 650.0, 1300.0]:
					var cx: float = hz_x + off
					if is_clear.call(cx, 300.0):
						var cy := maxf(terrain.get_height_at(cx), maxf(terrain.get_height_at(cx - 12.0), terrain.get_height_at(cx + 12.0)))
						add_sprite(get_prop_chunk.call(cx), tex_cone, 30.0, cx, cy, -1)
			if tex_barricade:
				var by := maxf(terrain.get_height_at(hz_x), maxf(terrain.get_height_at(hz_x - 24.0), terrain.get_height_at(hz_x + 24.0)))
				add_sprite(get_prop_chunk.call(hz_x), tex_barricade, 50.0, hz_x, by, -1)

	# Instantiate pre-planned scenery slots on calm level pads (footprint-grounded to lowest corner height)
	for sl_raw in slots:
		var sl: Dictionary = sl_raw
		var sx: float = float(sl["x"])
		var tex_node: Texture2D = sl["tex"] as Texture2D
		var sh: float = float(sl["h"])
		var sz: int = int(sl["z"])
		var est_w := float(sl.get("vis_w", 0.0))
		if est_w <= 0.0 and tex_node != null and float(tex_node.get_height()) > 0.0:
			est_w = float(tex_node.get_width()) * (sh / float(tex_node.get_height()))
		var sample_hw := clampf(est_w * 0.42, 14.0, 155.0)
		var y_mid := terrain.get_height_at(sx)
		var y_left := terrain.get_height_at(sx - sample_hw)
		var y_right := terrain.get_height_at(sx + sample_hw)
		# Use the lowest ground point (largest Y) across the building/prop base so no side ever floats
		var grounded_y := maxf(y_mid, maxf(y_left, y_right))
		var spr := add_sprite(get_prop_chunk.call(sx), tex_node, sh, sx, grounded_y, sz)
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

## Prebuilds replacement RhythmRoadChunk objects off-tree without touching live visuals.
static func prepare_overlapping_chunks(
	terrain: IndianRoadTerrainV2,
	state_id: String,
	meta_prefix: String,
	x_min_px: float,
	x_max_px: float,
	storm_gaps_override: Array = []
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_instance_valid(terrain) or meta_prefix == "":
		return out
	var road_meta := "_" + meta_prefix + "_road_chunks"
	if not terrain.has_meta(road_meta):
		return out
	var road_chunks: Array = terrain.get_meta(road_meta)
	var chunk_opts: Dictionary = terrain.get_meta("_" + meta_prefix + "_chunk_opts", {}).duplicate()
	if not storm_gaps_override.is_empty():
		chunk_opts["storm_gaps_override"] = storm_gaps_override
	for c in range(road_chunks.size()):
		var c_min := MIN_WORLD_X + float(c) * CHUNK_WIDTH
		var c_max := c_min + CHUNK_WIDTH
		if c_max >= x_min_px and c_min <= x_max_px:
			var rc := road_chunks[c] as RhythmRoadChunk
			if is_instance_valid(rc):
				var fresh := build_road_chunk(terrain, state_id, c_min, c_max, chunk_opts)
				out.append({"rc": rc, "fresh": fresh})
	return out

## Copies precomputed visual chunk data onto live RhythmRoadChunk nodes and queues redraw (<0.05ms).
static func commit_prepared_visual_chunks(pre_visuals: Array[Dictionary]) -> int:
	var rebuilt := 0
	for item in pre_visuals:
		var rc := item.get("rc") as RhythmRoadChunk
		var fresh := item.get("fresh") as RhythmRoadChunk
		if is_instance_valid(rc) and is_instance_valid(fresh):
			rc.ribbons = fresh.ribbons
			rc.stones_dark = fresh.stones_dark
			rc.stones_light = fresh.stones_light
			rc.stone_dark_col = fresh.stone_dark_col
			rc.stone_light_col = fresh.stone_light_col
			rc.pothole_patches = fresh.pothole_patches
			rc.storm_gap_walls = fresh.storm_gap_walls
			rc.speed_breakers = fresh.speed_breakers
			rc.terrain_ref = fresh.terrain_ref
			rc.queue_redraw()
			rebuilt += 1
	return rebuilt

## Rebuilds ONLY the RhythmRoadChunk visuals overlapping [x_min_px, x_max_px] after a runtime terrain mutation.
static func rebuild_overlapping_chunks(
	terrain: IndianRoadTerrainV2,
	state_id: String,
	meta_prefix: String,
	x_min_px: float,
	x_max_px: float
) -> int:
	var pre := prepare_overlapping_chunks(terrain, state_id, meta_prefix, x_min_px, x_max_px)
	return commit_prepared_visual_chunks(pre)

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
	var storm_gaps: Array = opts.get("storm_gaps_override", terrain.get_meta("storm_gaps", []))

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
			for g_raw in storm_gaps:
				var g: Dictionary = g_raw
				if px > float(g.get("x_start", 0.0)) + 0.5 and px < float(g.get("x_end", 0.0)) - 0.5:
					on_road = false
					break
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

	# Sparse subsurface rocks following soil depth (outside bridges & open storm gaps)
	var rock_step := float(opts.get("rock_step", 340.0))
	var rx := ceilf(c_min / rock_step) * rock_step
	while rx < c_max - 80.0:
		var skip_rock := has_bridge and rx >= b_min and rx <= b_max
		if not skip_rock:
			for g_raw in storm_gaps:
				var g: Dictionary = g_raw
				if rx >= float(g.get("x_start", 0.0)) - 60.0 and rx <= float(g.get("x_end", 0.0)) + 60.0:
					skip_rock = true
					break
		if not skip_rock:
			var base_ry := terrain.get_height_at(rx)
			var sv := absf(sin(rx * 0.0173))
			var sv2 := absf(cos(rx * 0.0291))
			_append_stone_pair(rc, Vector2(rx + sv * 80.0, base_ry + 90.0 + sv2 * 45.0), 12.0 + sv * 10.0)
			_append_stone_pair(rc, Vector2(rx + 130.0 + sv2 * 90.0, base_ry + 215.0 + sv * 60.0), 15.0 + sv2 * 13.0)
		rx += rock_step

	var profile: Dictionary = ProfileData.get_state_profile(state_id)
	# Broken chasm edges, scorch marks & variant crack/slab/rubble decoration for storm road gaps
	var bottom_y_wall := terrain.base_y + terrain.bottom_depth + 400.0
	for g_raw in storm_gaps:
		var g: Dictionary = g_raw
		var gx0 := float(g.get("x_start", 0.0))
		var gx1 := float(g.get("x_end", 0.0))
		var ramp_x0 := float(g.get("ramp_start_x", gx0 - 520.0))
		if gx1 < c_min or ramp_x0 > c_max:
			continue
		var variant := int(g.get("variant", 0))
		var ramp_style := String(g.get("ramp_style", "broken_road"))
		var bseed := int(g.get("bolt_seed", int(roundf(gx0))))
		var g_rng := RandomNumberGenerator.new()
		g_rng.seed = absi(bseed * 17 + variant * 131 + 41)

		var gy0 := terrain.get_height_at(gx0)
		var gy1 := terrain.get_height_at(gx1)
		var pal_l := ProfileData.eval_palette_at(profile, gx0 * 0.01)
		var top_col: Color = pal_l.get("soil_top", Color(0.6, 0.4, 0.25))
		var wall_col: Color = pal_l.get("soil_mid", Color(0.35, 0.22, 0.14)).darkened(0.38)
		var asp_col: Color = pal_l.get("asphalt", Color(0.18, 0.20, 0.23))
		var rim_col: Color = Color(0.95, 0.72, 0.22, 0.95)
		var left_wall := PackedVector2Array([
			Vector2(gx0, gy0),
			Vector2(gx0 + g_rng.randf_range(8.0, 15.0), gy0 + 26.0),
			Vector2(gx0 + g_rng.randf_range(2.0, 9.0), gy0 + 70.0),
			Vector2(gx0 + g_rng.randf_range(10.0, 18.0), gy0 + 130.0),
			Vector2(gx0 + g_rng.randf_range(3.0, 10.0), gy0 + 220.0),
			Vector2(gx0 + 10.0, bottom_y_wall),
			Vector2(gx0 - 14.0, bottom_y_wall),
			Vector2(gx0 - 10.0, gy0 + 28.0),
		])
		var right_wall := PackedVector2Array([
			Vector2(gx1, gy1),
			Vector2(gx1 + 10.0, gy1 + 28.0),
			Vector2(gx1 + 14.0, bottom_y_wall),
			Vector2(gx1 - 10.0, bottom_y_wall),
			Vector2(gx1 - g_rng.randf_range(3.0, 10.0), gy1 + 220.0),
			Vector2(gx1 - g_rng.randf_range(10.0, 18.0), gy1 + 130.0),
			Vector2(gx1 - g_rng.randf_range(2.0, 9.0), gy1 + 70.0),
			Vector2(gx1 - g_rng.randf_range(8.0, 15.0), gy1 + 26.0),
		])
		var lip_drop := 22.0 + float(variant) * 3.0
		var left_top := PackedVector2Array([
			Vector2(gx0 - 52.0, terrain.get_height_at(gx0 - 52.0)),
			Vector2(gx0, gy0),
			Vector2(gx0 + 10.0, gy0 + lip_drop),
			Vector2(gx0 - 42.0, terrain.get_height_at(gx0 - 42.0) + lip_drop + 2.0),
		])
		var right_top := PackedVector2Array([
			Vector2(gx1, gy1),
			Vector2(gx1 + 42.0, terrain.get_height_at(gx1 + 42.0)),
			Vector2(gx1 + 32.0, terrain.get_height_at(gx1 + 32.0) + lip_drop + 2.0),
			Vector2(gx1 - 10.0, gy1 + lip_drop),
		])

		# Charred/fractured asphalt scorch wedge following the raised broken ramp up to lip
		var scorch_reach := 72.0 + float(variant) * 18.0
		var scorch_l := PackedVector2Array([
			Vector2(gx0 - scorch_reach, terrain.get_height_at(gx0 - scorch_reach) - 1.0),
			Vector2(gx0, gy0 - 1.0),
			Vector2(gx0 + 3.0, gy0 + 10.0),
			Vector2(gx0 - scorch_reach * 0.72, terrain.get_height_at(gx0 - scorch_reach * 0.72) + 8.0),
		])
		var scorch_r := PackedVector2Array([
			Vector2(gx1, gy1 - 1.0),
			Vector2(gx1 + scorch_reach, terrain.get_height_at(gx1 + scorch_reach) - 1.0),
			Vector2(gx1 + scorch_reach * 0.72, terrain.get_height_at(gx1 + scorch_reach * 0.72) + 8.0),
			Vector2(gx1 - 3.0, gy1 + 10.0),
		])

		# Default "broken_road": tilted upturned fracture lip slab & base heave joint along ramp incline
		var left_slab := PackedVector2Array()
		var right_slab := PackedVector2Array()
		var prop_polys: Array[Dictionary] = []
		if ramp_style == "makeshift_prop":
			# Optional makeshift timber/sheet-metal plank overlay anchored along upper 3.4m of ramp + 3 sandbags
			var deck_x0 := maxf(ramp_x0 + 160.0, gx0 - 340.0)
			var deck_x1 := gx0 + 6.0
			var deck_top := PackedVector2Array()
			var deck_bot := PackedVector2Array()
			for pi in range(9):
				var px_d := lerpf(deck_x0, deck_x1, float(pi) / 8.0)
				var py_d := terrain.get_height_at(px_d)
				var dny := maxf(0.55, normal_at(terrain, px_d).y)
				deck_top.append(Vector2(px_d, py_d - 2.0 / dny))
				deck_bot.append(Vector2(px_d, py_d + 12.0 / dny))
			var plank_poly := PackedVector2Array()
			plank_poly.append_array(deck_top)
			for bi in range(deck_bot.size() - 1, -1, -1):
				plank_poly.append(deck_bot[bi])
			prop_polys.append({"pts": plank_poly, "col": Color(0.56, 0.38, 0.21, 0.96), "rim": Color(0.28, 0.18, 0.09, 0.95)})
			# Steel takeoff plate + hazard chevrons on upper lip
			var lip_px0 := gx0 - 95.0
			var lip_ny0 := maxf(0.55, normal_at(terrain, lip_px0).y)
			var lip_ny1 := maxf(0.55, normal_at(terrain, deck_x1).y)
			prop_polys.append({
				"pts": PackedVector2Array([
					Vector2(lip_px0, terrain.get_height_at(lip_px0) - 2.5 / lip_ny0),
					Vector2(deck_x1, gy0 - 2.5 / lip_ny1),
					Vector2(deck_x1, gy0 + 11.0 / lip_ny1),
					Vector2(lip_px0, terrain.get_height_at(lip_px0) + 11.0 / lip_ny0),
				]),
				"col": Color(0.90, 0.62, 0.14, 0.96),
				"rim": Color(0.18, 0.14, 0.10, 0.95),
			})
			# Stacked burlap sandbags wedged underneath the ramp lip
			for sb_i in range(3):
				var sx_b := gx0 - 28.0 - float(sb_i % 2) * 18.0
				var sy_b := gy0 + 18.0 + float(sb_i) * 14.0
				prop_polys.append({
					"pts": PackedVector2Array([
						Vector2(sx_b - 18.0, sy_b - 6.0),
						Vector2(sx_b + 16.0, sy_b - 6.0),
						Vector2(sx_b + 19.0, sy_b + 7.0),
						Vector2(sx_b - 20.0, sy_b + 7.0),
					]),
					"col": Color(0.68, 0.58, 0.42, 0.98),
					"rim": Color(0.36, 0.30, 0.20, 0.95),
				})
		else:
			# Default broken/tilted road surface: lifted cracked asphalt slabs & buckled shoulder chunks
			left_slab = PackedVector2Array([
				Vector2(gx0 - 44.0, terrain.get_height_at(gx0 - 44.0) - 2.0),
				Vector2(gx0 + 10.0, gy0 - 1.0),
				Vector2(gx0 + 8.0, gy0 + 14.0),
				Vector2(gx0 - 46.0, terrain.get_height_at(gx0 - 46.0) + 12.0),
			])
			if variant >= 1:
				right_slab = PackedVector2Array([
					Vector2(gx1 - 12.0, gy1 + 8.0),
					Vector2(gx1 + 26.0, terrain.get_height_at(gx1 + 26.0) - 2.0),
					Vector2(gx1 + 28.0, terrain.get_height_at(gx1 + 28.0) + 10.0),
					Vector2(gx1 - 9.0, gy1 + 19.0),
				])

		var cracks: Array[PackedVector2Array] = []
		var crack_count := 3 + variant
		for ci in range(crack_count):
			var reach_l := g_rng.randf_range(50.0, 140.0 + float(variant) * 35.0)
			var cx_l := gx0 - reach_l
			var cy_l := terrain.get_height_at(cx_l)
			var n_l := normal_at(terrain, cx_l)
			cracks.append(PackedVector2Array([
				Vector2(cx_l, cy_l) + n_l * 2.0,
				Vector2(cx_l - g_rng.randf_range(12.0, 26.0), cy_l) + n_l * g_rng.randf_range(10.0, 18.0),
				Vector2(cx_l - g_rng.randf_range(28.0, 52.0), cy_l) + n_l * g_rng.randf_range(18.0, 32.0),
			]))
			var reach_r := g_rng.randf_range(36.0, 62.0 + float(variant) * 16.0)
			var y_off_r := 3.0 + float(ci) * 8.0
			cracks.append(PackedVector2Array([
				Vector2(gx1 + 6.0, gy1 + y_off_r),
				Vector2(gx1 + reach_r * 0.52, gy1 + y_off_r + g_rng.randf_range(5.0, 14.0)),
				Vector2(gx1 + reach_r, gy1 + y_off_r + g_rng.randf_range(2.0, 18.0)),
			]))

		# Buckled road crack seam near ramp inflection point (~ramp_x0 + 200px)
		var inflect_x := ramp_x0 + float(g.get("ramp_ease_px", 200.0))
		if inflect_x >= c_min and inflect_x <= c_max:
			var iy := terrain.get_height_at(inflect_x)
			var inf_n := normal_at(terrain, inflect_x)
			cracks.append(PackedVector2Array([
				Vector2(inflect_x - 16.0, iy) + inf_n * 2.0,
				Vector2(inflect_x, iy) + inf_n * 16.0,
				Vector2(inflect_x + 14.0, iy) + inf_n * 28.0,
			]))

		var rubble: Array[PackedVector2Array] = []
		var rub_count := 3 + variant * 2
		for ri in range(rub_count):
			var lx := gx0 - 20.0 - float(ri) * g_rng.randf_range(14.0, 22.0)
			var ly := terrain.get_height_at(lx)
			var rw_s := g_rng.randf_range(5.0, 8.5)
			rubble.append(PackedVector2Array([Vector2(lx - rw_s, ly + 1.0), Vector2(lx - rw_s * 0.4, ly - 5.0 - float(variant)), Vector2(lx + rw_s * 0.7, ly - 4.0), Vector2(lx + rw_s, ly + 1.0)]))
			var rx_r := gx1 + 16.0 + float(ri) * g_rng.randf_range(12.0, 19.0)
			var ry_r := terrain.get_height_at(rx_r)
			rubble.append(PackedVector2Array([Vector2(rx_r - rw_s, ry_r + 1.0), Vector2(rx_r - rw_s * 0.4, ry_r - 5.0 - float(variant)), Vector2(rx_r + rw_s * 0.7, ry_r - 4.0), Vector2(rx_r + rw_s, ry_r + 1.0)]))
		rc.storm_gap_walls.append({
			"left_wall": left_wall,
			"right_wall": right_wall,
			"left_top": left_top,
			"right_top": right_top,
			"scorch_l": scorch_l,
			"scorch_r": scorch_r,
			"scorch_col": asp_col.darkened(0.68) * Color(1.0, 1.0, 1.0, 0.78),
			"left_slab": left_slab,
			"right_slab": right_slab,
			"slab_col": asp_col.darkened(0.14),
			"prop_polys": prop_polys,
			"wall_col": wall_col,
			"top_col": top_col.lerp(asp_col, 0.35),
			"crack_col": Color(0.05, 0.05, 0.07, 0.94),
			"cracks": cracks,
			"rubble": rubble,
			"rubble_col": asp_col.darkened(0.25),
			"left_rim": PackedVector2Array([Vector2(gx0 - 52.0, terrain.get_height_at(gx0 - 52.0)), Vector2(gx0, gy0), Vector2(gx0 + 10.0, gy0 + 22.0)]),
			"right_rim": PackedVector2Array([Vector2(gx1 - 10.0, gy1 + 22.0), Vector2(gx1, gy1), Vector2(gx1 + 44.0, terrain.get_height_at(gx1 + 44.0))]),
			"rim_col": rim_col,
		})

	var terrain_pts: Array = terrain.get_meta("terrain_potholes", [])
	for pt_raw in terrain_pts:
		var pt: Dictionary = pt_raw
		if bool(pt.get("gap", false)):
			continue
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

		var is_storm := bool(pt.get("storm", false)) or String(pt.get("patch_style", "")) == "storm_crater"
		var pebbles: Array[PackedVector2Array] = []
		var xb1 := float(pt.get("x_bot_end", px_c + 70.0))
		var peb_count := 8 if is_storm else 5
		for pi in range(peb_count):
			var pu := (float(pi) + 0.5) / float(peb_count)
			var peb_from := x0 + 24.0 if is_storm else xb1 - 35.0
			var sx_p := lerpf(peb_from, x1 + 28.0, pu)
			var sy_p := terrain.get_height_at(sx_p)
			var rad := (4.8 if is_storm else 3.5) + fmod(absf(sin(sx_p * 0.13)), 1.0) * (4.0 if is_storm else 3.0)
			pebbles.append(PackedVector2Array([
				Vector2(sx_p - rad * 1.25, sy_p + 0.8),
				Vector2(sx_p - rad * 0.45, sy_p - rad * 0.85),
				Vector2(sx_p + rad * 0.55, sy_p - rad * 0.70),
				Vector2(sx_p + rad * 1.20, sy_p + 0.8),
			]))

		var storm_cracks: Array[PackedVector2Array] = []
		if is_storm:
			for ci in range(4):
				var frac := 0.14 + float(ci) * 0.22
				var cx_cr := lerpf(patch_x0, patch_x1, frac)
				var cy_cr := terrain.get_height_at(cx_cr)
				var n_cr := normal_at(terrain, cx_cr)
				var jag := -10.0 if ci % 2 == 0 else 10.0
				storm_cracks.append(PackedVector2Array([
					Vector2(cx_cr, cy_cr) + n_cr * 1.5,
					Vector2(cx_cr + jag, cy_cr) + n_cr * 11.0,
					Vector2(cx_cr + jag * 0.3, cy_cr) + n_cr * 22.0,
					Vector2(cx_cr + jag * 1.6, cy_cr) + n_cr * 32.0,
				]))

		var style: String = "storm_crater" if is_storm else String(pt.get("patch_style", "cracked_rim"))
		var style_cols := _pothole_style_colors(style)
		rc.pothole_patches.append({
			"bowl": bowl_poly,
			"rim": top_arc,
			"lip": lip_line,
			"pebbles": pebbles,
			"storm_cracks": storm_cracks,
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
		var ny := maxf(0.55, norms[i].y)
		var v_off := (asphalt_ws[i] + 2.5) / ny
		poly_verge.append(Vector2(pts[i].x, pts[i].y + v_off))
		col_verge.append(verge_cols_pts[i])
		verge_line.append(Vector2(pts[i].x, pts[i].y + v_off + 1.5))
	for i in range(n - 1, -1, -1):
		var ny := maxf(0.55, norms[i].y)
		var v_off := (asphalt_ws[i] + 2.5 + 12.0 + sin(pts[i].x * 0.015) * 3.5) / ny
		poly_verge.append(Vector2(pts[i].x, pts[i].y + v_off))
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
		var ny := maxf(0.55, norms[i].y)
		curb_poly.append(Vector2(pts[i].x, pts[i].y + 2.0 / ny))
		curb_cols.append(curb_cols_pts[i])
		asphalt_poly.append(pts[i])
		asphalt_cols.append(asphalt_cols_pts[i])
		sheen_poly.append(Vector2(pts[i].x, pts[i].y + 2.0 / ny))
		sheen_cols.append(sheen_cols_pts[i])
		edge_t_poly.append(Vector2(pts[i].x, pts[i].y + 0.6 / ny))
		edge_b_poly.append(Vector2(pts[i].x, pts[i].y + (asphalt_ws[i] - 2.2) / ny))
	for i in range(n - 1, -1, -1):
		var ny := maxf(0.55, norms[i].y)
		curb_poly.append(Vector2(pts[i].x, pts[i].y + curb_ws[i] / ny))
		curb_cols.append(curb_cols_pts[i])
		asphalt_poly.append(Vector2(pts[i].x, pts[i].y + asphalt_ws[i] / ny))
		asphalt_cols.append(asphalt_cols_pts[i])
		sheen_poly.append(Vector2(pts[i].x, pts[i].y + 6.5 / ny))
		sheen_cols.append(sheen_cols_pts[i])
		edge_t_poly.append(Vector2(pts[i].x, pts[i].y + 2.8 / ny))
		edge_b_poly.append(Vector2(pts[i].x, pts[i].y + (asphalt_ws[i] - 0.2) / ny))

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
		"storm_crater":
			return {"bowl": Color(0.05, 0.05, 0.07, 0.98), "rim": Color(0.95, 0.72, 0.25, 0.92), "lip": Color(0.75, 0.62, 0.42, 0.90), "peb": Color(0.38, 0.34, 0.30, 0.98)}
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

static func _is_foliage_tree_texture(tex: Texture2D, target_height: float) -> bool:
	if tex == null or target_height < 110.0:
		return false
	var p := tex.resource_path.to_lower()
	return ("tree_" in p) or ("palm" in p) or ("banyan" in p) or ("neem" in p) or ("babul" in p) or ("gulmohar" in p) or ("coconut" in p) or ("banana" in p) or ("acacia" in p)

static func add_sprite(parent: Node2D, tex: Texture2D, target_height: float, pos_x: float, road_y: float, z_idx: int) -> Sprite2D:
	if not tex or not is_instance_valid(parent):
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	var s := 1.0
	var th := float(tex.get_height())
	if th > 0.0:
		s = target_height / th
		spr.scale = Vector2(s, s)
	var vis_w := maxf(20.0, float(tex.get_width()) * s)
	var base_sink := 6.5 if (vis_w >= 85.0 or z_idx <= -3) else 3.5
	var sh_w := clampf(vis_w * 0.86, 24.0, 210.0)
	var sh_h := clampf(vis_w * 0.16, 6.5, 22.0)
	var sh_alpha := 0.36 if target_height <= 125.0 else 0.32
	ShadowHelper.attach_shadow(parent, Vector2(pos_x + 4.0, road_y + 2.0), sh_w, sh_h, sh_alpha, z_idx, false, false)
	spr.centered = true
	spr.position = Vector2(pos_x, road_y + base_sink - (target_height * 0.5))
	spr.z_index = z_idx

	if _is_foliage_tree_texture(tex, target_height):
		spr.material = ShadowHelper.get_shared_foliage_wind_material()
		# 2.5D rear depth canopy crown (shifted slightly away from upper-left sun for rich foliage volume)
		var rear_canopy := Sprite2D.new()
		rear_canopy.name = "DepthCanopyRear"
		rear_canopy.texture = tex
		rear_canopy.centered = true
		rear_canopy.flip_h = true
		rear_canopy.scale = Vector2(1.06, 0.94)
		rear_canopy.position = Vector2(10.0 / maxf(0.1, s), 6.0 / maxf(0.1, s))
		rear_canopy.modulate = Color(0.54, 0.61, 0.66, 0.78)
		rear_canopy.show_behind_parent = true
		rear_canopy.material = ShadowHelper.get_shared_foliage_wind_material()
		spr.add_child(rear_canopy)
	elif target_height <= 125.0:
		spr.material = ShadowHelper.get_shared_prop_depth_material()
	parent.add_child(spr)
	return spr

## Spawns foreground grass/rock tufts along the lower verge (+21px) outside bridges and pothole bowls.
static func spawn_foreground_verge(
	_terrain: IndianRoadTerrainV2,
	_get_prop_chunk: Callable,
	_textures: Array[Texture2D],
	_seed_val: int,
	_start_x: float = 340.0,
	_step_range: Vector2 = Vector2(460.0, 780.0),
	_height_range: Vector2 = Vector2(36.0, 50.0),
	_bridge_min_x: float = 0.0,
	_bridge_max_x: float = -1.0
) -> void:
	# Disabled: roadside foreground lumps placed at z=2 sat directly on top of the road asphalt,
	# resembling small green rock-like obstacles and repeating opaque cutouts across maps.
	return
