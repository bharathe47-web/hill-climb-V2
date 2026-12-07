extends SceneTree

## Integration Test Suite: Hell Landslide Collapse -> Lava Plunge -> 2.0s Black Reveal
## Verifies Spec §8: revised Endless cycle schedule, no HellPortal trigger,
## cracked 600-700m runway, real landslide & LavaRiverHazard physics across slow/mid/fast vehicles,
## input lock scoping, melt VFX, exact 2.0s black hold + reset_vehicle, zero penalty, and Retry cleanup.

const GameSceneScript = preload("res://scripts/core/Game.gd")
const LavaRiverHazardClass = preload("res://scripts/environment/hazards/LavaRiverHazard.gd")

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
	print("--- BEGIN HELL LANDSLIDE COLLAPSE TRANSITION TEST SUITE ---")
	print("=================================================================")

	await process_frame
	await _test_revised_schedule_and_terrain_structure()
	await _test_vehicle_landslide_matrix()
	await _test_mid_transition_retry_cleanup()

	print("\n=================================================================")
	if _failed == 0:
		print("✓ ALL HELL TRANSITION TESTS PASSED (%d checks passed)!" % _passed)
	else:
		print("✗ HELL TRANSITION TESTS FAILED (%d passed, %d failed)!" % [_passed, _failed])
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

