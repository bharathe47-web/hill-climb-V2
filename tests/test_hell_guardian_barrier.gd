extends SceneTree

## Integration Test Suite: Hell Entry Reverse-Cap Fix — Guardian Barrier + start_x Sync
## Verifies notify_vehicle_teleported / _reverse_guard_start_x engage the 10m reverse block
## on Hell entry without resetting run distance, plus HellGuardian spawning, volcanic masonry
## safety apron, smooth reverse taper (edge_guard_reverse_scale), and unthrottled forward drive
## across Hell Cycle 0 (725m) and Cycle 1 (1725m).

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
	print("--- BEGIN HELL GUARDIAN BARRIER & TELEPORT SYNC TEST SUITE ---")
	print("=================================================================")

	await process_frame
	await _test_hell_guardian_structure_and_cycles()
	await _test_hell_teleport_reverse_guard_and_barrier_taper()

	print("\n=================================================================")
	if _failed == 0:
		print("✓ ALL HELL GUARDIAN & TELEPORT SYNC TESTS PASSED (%d checks)!" % _passed)
	else:
		print("✗ HELL GUARDIAN & TELEPORT SYNC TESTS FAILED (%d passed, %d failed)!" % [_passed, _failed])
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

func _test_hell_guardian_structure_and_cycles() -> void:
	print("\n-> [1/2] Verifying HellGuardian spawning, safety apron, and Cycle 0 + Cycle 1 support...")
	var gs := await _spawn_endless_game("trophy_truck")
	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator

	# Generate past Hell Cycle 0 (725m -> 75,000px)
	for gx in range(34000, 75001, 20000):
		gen._update_generation(float(gx))
	gen._update_generation(75000.0)

	var hg0: StaticBody2D = null
	for g in gen.active_guardians:
		if is_instance_valid(g) and "cycle_index" in g and int(g.cycle_index) == 0 and g.name.begins_with("HellGuardian"):
			hg0 = g as StaticBody2D
			break
	_assert(hg0 != null, "Cycle 0 HellGuardian spawned at Hell terrace edge (725m)")

	# Confirm deduplication per cycle
	var before_cnt := gen.active_guardians.size()
	gen.spawn_edge_guardian(Vector2(72500.0, 420.0), 0, "hell")
	_assert(gen.active_guardians.size() == before_cnt, "Duplicate spawn_edge_guardian for Hell Cycle 0 ignored")

	if hg0:
		var blocker := hg0.get_node_or_null("BlockerShape") as CollisionShape2D
		var taper := hg0.get_node_or_null("TaperZone") as Area2D
		var pillar := hg0.get_node_or_null("VolcanicWallPillar") as Sprite2D
		_assert(blocker != null and blocker.shape is RectangleShape2D, "HellGuardian has RectangleShape2D BlockerShape")
		_assert(taper != null, "HellGuardian reuses TaperZone Area2D")
		_assert(pillar != null and pillar.texture != null, "HellGuardian renders Hell volcanic masonry barrier")

		var apron_child: TerrainSegment = null
		for ch in hg0.get_children():
			if ch is TerrainSegment:
				apron_child = ch as TerrainSegment
				break
		_assert(apron_child != null and apron_child.segment_type == TerrainSegment.SegmentType.FLAT,
			"HellGuardian has FLAT TerrainSegment safety apron immediately behind barrier")
		if apron_child:
			var apron_exit_world := hg0.to_global(apron_child.position + apron_child.get_exit_point())
			_assert(apron_child.biome_type == WorldCycleSchedule.BiomeType.HELL and apron_exit_world.distance_to(hg0.global_position) < 1.0,
				"Safety apron uses HELL biome volcanic brick and meets barrier flush (gap=%.2f px)" % apron_exit_world.distance_to(hg0.global_position))

	# Advance past Hell Cycle 1 (1725m -> 175,000px)
	for gx in range(95000, 175001, 20000):
		gen._update_generation(float(gx))
	gen._update_generation(175000.0)

	var has_hell_c1 := false
	for g in gen.active_guardians:
		if is_instance_valid(g) and "cycle_index" in g and int(g.cycle_index) == 1 and g.name.begins_with("HellGuardian"):
			has_hell_c1 = true
			break
	_assert(has_hell_c1, "Cycle 1 (1725m+) spawned HellGuardian independently")

	gs.queue_free()
	await process_frame

