class_name IndianRoadObstacleDirector
extends RefCounted

## Unified seeded obstacle & speed-breaker director for all 6 Indian Roads states.
## Generates reproducible, geography-appropriate, difficulty-progressed obstacles
## with 42-55 m IndianRoadSignBoard warning signs and tight StaticBody2D shapes.

const SignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")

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
			[ObstacleType.SPEED_BREAKER_SMALL, 30],
			[ObstacleType.SAND_DRIFT, 22],
			[ObstacleType.SMALL_STONE, 22],
			[ObstacleType.TRAFFIC_CONE, 14],
			[ObstacleType.POTHOLE_SMALL, 12],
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
			[ObstacleType.FALLEN_BRANCH, 26],
			[ObstacleType.MEDIUM_ROCK, 20],
			[ObstacleType.ROCK_CLUSTER, 18],
			[ObstacleType.POTHOLE_MEDIUM, 16],
			[ObstacleType.GRAVEL_PATCH, 12],
			[ObstacleType.SPEED_BREAKER_MEDIUM, 8],
		]
	else:
		# South Goa Palolem Beach coastal stretch
		return [
			[ObstacleType.SAND_DRIFT, 26],
			[ObstacleType.SPEED_BREAKER_MEDIUM, 22],
			[ObstacleType.SMALL_STONE, 18],
			[ObstacleType.GRAVEL_PATCH, 16],
			[ObstacleType.MEDIUM_ROCK, 10],
			[ObstacleType.ROADWORK_BARRICADE, 8],
		]


