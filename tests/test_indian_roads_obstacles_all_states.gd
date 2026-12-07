extends SceneTree

const RouteRegistryScript = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const IndianRoadTerrainV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadTerrainV2.tscn")
const IndianRoadObstacleDirectorScript = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")
const IndianRoadsModeV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== TEST: Indian Roads 6-State Obstacle & Speed Breaker System ===")
	var states := ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"]

	# 1. Test all 6 states: layout generation, exclusions, state-appropriate types, speed-breaker elevation
	for state_id in states:
		var route = RouteRegistryScript.get_route(state_id)
		_assert(route != null, "Route exists for " + state_id)
		if route == null:
			continue

		IndianRoadObstacleDirectorScript.set_next_run_seed(1001)
		var t1 = IndianRoadTerrainV2Scene.instantiate()
		root.add_child(t1)
		t1.generate_route(route)
		await process_frame

		_assert(t1.has_meta("indian_obstacle_layout"), state_id + " has indian_obstacle_layout")
		var layout1: Array = t1.get_meta("indian_obstacle_layout", [])
		_assert(layout1.size() >= 6, "%s has >= 6 obstacles (got %d)" % [state_id, layout1.size()])

		# Check determinism (same seed -> identical layout)
		IndianRoadObstacleDirectorScript.set_next_run_seed(1001)
		var t1_dup = IndianRoadTerrainV2Scene.instantiate()
		root.add_child(t1_dup)
		t1_dup.generate_route(route)
		var layout1_dup: Array = t1_dup.get_meta("indian_obstacle_layout", [])
		_assert(layout1.size() == layout1_dup.size(), state_id + " same seed produces same count")
		if layout1.size() == layout1_dup.size() and not layout1.is_empty():
			_assert(is_equal_approx(float(layout1[0]["x"]), float(layout1_dup[0]["x"])), state_id + " same seed produces identical first obstacle X")

		# Check variation (different seed -> different layout)
		IndianRoadObstacleDirectorScript.set_next_run_seed(2029)
		var t2 = IndianRoadTerrainV2Scene.instantiate()
		root.add_child(t2)
		t2.generate_route(route)
		var layout2: Array = t2.get_meta("indian_obstacle_layout", [])
		var any_diff := layout1.size() != layout2.size()
		if not any_diff:
			for i in range(layout1.size()):
				if not is_equal_approx(float(layout1[i]["x"]), float(layout2[i]["x"])) or int(layout1[i]["type"]) != int(layout2[i]["type"]):
					any_diff = true
					break
		_assert(any_diff, state_id + " different seeds produce varied obstacle layouts")

		# Check exclusions, warning distance, and state-specific rules
		var spans: Array = IndianRoadObstacleDirectorScript.get_bridge_spans(state_id)
		var has_sb := false
		var has_sand := false
		var has_branch := false
		for obs in layout1:
			var ox: float = float(obs["x"])
			var otype: int = int(obs["type"])
			_assert(ox >= 10500.0 and ox <= t1.total_length_px - 9000.0, "%s obstacle %.0f within safe start/finish bounds" % [state_id, ox])
			for sp in spans:
				_assert(ox < sp.x or ox > sp.y, "%s obstacle %.0f outside bridge span" % [state_id, ox])
			for lx in t1.landmark_x_positions:
				_assert(absf(ox - float(lx)) >= 1200.0, "%s obstacle %.0f clear of landmark %.0f" % [state_id, ox, float(lx)])
			for wp in route.waypoints:
				_assert(absf(ox - wp.distance_m * 100.0) >= 1600.0, "%s obstacle %.0f clear of waypoint" % [state_id, ox])
			if bool(obs.get("has_warning", false)):
				var lead: float = ox - float(obs["warning_x"])
				_assert(lead >= 4200.0 and lead <= 5500.0, "%s warning lead %.0f in 4200..5500 px" % [state_id, lead])
			if otype == IndianRoadObstacleDirectorScript.ObstacleType.SPEED_BREAKER_SMALL or otype == IndianRoadObstacleDirectorScript.ObstacleType.SPEED_BREAKER_MEDIUM:
				has_sb = true
				# Check physical terrain bump at sb_x (h is more negative = higher)
				var h_peak: float = t1.get_height_at(ox)
				var h_side: float = 0.5 * (t1.get_height_at(ox - 120.0) + t1.get_height_at(ox + 120.0))
				_assert((h_side - h_peak) >= 5.0, "%s speed breaker at %.0f has noticeable terrain bump (%.2f px)" % [state_id, ox, h_side - h_peak])
			if otype == IndianRoadObstacleDirectorScript.ObstacleType.SAND_DRIFT:
				has_sand = true
			if otype == IndianRoadObstacleDirectorScript.ObstacleType.FALLEN_BRANCH:
				has_branch = true

		_assert(has_sb, state_id + " has at least one speed breaker")
		if state_id == "rajasthan":
			_assert(not has_branch, "rajasthan has no tropical fallen branches")
		if state_id == "kerala":
			_assert(not has_sand, "kerala has no desert sand drifts")

		# Verify no pickup overlaps any obstacle
		if t1.props_container != null:
			for child in t1.props_container.get_children():
				if child is Area2D:
					var px: float = child.position.x
					for obs in layout1:
						_assert(absf(px - float(obs["x"])) >= 140.0, "%s pickup at %.0f clear of obstacle %.0f" % [state_id, px, float(obs["x"])])

		t1.queue_free()
		t1_dup.queue_free()
		t2.queue_free()
		await process_frame

	# 2. Physics traversal check in full IndianRoadsModeV2 scene (Tamil Nadu)
	IndianRoadObstacleDirectorScript.set_next_run_seed(777)
	var tn_route = RouteRegistryScript.get_route("tamil_nadu")
	var scene: Node = IndianRoadsModeV2Scene.instantiate()
	root.add_child(scene)
	await process_frame
	scene.start_route(tn_route)
	for _k in range(6):
		await physics_frame
		await process_frame

	var vehicle: RigidBody2D = scene.active_vehicle as RigidBody2D
	var terrain: Node2D = scene.active_terrain as Node2D
	_assert(vehicle != null and terrain != null, "IndianRoadsModeV2 instantiated with active_vehicle and active_terrain")
	if vehicle != null and terrain != null:
		var layout_tn: Array = terrain.get_meta("indian_obstacle_layout", [])
		_assert(not layout_tn.is_empty(), "Tamil Nadu scene generated obstacle layout")
		# Find first speed breaker to specifically test speed-breaker traversal physics
		var target_obs_x: float = float(layout_tn[0]["x"])
		for obs in layout_tn:
			var otype: int = int(obs["type"])
			if otype == IndianRoadObstacleDirectorScript.ObstacleType.SPEED_BREAKER_SMALL or otype == IndianRoadObstacleDirectorScript.ObstacleType.SPEED_BREAKER_MEDIUM:
				target_obs_x = float(obs["x"])
				break
		# Place vehicle 350 px before speed breaker on the road and drive across it
		var start_x: float = target_obs_x - 350.0
		var start_y: float = terrain.get_height_at(start_x) - 55.0
		vehicle.global_position = Vector2(start_x, start_y)
		vehicle.linear_velocity = Vector2(320.0, 0.0)
		vehicle.angular_velocity = 0.0

		var front_wheel: RigidBody2D = vehicle.get_node_or_null("FrontWheel") as RigidBody2D
		var rear_wheel: RigidBody2D = vehicle.get_node_or_null("RearWheel") as RigidBody2D
		var max_up_vy: float = 0.0
		var max_wheel_dist: float = 0.0
		Input.action_press("accelerate")
		for _step in range(180):
			await physics_frame
			max_up_vy = minf(max_up_vy, vehicle.linear_velocity.y)
			if front_wheel != null:
				max_wheel_dist = maxf(max_wheel_dist, front_wheel.global_position.distance_to(vehicle.global_position))
			if rear_wheel != null:
				max_wheel_dist = maxf(max_wheel_dist, rear_wheel.global_position.distance_to(vehicle.global_position))
			if vehicle.global_position.x > target_obs_x + 260.0:
				break
		Input.action_release("accelerate")

		_assert(vehicle.global_position.x > target_obs_x + 120.0, "Vehicle smoothly traversed speed breaker (x=%.1f > %.1f)" % [vehicle.global_position.x, target_obs_x + 120.0])
		_assert(max_up_vy > -650.0, "Vehicle did not launch uncontrollably over speed breaker (min vy=%.1f)" % max_up_vy)
		_assert(max_wheel_dist < 140.0, "Wheels remained attached during speed breaker traversal (max_dist=%.1f)" % max_wheel_dist)

	scene.queue_free()
	await process_frame

	if _failures.is_empty():
		print("PASS: All 6-state obstacle, signage, and physics traversal checks passed!")
		quit(0)
	else:
		print("FAIL: %d failures" % _failures.size())
		quit(1)
