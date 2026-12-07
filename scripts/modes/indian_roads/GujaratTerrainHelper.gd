class_name GujaratTerrainHelper
extends RefCounted

## GujaratTerrainHelper: Spatial-chunked road/stratified-soil renderer and 5-zone illustrated
## roadside props for Gujarat (Ahmedabad -> Saurashtra -> Semi-Arid -> Little Rann -> Great Rann).

const CHUNK_WIDTH := 4000.0
const MIN_WORLD_X := -1200.0


class GujaratRoadChunk:
	extends Node2D
	var poly_deep: PackedVector2Array
	var poly_mid: PackedVector2Array
	var poly_top: PackedVector2Array
	var top_col: Color
	var mid_col: Color
	var deep_col: Color
	var poly_verge: PackedVector2Array
	var verge_col: Color
	var verge_line_col: Color
	var verge_top_line: PackedVector2Array
	var curb_pts: PackedVector2Array
	var asphalt_pts: PackedVector2Array
	var sheen_pts: PackedVector2Array
	var edge_top_pts: PackedVector2Array
	var edge_bot_pts: PackedVector2Array
	var dash_segments: PackedVector2Array
	var rain_sheen_segments: PackedVector2Array
	var stones_dark: Array[PackedVector2Array] = []
	var stones_light: Array[PackedVector2Array] = []
	var potholes: PackedVector2Array = []
	var speed_breakers: Array[float] = []
	var terrain_ref: IndianRoadTerrainV2 = null

	func _draw() -> void:
		if poly_deep.size() >= 3:
			draw_colored_polygon(poly_deep, deep_col)
		if poly_mid.size() >= 3:
			draw_colored_polygon(poly_mid, mid_col)
		if poly_top.size() >= 3:
			draw_colored_polygon(poly_top, top_col)

		for i in range(stones_dark.size()):
			draw_colored_polygon(stones_dark[i], deep_col.darkened(0.12))
			draw_colored_polygon(stones_light[i], top_col.lightened(0.10))

		if poly_verge.size() >= 3:
			draw_colored_polygon(poly_verge, verge_col)
		if verge_top_line.size() >= 2:
			draw_polyline(verge_top_line, verge_line_col, 3.0, true)

		if curb_pts.size() >= 2 and terrain_ref:
			draw_polyline(curb_pts, terrain_ref.gravel_color, 26.0, true)
		if asphalt_pts.size() >= 2 and terrain_ref:
			draw_polyline(asphalt_pts, terrain_ref.road_surface_color, 20.0, true)
		if sheen_pts.size() >= 2 and terrain_ref:
			draw_polyline(sheen_pts, terrain_ref.road_surface_color.lightened(0.08), 5.0, true)
		if rain_sheen_segments.size() >= 2:
			draw_multiline(rain_sheen_segments, Color(0.76, 0.87, 0.98, 0.28), 4.5, true)

		if edge_top_pts.size() >= 2 and terrain_ref:
			draw_polyline(edge_top_pts, terrain_ref.edge_line_color, 2.4, true)
		if edge_bot_pts.size() >= 2 and terrain_ref:
			draw_polyline(edge_bot_pts, terrain_ref.edge_line_color, 2.0, true)
		if dash_segments.size() >= 2 and terrain_ref:
			draw_multiline(dash_segments, terrain_ref.stripe_color, 2.8, true)

		for pt in potholes:
			draw_circle(pt + Vector2(0.0, 8.0), 12.0, Color(0.11, 0.11, 0.12, 1.0))
			draw_arc(pt + Vector2(0.0, 8.0), 12.0, 0.0, TAU, 10, Color(0.55, 0.54, 0.50, 0.65), 1.5)

		if terrain_ref:
			for sb_x in speed_breakers:
				for off: float in [-16.0, -8.0, 0.0, 8.0, 16.0]:
					var px := sb_x + off
					var py := terrain_ref.get_height_at(px)
					draw_line(Vector2(px, py + 1.0), Vector2(px, py + 19.0), Color(1.0, 0.84, 0.18, 0.95), 3.0)


