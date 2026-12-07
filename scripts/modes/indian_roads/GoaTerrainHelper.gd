class_name GoaTerrainHelper
extends RefCounted

## GoaTerrainHelper: Dedicated Goa road, multi-layer soil/laterite/grass embankment,
## Mollem forest stream bridge, and structured non-repetitive roadside & foreground scenery builder.

const BRIDGE_START_X := 74800.0
const BRIDGE_END_X := 78200.0
const BRIDGE_DECK_START_X := 75400.0
const BRIDGE_DECK_END_X := 77600.0

## PERF: road points per draw chunk (40px step -> ~4000px per chunk node).
const DRAW_CHUNK_POINTS := 100
const PROP_CHUNK_WIDTH := 1600.0
const PROP_MIN_WORLD_X := -1200.0

const GoaObstacleDirectorScript = preload("res://scripts/modes/indian_roads/GoaObstacleDirector.gd")
const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")

const LAYER_BRIDGE_BACK := 0
const LAYER_STRATA := 1
const LAYER_ROCKS := 2
const LAYER_BRIDGE_STRUCTURE := 3
const LAYER_CURB := 4
const LAYER_ASPHALT := 5
const LAYER_SHEEN := 6
const LAYER_GRASS := 7
const LAYER_GRASS_EDGE := 8
const LAYER_MARKINGS := 9
const LAYER_HAZARDS := 10

## One visual pass of the Goa road for one x-range; small bounds so Godot culls it off-screen.
class GoaDrawLayer:
	extends Node2D
	var terrain_ref: IndianRoadTerrainV2 = null
	var kind: int = 0
	var i0: int = 0
	var i1: int = 0
	var west_end_x: float = 0.0
	var east_start_x: float = 0.0

	func _draw() -> void:
		if is_instance_valid(terrain_ref):
			GoaTerrainHelper._draw_goa_layer(self, terrain_ref, kind, i0, i1, west_end_x, east_start_x)

