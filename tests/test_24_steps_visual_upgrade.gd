extends SceneTree

## End-to-end verification for all 24 map-specific visual fixes + Phase 6 2.5D transitions & dual-layer parallax clouds.

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const ObstacleConfigRegistry = preload("res://scripts/modes/indian_roads/ObstacleConfigRegistry.gd")
const RoadsideLandmarkRegistry = preload("res://scripts/modes/indian_roads/RoadsideLandmarkRegistry.gd")
const IndianRoadObstacleDirector = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")
const GoaLandmarkEnv = preload("res://scripts/modes/indian_roads/GoaLandmarkEnv.gd")
const GoaTerrainHelper = preload("res://scripts/modes/indian_roads/GoaTerrainHelper.gd")
const GujaratTerrainHelper = preload("res://scripts/modes/indian_roads/GujaratTerrainHelper.gd")
const TelanganaTerrainHelper = preload("res://scripts/modes/indian_roads/TelanganaTerrainHelper.gd")

var _checks: int = 0
var _fails: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("  ✓ " + msg)
	else:
		_fails += 1
		printerr("  ✗ FAIL: " + msg)

func _init() -> void:
	call_deferred("_run")

func _step_frames(n: int) -> void:
	for _i in range(n):
		await physics_frame
		await process_frame

func _check_image_transparent_and_loaded(res_path: String, label: String, verify_wrap: bool = false) -> void:
	var exists := ResourceLoader.exists(res_path)
	_check(exists, "%s resource exists (%s)" % [label, res_path])
	if not exists:
		return
	var abs_p := ProjectSettings.globalize_path(res_path)
	var img := Image.load_from_file(abs_p)
	_check(img != null and not img.is_empty(), "%s loads valid Image data" % label)
	if img != null and not img.is_empty():
		var tl := img.get_pixel(2, 2)
		var br := img.get_pixel(img.get_width() - 3, img.get_height() - 3)
		_check(tl.a < 0.05 and br.a < 0.05, "%s has clean transparent corners (tl.a=%.2f, br.a=%.2f)" % [label, tl.a, br.a])
		if verify_wrap:
			var w := img.get_width()
			var max_diff := 0.0
			for y in range(0, img.get_height(), 4):
				var cl := img.get_pixel(0, y)
				var cr := img.get_pixel(w - 1, y)
				var vis_diff := maxf(absf(cl.a - cr.a), absf(cl.r * cl.a - cr.r * cr.a))
				max_diff = maxf(max_diff, vis_diff)
			_check(max_diff < 0.12, "%s wraps seamlessly at horizontal tile edge (diff=%.3f < 0.12)" % [label, max_diff])

