class_name IndianRoadObstacleDirector
extends RefCounted

## Unified seeded obstacle & speed-breaker director for all 6 Indian Roads states.
## Generates reproducible, geography-appropriate, difficulty-progressed obstacles
## with 42-55 m IndianRoadSignBoard warning signs and tight StaticBody2D shapes.

const SignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const ShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")
const ConfigScript = preload("res://scripts/modes/indian_roads/ObstacleConfigRegistry.gd")

enum ObstacleType {
	SPEED_BREAKER_SMALL = 0,
	SPEED_BREAKER_MEDIUM = 1,
	SMALL_STONE = 2,
	MEDIUM_ROCK = 3,
	ROCK_CLUSTER = 4,
	POTHOLE_SMALL = 5,
	POTHOLE_MEDIUM = 6,
	FALLEN_BRANCH = 7,
	SAND_DRIFT = 8,
	GRAVEL_PATCH = 9,
	ROADWORK_BARRICADE = 10,
	TRAFFIC_CONE = 11,
}

const SPEED_BREAKER_SMALL_HEIGHT: float = 8.5
const SPEED_BREAKER_MEDIUM_HEIGHT: float = 13.0
const POTHOLE_SMALL_DEPTH: float = 5.5
const POTHOLE_MEDIUM_DEPTH: float = 8.5

static var _next_run_seed: int = 0


static func set_next_run_seed(seed_val: int) -> void:
	_next_run_seed = seed_val


static func consume_run_seed() -> int:
	if _next_run_seed != 0:
		var s := _next_run_seed
		_next_run_seed = 0
		return s
	var t := int(Time.get_ticks_usec()) ^ int(randi())
	if t == 0:
		t = 424242
	return abs(t)


static func get_bridge_spans(state_id: String) -> Array:
	match state_id:
		"tamil_nadu":
			return [Vector2(2100.0, 8900.0)]
		"goa":
			return [Vector2(73800.0, 79200.0)]
		"kerala":
			return [Vector2(65500.0, 75500.0)]
		_:
			return []


static func _in_bridge_span(x: float, spans: Array) -> bool:
	for sp in spans:
		if x >= sp.x and x <= sp.y:
			return true
	return false


static func _is_safe_x(
	x: float,
	total_length_px: float,
	bridge_spans: Array,
	landmark_xs: Array,
	waypoint_xs: Array,
	placed_xs: Array,
	min_gap_px: float,
	reserved_spans: Array = []
) -> bool:
	if x < 10500.0 or x > total_length_px - 9000.0:
		return false
	if _in_bridge_span(x, bridge_spans):
		return false
	for sp in reserved_spans:
		var v: Vector2 = sp
		if x >= v.x and x <= v.y:
			return false
	for lm_x in landmark_xs:
		if absf(x - float(lm_x)) < 1200.0:
			return false
	for wp_x in waypoint_xs:
		if absf(x - float(wp_x)) < 1600.0:
			return false
	for px in placed_xs:
		if absf(x - float(px)) < min_gap_px:
			return false
	return true


static func _get_goa_region_weights(dist_m: float, tier: int) -> Array:
	# Goa 4-region obstacle profiles: North Goa coast, Central Goa urban, East Goa forest/waterfall, South Goa beach
	if dist_m < 310.0:
		# North Goa coastal forts & Sinquerim
		return [
			[ObstacleType.SPEED_BREAKER_SMALL, 36],
			[ObstacleType.SAND_DRIFT, 30],
			[ObstacleType.TRAFFIC_CONE, 18],
			[ObstacleType.POTHOLE_SMALL, 16],
		]
	elif dist_m < 620.0:
		# Central Goa urban Panaji & Old Goa heritage
		return [
			[ObstacleType.SPEED_BREAKER_SMALL, 20],
			[ObstacleType.SPEED_BREAKER_MEDIUM, 24],
			[ObstacleType.ROADWORK_BARRICADE, 20],
			[ObstacleType.TRAFFIC_CONE, 16],
			[ObstacleType.POTHOLE_SMALL if tier == 0 else ObstacleType.POTHOLE_MEDIUM, 20],
		]
	elif dist_m < 900.0:
		# East Goa Western Ghats forest & Dudhsagar waterfall region
		return [
			[ObstacleType.FALLEN_BRANCH, 38],
			[ObstacleType.POTHOLE_MEDIUM, 26],
			[ObstacleType.GRAVEL_PATCH, 20],
			[ObstacleType.SPEED_BREAKER_MEDIUM, 16],
		]
	else:
		# South Goa Palolem Beach coastal stretch
		return [
			[ObstacleType.SAND_DRIFT, 34],
			[ObstacleType.SPEED_BREAKER_MEDIUM, 28],
			[ObstacleType.GRAVEL_PATCH, 24],
			[ObstacleType.ROADWORK_BARRICADE, 14],
		]