static func spawn_goa_scenery(terrain: IndianRoadTerrainV2, landmark_x_positions: Array[float]) -> void:
	var props_container: Node2D = terrain.props_container
	if not is_instance_valid(props_container):
		return

	# PERF: build culled chunk nodes for the Goa road visuals (replaces the full-route single _draw)
	build_goa_draw_layers(terrain)

	# PERF: build spatial prop chunk containers (~1600px each)
	var total_span := terrain.total_length_px + 1200.0 - PROP_MIN_WORLD_X
	var num_prop_chunks := maxi(1, int(ceilf(total_span / PROP_CHUNK_WIDTH)))
	var prop_chunks: Array[Node2D] = []
	prop_chunks.resize(num_prop_chunks)
	for i in range(num_prop_chunks):
		var pc := Node2D.new()
		pc.name = "GoaPropChunk_%d" % i
		props_container.add_child(pc)
		prop_chunks[i] = pc
	terrain.set_meta("_goa_prop_chunks", prop_chunks)
	terrain.set_meta("_goa_last_chunk", -999)

	var get_prop_chunk := func(pos_x: float) -> Node2D:
		var idx := clampi(int(floorf((pos_x - PROP_MIN_WORLD_X) / PROP_CHUNK_WIDTH)), 0, num_prop_chunks - 1)
		return prop_chunks[idx]

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261127

	# Load Goa v3 + painterly props
	var houses := _load_list([
		"res://assets/backgrounds/goa/props/prop_goa_portuguese_villa.png",
		"res://assets/indian_locations/goa/v3/props/house_portuguese_ochre.png",
		"res://assets/indian_locations/goa/v3/props/house_portuguese_cobalt.png",
		"res://assets/indian_locations/goa/v3/props/house_portuguese_coral.png",
		"res://assets/indian_locations/goa/v3/props/house_laterite_heritage.png",
	])
	var palms := _load_list([
		"res://assets/backgrounds/kerala/props/tree_coconut_palm.png",
		"res://assets/indian_locations/goa/v3/props/tree_coconut_lean_right.png",
		"res://assets/indian_locations/goa/v3/props/tree_coconut_lean_left.png",
		"res://assets/indian_locations/goa/v3/props/tree_coconut_double.png",
	])
	var inland_trees := _load_list([
		"res://assets/indian_locations/goa/v3/props/tree_banyan_rain.png",
		"res://assets/indian_locations/goa/v3/props/tree_cashew_gulmohar.png",
	])
	var shrubs := _load_list([
		"res://assets/backgrounds/goa/props/bush_hibiscus_painterly.png"
	])
	var coastal_props := _load_list([
		"res://assets/indian_locations/goa/v3/props/prop_beach_shack.png",
		"res://assets/indian_locations/goa/v3/props/prop_fishing_boat.png",
		"res://assets/indian_locations/goa/v3/props/prop_coastal_cliff_rock.png",
	])
	var heritage_props := _load_list([
		"res://assets/indian_locations/goa/v3/props/prop_pao_bakery.png",
		"res://assets/indian_locations/goa/v3/props/prop_stone_culvert.png",
	])
	var forest_props := _load_list([
		"res://assets/indian_locations/goa/v3/props/prop_coastal_cliff_rock.png",
		"res://assets/indian_locations/goa/v3/props/prop_stone_culvert.png",
	])
	var fg_verge := _load_list([
		"res://assets/indian_locations/goa/v3/foreground/fg_grass_flowers_1.png",
		"res://assets/indian_locations/goa/v3/foreground/fg_grass_ferns_2.png",
		"res://assets/indian_locations/goa/v3/foreground/fg_coastal_rocks_3.png",
	])

	var tex_sign_sb := _load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_road_sign_speed_breaker.png")
	var tex_sign_curve := _load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_road_sign_curve_ahead.png")
	var tex_barricade := _load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_road_barricade_yellow_black.png")
	var tex_cone := _load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_traffic_cone.png")

	var is_clear := func(check_x: float, min_gap: float = 1300.0) -> bool:
		for lx in landmark_x_positions:
			if absf(check_x - lx) < min_gap:
				return false
		if terrain.active_route != null:
			for wp in terrain.active_route.waypoints:
				if absf(check_x - wp.distance_m * 100.0) < min_gap:
					return false
		if check_x >= BRIDGE_START_X - 900.0 and check_x <= BRIDGE_END_X + 900.0:
			return false
		return true

	# Seeded, region-aware randomized gameplay obstacles for Goa (reusing layout planned in _plan_road_features)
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

	# State-authentic Highway Information boards (Fuel/Rest Area & Scenic Viewpoint)
	var info_signs := [
		{"x": 45500.0, "title": "FUEL & REST AREA", "sub": "PANAJI HIGHWAY SERVICES", "badge": "INFO", "dist": "2 KM"},
		{"x": 102000.0, "title": "SCENIC VIEWPOINT", "sub": "PALOLEM CRESCENT BAY", "badge": "INFO", "dist": "1 KM"}
	]
	for isign in info_signs:
		var ix: float = float(isign["x"])
		if is_clear.call(ix, 800.0):
			var ib := IndianRoadSignBoardScript.new()
			ib.configure(IndianRoadSignBoardScript.SignType.INFO, isign["title"], isign["sub"], isign["badge"], isign["dist"], IndianRoadSignBoardScript.WarningKind.SPEED_BREAKER, false, -108.0, 0.0)
			ib.position = Vector2(ix, terrain.get_height_at(ix))
			get_prop_chunk.call(ix).add_child(ib)

	# Roadside environmental asset placement per Goa section (A -> B -> C -> D)
	var current_x := 650.0
	var last_house_idx := -1
	var last_palm_idx := -1
	var last_tree_idx := -1

	while current_x < terrain.total_length_px - 700.0:
		if not is_clear.call(current_x, 1100.0):
			current_x += 750.0
			continue

		var dist_m := current_x * 0.01
		var y := terrain.get_height_at(current_x)
		var roll := rng.randf()

		# Section A: North Goa (0-310m) -> Coastal palms, Portuguese villas, beach shacks, boats
		if dist_m < 310.0:
			if roll < 0.24 and not houses.is_empty():
				last_house_idx = _pick_non_repeat(rng, houses.size(), last_house_idx)
				var h_tex: Texture2D = houses[last_house_idx]
				var spr := _add_sprite(get_prop_chunk.call(current_x), h_tex, rng.randf_range(155.0, 190.0), current_x, y, -3)
				if spr and rng.randf() < 0.4:
					spr.flip_h = true
				# Companion palm beside house for organic framing
				if not palms.is_empty():
					last_palm_idx = _pick_non_repeat(rng, palms.size(), last_palm_idx)
					_add_sprite(get_prop_chunk.call(current_x + 150.0), palms[last_palm_idx], rng.randf_range(210.0, 260.0), current_x + 150.0, terrain.get_height_at(current_x + 150.0), -2)
				current_x += rng.randf_range(1050.0, 1450.0)
			elif roll < 0.68 and not palms.is_empty():
				last_palm_idx = _pick_non_repeat(rng, palms.size(), last_palm_idx)
				var p_h := rng.randf_range(210.0, 275.0)
				_add_sprite(get_prop_chunk.call(current_x), palms[last_palm_idx], p_h, current_x, y, -2)
				if rng.randf() < 0.55 and not shrubs.is_empty():
					_add_sprite(get_prop_chunk.call(current_x + 78.0), shrubs[0], rng.randf_range(62.0, 82.0), current_x + 78.0, terrain.get_height_at(current_x + 78.0), -1)
				current_x += rng.randf_range(760.0, 1180.0)
			else:
				var cp_tex: Texture2D = coastal_props[rng.randi() % coastal_props.size()]
				var cp_h := 115.0 if "shack" in cp_tex.resource_path else 72.0
				_add_sprite(get_prop_chunk.call(current_x), cp_tex, cp_h, current_x, y, -1)
				current_x += rng.randf_range(850.0, 1200.0)

		# Section B: Central Goa (310-620m) -> Heritage houses, Pao stalls, rain trees, gulmohar
		elif dist_m < 620.0:
			if roll < 0.36 and not houses.is_empty():
				last_house_idx = _pick_non_repeat(rng, houses.size(), last_house_idx)
				var spr := _add_sprite(get_prop_chunk.call(current_x), houses[last_house_idx], rng.randf_range(160.0, 200.0), current_x, y, -3)
				if spr and rng.randf() < 0.45:
					spr.flip_h = true
				if not shrubs.is_empty() and rng.randf() < 0.65:
					_add_sprite(get_prop_chunk.call(current_x - 115.0), shrubs[0], rng.randf_range(60.0, 78.0), current_x - 115.0, terrain.get_height_at(current_x - 115.0), -1)
				current_x += rng.randf_range(950.0, 1350.0)
			elif roll < 0.74 and not inland_trees.is_empty():
				last_tree_idx = _pick_non_repeat(rng, inland_trees.size(), last_tree_idx)
				_add_sprite(get_prop_chunk.call(current_x), inland_trees[last_tree_idx], rng.randf_range(185.0, 235.0), current_x, y, -2)
				current_x += rng.randf_range(820.0, 1200.0)
			else:
				var hp_tex: Texture2D = heritage_props[rng.randi() % heritage_props.size()]
				var hp_h := 105.0 if "bakery" in hp_tex.resource_path else 56.0
				_add_sprite(get_prop_chunk.call(current_x), hp_tex, hp_h, current_x, y, -1)
				current_x += rng.randf_range(800.0, 1150.0)

		# Section C: East Goa (620-900m) -> Dense Western Ghats forest trees, flowering trees, rocks, bridge
		elif dist_m < 900.0:
			if roll < 0.62 and not inland_trees.is_empty():
				last_tree_idx = _pick_non_repeat(rng, inland_trees.size(), last_tree_idx)
				var t_h := rng.randf_range(195.0, 255.0)
				_add_sprite(get_prop_chunk.call(current_x), inland_trees[last_tree_idx], t_h, current_x, y, -2)
				if rng.randf() < 0.45 and not palms.is_empty():
					last_palm_idx = _pick_non_repeat(rng, palms.size(), last_palm_idx)
					_add_sprite(get_prop_chunk.call(current_x + 125.0), palms[last_palm_idx], rng.randf_range(200.0, 245.0), current_x + 125.0, terrain.get_height_at(current_x + 125.0), -3)
				current_x += rng.randf_range(700.0, 1080.0)
			elif roll < 0.85 and not shrubs.is_empty():
				_add_sprite(get_prop_chunk.call(current_x), shrubs[0], rng.randf_range(68.0, 92.0), current_x, y, -1)
				current_x += rng.randf_range(620.0, 920.0)
			else:
				var fp_tex: Texture2D = forest_props[rng.randi() % forest_props.size()]
				_add_sprite(get_prop_chunk.call(current_x), fp_tex, rng.randf_range(60.0, 82.0), current_x, y, -1)
				current_x += rng.randf_range(650.0, 950.0)

		# Section D: South Goa (900-1200m) -> Coconut plantations, coastal cliffs, beach shacks, fishing boats
		else:
			if roll < 0.56 and not palms.is_empty():
				last_palm_idx = _pick_non_repeat(rng, palms.size(), last_palm_idx)
				var p_h := rng.randf_range(215.0, 285.0)
				_add_sprite(get_prop_chunk.call(current_x), palms[last_palm_idx], p_h, current_x, y, -2)
				if rng.randf() < 0.45:
					last_palm_idx = _pick_non_repeat(rng, palms.size(), last_palm_idx)
					_add_sprite(get_prop_chunk.call(current_x + 115.0), palms[last_palm_idx], p_h * 0.85, current_x + 115.0, terrain.get_height_at(current_x + 115.0), -2)
				current_x += rng.randf_range(800.0, 1180.0)
			elif roll < 0.84 and not coastal_props.is_empty():
				var cp_tex: Texture2D = coastal_props[rng.randi() % coastal_props.size()]
				var cp_h := 118.0 if "shack" in cp_tex.resource_path else 76.0
				_add_sprite(get_prop_chunk.call(current_x), cp_tex, cp_h, current_x, y, -1)
				current_x += rng.randf_range(820.0, 1150.0)
			else:
				last_house_idx = _pick_non_repeat(rng, houses.size(), last_house_idx)
				_add_sprite(get_prop_chunk.call(current_x), houses[last_house_idx], rng.randf_range(150.0, 180.0), current_x, y, -3)
				current_x += rng.randf_range(950.0, 1280.0)

	# Foreground roadside verge accents (grass tufts, wildflowers, small coastal rocks)
	# Positioned along the lower road verge (+21px below road top) at z_index=2 so they never block vehicle/wheels!
	if not fg_verge.is_empty():
		var fg_x := 320.0
		var last_fg := -1
		while fg_x < terrain.total_length_px - 300.0:
			if fg_x < BRIDGE_START_X - 100.0 or fg_x > BRIDGE_END_X + 100.0:
				last_fg = _pick_non_repeat(rng, fg_verge.size(), last_fg)
				var fg_tex: Texture2D = fg_verge[last_fg]
				var fy := terrain.get_height_at(fg_x) + 21.0
				var fg_h := rng.randf_range(38.0, 52.0)
				var spr := Sprite2D.new()
				spr.texture = fg_tex
				var th := float(fg_tex.get_height())
				if th > 0.0:
					var s := fg_h / th
					spr.scale = Vector2(s, s)
				spr.centered = true
				spr.flip_h = (rng.randf() < 0.5)
				spr.position = Vector2(fg_x, fy - fg_h * 0.25)
				spr.z_index = 2
				get_prop_chunk.call(fg_x).add_child(spr)
			fg_x += rng.randf_range(440.0, 760.0)

	update_visible_chunks(terrain, 0.0)

