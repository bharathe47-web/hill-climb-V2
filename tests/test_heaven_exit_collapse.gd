extends SceneTree

const HeavenExitBreakClass = preload("res://scripts/environment/HeavenExitBreak.gd")
const SHOT_DIR := "/home/daniel/.gemini/antigravity-cli/brain/f0c3de41-6e93-46e4-8032-62b873b5c2d8"

var _pass_count: int = 0
var _fail_count: int = 0

func _init() -> void:
	call_deferred("_run_all")

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
		print("  ✓ ", msg)
	else:
		_fail_count += 1
		print("  ✗ FAILED: ", msg)

func _spawn_endless_game(vid: String) -> GameScene:
	SaveManager.set_selected_vehicle_id(vid)
	var gs: GameScene = load("res://scenes/game/Game.tscn").instantiate() as GameScene
	gs.use_procedural_terrain = true
	root.add_child(gs)
	await process_frame
	await process_frame
	return gs

func _run_all() -> void:
	print("=================================================================")
	print("--- BEGIN HEAVEN EXIT COLLAPSE (ANGEL BREAKS ROAD) TEST SUITE ---")
	print("=================================================================")

	await _test_exit_break_two_cycles_and_reverse_guard()
	await _test_mid_exit_retry_cleanup()

	print("\n=================================================================")
	if _fail_count == 0:
		print("✓ ALL HEAVEN EXIT COLLAPSE TESTS PASSED (%d checks)!" % _pass_count)
		print("=================================================================")
		quit(0)
	else:
		print("✗ HEAVEN EXIT COLLAPSE TESTS FAILED (%d passed, %d failed)!" % [_pass_count, _fail_count])
		print("=================================================================")
		quit(1)

