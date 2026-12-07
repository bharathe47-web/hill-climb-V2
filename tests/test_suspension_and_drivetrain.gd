extends SceneTree

const GameSceneScript = preload("res://scripts/core/Game.gd")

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
	print("--- BEGIN SUSPENSION TUNING & DRIVETRAIN SPLIT TEST SUITE ---")
	print("=================================================================")

	await _test_suspension_tuning_and_impacts()
	await _test_drivetrain_forward_reverse_and_brake()

	print("\n=================================================================")
	if _fail_count == 0:
		print("✓ ALL SUSPENSION & DRIVETRAIN TESTS PASSED (%d checks)!" % _pass_count)
		print("=================================================================")
		quit(0)
	else:
		print("✗ SUSPENSION & DRIVETRAIN TESTS FAILED (%d passed, %d failed)!" % [_pass_count, _fail_count])
		print("=================================================================")
		quit(1)

func _test_suspension_tuning_and_impacts() -> void:
	print("\n-> [1/2] Verifying suspension travel tuning, softness range, and 3 hard impacts...")
	for vid in ["trophy_truck", "red_hatchback"]:
		var gs := await _spawn_endless_game(vid)
		var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
		var veh: VehicleController = gs.vehicle as VehicleController
		var rm: Vector2 = veh._initial_rear_wheel_offset
		var fm: Vector2 = veh._initial_front_wheel_offset
		veh.consumes_fuel = false

		_assert(veh.visual_travel_up > 7.0 and veh.visual_travel_down > 6.0 and veh.visual_wheel_slide > 2.0,
			"%s: exported visual suspension travel increased (up=%.1f, down=%.1f, slide=%.1f)" % [vid, veh.visual_travel_up, veh.visual_travel_down, veh.visual_wheel_slide])
		_assert(veh.rear_joint.softness >= 0.029 and veh.rear_joint.softness <= 0.111,
			"%s: suspension softness within widened tier bounds [0.03, 0.11] (got %.3f)" % [vid, veh.rear_joint.softness])

		# Impact 1: Bumpy Normal terrain
		Input.action_press("accelerate")
		var norm_up := 0.0
		var norm_unabs := 0.0
		for _i in range(200):
			await physics_frame
			await process_frame
			var dr := veh.to_local(veh.rear_wheel.global_position) - rm
			var df := veh.to_local(veh.front_wheel.global_position) - fm
			norm_up = maxf(norm_up, maxf(-dr.y, -df.y))
			norm_unabs = maxf(norm_unabs, maxf(maxf(0.0, absf(veh._vis_excess(dr.y)) - veh.visual_body_max_offset), maxf(0.0, absf(veh._vis_excess(df.y)) - veh.visual_body_max_offset)))
		Input.action_release("accelerate")
		_assert(norm_up > 1.5 and norm_unabs < 0.05,
			"%s [Normal bumps]: visible bounce (up=%.2f px) with zero wheel separation (unabs=%.2f px)" % [vid, norm_up, norm_unabs])

		# Impact 2: Hard Heaven-launch landing
		for gx in range(25000, 36001, 10000):
			gen._update_generation(float(gx))
		veh.recover_vehicle(Vector2(30180.0, 260.0))
		await physics_frame
		veh.linear_velocity = Vector2(520.0, 460.0)
		if veh.rear_wheel:
			veh.rear_wheel.linear_velocity = Vector2(520.0, 460.0)
		if veh.front_wheel:
			veh.front_wheel.linear_velocity = Vector2(520.0, 460.0)
		var heav_up := 0.0
		var heav_unabs := 0.0
		for _i in range(110):
			await physics_frame
			await process_frame
			var dr := veh.to_local(veh.rear_wheel.global_position) - rm
			var df := veh.to_local(veh.front_wheel.global_position) - fm
			heav_up = maxf(heav_up, maxf(-dr.y, -df.y))
			heav_unabs = maxf(heav_unabs, maxf(maxf(0.0, absf(veh._vis_excess(dr.y)) - veh.visual_body_max_offset), maxf(0.0, absf(veh._vis_excess(df.y)) - veh.visual_body_max_offset)))
		_assert(heav_up > 6.0 and heav_unabs < 0.05,
			"%s [Heaven landing]: full suspension absorption (up=%.2f px, body_shift_max=20.0, unabs=%.2f px)" % [vid, heav_up, heav_unabs])

		# Impact 3: Hell landslide plunge
		for gx in range(55000, 76001, 15000):
			gen._update_generation(float(gx))
		veh.recover_vehicle(Vector2(69950.0, gen.get_surface_y_at_world_x(69950.0) - 42.0))
		await physics_frame
		veh.linear_velocity = Vector2(900.0, 0.0)
		var hell_up := 0.0
		var hell_unabs := 0.0
		for _i in range(120):
			await physics_frame
			await process_frame
			if veh.is_melting_in_lava:
				break
			var dr := veh.to_local(veh.rear_wheel.global_position) - rm
			var df := veh.to_local(veh.front_wheel.global_position) - fm
			hell_up = maxf(hell_up, maxf(-dr.y, -df.y))
			hell_unabs = maxf(hell_unabs, maxf(maxf(0.0, absf(veh._vis_excess(dr.y)) - veh.visual_body_max_offset), maxf(0.0, absf(veh._vis_excess(df.y)) - veh.visual_body_max_offset)))
		_assert(hell_unabs < 0.05,
			"%s [Hell landslide impact]: zero wheel separation throughout collapse/plunge (up=%.2f px, unabs=%.2f px)" % [vid, hell_up, hell_unabs])

		gs.queue_free()
		await process_frame