## PERF: Goa road rendering is split into ~4000px chunk nodes under terrain.road_canvas.
## Previously the whole 1200m road (3000+ points, ~9000 draw commands) was drawn into the single
## terrain canvas item, whose bounds span the entire route, so Godot could never cull it and walked
## every command every frame. Each chunk node now has small bounds and is culled automatically when
## off-screen. To keep the exact original paint order, every visual pass is its own set of chunk
## nodes, added to road_canvas in the same order the old single _draw() painted them.
static func build_goa_draw_layers(terrain: IndianRoadTerrainV2) -> void:
	if not is_instance_valid(terrain.road_canvas) or terrain.road_points.size() < 2:
		return
	for rc in terrain.road_canvas.get_children():
		terrain.road_canvas.remove_child(rc)
		rc.queue_free()

	var n := terrain.road_points.size()
	var ranges: Array[Vector2i] = []
	var i0 := 0
	while i0 < n - 1:
		var i1 := mini(i0 + DRAW_CHUNK_POINTS, n - 1)
		ranges.append(Vector2i(i0, i1))
		i0 = i1

	var bounds := _group_bounds(terrain.road_points)
	var all_layers: Array[Node2D] = []
	var add_layer := func(kind: int, r: Vector2i) -> void:
		var layer := GoaDrawLayer.new()
		layer.name = "GoaDraw_%d_%03d" % [kind, all_layers.size()]
		layer.terrain_ref = terrain
		layer.kind = kind
		layer.i0 = r.x
		layer.i1 = r.y
		layer.west_end_x = bounds.x
		layer.east_start_x = bounds.y
		terrain.road_canvas.add_child(layer)
		all_layers.append(layer)

	var full := Vector2i(0, n - 1)
	add_layer.call(LAYER_BRIDGE_BACK, full)
	for kind: int in [LAYER_STRATA, LAYER_ROCKS]:
		for r in ranges:
			add_layer.call(kind, r)
	add_layer.call(LAYER_BRIDGE_STRUCTURE, full)
	for kind: int in [LAYER_CURB, LAYER_ASPHALT, LAYER_SHEEN, LAYER_GRASS, LAYER_GRASS_EDGE, LAYER_MARKINGS]:
		for r in ranges:
			add_layer.call(kind, r)
	add_layer.call(LAYER_HAZARDS, full)

	terrain.set_meta("_goa_draw_layers", all_layers)