static func _get_state_weights(state_id: String, tier: int, dist_m: float = 0.0) -> Array:
	# Returns Array of [ObstacleType, weight] pairs tailored to state geography and difficulty tier.
	# tier 0 = Early (0-33%), tier 1 = Middle (33-68%), tier 2 = Final (68-93%)
	match state_id:
		"tamil_nadu":
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 38],
					[ObstacleType.POTHOLE_SMALL, 24],
					[ObstacleType.GRAVEL_PATCH, 18],
					[ObstacleType.TRAFFIC_CONE, 20],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 24],
					[ObstacleType.SPEED_BREAKER_MEDIUM, 24],
					[ObstacleType.POTHOLE_SMALL, 14],
					[ObstacleType.POTHOLE_MEDIUM, 14],
					[ObstacleType.FALLEN_BRANCH, 14],
					[ObstacleType.ROADWORK_BARRICADE, 10],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 34],
					[ObstacleType.POTHOLE_MEDIUM, 24],
					[ObstacleType.FALLEN_BRANCH, 20],
					[ObstacleType.ROADWORK_BARRICADE, 22],
				]

		"goa":
			return _get_goa_region_weights(dist_m, tier)

		"kerala":
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 34],
					[ObstacleType.POTHOLE_SMALL, 26],
					[ObstacleType.FALLEN_BRANCH, 24],
					[ObstacleType.TRAFFIC_CONE, 16],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 18],
					[ObstacleType.SPEED_BREAKER_MEDIUM, 22],
					[ObstacleType.POTHOLE_MEDIUM, 22],
					[ObstacleType.FALLEN_BRANCH, 24],
					[ObstacleType.GRAVEL_PATCH, 14],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 28],
					[ObstacleType.POTHOLE_MEDIUM, 28],
					[ObstacleType.FALLEN_BRANCH, 26],
					[ObstacleType.ROADWORK_BARRICADE, 18],
				]

		"rajasthan":
			# Arid desert & fort highways: sand drifts, gravel, speed breakers, no stone obstacles
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 32],
					[ObstacleType.SAND_DRIFT, 32],
					[ObstacleType.GRAVEL_PATCH, 22],
					[ObstacleType.TRAFFIC_CONE, 14],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 26],
					[ObstacleType.SAND_DRIFT, 30],
					[ObstacleType.GRAVEL_PATCH, 18],
					[ObstacleType.POTHOLE_SMALL, 14],
					[ObstacleType.ROADWORK_BARRICADE, 12],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 30],
					[ObstacleType.SAND_DRIFT, 32],
					[ObstacleType.POTHOLE_MEDIUM, 22],
					[ObstacleType.ROADWORK_BARRICADE, 16],
				]

		"gujarat":
			# Salt-flat / Saurashtra NH: speed breakers, sand/salt drifts, gravel, roadwork
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 36],
					[ObstacleType.SAND_DRIFT, 26],
					[ObstacleType.GRAVEL_PATCH, 20],
					[ObstacleType.TRAFFIC_CONE, 18],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 20],
					[ObstacleType.SPEED_BREAKER_MEDIUM, 26],
					[ObstacleType.SAND_DRIFT, 22],
					[ObstacleType.POTHOLE_SMALL, 14],
					[ObstacleType.ROADWORK_BARRICADE, 18],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 32],
					[ObstacleType.SAND_DRIFT, 24],
					[ObstacleType.POTHOLE_MEDIUM, 22],
					[ObstacleType.ROADWORK_BARRICADE, 22],
				]

		"telangana":
			# Deccan plateau: speed breakers, gravel, potholes, NH44 roadwork (no road stones)
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 36],
					[ObstacleType.GRAVEL_PATCH, 24],
					[ObstacleType.POTHOLE_SMALL, 22],
					[ObstacleType.TRAFFIC_CONE, 18],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 24],
					[ObstacleType.SPEED_BREAKER_MEDIUM, 30],
					[ObstacleType.POTHOLE_MEDIUM, 22],
					[ObstacleType.ROADWORK_BARRICADE, 24],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 38],
					[ObstacleType.POTHOLE_MEDIUM, 32],
					[ObstacleType.ROADWORK_BARRICADE, 30],
				]

		_:
			return [
				[ObstacleType.SPEED_BREAKER_SMALL, 40],
				[ObstacleType.POTHOLE_SMALL, 32],
				[ObstacleType.GRAVEL_PATCH, 28],
			]


static func _pick_weighted(rng: RandomNumberGenerator, table: Array) -> int:
	var total_w: int = 0
	for entry in table:
		total_w += int(entry[1])
	var roll: int = rng.randi_range(0, maxi(1, total_w) - 1)
	var acc: int = 0
	for entry in table:
		acc += int(entry[1])
		if roll < acc:
			return int(entry[0])
	return int(table[0][0])


static func _needs_warning(_obs_type: int) -> bool:
	# Upcoming obstacle warning signboards removed game-wide
	return false


static func _warning_kind_for(obs_type: int) -> int:
	match obs_type:
		ObstacleType.SPEED_BREAKER_SMALL, ObstacleType.SPEED_BREAKER_MEDIUM:
			return SignBoardScript.WarningKind.SPEED_BREAKER
		ObstacleType.POTHOLE_SMALL, ObstacleType.POTHOLE_MEDIUM:
			return SignBoardScript.WarningKind.POTHOLE
		ObstacleType.ROADWORK_BARRICADE, ObstacleType.TRAFFIC_CONE:
			return SignBoardScript.WarningKind.ROAD_WORK
		_:
			return SignBoardScript.WarningKind.SHARP_CURVE


static func _warning_text_for(obs_type: int) -> Dictionary:
	match obs_type:
		ObstacleType.SPEED_BREAKER_SMALL:
			return {"title": "SPEED BREAKER", "sub": "AHEAD 45m"}
		ObstacleType.SPEED_BREAKER_MEDIUM:
			return {"title": "RAISED HUMP", "sub": "SLOW DOWN"}
		ObstacleType.POTHOLE_MEDIUM:
			return {"title": "ROUGH ROAD", "sub": "POTHOLES AHEAD"}
		ObstacleType.ROCK_CLUSTER, ObstacleType.MEDIUM_ROCK:
			return {"title": "LOOSE ROCKS", "sub": "DRIVE CAREFULLY"}
		ObstacleType.FALLEN_BRANCH:
			return {"title": "DEBRIS AHEAD", "sub": "WATCH ROAD"}
		ObstacleType.SAND_DRIFT:
			return {"title": "SAND DRIFT", "sub": "SLIPPERY PATCH"}
		ObstacleType.ROADWORK_BARRICADE:
			return {"title": "ROAD WORK", "sub": "SLOW DOWN"}
		_:
			return {"title": "CAUTION", "sub": "HAZARD AHEAD"}


