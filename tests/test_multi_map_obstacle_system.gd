extends SceneTree

const RouteRegistryScript = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const IndianRoadObstacleDirectorScript = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")
const ObstacleConfigScript = preload("res://scripts/modes/indian_roads/ObstacleConfigRegistry.gd")
const IndianRoadsModeV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== TEST: Multi-Map Upgraded Obstacle System & Tamil Nadu Isolation ===")

	# 1. Verify config registry excludes ONLY tamil_nadu and covers the exact 5 upgraded states
	_assert(ObstacleConfigScript.is_state_excluded("tamil_nadu"), "Config excludes tamil_nadu")
	var expected_upgraded := ["goa", "kerala", "rajasthan", "gujarat", "telangana"]
	for st in expected_upgraded:
		_assert(not ObstacleConfigScript.is_state_excluded(st), "Config enables upgraded obstacles for " + st)
		_assert(RouteRegistryScript.get_route(st) != null, "Route exists for " + st)

	# 2. Verify Tamil Nadu strict isolation in live IndianRoadsModeV2 scene
	IndianRoadObstacleDirectorScript.set_next_run_seed(777)
	var tn_route = RouteRegistryScript.get_route("tamil_nadu")
	var tn_scene: Node = IndianRoadsModeV2Scene.instantiate()
	root.add_child(tn_scene)
	await process_frame
	tn_scene.start_route(tn_route)
	for _i in range(4):
		await physics_frame
		await process_frame

	var tn_rt: Node = tn_scene.get("_obstacle_runtime")
	_assert(tn_rt != null, "Tamil Nadu scene owns _obstacle_runtime helper")
	if tn_rt != null:
		_assert(not bool(tn_rt.get("_enabled")), "Tamil Nadu runtime obstacle system stays DISABLED")
		_assert((tn_rt.get("_hazards") as Array).is_empty(), "Tamil Nadu spawns ZERO new dynamic hazards")
	var tn_hud: Node = tn_scene.get("hud")
	if tn_hud != null and tn_hud.get("obstacle_hud") != null:
		var obs_hud_tn: Control = tn_hud.get("obstacle_hud") as Control
		_assert(not obs_hud_tn.visible, "Tamil Nadu keeps ObstacleWarningHUD hidden")
	var tn_terr: Node2D = tn_scene.get("active_terrain") as Node2D
	if tn_terr != null:
		var tn_layout: Array = tn_terr.get_meta("indian_obstacle_layout", [])
		_assert(not tn_layout.is_empty(), "Tamil Nadu preserves original obstacle layout")
		for item in tn_layout:
			_assert(int(item.get("type", 0)) <= 11, "Tamil Nadu contains only original ObstacleType 0..11")

	tn_scene.queue_free()
	await process_frame

	# 3. Verify all 5 upgraded maps: difficulty tiers, map-specific pools, HUD bounds, surface/pass/impact/pause/restart
	for st in expected_upgraded:
		IndianRoadObstacleDirectorScript.set_next_run_seed(4040)
		var route = RouteRegistryScript.get_route(st)
		var sc: Node = IndianRoadsModeV2Scene.instantiate()
		root.add_child(sc)
		await process_frame
		sc.start_route(route)
		for _i in range(4):
			await physics_frame
			await process_frame

		var rt: Node = sc.get("_obstacle_runtime")
		var veh: RigidBody2D = sc.get("active_vehicle") as RigidBody2D
		var terr: Node2D = sc.get("active_terrain") as Node2D
		var hud: Node = sc.get("hud")
		_assert(rt != null and veh != null and terr != null and hud != null, st + " runtime nodes ready")
		if rt == null or veh == null or terr == null or hud == null:
			sc.queue_free()
			await process_frame
			continue

		_assert(bool(rt.get("_enabled")), st + " enables _obstacle_runtime")
		var hazards: Array = rt.get("_hazards") as Array
		_assert(hazards.size() >= 6, "%s generated >= 6 hazards (got %d)" % [st, hazards.size()])

		var obs_hud: Control = hud.get("obstacle_hud") as Control
		_assert(obs_hud != null and not obs_hud.visible and not bool(obs_hud.get("_enabled")), st + " keeps ObstacleWarningHUD globally disabled (Step 5/17)")

		# Verify progressive difficulty tiers across hazards (earliest < latest)
		var first_diff := int((hazards[0].get("spec", {}) as Dictionary).get("difficulty", 0))
		var last_diff := int((hazards[hazards.size() - 1].get("spec", {}) as Dictionary).get("difficulty", 0))
		_assert(last_diff >= first_diff, "%s progresses difficulty from start (%d) toward finish (%d)" % [st, first_diff, last_diff])

		var seen_upgraded := false
		for h in hazards:
			var hid := int(h.get("type", 0))
			if hid >= ObstacleConfigScript.HazardId.WATERLOGGED_ROAD:
				seen_upgraded = true
			var spec: Dictionary = h.get("spec", {})
			var key_str: String = str(spec.get("key", hid))
			_assert(not (key_str in ["auto_rickshaw", "cattle_crossing", "camel_crossing"]), "%s never spawns removed auto-rickshaw/animal obstacle (%s)" % [st, key_str])
			if st == "gujarat":
				_assert(not (hid in [ObstacleConfigScript.HazardId.WATER_TANKER, ObstacleConfigScript.HazardId.HEAVY_TRUCK, ObstacleConfigScript.HazardId.DUST_STORM_GUST]), "gujarat excludes removed van/truck/mud-storm obstacles (%s)" % key_str)
			var allowed_maps: Array = spec.get("maps", [])
			_assert(allowed_maps.is_empty() or (st in allowed_maps), "%s hazard %s belongs to state map config" % [st, key_str])
		_assert(seen_upgraded, st + " includes state-specific dynamic/upgraded hazards (HazardId >= 12)")

		# Verify WarningCard stays hidden at all times
		var card: Control = obs_hud.get("_card") as Control
		_assert(card != null and not card.visible, st + " keeps WarningCard hidden")

		# Run behavioral simulation on key representative maps (kerala, rajasthan, gujarat)
		if st in ["kerala", "rajasthan", "gujarat"]:
			var target_entry: Dictionary = {}
			var surface_entry: Dictionary = {}
			for h_raw in hazards:
				var h: Dictionary = h_raw
				var spec: Dictionary = h["spec"]
				var beh := int(spec.get("behavior", 0))
				if target_entry.is_empty() and (beh == ObstacleConfigScript.Behavior.MOVING or beh == ObstacleConfigScript.Behavior.STATIC):
					target_entry = h
				if surface_entry.is_empty() and (int(h["type"]) in [
					ObstacleConfigScript.HazardId.WATERLOGGED_ROAD,
					ObstacleConfigScript.HazardId.SAND_DRIFT,
					ObstacleConfigScript.HazardId.GRAVEL_PATCH,
					ObstacleConfigScript.HazardId.FOG_MIST_BANK,
					ObstacleConfigScript.HazardId.DUST_STORM_GUST,
				]):
					surface_entry = h

			# Verify zero stone obstacles anywhere in layout
			var obs_layout: Array = terr.get_meta("indian_obstacle_layout", [])
			for o_raw in obs_layout:
				var otype := int((o_raw as Dictionary).get("type", 0))
				_assert(not (otype in [
					IndianRoadObstacleDirectorScript.ObstacleType.SMALL_STONE,
					IndianRoadObstacleDirectorScript.ObstacleType.MEDIUM_ROCK,
					IndianRoadObstacleDirectorScript.ObstacleType.ROCK_CLUSTER,
				]), st + " does not spawn stone/pebble obstacle type %d" % otype)

			# Test upcoming obstacle warnings stay suppressed + clean pass reward on target_entry (if available)
			if not target_entry.is_empty():
				var hx: float = float(target_entry["x"])
				var warn_pos_x: float = maxf(600.0, hx - 2200.0)
				veh.global_position = Vector2(warn_pos_x, terr.get_height_at(warn_pos_x) - 55.0)
				veh.linear_velocity = Vector2(180.0, 0.0)
				await physics_frame
				await process_frame
				_assert(not bool(obs_hud.get("_showing_card")), st + " keeps ObstacleWarningHUD card hidden when approaching hazard")
				_assert(not card.visible, st + " keeps WarningCard hidden inside lead distance")

				# Teleport cleanly above hazard to simulate clean clear past tail edge
				var after_x: float = float(target_entry["x"]) + float((target_entry["spec"] as Dictionary).get("span_px", 80.0)) + 160.0
				var coins_before := int(sc.get("session_coins"))
				veh.global_position = Vector2(after_x, terr.get_height_at(after_x) - 55.0)
				veh.linear_velocity = Vector2(220.0, 0.0)
				await physics_frame
				await process_frame
				var coins_after := int(sc.get("session_coins"))
				_assert(coins_after > coins_before, "%s awards clean pass bonus coins (%d -> %d)" % [st, coins_before, coins_after])

			# Test surface traction / visibility modifier when entering surface_entry
			if not surface_entry.is_empty():
				var sx: float = float(surface_entry["x"])
				veh.global_position = Vector2(sx, terr.get_height_at(sx) - 55.0)
				veh.linear_velocity = Vector2(200.0, 0.0)
				await physics_frame
				await process_frame
				_assert(float(veh.get("_hazard_grip_mult")) < 1.0, "%s reduces _hazard_grip_mult on surface hazard (%.2f)" % [st, float(veh.get("_hazard_grip_mult"))])

			# Test impact & fair recovery on a speeding pass through a static/moving hazard
			if hazards.size() >= 2:
				var hit_candidate: Dictionary = hazards[hazards.size() - 1]
				var hx2: float = float(hit_candidate["x"])
				var h_spec: Dictionary = hit_candidate["spec"]
				if int(h_spec.get("behavior", 0)) in [ObstacleConfigScript.Behavior.STATIC, ObstacleConfigScript.Behavior.MOVING]:
					veh.global_position = Vector2(hx2 - 8.0, terr.get_height_at(hx2) - 42.0)
					veh.linear_velocity = Vector2(850.0, 0.0) # Above speed limit -> triggers bump & yield recovery
					for _step in range(3):
						await physics_frame
						await process_frame
					_assert(bool(hit_candidate.get("hit", false)) or float(rt.get("_impact_cooldown_s")) > 0.0, st + " triggers speed/collision feedback on fast hazard hit")

			# Test Pause -> Resume -> Restart resets obstacle modifiers cleanly
			sc._on_pause_requested()
			await process_frame
			_assert(self.paused, st + " pauses SceneTree cleanly")
			sc._on_resume_requested()
			await process_frame
			_assert(not self.paused, st + " resumes SceneTree cleanly")
			sc._on_restart_from_pause()
			for _k in range(4):
				await physics_frame
				await process_frame
			_assert(is_equal_approx(float(sc.get("active_vehicle").get("_hazard_grip_mult")), 1.0), st + " restart resets _hazard_grip_mult to 1.0")
			_assert(sc.get("active_vehicle").global_position.x < 1000.0, st + " restart returns vehicle near start x=400")

		sc.queue_free()
		await process_frame

	if _failures.is_empty():
		print("PASS: All multi-map obstacle upgrades & Tamil Nadu isolation checks passed!")
		quit(0)
	else:
		print("FAIL: %d failures" % _failures.size())
		quit(1)
