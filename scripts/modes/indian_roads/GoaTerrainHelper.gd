class_name GoaTerrainHelper
extends RefCounted

## GoaTerrainHelper: Zero-seam spatial-chunked Goa road renderer,
## calm-pad scenic planning, and playable Mollem Forest Stone Bridge.

const BRIDGE_START_X := 74800.0
const BRIDGE_END_X := 78200.0

const Renderer = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
const SignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const GoaObstacleDirectorScript = preload("res://scripts/modes/indian_roads/GoaObstacleDirector.gd")

class GoaBridgeCanvas:
	extends Node2D
	var terrain_ref: IndianRoadTerrainV2 = null

	func _draw() -> void:
		if not is_instance_valid(terrain_ref):
			return
		var t := terrain_ref
		var bottom_y := t.base_y + t.bottom_depth + 420.0
		var stream_y := t.base_y + 22.0
		var water_l := BRIDGE_START_X - 180.0
		var water_r := BRIDGE_END_X + 180.0

		# 1. Realistic Mollem Rainforest River Gorge (multi-depth emerald water gradient + reflections)
		var w_surf := Color(0.14, 0.52, 0.58, 1.0)
		var w_mid := Color(0.08, 0.32, 0.39, 1.0)
		var w_deep := Color(0.03, 0.13, 0.18, 1.0)
		draw_polygon(
			PackedVector2Array([
				Vector2(water_l, stream_y), Vector2(water_r, stream_y),
				Vector2(water_r, stream_y + 145.0), Vector2(water_l, stream_y + 145.0),
			]),
			PackedColorArray([w_surf, w_surf, w_mid, w_mid])
		)
		draw_polygon(
			PackedVector2Array([
				Vector2(water_l, stream_y + 144.0), Vector2(water_r, stream_y + 144.0),
				Vector2(water_r, bottom_y), Vector2(water_l, bottom_y),
			]),
			PackedColorArray([w_mid, w_mid, w_deep, w_deep])
		)
		# Sunlight caustic bands near water surface
		for bi in range(3):
			var by0 := stream_y + 3.0 + float(bi) * 14.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(water_l, by0), Vector2(water_r, by0),
				Vector2(water_r, by0 + 5.0), Vector2(water_l, by0 + 5.0),
			]), Color(0.68, 0.90, 0.88, 0.18 - float(bi) * 0.04))

		# 2. Tapered Laterite & Basalt Wing-Wall Abutments framing both riverbanks seamlessly
		for ab_side: float in [-1.0, 1.0]:
			var ab_x := BRIDGE_START_X + 35.0 if ab_side < 0.0 else BRIDGE_END_X - 35.0
			var ab_y := t.get_height_at(ab_x) + 12.0
			var out_x := ab_x + ab_side * 220.0
			draw_polygon(
				PackedVector2Array([
					Vector2(out_x, t.get_height_at(clampf(out_x, 0.0, t.total_length_px)) + 10.0),
					Vector2(ab_x, ab_y),
					Vector2(ab_x - ab_side * 85.0, bottom_y),
					Vector2(out_x, bottom_y),
				]),
				PackedColorArray([
					Color(0.42, 0.25, 0.17, 1.0),
					Color(0.54, 0.32, 0.22, 1.0),
					Color(0.18, 0.12, 0.10, 1.0),
					Color(0.20, 0.13, 0.10, 1.0),
				])
			)
			for b_i in range(4):
				var bx := ab_x - ab_side * float(b_i * 42)
				var by := stream_y + 5.0 + float(b_i) * 7.0
				var rx := 20.0 - float(b_i) * 2.5
				var ry := rx * 0.60
				draw_colored_polygon(PackedVector2Array([
					Vector2(bx - rx, by + 2.0), Vector2(bx - rx * 0.70, by - ry * 0.76),
					Vector2(bx - rx * 0.10, by - ry), Vector2(bx + rx * 0.68, by - ry * 0.66),
					Vector2(bx + rx, by + 2.0),
				]), Color(0.32, 0.25, 0.20, 0.94))
				draw_colored_polygon(PackedVector2Array([
					Vector2(bx - rx * 0.64, by - ry * 0.72), Vector2(bx - rx * 0.10, by - ry),
					Vector2(bx + rx * 0.34, by - ry * 0.50), Vector2(bx - rx * 0.20, by - ry * 0.22),
				]), Color(0.30, 0.45, 0.26, 0.88))

		# 3. 3D-Beveled Goan Red-Laterite Masonry Piers + Submerged Footings + Water Reflections
		var pier_xs: Array[float] = [BRIDGE_START_X + 360.0, BRIDGE_START_X + 1180.0, BRIDGE_START_X + 2040.0, BRIDGE_END_X - 360.0]
		for px in pier_xs:
			var py := t.get_height_at(px) + 18.0
			# Submerged reflection / underwater column down to bed
			draw_polygon(
				PackedVector2Array([
					Vector2(px - 42.0, stream_y), Vector2(px + 42.0, stream_y),
					Vector2(px + 52.0, bottom_y), Vector2(px - 52.0, bottom_y),
				]),
				PackedColorArray([
					Color(0.24, 0.20, 0.18, 0.90), Color(0.16, 0.15, 0.15, 0.90),
					Color(0.04, 0.08, 0.11, 0.96), Color(0.05, 0.09, 0.12, 0.96),
				])
			)
			# Above-water shaded laterite stone pier (lit left face + shadowed right face)
			draw_colored_polygon(PackedVector2Array([
				Vector2(px - 36.0, py), Vector2(px + 4.0, py),
				Vector2(px + 4.0, stream_y + 4.0), Vector2(px - 42.0, stream_y + 4.0),
			]), Color(0.64, 0.37, 0.25, 1.0))
			draw_colored_polygon(PackedVector2Array([
				Vector2(px + 4.0, py), Vector2(px + 36.0, py),
				Vector2(px + 42.0, stream_y + 4.0), Vector2(px + 4.0, stream_y + 4.0),
			]), Color(0.42, 0.23, 0.16, 1.0))
			# Horizontal stone mortar joint bands + concrete pier bearing cap
			var my := py + 28.0
			while my < stream_y - 12.0:
				draw_line(Vector2(px - 38.0, my), Vector2(px + 38.0, my), Color(0.28, 0.16, 0.12, 0.55), 1.6)
				my += 22.0
			draw_rect(Rect2(px - 44.0, py - 2.0, 88.0, 10.0), Color(0.74, 0.72, 0.67, 1.0))
			draw_rect(Rect2(px - 44.0, stream_y - 10.0, 88.0, 12.0), Color(0.22, 0.36, 0.22, 0.78))
			draw_rect(Rect2(px - 48.0, stream_y - 3.0, 96.0, 6.0), Color(0.82, 0.96, 0.98, 0.68))

		# Rippling stream glints across water
		for wx in range(int(water_l) + 90, int(water_r) - 90, 190):
			var wob := cos(float(wx) * 0.022) * 3.5
			draw_line(Vector2(float(wx), stream_y + 9.0 + wob), Vector2(float(wx) + 75.0, stream_y + 9.0 + wob), Color(0.82, 0.96, 1.0, 0.52), 2.0, true)

		# 4. Structural Steel Plate-Girder & Cross-Bracing Truss Under-Deck (no flat brown strip!)
		var deck_top := PackedVector2Array()
		var deck_bot := PackedVector2Array()
		var bx := BRIDGE_START_X - 20.0
		while bx <= BRIDGE_END_X + 20.0:
			var by := t.get_height_at(bx)
			deck_top.append(Vector2(bx, by + 13.0))
			deck_bot.append(Vector2(bx, by + 31.0))
			bx += 80.0
		if deck_top.size() >= 2:
			for gi in range(deck_top.size() - 1):
				var p0 := deck_top[gi]
				var p1 := deck_top[gi + 1]
				var b0 := deck_bot[gi]
				var b1 := deck_bot[gi + 1]
				draw_colored_polygon(PackedVector2Array([p0, p1, b1, b0]), Color(0.24, 0.27, 0.31, 0.95))
				draw_line(p0, b1, Color(0.36, 0.41, 0.46, 0.85), 1.8)
				draw_line(b0, p1, Color(0.36, 0.41, 0.46, 0.85), 1.8)
				draw_line(p0, b0, Color(0.52, 0.57, 0.62, 0.95), 2.4)
			draw_polyline(deck_top, Color(0.68, 0.72, 0.76, 1.0), 3.0, true)
			draw_polyline(deck_bot, Color(0.16, 0.19, 0.22, 1.0), 3.0, true)

		# 5. Laterite Entrance Pilasters + Tubular Steel Highway Crash Railings
		var rail_top := PackedVector2Array()
		var rail_mid := PackedVector2Array()
		var post_x := BRIDGE_START_X + 40.0
		while post_x <= BRIDGE_END_X - 40.0:
			var py_p := t.get_height_at(post_x)
			rail_top.append(Vector2(post_x, py_p - 23.0))
			rail_mid.append(Vector2(post_x, py_p - 11.0))
			var is_end := absf(post_x - BRIDGE_START_X) < 120.0 or absf(post_x - BRIDGE_END_X) < 120.0
			if is_end:
				draw_rect(Rect2(post_x - 8.0, py_p - 30.0, 16.0, 30.0), Color(0.60, 0.34, 0.22, 1.0))
				draw_rect(Rect2(post_x - 10.0, py_p - 34.0, 20.0, 5.0), Color(0.84, 0.78, 0.66, 1.0))
			else:
				draw_rect(Rect2(post_x - 3.0, py_p - 25.0, 6.0, 25.0), Color(0.62, 0.66, 0.70, 1.0))
			post_x += 180.0
		if rail_top.size() >= 2:
			draw_polyline(rail_top, Color(0.82, 0.85, 0.88, 0.95), 4.0, true)
			draw_polyline(rail_mid, Color(0.62, 0.66, 0.70, 0.90), 3.0, true)

		# Asphalt bridge deck seam-matched to adjacent road chunks
		var bridge_pts := PackedVector2Array()
		var rx := BRIDGE_START_X
		while rx <= BRIDGE_END_X + 0.5:
			bridge_pts.append(Vector2(rx, t.get_height_at(rx)))
			rx += 20.0
		if bridge_pts.size() >= 2:
			var r_dict := Renderer.build_ribbon_dict(t, "goa", bridge_pts, PackedVector2Array(), {})
			draw_polygon(r_dict["curb_poly"], r_dict["curb_cols"])
			draw_polygon(r_dict["asphalt_poly"], r_dict["asphalt_cols"])
			draw_polygon(r_dict["sheen_poly"], r_dict["sheen_cols"])
			draw_colored_polygon(r_dict["edge_t_poly"], Color(0.95, 0.94, 0.90, 0.88))
			draw_colored_polygon(r_dict["edge_b_poly"], Color(0.92, 0.90, 0.86, 0.78))
			var d_quads: Array = r_dict["dash_quads"]
			var d_cols: Array = r_dict["dash_cols"]
			for di in range(d_quads.size()):
				draw_colored_polygon(d_quads[di], d_cols[di])