static func spawn_gujarat_scenery(terrain: IndianRoadTerrainV2, landmark_x_positions: Array[float]) -> void:
	var props_container: Node2D = terrain.props_container
	if not is_instance_valid(props_container):
		return

	if is_instance_valid(terrain.road_canvas):
		for rc in terrain.road_canvas.get_children():
			rc.queue_free()

	var total_span := terrain.total_length_px + 1200.0 - MIN_WORLD_X
	var num_chunks := maxi(1, int(ceilf(total_span / CHUNK_WIDTH)))
	var road_chunks: Array[GujaratRoadChunk] = []
	var prop_chunks: Array[Node2D] = []
	road_chunks.resize(num_chunks)
	prop_chunks.resize(num_chunks)

	for i in range(num_chunks):
		var c_min := MIN_WORLD_X + float(i) * CHUNK_WIDTH
		var c_max := c_min + CHUNK_WIDTH
		var rc := _build_road_chunk(terrain, c_min, c_max)
		if is_instance_valid(terrain.road_canvas):
			terrain.road_canvas.add_child(rc)
		road_chunks[i] = rc

		var pc := Node2D.new()
		pc.name = "GujaratPropChunk_%d" % i
		props_container.add_child(pc)
		prop_chunks[i] = pc

	terrain.set_meta("_gujarat_road_chunks", road_chunks)
	terrain.set_meta("_gujarat_prop_chunks", prop_chunks)
	terrain.set_meta("_gujarat_last_chunk", -999)

	var get_prop_chunk := func(pos_x: float) -> Node2D:
		var idx := clampi(int(floorf((pos_x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, num_chunks - 1)
		return prop_chunks[idx]

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261124

	# High-detail illustrated Gujarat roadside assets (zero placeholder geometric shapes)
	var p_pol := _load_tex("res://assets/backgrounds/gujarat/props/house_ahmedabad_pol.png")
	var p_dhaba := _load_tex("res://assets/backgrounds/gujarat/props/shop_dhaba.png")
	var p_neem := _load_tex("res://assets/backgrounds/gujarat/props/tree_neem.png")
	var p_cottage := _load_tex("res://assets/backgrounds/gujarat/props/house_saurashtra_cottage.png")
	var p_babul := _load_tex("res://assets/backgrounds/gujarat/props/tree_babul_acacia.png")
	var p_scrub := _load_tex("res://assets/backgrounds/gujarat/props/bush_thorny_scrub.png")
	var p_flam := _load_tex("res://assets/backgrounds/gujarat/props/prop_flamingos_group.png")
	var p_bhunga := _load_tex("res://assets/backgrounds/gujarat/props/house_bhunga.png")
	var p_salt := _load_tex("res://assets/backgrounds/gujarat/props/prop_salt_mound.png")

	var is_clear := func(check_x: float, min_gap: float = 1150.0) -> bool:
		for lx in landmark_x_positions:
			if absf(check_x - lx) < min_gap:
				return false
		if terrain.active_route != null:
			for wp in terrain.active_route.waypoints:
				if absf(check_x - wp.distance_m * 100.0) < 1300.0:
					return false
		return true

	var current_x := 680.0
	while current_x < terrain.total_length_px - 650.0:
		if not is_clear.call(current_x):
			current_x += 750.0
			continue

		var dist_m := current_x * 0.01
		var y := terrain.get_height_at(current_x)
		var roll := rng.randf()
		var chunk: Node2D = get_prop_chunk.call(current_x) as Node2D
		var flip := rng.randf() < 0.5

		if dist_m < 220.0:
			# Zone 1: Ahmedabad City Outskirts (denser early, gradually tapering out)
			if roll < 0.34 and p_pol != null:
				_add_sprite(chunk, p_pol, rng.randf_range(130.0, 160.0), current_x, y, -3, flip)
				current_x += rng.randf_range(920.0, 1280.0)
			elif roll < 0.62 and p_dhaba != null:
				_add_sprite(chunk, p_dhaba, rng.randf_range(96.0, 114.0), current_x, y, -2, flip)
				current_x += rng.randf_range(840.0, 1180.0)
			else:
				if p_neem != null:
					_add_sprite(chunk, p_neem, rng.randf_range(165.0, 205.0), current_x, y, -2, flip)
				current_x += rng.randf_range(760.0, 1100.0)

		elif dist_m < 480.0:
			# Zone 2: Saurashtra Agricultural Countryside
			if roll < 0.28 and p_cottage != null:
				_add_sprite(chunk, p_cottage, rng.randf_range(110.0, 138.0), current_x, y, -3, flip)
				current_x += rng.randf_range(980.0, 1360.0)
			elif roll < 0.48 and p_dhaba != null:
				_add_sprite(chunk, p_dhaba, 98.0, current_x, y, -2, flip)
				current_x += rng.randf_range(920.0, 1260.0)
			elif roll < 0.78 and p_neem != null:
				_add_sprite(chunk, p_neem, rng.randf_range(155.0, 195.0), current_x, y, -2, flip)
				current_x += rng.randf_range(820.0, 1180.0)
			else:
				if p_babul != null:
					_add_sprite(chunk, p_babul, rng.randf_range(135.0, 170.0), current_x, y, -2, flip)
				current_x += rng.randf_range(860.0, 1220.0)

		elif dist_m < 760.0:
			# Zone 3: Semi-Arid Gujarat Plains (rocky earth, babul acacia, thorny scrub)
			if roll < 0.48 and p_babul != null:
				_add_sprite(chunk, p_babul, rng.randf_range(125.0, 165.0), current_x, y, -2, flip)
				current_x += rng.randf_range(940.0, 1320.0)
			elif roll < 0.80 and p_scrub != null:
				_add_sprite(chunk, p_scrub, rng.randf_range(68.0, 96.0), current_x, y, -2, flip)
				current_x += rng.randf_range(860.0, 1240.0)
			else:
				if p_dhaba != null:
					_add_sprite(chunk, p_dhaba, 95.0, current_x, y, -2, flip)
				current_x += rng.randf_range(1080.0, 1450.0)

		elif dist_m < 940.0:
			# Zone 4: Little Rann Approach (wetland flamingos, sparse salt scrub)
			if roll < 0.45 and p_flam != null:
				_add_sprite(chunk, p_flam, rng.randf_range(88.0, 110.0), current_x, y, -3, flip)
				current_x += rng.randf_range(1100.0, 1480.0)
			elif roll < 0.80 and p_scrub != null:
				_add_sprite(chunk, p_scrub, rng.randf_range(60.0, 82.0), current_x, y, -2, flip)
				current_x += rng.randf_range(960.0, 1340.0)
			else:
				if p_salt != null:
					_add_sprite(chunk, p_salt, rng.randf_range(58.0, 74.0), current_x, y, -2, flip)
				current_x += rng.randf_range(980.0, 1320.0)

		else:
			# Zone 5: Great Rann of Kutch (salt crystals, circular Bhungas, flamingo wetlands)
			if roll < 0.36 and p_bhunga != null:
				_add_sprite(chunk, p_bhunga, rng.randf_range(120.0, 148.0), current_x, y, -3, flip)
				current_x += rng.randf_range(1150.0, 1550.0)
			elif roll < 0.68 and p_salt != null:
				_add_sprite(chunk, p_salt, rng.randf_range(62.0, 86.0), current_x, y, -2, flip)
				current_x += rng.randf_range(920.0, 1300.0)
			else:
				if p_flam != null:
					_add_sprite(chunk, p_flam, rng.randf_range(85.0, 108.0), current_x, y, -3, flip)
				current_x += rng.randf_range(1080.0, 1460.0)

	update_visible_chunks(terrain, 0.0)


static func update_visible_chunks(terrain: IndianRoadTerrainV2, cam_x: float) -> void:
	if not is_instance_valid(terrain) or not terrain.has_meta("_gujarat_prop_chunks"):
		return
	var chunks: Array = terrain.get_meta("_gujarat_prop_chunks")
	var road_chunks: Array = terrain.get_meta("_gujarat_road_chunks", [])
	var center := clampi(int(floorf((cam_x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, chunks.size() - 1)
	if int(terrain.get_meta("_gujarat_last_chunk", -999)) == center:
		return
	terrain.set_meta("_gujarat_last_chunk", center)
	for i in range(chunks.size()):
		var active := absi(i - center) <= 1
		var c: Node2D = chunks[i] as Node2D
		if is_instance_valid(c):
			c.visible = active
			c.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		if i < road_chunks.size():
			var rc: Node2D = road_chunks[i] as Node2D
			if is_instance_valid(rc) and rc.visible != active:
				rc.visible = active


static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	if not is_instance_valid(terrain) or not terrain.has_meta("_gujarat_prop_chunks"):
		return
	var props_container: Node2D = terrain.props_container
	if not is_instance_valid(props_container):
		return
	var chunks: Array = terrain.get_meta("_gujarat_prop_chunks")
	var to_move: Array[Node2D] = []
	for child in props_container.get_children():
		if child is Area2D:
			to_move.append(child)
	for item in to_move:
		var idx := clampi(int(floorf((item.position.x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, chunks.size() - 1)
		var target_chunk: Node2D = chunks[idx] as Node2D
		if is_instance_valid(target_chunk):
			props_container.remove_child(item)
			target_chunk.add_child(item)
	terrain.set_meta("_gujarat_last_chunk", -999)
	update_visible_chunks(terrain, 0.0)


static func draw_gujarat_world(_terrain: IndianRoadTerrainV2) -> void:
	# Batched geometry lives inside spatial GujaratRoadChunk nodes under RoadCanvas.
	pass


static func _build_road_chunk(terrain: IndianRoadTerrainV2, c_min: float, c_max: float) -> GujaratRoadChunk:
	var rc := GujaratRoadChunk.new()
	rc.name = "GujaratRoadChunk_%d" % int(c_min)
	rc.terrain_ref = terrain

	var pts := PackedVector2Array()
	var step := 40.0
	var x := maxf(c_min, terrain.road_points[0].x if terrain.road_points.size() > 0 else c_min)
	var end_lim := minf(c_max + step, terrain.total_length_px + 1200.0)
	while x <= end_lim:
		pts.append(Vector2(x, terrain.get_height_at(x)))
		x += step
	if pts.size() < 2:
		return rc

	var mid_m := ((c_min + c_max) * 0.5) * 0.01
	var palette := _zone_ground_palette(mid_m)
	rc.top_col = palette["top"]
	rc.mid_col = palette["mid"]
	rc.deep_col = palette["deep"]
	rc.verge_col = palette["verge"]
	rc.verge_line_col = palette["verge_line"]

	var bottom_y := terrain.base_y + terrain.bottom_depth
	var start_x := pts[0].x
	var last_x := pts[pts.size() - 1].x

	rc.poly_deep.append_array(pts)
	rc.poly_deep.append(Vector2(last_x, bottom_y))
	rc.poly_deep.append(Vector2(start_x, bottom_y))

	rc.poly_mid.append_array(pts)
	for i in range(pts.size() - 1, -1, -1):
		var wave := sin(pts[i].x * 0.0045) * 14.0
		rc.poly_mid.append(Vector2(pts[i].x, minf(pts[i].y + 165.0 + wave, bottom_y)))

	rc.poly_top.append_array(pts)
	for i in range(pts.size() - 1, -1, -1):
		var wave := cos(pts[i].x * 0.0065) * 8.0
		rc.poly_top.append(Vector2(pts[i].x, minf(pts[i].y + 60.0 + wave, bottom_y)))

	var rock_step := 330.0
	var rx := ceilf(start_x / rock_step) * rock_step
	while rx < last_x - 80.0:
		var base_ry := terrain.get_height_at(rx)
		var sv := absf(sin(rx * 0.0173))
		var sv2 := absf(cos(rx * 0.0291))
		_append_stone_pair(rc, Vector2(rx + sv * 80.0, base_ry + 88.0 + sv2 * 45.0), 12.0 + sv * 11.0)
		_append_stone_pair(rc, Vector2(rx + 125.0 + sv2 * 95.0, base_ry + 215.0 + sv * 65.0), 15.0 + sv2 * 13.0)
		rx += rock_step

	rc.poly_verge.append_array(_offset_pts(pts, 23.0))
	for i in range(pts.size() - 1, -1, -1):
		var vw := 13.0 + sin(pts[i].x * 0.015) * 4.5
		rc.poly_verge.append(Vector2(pts[i].x, pts[i].y + 23.0 + vw))
	rc.verge_top_line = _offset_pts(pts, 24.5)

	rc.curb_pts = _offset_pts(pts, 14.0)
	rc.asphalt_pts = _offset_pts(pts, 10.0)
	rc.sheen_pts = _offset_pts(pts, 4.0)
	rc.edge_top_pts = _offset_pts(pts, 1.5)
	rc.edge_bot_pts = _offset_pts(pts, 19.5)

	for i in range(pts.size() - 1):
		var p1 := pts[i]
		var p2 := pts[i + 1]
		if fmod(absf(p1.x) + 100000.0, 72.0) < 42.0:
			rc.dash_segments.append(Vector2(p1.x, p1.y + 10.5))
			rc.dash_segments.append(Vector2(p2.x, p2.y + 10.5))
		var d_m := p1.x * 0.01
		if d_m >= 760.0 and d_m <= 915.0 and fmod(absf(p1.x) + 50000.0, 96.0) < 52.0:
			rc.rain_sheen_segments.append(Vector2(p1.x, p1.y + 5.5))
			rc.rain_sheen_segments.append(Vector2(p2.x, p2.y + 5.5))

	for pt_x in terrain.pothole_x_positions:
		if pt_x >= c_min and pt_x < c_max:
			rc.potholes.append(Vector2(pt_x, terrain.get_height_at(pt_x)))

	for sb_x in terrain.speed_breaker_x_positions:
		if sb_x >= c_min and sb_x < c_max:
			rc.speed_breakers.append(sb_x)

	return rc


static func _zone_ground_palette(dist_m: float) -> Dictionary:
	if dist_m < 220.0:
		return {
			"top": Color(0.64, 0.50, 0.36, 1.0),
			"mid": Color(0.49, 0.37, 0.27, 1.0),
			"deep": Color(0.32, 0.24, 0.18, 1.0),
			"verge": Color(0.56, 0.54, 0.32, 1.0),
			"verge_line": Color(0.72, 0.66, 0.44, 1.0),
		}
	elif dist_m < 480.0:
		return {
			"top": Color(0.56, 0.54, 0.30, 1.0),
			"mid": Color(0.45, 0.38, 0.24, 1.0),
			"deep": Color(0.29, 0.23, 0.16, 1.0),
			"verge": Color(0.46, 0.58, 0.26, 1.0),
			"verge_line": Color(0.66, 0.72, 0.38, 1.0),
		}
	elif dist_m < 760.0:
		return {
			"top": Color(0.72, 0.54, 0.34, 1.0),
			"mid": Color(0.55, 0.39, 0.25, 1.0),
			"deep": Color(0.36, 0.24, 0.16, 1.0),
			"verge": Color(0.68, 0.52, 0.32, 1.0),
			"verge_line": Color(0.84, 0.66, 0.42, 1.0),
		}
	elif dist_m < 940.0:
		return {
			"top": Color(0.82, 0.80, 0.74, 1.0),
			"mid": Color(0.62, 0.58, 0.52, 1.0),
			"deep": Color(0.42, 0.38, 0.34, 1.0),
			"verge": Color(0.86, 0.86, 0.82, 1.0),
			"verge_line": Color(0.95, 0.96, 0.94, 1.0),
		}
	else:
		return {
			"top": Color(0.91, 0.92, 0.94, 1.0),
			"mid": Color(0.74, 0.74, 0.76, 1.0),
			"deep": Color(0.52, 0.52, 0.55, 1.0),
			"verge": Color(0.96, 0.97, 0.99, 1.0),
			"verge_line": Color(1.0, 0.98, 0.94, 1.0),
		}


static func _append_stone_pair(rc: GujaratRoadChunk, center: Vector2, rad: float) -> void:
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


static func _offset_pts(pts: PackedVector2Array, offset_y: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	res.resize(pts.size())
	for i in range(pts.size()):
		res[i] = Vector2(pts[i].x, pts[i].y + offset_y)
	return res


static func _add_sprite(parent: Node2D, tex: Texture2D, target_h: float, x: float, ground_y: float, z_idx: int, flip_h: bool = false) -> Sprite2D:
	if tex == null or not is_instance_valid(parent):
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	var th := float(tex.get_height())
	if th > 0.0:
		var s := target_h / th
		spr.scale = Vector2(s, s)
	spr.centered = true
	spr.flip_h = flip_h
	spr.position = Vector2(x, ground_y - (target_h * 0.5) + 4.0)
	spr.z_index = z_idx
	parent.add_child(spr)
	return spr


static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null