## Called from IndianRoadTerrainV2._draw(). When the chunk layers exist, a terrain redraw request
## (e.g. the controller's shoulder_color tween) is forwarded to them; otherwise falls back to the
## original single-canvas drawing so Goa always renders.
static func draw_goa_world(terrain: IndianRoadTerrainV2) -> void:
	if terrain.has_meta("_goa_draw_layers"):
		var layers: Array = terrain.get_meta("_goa_draw_layers")
		var any_valid := false
		for layer in layers:
			if is_instance_valid(layer):
				any_valid = true
				(layer as Node2D).queue_redraw()
		if any_valid:
			return
	_draw_goa_world_legacy(terrain)

static func _draw_goa_world_legacy(terrain: IndianRoadTerrainV2) -> void:
	var pts := terrain.road_points
	if pts.size() < 2:
		return
	var bounds := _group_bounds(pts)
	var last := pts.size() - 1
	for kind: int in [LAYER_BRIDGE_BACK, LAYER_STRATA, LAYER_ROCKS, LAYER_BRIDGE_STRUCTURE, LAYER_CURB, LAYER_ASPHALT, LAYER_SHEEN, LAYER_GRASS, LAYER_GRASS_EDGE, LAYER_MARKINGS, LAYER_HAZARDS]:
		_draw_goa_layer(terrain, terrain, kind, 0, last, bounds.x, bounds.y)

