extends SceneTree

## Integration Test Suite: Hell Exit Escape — Rising Lava Chase
## Verifies HellExitLavaWave spawning, distinct FollowCamera chase rumble + screen-edge pulse,
## safe escape at normal speed across Cycle 0 (1000m) & Cycle 1 (2000m), wave halting at portal mouth,
## lethality from both idling in the warning zone and reversing back after escaping ("caught_by_lava"),
## Game Over UI display, and Retry cleanup — while leaving Hell entry landslide untouched.

const HellExitLavaWaveClass = preload("res://scripts/environment/hazards/HellExitLavaWave.gd")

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
	print("--- BEGIN HELL EXIT RISING LAVA CHASE TEST SUITE ---")
	print("=================================================================")

	await process_frame
	await _test_trigger_structure_and_cycles()
	await _test_normal_escape_portal_halt_and_reverse_death(0, "blue_flame_truck")
	await _test_normal_escape_portal_halt_and_reverse_death(1, "trophy_truck")
	await _test_idle_in_warning_zone_death()
	await _test_retry_cleanup()

	print("\n=================================================================")
	if _failed == 0:
		print("✓ ALL HELL EXIT RISING LAVA TESTS PASSED (%d checks)!" % _passed)
	else:
		print("✗ HELL EXIT RISING LAVA TESTS FAILED (%d passed, %d failed)!" % [_passed, _failed])
	print("=================================================================")
	quit(0 if _failed == 0 else 1)

func _spawn_endless_game(vehicle_id: String = "blue_flame_truck") -> GameScene:
	SaveManager.set_selected_vehicle_id(vehicle_id)
	var gs: GameScene = load("res://scenes/game/Game.tscn").instantiate() as GameScene
	gs.use_procedural_terrain = true
	root.add_child(gs)
	await process_frame
	await process_frame
	return gs

func _setup_at_hell_approach(gs: GameScene, cycle_idx: int, start_x: float) -> void:
	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
	var veh: VehicleController = gs.vehicle as VehicleController
	var pc: BiomeProgressionController = gs.get_node("BiomeProgressionController") as BiomeProgressionController

	gen.rng.seed = 1007 if cycle_idx == 0 else 19
	gen.reset_generator(gs.spawn_position + Vector2(-1200.0, 38.0))
	for gx in range(25000, int(start_x) + 12000, 20000):
		gen._update_generation(float(gx))
	gen._update_generation(start_x + 12000.0)

	var sy: float = gen.get_surface_y_at_world_x(start_x)
	if is_nan(sy):
		sy = 400.0
	veh.reset_vehicle(Vector2(start_x, sy - 44.0))
	if "is_reverse_blocked" in veh:
		veh.is_reverse_blocked = false
	if is_instance_valid(host):
		host.activate_biome_exclusive(WorldCycleSchedule.BiomeType.HELL)
	if is_instance_valid(pc):
		pc.update_distance(start_x / 100.0)
	if is_instance_valid(gs.follow_camera) and gs.follow_camera.has_method("snap_to_target"):
		gs.follow_camera.snap_to_target()
	veh.set_active(true)
	veh.set_input_locked(false)
	veh.consumes_fuel = false
	for _f in range(6):
		await physics_frame

func _drive_balanced_step(veh: VehicleController) -> void:
	var grounded: bool = bool(veh.get("is_grounded")) if "is_grounded" in veh else true
	if grounded or absf(veh.rotation) < 0.70:
		Input.action_press("accelerate")
	else:
		Input.action_release("accelerate")
	Input.action_release("brake_reverse")
	if not grounded:
		if veh.rotation > 0.22 or veh.angular_velocity > 0.85:
			Input.action_press("tilt_left")
			Input.action_release("tilt_right")
		elif veh.rotation < -0.26 or veh.angular_velocity < -0.85:
			Input.action_press("tilt_right")
			Input.action_release("tilt_left")
		else:
			Input.action_release("tilt_left")
			Input.action_release("tilt_right")
	else:
		Input.action_release("tilt_left")
		Input.action_release("tilt_right")