static func _get_state_weights(state_id: String, tier: int, dist_m: float = 0.0) -> Array:
	# Returns Array of [ObstacleType, weight] pairs tailored to state geography and difficulty tier.
	# tier 0 = Early (0-33%), tier 1 = Middle (33-68%), tier 2 = Final (68-93%)
	match state_id:
		"tamil_nadu":
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 32],
					[ObstacleType.SMALL_STONE, 20],
					[ObstacleType.POTHOLE_SMALL, 18],
					[ObstacleType.GRAVEL_PATCH, 14],
					[ObstacleType.TRAFFIC_CONE, 16],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 18],
					[ObstacleType.SPEED_BREAKER_MEDIUM, 18],
					[ObstacleType.SMALL_STONE, 12],
					[ObstacleType.MEDIUM_ROCK, 14],
					[ObstacleType.POTHOLE_SMALL, 10],
					[ObstacleType.POTHOLE_MEDIUM, 10],
					[ObstacleType.FALLEN_BRANCH, 10],
					[ObstacleType.ROADWORK_BARRICADE, 8],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 24],
					[ObstacleType.ROCK_CLUSTER, 18],
					[ObstacleType.MEDIUM_ROCK, 16],
					[ObstacleType.POTHOLE_MEDIUM, 16],
					[ObstacleType.FALLEN_BRANCH, 12],
					[ObstacleType.ROADWORK_BARRICADE, 14],
				]

		"goa":
			return _get_goa_region_weights(dist_m, tier)

		"kerala":
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 28],
					[ObstacleType.POTHOLE_SMALL, 22],
					[ObstacleType.FALLEN_BRANCH, 20],
					[ObstacleType.SMALL_STONE, 16],
					[ObstacleType.TRAFFIC_CONE, 14],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 14],
					[ObstacleType.SPEED_BREAKER_MEDIUM, 18],
					[ObstacleType.POTHOLE_MEDIUM, 18],
					[ObstacleType.FALLEN_BRANCH, 22],
					[ObstacleType.MEDIUM_ROCK, 14],
					[ObstacleType.GRAVEL_PATCH, 14],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 22],
					[ObstacleType.POTHOLE_MEDIUM, 22],
					[ObstacleType.FALLEN_BRANCH, 20],
					[ObstacleType.ROCK_CLUSTER, 16],
					[ObstacleType.ROADWORK_BARRICADE, 12],
					[ObstacleType.MEDIUM_ROCK, 8],
				]

		"rajasthan":
			# Arid desert & fort highways: sand drifts, gravel, desert stones, speed breakers, no tropical branches
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 26],
					[ObstacleType.SAND_DRIFT, 26],
					[ObstacleType.SMALL_STONE, 20],
					[ObstacleType.GRAVEL_PATCH, 16],
					[ObstacleType.TRAFFIC_CONE, 12],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 20],
					[ObstacleType.SAND_DRIFT, 24],
					[ObstacleType.MEDIUM_ROCK, 18],
					[ObstacleType.GRAVEL_PATCH, 14],
					[ObstacleType.POTHOLE_SMALL, 12],
					[ObstacleType.ROADWORK_BARRICADE, 12],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 22],
					[ObstacleType.SAND_DRIFT, 22],
					[ObstacleType.ROCK_CLUSTER, 22],
					[ObstacleType.POTHOLE_MEDIUM, 14],
					[ObstacleType.MEDIUM_ROCK, 10],
					[ObstacleType.ROADWORK_BARRICADE, 10],
				]

		"gujarat":
			# Salt-flat / Saurashtra NH: speed breakers, sand/salt drifts, gravel, stones, roadwork
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 30],
					[ObstacleType.SAND_DRIFT, 20],
					[ObstacleType.SMALL_STONE, 18],
					[ObstacleType.GRAVEL_PATCH, 16],
					[ObstacleType.TRAFFIC_CONE, 16],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 16],
					[ObstacleType.SPEED_BREAKER_MEDIUM, 22],
					[ObstacleType.SAND_DRIFT, 18],
					[ObstacleType.MEDIUM_ROCK, 14],
					[ObstacleType.POTHOLE_SMALL, 14],
					[ObstacleType.ROADWORK_BARRICADE, 16],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 26],
					[ObstacleType.SAND_DRIFT, 18],
					[ObstacleType.ROCK_CLUSTER, 18],
					[ObstacleType.POTHOLE_MEDIUM, 18],
					[ObstacleType.ROADWORK_BARRICADE, 20],
				]

		"telangana":
			# Deccan plateau: granite boulders, rock clusters, speed breakers, NH44 roadwork
			if tier == 0:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 28],
					[ObstacleType.SMALL_STONE, 24],
					[ObstacleType.GRAVEL_PATCH, 18],
					[ObstacleType.POTHOLE_SMALL, 16],
					[ObstacleType.TRAFFIC_CONE, 14],
				]
			elif tier == 1:
				return [
					[ObstacleType.SPEED_BREAKER_SMALL, 14],
					[ObstacleType.SPEED_BREAKER_MEDIUM, 20],
					[ObstacleType.MEDIUM_ROCK, 22],
					[ObstacleType.ROCK_CLUSTER, 14],
					[ObstacleType.POTHOLE_MEDIUM, 14],
					[ObstacleType.ROADWORK_BARRICADE, 16],
				]
			else:
				return [
					[ObstacleType.SPEED_BREAKER_MEDIUM, 22],
					[ObstacleType.ROCK_CLUSTER, 26],
					[ObstacleType.MEDIUM_ROCK, 18],
					[ObstacleType.POTHOLE_MEDIUM, 18],
					[ObstacleType.ROADWORK_BARRICADE, 16],
				]

		_:
			return [
				[ObstacleType.SPEED_BREAKER_SMALL, 30],
				[ObstacleType.SMALL_STONE, 25],
				[ObstacleType.POTHOLE_SMALL, 25],
				[ObstacleType.GRAVEL_PATCH, 20],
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


static func _needs_warning(obs_type: int) -> bool:
	return obs_type in [
		ObstacleType.SPEED_BREAKER_SMALL,
		ObstacleType.SPEED_BREAKER_MEDIUM,
		ObstacleType.MEDIUM_ROCK,
		ObstacleType.ROCK_CLUSTER,
		ObstacleType.POTHOLE_MEDIUM,
		ObstacleType.FALLEN_BRANCH,
		ObstacleType.SAND_DRIFT,
		ObstacleType.ROADWORK_BARRICADE,
	]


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
			var table: Array = _get_state_weights(state_id, tier, cursor_x * 0.01)
			var obs_type: int = _pick_weighted(rng, table)
			if not allow_decal_potholes and (obs_type == ObstacleType.POTHOLE_SMALL or obs_type == ObstacleType.POTHOLE_MEDIUM):
				obs_type = ObstacleType.GRAVEL_PATCH if tier == 0 else ObstacleType.MEDIUM_ROCK
			# Avoid repeating identical non-speed-breaker obstacle twice in a row
			if obs_type == last_type and rng.randf() < 0.7:
				obs_type = _pick_weighted(rng, table)
				if not allow_decal_potholes and (obs_type == ObstacleType.POTHOLE_SMALL or obs_type == ObstacleType.POTHOLE_MEDIUM):
					obs_type = ObstacleType.GRAVEL_PATCH if tier == 0 else ObstacleType.MEDIUM_ROCK
			if sb_count == 0 and progress >= 0.42:
				obs_type = ObstacleType.SPEED_BREAKER_MEDIUM if tier >= 1 else ObstacleType.SPEED_BREAKER_SMALL
			if obs_type == ObstacleType.SPEED_BREAKER_SMALL or obs_type == ObstacleType.SPEED_BREAKER_MEDIUM:
				sb_count += 1
			last_type = obs_type

			var obs_scale: float = rng.randf_range(0.92, 1.14)
			var variant: int = rng.randi_range(0, 3)

			var warn_x: float = cursor_x - rng.randf_range(4200.0, 5500.0)
			var has_warn: bool = false
			if state_id == "telangana":
				# Telangana: enforce 45-60 m warning lead (4500-5500 px inside test bounds) with clear-placement validation
				var candidate_leads: Array[float] = [
					clampf(rng.randf_range(4500.0, 5500.0), 4500.0, 5500.0),
					4500.0, 4800.0, 5150.0, 5480.0
				]
				var tg_hazards: Array[float] = [1000.0, 29500.0, 36000.0, 68200.0, 69500.0]
				for cl in candidate_leads:
					var cw_x: float = cursor_x - cl
					if not _needs_warning(obs_type) or cw_x < 3200.0 or _in_bridge_span(cw_x, bridge_spans):
						continue
					if absf(cw_x - last_warning_x) < 2600.0:
						continue
					var clear_w := true
					for lx in landmark_xs:
						if absf(cw_x - float(lx)) < 750.0:
							clear_w = false
							break
					if clear_w:
						for wpx in waypoint_xs:
							if absf(cw_x - float(wpx)) < 850.0:
								clear_w = false
								break
					if clear_w:
						for hx in tg_hazards:
							if absf(cw_x - hx) < 550.0:
								clear_w = false
								break
					if clear_w:
						warn_x = cw_x
						has_warn = true
						last_warning_x = warn_x
						break
			elif _needs_warning(obs_type) and warn_x >= 3200.0 and not _in_bridge_span(warn_x, bridge_spans):
				if absf(warn_x - last_warning_x) >= 2600.0:
					has_warn = true
					last_warning_x = warn_x

			var entry := {
				"x": snappedf(cursor_x, 1.0),
				"type": obs_type,
				"tier": tier,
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
		var ground_y: float = terrain.get_terrain_y_at(obs_x) if has_terrain_y else (terrain.get_height_at(obs_x) if has_rj_height_y else 0.0)
		var slope_ang: float = clampf(terrain.get_slope_angle_at(obs_x) if has_slope else (((terrain.get_height_at(obs_x + 20.0) - terrain.get_height_at(obs_x - 20.0)) / 40.0) if has_rj_height_y else 0.0), -0.62, 0.62)

		match obs_type:
			ObstacleType.SPEED_BREAKER_SMALL, ObstacleType.SPEED_BREAKER_MEDIUM:
				var is_med := (obs_type == ObstacleType.SPEED_BREAKER_MEDIUM)
				parent_node.add_child(_build_speed_breaker_marking(obs_x, ground_y, slope_ang, is_med))
			ObstacleType.POTHOLE_SMALL, ObstacleType.POTHOLE_MEDIUM:
				var is_med_p := (obs_type == ObstacleType.POTHOLE_MEDIUM)
				parent_node.add_child(_build_pothole_decal(obs_x, ground_y, slope_ang, is_med_p))
			ObstacleType.SMALL_STONE, ObstacleType.MEDIUM_ROCK, ObstacleType.ROCK_CLUSTER:
				parent_node.add_child(_build_rock_obstacle(obs_x, ground_y, slope_ang, obs_type, obs_scale, state_id, variant))
			ObstacleType.FALLEN_BRANCH:
				parent_node.add_child(_build_fallen_branch(obs_x, ground_y, slope_ang, obs_scale))
			ObstacleType.SAND_DRIFT, ObstacleType.GRAVEL_PATCH:
				var is_sand := (obs_type == ObstacleType.SAND_DRIFT)
				parent_node.add_child(_build_surface_patch(obs_x, ground_y, slope_ang, is_sand, obs_scale, state_id))
			ObstacleType.ROADWORK_BARRICADE:
				parent_node.add_child(_build_roadwork_barricade(obs_x, ground_y, slope_ang, obs_scale))
			ObstacleType.TRAFFIC_CONE:
				parent_node.add_child(_build_traffic_cone(obs_x, ground_y, slope_ang, obs_scale))

		if bool(item.get("has_warning", false)):
			var warn_x: float = float(item.get("warning_x", obs_x - 4600.0))
			var warn_parent: Node2D = _resolve_parent_container(terrain, state_id, warn_x)
			var warn_y: float = terrain.get_terrain_y_at(warn_x) if has_terrain_y else (terrain.get_height_at(warn_x) if has_rj_height_y else ground_y)
			var sign_node := SignBoardScript.new()
			var txt: Dictionary = _warning_text_for(obs_type)
			sign_node.configure(
				SignBoardScript.SignType.WARNING,
				txt["title"],
				txt["sub"],
				"",
				"",
				_warning_kind_for(obs_type),
				false,
				-90.0,
				0.0
			)
			sign_node.position = Vector2(warn_x, warn_y + 4.0)
			sign_node.z_index = -1
			warn_parent.add_child(sign_node)


static func _build_speed_breaker_marking(x: float, y: float, slope: float, is_medium: bool) -> Node2D:
	var node := _SpeedBreakerVisual.new()
	node.position = Vector2(x, y)
	node.rotation = slope
	node.is_medium = is_medium
	node.z_index = 2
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
	var base_color := Color(0.42, 0.41, 0.40) if is_granite else (Color(0.58, 0.44, 0.30) if is_sandstone else Color(0.36, 0.31, 0.28))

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
		body.add_child(vis_m)

	else:
		# ROCK_CLUSTER: 3 low-profile stones spaced cleanly so tires roll over them
		var offsets := [-24.0, 0.0, 26.0]
		var radii := [9.0 * obs_scale, 13.5 * obs_scale, 10.5 * obs_scale]
		var rock_list: Array = []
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
		var vis_c := _RockVisual.new()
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
	root.add_child(vis)

	# Small embedded bump pebbles for gravel patches so tires feel subtle texture
	if not is_sand:
		var bump := StaticBody2D.new()
		bump.collision_layer = 1
		bump.collision_mask = 0
		for bx in [-18.0, 14.0]:
			var col := CollisionShape2D.new()
			var sh := CircleShape2D.new()
			sh.radius = 6.5 * obs_scale
			col.shape = sh
			col.position = Vector2(bx * obs_scale, -2.5)
			bump.add_child(col)
		root.add_child(bump)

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
	body.add_child(vis)
	return body


class _SpeedBreakerVisual extends Node2D:
	var is_medium: bool = false

	func _draw() -> void:
		var half_w: float = 52.0 if is_medium else 44.0
		var arch_h: float = 12.0 if is_medium else 8.0
		var pts := PackedVector2Array()
		for i in range(13):
			var t: float = float(i) / 12.0
			var px: float = lerpf(-half_w, half_w, t)
			var py: float = -arch_h * sin(t * PI)
			pts.append(Vector2(px, py))
		var poly := PackedVector2Array(pts)
		poly.append(Vector2(half_w, 6.0))
		poly.append(Vector2(-half_w, 6.0))
		draw_colored_polygon(poly, Color(0.16, 0.16, 0.18))

		# Yellow-and-black diagonal warning markings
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
				draw_colored_polygon(strip, Color(0.98, 0.78, 0.08))

		# Reflective cat-eye studs along crown
		for cx in [-half_w * 0.55, 0.0, half_w * 0.55]:
			var cy: float = -arch_h * sin(((cx + half_w) / (2.0 * half_w)) * PI)
			draw_circle(Vector2(cx, cy + 1.5), 2.2, Color(1.0, 0.92, 0.55))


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
		draw_colored_polygon(outer, Color(0.24, 0.22, 0.20, 0.85))
		draw_colored_polygon(inner, Color(0.11, 0.10, 0.09, 0.95))
		# Cracked rim highlight
		draw_polyline(outer, Color(0.45, 0.42, 0.38, 0.7), 1.5, true)


class _RockVisual extends Node2D:
	var rocks: Array = []

	func _draw() -> void:
		for rk in rocks:
			var off: Vector2 = rk["offset"]
			var rx: float = float(rk["rx"])
			var ry: float = float(rk["ry"])
			var col: Color = rk["color"]
			var pts := PackedVector2Array()
			for i in range(9):
				var a: float = (float(i) / 9.0) * TAU
				var jag: float = 0.86 + 0.22 * absf(sin(float(i) * 1.9))
				pts.append(off + Vector2(cos(a) * rx * jag, sin(a) * ry * jag))
			draw_colored_polygon(pts, col)
			# Top highlight facet
			var hi := PackedVector2Array([
				off + Vector2(-rx * 0.5, -ry * 0.2),
				off + Vector2(0.0, -ry * 0.85),
				off + Vector2(rx * 0.45, -ry * 0.25),
				off + Vector2(0.0, 0.0),
			])
			draw_colored_polygon(hi, col.lightened(0.20))
			draw_polyline(pts, col.darkened(0.35), 1.4, true)


class _BranchVisual extends Node2D:
	var branch_scale: float = 1.0

	func _draw() -> void:
		var s: float = branch_scale
		var trunk := PackedVector2Array([
			Vector2(-28.0 * s, 2.0),
			Vector2(-24.0 * s, -7.0 * s),
			Vector2(26.0 * s, -9.0 * s),
			Vector2(30.0 * s, 1.0),
		])
		draw_colored_polygon(trunk, Color(0.35, 0.22, 0.12))
		draw_line(Vector2(-20.0 * s, -4.0 * s), Vector2(22.0 * s, -5.0 * s), Color(0.48, 0.32, 0.18), 2.0)
		# Small side twigs & leaves
		draw_line(Vector2(6.0 * s, -6.0 * s), Vector2(18.0 * s, -17.0 * s), Color(0.32, 0.20, 0.10), 2.5)
		draw_circle(Vector2(19.0 * s, -18.0 * s), 6.0 * s, Color(0.22, 0.48, 0.18))
		draw_circle(Vector2(13.0 * s, -15.0 * s), 5.0 * s, Color(0.28, 0.56, 0.22))


class _SurfacePatchVisual extends Node2D:
	var is_sand: bool = true
	var patch_scale: float = 1.0
	var is_salt_sand: bool = false

	func _draw() -> void:
		var w: float = 54.0 * patch_scale
		var col: Color = Color(0.86, 0.74, 0.48, 0.88) if is_sand else Color(0.46, 0.42, 0.36, 0.85)
		if is_salt_sand and is_sand:
			col = Color(0.90, 0.88, 0.82, 0.90)
		var pts := PackedVector2Array([
			Vector2(-w, 4.0),
			Vector2(-w * 0.6, -4.0),
			Vector2(0.0, -5.0),
			Vector2(w * 0.65, -3.5),
			Vector2(w, 4.0),
		])
		draw_colored_polygon(pts, col)
		for i in range(-3, 4):
			var px: float = float(i) * 12.0 * patch_scale
			draw_circle(Vector2(px, -1.0), 2.0, col.darkened(0.22))


class _BarricadeVisual extends Node2D:
	var barricade_scale: float = 1.0

	func _draw() -> void:
		var s: float = barricade_scale
		# Two A-frame legs
		draw_line(Vector2(-18.0 * s, 2.0), Vector2(-10.0 * s, -22.0 * s), Color(0.22, 0.22, 0.24), 3.0)
		draw_line(Vector2(18.0 * s, 2.0), Vector2(10.0 * s, -22.0 * s), Color(0.22, 0.22, 0.24), 3.0)
		# Horizontal orange-white striped board
		var board := Rect2(-22.0 * s, -22.0 * s, 44.0 * s, 10.0 * s)
		draw_rect(board, Color(0.95, 0.42, 0.08))
		draw_rect(Rect2(-11.0 * s, -22.0 * s, 11.0 * s, 10.0 * s), Color(0.96, 0.96, 0.96))
		draw_rect(Rect2(11.0 * s, -22.0 * s, 11.0 * s, 10.0 * s), Color(0.96, 0.96, 0.96))
		draw_rect(board, Color(0.15, 0.15, 0.15), false, 1.4)


class _ConeVisual extends Node2D:
	var cone_scale: float = 1.0

	func _draw() -> void:
		var s: float = cone_scale
		draw_rect(Rect2(-11.0 * s, -3.0 * s, 22.0 * s, 4.0 * s), Color(0.16, 0.16, 0.18))
		var cone := PackedVector2Array([
			Vector2(-8.0 * s, -3.0 * s),
			Vector2(-2.5 * s, -23.0 * s),
			Vector2(2.5 * s, -23.0 * s),
			Vector2(8.0 * s, -3.0 * s),
		])
		draw_colored_polygon(cone, Color(0.96, 0.38, 0.06))
		var stripe := PackedVector2Array([
			Vector2(-5.5 * s, -11.0 * s),
			Vector2(-4.0 * s, -16.0 * s),
			Vector2(4.0 * s, -16.0 * s),
			Vector2(5.5 * s, -11.0 * s),
		])
		draw_colored_polygon(stripe, Color(0.98, 0.98, 0.98))
		draw_polyline(cone, Color(0.2, 0.1, 0.05), 1.2, true)