func _run() -> void:
	print("=================================================================")
	print("VERIFICATION SUITE: 24 VISUAL STEPS + PHASE 6 TRANSITIONS & CLOUDS")
	print("=================================================================")

	# 1. Verify replacement 2.5D art assets on disk & clean alpha / seamless cloud wrapping
	print("\n[Phase A] Checking 2.5D Replacement Assets & Seamless Cloud Maps...")
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/sree-poornathrayeesa-temple.png", "Step 9 Sree Poornathrayeesa Temple")
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/house_ahmedabad_pol.png", "Step 13 Ahmedabad Pol House")
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/house_saurashtra_cottage.png", "Step 13 Saurashtra Cottage")
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/statue_of_peace.png", "Step 19 Statue of Peace")
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/laad_bazaar.png", "Step 21 Laad Bazaar")
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/chowmahalla_palace.png", "Step 23 Chowmahalla Palace")
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/house_hyd_oldcity_haveli.png", "Step 22 Hyderabad Haveli")
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/house_hyd_heritage_mansion.png", "Step 22 Hyderabad Heritage Mansion")

	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/clouds_goa_day.png", "Step 6/Phase 6 Goa Day Clouds", true)
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/clouds_goa_monsoon.png", "Step 6/Phase 6 Goa Monsoon Clouds", true)
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/clouds_kerala_monsoon.png", "Phase 6 Kerala Monsoon Clouds", true)
	_check_image_transparent_and_loaded("res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/sky/clouds_gujarat.png", "Step 15/Phase 6 Gujarat Clouds", true)

	# 2. Registry & Helper static checks (Steps 2, 16, 18, 20, 24)
	print("\n[Phase B] Checking Static Registries & Helper Exclusions...")
	var tg_lms: Array = RoadsideLandmarkRegistry.get_landmarks_for_state("telangana")
	var has_loc_tg_06 := false
	for lm in tg_lms:
		if str(lm.get("id", "")) == "LOC-TG-06":
			has_loc_tg_06 = true
	_check(not has_loc_tg_06, "Step 24: LOC-TG-06 (325m small museum building) removed from Telangana landmarks")

	var gj_lm_16_ok := false
	for lm in RoadsideLandmarkRegistry.get_landmarks_for_state("gujarat"):
		if str(lm.get("id", "")) == "LOC-GJ-16" and str(lm.get("asset", "")).contains("statue_of_peace.png"):
			gj_lm_16_ok = true
	_check(gj_lm_16_ok, "Step 19: LOC-GJ-16 points to 2.5D statue_of_peace.png")

	# Check Gujarat ObstacleConfigRegistry excludes WATER_TANKER, HEAVY_TRUCK, DUST_STORM_GUST
	for tier in [ObstacleConfigRegistry.Difficulty.EASY, ObstacleConfigRegistry.Difficulty.MEDIUM, ObstacleConfigRegistry.Difficulty.HARD, ObstacleConfigRegistry.Difficulty.EXPERT]:
		var pool: Array = ObstacleConfigRegistry.get_map_weighted_pool("gujarat", tier, 800.0)
		for entry in pool:
			var hid := int(entry[0])
			_check(not (hid in [
				ObstacleConfigRegistry.HazardId.WATER_TANKER,
				ObstacleConfigRegistry.HazardId.HEAVY_TRUCK,
				ObstacleConfigRegistry.HazardId.DUST_STORM_GUST,
			]), "Step 15/18: Gujarat tier %d excludes heavy van/truck/mud storm (%d)" % [tier, hid])

	# Check GoaLandmarkEnv Dudhsagar/Palolem contains ZERO z_index >= 1 occluder slabs
	var dummy_parent := Node2D.new()
	root.add_child(dummy_parent)
	var d_env := GoaLandmarkEnv.new()
	dummy_parent.add_child(d_env)
	d_env.configure(GoaLandmarkEnv.EnvKind.DUDHSAGAR_FALLS)
	var p_env := GoaLandmarkEnv.new()
	dummy_parent.add_child(p_env)
	p_env.configure(GoaLandmarkEnv.EnvKind.PALOLEM_BEACH)
	for env_tuple in [["Dudhsagar 835m", d_env], ["Palolem 1133m", p_env]]:
		var env_name: String = env_tuple[0]
		var env_node: Node2D = env_tuple[1]
		var max_z := -99
		for ch in env_node.get_children():
			if ch is CanvasItem:
				max_z = maxi(max_z, (ch as CanvasItem).z_index)
		_check(max_z <= -1, "Step 7/8: GoaLandmarkEnv %s keeps all sprites strictly behind car & road (max z=%d <= -1)" % [env_name, max_z])
	dummy_parent.queue_free()
	await process_frame

	# 3. Runtime checks across ALL 6 states (Steps 1, 2, 4, 5, 17, Phase 6 clouds & smooth blends)
	print("\n[Phase C] Checking Live Mode Instantiation across All 6 States...")
	RouteRegistry.dev_unlock_all_routes = true
	for st in ["tamil_nadu", "goa", "kerala", "gujarat", "telangana", "rajasthan"]:
		var ctrl := ModeScene.instantiate() as IndianRoadsControllerV2
		ctrl.start_with_selection = false
		ctrl.default_state_id = st
		root.add_child(ctrl)
		await _step_frames(6)

		# Step 1 & Step 5/17 UI removals
		var hud := ctrl.hud
		_check(hud != null, "%s: HUD ready" % st)
		if hud != null:
			var bottom_c := hud.get_node_or_null("BottomContainer") as CanvasItem
			_check(bottom_c != null and not bottom_c.visible, "%s Step 1: Bottom place-info container remains hidden" % st)
			_check(hud.get_node_or_null("BottomContainer/LandmarkInfoPanel") == null, "%s Step 1: LandmarkInfoPanel removed" % st)
			var obs_hud := hud.obstacle_hud
			_check(obs_hud != null and not obs_hud.visible and not bool(obs_hud.get("_enabled")), "%s Step 5/17: ObstacleWarningHUD globally disabled" % st)

		# Step 2 TN Tirunelveli check
		if st == "tamil_nadu" and is_instance_valid(ctrl.active_terrain):
			var wps_node := ctrl.active_terrain.get_node_or_null("WaypointsContainer")
			var found_tn_03 := false
			if wps_node != null:
				for ch in wps_node.get_children():
					if ch is IndianCheckpointV2 and ch.waypoint and ch.waypoint.id == "tn_03_tirunelveli":
						found_tn_03 = true
			_check(not found_tn_03, "Step 2: tn_03_tirunelveli overhead signboard not spawned in Tamil Nadu")

		# Step 4 stone/rock obstacle exclusions
		if is_instance_valid(ctrl.active_terrain):
			var obs_layout: Array = ctrl.active_terrain.get_meta("indian_obstacle_layout", [])
			var bad_rock := 0
			for o in obs_layout:
				if int((o as Dictionary).get("type", -1)) in [
					IndianRoadObstacleDirector.ObstacleType.SMALL_STONE,
					IndianRoadObstacleDirector.ObstacleType.MEDIUM_ROCK,
					IndianRoadObstacleDirector.ObstacleType.ROCK_CLUSTER,
				]:
					bad_rock += 1
			_check(bad_rock == 0, "%s Step 4: Zero rock/stone gameplay obstacles (got %d)" % [st, bad_rock])

		# Phase 6 smooth transitions & dual-layer parallax clouds
		var pb := ctrl.parallax_bg
		var far_c := pb.get_node_or_null("FarCloudsLayer/FarCloudsSprite") as Sprite2D if is_instance_valid(pb) else null
		var near_c := pb.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(pb) else null
		_check(far_c != null and near_c != null, "%s Phase 6: Dual-layer FarCloudsSprite + CloudsSprite active" % st)
		if far_c != null and near_c != null:
			_check(far_c.texture != null and near_c.texture != null, "%s Phase 6: Both cloud layers have textures loaded" % st)
		_check(ctrl.TN_ZONE_BLEND_M >= 16.0 and ctrl.MULTI_ZONE_BLEND_M >= 16.0, "%s Phase 6: Multi-plane blend span >= 16m (TN=%.1f, Multi=%.1f)" % [st, ctrl.TN_ZONE_BLEND_M, ctrl.MULTI_ZONE_BLEND_M])

		ctrl.queue_free()
		await _step_frames(3)

	print("\n=================================================================")
	print("24-STEP VISUAL UPGRADE SUITE: %d / %d CHECKS PASSED" % [_checks - _fails, _checks])
	print("=================================================================")
	quit(0 if _fails == 0 else 1)
