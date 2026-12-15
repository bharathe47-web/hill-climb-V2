extends SceneTree

## Integration + Physics test for Indian Roads V2 Storm Event + Physical Launch Ramp (Tamil Nadu).

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const ProfileData = preload("res://scripts/modes/indian_roads/IndianRoadProfileData.gd")

var _failures := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)

func _init() -> void:
	call_deferred("_run")

func _teleport_and_roll(veh: VehicleController, terr: IndianRoadTerrainV2, x_px: float, speed_px_s: float) -> void:
	var y_px := terr.get_height_at(x_px) - 52.0
	var ang := atan2(terr.get_height_at(x_px + 40.0) - terr.get_height_at(x_px - 40.0), 80.0)
	for rb in [veh, veh.rear_wheel, veh.front_wheel]:
		if is_instance_valid(rb):
			rb.freeze = false
			rb.set_deferred("freeze", false)
	veh.reset_vehicle(Vector2(x_px, y_px))
	veh.rotation = ang
	PhysicsServer2D.body_set_state(veh.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(ang, Vector2(x_px, y_px)))
	var vel := Vector2(cos(ang), sin(ang)) * speed_px_s
	for rb in [veh, veh.rear_wheel, veh.front_wheel]:
		if is_instance_valid(rb):
			rb.linear_velocity = vel
			PhysicsServer2D.body_set_state(rb.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, vel)