## x of the last road point west of the Mollem bridge gap, and of the first point east of it.
static func _group_bounds(pts: PackedVector2Array) -> Vector2:
	var west_end := pts[0].x
	var east_start := pts[pts.size() - 1].x
	var found_east := false
	for pt in pts:
		if pt.x <= BRIDGE_START_X + 120.0:
			west_end = pt.x
		elif pt.x >= BRIDGE_END_X - 120.0 and not found_east:
			east_start = pt.x
			found_east = true
	return Vector2(west_end, east_start)

static func _draw_goa_layer(ci: CanvasItem, terrain: IndianRoadTerrainV2, kind: int, i0: int, i1: int, west_end_x: float, east_start_x: float) -> void:
	var pts := terrain.road_points
	var n := pts.size()
	if n < 2:
		return
	var bottom_y := terrain.base_y + terrain.bottom_depth
	var stream_y := terrain.base_y + 20.0

	match kind:
		LAYER_BRIDGE_BACK:
			_draw_goa_bridge_back(ci, terrain, stream_y, bottom_y)
		LAYER_STRATA:
			# Split earth embankment around the Mollem stream bridge (west / east groups)
			var west := PackedVector2Array()
			var east := PackedVector2Array()
			for i in range(i0, i1 + 1):
				var pt := pts[i]
				if pt.x <= BRIDGE_START_X + 120.0:
					west.append(pt)
				elif pt.x >= BRIDGE_END_X - 120.0:
					east.append(pt)
			if west.size() >= 2:
				_draw_goa_earth_strata(ci, terrain, west, west[0].x, west[west.size() - 1].x, bottom_y)
			if east.size() >= 2:
				_draw_goa_earth_strata(ci, terrain, east, east[0].x, east[east.size() - 1].x, bottom_y)
		LAYER_ROCKS:
			var lo := pts[i0].x
			var hi := pts[i1].x if i1 < n - 1 else INF
			_draw_goa_rocks_range(ci, terrain, pts[0].x, west_end_x, lo, hi)
			_draw_goa_rocks_range(ci, terrain, east_start_x, pts[n - 1].x, lo, hi)
		LAYER_BRIDGE_STRUCTURE:
			_draw_mollem_bridge_structure(ci, terrain, stream_y, bottom_y)
		LAYER_CURB, LAYER_ASPHALT, LAYER_SHEEN:
			# Graded roadside gravel curb & main dark textured asphalt road. Each colour is its own
			# layer so chunk polyline ends only ever meet the same colour (no visible seam). Chunks
			# share their boundary point exactly (no overlap), so anti-aliased edges aren't doubled.
			var seg := pts.slice(i0, i1 + 1)
			if kind == LAYER_CURB:
				ci.draw_polyline(_offset_pts(seg, 14.0), Color(0.76, 0.70, 0.60, 1.0), 26.0, true)
			elif kind == LAYER_ASPHALT:
				ci.draw_polyline(_offset_pts(seg, 10.0), terrain.road_surface_color, 20.0, true)
			else:
				ci.draw_polyline(_offset_pts(seg, 4.0), terrain.road_surface_color.lightened(0.08), 5.0, true)
		LAYER_GRASS:
			# Lush coastal grass surface verge right along the outer road curb (+23px to +37px)
			var gseg := pts.slice(i0, i1 + 1)
			var poly_grass := PackedVector2Array()
			poly_grass.append_array(_offset_pts(gseg, 23.0))
			for i in range(gseg.size() - 1, -1, -1):
				var gw := 12.0 + sin(gseg[i].x * 0.015) * 4.5
				poly_grass.append(Vector2(gseg[i].x, gseg[i].y + 23.0 + gw))
			ci.draw_colored_polygon(poly_grass, Color(0.28, 0.58, 0.27, 1.0))
		LAYER_GRASS_EDGE:
			var eseg := pts.slice(i0, i1 + 1)
			ci.draw_polyline(_offset_pts(eseg, 24.5), Color(0.43, 0.75, 0.35, 1.0), 3.0, true)
		LAYER_MARKINGS:
			# Reflective white edge stripes & clean dashed center lane markings (per segment)
			var cycle := 72.0
			var stripe_len := 42.0
			for i in range(i0, i1):
				var p1 := pts[i]
				var p2 := pts[i + 1]
				var dir := (p2 - p1).normalized()
				var norm := Vector2(-dir.y, dir.x)
				ci.draw_line(p1 + norm * 1.5, p2 + norm * 1.5, Color(0.96, 0.96, 0.94, 0.88), 2.2, true)
				ci.draw_line(p1 + norm * 19.5, p2 + norm * 19.5, Color(0.92, 0.92, 0.90, 0.80), 2.0, true)
				if fmod(absf(p1.x) + 100000.0, cycle) < stripe_len:
					ci.draw_line(p1 + norm * 10.5, p2 + norm * 10.5, terrain.stripe_color, 2.8, true)
		LAYER_HAZARDS:
			# Road potholes & speed breakers
			for pt_x in terrain.pothole_x_positions:
				var py := terrain.get_height_at(pt_x)
				ci.draw_circle(Vector2(pt_x, py + 8.0), 12.0, terrain.road_surface_color.darkened(0.5))
				ci.draw_arc(Vector2(pt_x, py + 8.0), 12.0, 0.0, TAU, 12, Color(0.45, 0.48, 0.52, 0.6), 1.5)
			for sb_x in terrain.speed_breaker_x_positions:
				for off: float in [-16.0, -8.0, 0.0, 8.0, 16.0]:
					var px: float = sb_x + off
					var py := terrain.get_height_at(px)
					ci.draw_line(Vector2(px, py + 1.0), Vector2(px, py + 19.0), Color(1.0, 0.86, 0.18, 0.95), 3.0)

