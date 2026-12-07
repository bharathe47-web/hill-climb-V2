extends SceneTree

## Integration Test Suite: Heaven Reverse-Fall Fix — Guardian Barrier
## Verifies HeavenGuardian scene/physics/art, flat safety apron behind the barrier,
## smooth additive reverse taper (edge_guard_reverse_scale), unthrottled forward drive,
## Cycle 0 + Cycle 1 repeatability, culling threshold, and non-regression of
## is_reverse_blocked / reverse_torque_scale.

var _passed: int = 0
var _failed: int = 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  ✓ " + msg)
	else:
		_failed += 1
		printerr("  ✗ FAILED: " + msg)

func _init() -> void:
	print("=================================================================")
	print("--- BEGIN HEAVEN GUARDIAN BARRIER TEST SUITE ---")
	print("=================================================================")

	await process_frame
	await _test_guardian_spawning_structure_and_culling()
	await _test_reverse_into_barrier_two_cycles()
	await _test_existing_reverse_protections_preserved()

	print("\n=================================================================")
	if _failed == 0:
		print("✓ ALL HEAVEN GUARDIAN BARRIER TESTS PASSED (%d checks passed)!" % _passed)
	else:
		print("✗ HEAVEN GUARDIAN BARRIER TESTS FAILED (%d passed, %d failed)!" % [_passed, _failed])
	print("=================================================================")
	quit(0 if _failed == 0 else 1)

func _spawn_endless_game(vehicle_id: String = "trophy_truck") -> GameScene:
	SaveManager.set_selected_vehicle_id(vehicle_id)
	var gs: GameScene = load("res://scenes/game/Game.tscn").instantiate() as GameScene
	gs.use_procedural_terrain = true
	root.add_child(gs)
	await process_frame
	await process_frame
	return gs

func _test_guardian_spawning_structure_and_culling() -> void:
	print("\n-> [1/3] Verifying HeavenGuardian spawning, safety apron, dedup, and culling across cycles...")
	var gs := await _spawn_endless_game("trophy_truck")
	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator

	# Generate past Heaven cycle 0 (300m) AND Heaven cycle 1 (1300m)
	# (step forward cleanly so intermediate segments aren't prematurely culled before inspection)
	gen._update_generation(34000.0)
	_assert(gen.active_guardians.size() == 1, "Cycle 0 spawned exactly 1 HeavenGuardian")

	# Calling spawn_edge_guardian again for same cycle must be deduplicated
	gen.spawn_edge_guardian(Vector2(30350.0, 600.0), 0, "heaven")
	_assert(gen.active_guardians.size() == 1, "Duplicate spawn_edge_guardian call for Cycle 0 is safely ignored")

	var g0 := gen.active_guardians[0] as HeavenGuardian
	_assert(g0 != null and g0 is StaticBody2D, "Guardian is a solid StaticBody2D")
	var blocker := g0.get_node_or_null("BlockerShape") as CollisionShape2D
	_assert(blocker != null and blocker.shape is RectangleShape2D, "Guardian has RectangleShape2D BlockerShape")
	var taper := g0.get_node_or_null("TaperZone") as Area2D
	_assert(taper != null, "Guardian has child TaperZone Area2D")
	var col_art := g0.get_node_or_null("PedestalColumn") as Sprite2D
	var angel_art := g0.get_node_or_null("AngelGuardian") as Sprite2D
	_assert(col_art != null and col_art.texture != null and angel_art != null and angel_art.texture != null,
		"Guardian has white-and-gold column & angel visuals")

	# Confirm real flat safety apron immediately behind the barrier
	var apron_child: TerrainSegment = null
	for ch in g0.get_children():
		if ch is TerrainSegment:
			apron_child = ch as TerrainSegment
			break
	_assert(apron_child != null and apron_child.segment_type == TerrainSegment.SegmentType.FLAT,
		"Real TerrainSegment FLAT safety apron exists immediately behind guardian")
	if apron_child:
		var apron_exit_world := g0.to_global(apron_child.position + apron_child.get_exit_point())
		_assert(apron_child.biome_type == WorldCycleSchedule.BiomeType.HEAVEN and apron_exit_world.distance_to(g0.global_position) < 1.0,
			"Safety apron uses Heaven biome marble and meets barrier edge flush (gap=%.2f px)" % apron_exit_world.distance_to(g0.global_position))

	# Advance terrain through cycle 1 Heaven launch (1300m -> 134,000 px) while checking culling threshold
	gen._update_generation(76000.0)
	_assert(is_instance_valid(g0) and gen.active_guardians.has(g0), "Guardian 0 remains alive within portal_despawn_behind_distance (~456m behind target)")
	gen._update_generation(134000.0)
	var has_cycle_1 := false
	for g in gen.active_guardians:
		if is_instance_valid(g) and g.name.begins_with("HeavenGuardian") and "cycle_index" in g and int(g.cycle_index) == 1:
			has_cycle_1 = true
			break
	_assert(has_cycle_1, "Cycle 1 (1300m+) spawned HeavenGuardian independently")

	gen.clear_terrain()
	_assert(gen.active_guardians.is_empty(), "clear_terrain() cleans up active_guardians cleanly")

	gs.queue_free()
	await process_frame