func _release_all_inputs() -> void:
	Input.action_release("accelerate")
	Input.action_release("brake_reverse")
	Input.action_release("tilt_left")
	Input.action_release("tilt_right")

func _test_trigger_structure_and_cycles() -> void:
	print("\n-> [1/4] Verifying Hell exit lava trigger placement & entry lava independence across Cycles 0 & 1...")
	var gs := await _spawn_endless_game("blue_flame_truck")
	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	for gx in range(25000, 210001, 20000):
		gen._update_generation(float(gx))

	var trig0 := gen.get_node_or_null("HellExitLavaTrigger_0") as Area2D
	var trig1 := gen.get_node_or_null("HellExitLavaTrigger_1") as Area2D
	_assert(trig0 != null, "Cycle 0 HellExitLavaTrigger_0 spawned before 1000m Return Portal")
	_assert(trig1 != null, "Cycle 1 HellExitLavaTrigger_1 spawned before 2000m Return Portal")
	var expected_trig_0: float = 100000.0 - gen.HELL_EXIT_LAVA_WARN_DISTANCE
	var expected_trig_1: float = 200000.0 - gen.HELL_EXIT_LAVA_WARN_DISTANCE
	if trig0:
		_assert(absf(trig0.global_position.x - expected_trig_0) < 5.0, "Cycle 0 trigger placed at hell_return_x - %.0f" % gen.HELL_EXIT_LAVA_WARN_DISTANCE)
	if trig1:
		_assert(absf(trig1.global_position.x - expected_trig_1) < 5.0, "Cycle 1 trigger placed at hell_return_x_1 - %.0f" % gen.HELL_EXIT_LAVA_WARN_DISTANCE)

	# Confirm entry LavaRiverHazard at ~719m still exists untouched
	var entry_lava_count := 0
	for h in gen.active_hazards:
		if is_instance_valid(h) and h is LavaRiverHazard and not (h is HellExitLavaWaveClass):
			entry_lava_count += 1
	_assert(entry_lava_count >= 2, "Existing Hell-entry LavaRiverHazard instances (Cycles 0 & 1) remain intact (%d)" % entry_lava_count)

	gs.queue_free()
	await process_frame
	await process_frame