static func generate_layout(
	state_id: String,
	total_length_px: float,
	landmark_xs: Array,
	waypoint_xs: Array,
	run_seed: int,
	reserved_spans: Array = [],
	allow_decal_potholes: bool = true
) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(run_seed) + hash(state_id)

	var bridge_spans: Array = get_bridge_spans(state_id)
	var layout: Array[Dictionary] = []
	var placed_xs: Array = []
	var last_warning_x: float = -10000.0
	var last_type: int = -1
	var sb_count: int = 0

	var cursor_x: float = rng.randf_range(12500.0, 15500.0)
	var end_limit_x: float = total_length_px - 9500.0

	while cursor_x < end_limit_x:
		var progress: float = clampf(cursor_x / maxf(1.0, total_length_px), 0.0, 1.0)
		var tier: int = 0
		var min_gap: float = 6800.0
		var step_min: float = 5800.0
		var step_max: float = 8200.0
		if progress >= 0.68:
			tier = 2
			min_gap = 4200.0
			step_min = 3800.0
			step_max = 5800.0
		elif progress >= 0.33:
			tier = 1
			min_gap = 5200.0
			step_min = 4500.0
			step_max = 6800.0

		if not _is_safe_x(cursor_x, total_length_px, bridge_spans, landmark_xs, waypoint_xs, placed_xs, min_gap, reserved_spans):
			if not reserved_spans.is_empty():
				cursor_x += 650.0
				continue
			cursor_x += rng.randf_range(step_min, step_max)
			continue

		if true:
			var is_upgraded: bool = not ConfigScript.is_state_excluded(state_id)
			var table: Array
			if is_upgraded:
				var diff_tier: int = ConfigScript.get_difficulty_for_progress(progress)
				table = ConfigScript.get_map_weighted_pool(state_id, diff_tier, cursor_x * 0.01)
				if table.is_empty():
					table = _get_state_weights(state_id, tier, cursor_x * 0.01)
			else:
				table = _get_state_weights(state_id, tier, cursor_x * 0.01)
			var obs_type: int = _pick_weighted(rng, table)
			if not allow_decal_potholes and (obs_type == ObstacleType.POTHOLE_SMALL or obs_type == ObstacleType.POTHOLE_MEDIUM):
				obs_type = ObstacleType.GRAVEL_PATCH if tier == 0 else ObstacleType.ROADWORK_BARRICADE
			# Avoid repeating identical non-speed-breaker obstacle twice in a row
			if obs_type == last_type and rng.randf() < 0.7:
				obs_type = _pick_weighted(rng, table)
				if not allow_decal_potholes and (obs_type == ObstacleType.POTHOLE_SMALL or obs_type == ObstacleType.POTHOLE_MEDIUM):
					obs_type = ObstacleType.GRAVEL_PATCH if tier == 0 else ObstacleType.ROADWORK_BARRICADE
			if obs_type in [ObstacleType.SMALL_STONE, ObstacleType.MEDIUM_ROCK, ObstacleType.ROCK_CLUSTER]:
				obs_type = ObstacleType.SPEED_BREAKER_SMALL if tier == 0 else ObstacleType.ROADWORK_BARRICADE
			if sb_count == 0 and progress >= 0.42:
				obs_type = ObstacleType.SPEED_BREAKER_MEDIUM if tier >= 1 else ObstacleType.SPEED_BREAKER_SMALL
			if obs_type == ObstacleType.SPEED_BREAKER_SMALL or obs_type == ObstacleType.SPEED_BREAKER_MEDIUM:
				sb_count += 1
			last_type = obs_type

			var obs_scale: float = rng.randf_range(0.92, 1.14)
			var variant: int = rng.randi_range(0, 3)

			var warn_x: float = cursor_x - rng.randf_range(4200.0, 5500.0)
			var has_warn: bool = false

			var entry := {
				"x": snappedf(cursor_x, 1.0),
				"type": obs_type,
				"tier": tier,
				"diff_tier": ConfigScript.get_difficulty_for_progress(progress) if is_upgraded else tier,
				"scale": obs_scale,
				"variant": variant,
				"has_warning": has_warn,
				"warning_x": snappedf(warn_x, 1.0),
			}
			layout.append(entry)
			placed_xs.append(cursor_x)

		cursor_x += rng.randf_range(step_min, step_max)

	return layout


static func _resolve_parent_container(terrain: Node2D, state_id: String, world_x: float) -> Node2D:
	var meta_key: String = ""
	var min_x: float = -1200.0
	var chunk_w: float = 4000.0
	match state_id:
		"goa":
			meta_key = "_goa_prop_chunks"
			chunk_w = 1600.0
		"kerala":
			meta_key = "_kerala_prop_chunks"
		"rajasthan":
			meta_key = "_rj_prop_chunks"
		"tamil_nadu":
			meta_key = "_tn_prop_chunks"
		"telangana":
			meta_key = "_tg_prop_chunks"
		"gujarat":
			meta_key = "_gujarat_prop_chunks"
		_:
			meta_key = ""

	if meta_key != "" and terrain.has_meta(meta_key):
		var chunks: Array = terrain.get_meta(meta_key)
		if not chunks.is_empty():
			var idx: int = clampi(int(floor((world_x - min_x) / chunk_w)), 0, chunks.size() - 1)
			var chunk_node: Node2D = chunks[idx] as Node2D
			if chunk_node != null:
				return chunk_node

	var props: Node2D = terrain.get("props_container") as Node2D
	if props != null:
		return props
	return terrain


