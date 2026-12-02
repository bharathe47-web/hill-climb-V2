extends SceneTree

const VehicleRegistry = preload("res://scripts/vehicle/VehicleRegistry.gd")
const TerrainGeneratorScript = preload("res://scripts/terrain/TerrainGenerator.gd")

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("\n=================================================================")
	print("--- FIX GUIDE REGRESSION & VERIFICATION SUITE ---")
	print("=================================================================")

	await _test_nitro_scarcity()
	await _test_fuel_drain_and_spacing()
	await _test_wheel_attachment_under_speed_and_nitro()
	await _test_coin_and_fuel_survival_art_and_smooth_spin()

	print("\n=================================================================")
	if failures == 0:
		print("✓ ALL FIX GUIDE VERIFICATION CHECKS PASSED!")
	else:
		print("✗ %d FAILURE(S) IN FIX GUIDE VERIFICATION" % failures)
	print("=================================================================")
	quit(1 if failures > 0 else 0)

func _test_nitro_scarcity() -> void:
	print("\n-> [1] Nitro scarcity (burn rate, cooldown, recharge rate)")
	var veh: VehicleController = VehicleRegistry.instantiate_vehicle("blue_flame_truck")
	root.add_child(veh)
	veh.freeze = true
	check(is_equal_approx(veh.nitro_consumption_rate, 25.0), "Nitro consumption rate stays 25.0/s (4s full burn)")
	check(veh.nitro_recharge_rate >= 4.0 and veh.nitro_recharge_rate <= 6.0, "Nitro recharge rate in 4-6/s range (got %.1f)" % veh.nitro_recharge_rate)
	check(veh.nitro_recharge_cooldown >= 0.4, "Nitro recharge cooldown enabled (got %.2fs)" % veh.nitro_recharge_cooldown)
	check(is_equal_approx(veh.nitro_boost_force, 7000.0), "Nitro boost force untouched (7000.0)")
	check(is_equal_approx(veh.nitro_torque_multiplier, 1.6), "Nitro torque multiplier untouched (1.6)")

	veh.current_nitro = 50.0
	veh.set_nitro_active(true)
	for i in 12: # 0.2s burn -> drops to ~45.0
		await physics_frame
	var post_burn := veh.current_nitro
	check(post_burn < 46.5 and post_burn > 43.5, "0.2s nitro burn drops from 50 -> %.2f" % post_burn)

	veh.set_nitro_active(false)
	for i in 18: # 0.3s (< 0.5s cooldown) -> must NOT recharge yet
		await physics_frame
	check(is_equal_approx(veh.current_nitro, post_burn), "No recharge during 0.5s cooldown (stays %.2f)" % veh.current_nitro)

	for i in 30: # +0.5s -> 0.3s past cooldown -> +1.5 units
		await physics_frame
	check(veh.current_nitro > post_burn + 1.0 and veh.current_nitro < post_burn + 2.5,
		"Recharges slowly after cooldown (%.2f -> %.2f)" % [post_burn, veh.current_nitro])

	veh.queue_free()
	await process_frame

func _test_fuel_drain_and_spacing() -> void:
	print("\n-> [2] Fuel input-gated drain and canister spacing")
	var game_packed := load("res://scenes/game/Game.tscn") as PackedScene
	var game := game_packed.instantiate()
	game.use_procedural_terrain = true
	root.add_child(game)
	for i in 5:
		await process_frame

	var veh: VehicleController = game.vehicle
	var gen = game.terrain_slot.get_node("TerrainGenerator")

	check(gen.fuel_interval_distance <= 6500.0, "TerrainGenerator fuel interval tightened (got %.0f px)" % gen.fuel_interval_distance)
	check(gen.total_fuel_spawned >= 1, "Initial track spawns reachable fuel canister (%d spawned)" % gen.total_fuel_spawned)

	Input.action_release("accelerate")
	var f0: float = veh.current_fuel
	for i in 60: # 1.0s idle -> 0 drain
		await physics_frame
	check(is_equal_approx(veh.current_fuel, f0), "Idle burns 0 fuel (%.1f -> %.1f)" % [f0, veh.current_fuel])

	Input.action_press("accelerate")
	var min_fuel := f0
	var refueled := false
	for i in 600: # 10s throttle
		await physics_frame
		if veh.current_fuel > min_fuel + 10.0:
			refueled = true
		min_fuel = minf(min_fuel, veh.current_fuel)
	Input.action_release("accelerate")
	check(min_fuel < f0 - 5.0, "Accelerating drains fuel (min %.1f)" % min_fuel)
	check(refueled, "Vehicle reaches and collects Endless fuel canister comfortably before tank empties (min %.1f)" % min_fuel)

	game.queue_free()
	await process_frame