static func _draw_goa_bridge_back(ci: CanvasItem, terrain: IndianRoadTerrainV2, stream_y: float, bottom_y: float) -> void:
	# Mollem Forest Ravine & Stream visible underneath the East Goa stone bridge (748m - 782m)
	var ravine_poly := PackedVector2Array([
		Vector2(BRIDGE_START_X - 100.0, terrain.base_y - 45.0),
		Vector2(BRIDGE_END_X + 100.0, terrain.base_y - 45.0),
		Vector2(BRIDGE_END_X + 100.0, stream_y + 4.0),
		Vector2(BRIDGE_START_X - 100.0, stream_y + 4.0)
	])
	ci.draw_colored_polygon(ravine_poly, Color(0.14, 0.32, 0.22, 1.0))
	var stream_poly := PackedVector2Array([
		Vector2(BRIDGE_START_X - 80.0, stream_y),
		Vector2(BRIDGE_END_X + 80.0, stream_y),
		Vector2(BRIDGE_END_X + 80.0, bottom_y),
		Vector2(BRIDGE_START_X - 80.0, bottom_y)
	])
	ci.draw_colored_polygon(stream_poly, Color(0.11, 0.52, 0.68, 1.0))
	var stream_top := PackedVector2Array([
		Vector2(BRIDGE_START_X - 80.0, stream_y),
		Vector2(BRIDGE_END_X + 80.0, stream_y),
		Vector2(BRIDGE_END_X + 80.0, stream_y + 24.0),
		Vector2(BRIDGE_START_X - 80.0, stream_y + 24.0)
	])
	ci.draw_colored_polygon(stream_top, Color(0.20, 0.72, 0.84, 1.0))
	# Water highlight ripples
	for wx in range(int(BRIDGE_START_X) + 120, int(BRIDGE_END_X) - 120, 260):
		ci.draw_line(Vector2(float(wx), stream_y + 10.0), Vector2(float(wx) + 95.0, stream_y + 10.0), Color(0.78, 0.96, 1.0, 0.75), 2.5, true)