func _test_normal_escape_portal_halt_and_reverse_death(cycle_idx: int, vid: String) -> void:
	var hell_return_x: float = 100000.0 + float(cycle_idx) * 100000.0
	var start_x: float = hell_return_x - 6600.0
	print("\n-> [2/4 Cyc %d (%s)] Testing normal-pace escape, portal halt, and reversing death..." % [cycle_idx, vid])

	var gs := await _spawn_endless_game(vid)
	await _setup_at_hell_approach(gs, cycle_idx, start_x)

	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
	var veh: VehicleController = gs.vehicle as VehicleController
	var gm := gs.game_manager
	var cam := gs.follow_camera as FollowCamera

	var st := {
		"wave_started": false,
		"wave_stopped": false,
		"entry_lava_fired": false,
		"exit_lava_fired": false,
		"spawned_wave": null
	}

	gen.hell_exit_lava_started.connect(func(h, ci):
		if ci == cycle_idx:
			st["wave_started"] = true
			st["spawned_wave"] = h as HellExitLavaWaveClass
	)
	gen.hell_exit_lava_stopped.connect(func(_h, ci):
		if ci == cycle_idx:
			st["wave_stopped"] = true
	)
	gen.lava_river_entered.connect(func(_h, _v, _ci): st["entry_lava_fired"] = true)
	gen.lethal_lava_entered.connect(func(_h, _v, ci):
		if ci == cycle_idx:
			st["exit_lava_fired"] = true
	)

	var rumble_seen := false
	var edge_glow_seen := false
	var escaped_portal := false

	for _f in range(1800):
		_drive_balanced_step(veh)
		await physics_frame
		if st["wave_started"] and cam and bool(cam.get("_lava_chase_active")):
			rumble_seen = true
		if st["wave_started"] and host and bool(host.get("_lava_chase_warning_active")):
			edge_glow_seen = true
		if veh.global_position.x >= hell_return_x + 90.0:
			escaped_portal = true
			break
		if gm.current_state != 1:
			break

	_release_all_inputs()
	var spawned_wave: HellExitLavaWaveClass = st["spawned_wave"] as HellExitLavaWaveClass
	_assert(st["wave_started"] and is_instance_valid(spawned_wave), "[%s Cyc %d] Rising lava chase triggered before portal" % [vid, cycle_idx])
	if is_instance_valid(spawned_wave):
		var wall := spawned_wave.get_node_or_null("WaveCrestWall") as Polygon2D
		var ridge := spawned_wave.get_node_or_null("WaveCrustRidge") as Polygon2D
		var stop_burst := spawned_wave.get_node_or_null("PortalStopBurst") as CPUParticles2D
		_assert(wall != null and wall.polygon.size() >= 18 and ridge != null, "[%s Cyc %d] Lava wave uses jagged multi-vertex molten wall & crust ridge (verts=%d)" % [vid, cycle_idx, wall.polygon.size() if wall else 0])
		_assert(stop_burst != null, "[%s Cyc %d] Lava wave has PortalStopBurst particles for portal-halt beat" % [vid, cycle_idx])
	_assert(rumble_seen and edge_glow_seen, "[%s Cyc %d] Camera lava chase rumble & screen-edge glow activated" % [vid, cycle_idx])
	_assert(escaped_portal, "[%s Cyc %d] Normal forward drive cleared Return Portal safely (end_x=%.1f)" % [vid, cycle_idx, veh.global_position.x])
	_assert(gm.current_state == 1 and not st["exit_lava_fired"] and not st["entry_lava_fired"], "[%s Cyc %d] Vehicle survived escape in PLAYING state without false trigger" % [vid, cycle_idx])

	# Brake cleanly right past the portal & wait while the wave advances to the portal mouth and halts
	var peak_stop_trauma: float = 0.0
	for _f in range(950):
		await physics_frame
		if veh.linear_velocity.x > 8.0:
			Input.action_press("brake_reverse")
			Input.action_release("accelerate")
		else:
			Input.action_release("brake_reverse")
			Input.action_release("accelerate")
		if st["wave_stopped"]:
			peak_stop_trauma = maxf(peak_stop_trauma, cam.trauma if cam else 0.0)
			break
	_release_all_inputs()
	for _f in range(25):
		await physics_frame
		peak_stop_trauma = maxf(peak_stop_trauma, cam.trauma if cam else 0.0)

	_assert(st["wave_stopped"] and is_instance_valid(spawned_wave) and spawned_wave.is_stopped_at_portal, "[%s Cyc %d] Lava wave halted at portal instead of despawning" % [vid, cycle_idx])
	_assert(peak_stop_trauma >= 0.30, "[%s Cyc %d] Portal-stop beat triggered distinct slam camera trauma (%.2f)" % [vid, cycle_idx, peak_stop_trauma])
	if is_instance_valid(spawned_wave):
		var lead_x := spawned_wave.get_leading_edge_x()
		_assert(absf(lead_x - hell_return_x) <= 120.0 and lead_x <= hell_return_x, "[%s Cyc %d] Stopped wave leading edge stays at Hell portal mouth (lead=%.1f vs portal=%.1f)" % [vid, cycle_idx, lead_x, hell_return_x])
	_assert(gm.current_state == 1, "[%s Cyc %d] Waiting right after portal in Normal land remains safe" % [vid, cycle_idx])
	_assert(cam and not bool(cam.get("_lava_chase_active")), "[%s Cyc %d] Camera chase rumble stopped after escape" % [vid, cycle_idx])

	# Reposition to 1.6m past portal at rest if coasted down a cliff beyond braking range, then reverse back into stopped wave
	var rev_start_x := hell_return_x + 160.0
	if veh.global_position.x > rev_start_x:
		var rev_y: float = gen.get_surface_y_at_world_x(rev_start_x)
		veh.reset_vehicle(Vector2(rev_start_x, rev_y - 40.0))
		if "is_reverse_blocked" in veh:
			veh.is_reverse_blocked = false
		for _f in range(8):
			await physics_frame

	# Now reverse back into Hell into the stopped lava wave -> must be lethal!
	for _f in range(600):
		Input.action_press("brake_reverse")
		await physics_frame
		if gm.current_state == 3:
			break
	_release_all_inputs()

	_assert(st["exit_lava_fired"], "[%s Cyc %d] Reversing back into stopped lava emitted lethal_lava_entered" % [vid, cycle_idx])
	_assert(gm.current_state == 3 and gm.finish_reason == "caught_by_lava", "[%s Cyc %d] Run finished with reason 'caught_by_lava'" % [vid, cycle_idx])
	_assert(gs.results_screen != null and gs.results_screen.visible and gs.results_screen.title_label.text == "CAUGHT BY LAVA!", "[%s Cyc %d] ResultsScreen shows CAUGHT BY LAVA! on reverse death" % [vid, cycle_idx])

	gs.queue_free()
	await process_frame
	await process_frame

