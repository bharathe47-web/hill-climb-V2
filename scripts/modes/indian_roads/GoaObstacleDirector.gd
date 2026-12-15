class_name GoaObstacleDirector
extends RefCounted

## GoaObstacleDirector: Seeded, region-aware, difficulty-progressing randomized
## gameplay obstacle generator for the Goa route (North Goa -> South Goa, 1200m).
## Generates a complete, fair, non-overlapping obstacle layout once per run.

const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const IndianRoadObstacleDirectorScript = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")
const ShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")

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
				[ObstacleType.SPEED_BREAKER, 50],
				[ObstacleType.TRAFFIC_CONE, 25],
				[ObstacleType.ROADWORK_BARRICADE, 25]
			]
		"central_goa":
			table = [
				[ObstacleType.SPEED_BREAKER, 36],
				[ObstacleType.TRAFFIC_CONE, 24],
				[ObstacleType.POTHOLE, 24],
				[ObstacleType.ROADWORK_BARRICADE, 16]
			]
		"east_goa":
			table = [
				[ObstacleType.FALLEN_BRANCH, 44],
				[ObstacleType.SPEED_BREAKER, 30],
				[ObstacleType.POTHOLE, 26]
			]
		_: # south_goa
			table = [
				[ObstacleType.SPEED_BREAKER, 40],
				[ObstacleType.POTHOLE, 30],
				[ObstacleType.TRAFFIC_CONE, 30]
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
	return ObstacleType.SPEED_BREAKER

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
				pass
			ObstacleType.SMALL_STONE, ObstacleType.MEDIUM_ROCK, ObstacleType.ROCK_CLUSTER:
				# Small stone & rock obstacles removed per gameplay update
				continue
			ObstacleType.POTHOLE:
				_spawn_pothole_visual(parent, ox, oy)
			ObstacleType.FALLEN_BRANCH:
				_spawn_branch(parent, ox, oy)
			ObstacleType.ROADWORK_BARRICADE:
				if tex_barricade:
					_add_prop(parent, tex_barricade, 48.0, ox, oy, -1)
				if tex_cone:
					_add_prop(parent, tex_cone, 28.0, ox - 85.0, terrain.call("get_height_at", ox - 85.0), -1)
					_add_prop(parent, tex_cone, 28.0, ox + 85.0, terrain.call("get_height_at", ox + 85.0), -1)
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
	ShadowHelper.attach_shadow(vis, Vector2(2.0, 2.5), 74.0, 8.5, 0.28, 0, true, true)
	vis.draw.connect(func():
		vis.draw_polygon(PackedVector2Array([
			Vector2(-33.0, 2.0), Vector2(-20.0, -4.0), Vector2(0.0, -7.5),
			Vector2(20.0, -4.0), Vector2(33.0, 2.0)
		]), PackedColorArray([
			Color(0.20, 0.22, 0.25, 1.0), Color(0.26, 0.28, 0.31, 1.0), Color(0.22, 0.24, 0.27, 1.0),
			Color(0.14, 0.16, 0.18, 1.0), Color(0.10, 0.12, 0.14, 1.0)
		]))
		for sx in [-18.0, -6.0, 6.0, 18.0]:
			var col_s := Color(1.0, 0.85, 0.18, 1.0) if sx < 0.0 else Color(0.84, 0.64, 0.08, 1.0)
			vis.draw_line(Vector2(sx, -5.0), Vector2(sx + 4.0, 1.5), col_s, 3.2)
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
	ShadowHelper.attach_shadow(vis, Vector2(2.0, radius * 0.55), radius * 2.8, radius * 0.85, 0.35, 0, true, true)
	vis.draw.connect(func():
		vis.draw_circle(Vector2.ZERO, radius, col.darkened(0.26))
		vis.draw_circle(Vector2(-radius * 0.12, -radius * 0.12), radius * 0.85, col)
		vis.draw_circle(Vector2(-radius * 0.28, -radius * 0.28), radius * 0.52, col.lightened(0.24))
		vis.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 12, col.darkened(0.38), 1.2)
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
	ShadowHelper.attach_shadow(vis, Vector2(3.0, 2.5), half_w * 2.5, height * 0.65, 0.36, 0, true, true)
	vis.draw.connect(func():
		vis.draw_polygon(pts, PackedColorArray([
			col, col.lightened(0.14), col.lightened(0.18), col.darkened(0.18), col.darkened(0.30)
		]))
		vis.draw_colored_polygon(PackedVector2Array([
			pts[1], pts[2], Vector2(0.0, -height * 0.25), Vector2(-half_w * 0.4, -height * 0.15)
		]), col.lightened(0.25))
		vis.draw_colored_polygon(PackedVector2Array([
			Vector2(0.0, -height * 0.25), pts[3], pts[4], Vector2(0.0, 2.0)
		]), col.darkened(0.30))
		vis.draw_polyline(pts, col.darkened(0.38), 1.3, true)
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
	ShadowHelper.attach_shadow(vis, Vector2(3.0, 2.0), 62.0, 12.0, 0.34, 0, true, true)
	vis.draw.connect(func():
		vis.draw_line(Vector2(-28.0, -1.5), Vector2(26.0, -4.5), Color(0.24, 0.14, 0.07, 1.0), 7.0, true)
		vis.draw_line(Vector2(-26.0, -3.5), Vector2(25.0, -6.5), Color(0.46, 0.30, 0.16, 1.0), 2.5, true)
		vis.draw_line(Vector2(6.0, -4.0), Vector2(20.0, -14.0), Color(0.30, 0.18, 0.10, 1.0), 3.5, true)
		vis.draw_circle(Vector2(21.5, -13.0), 6.2, Color(0.11, 0.32, 0.14, 0.95))
		vis.draw_circle(Vector2(20.5, -15.0), 5.0, Color(0.22, 0.56, 0.25, 0.95))
		vis.draw_circle(Vector2(-17.5, -5.0), 5.2, Color(0.12, 0.36, 0.16, 0.95))
		vis.draw_circle(Vector2(-18.5, -7.0), 4.0, Color(0.24, 0.60, 0.27, 0.95))
	)
	body.add_child(vis)
	parent.add_child(body)

static func _spawn_pothole_visual(parent: Node2D, x: float, y: float) -> void:
	var vis := Node2D.new()
	vis.name = "GoaPothole"
	vis.position = Vector2(x, y + 6.0)
	vis.z_index = 1
	vis.draw.connect(func():
		vis.draw_circle(Vector2.ZERO, 14.0, Color(0.09, 0.10, 0.12, 0.96))
		vis.draw_arc(Vector2.ZERO, 14.0, PI, TAU, 10, Color(0.04, 0.04, 0.05, 0.95), 2.2)
		vis.draw_arc(Vector2.ZERO, 14.0, 0.0, PI, 10, Color(0.46, 0.44, 0.40, 0.88), 1.6)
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
	var s := 1.0
	var th := float(tex.get_height())
	if th > 0.0:
		s = target_h / th
		spr.scale = Vector2(s, s)
	var vis_w := maxf(20.0, float(tex.get_width()) * s)
	ShadowHelper.attach_shadow(parent, Vector2(x + 2.5, y + 2.0), clampf(vis_w * 0.84, 20.0, 120.0), clampf(vis_w * 0.18, 6.5, 16.0), 0.34, z_idx, false, false)
	spr.centered = true
	spr.position = Vector2(x, y - target_h * 0.5 + 2.0)
	spr.z_index = z_idx
	spr.material = ShadowHelper.get_shared_prop_depth_material()
	parent.add_child(spr)