static func _draw_goa_earth_strata(ci: CanvasItem, terrain: IndianRoadTerrainV2, pts: PackedVector2Array, start_x: float, end_x: float, bottom_y: float) -> void:
	# Deep bedrock (#4b2718)
	var poly_deep := PackedVector2Array()
	poly_deep.append_array(pts)
	poly_deep.append(Vector2(end_x, bottom_y))
	poly_deep.append(Vector2(start_x, bottom_y))
	ci.draw_colored_polygon(poly_deep, Color(0.30, 0.16, 0.10, 1.0))

	# Mid weathered laterite subsoil (+48px to +175px)
	var poly_mid := PackedVector2Array()
	poly_mid.append_array(pts)
	for i in range(pts.size() - 1, -1, -1):
		var wave := sin(pts[i].x * 0.0045) * 14.0
		poly_mid.append(Vector2(pts[i].x, minf(pts[i].y + 170.0 + wave, bottom_y)))
	ci.draw_colored_polygon(poly_mid, Color(0.49, 0.26, 0.16, 1.0))

	# Upper topsoil / coastal sand (+16px to +62px, smoothly transitioning with terrain.shoulder_color)
	var poly_top := PackedVector2Array()
	poly_top.append_array(pts)
	for i in range(pts.size() - 1, -1, -1):
		var wave := cos(pts[i].x * 0.0065) * 8.0
		poly_top.append(Vector2(pts[i].x, minf(pts[i].y + 62.0 + wave, bottom_y)))
	ci.draw_colored_polygon(poly_top, terrain.shoulder_color)

## Subsurface angular laterite stones for one strata group [group_start_x, group_end_x),
## restricted to rock anchors rx in [lo, hi) so each stone is drawn by exactly one chunk.
static func _draw_goa_rocks_range(ci: CanvasItem, terrain: IndianRoadTerrainV2, group_start_x: float, group_end_x: float, lo: float, hi: float) -> void:
	var rock_step := 280.0
	var rx := ceilf(group_start_x / rock_step) * rock_step
	if rx < lo:
		rx = ceilf(lo / rock_step) * rock_step
	while rx < group_end_x - 100.0 and rx < hi:
		var base_ry := terrain.get_height_at(rx)
		var seed_v := absf(sin(rx * 0.0173))
		var seed_v2 := absf(cos(rx * 0.0291))

		# Upper stratum irregular rock
		var r1_pos := Vector2(rx + seed_v * 80.0, base_ry + 88.0 + seed_v2 * 45.0)
		var r1_rad := 12.0 + seed_v * 11.0
		_draw_irregular_stone(ci, r1_pos, r1_rad, Color(0.38, 0.19, 0.12, 0.90), Color(0.56, 0.30, 0.19, 0.75))

		# Deeper bedrock stone
		var r2_pos := Vector2(rx + 125.0 + seed_v2 * 95.0, base_ry + 215.0 + seed_v * 65.0)
		var r2_rad := 16.0 + seed_v2 * 14.0
		_draw_irregular_stone(ci, r2_pos, r2_rad, Color(0.21, 0.11, 0.07, 0.88), Color(0.35, 0.19, 0.12, 0.65))

		rx += rock_step

static func _draw_irregular_stone(ci: CanvasItem, center: Vector2, rad: float, dark_col: Color, light_col: Color) -> void:
	var stone_poly := PackedVector2Array([
		center + Vector2(-rad * 1.15, rad * 0.15),
		center + Vector2(-rad * 0.65, -rad * 0.68),
		center + Vector2(rad * 0.25, -rad * 0.82),
		center + Vector2(rad * 1.10, -rad * 0.22),
		center + Vector2(rad * 0.95, rad * 0.58),
		center + Vector2(-rad * 0.25, rad * 0.72)
	])
	ci.draw_colored_polygon(stone_poly, dark_col)
	var facet_poly := PackedVector2Array([
		center + Vector2(-rad * 0.65, -rad * 0.58),
		center + Vector2(rad * 0.22, -rad * 0.72),
		center + Vector2(rad * 0.82, -rad * 0.18),
		center + Vector2(rad * 0.05, rad * 0.08)
	])
	ci.draw_colored_polygon(facet_poly, light_col)

