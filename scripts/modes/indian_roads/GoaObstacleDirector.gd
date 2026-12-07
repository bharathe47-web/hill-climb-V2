class_name GoaObstacleDirector
extends RefCounted

## GoaObstacleDirector: Seeded, region-aware, difficulty-progressing randomized
## gameplay obstacle generator for the Goa route (North Goa -> South Goa, 1200m).
## Generates a complete, fair, non-overlapping obstacle layout once per run.

const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const IndianRoadObstacleDirectorScript = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")

enum ObstacleType {
	SPEED_BREAKER,
	SMALL_STONE,
	MEDIUM_ROCK,
	ROCK_CLUSTER,
	POTHOLE,
	FALLEN_BRANCH,
	ROADWORK_BARRICADE,
	TRAFFIC_CONE
}

const BRIDGE_EXCLUSION_MIN_X := 73800.0
const BRIDGE_EXCLUSION_MAX_X := 79200.0
const MIN_OBSTACLE_GAP_PX := 2400.0

static var _next_explicit_seed: int = -1

static func set_next_run_seed(seed_val: int) -> void:
	_next_explicit_seed = seed_val
	IndianRoadObstacleDirectorScript.set_next_run_seed(seed_val)

static func consume_run_seed() -> int:
	if _next_explicit_seed > 0:
		var s := _next_explicit_seed
		_next_explicit_seed = -1
		return s
	return int(Time.get_ticks_usec() ^ randi()) | 1