func _test_drivetrain_forward_reverse_and_brake() -> void:
	print("\n-> [2/2] Verifying FWD-primary forward drive, RWD-primary reverse drive, and unchanged braking...")
	var veh: VehicleController = load("res://scenes/vehicle/BlueFlameTruck.tscn").instantiate() as VehicleController
	root.add_child(veh)
	await process_frame
	veh.consumes_fuel = false
	veh.gravity_scale = 0.0
	if veh.rear_wheel:
		veh.rear_wheel.gravity_scale = 0.0
	if veh.front_wheel:
		veh.front_wheel.gravity_scale = 0.0
	veh.recover_vehicle(Vector2(0.0, -500.0))
	veh.is_reverse_blocked = false
	veh.edge_guard_reverse_scale = 1.0
	await physics_frame

	# Equalize wheel angular inertia if radii differ slightly? Actually read actual mass * 0.5 * r^2
	# Better yet: measure angular_velocity gained over 12 frames with gravity=0 in free space!
	# Forward drive: front_wheel must spin faster (1.0x torque) than rear_wheel (0.75x torque) when equal wheels
	var f_shape := veh.front_wheel.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var r_shape := veh.rear_wheel.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var f_r: float = (f_shape.shape as CircleShape2D).radius if (f_shape and f_shape.shape is CircleShape2D) else 18.0
	var r_r: float = (r_shape.shape as CircleShape2D).radius if (r_shape and r_shape.shape is CircleShape2D) else 18.0
	var f_inertia := 0.5 * veh.front_wheel.mass * f_r * f_r
	var r_inertia := 0.5 * veh.rear_wheel.mass * r_r * r_r

	Input.action_press("accelerate")
	for _i in range(15):
		await physics_frame
	Input.action_release("accelerate")
	var fwd_f_tau_est := veh.front_wheel.angular_velocity * f_inertia
	var fwd_r_tau_est := veh.rear_wheel.angular_velocity * r_inertia
	var fwd_ratio := fwd_f_tau_est / maxf(0.001, fwd_r_tau_est)
	_assert(fwd_f_tau_est > fwd_r_tau_est and absf(fwd_ratio - (1.0 / 0.75)) < 0.08,
		"Forward drive: front_wheel is primary (1.0x), rear_wheel is 0.75x assist (ratio=%.3f vs 1.333)" % fwd_ratio)

	# Braking check (while moving forward, even with is_reverse_blocked = true): both wheels decelerate via brake_torque
	veh.front_wheel.angular_velocity = 40.0
	veh.rear_wheel.angular_velocity = 40.0
	await physics_frame
	var w_f_before := veh.front_wheel.angular_velocity
	var w_r_before := veh.rear_wheel.angular_velocity
	veh.is_reverse_blocked = true
	Input.action_press("brake_reverse")
	for _i in range(3):
		await physics_frame
	Input.action_release("brake_reverse")
	var df_brake := w_f_before - veh.front_wheel.angular_velocity
	var dr_brake := w_r_before - veh.rear_wheel.angular_velocity
	var brake_ratio := (dr_brake * r_inertia) / maxf(0.001, df_brake * f_inertia)
	_assert(df_brake > 0.5 and dr_brake > 0.5 and absf(brake_ratio - (1.0 / 0.75)) < 0.12,
		"Braking: unchanged (both wheels apply brake_torque, rear 1.0x / front 0.75x, ratio=%.3f)" % brake_ratio)

	# Reverse drive check (from rest, is_reverse_blocked = false): rear_wheel is primary (1.0x), front_wheel is 0.75x assist
	veh.recover_vehicle(Vector2(0.0, -500.0))
	veh.is_reverse_blocked = false
	await physics_frame
	Input.action_press("brake_reverse")
	for _i in range(15):
		await physics_frame
	Input.action_release("brake_reverse")
	var rev_r_tau_est := -veh.rear_wheel.angular_velocity * r_inertia
	var rev_f_tau_est := -veh.front_wheel.angular_velocity * f_inertia
	var rev_ratio := rev_r_tau_est / maxf(0.001, rev_f_tau_est)
	_assert(rev_r_tau_est > rev_f_tau_est and absf(rev_ratio - (1.0 / 0.75)) < 0.08,
		"Reverse drive: rear_wheel is primary (1.0x), front_wheel is 0.75x assist (ratio=%.3f vs 1.333)" % rev_ratio)

	veh.queue_free()
	await process_frame
