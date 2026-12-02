@tool
extends SceneTree

## Automated integration test suite for the Normal Land -> Heaven ramp-launch-and-fly transition.
## Verifies real rigid-body physics launch, 3-layer cloud ascent, fog-concealed biome swap,
## synced audio crossfade, camera framing, nose-up assist, landing, and mid-flight retry
## across all 4 vehicle classes and multiple entry speeds.

const VehicleRegistry = preload("res://scripts/vehicle/VehicleRegistry.gd")
const SaveManager = preload("res://scripts/core/SaveManager.gd")
const GameSceneScript = preload("res://scripts/core/Game.gd")
const GameManagerScript = preload("res://scripts/core/GameManager.gd")

var _passed: int = 0
var _failed: int = 0

func _assert(cond: bool, msg: String) -> bool:
	if cond:
		_passed += 1
		print("  ✓ " + msg)
		return true
	else:
		_failed += 1
		printerr("  ✗ FAILED: " + msg)
		return false

func _init() -> void:
	print("=================================================================")
	print("--- BEGIN HEAVEN RAMP-LAUNCH TRANSITION INTEGRATION TEST SUITE ---")
	print("=================================================================")

	await _test_ramp_geometry_and_decorations()
	await _test_vehicle_flight_matrix()
	await _test_mid_flight_retry_cleanup()

	print("\n=================================================================")
	if _failed == 0:
		print("✓ ALL HEAVEN TRANSITION TESTS PASSED (%d checks)!" % _passed)
		print("=================================================================")
		quit(0)
	else:
		print("✗ HEAVEN TRANSITION TESTS FAILED (%d passed, %d failed)!" % [_passed, _failed])
		print("=================================================================")
		quit(1)

func _spawn_endless_game(vehicle_id: String) -> GameScene:
	SaveManager.set_selected_vehicle_id(vehicle_id)
	var packed: PackedScene = load("res://scenes/game/Game.tscn")
	var gs: GameScene = packed.instantiate() as GameScene
	gs.use_procedural_terrain = true
	root.add_child(gs)
	await process_frame
	await process_frame
	return gs

func _test_ramp_geometry_and_decorations() -> void:
	print("\n-> [1/3] Verifying RAMP_NORMAL_TO_HEAVEN spawning, geometry, and decorations in RECURRING_900M...")
	var gs := await _spawn_endless_game("blue_flame_truck")
	var gen: TerrainGenerator = gs.terrain_slot.get_node_or_null("TerrainGenerator") as TerrainGenerator
	_assert(gen != null, "TerrainGenerator mounted in Endless Mode")

	# Generate ahead through 320m
	gen._update_generation(33000.0)
	var ramp_seg: TerrainSegment = null
	for seg in gen.active_segments:
		if seg.segment_type == TerrainSegment.SegmentType.RAMP_NORMAL_TO_HEAVEN:
			ramp_seg = seg
			break

	_assert(ramp_seg != null, "RAMP_NORMAL_TO_HEAVEN spawned in RECURRING_900M")
	if ramp_seg:
		_assert(is_equal_approx(ramp_seg.end_distance_m, 300.0), "Ramp ends at 300.0m launch lip (got %.2fm)" % ramp_seg.end_distance_m)
		_assert(ramp_seg.get_exit_slope() < -0.65, "Ramp exit slope is steep upward (got %.3f)" % ramp_seg.get_exit_slope())
		_assert(ramp_seg.decorations_root.get_node_or_null("RampWarningSign") != null, "RampWarningSign present")
		_assert(ramp_seg.decorations_root.get_node_or_null("RampSupportBeam_0") != null, "RampSupportBeam_0 present")
		_assert(ramp_seg.decorations_root.get_node_or_null("RampChainPost_0") != null, "RampChainPost_0 present")
		var has_colliders := false
		for c in ramp_seg.decorations_root.get_children():
			if c is CollisionShape2D or c is CollisionPolygon2D:
				has_colliders = true
		_assert(not has_colliders, "Ramp decorations have zero colliders")

	# Confirm HellPortal is removed and replaced by Landslide Collapse + LavaRiverHazard at 700m
	gen._update_generation(76000.0)
	var found_hell_portal := false
	for p in gen.active_portals:
		if p is HellPortal:
			found_hell_portal = true
			break
	_assert(not found_hell_portal, "No HellPortal archway spawns under revised Hell transition schedule")

	gs.queue_free()
	await process_frame