static func plan_scenery_slots(
	terrain: IndianRoadTerrainV2,
	landmark_x_positions: Array[float],
	sections: Array[Dictionary],
	warnings: Array[Dictionary],
	obs_layout: Array[Dictionary]
) -> Array[Dictionary]:
	var tex := _load_goa_textures()
	var houses: Array[Texture2D] = tex["houses"]
	var palms: Array[Texture2D] = tex["palms"]
	var inland_trees: Array[Texture2D] = tex["inland_trees"]
	var shrubs: Array[Texture2D] = tex["shrubs"]
	var coastal_props: Array[Texture2D] = tex["coastal_props"]
	var heritage_props: Array[Texture2D] = tex["heritage_props"]
	var forest_props: Array[Texture2D] = tex["forest_props"]
	var st := {"last_house": -1, "last_palm": -1, "last_tree": -1}

	var slot_builder := func(cursor: float, win_end: float, is_slot_clear: Callable, rng: RandomNumberGenerator) -> Dictionary:
		var slots: Array[Dictionary] = []
		var pads: Array[Dictionary] = []
		var dist_m := cursor * 0.01
		var roll := rng.randf()
		var adv := 720.0

		if dist_m < 310.0:
			if roll < 0.26 and not houses.is_empty():
				st["last_house"] = Renderer.pick_non_repeat(rng, houses.size(), int(st["last_house"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": houses[int(st["last_house"])], "h": rng.randf_range(155.0, 190.0), "z": -3, "flip_h": rng.randf() < 0.4})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				if not palms.is_empty():
					st["last_palm"] = Renderer.pick_non_repeat(rng, palms.size(), int(st["last_palm"]))
					var px := cursor + 150.0
					if px <= win_end + 120.0 and is_slot_clear.call(px, 900.0):
						slots.append({"x": snappedf(px, 1.0), "tex": palms[int(st["last_palm"])], "h": rng.randf_range(210.0, 260.0), "z": -2})
						pads.append({"x": snappedf(px, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(900.0, 1250.0)
			elif roll < 0.70 and not palms.is_empty():
				st["last_palm"] = Renderer.pick_non_repeat(rng, palms.size(), int(st["last_palm"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": palms[int(st["last_palm"])], "h": rng.randf_range(210.0, 275.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				if rng.randf() < 0.50 and not shrubs.is_empty():
					var sx := cursor + 85.0
					if sx <= win_end + 100.0 and is_slot_clear.call(sx, 850.0):
						slots.append({"x": snappedf(sx, 1.0), "tex": shrubs[0], "h": rng.randf_range(62.0, 82.0), "z": -1})
						pads.append({"x": snappedf(sx, 1.0), "flat_half": 85.0, "ease": 70.0})
				adv = rng.randf_range(640.0, 960.0)
			elif not coastal_props.is_empty():
				var cp_tex: Texture2D = coastal_props[rng.randi() % coastal_props.size()]
				var cp_h := 115.0 if "shack" in cp_tex.resource_path else 72.0
				slots.append({"x": snappedf(cursor, 1.0), "tex": cp_tex, "h": cp_h, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(680.0, 980.0)
		elif dist_m < 620.0:
			if roll < 0.36 and not houses.is_empty():
				st["last_house"] = Renderer.pick_non_repeat(rng, houses.size(), int(st["last_house"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": houses[int(st["last_house"])], "h": rng.randf_range(160.0, 200.0), "z": -3, "flip_h": rng.randf() < 0.45})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				if not shrubs.is_empty() and rng.randf() < 0.60:
					var sh_x := cursor - 115.0
					if is_slot_clear.call(sh_x, 850.0):
						slots.append({"x": snappedf(sh_x, 1.0), "tex": shrubs[0], "h": rng.randf_range(60.0, 78.0), "z": -1})
						pads.append({"x": snappedf(sh_x, 1.0), "flat_half": 85.0, "ease": 70.0})
				adv = rng.randf_range(850.0, 1180.0)
			elif roll < 0.74 and not inland_trees.is_empty():
				st["last_tree"] = Renderer.pick_non_repeat(rng, inland_trees.size(), int(st["last_tree"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": inland_trees[int(st["last_tree"])], "h": rng.randf_range(185.0, 235.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(680.0, 980.0)
			elif not heritage_props.is_empty():
				var hp_tex: Texture2D = heritage_props[rng.randi() % heritage_props.size()]
				var hp_h := 105.0 if "bakery" in hp_tex.resource_path else 56.0
				slots.append({"x": snappedf(cursor, 1.0), "tex": hp_tex, "h": hp_h, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 110.0, "ease": 85.0})
				adv = rng.randf_range(680.0, 960.0)
		elif dist_m < 900.0:
			if roll < 0.62 and not inland_trees.is_empty():
				st["last_tree"] = Renderer.pick_non_repeat(rng, inland_trees.size(), int(st["last_tree"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": inland_trees[int(st["last_tree"])], "h": rng.randf_range(195.0, 255.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(620.0, 920.0)
			elif roll < 0.85 and not shrubs.is_empty():
				slots.append({"x": snappedf(cursor, 1.0), "tex": shrubs[0], "h": rng.randf_range(68.0, 92.0), "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(540.0, 820.0)
			elif not forest_props.is_empty():
				var fp_tex: Texture2D = forest_props[rng.randi() % forest_props.size()]
				slots.append({"x": snappedf(cursor, 1.0), "tex": fp_tex, "h": rng.randf_range(60.0, 82.0), "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(580.0, 860.0)
		else:
			if roll < 0.56 and not palms.is_empty():
				st["last_palm"] = Renderer.pick_non_repeat(rng, palms.size(), int(st["last_palm"]))
				var p_h := rng.randf_range(215.0, 285.0)
				slots.append({"x": snappedf(cursor, 1.0), "tex": palms[int(st["last_palm"])], "h": p_h, "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(660.0, 960.0)
			elif roll < 0.84 and not coastal_props.is_empty():
				var cp2_tex: Texture2D = coastal_props[rng.randi() % coastal_props.size()]
				var cp2_h := 118.0 if "shack" in cp2_tex.resource_path else 76.0
				slots.append({"x": snappedf(cursor, 1.0), "tex": cp2_tex, "h": cp2_h, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(680.0, 960.0)
			elif not houses.is_empty():
				st["last_house"] = Renderer.pick_non_repeat(rng, houses.size(), int(st["last_house"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": houses[int(st["last_house"])], "h": rng.randf_range(150.0, 180.0), "z": -3})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				adv = rng.randf_range(820.0, 1120.0)

		return {"slots": slots, "pads": pads, "advance": adv}

	var pads_out := Renderer.plan_scenery_slots(
		terrain, BRIDGE_START_X, BRIDGE_END_X, landmark_x_positions, sections, warnings, obs_layout,
		20261127, "_goa_scenery_slots", slot_builder, {"end_margin_px": 1700.0}
	)
	for info_x: float in [45500.0, 102000.0]:
		pads_out.append({"x": info_x, "flat_half": 130.0, "ease": 200.0})
	return pads_out

static func spawn_goa_scenery(terrain: IndianRoadTerrainV2, landmark_x_positions: Array[float]) -> void:
	var ctx := Renderer.spawn_chunked_world(
		terrain, "goa", "goa", landmark_x_positions, BRIDGE_START_X, BRIDGE_END_X,
		{
			"prop_chunk_prefix": "GoaPropChunk",
			"rock_step": 300.0,
			"stone_dark_col": Color(0.38, 0.19, 0.12, 0.90),
			"stone_light_col": Color(0.56, 0.30, 0.19, 0.75),
		}
	)
	if ctx.is_empty():
		return
	var get_prop_chunk: Callable = ctx["get_prop_chunk"]

	var bridge_canvas := GoaBridgeCanvas.new()
	bridge_canvas.name = "GoaMollemBridgeCanvas"
	bridge_canvas.terrain_ref = terrain
	terrain.road_canvas.add_child(bridge_canvas)
	terrain.set_meta("_goa_bridge_canvas", bridge_canvas)

	# Fallback obstacle generation only when unified layout is absent
	if not terrain.has_meta("indian_obstacle_layout"):
		var obs_layout: Array = terrain.get_meta("goa_obstacle_layout", [])
		if obs_layout.is_empty():
			var wp_xs: Array[float] = []
			if terrain.active_route != null:
				for wp in terrain.active_route.waypoints:
					wp_xs.append(wp.distance_m * 100.0)
			var run_seed: int = GoaObstacleDirectorScript.consume_run_seed()
			obs_layout = GoaObstacleDirectorScript.generate_layout(terrain.total_length_px, landmark_x_positions, wp_xs, run_seed)
			terrain.set_meta("goa_obstacle_seed", run_seed)
			terrain.set_meta("goa_obstacle_layout", obs_layout)
		var typed_layout: Array[Dictionary] = []
		for item in obs_layout:
			if item is Dictionary:
				typed_layout.append(item)
		GoaObstacleDirectorScript.spawn_obstacles(terrain, typed_layout, get_prop_chunk, landmark_x_positions)

	var is_clear := func(check_x: float, min_gap: float = 800.0) -> bool:
		if check_x >= BRIDGE_START_X - 450.0 and check_x <= BRIDGE_END_X + 450.0:
			return false
		for lx in landmark_x_positions:
			if absf(check_x - lx) < min_gap:
				return false
		if terrain.active_route != null:
			for wp in terrain.active_route.waypoints:
				if absf(check_x - wp.distance_m * 100.0) < min_gap:
					return false
		return true

	# State-authentic Highway Information boards
	var info_signs := [
		{"x": 45500.0, "title": "FUEL & REST AREA", "sub": "PANAJI HIGHWAY SERVICES", "badge": "INFO", "dist": "2 KM"},
		{"x": 102000.0, "title": "SCENIC VIEWPOINT", "sub": "PALOLEM CRESCENT BAY", "badge": "INFO", "dist": "1 KM"},
	]
	for isign in info_signs:
		var ix: float = float(isign["x"])
		if is_clear.call(ix, 800.0):
			var ib := SignBoardScript.new()
			ib.configure(SignBoardScript.SignType.INFO, isign["title"], isign["sub"], isign["badge"], isign["dist"], SignBoardScript.WarningKind.SPEED_BREAKER, false, -108.0, 0.0)
			ib.position = Vector2(ix, terrain.get_height_at(ix))
			get_prop_chunk.call(ix).add_child(ib)

	var fg_verge := Renderer.load_list([
		"res://assets/indian_locations/goa/v3/foreground/fg_grass_ferns_2.png",
		"res://assets/indian_locations/goa/v3/foreground/fg_coastal_rocks_3.png",
	])
	Renderer.spawn_foreground_verge(terrain, get_prop_chunk, fg_verge, 20261127, 320.0, Vector2(440.0, 760.0), Vector2(38.0, 52.0), BRIDGE_START_X, BRIDGE_END_X)
	update_visible_chunks(terrain, 0.0)

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	Renderer.finalize_pickup_chunks(terrain, "goa")

static func update_visible_chunks(terrain: IndianRoadTerrainV2, cam_x: float) -> void:
	Renderer.update_visible_chunks(terrain, cam_x, "goa", "_goa_bridge_canvas", BRIDGE_START_X, BRIDGE_END_X)

static func draw_goa_world(_terrain: IndianRoadTerrainV2) -> void:
	pass

static func _load_goa_textures() -> Dictionary:
	return {
		"houses": Renderer.load_list([
			"res://assets/backgrounds/goa/props/prop_goa_portuguese_villa.png",
			"res://assets/indian_locations/goa/v3/props/house_portuguese_ochre.png",
			"res://assets/indian_locations/goa/v3/props/house_portuguese_cobalt.png",
			"res://assets/indian_locations/goa/v3/props/house_portuguese_coral.png",
			"res://assets/indian_locations/goa/v3/props/house_laterite_heritage.png",
		]),
		"palms": Renderer.load_list([
			"res://assets/backgrounds/kerala/props/tree_coconut_palm.png",
			"res://assets/indian_locations/goa/v3/props/tree_coconut_lean_right.png",
			"res://assets/indian_locations/goa/v3/props/tree_coconut_lean_left.png",
			"res://assets/indian_locations/goa/v3/props/tree_coconut_double.png",
		]),
		"inland_trees": Renderer.load_list([
			"res://assets/indian_locations/goa/v3/props/tree_banyan_rain.png",
			"res://assets/indian_locations/goa/v3/props/tree_cashew_gulmohar.png",
		]),
		"shrubs": Renderer.load_list([
			"res://assets/indian_locations/goa/v3/foreground/fg_grass_ferns_2.png",
			"res://assets/indian_locations/goa/v3/props/prop_coastal_cliff_rock.png",
		]),
		"coastal_props": Renderer.load_list([
			"res://assets/indian_locations/goa/v3/props/prop_beach_shack.png",
			"res://assets/indian_locations/goa/v3/props/prop_fishing_boat.png",
			"res://assets/indian_locations/goa/v3/props/prop_coastal_cliff_rock.png",
		]),
		"heritage_props": Renderer.load_list([
			"res://assets/indian_locations/goa/v3/props/prop_pao_bakery.png",
			"res://assets/indian_locations/goa/v3/props/prop_stone_culvert.png",
		]),
		"forest_props": Renderer.load_list([
			"res://assets/indian_locations/goa/v3/props/prop_coastal_cliff_rock.png",
			"res://assets/indian_locations/goa/v3/props/prop_stone_culvert.png",
		]),
	}