func _test_hell_teleport_reverse_guard_and_barrier_taper() -> void:
	print("\n-> [2/2] Testing _commit_hell_biome_swap start_x/is_reverse_blocked sync & reverse-into-barrier across Cycles 0 and 1...")
	var cases := [
		{"vid": "blue_flame_truck", "cycle": 0, "gen_target": 76000.0},
		{"vid": "orc_racer",        "cycle": 1, "gen_target": 176000.0},
	]

	for c in cases:
		var vid: String = c["vid"]
		var cyc: int = int(c["cycle"])
		var gen_target: float = float(c["gen_target"])

		var gs := await _spawn_endless_game(vid)
		var gm: GameManager = gs.game_manager
		var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
		var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
		var veh: VehicleController = gs.vehicle as VehicleController

		for gx in range(34000, int(gen_target) + 1, 20000):
			gen._update_generation(float(gx))
		gen._update_generation(gen_target)

		var guard: HeavenGuardian = null
		for g in gen.active_guardians:
			if is_instance_valid(g) and "cycle_index" in g and int(g.cycle_index) == cyc and g.name.begins_with("HellGuardian"):
				guard = g as HeavenGuardian
				break
		_assert(guard != null, "%s Cycle %d: found spawned HellGuardian" % [vid, cyc])
		if guard == null:
			gs.queue_free()
			await process_frame
			continue

		# Simulate real Hell biome swap teleport
		host._hell_cycle_index = cyc
		host._hell_swap_committed = false
		host._commit_hell_biome_swap()
		await physics_frame

		var hell_spawn_x := veh.global_position.x
		print("  [TELEPORT SYNC Cyc %d] veh_x=%.1f run_start_x=%.1f reverse_guard_start_x=%.1f is_reverse_blocked=%s dist_m=%.1fm" % [
			cyc, hell_spawn_x, gs.start_x, gs._reverse_guard_start_x, str(veh.is_reverse_blocked), gm.current_distance
		])
		_assert(is_equal_approx(gs.start_x, 0.0) and gm.current_distance >= 700.0,
			"%s Cycle %d: run distance preserved after Hell teleport (%.1fm, start_x=%.1f)" % [vid, cyc, gm.current_distance, gs.start_x])
		_assert(is_equal_approx(gs._reverse_guard_start_x, hell_spawn_x) and veh.is_reverse_blocked == true,
			"%s Cycle %d: 10m reverse protection engaged immediately on _commit_hell_biome_swap()" % [vid, cyc])

		# Unlock player input (as post-reveal does) and confirm reverse stays blocked within first 10m
		veh.set_input_locked(false)
		veh.consumes_fuel = false
		Input.action_press("brake_reverse")
		for _r in range(30):
			await physics_frame
		Input.action_release("brake_reverse")
		_assert(veh.is_reverse_blocked == true and veh.global_position.x >= hell_spawn_x - 25.0,
			"%s Cycle %d: reverse stays blocked within 10m of Hell entry" % [vid, cyc])

		# Drive forward past 10m so reverse unlocks, then test smooth reverse taper into HellGuardian
		var clear_x := guard.global_position.x + 1350.0
		veh.recover_vehicle(Vector2(clear_x, gen.get_surface_y_at_world_x(clear_x) - 42.0))
		await physics_frame
		await physics_frame
		_assert(veh.is_reverse_blocked == false,
			"%s Cycle %d: reverse unlocks cleanly once past 10m on Hell terrace" % [vid, cyc])

		# Place on flat Hell landing terrace outside TaperZone (~650px ahead of guardian) & confirm
		# returning into [0m..10m) stays unlocked after clearing 10m so the guardian taper engages cleanly.
		var terrace_x := guard.global_position.x + 650.0
		veh.recover_vehicle(Vector2(terrace_x, gen.get_surface_y_at_world_x(terrace_x) - 42.0))
		await physics_frame
		await physics_frame
		_assert(veh.is_reverse_blocked == false,
			"%s Cycle %d: reverse stays unlocked when returning toward guardian" % [vid, cyc])

		var saw_taper := false
		var min_scale := 1.0
		var min_x := veh.global_position.x
		var max_y := veh.global_position.y
		var peak_neg_vx := 0.0

		Input.action_press("brake_reverse")
		for _i in range(360):
			await physics_frame
			min_x = minf(min_x, veh.global_position.x)
			max_y = maxf(max_y, veh.global_position.y)
			peak_neg_vx = minf(peak_neg_vx, veh.linear_velocity.x)
			if veh.edge_guard_reverse_scale < 0.85:
				saw_taper = true
			min_scale = minf(min_scale, veh.edge_guard_reverse_scale)
		Input.action_release("brake_reverse")

		_assert(min_x >= guard.global_position.x - 10.0 and max_y < guard.global_position.y + 45.0,
			"%s Cycle %d: stopped safely against HellGuardian (min_x=%.1f vs guard_x=%.1f)" % [vid, cyc, min_x, guard.global_position.x])
		_assert(saw_taper and min_scale < 0.15 and absf(veh.linear_velocity.x) < 35.0,
			"%s Cycle %d: edge_guard_reverse_scale tapered smoothly (min_scale=%.3f end_vx=%.1f)" % [vid, cyc, min_scale, veh.linear_velocity.x])

		# Drive forward from stopped against HellGuardian
		var pre_x := veh.global_position.x
		Input.action_press("accelerate")
		for _f in range(60):
			await physics_frame
		Input.action_release("accelerate")
		_assert(is_equal_approx(veh.edge_guard_reverse_scale, 1.0) and veh.global_position.x > pre_x + 120.0,
			"%s Cycle %d: forward drive restored scale=1.0 and accelerated briskly (dx=+%.1f)" % [vid, cyc, veh.global_position.x - pre_x])

		gs.queue_free()
		await process_frame