static func _draw_mollem_bridge_structure(ci: CanvasItem, terrain: IndianRoadTerrainV2, stream_y: float, bottom_y: float) -> void:
	# Stone laterite bridge piers standing in the stream
	var pier_xs := [BRIDGE_START_X + 320.0, BRIDGE_START_X + 1150.0, BRIDGE_START_X + 2050.0, BRIDGE_END_X - 320.0]
	for px in pier_xs:
		var py := terrain.get_height_at(px) + 18.0
		var pier := PackedVector2Array([
			Vector2(px - 36.0, py),
			Vector2(px + 36.0, py),
			Vector2(px + 48.0, bottom_y),
			Vector2(px - 48.0, bottom_y)
		])
		ci.draw_colored_polygon(pier, Color(0.56, 0.31, 0.21, 1.0))
		ci.draw_rect(Rect2(px - 42.0, stream_y - 6.0, 84.0, 12.0), Color(0.26, 0.45, 0.26, 0.7))

	# Under-deck stone arch girder line
	var deck_pts := PackedVector2Array()
	var x := BRIDGE_START_X
	while x <= BRIDGE_END_X:
		deck_pts.append(Vector2(x, terrain.get_height_at(x) + 24.0))
		x += 60.0
	if deck_pts.size() >= 2:
		ci.draw_polyline(deck_pts, Color(0.52, 0.28, 0.19, 1.0), 14.0, true)
		ci.draw_polyline(_offset_pts(deck_pts, -6.0), Color(0.76, 0.52, 0.36, 1.0), 3.0, true)

	# Low scenic stone bridge balustrade posts along the bridge deck (behind vehicle, at road back edge)
	var rail_pts := PackedVector2Array()
	var post_x := BRIDGE_START_X + 80.0
	while post_x <= BRIDGE_END_X - 80.0:
		var py := terrain.get_height_at(post_x)
		rail_pts.append(Vector2(post_x, py - 20.0))
		ci.draw_rect(Rect2(post_x - 6.0, py - 24.0, 12.0, 24.0), Color(0.68, 0.36, 0.24, 1.0))
		ci.draw_rect(Rect2(post_x - 8.0, py - 27.0, 16.0, 5.0), Color(0.86, 0.72, 0.54, 1.0))
		post_x += 220.0
	if rail_pts.size() >= 2:
		ci.draw_polyline(rail_pts, Color(0.78, 0.52, 0.36, 0.9), 4.0, true)

static func _offset_pts(pts: PackedVector2Array, offset_y: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	res.resize(pts.size())
	for i in range(pts.size()):
		res[i] = Vector2(pts[i].x, pts[i].y + offset_y)
	return res

static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

static func _load_list(paths: Array[String]) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for p in paths:
		var t := _load_tex(p)
		if t:
			out.append(t)
	return out

static func _pick_non_repeat(rng: RandomNumberGenerator, size: int, last_idx: int) -> int:
	if size <= 1:
		return 0
	var idx := rng.randi() % size
	if idx == last_idx:
		idx = (idx + 1) % size
	return idx

static func _add_sprite(parent: Node2D, tex: Texture2D, target_height: float, pos_x: float, road_y: float, z_idx: int) -> Sprite2D:
	if not tex:
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	var th := float(tex.get_height())
	if th > 0.0:
		var s := target_height / th
		spr.scale = Vector2(s, s)
	spr.centered = true
	spr.position = Vector2(pos_x, road_y + 2.0 - target_height * 0.5)
	spr.z_index = z_idx
	parent.add_child(spr)
	return spr

static func update_visible_chunks(terrain: IndianRoadTerrainV2, cam_x: float) -> void:
	if not is_instance_valid(terrain):
		return
	var prop_chunks: Array = terrain.get_meta("_goa_prop_chunks", [])
	var num_chunks := prop_chunks.size()
	if num_chunks == 0:
		return
	var center_chunk := clampi(int(floorf((cam_x - PROP_MIN_WORLD_X) / PROP_CHUNK_WIDTH)), 0, num_chunks - 1)
	var last_chunk := int(terrain.get_meta("_goa_last_chunk", -999))
	if center_chunk == last_chunk:
		return
	terrain.set_meta("_goa_last_chunk", center_chunk)
	var min_c := maxi(0, center_chunk - 1)
	var max_c := mini(num_chunks - 1, center_chunk + 1)
	for i in range(num_chunks):
		var active := (i >= min_c and i <= max_c)
		var pc: Node2D = prop_chunks[i]
		if is_instance_valid(pc):
			if pc.visible != active:
				pc.visible = active
			var target_mode := Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
			if pc.process_mode != target_mode:
				pc.process_mode = target_mode

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	if not is_instance_valid(terrain):
		return
	var pc_node: Node2D = terrain.props_container
	if not is_instance_valid(pc_node):
		return
	var prop_chunks: Array = terrain.get_meta("_goa_prop_chunks", [])
	var num_chunks := prop_chunks.size()
	if num_chunks == 0:
		return
	for child in pc_node.get_children():
		if child is Area2D or child.name.begins_with("Coin") or child.name.begins_with("Fuel") or child.name.begins_with("Nitro"):
			var idx := clampi(int(floorf((child.position.x - PROP_MIN_WORLD_X) / PROP_CHUNK_WIDTH)), 0, num_chunks - 1)
			pc_node.remove_child(child)
			prop_chunks[idx].add_child(child)
	terrain.set_meta("_goa_last_chunk", -999)
	update_visible_chunks(terrain, 0.0)
