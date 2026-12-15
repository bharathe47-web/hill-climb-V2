extends SceneTree

## Step 4 Verification Harness (Real Open Road Gap + Physical Terrain Ramp):
## - Logs requested x, exclusion pass/reject, and confirms gap + raised ramp appear in collision & visuals
## - Logs RoadCollisionChunk polygon size every frame across commit (never 0)
## - Measures prepare vs commit frame time
## - Tests low/average speed (rolls up ramp, falls short into gap, triggers crash/full restart at 0m)
## - Tests held fast speed (launches cleanly over gap using physical terrain ramp, zero UI boost)
## - Tests makeshift_prop optional variant + slow/careless crash flow

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")

var _failures := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)

func _collect_collision_bounds(sb: StaticBody2D) -> Dictionary:
	var min_sz := 999999
	var count := 0
	var polys: Array[PackedVector2Array] = []
	for c in sb.get_children():
		if c is CollisionPolygon2D and String(c.name).begins_with("RoadCollisionChunk_"):
			var p := (c as CollisionPolygon2D).polygon
			min_sz = mini(min_sz, p.size())
			count += 1
			polys.append(p)
	return {"min_sz": min_sz if count > 0 else 0, "count": count, "polys": polys}

func _has_collision_at_x(polys: Array[PackedVector2Array], x_px: float) -> bool:
	for p in polys:
		if p.size() < 4:
			continue
		var top_n := p.size() - 2
		var x_first := p[0].x
		var x_last := p[top_n - 1].x
		if x_px >= x_first - 0.5 and x_px <= x_last + 0.5:
			return true
	return false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	RouteRegistry.dev_unlock_all_routes = true
	var mode = ModeScene.instantiate()
	mode.start_with_selection = false
	mode.default_state_id = "tamil_nadu"
	root.add_child(mode)
	for _i in 12:
		await process_frame

	var terr: IndianRoadTerrainV2 = mode.active_terrain
	var veh: VehicleController = mode.active_vehicle
	var storm: StormEventController = mode._storm_controller
	var sb := terr.collision_poly.get_parent() as StaticBody2D

	print("=== STEP 4: VERIFY STORM GAPS, TIMING & COLLISION CONTINUITY ===")
	storm._storm_trigger_m = 9999.0
	storm._storm_end_m = 99999.0
	var last_cx := -1.0
	for si in range(3):
		var scan_start := 45000.0 if last_cx < 0.0 else (last_cx + storm.MIN_STRIKE_SPACING_PX)
		var cx := storm._find_best_storm_strike_x(scan_start, terr.total_length_px - 9000.0, si)
		if cx < 0.0:
			# Refresh route cleanly if prior strikes consumed the remaining open bays before finish
			mode.start_route(mode.active_route)
			for _rf in range(10):
				await process_frame
			terr = mode.active_terrain
			veh = mode.active_vehicle
			storm = mode._storm_controller
			storm._storm_trigger_m = 9999.0
			storm._storm_end_m = 99999.0
			sb = terr.collision_poly.get_parent() as StaticBody2D
			scan_start = 45000.0 + float(si) * 6000.0
			cx = storm._find_best_storm_strike_x(scan_start, terr.total_length_px - 9000.0, si)
		_check(cx > 0.0, "Gap #%d could not find clear slot" % (si + 1))
		if cx < 0.0:
			continue
		last_cx = cx

		var pre_info := _collect_collision_bounds(sb)
		_check(_has_collision_at_x(pre_info["polys"], cx), "Expected solid collision BEFORE strike at x=%.1fm" % (cx * 0.01))

		var hole_cfg := terr.build_storm_pothole_cfg(cx, storm._rng, si)
		var expected_w_min: float = [310.0, 320.0, 340.0][si]
		var expected_w_max: float = [330.0, 340.0, 360.0][si]
		_check(float(hole_cfg["gap_width"]) >= expected_w_min and float(hole_cfg["gap_width"]) <= expected_w_max, "Gap #%d width %.1f outside tier [%.1f..%.1f]" % [si + 1, float(hole_cfg["gap_width"]), expected_w_min, expected_w_max])
		_check(float(hole_cfg.get("ramp_angle_deg", 0.0)) >= 16.5 and float(hole_cfg.get("ramp_angle_deg", 0.0)) <= 18.5, "Gap #%d ramp_angle_deg out of range" % (si + 1))
		_check(float(hole_cfg.get("ramp_length", 0.0)) >= 500.0, "Gap #%d ramp_length < 5m" % (si + 1))
		_check(String(hole_cfg.get("ramp_style", "")) == "broken_road", "Gap #%d default ramp_style must be broken_road" % (si + 1))
		_check(int(hole_cfg.get("variant", -1)) == (si % 3), "Gap #%d variant mismatch" % (si + 1))
		_check(int(hole_cfg.get("branch_count", 0)) == (1 + (si % 3)), "Gap #%d branch_count mismatch" % (si + 1))
		var t_prep0 := Time.get_ticks_usec()
		var prep := terr.prepare_storm_pothole(hole_cfg)
		var prep_ms := float(Time.get_ticks_usec() - t_prep0) / 1000.0
		_check(bool(prep.get("ok", false)), "prepare_storm_pothole failed at %.1fm" % (cx * 0.01))

		var t_com0 := Time.get_ticks_usec()
		var ok := terr.commit_prepared_storm_pothole(prep)
		var com_ms := float(Time.get_ticks_usec() - t_com0) / 1000.0
		_check(ok, "commit_prepared_storm_pothole failed at %.1fm" % (cx * 0.01))
		_check(com_ms < 45.0, "commit_prepared_storm_pothole exceeded budget: %.2fms" % com_ms)

		var vfx = terr.get_meta("_last_storm_strike_vfx", null)
		_check(is_instance_valid(vfx) and bool(vfx._active), "Gap #%d StormStrikeVFX must activate on commit" % (si + 1))
		_check(vfx._branches.size() == int(hole_cfg["branch_count"]), "Gap #%d StormStrikeVFX branch count mismatch" % (si + 1))

		var post_info := _collect_collision_bounds(sb)
		_check(int(pre_info["min_sz"]) >= 4 and int(post_info["min_sz"]) >= 4, "Collision chunk dropped to zero size (%d -> %d)" % [int(pre_info["min_sz"]), int(post_info["min_sz"])])
		_check(not _has_collision_at_x(post_info["polys"], float(hole_cfg["x"])), "Collision STILL present inside open gap x=%.1fm!" % (float(hole_cfg["x"]) * 0.01))
		_check(_has_collision_at_x(post_info["polys"], float(hole_cfg["x_start"]) - 60.0), "Missing left edge solid collision before gap!")
		_check(_has_collision_at_x(post_info["polys"], float(hole_cfg["x_end"]) + 60.0), "Missing right edge solid collision after gap!")

		# Check 10 frames right after swap to ensure collision chunks stay valid across physics steps
		var min_frame_sz := int(post_info["min_sz"])
		for _fr in range(10):
			await physics_frame
			await process_frame
			var fr_info := _collect_collision_bounds(sb)
			min_frame_sz = mini(min_frame_sz, int(fr_info["min_sz"]))
		_check(min_frame_sz >= 4, "Collision dropped to 0 during post-strike frames")

		var entry := {
			"hole_cfg": hole_cfg,
			"crossed": false,
			"crashed": false,
			"fall_trigger": null,
		}
		storm._spawn_gap_warning_and_trigger(entry, mode.follow_camera)
		storm._storm_potholes.append(entry)

		print("[GAP %d] center=%.1fm span=[%.1fm..%.1fm] (w=%.2fm var=%d forks=%d) | pre_chunks=%d post_chunks=%d min_poly=%d | gap_open=true | prep=%.2fms commit=%.2fms" % [
			si + 1, float(hole_cfg["x"]) * 0.01, float(hole_cfg["x_start"]) * 0.01, float(hole_cfg["x_end"]) * 0.01,
			float(hole_cfg["gap_width"]) * 0.01, int(hole_cfg["variant"]), int(hole_cfg["branch_count"]),
			int(pre_info["count"]), int(post_info["count"]), min_frame_sz, prep_ms, com_ms
		])

	# TEST A: Slow/careless approach (~440 px/s = 15.8 km/h) -> rolls up physical ramp, falls short into Gap #1, triggers full restart
	storm._storm_trigger_m = 9999.0
	storm._storm_end_m = 99999.0
	var gap_entry0: Dictionary = storm._storm_potholes[0]
	var gap0: Dictionary = gap_entry0["hole_cfg"]
	var g0_ramp0 := float(gap0["ramp_start_x"])
	var g0_start := float(gap0["x_start"])
	var g0_end := float(gap0["x_end"])
	var ax0 := g0_ramp0 - 1500.0
	for part in [veh, veh.rear_wheel, veh.front_wheel]:
		if part is RigidBody2D and is_instance_valid(part):
			(part as RigidBody2D).freeze = false
			(part as RigidBody2D).set_deferred("freeze", false)
	veh.reset_vehicle(Vector2(ax0, terr.get_height_at(ax0) - 54.0))

	var crash_signaled := {"hit": false, "veh_crashed": 0}
	storm.storm_gap_crashed.connect(func(_hc): crash_signaled["hit"] = true)
	veh.crashed.connect(func(): crash_signaled["veh_crashed"] += 1)

	var fell_below_road := false
	for _f in range(700):
		if not is_instance_valid(veh):
			break
		Input.action_release("tilt_left")
		Input.action_release("tilt_right")
		if veh.linear_velocity.x < 440.0:
			Input.action_press("accelerate")
		else:
			Input.action_release("accelerate")
		var lowest_y := veh.global_position.y + 40.0
		if is_instance_valid(veh.front_wheel):
			lowest_y = maxf(lowest_y, veh.front_wheel.global_position.y)
		if is_instance_valid(veh.rear_wheel):
			lowest_y = maxf(lowest_y, veh.rear_wheel.global_position.y)
		if veh.global_position.x > g0_start - 30.0 and veh.global_position.x < g0_end + 30.0 and lowest_y > terr.get_height_at(g0_end) + 12.0:
			fell_below_road = true
		if bool(crash_signaled["hit"]):
			break
		await physics_frame
	Input.action_release("accelerate")

	_check(fell_below_road, "TEST A (slow drive): Vehicle never fell below road inside storm gap [%.1fm..%.1fm]" % [g0_start * 0.01, g0_end * 0.01])
	_check(bool(crash_signaled["hit"]), "TEST A (slow drive): storm_gap_crashed signal did not fire when falling into gap!")
	_check(mode._is_restarting_run, "TEST A (slow drive): Controller must enter crash/restart flow (_is_restarting_run=true)")
	_check(is_instance_valid(mode.hud) and mode.hud.toast_label.text == "SWEPT AWAY BY THE STORM!", "TEST A (slow drive): Expected 'SWEPT AWAY BY THE STORM!' toast, got '%s'" % (mode.hud.toast_label.text if is_instance_valid(mode.hud) else "null"))
	print("[TEST A: SLOW DRIVE CRASHES] fell_below_road=%s crash_signaled=%s veh_crashed=%d restarting_run=%s toast='%s' mode_state=%d" % [
		str(fell_below_road), str(crash_signaled["hit"]), int(crash_signaled["veh_crashed"]), str(mode._is_restarting_run), mode.hud.toast_label.text, mode.current_state
	])

	# Wait cleanly up to 3s wall-clock for crash restart timer to spawn fresh route at distance 0
	var old_veh := veh
	var wait_deadline_ms := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < wait_deadline_ms:
		if not mode._is_restarting_run and is_instance_valid(mode.active_vehicle) and mode.active_vehicle != old_veh:
			break
		await process_frame
	for _w2 in range(10):
		await process_frame

	terr = mode.active_terrain
	veh = mode.active_vehicle
	storm = mode._storm_controller
	_check(veh.global_position.x < 600.0, "Restart must place new vehicle at route start (~0m), got x=%.1fm" % (veh.global_position.x * 0.01))
	_check((terr.get_meta("storm_gaps", []) as Array).is_empty(), "Restart must heal all storm gaps on fresh terrain")
	_check(mode.session_coins == 0, "Full restart must reset session_coins to 0")
	_check(absf(veh.current_fuel - veh.max_fuel) < 0.1 and absf(veh.current_nitro - veh.max_nitro) < 0.1, "Full restart must restore fuel and nitro to max")
	_check(mode.hud.get("ramp_button") == null and not InputMap.has_action("ramp_boost"), "Obsolete ramp button / ramp_boost input must be absent")

	# TEST B: Deliberate held full throttle (~21-24 km/h) up physical broken_road ramp clears gap purely by physics
	storm._storm_trigger_m = 9999.0
	storm._storm_end_m = 99999.0
	var g_x := storm._find_best_storm_strike_x(54000.0, terr.total_length_px - 9000.0, 0)
	_check(g_x > 0.0, "TEST B: could not find clear slot")
	if g_x < 0.0:
		quit(1)
		return
	var gcfg := terr.build_storm_pothole_cfg(g_x, storm._rng, 0)
	_check(terr.apply_storm_pothole(gcfg), "TEST B: apply_storm_pothole failed")
	var entry_b := {"hole_cfg": gcfg, "crossed": false, "crashed": false, "fall_trigger": null}
	storm._spawn_gap_warning_and_trigger(entry_b, mode.follow_camera)
	storm._storm_potholes.append(entry_b)

	var gb_ramp0 := float(gcfg["ramp_start_x"])
	var gb_start := float(gcfg["x_start"])
	var gb_end := float(gcfg["x_end"])
	var bx0 := gb_ramp0 - 1800.0
	veh.reset_vehicle(Vector2(bx0, terr.get_height_at(bx0) - 54.0))

	Input.action_press("accelerate")
	var min_air_y := INF
	for _f in range(500):
		if not is_instance_valid(veh) or not veh.is_active:
			break
		Input.action_release("tilt_left")
		Input.action_release("tilt_right")
		if veh.global_position.x >= gb_start and veh.global_position.x <= gb_end:
			min_air_y = minf(min_air_y, veh.global_position.y)
		await physics_frame
		if veh.global_position.x > gb_end + 320.0 and veh.is_grounded:
			break
	Input.action_release("accelerate")

	_check(not bool(entry_b["crashed"]), "TEST B (held fast speed): Vehicle crashed instead of clearing physical ramp gap!")
	_check(bool(entry_b["crossed"]) or (is_instance_valid(veh) and veh.global_position.x > gb_end), "TEST B (held fast speed): Vehicle did not land safely past gap end (x=%.1fm vs end=%.1fm active=%s)" % [
		veh.global_position.x * 0.01 if is_instance_valid(veh) else -1.0, gb_end * 0.01, str(veh.is_active if is_instance_valid(veh) else false)
	])
	print("[TEST B: PHYSICAL RAMP JUMP (BROKEN_ROAD)] gap=[%.1fm..%.1fm] min_air_y=%.1f (road=%.1f) landed_x=%.1fm crossed=%s active=%s" % [
		gb_start * 0.01, gb_end * 0.01, min_air_y, terr.get_height_at(g_x), veh.global_position.x * 0.01, str(entry_b["crossed"]), str(veh.is_active)
	])

	# TEST C: Optional makeshift_prop zone style + slow/careless approach fails into gap cleanly
	mode.start_route(mode.active_route)
	for _w3 in range(10):
		await process_frame
	terr = mode.active_terrain
	veh = mode.active_vehicle
	storm = mode._storm_controller
	storm._storm_trigger_m = 9999.0
	storm._storm_end_m = 99999.0

	var g_x2 := storm._find_best_storm_strike_x(56000.0, terr.total_length_px - 9000.0, 2)
	_check(g_x2 > 0.0, "TEST C: could not find clear slot")
	var gcfg2 := terr.build_storm_pothole_cfg(g_x2, storm._rng, 2)
	gcfg2["ramp_style"] = "makeshift_prop"
	_check(terr.apply_storm_pothole(gcfg2), "TEST C: apply_storm_pothole failed")
	var entry_c := {"hole_cfg": gcfg2, "crossed": false, "crashed": false, "fall_trigger": null}
	storm._spawn_gap_warning_and_trigger(entry_c, mode.follow_camera)
	storm._storm_potholes.append(entry_c)

	var gc_ramp0 := float(gcfg2["ramp_start_x"])
	var cx0 := gc_ramp0 - 1500.0
	veh.reset_vehicle(Vector2(cx0, terr.get_height_at(cx0) - 54.0))

	for _f in range(700):
		if not is_instance_valid(veh) or not veh.is_active or bool(entry_c["crashed"]):
			break
		if veh.linear_velocity.x < 440.0:
			Input.action_press("accelerate")
		else:
			Input.action_release("accelerate")
		await physics_frame
	Input.action_release("accelerate")

	_check(bool(entry_c["crashed"]) and mode._is_restarting_run, "TEST C (makeshift_prop + slow approach): Slow drive must crash into gap and trigger full restart")
	print("[TEST C: MAKESHIFT_PROP + SLOW APPROACH CRASHES] style=%s crashed=%s restarting=%s" % [
		str(gcfg2["ramp_style"]), str(entry_c["crashed"]), str(mode._is_restarting_run)
	])

	if _failures == 0:
		print("✓ ALL STEP 4 STORM GAP, CRASH & RAMP CROSSING TESTS PASSED")
	else:
		printerr("✗ %d STEP 4 FAILURE(S)" % _failures)
	quit(1 if _failures > 0 else 0)