func _test_vehicle_flight_matrix() -> void:
	print("\n-> [2/3] Testing physical ramp launch, cloud ascent, fog-gated swap, audio sync, and landing across all vehicle classes...")
	var cases := [
		{"vid": "blue_flame_truck", "mode": "full_throttle", "approach_m": 276.0},
		{"vid": "trophy_truck",     "mode": "full_throttle", "approach_m": 276.0},
		{"vid": "orc_racer",        "mode": "full_throttle", "approach_m": 276.0},
		{"vid": "dune_buggy",       "mode": "full_throttle", "approach_m": 276.0},
		{"vid": "blue_flame_truck", "mode": "nitro",         "approach_m": 276.0},
		{"vid": "dune_buggy",       "mode": "nitro",         "approach_m": 276.0},
		{"vid": "trophy_truck",     "mode": "slow_approach", "approach_m": 277.0},
	]

	for c in cases:
		var vid: String = c["vid"]
		var mode: String = c["mode"]
		var approach_m: float = c["approach_m"]

		var gs := await _spawn_endless_game(vid)
		var gm: GameManager = gs.game_manager
		var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
		var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
		var cam: FollowCamera = gs.follow_camera as FollowCamera
		var veh: VehicleController = gs.vehicle as VehicleController

		# Generate terrain up to 320m first and place vehicle on the approach runway
		gen._update_generation(33000.0)
		var start_x: float = gs.start_x + approach_m * 100.0
		var start_y: float = gen.get_surface_y_at_world_x(start_x) - 45.0
		veh.recover_vehicle(Vector2(start_x, start_y))
		veh.consumes_fuel = false
		await physics_frame
		var init_vx: float = 850.0 if mode != "slow_approach" else 450.0
		veh.linear_velocity = Vector2(init_vx, 0.0)
		if veh.rear_wheel:
			veh.rear_wheel.linear_velocity = Vector2(init_vx, 0.0)
		if veh.front_wheel:
			veh.front_wheel.linear_velocity = Vector2(init_vx, 0.0)
		gm.update_distance(approach_m)
		cam.snap_to_target()
		await physics_frame

		var crashed := false
		veh.crashed.connect(func(): crashed = true)

		var saw_approach_cloud := false
		var launched := false
		var launch_vel := Vector2.ZERO
		var launch_pos := Vector2.ZERO
		var min_y := 99999.0
		var air_duration := 0.0
		var landed := false
		var saw_far := false
		var saw_mid := false
		var saw_near := false
		var saw_cam_pullback := false
		var saw_nose_up := false
		var swap_fog_density := -1.0
		var swap_audio_synced := false
		var swapped_prematurely_on_clear_frame := false
		var prev_heaven_active: bool = host.heaven_environment.is_active

		Input.action_press("accelerate")
		for step in range(720): # Up to 12 seconds
			if mode == "nitro" and veh.global_position.x >= 28200.0 and not launched:
				Input.action_press("nitro")
			await physics_frame

			var dist_m: float = (veh.global_position.x - gs.start_x) / 100.0
			var tel: Dictionary = host.get_telemetry()

			if dist_m < 298.0 and host._cloud_far_sprite.visible and host._cloud_far_sprite.modulate.a > 0.02:
				saw_approach_cloud = true

			if not prev_heaven_active and bool(tel["heaven_active"]):
				swap_fog_density = float(tel["heaven_fog_density"])
				swap_audio_synced = bool(tel["heaven_audio_swap_synced"]) and (tel["active_music_stream"] == "heaven.mp3")
				if swap_fog_density < host.HEAVEN_SWAP_FOG_THRESHOLD:
					swapped_prematurely_on_clear_frame = true
			prev_heaven_active = bool(tel["heaven_active"])

			if not launched and veh.global_position.x >= 30000.0:
				launched = true
				launch_vel = veh.linear_velocity
				launch_pos = veh.global_position
				if mode == "nitro":
					Input.action_release("nitro")

			if launched:
				if not landed:
					air_duration += 1.0 / 60.0
					min_y = minf(min_y, veh.global_position.y)
				if host._cloud_far_sprite.visible and host._cloud_far_sprite.modulate.a > 0.35:
					saw_far = true
				if host._cloud_mid_sprite.visible and host._cloud_mid_sprite.modulate.a > 0.35:
					saw_mid = true
				if host._cloud_near_sprite.visible and host._cloud_near_sprite.modulate.a > 0.35:
					saw_near = true
				if cam.zoom.x < cam.base_zoom - 0.05:
					saw_cam_pullback = true
				if veh.is_heaven_ascent_active and veh.rotation < -0.18:
					saw_nose_up = true

				if air_duration > 0.45 and veh.is_grounded and not landed:
					landed = true
					# Keep driving for 1.0s after landing to verify smooth Phase E completion
					for post_step in range(60):
						await physics_frame
					break

		Input.action_release("accelerate")
		Input.action_release("nitro")

		var launch_angle_deg := rad_to_deg(atan2(-launch_vel.y, maxf(1.0, launch_vel.x)))
		var final_tel := host.get_telemetry()
		print("  [CASE %-16s | %-13s] ang=%.1f° rise=%.0fpx air=%.2fs fog_at_swap=%.2f landed=%s" % [
			vid, mode, launch_angle_deg, launch_pos.y - min_y, air_duration, swap_fog_density, str(landed)
		])

		_assert(not crashed, "%s (%s): survived launch and landing with zero crash" % [vid, mode])
		_assert(launched and launch_angle_deg >= 30.0 and launch_angle_deg <= 46.0, "%s (%s): launch angle within target range (%.1f°)" % [vid, mode, launch_angle_deg])
		_assert(air_duration >= 1.80, "%s (%s): sustained physical airtime (%.2fs)" % [vid, mode, air_duration])
		_assert(landed, "%s (%s): landed cleanly on Heaven viaduct" % [vid, mode])
		_assert(saw_approach_cloud, "%s (%s): Phase A subtle approach cloud visible" % [vid, mode])
		_assert(saw_far and saw_mid and saw_near, "%s (%s): all 3 cloud bands traversed (far=%s mid=%s near=%s)" % [vid, mode, str(saw_far), str(saw_mid), str(saw_near)])
		_assert(saw_cam_pullback, "%s (%s): camera pulled back during climb" % [vid, mode])
		_assert(saw_nose_up, "%s (%s): vehicle banked nose-up during climb" % [vid, mode])
		_assert(not swapped_prematurely_on_clear_frame and swap_fog_density >= host.HEAVEN_SWAP_FOG_THRESHOLD, "%s (%s): biome swap happened strictly inside peak fog (density=%.2f)" % [vid, mode, swap_fog_density])
		_assert(swap_audio_synced, "%s (%s): music & ambience crossfade synced to exact swap moment" % [vid, mode])
		_assert(bool(final_tel["heaven_active"]) and not bool(final_tel["normal_active"]), "%s (%s): Heaven active exclusively after landing" % [vid, mode])
		_assert(float(final_tel["heaven_fog_density"]) < 0.05, "%s (%s): fog cleared after Phase E landing (%.3f)" % [vid, mode, float(final_tel["heaven_fog_density"])])

		gs.queue_free()
		await process_frame