func _verify_collision_continuity(terr: IndianRoadTerrainV2, tag: String) -> void:
	var sb := terr.collision_poly.get_parent()
	var chunks: Array[CollisionPolygon2D] = []
	for c in sb.get_children():
		if c is CollisionPolygon2D and String(c.name).begins_with("RoadCollisionChunk_"):
			chunks.append(c)
	chunks.sort_custom(func(a, b): return String(a.name) < String(b.name))
	_check(chunks.size() > 10, "%s: expected multiple collision chunks" % tag)
	var surface := PackedVector2Array()
	for ci in chunks.size():
		var poly := chunks[ci].polygon
		var top := poly.slice(0, poly.size() - 2)
		if ci > 0:
			_check(top[0] == surface[surface.size() - 1], "%s: gap between chunk %d and %d" % [tag, ci - 1, ci])
			top = top.slice(1)
		surface.append_array(top)
	_check(surface == terr.road_points, "%s: chunked collision top surface must match road_points exactly" % tag)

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
	var storm_ctrl: StormEventController = mode._storm_controller
	var tn_weather = mode._tn_weather
	var hud: IndianRoadsHUD = mode.hud

	_check(is_instance_valid(terr), "terrain must exist")
	_check(is_instance_valid(veh), "vehicle must exist")
	_check(is_instance_valid(storm_ctrl), "storm controller must exist")
	_check(is_instance_valid(hud), "hud must exist")

	# 1. Verify complete removal of obsolete ramp pickups, HUD button/counter, and ramp_boost input action
	var pickup_xs: Array = terr.get_meta("jump_ramp_pickup_xs", [])
	_check(pickup_xs.is_empty(), "early-route jump_ramp_pickup_xs must be empty, got %s" % str(pickup_xs))
	_check(not ResourceLoader.exists("res://scenes/pickups/JumpRampPickup.tscn"), "JumpRampPickup.tscn must be removed")
	_check(hud.get("ramp_label") == null and hud.get_node_or_null("%RampLabel") == null, "persistent ramp counter must be absent from HUD")
	_check(hud.get("ramp_button") == null and hud.get_node_or_null("%RampButton") == null, "obsolete ramp_button must be absent from HUD")
	_check(not InputMap.has_action("ramp_boost"), "obsolete ramp_boost InputMap action must be removed")
	_check(not storm_ctrl.has_signal("ramp_boost_triggered"), "obsolete ramp_boost_triggered signal must be removed")

	# Track all storm transitions + HUD announcements chronologically
	var storm_states: Array[String] = []
	var storm_toasts: Array[String] = []
	storm_ctrl.storm_state_changed.connect(func(s: String):
		storm_states.append(s)
		storm_toasts.append(hud.toast_label.text if is_instance_valid(hud.toast_label) else "")
	)

	# 3. Check deterministic storm trigger distance (25-35% of 1200m = 300-420m)
	var trig_m: float = storm_ctrl.get_storm_trigger_m()
	print("[INFO] Seeded storm trigger @ %.1fm (end @ %.1fm), planned strikes: %d" % [trig_m, storm_ctrl._storm_end_m, storm_ctrl.get_planned_strike_count()])
	_check(trig_m >= 300.0 and trig_m <= 420.0, "TN storm trigger %.1fm out of 25-35%% [300..420]" % trig_m)
	_check(storm_ctrl.get_planned_strike_count() >= 1 and storm_ctrl.get_planned_strike_count() <= 3, "planned strike count out of 1..3")

	# 4. Trigger WARNING state (advance past zone 2 boundary first so zone toast doesn't collide)
	_teleport_and_roll(veh, terr, (trig_m - 12.0) * 100.0, 600.0)
	for _i in 3:
		await physics_frame
	_check(storm_ctrl.phase == storm_ctrl.StormPhase.WARNING, "expected WARNING phase before trigger")
	_check("warning" in storm_states, "expected storm_state_changed('warning')")
	_check("STORM APPROACHING!" in storm_toasts, "expected STORM APPROACHING toast on warning frame, got %s" % str(storm_toasts))

	# 5. Trigger ACTIVE state & first offscreen lightning strike (requires > 140m lookahead ahead of player)
	var strike_sync := {"flash": 0.0, "spike": 0.0, "vfx_active": false}
	storm_ctrl.storm_pothole_spawned.connect(func(_hc):
		strike_sync["flash"] = tn_weather._lightning_flash
		strike_sync["spike"] = tn_weather._screen_flash_spike
		var lv = terr.get_meta("_last_storm_strike_vfx", null)
		strike_sync["vfx_active"] = is_instance_valid(lv) and bool(lv._active)
	, CONNECT_ONE_SHOT)
	var first_strike_m: float = storm_ctrl._strike_trigger_ms[0] if not storm_ctrl._strike_trigger_ms.is_empty() else (trig_m + 2.0)
	var strike_player_x := maxf(trig_m + 14.0, first_strike_m + 2.0) * 100.0
	_teleport_and_roll(veh, terr, strike_player_x, 700.0)
	for _i in 4:
		await physics_frame
	_check(storm_ctrl.phase == storm_ctrl.StormPhase.ACTIVE, "expected ACTIVE storm phase")
	_check("active" in storm_states, "expected storm_state_changed('active')")
	_check(tn_weather._storm_active == true, "TamilNaduWeatherController should be in storm state")
	_check(float(strike_sync["flash"]) > 0.9, "expected synced lightning bolt flash on exact strike commit frame")
	_check(float(strike_sync["spike"]) > 0.9, "expected crisp 1-2 frame screen flash spike on exact strike commit frame")
	_check(bool(strike_sync["vfx_active"]), "expected world StormStrikeVFX active on exact commit frame")
	_check(tn_weather._lightning_flash > 0.2, "expected screen lightning glow still fading after strike")

	var holes: Array[Dictionary] = storm_ctrl.get_spawned_storm_potholes()
	_check(holes.size() >= 1, "expected at least 1 storm road gap created on strike")
	var hole0: Dictionary = holes[0]
	var h0_x := float(hole0["x"])
	var h0_start := float(hole0["x_start"])
	var h0_end := float(hole0["x_end"])
	print("[INFO] First storm strike gap @ %.1fm [%.1fm..%.1fm]" % [h0_x * 0.01, h0_start * 0.01, h0_end * 0.01])
	_check(h0_x >= strike_player_x + 14000.0, "storm strike x=%.0f must be > PRELOAD_LOOKAHEAD (140m) ahead of player x=%.0f" % [h0_x, strike_player_x])

	# Verify actual missing collision across [h0_start..h0_end] and intact collision outside
	var sb_gap := terr.collision_poly.get_parent() as StaticBody2D
	var found_inside_gap := false
	var found_left := false
	var found_right := false
	for c in sb_gap.get_children():
		if c is CollisionPolygon2D and String(c.name).begins_with("RoadCollisionChunk_"):
			var p := (c as CollisionPolygon2D).polygon
			_check(p.size() >= 4, "chunk %s has invalid polygon size %d" % [c.name, p.size()])
			var top_n := p.size() - 2
			var xf := p[0].x
			var xl := p[top_n - 1].x
			if h0_x > xf + 2.0 and h0_x < xl - 2.0:
				found_inside_gap = true
			if (h0_start - 40.0) >= xf - 1.0 and (h0_start - 40.0) <= xl + 1.0:
				found_left = true
			if (h0_end + 40.0) >= xf - 1.0 and (h0_end + 40.0) <= xl + 1.0:
				found_right = true
	_check(not found_inside_gap, "collision must have a real gap across [%.1fm..%.1fm]" % [h0_start * 0.01, h0_end * 0.01])
	_check(found_left and found_right, "collision edges must stay solid immediately before & after the gap")

	# 6. Verify physical launch ramp geometry (raised smooth C1 incline) & fast approach clears gap purely by physics
	var h0_ramp0 := float(hole0["ramp_start_x"])
	var orig_h0_end_y := terr.get_height_at(h0_end)
	var lifted_h0_lip_y := terr.get_height_at(h0_start - 20.0)
	_check(lifted_h0_lip_y < orig_h0_end_y - 40.0, "physical ramp lip y=%.1f must rise above far side y=%.1f" % [lifted_h0_lip_y, orig_h0_end_y])
	_teleport_and_roll(veh, terr, h0_ramp0 - 1600.0, 580.0)
	Input.action_press("accelerate")
	var min_veh_y := INF
	for _f in range(500):
		if not is_instance_valid(veh) or not veh.is_active:
			break
		Input.action_release("tilt_left")
		Input.action_release("tilt_right")
		if veh.global_position.x > h0_start and veh.global_position.x < h0_end:
			min_veh_y = minf(min_veh_y, veh.global_position.y)
		if veh.global_position.x > h0_end + 320.0 and veh.is_grounded:
			break
		await physics_frame
	Input.action_release("accelerate")
	Input.action_release("tilt_left")
	Input.action_release("tilt_right")

	_check(is_instance_valid(veh) and veh.is_active and veh.global_position.x > h0_end, "vehicle should clear storm gap with held fast speed up physical ramp (pos.x=%.0f vs end=%.0f active=%s)" % [
		veh.global_position.x if is_instance_valid(veh) else -1.0, h0_end, str(veh.is_active if is_instance_valid(veh) else false)
	])
	var road_at_center := terr.get_height_at(h0_x)
	print("[INFO] Physical ramp jump @ %.1fm: road_y=%.1f, vehicle min_y=%.1f (lift=%.1f px)" % [h0_x * 0.01, road_at_center, min_veh_y, road_at_center - min_veh_y])

	# 7. Check Storm Clearing transition BEFORE testing terminal gap crash
	if storm_ctrl.phase != storm_ctrl.StormPhase.DONE and is_instance_valid(veh):
		_teleport_and_roll(veh, terr, (trig_m + 335.0) * 100.0, 500.0)
		for _i in 4:
			await physics_frame
			await process_frame
	_check("clearing" in storm_states, "expected storm_state_changed('clearing') when past storm end (phase=%d mode_state=%d states=%s)" % [storm_ctrl.phase, mode.current_state, str(storm_states)])
	_check(tn_weather._storm_active == false, "weather controller must return to normal after storm clears")

	# 8. Test slow/careless approach onto physical ramp (rolls up ramp, falls short into gap #2, restarts at 0m cleanly)
	if not is_instance_valid(veh):
		veh = mode.active_vehicle
	_check(is_instance_valid(veh) and veh.is_active, "vehicle must still be active before Step 8")
	var test_x2 := storm_ctrl._find_best_storm_strike_x(clampf(h0_x + storm_ctrl.MIN_STRIKE_SPACING_PX, 50000.0, 82000.0), terr.total_length_px - 9000.0, 2)
	_check(test_x2 > 0.0, "could not find clean slot for second storm gap")
	var hole1 := terr.build_storm_pothole_cfg(test_x2, storm_ctrl._rng, 2)
	hole1["ramp_style"] = "makeshift_prop"
	_check(terr.apply_storm_pothole(hole1), "second apply_storm_pothole failed")
	var entry1 := {"hole_cfg": hole1, "crossed": false, "crashed": false, "fall_trigger": null}
	storm_ctrl._spawn_gap_warning_and_trigger(entry1, mode.follow_camera)
	storm_ctrl._storm_potholes.append(entry1)

	var gap_crash_hit := {"val": false}
	storm_ctrl.storm_gap_crashed.connect(func(_hc): gap_crash_hit["val"] = true)

	var h1_ramp0 := float(hole1["ramp_start_x"])
	_teleport_and_roll(veh, terr, h1_ramp0 - 1500.0, 440.0)
	for _f in range(520):
		if not is_instance_valid(veh):
			break
		if veh.linear_velocity.x < 460.0:
			Input.action_press("accelerate")
		else:
			Input.action_release("accelerate")
		Input.action_release("tilt_left")
		Input.action_release("tilt_right")
		if bool(gap_crash_hit["val"]):
			break
		await physics_frame
	Input.action_release("accelerate")

	_check(bool(gap_crash_hit["val"]), "slow/careless approach must fall short into gap and emit storm_gap_crashed")
	_check(mode._is_restarting_run, "gap crash must enter full restart flow")

	# 9. Verify crash full restart resets distance=0, coins=0, heals storm gaps
	mode.session_coins = 350
	var prev_veh := veh
	var dl_ms := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < dl_ms and mode._is_restarting_run:
		await process_frame
	for _w in range(8):
		await process_frame
	if is_instance_valid(mode.active_vehicle) and mode.active_vehicle == prev_veh:
		mode.start_route(mode.active_route)
		for _i in 8:
			await process_frame
	_check(mode.session_distance_m < 6.0 and mode.active_vehicle.global_position.x < 600.0, "full restart must reset player to 0m start")
	_check(mode.session_coins == 0, "full restart must reset run session_coins to 0")
	_check((mode.active_terrain.get_meta("storm_gaps", []) as Array).is_empty(), "restart must heal all prior storm gaps")

	if _failures == 0:
		print("✓ STORM EVENT & JUMP RAMP TESTS PASSED (TAMIL NADU)")
	else:
		printerr("✗ %d STORM TEST FAILURE(S)" % _failures)
	quit(1 if _failures > 0 else 0)