func _test_exit_break_two_cycles_and_reverse_guard() -> void:
	print("\n-> [1/2] Testing Approach -> Angel Strike -> Break/Fall -> Landing -> Reverse Guard across Cycle 0 (600m) & Cycle 1 (1600m)...")
	var cases := [
		{"vid": "blue_flame_truck", "cycle": 0, "exit_x": 60000.0, "init_vx": 560.0},
		{"vid": "orc_racer",        "cycle": 1, "exit_x": 160000.0, "init_vx": 960.0},
	]

	for c in cases:
		var vid: String = c["vid"]
		var cyc: int = int(c["cycle"])
		var exit_x: float = float(c["exit_x"])
		var init_vx: float = float(c["init_vx"])

		var gs := await _spawn_endless_game(vid)
		var gm: GameManager = gs.game_manager
		var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
		var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
		var cam: FollowCamera = gs.follow_camera as FollowCamera
		var veh: VehicleController = gs.vehicle as VehicleController
		veh.consumes_fuel = false

		for gx in range(25000, int(exit_x) + 12000, 15000):
			gen._update_generation(float(gx))
		gen._update_generation(exit_x + 12000.0)

		var brk: HeavenExitBreakClass = null
		var guard: HeavenGuardian = null
		for h in gen.active_hazards:
			if is_instance_valid(h) and h is HeavenExitBreakClass and int((h as HeavenExitBreakClass).cycle_index) == cyc:
				brk = h as HeavenExitBreakClass
				break
		for g in gen.active_guardians:
			if is_instance_valid(g) and g.name.begins_with("HeavenExitGuardian") and int(g.cycle_index) == cyc:
				guard = g as HeavenGuardian
				break

		_assert(brk != null and is_equal_approx(brk.global_position.x, exit_x),
			"%s Cycle %d: HeavenExitBreak spawned at exact heaven_exit_x (%.0f)" % [vid, cyc, exit_x])
		if brk:
			var first_frag := brk.fragments_root.get_node_or_null("MarbleFragment_0") as Node2D
			var first_poly := first_frag.get_child(0) as Polygon2D if first_frag and first_frag.get_child_count() > 0 else null
			var uv_min_x := 99999.0
			var uv_max_x := -99999.0
			if first_poly:
				for u in first_poly.uv:
					uv_min_x = minf(uv_min_x, u.x)
					uv_max_x = maxf(uv_max_x, u.x)
			_assert(brk.FRAGMENT_COUNT == 5 and first_poly != null and first_poly.polygon.size() >= 6,
				"%s Cycle %d: Debris uses 5 wide irregular jagged marble shards (verts=%d)" % [vid, cyc, first_poly.polygon.size() if first_poly else 0])
			_assert((uv_max_x - uv_min_x) >= 120.0,
				"%s Cycle %d: Marble shard UV window spans full pattern (%.1fpx)" % [vid, cyc, uv_max_x - uv_min_x])
			_assert(brk.get_node_or_null("ImpactFlash") != null,
				"%s Cycle %d: HeavenExitBreak has additive ImpactFlash strike node" % [vid, cyc])
		_assert(guard != null and absf(guard.global_position.x - (exit_x + gen.HEAVEN_EXIT_BREAK_GAP)) < 2.0,
			"%s Cycle %d: HeavenExitGuardian spawned at landing edge (%.0f)" % [vid, cyc, exit_x + gen.HEAVEN_EXIT_BREAK_GAP])
		if brk == null or guard == null:
			gs.queue_free()
			await process_frame
			continue

		var start_x := exit_x - 850.0
		host.activate_biome_exclusive(WorldCycleSchedule.BiomeType.HEAVEN)
		cam.update_biome_framing(WorldCycleSchedule.BiomeType.HEAVEN)
		veh.recover_vehicle(Vector2(start_x, gen.get_surface_y_at_world_x(start_x) - 42.0))
		await physics_frame
		veh.linear_velocity = Vector2(init_vx, 0.0)
		if veh.rear_wheel:
			veh.rear_wheel.linear_velocity = Vector2(init_vx, 0.0)
		if veh.front_wheel:
			veh.front_wheel.linear_velocity = Vector2(init_vx, 0.0)
		gm.update_distance(start_x / 100.0)
		cam.snap_to_target()
		cam.force_update_scroll()
		await process_frame

		var crashed := false
		veh.crashed.connect(func(): crashed = true)

		var saw_approach := false
		var approach_unlocked := false
		var saw_strike := false
		var strike_locked := false
		var peak_break_trauma := 0.0
		var max_abs_rot := 0.0
		var swap_mid_drop := false
		var completed := false
		var t_strike := -1.0
		var t_resume := -1.0
		var sim_time := 0.0
		var dt := 1.0 / 60.0

		Input.action_press("accelerate")
		for _i in range(360):
			await physics_frame
			await process_frame
			sim_time += dt

			if brk.has_approached and not saw_approach:
				saw_approach = true
				approach_unlocked = (not veh.is_input_locked) and brk.angel_rig.visible

			if brk.has_struck and not saw_strike:
				saw_strike = true
				t_strike = sim_time
				strike_locked = veh.is_input_locked and veh.is_heaven_exit_falling
				Input.action_release("accelerate")

			if saw_strike and not completed:
				peak_break_trauma = maxf(peak_break_trauma, cam.trauma)
				max_abs_rot = maxf(max_abs_rot, absf(veh.rotation))
				if host.current_biome == WorldCycleSchedule.BiomeType.NORMAL_LAND and not veh.is_grounded:
					swap_mid_drop = true
				if host._heaven_exit_phase == host.HeavenExitPhase.NONE and not veh.is_input_locked:
					completed = true
					t_resume = sim_time
					break

		Input.action_release("accelerate")
		var fall_beat_dur: float = (t_resume - t_strike) if (t_strike >= 0.0 and t_resume >= t_strike) else -1.0
		print("  [%s Cyc %d] approach=%s strike=%s beat=%.2fs max_rot=%.2f end_x=%.1fm end_y=%.1f biome=%d" % [
			vid, cyc, str(saw_approach), str(saw_strike), fall_beat_dur, max_abs_rot, veh.global_position.x / 100.0, veh.global_position.y, host.current_biome
		])

		_assert(not crashed, "%s Cycle %d: zero false crash during Heaven exit break & drop" % [vid, cyc])
		_assert(absf(Engine.time_scale - 1.0) < 0.01, "%s Cycle %d: Engine.time_scale restored to 1.0 after strike hit-stop (%.2f)" % [vid, cyc, Engine.time_scale])
		_assert(saw_approach and approach_unlocked, "%s Cycle %d: angel appeared ahead with input unlocked on approach" % [vid, cyc])
		_assert(saw_strike and strike_locked, "%s Cycle %d: strike triggered cleanly & locked player input for fall" % [vid, cyc])
		_assert(peak_break_trauma >= 0.42, "%s Cycle %d: camera fired distinct road-break shake (trauma=%.2f)" % [vid, cyc, peak_break_trauma])
		_assert(swap_mid_drop or host.current_biome == WorldCycleSchedule.BiomeType.NORMAL_LAND, "%s Cycle %d: switched cleanly to exclusive Normal Land" % [vid, cyc])
		_assert(max_abs_rot < 0.55, "%s Cycle %d: controlled upright fall (max |rot|=%.2f rad)" % [vid, cyc, max_abs_rot])
		_assert(completed and fall_beat_dur >= 1.15 and fall_beat_dur <= 2.35,
			"%s Cycle %d: strike->landing->resume beat felt right (~1.5s, got %.2fs)" % [vid, cyc, fall_beat_dur])
		_assert(veh.global_position.x > guard.global_position.x + 80.0 and absf(veh.global_position.y - brk.global_position.y) > 450.0,
			"%s Cycle %d: landed safely past guardian on lowered Normal road (y=%.1f vs lip=%.1f)" % [vid, cyc, veh.global_position.y, brk.global_position.y])

		# Now reverse hard into HeavenExitGuardian from within approach zone to prove taper & physical barrier stop
		veh.recover_vehicle(Vector2(guard.global_position.x + 520.0, gen.get_surface_y_at_world_x(guard.global_position.x + 520.0) - 42.0))
		await physics_frame
		var min_rev_x := veh.global_position.x
		var min_rev_scale := 1.0
		veh.is_reverse_blocked = false
		Input.action_press("brake_reverse")
		for _i in range(280):
			await physics_frame
			min_rev_x = minf(min_rev_x, veh.global_position.x)
			min_rev_scale = minf(min_rev_scale, veh.edge_guard_reverse_scale)
		Input.action_release("brake_reverse")
		_assert(not crashed and min_rev_x >= guard.global_position.x + 20.0 and min_rev_scale < 0.35 and veh.global_position.y < guard.global_position.y + 40.0,
			"%s Cycle %d: HeavenExitGuardian tapered & stopped reverse ahead of break gap (min_x=%.1f vs guard_x=%.1f, scale=%.2f)" % [vid, cyc, min_rev_x, guard.global_position.x, min_rev_scale])

		gs.queue_free()
		await process_frame