static func generate_layout(total_length_px: float, landmark_x_positions: Array[float], waypoint_x_positions: Array[float], run_seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed

	var layout: Array[Dictionary] = []
	var cursor_x := 3600.0 # Start after 36m opening runway
	var max_x := minf(total_length_px - 7500.0, 112500.0) # Keep final 75m Palolem/finish approach fair

	while cursor_x < max_x:
		var dist_m := cursor_x * 0.01
		if not _is_safe_x(cursor_x, landmark_x_positions, waypoint_x_positions, layout):
			cursor_x += 900.0
			continue

		var region := _get_region(dist_m)
		var obs_type := _pick_weighted_type(rng, region)
		layout.append({
			"x": cursor_x,
			"distance_m": dist_m,
			"region": region,
			"type": obs_type,
			"variant": rng.randi_range(0, 2)
		})

		# Difficulty progression: spacing tightens smoothly from North Goa -> East/South Goa
		var min_step := 5200.0
		var max_step := 7800.0
		match region:
			"north_goa":
				min_step = 5200.0
				max_step = 7800.0
			"central_goa":
				min_step = 4200.0
				max_step = 6600.0
			"east_goa":
				min_step = 3600.0
				max_step = 5800.0
			"south_goa":
				min_step = 3800.0
				max_step = 6200.0

		cursor_x += rng.randf_range(min_step, max_step)

	return layout

static func _get_region(dist_m: float) -> String:
	if dist_m < 310.0:
		return "north_goa"
	elif dist_m < 620.0:
		return "central_goa"
	elif dist_m < 900.0:
		return "east_goa"
	return "south_goa"

static func _is_safe_x(x: float, landmark_xs: Array[float], waypoint_xs: Array[float], existing: Array[Dictionary]) -> bool:
	if x >= BRIDGE_EXCLUSION_MIN_X and x <= BRIDGE_EXCLUSION_MAX_X:
		return false
	for lx in landmark_xs:
		if absf(x - lx) < 1400.0:
			return false
	for wx in waypoint_xs:
		if absf(x - wx) < 1600.0:
			return false
	for item in existing:
		if absf(x - float(item["x"])) < MIN_OBSTACLE_GAP_PX:
			return false
	return true

static func _pick_weighted_type(rng: RandomNumberGenerator, region: String) -> ObstacleType:
	var table: Array = []
	match region:
		"north_goa":
			table = [
				[ObstacleType.SMALL_STONE, 40],
				[ObstacleType.SPEED_BREAKER, 30],
				[ObstacleType.TRAFFIC_CONE, 15],
				[ObstacleType.ROADWORK_BARRICADE, 15]
			]
		"central_goa":
			table = [
				[ObstacleType.SPEED_BREAKER, 32],
				[ObstacleType.TRAFFIC_CONE, 22],
				[ObstacleType.POTHOLE, 22],
				[ObstacleType.ROADWORK_BARRICADE, 14],
				[ObstacleType.SMALL_STONE, 10]
			]
		"east_goa":
			table = [
				[ObstacleType.FALLEN_BRANCH, 28],
				[ObstacleType.MEDIUM_ROCK, 24],
				[ObstacleType.ROCK_CLUSTER, 18],
				[ObstacleType.SMALL_STONE, 15],
				[ObstacleType.SPEED_BREAKER, 15]
			]
		_: # south_goa
			table = [
				[ObstacleType.SMALL_STONE, 26],
				[ObstacleType.SPEED_BREAKER, 24],
				[ObstacleType.ROCK_CLUSTER, 18],
				[ObstacleType.POTHOLE, 16],
				[ObstacleType.TRAFFIC_CONE, 16]
			]

	var total := 0
	for entry in table:
		total += int(entry[1])
	var roll := rng.randi_range(0, total - 1)
	var acc := 0
	for entry in table:
		acc += int(entry[1])
		if roll < acc:
			return entry[0]
	return ObstacleType.SMALL_STONE

static func spawn_obstacles(terrain: Node2D, layout: Array[Dictionary], get_chunk_cb: Callable, landmark_xs: Array[float]) -> void:
	var tex_barricade: Texture2D = load("res://assets/indian_roads/visual_upgrade_v2/indian_road_barricade_yellow_black.png")
	var tex_cone: Texture2D = load("res://assets/indian_roads/visual_upgrade_v2/indian_traffic_cone.png")

	for item in layout:
		var ox: float = float(item["x"])
		var oy: float = terrain.call("get_height_at", ox)
		var otype: ObstacleType = item["type"]
		var region: String = str(item["region"])
		var parent: Node2D = get_chunk_cb.call(ox)
		if not is_instance_valid(parent):
			continue

		match otype:
			ObstacleType.SPEED_BREAKER:
				# Speed breaker geometry & collision are integrated directly into IndianRoadTerrainV2 road points
				_spawn_warning_board(terrain, get_chunk_cb, landmark_xs, ox - 440.0, "SPEED BREAKER", IndianRoadSignBoardScript.WarningKind.SPEED_BREAKER)
			ObstacleType.SMALL_STONE:
				_spawn_stone(parent, ox, oy, 7.0, Color(0.54, 0.30, 0.20, 1.0) if region != "east_goa" else Color(0.40, 0.36, 0.33, 1.0))
			ObstacleType.MEDIUM_ROCK:
				_spawn_rock(parent, ox, oy, 13.0, 26.0, Color(0.46, 0.28, 0.20, 1.0) if region != "east_goa" else Color(0.36, 0.33, 0.30, 1.0))
				_spawn_warning_board(terrain, get_chunk_cb, landmark_xs, ox - 450.0, "ROCKS AHEAD", IndianRoadSignBoardScript.WarningKind.POTHOLE)
			ObstacleType.ROCK_CLUSTER:
				_spawn_stone(parent, ox - 24.0, terrain.call("get_height_at", ox - 24.0), 6.5, Color(0.44, 0.34, 0.26, 1.0))
				_spawn_rock(parent, ox, oy, 11.5, 22.0, Color(0.40, 0.32, 0.26, 1.0))
				_spawn_stone(parent, ox + 26.0, terrain.call("get_height_at", ox + 26.0), 6.0, Color(0.48, 0.36, 0.28, 1.0))
				_spawn_warning_board(terrain, get_chunk_cb, landmark_xs, ox - 460.0, "ROUGH SURFACE", IndianRoadSignBoardScript.WarningKind.POTHOLE)
			ObstacleType.POTHOLE:
				_spawn_pothole_visual(parent, ox, oy)
				_spawn_warning_board(terrain, get_chunk_cb, landmark_xs, ox - 420.0, "POTHOLE AHEAD", IndianRoadSignBoardScript.WarningKind.POTHOLE)
			ObstacleType.FALLEN_BRANCH:
				_spawn_branch(parent, ox, oy)
				_spawn_warning_board(terrain, get_chunk_cb, landmark_xs, ox - 450.0, "FALLEN BRANCH", IndianRoadSignBoardScript.WarningKind.SHARP_CURVE)
			ObstacleType.ROADWORK_BARRICADE:
				if tex_barricade:
					_add_prop(parent, tex_barricade, 48.0, ox, oy, -1)
				if tex_cone:
					_add_prop(parent, tex_cone, 28.0, ox - 85.0, terrain.call("get_height_at", ox - 85.0), -1)
					_add_prop(parent, tex_cone, 28.0, ox + 85.0, terrain.call("get_height_at", ox + 85.0), -1)
				_spawn_warning_board(terrain, get_chunk_cb, landmark_xs, ox - 460.0, "ROAD WORK", IndianRoadSignBoardScript.WarningKind.ROAD_WORK)
			ObstacleType.TRAFFIC_CONE:
				if tex_cone:
					_add_prop(parent, tex_cone, 30.0, ox - 35.0, terrain.call("get_height_at", ox - 35.0), -1)
					_add_prop(parent, tex_cone, 30.0, ox + 35.0, terrain.call("get_height_at", ox + 35.0), -1)

static func _spawn_speed_breaker(parent: Node2D, x: float, y: float) -> void:
	var body := StaticBody2D.new()
	body.name = "GoaSpeedBreaker"
	body.position = Vector2(x, y)
	body.collision_layer = 1
	body.collision_mask = 0

	var col := CollisionPolygon2D.new()
	# Smooth 66px-wide parabolic hump (max 7px height) - fair suspension bump, zero cliff spike
	col.polygon = PackedVector2Array([
		Vector2(-33.0, 2.0), Vector2(-20.0, -3.5), Vector2(0.0, -7.0),
		Vector2(20.0, -3.5), Vector2(33.0, 2.0)
	])
	body.add_child(col)

	var vis := Node2D.new()
	vis.z_index = 1
	vis.draw.connect(func():
		vis.draw_colored_polygon(PackedVector2Array([
			Vector2(-33.0, 2.0), Vector2(-20.0, -4.0), Vector2(0.0, -7.5),
			Vector2(20.0, -4.0), Vector2(33.0, 2.0)
		]), Color(0.18, 0.20, 0.23, 1.0))
		for sx in [-18.0, -6.0, 6.0, 18.0]:
			vis.draw_line(Vector2(sx, -5.0), Vector2(sx + 4.0, 1.5), Color(0.96, 0.80, 0.14, 1.0), 3.2)
	)
	body.add_child(vis)
	parent.add_child(body)

static func _spawn_stone(parent: Node2D, x: float, y: float, radius: float, col: Color) -> void:
	var body := StaticBody2D.new()
	body.name = "GoaRoadStone"
	body.position = Vector2(x, y - radius * 0.25)
	body.collision_layer = 1
	body.collision_mask = 0

	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	cs.shape = shape
	body.add_child(cs)

	var vis := Node2D.new()
	vis.z_index = 1
	vis.draw.connect(func():
		vis.draw_circle(Vector2.ZERO, radius, col)
		vis.draw_circle(Vector2(-radius * 0.25, -radius * 0.25), radius * 0.55, col.lightened(0.2))
	)
	body.add_child(vis)
	parent.add_child(body)

static func _spawn_rock(parent: Node2D, x: float, y: float, height: float, half_w: float, col: Color) -> void:
	var body := StaticBody2D.new()
	body.name = "GoaMediumRock"
	body.position = Vector2(x, y)
	body.collision_layer = 1
	body.collision_mask = 0

	var cp := CollisionPolygon2D.new()
	var pts := PackedVector2Array([
		Vector2(-half_w, 2.0), Vector2(-half_w * 0.65, -height * 0.65),
		Vector2(-half_w * 0.1, -height), Vector2(half_w * 0.55, -height * 0.72),
		Vector2(half_w, 2.0)
	])
	cp.polygon = pts
	body.add_child(cp)

	var vis := Node2D.new()
	vis.z_index = 1
	vis.draw.connect(func():
		vis.draw_colored_polygon(pts, col)
		vis.draw_colored_polygon(PackedVector2Array([
			pts[1], pts[2], Vector2(0.0, -height * 0.25), Vector2(-half_w * 0.4, -height * 0.15)
		]), col.lightened(0.22))
	)
	body.add_child(vis)
	parent.add_child(body)

static func _spawn_branch(parent: Node2D, x: float, y: float) -> void:
	var body := StaticBody2D.new()
	body.name = "GoaFallenBranch"
	body.position = Vector2(x, y)
	body.collision_layer = 1
	body.collision_mask = 0

	var cp := CollisionPolygon2D.new()
	cp.polygon = PackedVector2Array([
		Vector2(-26.0, 2.0), Vector2(-14.0, -6.0), Vector2(0.0, -8.5),
		Vector2(14.0, -6.0), Vector2(26.0, 2.0)
	])
	body.add_child(cp)

	var vis := Node2D.new()
	vis.z_index = 1
	vis.draw.connect(func():
		vis.draw_line(Vector2(-28.0, -2.0), Vector2(26.0, -5.0), Color(0.36, 0.22, 0.12, 1.0), 7.0, true)
		vis.draw_line(Vector2(6.0, -4.0), Vector2(20.0, -14.0), Color(0.30, 0.18, 0.10, 1.0), 3.5, true)
		vis.draw_circle(Vector2(21.0, -14.0), 6.0, Color(0.16, 0.48, 0.22, 0.95))
		vis.draw_circle(Vector2(-18.0, -6.0), 5.0, Color(0.18, 0.52, 0.24, 0.95))
	)
	body.add_child(vis)
	parent.add_child(body)

static func _spawn_pothole_visual(parent: Node2D, x: float, y: float) -> void:
	var vis := Node2D.new()
	vis.name = "GoaPothole"
	vis.position = Vector2(x, y + 6.0)
	vis.z_index = 1
	vis.draw.connect(func():
		vis.draw_circle(Vector2.ZERO, 14.0, Color(0.11, 0.12, 0.14, 0.95))
		vis.draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 12, Color(0.38, 0.36, 0.34, 0.9), 1.8)
	)
	parent.add_child(vis)