func _test_wheel_attachment_under_speed_and_nitro() -> void:
	print("\n-> [3] Front & rear wheel attachment under speed + nitro")
	var paths: Array[String] = ["res://scenes/vehicle/Vehicle.tscn"]
	for id in VehicleRegistry.get_vehicle_ids():
		paths.append(VehicleRegistry.get_vehicle(id)["scene_path"])

	for sp in paths:
		var gen := TerrainGeneratorScript.new()
		root.add_child(gen)
		var scene := load(sp) as PackedScene
		var car := scene.instantiate() as VehicleController
		root.add_child(car)
		gen.target = car
		car.reset_vehicle(Vector2(0, 380))
		car.consumes_fuel = false

		check(car.front_joint.softness <= 0.021, "%s FrontJoint softness tight (%.3f)" % [sp.get_file(), car.front_joint.softness])
		check(car.rear_joint.softness <= 0.021, "%s RearJoint softness tight (%.3f)" % [sp.get_file(), car.rear_joint.softness])

		Input.action_press("accelerate")
		var max_vis_dx_f := 0.0
		var max_vis_dx_r := 0.0
		for frame in range(180):
			if frame == 60:
				car.current_nitro = 100.0
				car.set_nitro_active(true)
			elif frame == 140:
				car.set_nitro_active(false)
			await physics_frame
			await process_frame
			var fm_vis := car._vis_body_point(car._initial_front_wheel_offset)
			var rm_vis := car._vis_body_point(car._initial_rear_wheel_offset)
			max_vis_dx_f = maxf(max_vis_dx_f, absf(car._vis_front_local.x - fm_vis.x))
			max_vis_dx_r = maxf(max_vis_dx_r, absf(car._vis_rear_local.x - rm_vis.x))

		Input.action_release("accelerate")
		car.set_nitro_active(false)
		check(max_vis_dx_f <= 2.1, "%s front wheel visual horizontal drift <= 2.1px (got %.2f px)" % [sp.get_file(), max_vis_dx_f])
		check(max_vis_dx_r <= 2.1, "%s rear wheel visual horizontal drift <= 2.1px (got %.2f px)" % [sp.get_file(), max_vis_dx_r])

		car.queue_free()
		gen.clear_terrain()
		gen.queue_free()
		await process_frame

func _test_coin_and_fuel_survival_art_and_smooth_spin() -> void:
	print("\n-> [4 & 5] Coin/Fuel Survival assets + smooth 60fps procedural coin spin")
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	root.add_child(vp)
	var cam := Camera2D.new()
	cam.position = Vector2(0, 0)
	vp.add_child(cam)
	cam.make_current()

	var coin_scene := load("res://scenes/pickups/Coin.tscn") as PackedScene
	var coin := coin_scene.instantiate() as Coin
	coin.position = Vector2(50, 0)
	vp.add_child(coin)

	var fuel_scene := load("res://scenes/pickups/FuelPickup.tscn") as PackedScene
	var fuel := fuel_scene.instantiate() as FuelPickup
	fuel.position = Vector2(-50, 0)
	vp.add_child(fuel)

	await process_frame
	await process_frame

	var cspr := coin.coin_animated_sprite
	var fspr := fuel.fuel_animated_sprite
	check(cspr != null and cspr.sprite_frames != null, "Coin has AnimatedSprite2D with SpriteFrames")
	check(cspr.sprite_frames.get_frame_count(&"default") == 6, "Coin SpriteFrames has 6 rotation frames")
	check("assets/survival/collectibles/coins/" in cspr.sprite_frames.get_frame_texture(&"default", 0).resource_path,
		"Coin uses Survival coin_rotate art (%s)" % cspr.sprite_frames.get_frame_texture(&"default", 0).resource_path)
	check(not cspr.is_playing(), "Coin discrete 9fps flipbook is stopped (procedural 60+ fps spin drives it)")

	check(fspr != null and fspr.sprite_frames != null, "FuelPickup has AnimatedSprite2D with SpriteFrames")
	check(fspr.sprite_frames.get_frame_count(&"default") == 6, "FuelPickup SpriteFrames has 6 Survival fuel frames")
	check("assets/survival/collectibles/fuel/" in fspr.sprite_frames.get_frame_texture(&"default", 0).resource_path,
		"FuelPickup uses Survival fuel_frame art (%s)" % fspr.sprite_frames.get_frame_texture(&"default", 0).resource_path)

	# Verify coin spin varies smoothly every frame across edge-on and face-on phases
	coin._spin_angle = 0.0
	coin._apply_coin_spin()
	var seen_scales: Dictionary = {}
	var saw_edge_frame := false
	var saw_back_shade := false
	for i in 45: # ~0.75s at 60fps -> > half rotation (4.7 rad/s * 0.75s = 3.5 rad > PI)
		coin._process(1.0 / 60.0)
		var q := int(round(cspr.scale.x * 1000.0))
		seen_scales[q] = true
		if cspr.frame == Coin.COIN_EDGE_FRAME:
			saw_edge_frame = true
		if cspr.modulate.r < 0.95:
			saw_back_shade = true
	check(seen_scales.size() >= 15, "Coin scale.x updates smoothly per rendered frame (%d distinct values)" % seen_scales.size())
	check(saw_edge_frame, "Coin swaps to edge-on frame (%d) when passing perpendicular" % Coin.COIN_EDGE_FRAME)
	check(saw_back_shade, "Coin applies subtle back-face shading during second half of spin")

	# Verify reset_pickup restores visual cleanly
	coin._collect()
	check(coin.is_collected and not coin.visual.visible, "Coin hides visual on collection")
	coin.reset_pickup()
	check(not coin.is_collected and coin.visual.visible and not cspr.is_playing(),
		"Coin reset_pickup restores visibility and procedural spin state")

	vp.queue_free()
	await process_frame
