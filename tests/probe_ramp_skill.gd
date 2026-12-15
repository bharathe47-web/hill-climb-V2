extends SceneTree

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	RouteRegistry.dev_unlock_all_routes = true
	var mode = ModeScene.instantiate()
	mode.start_with_selection = false
	mode.default_state_id = "tamil_nadu"
	root.add_child(mode)
	for _i in 10:
		await process_frame

	var terr: IndianRoadTerrainV2 = mode.active_terrain
	var storm: StormEventController = mode._storm_controller
	var veh: VehicleController = mode.active_vehicle

	var gx := storm._find_best_storm_strike_x(52000.0, terr.total_length_px - 9000.0, 1)
	if gx < 0.0:
		printerr("FAIL: Could not find clear storm slot")
		quit(1)
		return

	var gcfg := terr.build_storm_pothole_cfg(gx, storm._rng, 1)
	terr.apply_storm_pothole(gcfg)
	var entry := {"hole_cfg": gcfg, "crossed": false, "crashed": false, "fall_trigger": null}
	storm._spawn_gap_warning_and_trigger(entry, mode.follow_camera)
	storm._storm_potholes.append(entry)

	var r0 := float(gcfg["ramp_start_x"])
	var x_start := float(gcfg["x_start"])
	var x_end := float(gcfg["x_end"])
	print("Physical Ramp Gap [%.1fm..%.1fm] w=%.2fm ramp_len=%.2fm angle=%.1fdeg style=%s" % [
		x_start * 0.01, x_end * 0.01, float(gcfg["gap_width"]) * 0.01,
		float(gcfg["ramp_length"]) * 0.01, float(gcfg["ramp_angle_deg"]), str(gcfg.get("ramp_style", ""))
	])

	var target_speeds := [420.0, 480.0, 560.0, 900.0]
	var total_trials := 0
	var slow_crashed := 0
	var fast_cleared := 0

	for tspd: float in target_speeds:
		mode._run_seq += 1
		mode._is_restarting_run = false
		mode._pending_storm_crash_toast = false
		await process_frame

		var start_x := r0 - 1800.0
		for rb in [veh, veh.rear_wheel, veh.front_wheel]:
			if rb is RigidBody2D and is_instance_valid(rb):
				(rb as RigidBody2D).freeze = false
				(rb as RigidBody2D).set_deferred("freeze", false)
		veh.reset_vehicle(Vector2(start_x, terr.get_height_at(start_x) - 54.0))
		veh.is_active = true
		entry["crashed"] = false
		entry["crossed"] = false
		storm._storm_trigger_m = 9999.0

		var min_y := 9999.0
		var lip_kmh := 0.0
		var saw_lip := false
		var crashed_flag := false
		var cleared_flag := false
		for _f in range(620):
			if not is_instance_valid(veh):
				break
			if veh.linear_velocity.x < tspd:
				Input.action_press("accelerate")
			else:
				Input.action_release("accelerate")
			await physics_frame
			if not saw_lip and veh.global_position.x >= x_start - 15.0:
				saw_lip = true
				lip_kmh = veh.linear_velocity.x * 0.036
			if veh.global_position.x >= x_start and veh.global_position.x <= x_end:
				min_y = minf(min_y, veh.global_position.y)
			if bool(entry["crashed"]) or not veh.is_active:
				crashed_flag = true
				break
			if veh.global_position.x > x_end + 260.0 and veh.is_grounded:
				cleared_flag = true
				break
		Input.action_release("accelerate")
		total_trials += 1
		if tspd <= 500.0 and crashed_flag:
			slow_crashed += 1
		if tspd >= 850.0 and cleared_flag and not crashed_flag:
			fast_cleared += 1
		print("  target=%.0f px/s (lip=%.1f km/h) end_x=%.2fm -> %s" % [
			tspd, lip_kmh, veh.global_position.x * 0.01, "CLEARED" if cleared_flag else ("CRASHED" if crashed_flag else "INCOMPLETE")
		])

	var ok := (slow_crashed == 2 and fast_cleared == 1)
	print("=== SUMMARY: %d trials | slow_crashed=%d/2 | fast_cleared=%d/1 ===" % [total_trials, slow_crashed, fast_cleared])
	quit(0 if ok else 1)