func _test_mid_flight_retry_cleanup() -> void:
	print("\n-> [3/3] Testing mid-flight Retry cleanup during cloud ascent...")
	var gs := await _spawn_endless_game("blue_flame_truck")
	var gm: GameManager = gs.game_manager
	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
	var cam: FollowCamera = gs.follow_camera as FollowCamera
	var veh: VehicleController = gs.vehicle as VehicleController

	gen._update_generation(32000.0)
	var start_x: float = gs.start_x + 26500.0
	veh.recover_vehicle(Vector2(start_x, gen.get_surface_y_at_world_x(start_x) - 45.0))
	veh.consumes_fuel = false
	await physics_frame
	veh.linear_velocity = Vector2(1050.0, 0.0)
	if veh.rear_wheel:
		veh.rear_wheel.linear_velocity = Vector2(1050.0, 0.0)
	if veh.front_wheel:
		veh.front_wheel.linear_velocity = Vector2(1050.0, 0.0)
	gm.update_distance(265.0)
	await physics_frame

	Input.action_press("accelerate")
	for _i in range(480):
		await physics_frame
		if host._heaven_phase != BiomeEnvironmentHost.HeavenTransitionPhase.NONE and host._heaven_fog_density > 0.35:
			break
	Input.action_release("accelerate")

	_assert(host._heaven_phase != BiomeEnvironmentHost.HeavenTransitionPhase.NONE, "Captured vehicle mid-ascent inside cloud transition")
	gm.restart_run()
	await process_frame
	await process_frame

	var tel := host.get_telemetry()
	_assert(int(tel["heaven_phase"]) == BiomeEnvironmentHost.HeavenTransitionPhase.NONE, "Mid-flight retry reset heaven_phase to NONE")
	_assert(float(tel["heaven_fog_density"]) == 0.0, "Mid-flight retry cleared fog density to 0.0")
	_assert(not host._cloud_far_sprite.visible and not host._cloud_mid_sprite.visible and not host._cloud_near_sprite.visible, "Mid-flight retry hid all 3 transition cloud layers")
	_assert(bool(tel["normal_active"]) and not bool(tel["heaven_active"]), "Mid-flight retry restored Normal Land exclusively")
	_assert(not veh.is_heaven_ascent_active, "Mid-flight retry cleared vehicle ascent assist flag")
	_assert(not cam._heaven_ascent_active, "Mid-flight retry cleared camera ascent framing")

	gs.queue_free()
	await process_frame