static func spawn_obstacles(terrain: Node2D, state_id: String, layout: Array) -> void:
	if terrain == null or layout.is_empty():
		return

	var has_terrain_y: bool = terrain.has_method("get_terrain_y_at")
	var has_rj_height_y: bool = (state_id in ["goa", "rajasthan", "gujarat", "kerala", "tamil_nadu", "telangana"] and terrain.has_method("get_height_at"))
	var has_slope: bool = terrain.has_method("get_slope_angle_at")

	for item in layout:
		var obs_x: float = float(item.get("x", 0.0))
		var obs_type: int = int(item.get("type", ObstacleType.SPEED_BREAKER_SMALL))
		var obs_scale: float = float(item.get("scale", 1.0))
		var variant: int = int(item.get("variant", 0))

		var parent_node: Node2D = _resolve_parent_container(terrain, state_id, obs_x)
		var sample_hw: float = 24.0
		match obs_type:
			ObstacleType.SPEED_BREAKER_SMALL, ObstacleType.SPEED_BREAKER_MEDIUM:
				sample_hw = 48.0
			ObstacleType.SAND_DRIFT, ObstacleType.GRAVEL_PATCH:
				sample_hw = 54.0 * obs_scale
			ObstacleType.FALLEN_BRANCH:
				sample_hw = 28.0 * obs_scale
			ObstacleType.ROADWORK_BARRICADE:
				sample_hw = 22.0 * obs_scale
			ObstacleType.TRAFFIC_CONE:
				sample_hw = 12.0 * obs_scale
			ObstacleType.POTHOLE_SMALL, ObstacleType.POTHOLE_MEDIUM:
				sample_hw = 32.0

		var y_mid: float = terrain.get_terrain_y_at(obs_x) if has_terrain_y else (terrain.get_height_at(obs_x) if has_rj_height_y else 0.0)
		var y_left: float = terrain.get_terrain_y_at(obs_x - sample_hw) if has_terrain_y else (terrain.get_height_at(obs_x - sample_hw) if has_rj_height_y else y_mid)
		var y_right: float = terrain.get_terrain_y_at(obs_x + sample_hw) if has_terrain_y else (terrain.get_height_at(obs_x + sample_hw) if has_rj_height_y else y_mid)
		var ground_y: float = maxf(y_mid, 0.5 * (y_left + y_right) + 1.0)
		var slope_ang: float = clampf(terrain.get_slope_angle_at(obs_x) if has_slope else (atan2(y_right - y_left, maxf(10.0, 2.0 * sample_hw)) if has_rj_height_y else 0.0), -0.58, 0.58)

		match obs_type:
			ObstacleType.SPEED_BREAKER_SMALL, ObstacleType.SPEED_BREAKER_MEDIUM:
				var is_med := (obs_type == ObstacleType.SPEED_BREAKER_MEDIUM)
				parent_node.add_child(_build_speed_breaker_marking(obs_x, ground_y, slope_ang, is_med))
			ObstacleType.POTHOLE_SMALL, ObstacleType.POTHOLE_MEDIUM:
				var is_med_p := (obs_type == ObstacleType.POTHOLE_MEDIUM)
				parent_node.add_child(_build_pothole_decal(obs_x, ground_y, slope_ang, is_med_p))
			ObstacleType.SMALL_STONE, ObstacleType.MEDIUM_ROCK, ObstacleType.ROCK_CLUSTER:
				# Small stone & rock obstacles removed per gameplay update
				continue
			ObstacleType.FALLEN_BRANCH:
				parent_node.add_child(_build_fallen_branch(obs_x, ground_y, slope_ang, obs_scale))
			ObstacleType.SAND_DRIFT, ObstacleType.GRAVEL_PATCH:
				var is_sand := (obs_type == ObstacleType.SAND_DRIFT)
				parent_node.add_child(_build_surface_patch(obs_x, ground_y, slope_ang, is_sand, obs_scale, state_id))
			ObstacleType.ROADWORK_BARRICADE:
				parent_node.add_child(_build_roadwork_barricade(obs_x, ground_y, slope_ang, obs_scale))
			ObstacleType.TRAFFIC_CONE:
				parent_node.add_child(_build_traffic_cone(obs_x, ground_y, slope_ang, obs_scale))


static func _build_speed_breaker_marking(x: float, y: float, slope: float, is_medium: bool) -> Node2D:
	var node := _SpeedBreakerVisual.new()
	node.position = Vector2(x, y)
	node.rotation = slope
	node.is_medium = is_medium
	node.z_index = 2
	var sh_w := 112.0 if is_medium else 94.0
	ShadowHelper.attach_shadow(node, Vector2(2.5, 4.5), sh_w, 10.5, 0.30, 0, true, true)
	return node


static func _build_pothole_decal(x: float, y: float, slope: float, is_medium: bool) -> Node2D:
	var node := _PotholeVisual.new()
	node.position = Vector2(x, y)
	node.rotation = slope
	node.is_medium = is_medium
	node.z_index = 2
	return node