func _test_revised_schedule_and_terrain_structure() -> void:
	print("\n-> [1/3] Verifying revised Endless Cycle schedule (0-300 / 300-600 / 600-700 / 700-1000 / 1000-1300)...")
	var sched := WorldCycleSchedule.new()

	var checks := [
		[0.0, WorldCycleSchedule.BiomeType.NORMAL_LAND],
		[299.0, WorldCycleSchedule.BiomeType.NORMAL_LAND],
		[300.0, WorldCycleSchedule.BiomeType.HEAVEN],
		[599.0, WorldCycleSchedule.BiomeType.HEAVEN],
		[600.0, WorldCycleSchedule.BiomeType.NORMAL_LAND],
		[699.0, WorldCycleSchedule.BiomeType.NORMAL_LAND],
		[700.0, WorldCycleSchedule.BiomeType.HELL],
		[999.0, WorldCycleSchedule.BiomeType.HELL],
		[1000.0, WorldCycleSchedule.BiomeType.NORMAL_LAND],
		[1299.0, WorldCycleSchedule.BiomeType.NORMAL_LAND],
		[1300.0, WorldCycleSchedule.BiomeType.HEAVEN],
		[1650.0, WorldCycleSchedule.BiomeType.NORMAL_LAND],
		[1700.0, WorldCycleSchedule.BiomeType.HELL],
		[2000.0, WorldCycleSchedule.BiomeType.NORMAL_LAND],
		[2300.0, WorldCycleSchedule.BiomeType.HEAVEN]
	]
	for item in checks:
		var info := sched.resolve_distance(item[0])
		_assert(info["active_biome"] == item[1], "Schedule at %.0fm resolves biome %d" % [item[0], item[1]])

	var gs := await _spawn_endless_game("blue_flame_truck")
	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	gen._update_generation(135000.0)

	var found_hell_portal := false
	var found_return_1000 := false
	var found_heaven_1300 := false
	for p in gen.active_portals:
		if p is HellPortal:
			found_hell_portal = true
		elif p is ReturnPortal and is_equal_approx(p.portal_distance_m, 1000.0):
			found_return_1000 = true
		elif p is HeavenPortal and is_equal_approx(p.portal_distance_m, 1300.0):
			found_heaven_1300 = true
	_assert(not found_hell_portal, "No HellPortal archway spawns anywhere in Endless cycle")
	_assert(found_return_1000, "ReturnPortal spawns cleanly at 1000.0m")
	_assert(found_heaven_1300, "Loop 1 HeavenPortal spawns cleanly at 1300.0m")

	var c0_normal_count := 0
	var c0_foreboding_count := 0
	var collapse_seg: TerrainSegment = null
	for seg in gen.active_segments:
		if seg.start_distance_m >= 600.0 and seg.start_distance_m < 699.5:
			if seg.biome_type == WorldCycleSchedule.BiomeType.NORMAL_LAND:
				c0_normal_count += 1
			if seg.is_foreboding_runway:
				c0_foreboding_count += 1
		if seg.segment_type == TerrainSegment.SegmentType.LANDSLIDE_COLLAPSE:
			collapse_seg = seg
	_assert(c0_normal_count >= 1 and c0_foreboding_count == 0, "Cycle 0 600-700m Normal runway renders standard green road without foreboding cracked asphalt")
	_assert(collapse_seg != null and absf(collapse_seg.start_world_x - 70000.0) < 1.0, "LANDSLIDE_COLLAPSE segment starts at exact 700m (70,000px)")
	if collapse_seg:
		var c_idx := gen.active_segments.find(collapse_seg)
		var prev_seg: TerrainSegment = gen.active_segments[c_idx - 1] if c_idx > 0 else null
		_assert(prev_seg != null and is_equal_approx(prev_seg.visual_surface_band_depth, 62.0) and is_equal_approx(collapse_seg.visual_surface_band_depth, 56.0),
			"Pre-landslide Normal runway uses standard 62.0px grass crest into 56.0px collapse crust")
		if prev_seg:
			var seam_gap := (collapse_seg.global_position + collapse_seg.get_entry_point()).distance_to(prev_seg.global_position + prev_seg.get_exit_point())
			_assert(seam_gap < 0.05, "700m runway->landslide join has 0px geometry gap (got %.3f px)" % seam_gap)
		_assert(collapse_seg.grass_line == null or collapse_seg.grass_line.z_index <= 0, "Terrain surface outline z_index <= 0 (never cuts across vehicle)")

	var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
	var hell_env: HellEnvironment = host.hell_environment as HellEnvironment
	if hell_env:
		var sky_layer := hell_env.get_node_or_null("SkyLayer") as ParallaxLayer
		var sky_rect := hell_env.get_node_or_null("SkyLayer/VolcanicSkyBackground") as TextureRect
		var sky_w: int = sky_rect.texture.get_width() if (sky_rect and sky_rect.texture) else 0
		_assert(sky_layer != null and sky_w > 0 and is_equal_approx(sky_layer.motion_mirroring.x, float(sky_w)),
			"Hell SkyLayer motion_mirroring matches seamless sky width (%d px)" % sky_w)
		_assert(sky_rect != null and is_equal_approx(sky_rect.size.x, float(sky_w)),
			"Hell VolcanicSkyBackground rect matches seamless sky width (%d px)" % sky_w)

	var lava_hazard: LavaRiverHazardClass = null
	for h in gen.active_hazards:
		if h is LavaRiverHazardClass and h.cycle_index == 0:
			lava_hazard = h
			break
	_assert(lava_hazard != null, "LavaRiverHazard Area2D spawned at collapse base")
	if lava_hazard:
		_assert(lava_hazard.collision_mask == 2, "LavaRiverHazard monitors vehicle physics layer 2")
		var fg_wave := lava_hazard.get_node_or_null("ForegroundLavaWave") as Sprite2D
		_assert(fg_wave != null and fg_wave.material is ShaderMaterial, "LavaRiverHazard uses molten_lava_flow ShaderMaterial foreground wave")
		var splash := lava_hazard.get_node_or_null("LavaSplashBurst") as CPUParticles2D
		_assert(splash != null and splash.texture == LavaRiverHazardClass.TEX_EMBER_ORB, "LavaSplashBurst uses transparent glowing ember orbs (zero opaque black boxes)")

	# Confirm Heaven transition check still aligns cleanly at 1300m on subsequent loop
	_assert(is_equal_approx(host._get_heaven_cycle_offset_m(1299.0), 299.0), "Heaven cycle offset at 1299m matches loop 0 approach (299.0m)")
	_assert(is_equal_approx(host._get_heaven_cycle_offset_m(650.0), -1.0), "No premature Heaven clouds during 600-700m Hell runway")

	# Verify Cycle 1 (1600-1700m) also renders plain green Normal road (zero foreboding cracked asphalt)
	# while WorldCycleSchedule preserves its "normal_land_foreboding" metadata
	gen._update_generation(175000.0)
	var c1_normal_count := 0
	var c1_foreboding_count := 0
	for seg in gen.active_segments:
		if seg.start_distance_m >= 1600.0 and seg.start_distance_m < 1699.5:
			if seg.biome_type == WorldCycleSchedule.BiomeType.NORMAL_LAND and is_equal_approx(seg.visual_surface_band_depth, 62.0):
				c1_normal_count += 1
			if seg.is_foreboding_runway:
				c1_foreboding_count += 1
	_assert(c1_normal_count >= 1 and c1_foreboding_count == 0, "Cycle 1 1600-1700m Normal runway also renders standard 62px green road without foreboding texture")
	var sched_650 := sched.resolve_distance(650.0)
	var sched_1650 := sched.resolve_distance(1650.0)
	_assert(str(sched_650.get("state_name", "")) == "Normal Land (Foreboding Runway)" and str(sched_650.get("profile_key", "")) == "normal_land_foreboding" and str(sched_1650.get("profile_key", "")) == "normal_land_foreboding",
		"WorldCycleSchedule preserves normal_land_foreboding metadata across Cycles 0 & 1")

	gs.queue_free()
	await process_frame