func _test_idle_in_warning_zone_death() -> void:
	print("\n-> [3/4] Testing idling in Hell exit warning zone lets advancing lava catch & kill player...")
	var gs := await _spawn_endless_game("blue_flame_truck")
	await _setup_at_hell_approach(gs, 0, 93800.0)

	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	var veh: VehicleController = gs.vehicle as VehicleController
	var gm := gs.game_manager

	var st := {"wave_started": false, "caught": false}
	gen.hell_exit_lava_started.connect(func(_h, ci):
		if ci == 0:
			st["wave_started"] = true
	)
	gen.lethal_lava_entered.connect(func(_h, _v, ci):
		if ci == 0:
			st["caught"] = true
	)

	# Drive across trigger (~946m), then stop & idle
	for _f in range(320):
		_drive_balanced_step(veh)
		await physics_frame
		if st["wave_started"]:
			break
	_release_all_inputs()
	_assert(st["wave_started"], "Warning trigger fired as car entered 946m zone")

	# Brake briefly to come to a stop, then sit completely idle waiting for wave
	for _f in range(420):
		if absf(veh.linear_velocity.x) > 15.0:
			Input.action_press("brake_reverse")
		else:
			Input.action_release("brake_reverse")
		await physics_frame
		if gm.current_state == 3:
			break
	_release_all_inputs()

	_assert(st["caught"], "Advancing lava wave caught stationary/idling car inside warning zone")
	_assert(gm.current_state == 3 and gm.finish_reason == "caught_by_lava", "Idling death ended run via finish_run('caught_by_lava')")
	_assert(gs.results_screen != null and gs.results_screen.visible and gs.results_screen.title_label.text == "CAUGHT BY LAVA!", "ResultsScreen shows CAUGHT BY LAVA! on idle death")

	gs.queue_free()
	await process_frame
	await process_frame

func _test_retry_cleanup() -> void:
	print("\n-> [4/4] Testing Retry cleanup clears advancing wave, rumble, glow, and game over state...")
	var gs := await _spawn_endless_game("blue_flame_truck")
	await _setup_at_hell_approach(gs, 0, 93800.0)

	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
	var veh: VehicleController = gs.vehicle as VehicleController
	var gm := gs.game_manager
	var cam := gs.follow_camera as FollowCamera

	var st := {"wave_started": false}
	gen.hell_exit_lava_started.connect(func(_h, _ci): st["wave_started"] = true)
	for _f in range(320):
		_drive_balanced_step(veh)
		await physics_frame
		if st["wave_started"]:
			break
	_release_all_inputs()
	await physics_frame
	await physics_frame

	gm.restart_run()
	await process_frame
	await process_frame

	_assert(gm.current_state == 1 and gm.finish_reason == "", "Post-Retry GameManager back in PLAYING with empty finish_reason")
	_assert(gen._spawned_hell_exit_lava_cycles.is_empty(), "Retry cleared _spawned_hell_exit_lava_cycles")
	_assert(not bool(cam.get("_lava_chase_active")), "Retry cleared FollowCamera._lava_chase_active")
	_assert(not bool(host.get("_lava_chase_warning_active")), "Retry cleared BiomeEnvironmentHost._lava_chase_warning_active")
	_assert(gs.results_screen == null or not gs.results_screen.visible, "Retry hid ResultsScreen")

	gs.queue_free()
	await process_frame
	await process_frame
