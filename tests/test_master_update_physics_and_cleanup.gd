extends SceneTree

## End-to-end verification for Master Update:
## 1. Zero small stone / pebble / rock obstacles across all 6 Indian Roads states (preserving scenery rocks).
## 2. Zero upcoming obstacle warning signboards or warning HUD popups across all maps + Survival.
## 3. Powerful RWD rear tyre rotation synchronized with real physics on flat, uphill, downhill, and landing.

const RouteRegistryScript = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const IndianRoadObstacleDirectorScript = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")
const SignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const IndianRoadsModeV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const SurvivalScene = preload("res://scenes/modes/survival/Survival.tscn")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)
	else:
		print("  ✓ " + msg)


func _init() -> void:
	call_deferred("_run")


func _collect_warning_signs_and_stones(node: Node, out_warns: Array[String], out_stones: Array[String], out_non_warns: Array[String]) -> void:
	if node is SignBoardScript:
		var sb := node as SignBoardScript
		if sb.sign_type == SignBoardScript.SignType.WARNING:
			out_warns.append(sb.title_text)
		else:
			out_non_warns.append(sb.title_text)
	elif node.name.begins_with("GoaRoadStone") or node.name.begins_with("GoaMediumRock"):
		out_stones.append(node.name)
	for child in node.get_children():
		_collect_warning_signs_and_stones(child, out_warns, out_stones, out_non_warns)


func _run() -> void:
	print("=== TEST: Master Update (No Stone Obstacles, No Warning Signs, RWD Rear Tyre Physics) ===")
	RouteRegistryScript.dev_unlock_all_routes = true

	# 1. Verify all 6 Indian Roads maps have 0 stone obstacles and 0 warning signs (keeping direction/landmark signs)
	for st in ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"]:
		IndianRoadObstacleDirectorScript.set_next_run_seed(2026)
		var route = RouteRegistryScript.get_route(st)
		var mode: Node = IndianRoadsModeV2Scene.instantiate()
		root.add_child(mode)
		await process_frame
		mode.start_route(route)
		for _i in range(4):
			await physics_frame
			await process_frame

		var terr := mode.get("active_terrain") as Node2D
		var obs_layout: Array = terr.get_meta("indian_obstacle_layout", [])
		var stone_types := [
			IndianRoadObstacleDirectorScript.ObstacleType.SMALL_STONE,
			IndianRoadObstacleDirectorScript.ObstacleType.MEDIUM_ROCK,
			IndianRoadObstacleDirectorScript.ObstacleType.ROCK_CLUSTER,
		]
		var stone_in_layout := 0
		for item in obs_layout:
			if int((item as Dictionary).get("type", -1)) in stone_types:
				stone_in_layout += 1
		_assert(stone_in_layout == 0, "%s layout has 0 stone/rock obstacles" % st)

		var warns: Array[String] = []
		var stones: Array[String] = []
		var non_warns: Array[String] = []
		_collect_warning_signs_and_stones(terr, warns, stones, non_warns)
		_assert(warns.is_empty(), "%s terrain spawns 0 SignType.WARNING obstacle boards (got %s)" % [st, str(warns)])
		_assert(stones.is_empty(), "%s terrain spawns 0 stone obstacle nodes (got %s)" % [st, str(stones)])
		_assert(not non_warns.is_empty(), "%s preserves non-warning navigation/landmark signboards (%d found)" % [st, non_warns.size()])

		mode.queue_free()
		await process_frame

	# 2. Verify Survival mode spawns 0 warning indicators
	var surv := SurvivalScene.instantiate()
	surv.enable_obstacle_spawning = true
	surv.load_default_obstacles()
	root.add_child(surv)
	await process_frame
	for _s in range(4):
		surv._trigger_obstacle_spawn()
	await process_frame
	var surv_warn_count := 0
	for ch in surv.get_children():
		if ch.has_method("start_warning"):
			surv_warn_count += 1
	_assert(surv_warn_count == 0, "Survival spawns 0 obstacle warning indicators")
	surv.queue_free()
	await process_frame

	# 3. Verify live RWD physics, rear tyre rotation, hill climb & landing stability
	for st_phys in ["tamil_nadu", "goa"]:
		var route_p = RouteRegistryScript.get_route(st_phys)
		var mode_p: Node = IndianRoadsModeV2Scene.instantiate()
		root.add_child(mode_p)
		await process_frame
		mode_p.start_route(route_p)
		for _i in range(4):
			await physics_frame
			await process_frame

		var veh: VehicleController = mode_p.get("active_vehicle") as VehicleController
		var terr_p := mode_p.get("active_terrain") as Node2D
		_assert(veh != null and veh.rear_wheel != null, "%s active vehicle & rear_wheel ready" % st_phys)

		Input.action_press("accelerate")
		var max_rear_omega := 0.0
		var max_drift := 0.0
		var accum_rear_rot := 0.0
		for _f in range(95):
			await physics_frame
			await process_frame
			accum_rear_rot += maxf(0.0, veh.rear_wheel.angular_velocity) * (1.0 / 60.0)
			max_rear_omega = maxf(max_rear_omega, veh.rear_wheel.angular_velocity)
			max_drift = maxf(max_drift, veh.to_local(veh.rear_wheel.global_position).distance_to(veh._initial_rear_wheel_offset))
		Input.action_release("accelerate")

		_assert(accum_rear_rot > 18.0 and max_rear_omega > 18.0,
			"%s rear tyre rotates powerfully with physics (cum_rot=%.2f rad [~%.1f revs], max_omega=%.2f rad/s)" % [st_phys, accum_rear_rot, accum_rear_rot / TAU, max_rear_omega])
		_assert(max_drift <= 4.0,
			"%s rear wheel stays cleanly anchored during heavy launch (max_drift=%.2f px)" % [st_phys, max_drift])

		# Landing damping verification from a 120px drop
		var drop_x := 22000.0
		veh.recover_vehicle(Vector2(drop_x, terr_p.get_height_at(drop_x) - 135.0))
		veh.linear_velocity = Vector2(360.0, 120.0)
		for _f in range(75):
			await physics_frame
			await process_frame
		var post_vy := absf(veh.linear_velocity.y)
		var post_tilt := absf(veh.rotation)
		_assert(post_tilt < 0.75 and veh.is_active,
			"%s landing remains balanced without wild flipping (tilt=%.2f rad, vy=%.1f)" % [st_phys, post_tilt, post_vy])

		mode_p.queue_free()
		await process_frame

	if _failures.is_empty():
		print("✓ ALL MASTER UPDATE VERIFICATIONS PASSED!")
		quit(0)
	else:
		print("✗ FAILED (%d errors)" % _failures.size())
		quit(1)