func _test_vehicle_landslide_matrix() -> void:
	print("\n-> [2/3] Testing full physical Collapse -> Lava Melt -> 2.0s Black Hold -> Hell Reveal matrix...")
	var cases := [
		{"vid": "blue_flame_truck", "label": "slow", "init_vx": 420.0},
		{"vid": "trophy_truck",     "label": "mid",  "init_vx": 760.0},
		{"vid": "orc_racer",        "label": "fast", "init_vx": 1220.0},
		{"vid": "dune_buggy",       "label": "fast", "init_vx": 1250.0},
	]

	for c in cases:
		var vid: String = c["vid"]
		var label: String = c["label"]
		var init_vx: float = c["init_vx"]

		var gs := await _spawn_endless_game(vid)
		var gm: GameManager = gs.game_manager
		var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
		var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
		var cam: FollowCamera = gs.follow_camera as FollowCamera
		var veh: VehicleController = gs.vehicle as VehicleController
		var prog: BiomeProgressionController = gs.get_node("BiomeProgressionController") as BiomeProgressionController

		var body_node := veh.get_node("BodySprite") as Node2D
		var drv_node := _find_driver_node(veh)
		var rear_tire_node := _first_sprite_child(veh.rear_wheel)
		var front_tire_node := _first_sprite_child(veh.front_wheel)
		var init_body_scale: Vector2 = body_node.scale
		var init_drv_scale: Vector2 = drv_node.scale
		var init_rt_scale: Vector2 = rear_tire_node.scale
		var init_ft_scale: Vector2 = front_tire_node.scale
		var trig := {"warn": -1.0, "lip": -1.0}
		prog.landslide_triggered.connect(func(_t, _ci): trig["warn"] = gm.current_distance)
		gen.landslide_collapse_entered.connect(func(lp, _ci): trig["lip"] = lp.x / 100.0)

		# Give coins/score prior to plunge to assert zero stat/currency penalty
		gm.add_coins(42)
		var coins_before: int = gm.coins_collected

		# Generate past Hell entry terrace and place car on cracked 682m runway
		gen._update_generation(76500.0)
		var start_x: float = gs.start_x + 68200.0
		var start_y: float = gen.get_surface_y_at_world_x(start_x) - 42.0
		veh.recover_vehicle(Vector2(start_x, start_y))
		veh.consumes_fuel = false
		await physics_frame
		veh.linear_velocity = Vector2(init_vx, 0.0)
		if veh.rear_wheel:
			veh.rear_wheel.linear_velocity = Vector2(init_vx, 0.0)
		if veh.front_wheel:
			veh.front_wheel.linear_velocity = Vector2(init_vx, 0.0)
		gm.update_distance(682.0)
		await physics_frame

		_assert(not veh.is_input_locked, "%s (%s): input unlocked prior to collapse" % [vid, label])

		var crashed := false
		veh.crashed.connect(func(): crashed = true)

		var saw_collapse := false
		var collapse_normal_kept := true
		var saw_fall_shake := false
		var fall_min_trauma := 1.0
		var fall_late_trauma := 0.0
		var saw_melt := false
		var melt_froze_vehicle := false
		var melt_stayed_frozen_all_frames := true
		var melt_elapsed_sec := 0.0
		var melt_start_trauma := 0.0
		var melt_alpha_at_09s := -1.0
		var melt_shader_at_09s := -1.0
		var melt_char_at_035s := 0.0
		var melt_sub_at_035s := 0.0
		var melt_body_sub_mid := -1.0
		var melt_wheel_sub_mid := -1.0
		var melt_body_sub_late := 0.0
		var melt_shader_late := 0.0
		var melt_kept_rigid_scale := true
		var saw_lava_reaction := false
		var saw_plume_embers := false
		var saw_plume_smoke := false
		var saw_melt_shimmer := false
		var melt_max_zoom := 0.0
		var melt_mid_trauma := 1.0
		var melt_init_body_y := body_node.position.y
		var melt_late_body_y := body_node.position.y
		var saw_black_hold := false
		var black_max_alpha := 0.0
		var hell_swapped_inside_black := false
		var saw_reveal_complete := false

		Input.action_press("accelerate")
		for step in range(660): # Up to 11.0 seconds simulated physics (slide + 3.0s melt + 2.0s black + fade)
			await physics_frame
			var tel := host.get_telemetry()
			var h_phase: int = int(tel["hell_phase"])

			if h_phase == host.HellTransitionPhase.COLLAPSE_SLIDE:
				if not saw_collapse:
					saw_collapse = true
					# Try opposing inputs during lock: brake + tilt_left + nitro must all stay ignored
					Input.action_release("accelerate")
					Input.action_press("brake_reverse")
					Input.action_press("tilt_left")
					Input.action_press("nitro")
				if not veh.is_input_locked:
					_assert(false, "%s (%s): input must remain locked during COLLAPSE_SLIDE" % [vid, label])
				if bool(tel["hell_active"]) or not bool(tel["normal_active"]):
					collapse_normal_kept = false
				if cam._hell_fall_active:
					saw_fall_shake = true
					if cam._hell_fall_elapsed >= 0.25 and cam._hell_fall_elapsed <= 0.55:
						fall_min_trauma = minf(fall_min_trauma, cam.trauma)
					if cam._hell_fall_elapsed >= 0.90:
						fall_late_trauma = maxf(fall_late_trauma, cam.trauma)

			elif h_phase == host.HellTransitionPhase.LAVA_MELT:
				if not saw_melt:
					saw_melt = true
					melt_init_body_y = body_node.position.y
					melt_start_trauma = cam.trauma
				melt_elapsed_sec += 1.0 / 60.0
				if veh.freeze and veh.is_melting_in_lava and veh.is_input_locked:
					melt_froze_vehicle = true
				elif melt_elapsed_sec >= 0.05:
					melt_stayed_frozen_all_frames = false
				melt_max_zoom = maxf(melt_max_zoom, cam.zoom.x)
				if cam._hell_melt_shimmer_active:
					saw_melt_shimmer = true
				if not body_node.scale.is_equal_approx(init_body_scale):
					melt_kept_rigid_scale = false
				var active_lava: LavaRiverHazardClass = host._active_melt_lava
				if is_instance_valid(active_lava):
					if is_instance_valid(active_lava._surface_ripple_ring) and active_lava._surface_ripple_ring.visible:
						saw_lava_reaction = true
					if is_instance_valid(active_lava._sink_plume_embers) and active_lava._sink_plume_embers.emitting:
						saw_plume_embers = true
					if is_instance_valid(active_lava._sink_plume_smoke) and active_lava._sink_plume_smoke.emitting:
						saw_plume_smoke = true
				var bmat_now := body_node.material as ShaderMaterial
				var rmat_now := rear_tire_node.material as ShaderMaterial
				var fmat_now := front_tire_node.material as ShaderMaterial
				if melt_elapsed_sec >= 0.30 and melt_elapsed_sec <= 0.42 and bmat_now:
					melt_char_at_035s = maxf(melt_char_at_035s, float(bmat_now.get_shader_parameter("char_progress")))
					melt_sub_at_035s = maxf(melt_sub_at_035s, float(bmat_now.get_shader_parameter("submerge_fraction")))
				if melt_elapsed_sec >= 0.85 and melt_elapsed_sec <= 1.00 and melt_alpha_at_09s < 0.0:
					melt_alpha_at_09s = body_node.modulate.a
					melt_shader_at_09s = float(bmat_now.get_shader_parameter("melt_progress")) if bmat_now else 0.0
					melt_mid_trauma = cam.trauma
				if melt_elapsed_sec >= 1.10 and melt_elapsed_sec <= 1.40 and melt_body_sub_mid < 0.0 and bmat_now:
					melt_body_sub_mid = float(bmat_now.get_shader_parameter("submerge_fraction"))
					var r_sub := float(rmat_now.get_shader_parameter("submerge_fraction")) if rmat_now else 0.0
					var f_sub := float(fmat_now.get_shader_parameter("submerge_fraction")) if fmat_now else 0.0
					melt_wheel_sub_mid = maxf(r_sub, f_sub)
				if melt_elapsed_sec >= 2.60:
					melt_late_body_y = maxf(melt_late_body_y, body_node.position.y)
					if bmat_now:
						melt_shader_late = maxf(melt_shader_late, float(bmat_now.get_shader_parameter("melt_progress")))
						melt_body_sub_late = maxf(melt_body_sub_late, float(bmat_now.get_shader_parameter("submerge_fraction")))

			elif h_phase == host.HellTransitionPhase.BLACK_HOLD:
				saw_black_hold = true
				black_max_alpha = maxf(black_max_alpha, float(tel["hell_black_alpha"]))
				if float(tel["hell_black_alpha"]) >= 0.99 and bool(tel["hell_active"]):
					hell_swapped_inside_black = true

			elif saw_black_hold and h_phase == host.HellTransitionPhase.NONE:
				saw_reveal_complete = true
				break

		Input.action_release("accelerate")
		Input.action_release("brake_reverse")
		Input.action_release("tilt_left")
		Input.action_release("nitro")

		var end_tel := host.get_telemetry()
		var hold_dur := float(end_tel["hell_black_hold_elapsed"])
		print("  [CASE %-16s | %-4s] collapse=%s melt=%.2fs zoom=%.2f hold=%.2fs swapped=%s end_x=%.0fm coins=%d->%d" % [
			vid, label, str(saw_collapse), melt_elapsed_sec, melt_max_zoom, hold_dur, str(hell_swapped_inside_black),
			(veh.global_position.x - gs.start_x) / 100.0, coins_before, gm.coins_collected
		])

		_assert(not crashed, "%s (%s): zero false crash/game-over during landslide/lava plunge" % [vid, label])
		_assert(saw_collapse and collapse_normal_kept, "%s (%s): slid down landslide with Normal Land kept active (no early Hell cut)" % [vid, label])
		_assert(saw_melt and melt_froze_vehicle and melt_stayed_frozen_all_frames, "%s (%s): LavaRiverHazard kept vehicle frozen & input-locked through entire 3.0s melt" % [vid, label])
		_assert(melt_elapsed_sec >= 2.95 and melt_elapsed_sec <= 3.15, "%s (%s): melt duration lasted ~3.0s (measured %.2fs)" % [vid, label, melt_elapsed_sec])
		_assert(melt_char_at_035s >= 0.70 and melt_sub_at_035s <= 0.15,
			"%s (%s): char/glow pre-stage ran before submerge mask (char=%.2f sub=%.2f)" % [vid, label, melt_char_at_035s, melt_sub_at_035s])
		_assert(melt_alpha_at_09s >= 0.95 and melt_shader_at_09s <= 0.30, "%s (%s): vehicle stayed un-faded & recognizable early (alpha=%.2f melt=%.2f)" % [vid, label, melt_alpha_at_09s, melt_shader_at_09s])
		_assert(melt_kept_rigid_scale and melt_wheel_sub_mid >= melt_body_sub_mid and melt_body_sub_mid < 0.85 and melt_body_sub_late >= 0.85 and melt_late_body_y >= melt_init_body_y + 72.0,
			"%s (%s): rigid submerge bottom-up without scale squash (w_mid=%.2f b_mid=%.2f b_late=%.2f dy=+%.1f)" % [vid, label, melt_wheel_sub_mid, melt_body_sub_mid, melt_body_sub_late, melt_late_body_y - melt_init_body_y])
		_assert(melt_shader_late >= 0.72, "%s (%s): back-half melt_progress reached full thermal transition (%.2f)" % [vid, label, melt_shader_late])
		var plume_stopped := true
		for h in gen.active_hazards:
			if is_instance_valid(h) and h is LavaRiverHazardClass and is_instance_valid((h as LavaRiverHazardClass)._sink_plume_embers) and (h as LavaRiverHazardClass)._sink_plume_embers.emitting:
				plume_stopped = false
		_assert(saw_lava_reaction and saw_plume_embers and saw_plume_smoke and plume_stopped,
			"%s (%s): localized lava surface ripple + ember/smoke plume active during melt & stopped on reveal" % [vid, label])
		_assert(saw_fall_shake and saw_melt_shimmer and fall_late_trauma > fall_min_trauma and melt_start_trauma > fall_late_trauma and melt_max_zoom >= cam.base_zoom + 0.32 and melt_mid_trauma <= 0.02 and not cam._hell_melt_shimmer_active,
			"%s (%s): fall shake (%.2f->%.2f), lava slam (%.2f), shimmer tremor & steady focus (zoom=%.2f mid_trauma=%.3f)" % [vid, label, fall_min_trauma, fall_late_trauma, melt_start_trauma, melt_max_zoom, melt_mid_trauma])
		_assert(saw_black_hold and black_max_alpha >= 0.99, "%s (%s): plain full-black screen hit alpha 1.0" % [vid, label])
		_assert(hold_dur >= 1.95, "%s (%s): black screen held for 2.0s (measured %.2fs)" % [vid, label, hold_dur])
		_assert(hell_swapped_inside_black, "%s (%s): exclusive Hell biome swapped strictly during black hold" % [vid, label])
		_assert(saw_reveal_complete, "%s (%s): Phase E black fade-out revealed Hell cleanly" % [vid, label])
		_assert(not veh.is_input_locked and not veh.freeze, "%s (%s): player input & physics restored after reveal" % [vid, label])
		_assert(bool(end_tel["hell_active"]) and not bool(end_tel["normal_active"]), "%s (%s): Hell exclusive active at end" % [vid, label])
		_assert(end_tel["active_music_stream"] == "hell.mp3" and end_tel["active_ambience_stream"] == "hell_fire_crackle.ogg", "%s (%s): Hell music & fire crackle ambience crossfaded" % [vid, label])
		_assert(gm.coins_collected >= coins_before, "%s (%s): zero coin/score penalty (%d >= %d)" % [vid, label, gm.coins_collected, coins_before])
		_assert(body_node.scale.is_equal_approx(init_body_scale) and drv_node.scale.is_equal_approx(init_drv_scale) and rear_tire_node.scale.is_equal_approx(init_rt_scale) and front_tire_node.scale.is_equal_approx(init_ft_scale),
			"%s (%s): body/driver/wheel scales preserved after Hell reveal (%s, %s)" % [vid, label, body_node.scale, drv_node.scale])
		_assert(cam.zoom.x >= cam.base_zoom - 0.01 and cam.zoom.x <= cam.base_zoom + cam.max_zoom_out + 0.01,
			"%s (%s): FollowCamera zoom restored cleanly to normal range (got %.3f, base %.2f)" % [vid, label, cam.zoom.x, cam.base_zoom])
		_assert(trig["warn"] >= 699.0 and trig["warn"] <= 701.5 and absf(trig["lip"] - 700.0) < 0.1,
			"%s (%s): warning fired synchronously with 700.0m collapse lip (warn=%.2fm lip=%.2fm)" % [vid, label, trig["warn"], trig["lip"]])

		gs.queue_free()
		await process_frame