func _test_mid_exit_retry_cleanup() -> void:
	print("\n-> [2/2] Testing Retry mid-Heaven-exit-fall cleanly resets input lock, state, and terrain...")
	var gs := await _spawn_endless_game("trophy_truck")
	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
	var veh: VehicleController = gs.vehicle as VehicleController

	for gx in range(25000, 65001, 15000):
		gen._update_generation(float(gx))
	host.activate_biome_exclusive(WorldCycleSchedule.BiomeType.HEAVEN)
	veh.recover_vehicle(Vector2(59850.0, gen.get_surface_y_at_world_x(59850.0) - 42.0))
	veh.consumes_fuel = false
	veh.linear_velocity = Vector2(700.0, 0.0)

	var struck := false
	for _i in range(60):
		await physics_frame
		await process_frame
		if host._heaven_exit_phase == host.HeavenExitPhase.BREAK_FALL:
			struck = true
			break
	_assert(struck, "Captured vehicle mid-Heaven-exit fall")
	gs.restart_game()
	await process_frame
	await physics_frame

	_assert(host._heaven_exit_phase == host.HeavenExitPhase.NONE, "Retry reset _heaven_exit_phase to NONE")
	_assert(not veh.is_input_locked and not veh.is_heaven_exit_falling, "Retry unlocked vehicle input and cleared exit-fall flag")
	_assert(host.current_biome == WorldCycleSchedule.BiomeType.NORMAL_LAND, "Retry restored Normal Land cleanly")

	gs.queue_free()
	await process_frame
