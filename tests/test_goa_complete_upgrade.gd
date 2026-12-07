extends SceneTree

const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const RoadsideLandmarkRegistry = preload("res://scripts/modes/indian_roads/RoadsideLandmarkRegistry.gd")
const GoaObstacleDirector = preload("res://scripts/modes/indian_roads/GoaObstacleDirector.gd")
const GoaTerrainHelper = preload("res://scripts/modes/indian_roads/GoaTerrainHelper.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=================================================================")
	print("GOA GAMEPLAY & VISUAL UPGRADE VERIFICATION SUITE")
	print("=================================================================")

	# 1. Seeded Random Obstacle Generation Tests
	var goa_route := RouteRegistry.get_route("goa")
	assert(goa_route != null, "Goa route must exist")
	var lm_xs: Array[float] = []
	for lm in RoadsideLandmarkRegistry.get_landmarks_for_state("goa"):
		lm_xs.append(float(lm["distance_m"]) * 100.0)
	var wp_xs: Array[float] = []
	for wp in goa_route.waypoints:
		wp_xs.append(wp.distance_m * 100.0)

	var l1 := GoaObstacleDirector.generate_layout(120000.0, lm_xs, wp_xs, 1001)
	var l1_repeat := GoaObstacleDirector.generate_layout(120000.0, lm_xs, wp_xs, 1001)
	var l2 := GoaObstacleDirector.generate_layout(120000.0, lm_xs, wp_xs, 2002)

	assert(l1.size() >= 12, "Goa route should generate >= 12 randomized obstacles, got %d" % l1.size())
	assert(l1.size() == l1_repeat.size(), "Same seed must produce identical obstacle count")
	for i in range(l1.size()):
		assert(is_equal_approx(float(l1[i]["x"]), float(l1_repeat[i]["x"])) and l1[i]["type"] == l1_repeat[i]["type"], "Same seed must be deterministic")

	var diff_count := 0
	for i in range(mini(l1.size(), l2.size())):
		if not is_equal_approx(float(l1[i]["x"]), float(l2[i]["x"])) or l1[i]["type"] != l2[i]["type"]:
			diff_count += 1
	assert(diff_count > 0 or l1.size() != l2.size(), "Different seeds must produce different obstacle layouts")

	# Safety & non-overlap verification
	for i in range(l1.size()):
		var ox: float = float(l1[i]["x"])
		assert(ox < GoaObstacleDirector.BRIDGE_EXCLUSION_MIN_X or ox > GoaObstacleDirector.BRIDGE_EXCLUSION_MAX_X, "Obstacle must not spawn on Mollem Bridge")
		for lx in lm_xs:
			assert(absf(ox - lx) >= 1400.0, "Obstacle too close to landmark")
		for wx in wp_xs:
			assert(absf(ox - wx) >= 1600.0, "Obstacle too close to waypoint")
		if i > 0:
			assert(ox - float(l1[i - 1]["x"]) >= GoaObstacleDirector.MIN_OBSTACLE_GAP_PX, "Obstacles must maintain >= 24m gap")
		assert(ox <= 112500.0, "Final 75m Palolem/finish approach must remain clear of obstacles")
	print("  [PASS] GoaObstacleDirector determinism, variation, and safety exclusions verified (%d obstacles)" % l1.size())

	# 2. Full Scene Instantiation with Deterministic Seed
	GoaObstacleDirector.set_next_run_seed(4242)
	var mode_scene: PackedScene = load("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
	var ctrl: Node = mode_scene.instantiate()
	root.add_child(ctrl)
	await process_frame
	ctrl.start_route(goa_route)
	for _i in range(6):
		await physics_frame
		await process_frame

	var terrain = ctrl.active_terrain
	assert(is_instance_valid(terrain), "Active terrain must exist")
	assert(int(terrain.get_meta("goa_obstacle_seed", 0)) == 4242, "Explicit test seed must be stored on terrain")
	assert(terrain.speed_breaker_x_positions.size() >= 1, "Goa must bake randomized speed breakers into terrain.speed_breaker_x_positions")
	var sb0: float = float(terrain.speed_breaker_x_positions[0])
	assert(terrain.get_height_at(sb0) < terrain.get_height_at(sb0 - 95.0) - 2.0, "Speed breaker must raise actual road geometry")

	# 3. Verify Spatial Prop Chunking
	var prop_chunks: Array = terrain.get_meta("_goa_prop_chunks", [])
	assert(prop_chunks.size() > 10, "Goa must have spatial prop chunks, got %d" % prop_chunks.size())
	GoaTerrainHelper.update_visible_chunks(terrain, 0.0)
	var disabled_cnt := 0
	for pc in prop_chunks:
		if not pc.visible and pc.process_mode == Node.PROCESS_MODE_DISABLED:
			disabled_cnt += 1
	assert(disabled_cnt > 0, "Off-screen Goa prop chunks must be hidden and disabled")
	print("  [PASS] Goa spatial prop chunking & process_mode culling verified (%d chunks, %d culled at x=0)" % [prop_chunks.size(), disabled_cnt])

	# 4. Verify 4 Forts Grounding + Palolem Beach & Dudhsagar Falls Layered Environments
	var found_forts := 0
	var found_palolem_env := false
	var found_dudhsagar_env := false
	for child in terrain.props_container.get_children():
		if child is RoadsideLandmark:
			var lid: String = child.landmark_id
			if lid in ["GOA-07", "GOA-05", "GOA-08", "GOA-01"]:
				found_forts += 1
				assert(child.ground_offset_y >= 0.0, "Fort %s must have non-negative ground_offset_y" % lid)
				assert(child.get_node("Signboard/IndianRoadSignBoard") != null, "Fort %s must use IndianRoadSignBoard" % lid)
			elif lid == "GOA-11":
				var env = child.get_node_or_null("GoaLandmarkEnv")
				assert(env != null and not child.monument_sprite.visible, "Palolem Beach must use layered GoaLandmarkEnv")
				found_palolem_env = true
			elif lid == "GOA-10":
				var env = child.get_node_or_null("GoaLandmarkEnv")
				assert(env != null and env.get_node_or_null("DudhsagarMist") != null and not child.monument_sprite.visible, "Dudhsagar Falls must use GoaLandmarkEnv + mist")
				found_dudhsagar_env = true
	assert(found_forts == 4, "All 4 Goa forts must be present, found %d" % found_forts)
	assert(found_palolem_env, "Palolem Beach layered environment must exist")
	assert(found_dudhsagar_env, "Dudhsagar Falls layered environment must exist")
	print("  [PASS] 4 Goa forts grounding, Palolem Beach & Dudhsagar Falls layered environments verified")

	# 5. Verify Shared Checkpoints use Highway Gantry
	var cp_count := 0
	for cp in terrain.waypoints_container.get_children():
		if cp.get_node_or_null("HighwayGantry") != null:
			cp_count += 1
	assert(cp_count == 3, "All 3 Goa checkpoints must have HighwayGantry, got %d" % cp_count)
	print("  [PASS] All %d Goa checkpoints use redesigned HighwayGantry" % cp_count)

	ctrl.queue_free()
	await process_frame
	print("=================================================================")
	print("ALL GOA GAMEPLAY & VISUAL UPGRADE TESTS PASSED!")
	print("=================================================================")
	quit(0)