func _test_reverse_into_barrier_two_cycles() -> void:
	print("\n-> [2/3] Testing reverse-into-the-barrier across Heaven Cycle 0 and Cycle 1...")
	var cases := [
		{"vid": "blue_flame_truck", "cycle": 0, "gen_target": 36000.0},
		{"vid": "orc_racer",        "cycle": 1, "gen_target": 136000.0},
	]

	for c in cases:
		var vid: String = c["vid"]
		var cyc: int = int(c["cycle"])
		var gen_target: float = float(c["gen_target"])

		var gs := await _spawn_endless_game(vid)
		var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
		var veh: VehicleController = gs.vehicle as VehicleController

		# Step generation smoothly to target cycle
		for gx in range(34000, int(gen_target) + 1, 20000):
			gen._update_generation(float(gx))
		gen._update_generation(gen_target)

		var guard: HeavenGuardian = null
		for g in gen.active_guardians:
			if is_instance_valid(g) and g.name.begins_with("HeavenGuardian") and "cycle_index" in g and int(g.cycle_index) == cyc:
				guard = g as HeavenGuardian
				break
		_assert(guard != null, "%s Cycle %d: found spawned HeavenGuardian" % [vid, cyc])
		if guard == null:
			gs.queue_free()
			await process_frame
			continue

		# Place vehicle at standstill ~650 px ahead of the guardian on the Heaven landing viaduct
		var start_x := guard.global_position.x + 650.0
		var start_y := gen.get_surface_y_at_world_x(start_x) - 42.0
		veh.recover_vehicle(Vector2(start_x, start_y))
		veh.consumes_fuel = false
		veh.is_reverse_blocked = false
		await physics_frame
		await physics_frame

		var crashed := false
		veh.crashed.connect(func(): crashed = true)

		_assert(is_equal_approx(veh.edge_guard_reverse_scale, 1.0),
			"%s Cycle %d: edge_guard_reverse_scale starts at 1.0 outside zone" % [vid, cyc])

		var saw_taper := false
		var min_reverse_scale := 1.0
		var min_x := veh.global_position.x
		var max_y := veh.global_position.y
		var max_neg_vx := 0.0

		# Hold reverse cleanly for 4.5s
		Input.action_press("brake_reverse")
		for _i in range(270):
			await physics_frame
			min_x = minf(min_x, veh.global_position.x)
			max_y = maxf(max_y, veh.global_position.y)
			max_neg_vx = minf(max_neg_vx, veh.linear_velocity.x)
			if veh.edge_guard_reverse_scale < 0.85:
				saw_taper = true
			min_reverse_scale = minf(min_reverse_scale, veh.edge_guard_reverse_scale)
		Input.action_release("brake_reverse")

		var settled_speed := absf(veh.linear_velocity.x)
		_assert(not crashed, "%s Cycle %d: zero crash when reversing to barrier" % [vid, cyc])
		_assert(max_y < guard.global_position.y + 45.0,
			"%s Cycle %d: never fell off viaduct gap (max_y=%.1f vs guard_y=%.1f)" % [vid, cyc, max_y, guard.global_position.y])
		_assert(min_x >= guard.global_position.x - 10.0,
			"%s Cycle %d: stopped safely at/ahead of barrier (min_x=%.1f vs guard_x=%.1f)" % [vid, cyc, min_x, guard.global_position.x])
		_assert(saw_taper and min_reverse_scale < 0.15,
			"%s Cycle %d: smooth reverse taper attenuated drive scale cleanly (min_scale=%.3f)" % [vid, cyc, min_reverse_scale])
		_assert(max_neg_vx < -80.0 and settled_speed < 35.0,
			"%s Cycle %d: reversed at speed (peak=%.0f px/s) then smoothly came to rest (end=%.1f px/s)" % [vid, cyc, max_neg_vx, settled_speed])

		# Now drive forward from right against the barrier — must be 100% unthrottled
		var pre_fwd_x := veh.global_position.x
		Input.action_press("accelerate")
		for _j in range(60):
			await physics_frame
		Input.action_release("accelerate")

		_assert(is_equal_approx(veh.edge_guard_reverse_scale, 1.0),
			"%s Cycle %d: forward drive restored edge_guard_reverse_scale to 1.0 (got %.2f)" % [vid, cyc, veh.edge_guard_reverse_scale])
		_assert(veh.global_position.x > pre_fwd_x + 120.0 and veh.linear_velocity.x > 180.0,
			"%s Cycle %d: drove forward briskly without barrier interference (dx=+%.1f, vx=%.1f)" % [vid, cyc, veh.global_position.x - pre_fwd_x, veh.linear_velocity.x])

		gs.queue_free()
		await process_frame

func _test_existing_reverse_protections_preserved() -> void:
	print("\n-> [3/3] Verifying existing is_reverse_blocked & reverse_torque_scale remain untouched...")
	var gs := await _spawn_endless_game("blue_flame_truck")
	var veh: VehicleController = gs.vehicle as VehicleController

	# 1. Endless spawn sets is_reverse_blocked = true and reverse_torque_scale = ENDLESS_REVERSE_TORQUE_SCALE
	_assert(veh.is_reverse_blocked == true, "10m spawn protection still starts with is_reverse_blocked = true")
	_assert(is_equal_approx(veh.reverse_torque_scale, gs.ENDLESS_REVERSE_TORQUE_SCALE),
		"Game.gd reverse_torque_scale (%.2f) remains intact" % veh.reverse_torque_scale)
	_assert(is_equal_approx(veh.edge_guard_reverse_scale, 1.0),
		"edge_guard_reverse_scale initializes independently at 1.0")

	# 2. Mutating reverse_torque_scale still scales reverse_torque independently of edge_guard_reverse_scale
	var base_rev: float = veh.base_reverse_torque
	veh.reverse_torque_scale = 0.50
	_assert(is_equal_approx(veh.reverse_torque, base_rev * 0.50),
		"reverse_torque_scale still scales reverse_torque independently (got %.1f)" % veh.reverse_torque)

	gs.queue_free()
	await process_frame