static func _build_rock_obstacle(
	x: float,
	y: float,
	slope: float,
	obs_type: int,
	obs_scale: float,
	state_id: String,
	variant: int
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(x, y)
	body.rotation = slope
	body.collision_layer = 1
	body.collision_mask = 0
	body.z_index = 4

	var is_granite := state_id in ["telangana", "tamil_nadu"]
	var is_sandstone := state_id in ["rajasthan", "gujarat"]
	var base_color := Color(0.50, 0.49, 0.47) if is_granite else (Color(0.64, 0.50, 0.34) if is_sandstone else Color(0.47, 0.43, 0.40))

	if obs_type == ObstacleType.SMALL_STONE:
		var r: float = 10.0 * obs_scale
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = r
		col.shape = shape
		col.position = Vector2(0.0, -r * 0.45)
		body.add_child(col)

		var vis := _RockVisual.new()
		vis.rocks = [{"offset": Vector2(0.0, -r * 0.35), "rx": r * 1.15, "ry": r * 0.72, "color": base_color}]
		ShadowHelper.attach_shadow(vis, Vector2(2.5, 2.5), r * 2.9, r * 0.90, 0.36, 0, true, true)
		body.add_child(vis)

	elif obs_type == ObstacleType.MEDIUM_ROCK:
		var r_m: float = 15.0 * obs_scale
		var col_m := CollisionShape2D.new()
		var shape_m := CircleShape2D.new()
		shape_m.radius = r_m
		col_m.shape = shape_m
		col_m.position = Vector2(0.0, -r_m * 0.42)
		body.add_child(col_m)

		var vis_m := _RockVisual.new()
		vis_m.rocks = [
			{"offset": Vector2(0.0, -r_m * 0.35), "rx": r_m * 1.25, "ry": r_m * 0.78, "color": base_color},
			{"offset": Vector2(-r_m * 0.9, -3.0), "rx": r_m * 0.52, "ry": r_m * 0.38, "color": base_color.darkened(0.12)},
		]
		ShadowHelper.attach_shadow(vis_m, Vector2(3.5, 2.5), r_m * 3.1, r_m * 0.92, 0.38, 0, true, true)
		ShadowHelper.attach_shadow(vis_m, Vector2(-r_m * 0.9 + 2.0, 2.0), r_m * 1.45, r_m * 0.55, 0.32, 0, true, true)
		body.add_child(vis_m)

	else:
		# ROCK_CLUSTER: 3 low-profile stones spaced cleanly so tires roll over them
		var offsets := [-24.0, 0.0, 26.0]
		var radii := [9.0 * obs_scale, 13.5 * obs_scale, 10.5 * obs_scale]
		var rock_list: Array = []
		var vis_c := _RockVisual.new()
		for i in range(3):
			var ri: float = radii[i]
			var xi: float = offsets[i] + float((variant + i) % 3 - 1) * 3.0
			var col_c := CollisionShape2D.new()
			var shape_c := CircleShape2D.new()
			shape_c.radius = ri
			col_c.shape = shape_c
			col_c.position = Vector2(xi, -ri * 0.42)
			body.add_child(col_c)
			rock_list.append({
				"offset": Vector2(xi, -ri * 0.35),
				"rx": ri * 1.22,
				"ry": ri * 0.75,
				"color": base_color.lightened(0.05 * float(i - 1)),
			})
			ShadowHelper.attach_shadow(vis_c, Vector2(xi + 2.2, 2.2), ri * 2.85, ri * 0.85, 0.35, 0, true, true)
		vis_c.rocks = rock_list
		body.add_child(vis_c)

	return body


static func _build_fallen_branch(x: float, y: float, slope: float, obs_scale: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(x, y)
	body.rotation = slope
	body.collision_layer = 1
	body.collision_mask = 0
	body.z_index = 4

	var col := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 7.5 * obs_scale
	cap.height = 54.0 * obs_scale
	col.shape = cap
	col.rotation = PI * 0.5 - 0.06
	col.position = Vector2(0.0, -4.5 * obs_scale)
	body.add_child(col)

	var vis := _BranchVisual.new()
	vis.branch_scale = obs_scale
	ShadowHelper.attach_shadow(vis, Vector2(3.0, 2.5), 64.0 * obs_scale, 13.0 * obs_scale, 0.35, 0, true, true)
	body.add_child(vis)
	return body


static func _build_surface_patch(x: float, y: float, slope: float, is_sand: bool, obs_scale: float, state_id: String) -> Node2D:
	var root := Node2D.new()
	root.position = Vector2(x, y)
	root.rotation = slope
	root.z_index = 2

	var vis := _SurfacePatchVisual.new()
	vis.is_sand = is_sand
	vis.patch_scale = obs_scale
	vis.is_salt_sand = (state_id == "gujarat")
	ShadowHelper.attach_shadow(vis, Vector2(4.0, 3.0), 114.0 * obs_scale, 11.5 * obs_scale, 0.24, 0, true, true)
	root.add_child(vis)

	return root


static func _build_roadwork_barricade(x: float, y: float, slope: float, obs_scale: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(x, y)
	body.rotation = slope
	body.collision_layer = 1
	body.collision_mask = 0
	body.z_index = 4

	# Smooth sloped low-profile collision so vehicle bumps over without snagging
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 12.5 * obs_scale
	col.shape = shape
	col.position = Vector2(0.0, -5.5 * obs_scale)
	body.add_child(col)

	var vis := _BarricadeVisual.new()
	vis.barricade_scale = obs_scale
	ShadowHelper.attach_shadow(vis, Vector2(3.5, 2.5), 52.0 * obs_scale, 12.0 * obs_scale, 0.36, 0, true, true)
	body.add_child(vis)
	return body


static func _build_traffic_cone(x: float, y: float, slope: float, obs_scale: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(x, y)
	body.rotation = slope
	body.collision_layer = 1
	body.collision_mask = 0
	body.z_index = 4

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 9.0 * obs_scale
	col.shape = shape
	col.position = Vector2(0.0, -4.0 * obs_scale)
	body.add_child(col)

	var vis := _ConeVisual.new()
	vis.cone_scale = obs_scale
	ShadowHelper.attach_shadow(vis, Vector2(2.5, 1.5), 28.0 * obs_scale, 8.5 * obs_scale, 0.36, 0, true, true)
	body.add_child(vis)
	return body


class _SpeedBreakerVisual extends Node2D:
	var is_medium: bool = false

	func _draw() -> void:
		var half_w: float = 52.0 if is_medium else 44.0
		var arch_h: float = 12.0 if is_medium else 8.0
		var poly := PackedVector2Array()
		var cols := PackedColorArray()
		for i in range(13):
			var t: float = float(i) / 12.0
			var px: float = lerpf(-half_w, half_w, t)
			var py: float = -arch_h * sin(t * PI)
			poly.append(Vector2(px, py))
			# Upper-left sun catches the left & crown; lower-right slope is shaded
			var lit := clampf(1.0 - t * 0.85, 0.0, 1.0) * sin(t * PI * 0.85 + 0.22)
			cols.append(Color(0.11, 0.11, 0.13).lerp(Color(0.28, 0.29, 0.32), lit))
		poly.append(Vector2(half_w, 6.0))
		cols.append(Color(0.08, 0.08, 0.10))
		poly.append(Vector2(-half_w, 6.0))
		cols.append(Color(0.14, 0.14, 0.16))
		draw_polygon(poly, cols)

		# Yellow-and-amber directional warning stripes (lit upper-left crown -> shaded right toe)
		var stripe_count: int = 5
		for s in range(stripe_count):
			if s % 2 == 0:
				var t0: float = float(s) / float(stripe_count)
				var t1: float = float(s + 1) / float(stripe_count)
				var x0: float = lerpf(-half_w + 4.0, half_w - 4.0, t0)
				var x1: float = lerpf(-half_w + 4.0, half_w - 4.0, t1)
				var y0: float = -arch_h * sin(t0 * PI)
				var y1: float = -arch_h * sin(t1 * PI)
				var strip := PackedVector2Array([
					Vector2(x0, y0),
					Vector2(x1, y1),
					Vector2(x1, y1 + 5.0),
					Vector2(x0, y0 + 5.0),
				])
				var sc0 := Color(1.0, 0.84, 0.16) if t0 < 0.5 else Color(0.92, 0.70, 0.06)
				var sc1 := Color(0.96, 0.78, 0.10) if t1 < 0.65 else Color(0.76, 0.54, 0.04)
				draw_polygon(strip, PackedColorArray([sc0, sc1, sc1.darkened(0.22), sc0.darkened(0.16)]))

		# Subtle sunlit crown rim + base contact groove
		draw_line(Vector2(-half_w + 6.0, -arch_h * 0.55), Vector2(0.0, -arch_h), Color(1.0, 0.96, 0.80, 0.25), 1.4, true)
		draw_line(Vector2(-half_w, 5.5), Vector2(half_w, 5.5), Color(0.04, 0.04, 0.05, 0.55), 1.5, true)

		# Reflective cat-eye studs along crown with dark sockets and specular glint
		for cx in [-half_w * 0.55, 0.0, half_w * 0.55]:
			var cy: float = -arch_h * sin(((cx + half_w) / (2.0 * half_w)) * PI)
			draw_circle(Vector2(cx + 0.5, cy + 2.0), 3.0, Color(0.06, 0.06, 0.08, 0.85))
			draw_circle(Vector2(cx, cy + 1.5), 2.2, Color(0.98, 0.86, 0.38))
			draw_circle(Vector2(cx - 0.6, cy + 0.9), 0.9, Color(1.0, 1.0, 0.95))


class _PotholeVisual extends Node2D:
	var is_medium: bool = false

	func _draw() -> void:
		var rx: float = 34.0 if is_medium else 26.0
		var ry: float = 7.5 if is_medium else 5.0
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in range(16):
			var a: float = (float(i) / 16.0) * TAU
			var jitter: float = 1.0 + 0.12 * sin(float(i) * 2.3)
			outer.append(Vector2(cos(a) * rx * jitter, sin(a) * ry * 0.5 + 3.0))
			inner.append(Vector2(cos(a) * rx * 0.68, sin(a) * ry * 0.35 + 4.5))
		draw_colored_polygon(outer, Color(0.24, 0.22, 0.20, 0.88))
		draw_colored_polygon(inner, Color(0.08, 0.08, 0.09, 0.96))
		# Upper-left inner overhang shadow + sunlit lower-right cavity lip
		var top_arc := PackedVector2Array()
		var bot_arc := PackedVector2Array()
		for i in range(9):
			var a_top := PI + (float(i) / 8.0) * PI * 0.85
			top_arc.append(Vector2(cos(a_top) * rx * 0.92, sin(a_top) * ry * 0.44 + 3.2))
			var a_bot := (float(i) / 8.0) * PI * 0.85
			bot_arc.append(Vector2(cos(a_bot) * rx * 0.94, sin(a_bot) * ry * 0.48 + 3.3))
		draw_polyline(top_arc, Color(0.04, 0.04, 0.05, 0.85), 2.4, true)
		draw_polyline(bot_arc, Color(0.56, 0.52, 0.46, 0.72), 1.6, true)


class _RockVisual extends Node2D:
	var rocks: Array = []

	func _draw() -> void:
		for rk in rocks:
			var off: Vector2 = rk["offset"]
			var rx: float = float(rk["rx"])
			var ry: float = float(rk["ry"])
			var col: Color = rk["color"]
			var pts := PackedVector2Array()
			var vcols := PackedColorArray()
			var facets := 7
			for i in range(facets):
				var a: float = PI + (float(i) / float(facets - 1)) * PI
				var jag: float = 0.88 + 0.18 * absf(sin(float(i) * 2.1 + rx * 0.1))
				var pt := off + Vector2(cos(a) * rx * jag, sin(a) * ry * 1.25 * jag)
				if i == 0:
					pt = off + Vector2(-rx * 0.96, ry * 0.56)
				elif i == facets - 1:
					pt = off + Vector2(rx * 0.96, ry * 0.56)
				pts.append(pt)
				var light_dot := clampf((-cos(a) * 0.65 - sin(a) * 0.76) * 0.5 + 0.5, 0.0, 1.0)
				vcols.append(col.darkened(0.24).lerp(col.lightened(0.26), light_dot))
			pts.append(off + Vector2(rx * 0.55, ry * 0.66))
			vcols.append(col.darkened(0.26))
			pts.append(off + Vector2(-rx * 0.55, ry * 0.66))
			vcols.append(col.darkened(0.22))
			draw_polygon(pts, vcols)
			# Angular shaded right fracture plane
			var shade_plane := PackedVector2Array([
				off + Vector2(rx * 0.04, -ry * 0.18),
				off + Vector2(rx * 0.86, ry * 0.06),
				off + Vector2(rx * 0.55, ry * 0.66),
				off + Vector2(-rx * 0.18, ry * 0.62),
			])
			draw_colored_polygon(shade_plane, col.darkened(0.25))
			# Crisp sunlit upper-left bevel facet + ridge highlight
			var hi := PackedVector2Array([
				off + Vector2(-rx * 0.78, -ry * 0.02),
				off + Vector2(-rx * 0.24, -ry * 0.98),
				off + Vector2(rx * 0.34, -ry * 0.52),
				off + Vector2(-rx * 0.04, -ry * 0.16),
			])
			draw_colored_polygon(hi, col.lightened(0.32))
			draw_line(off + Vector2(-rx * 0.62, -ry * 0.12), off + Vector2(-rx * 0.18, -ry * 0.86), col.lightened(0.45), 1.4, true)
			draw_line(off + Vector2(-rx * 0.10, -ry * 0.18), off + Vector2(rx * 0.34, ry * 0.28), col.darkened(0.36), 1.1, true)
			draw_line(off + Vector2(-rx * 0.65, ry * 0.60), off + Vector2(rx * 0.68, ry * 0.60), Color(0.05, 0.04, 0.03, 0.36), 1.4, true)


class _BranchVisual extends Node2D:
	var branch_scale: float = 1.0

	func _draw() -> void:
		var s: float = branch_scale
		# Cylindrical log trunk with sunlit top ridge and shaded underside
		var trunk := PackedVector2Array([
			Vector2(-28.0 * s, 2.0),
			Vector2(-24.0 * s, -7.0 * s),
			Vector2(26.0 * s, -9.0 * s),
			Vector2(30.0 * s, 1.0),
		])
		draw_polygon(trunk, PackedColorArray([
			Color(0.20, 0.12, 0.06),
			Color(0.42, 0.28, 0.15),
			Color(0.44, 0.29, 0.16),
			Color(0.18, 0.10, 0.05),
		]))
		# Bark highlight ridge + shaded underside groove + dark right end-cut oval
		draw_line(Vector2(-22.0 * s, -5.5 * s), Vector2(24.0 * s, -7.5 * s), Color(0.56, 0.40, 0.22), 2.0, true)
		draw_line(Vector2(-18.0 * s, -2.0 * s), Vector2(18.0 * s, -3.0 * s), Color(0.24, 0.14, 0.07), 1.4, true)
		draw_line(Vector2(-27.0 * s, 1.5), Vector2(29.0 * s, 1.0), Color(0.06, 0.04, 0.02, 0.50), 1.5, true)
		draw_circle(Vector2(28.0 * s, -4.0 * s), 3.6 * s, Color(0.62, 0.47, 0.28))
		draw_circle(Vector2(28.0 * s, -4.0 * s), 1.8 * s, Color(0.38, 0.25, 0.14))
		# Small side twig with 3-tone shaded leaves (shaded bottom -> mid -> upper-left highlight)
		draw_line(Vector2(6.0 * s, -6.0 * s), Vector2(18.0 * s, -17.0 * s), Color(0.28, 0.17, 0.08), 2.6, true)
		draw_line(Vector2(5.5 * s, -6.5 * s), Vector2(17.5 * s, -17.5 * s), Color(0.46, 0.31, 0.17), 1.1, true)
		draw_circle(Vector2(19.5 * s, -16.5 * s), 6.2 * s, Color(0.13, 0.32, 0.11))
		draw_circle(Vector2(13.0 * s, -14.5 * s), 5.2 * s, Color(0.16, 0.36, 0.13))
		draw_circle(Vector2(18.5 * s, -18.5 * s), 5.2 * s, Color(0.24, 0.52, 0.20))
		draw_circle(Vector2(12.2 * s, -16.0 * s), 4.2 * s, Color(0.30, 0.58, 0.23))
		draw_circle(Vector2(16.8 * s, -20.2 * s), 2.8 * s, Color(0.44, 0.72, 0.30, 0.90))


class _SurfacePatchVisual extends Node2D:
	var is_sand: bool = true
	var patch_scale: float = 1.0
	var is_salt_sand: bool = false

	func _draw() -> void:
		var w: float = 54.0 * patch_scale
		var col: Color = Color(0.86, 0.74, 0.48, 0.92) if is_sand else Color(0.46, 0.42, 0.36, 0.90)
		if is_salt_sand and is_sand:
			col = Color(0.90, 0.88, 0.82, 0.94)
		var pts := PackedVector2Array([
			Vector2(-w, 4.0),
			Vector2(-w * 0.6, -4.5),
			Vector2(-w * 0.08, -6.2),
			Vector2(w * 0.65, -3.5),
			Vector2(w, 4.0),
		])
		draw_polygon(pts, PackedColorArray([
			col.darkened(0.08),
			col.lightened(0.16),
			col.lightened(0.20),
			col.darkened(0.16),
			col.darkened(0.26),
		]))
		# Leeward right shade & sunlit upper-left ridge rim
		draw_line(Vector2(-w * 0.82, 1.5), Vector2(-w * 0.08, -5.6), col.lightened(0.28), 1.5, true)
		draw_line(Vector2(-w, 4.0), Vector2(w, 4.0), Color(0.06, 0.05, 0.04, 0.35), 1.4, true)
		# 2-tone textured pebbles / sand ripples instead of flat dots
		for i in range(-3, 4):
			var px: float = float(i) * 12.0 * patch_scale
			var py: float = -1.2 - (0.6 if (i % 2 == 0) else 0.0)
			draw_circle(Vector2(px + 0.6, py + 0.6), 2.1, col.darkened(0.32))
			draw_circle(Vector2(px, py), 1.9, col.lightened(0.14) if is_sand else col.darkened(0.12))


class _BarricadeVisual extends Node2D:
	var barricade_scale: float = 1.0

	func _draw() -> void:
		var s: float = barricade_scale
		# Rear A-frame legs (darker for spatial depth behind crossbeams)
		draw_line(Vector2(-15.5 * s, 1.5), Vector2(-9.0 * s, -21.0 * s), Color(0.14, 0.15, 0.17), 2.5, true)
		draw_line(Vector2(15.5 * s, 1.5), Vector2(9.0 * s, -21.0 * s), Color(0.14, 0.15, 0.17), 2.5, true)
		# Front A-frame legs with sunlit left bevel & dark under-board cast shadow
		draw_line(Vector2(-18.5 * s, 2.0), Vector2(-10.5 * s, -22.0 * s), Color(0.24, 0.25, 0.28), 3.2, true)
		draw_line(Vector2(-19.2 * s, 1.5), Vector2(-11.2 * s, -22.0 * s), Color(0.42, 0.44, 0.48, 0.75), 1.1, true)
		draw_line(Vector2(18.5 * s, 2.0), Vector2(10.5 * s, -22.0 * s), Color(0.19, 0.20, 0.23), 3.2, true)
		draw_rect(Rect2(-15.5 * s, -12.0 * s, 5.5 * s, 3.5 * s), Color(0.04, 0.04, 0.05, 0.45))
		draw_rect(Rect2(10.5 * s, -12.0 * s, 5.5 * s, 3.5 * s), Color(0.04, 0.04, 0.05, 0.45))

		# Horizontal orange-white striped board with top sun rim and bottom dark edge
		var board := Rect2(-22.0 * s, -22.0 * s, 44.0 * s, 10.0 * s)
		draw_rect(Rect2(board.position + Vector2(1.5, 2.0), board.size), Color(0.03, 0.03, 0.04, 0.28))
		draw_rect(board, Color(0.95, 0.42, 0.08))
		draw_rect(Rect2(-11.0 * s, -22.0 * s, 11.0 * s, 10.0 * s), Color(0.96, 0.96, 0.96))
		draw_rect(Rect2(11.0 * s, -22.0 * s, 11.0 * s, 10.0 * s), Color(0.86, 0.87, 0.89))
		# Top sun sheen + bottom shade gradient strip
		draw_rect(Rect2(-22.0 * s, -22.0 * s, 44.0 * s, 2.2 * s), Color(1.0, 0.98, 0.90, 0.34))
		draw_rect(Rect2(-22.0 * s, -14.5 * s, 44.0 * s, 2.5 * s), Color(0.06, 0.05, 0.04, 0.25))
		draw_rect(board, Color(0.14, 0.14, 0.16), false, 1.4)
		# Small amber hazard lamp on crown with highlight glint
		draw_circle(Vector2(0.0, -25.0 * s), 3.0 * s, Color(0.96, 0.56, 0.08))
		draw_circle(Vector2(-0.8 * s, -25.8 * s), 1.2 * s, Color(1.0, 0.94, 0.72))


class _ConeVisual extends Node2D:
	var cone_scale: float = 1.0

	func _draw() -> void:
		var s: float = cone_scale
		# Beveled dark rubber base (lit top-left edge, deep right shade)
		var base_rect := Rect2(-11.0 * s, -3.0 * s, 22.0 * s, 4.0 * s)
		draw_rect(base_rect, Color(0.14, 0.14, 0.16))
		draw_rect(Rect2(-11.0 * s, -3.0 * s, 12.0 * s, 1.5 * s), Color(0.28, 0.29, 0.32))
		draw_rect(Rect2(2.0 * s, -3.0 * s, 9.0 * s, 4.0 * s), Color(0.08, 0.08, 0.10))

		# Conical 3-tone cylindrical wrap (bright left highlight -> orange mid -> deep right shade)
		var cone := PackedVector2Array([
			Vector2(-8.0 * s, -3.0 * s),
			Vector2(-2.5 * s, -23.0 * s),
			Vector2(2.5 * s, -23.0 * s),
			Vector2(8.0 * s, -3.0 * s),
		])
		draw_polygon(cone, PackedColorArray([
			Color(1.0, 0.50, 0.12),
			Color(1.0, 0.56, 0.18),
			Color(0.76, 0.26, 0.04),
			Color(0.66, 0.21, 0.03),
		]))
		# Cylindrical sunlit sheen band just left of center axis
		draw_colored_polygon(PackedVector2Array([
			Vector2(-5.4 * s, -3.0 * s),
			Vector2(-1.8 * s, -23.0 * s),
			Vector2(-0.3 * s, -23.0 * s),
			Vector2(-1.4 * s, -3.0 * s),
		]), Color(1.0, 0.68, 0.30, 0.72))

		# Reflective white sleeve shaded smoothly left-to-right across the cone curvature
		var stripe := PackedVector2Array([
			Vector2(-5.5 * s, -11.0 * s),
			Vector2(-4.0 * s, -16.0 * s),
			Vector2(4.0 * s, -16.0 * s),
			Vector2(5.5 * s, -11.0 * s),
		])
		draw_polygon(stripe, PackedColorArray([
			Color(0.98, 0.99, 1.0),
			Color(1.0, 1.0, 1.0),
			Color(0.76, 0.80, 0.86),
			Color(0.72, 0.76, 0.82),
		]))
		draw_line(Vector2(-2.0 * s, -23.0 * s), Vector2(2.0 * s, -23.0 * s), Color(0.12, 0.12, 0.14), 1.6)
		draw_polyline(cone, Color(0.18, 0.09, 0.04, 0.9), 1.2, true)