func _find_driver_node(veh: VehicleController) -> Node2D:
	var legacy := veh.get_node_or_null("DriverSprite") as Node2D
	if is_instance_valid(legacy):
		return legacy
	return VehicleDriverRig.get_character(veh)

func _first_sprite_child(parent_node: Node) -> Node2D:
	if not is_instance_valid(parent_node):
		return null
	for ch in parent_node.get_children():
		if ch is Sprite2D:
			return ch as Node2D
	return null

func _test_mid_transition_retry_cleanup() -> void:
	print("\n-> [3/3] Testing mid-melt and mid-blackout Retry cleanup...")
	var gs := await _spawn_endless_game("trophy_truck")
	var gen: TerrainGenerator = gs.terrain_slot.get_node("TerrainGenerator") as TerrainGenerator
	var host: BiomeEnvironmentHost = gs.biome_environment_host as BiomeEnvironmentHost
	var veh: VehicleController = gs.vehicle as VehicleController

	gen._update_generation(76500.0)
	var start_x: float = gs.start_x + 68600.0
	veh.recover_vehicle(Vector2(start_x, gen.get_surface_y_at_world_x(start_x) - 42.0))
	await physics_frame
	veh.linear_velocity = Vector2(900.0, 0.0)
	if veh.rear_wheel:
		veh.rear_wheel.linear_velocity = Vector2(900.0, 0.0)
	if veh.front_wheel:
		veh.front_wheel.linear_velocity = Vector2(900.0, 0.0)

	var reached_melt := false
	Input.action_press("accelerate")
	for _i in range(360):
		await physics_frame
		var ph: int = int(host.get_telemetry()["hell_phase"])
		if ph != host.HellTransitionPhase.NONE:
			Input.action_release("accelerate")
		if ph == host.HellTransitionPhase.LAVA_MELT:
			reached_melt = true
			break
	Input.action_release("accelerate")
	_assert(reached_melt, "Captured vehicle mid-melt inside LavaRiverHazard")

	gs.execute_restart_transaction()
	await physics_frame
	await physics_frame

	var post_tel := host.get_telemetry()
	_assert(int(post_tel["hell_phase"]) == host.HellTransitionPhase.NONE, "Retry reset hell_phase to NONE")
	_assert(not host._hell_black_overlay.visible and float(post_tel["hell_black_alpha"]) == 0.0, "Retry hid blackout overlay")
	_assert(not veh.is_input_locked and not veh.freeze and not veh.is_melting_in_lava, "Retry unlocked input and unfroze vehicle (locked=%s freeze=%s melt=%s)" % [veh.is_input_locked, veh.freeze, veh.is_melting_in_lava])
	_assert(bool(post_tel["normal_active"]) and not bool(post_tel["hell_active"]), "Retry restored Normal Land exclusively")

	gs.queue_free()
	await process_frame