static func _spawn_warning_board(terrain: Node2D, get_chunk_cb: Callable, landmark_xs: Array[float], wx: float, label_txt: String, kind: IndianRoadSignBoardScript.WarningKind) -> void:
	if wx < 400.0 or (wx >= BRIDGE_EXCLUSION_MIN_X and wx <= BRIDGE_EXCLUSION_MAX_X):
		return
	for lx in landmark_xs:
		if absf(wx - lx) < 550.0:
			return
	var parent: Node2D = get_chunk_cb.call(wx)
	if not is_instance_valid(parent):
		return
	var wb := IndianRoadSignBoardScript.new()
	wb.configure(IndianRoadSignBoardScript.SignType.WARNING, label_txt, "", "", "", kind, false, -88.0, 0.0)
	wb.position = Vector2(wx, terrain.call("get_height_at", wx))
	parent.add_child(wb)

static func _add_prop(parent: Node2D, tex: Texture2D, target_h: float, x: float, y: float, z_idx: int) -> void:
	var spr := Sprite2D.new()
	spr.texture = tex
	var th := float(tex.get_height())
	if th > 0.0:
		var s := target_h / th
		spr.scale = Vector2(s, s)
	spr.centered = true
	spr.position = Vector2(x, y - target_h * 0.5 + 2.0)
	spr.z_index = z_idx
	parent.add_child(spr)
