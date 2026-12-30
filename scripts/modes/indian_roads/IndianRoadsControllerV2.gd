class_name IndianRoadsControllerV2
extends IndianRoadsController

## IndianRoadsControllerV2: Enhanced lifecycle coordinator for Indian Roads Mode (Visual Upgrade v2).
## Instantiates IndianRoadTerrainV2 with advanced 4-plane parallax layers (Sky, Clouds, Distant, Midground)
## and organic, zone-based roadside scenery without repetitive looped textures.

const IndianRoadTerrainV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadTerrainV2.tscn")
const GoaLocationManager = preload("res://scripts/modes/indian_roads/GoaLocationManager.gd")
const KeralaLocationManager = preload("res://scripts/modes/indian_roads/KeralaLocationManager.gd")
const KeralaTerrainHelper = preload("res://scripts/modes/indian_roads/KeralaTerrainHelper.gd")
const RajasthanLocationManager = preload("res://scripts/modes/indian_roads/RajasthanLocationManager.gd")
const RajasthanTerrainHelper = preload("res://scripts/modes/indian_roads/RajasthanTerrainHelper.gd")
const TelanganaLocationManager = preload("res://scripts/modes/indian_roads/TelanganaLocationManager.gd")
const TelanganaTerrainHelper = preload("res://scripts/modes/indian_roads/TelanganaTerrainHelper.gd")
const TamilNaduLocationManager = preload("res://scripts/modes/indian_roads/TamilNaduLocationManager.gd")
const TamilNaduTerrainHelper = preload("res://scripts/modes/indian_roads/TamilNaduTerrainHelper.gd")
const TamilNaduWeatherControllerScript = preload("res://scripts/modes/indian_roads/TamilNaduWeatherController.gd")
const StormEventControllerScript = preload("res://scripts/modes/indian_roads/StormEventController.gd")
const ObstacleRuntimeSystemScript = preload("res://scripts/modes/indian_roads/ObstacleRuntimeSystem.gd")
const RainRoadFXHelperScript = preload("res://scripts/modes/indian_roads/RainRoadFXHelper.gd")
const BridgeChallengeSystemScript = preload("res://scripts/modes/indian_roads/BridgeChallengeSystem.gd")
const IndianRoadProfileDataScript = preload("res://scripts/modes/indian_roads/IndianRoadProfileData.gd")
const IndianRoadsGameplayDirectorScript = preload("res://scripts/modes/indian_roads/IndianRoadsGameplayDirector.gd")
const SurvivalRewardProviderScript = preload("res://scripts/modes/survival/SurvivalRewardProvider.gd")
const EXTRA_CHANCE_TEX: Texture2D = preload("res://assets/ui/survival_hud/survival_popup_extra_chance.webp")
const SHADER_SEAMLESS_STRIP = preload("res://scripts/shaders/parallax_seamless_strip.gdshader")
const SHADER_RIDGE_DEPTH = preload("res://scripts/shaders/parallax_ridge_depth.gdshader")
const SHADER_REALISTIC_SUN = preload("res://scripts/shaders/realistic_sun.gdshader")
const BGM_INDIAN_ROADS: AudioStream = preload("res://assets/audio/indian_roads/music/converted/hitslab-indian-indian-music-634358.mp3")

var _storm_controller: StormEventControllerScript = null
var _obstacle_runtime: ObstacleRuntimeSystemScript = null
var _rain_fx: RainRoadFXHelperScript = null
var _bridge_system: BridgeChallengeSystemScript = null
var _gameplay_director: IndianRoadsGameplayDirectorScript = null
var _reward_provider: SurvivalRewardProviderScript = null
var _extra_life_used: bool = false
var _ad_offer_panel: PanelContainer = null
var _ad_offer_pending: bool = false
var _last_finish_record: Dictionary = {}
var _pending_storm_crash_toast: bool = false
var _last_prop_cull_x: float = -99999.0
var _cached_clouds_spr: Sprite2D = null
var _cached_plains_layer: Node = null
var _cached_plains_fade_spr: Sprite2D = null
var _cached_pf_layer: Node = null
var _cached_pf_layer_spr: Sprite2D = null
var _cached_mid_layer: Node = null
var _cached_mid_spr: Sprite2D = null
var _cached_mid_fade_spr: Sprite2D = null
var _cached_mf_layer: Node = null
var _cached_mf_layer_spr: Sprite2D = null
var _cached_landmarks: Array[Node2D] = []
var _cached_glass_bridge: Node2D = null

static var _shared_strip_mat: ShaderMaterial = null
static var _shared_sun_quad_tex: ImageTexture = null
var _sun_layer: ParallaxLayer = null
var _sun_sprite: Sprite2D = null
var _sun_mat: ShaderMaterial = null
var _sun_base_color: Color = Color(1.0, 0.94, 0.72, 1.0)
var _distant_ridge_layer: ParallaxLayer = null
var _distant_ridge_poly: Polygon2D = null
var _distant_ridge_mat: ShaderMaterial = null

@onready var music_player: AudioStreamPlayer = get_node_or_null("MusicPlayer")

# PERF (#5): physics interpolation, scoped to Indian Roads only. The camera and vehicle move in
# the 60Hz physics step; without interpolation any uneven frame (a dropped/late frame) shows the
# world in steps = judder. With it, Godot renders the in-between positions. It is switched on
# when this mode enters the tree and restored on exit, so other modes are unaffected.
var _prev_physics_interpolation: bool = false

func _enter_tree() -> void:
	_prev_physics_interpolation = get_tree().physics_interpolation
	get_tree().physics_interpolation = true

func _exit_tree() -> void:
	get_tree().physics_interpolation = _prev_physics_interpolation

func _setup_camera() -> void:
	super._setup_camera()
	if is_instance_valid(follow_camera):
		# Mobile-friendly framing (16:9 & 20:9 landscape): honor wider view so tall landmarks & checkposts fit fully below TopBar.
		follow_camera.base_zoom = 0.94
		follow_camera.target_vertical_offset = -68.0
		follow_camera.follow_offset.y = -68.0
		follow_camera.zoom = Vector2(0.94, 0.94)
		follow_camera.snap_to_target()
		# Camera was teleported onto the vehicle: don't interpolate from its old position
		follow_camera.reset_physics_interpolation()

func _on_vehicle_crashed() -> void:
	_clear_obstacle_runtime_effects()
	if _pending_storm_crash_toast:
		_pending_storm_crash_toast = false
		if is_instance_valid(follow_camera) and follow_camera.has_method("add_trauma"):
			follow_camera.add_trauma(0.7)
		_trigger_restart_from_start("SWEPT AWAY BY THE STORM!", "Fell into storm road gap — restarting from 0 m...")
		return
	super._on_vehicle_crashed()

func _on_destination_reached(dest_id: String, waypoint: WaypointData) -> void:
	if current_state == ModeState.COMPLETED or _is_restarting_run:
		return
	_clear_obstacle_runtime_effects()
	if is_instance_valid(_gameplay_director) and active_route != null:
		var target_t := IndianRoadsGameplayDirectorScript.get_target_time_s(active_route.state_id, active_route.total_distance_m)
		_last_finish_record = SaveManager.record_indian_road_finish(
			active_route.state_id,
			session_time_s,
			_gameplay_director.get_integrity_pct(),
			_gameplay_director.max_streak_reached,
			target_t
		)
		_last_finish_record["target_time_s"] = target_t
		_last_finish_record["integrity_pct"] = _gameplay_director.get_integrity_pct()
		_last_finish_record["max_streak"] = _gameplay_director.max_streak_reached
		_gameplay_director.deactivate()
	super._on_destination_reached(dest_id, waypoint)

func _show_victory_screen(next_unlocked: String = "") -> void:
	super._show_victory_screen(next_unlocked)
	if is_instance_valid(victory_screen) and not _last_finish_record.is_empty() and victory_screen.has_method("show_medals"):
		victory_screen.show_medals(_last_finish_record, session_time_s)

func _clear_obstacle_runtime_effects() -> void:
	if is_instance_valid(_gameplay_director):
		_gameplay_director.deactivate()
	if is_instance_valid(hud) and hud.has_method("set_obstacle_hud_enabled"):
		hud.set_obstacle_hud_enabled(false)
	if is_instance_valid(active_vehicle) and active_vehicle.has_method("set_hazard_surface_modifier"):
		active_vehicle.set_hazard_surface_modifier(1.0, 0.0, 0.0)

func _ready() -> void:
	_setup_audio()
	super._ready()
	if MobileSupport.is_mobile():
		RenderingServer.frame_pre_draw.connect(_fill_wide_screen_backgrounds)

## Phones: the engine draws a mirrored layer only twice, which is too short for layers narrower than
## a 20:9 / 21:9 screen, so the scenery ended before the right edge. Draw extra copies of the same
## art. ParallaxLayer resets this whenever it scrolls, so it is set just before each frame is drawn.
func _fill_wide_screen_backgrounds() -> void:
	if not is_inside_tree() or not is_instance_valid(parallax_bg) or not parallax_bg.visible:
		return
	var view_width := get_viewport().get_visible_rect().size.x
	for node in parallax_bg.get_children():
		var layer := node as ParallaxLayer
		if layer == null:
			continue
		var tile := layer.motion_mirroring  # the engine applies the layer's own scale to this
		var tile_width := tile.x * layer.scale.x
		if tile_width > 0.0 and tile_width < view_width:
			var copies := maxi(3, 2 * ceili(view_width / tile_width))
			RenderingServer.canvas_set_item_repeat(layer.get_canvas_item(), tile, copies)

func _setup_audio() -> void:
	if not is_instance_valid(music_player):
		music_player = get_node_or_null("MusicPlayer")
	if not is_instance_valid(music_player):
		music_player = AudioStreamPlayer.new()
		music_player.name = "MusicPlayer"
		music_player.bus = &"Music"
		add_child(music_player)

	music_player.stream = BGM_INDIAN_ROADS
	music_player.volume_db = -6.0
	music_player.bus = &"Music"
	if not music_player.finished.is_connected(_on_music_finished):
		music_player.finished.connect(_on_music_finished)
	if not music_player.playing:
		music_player.play()

func _on_music_finished() -> void:
	if is_instance_valid(music_player) and is_inside_tree():
		music_player.play()

func _on_back_requested() -> void:
	if is_instance_valid(_ad_offer_panel) and _ad_offer_panel.visible:
		_on_skip_ad_pressed()
		return
	super._on_back_requested()

func _on_pause_requested() -> void:
	if is_instance_valid(_ad_offer_panel) and _ad_offer_panel.visible:
		return
	super._on_pause_requested()
	if is_instance_valid(music_player) and music_player.playing:
		music_player.stream_paused = true

func _on_resume_requested() -> void:
	super._on_resume_requested()
	if is_instance_valid(music_player) and music_player.stream_paused:
		music_player.stream_paused = false

func _on_restart_from_pause() -> void:
	_hide_ad_offer_panel()
	super._on_restart_from_pause()
	if is_instance_valid(music_player):
		music_player.stream_paused = false
		if not music_player.playing:
			music_player.play()

func _on_main_menu_from_pause() -> void:
	_hide_ad_offer_panel()
	_clear_obstacle_runtime_effects()
	if is_instance_valid(music_player):
		music_player.stop()
	super._on_main_menu_from_pause()

func _on_map_requested() -> void:
	if is_instance_valid(_ad_offer_panel) and _ad_offer_panel.visible:
		return
	super._on_map_requested()
	if is_instance_valid(music_player) and music_player.playing:
		music_player.stream_paused = true

func _on_map_closed() -> void:
	super._on_map_closed()
	if is_instance_valid(music_player) and music_player.stream_paused:
		music_player.stream_paused = false

func _ensure_ad_offer_panel() -> PanelContainer:
	if is_instance_valid(_ad_offer_panel):
		return _ad_offer_panel
	if not is_instance_valid(ui_layer):
		ui_layer = get_node_or_null("UILayer")
	if not is_instance_valid(ui_layer):
		return null

	var panel := PanelContainer.new()
	panel.name = "AdOfferPanel"
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -310.0
	panel.offset_top = -118.0
	panel.offset_right = 310.0
	panel.offset_bottom = 118.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var bg := StyleBoxTexture.new()
	bg.texture = EXTRA_CHANCE_TEX
	panel.add_theme_stylebox_override("panel", bg)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 64)
	margin.add_theme_constant_override("margin_top", 0)
	margin.add_theme_constant_override("margin_right", 57)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	vbox.alignment = BoxContainer.ALIGNMENT_END
	margin.add_child(vbox)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	vbox.add_child(hbox)

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1.0, 0.95, 0.7, 0.16)
	hover.set_corner_radius_all(14)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.0, 0.0, 0.0, 0.22)
	pressed.set_corner_radius_all(14)
	var empty := StyleBoxEmpty.new()

	var watch_btn := Button.new()
	watch_btn.name = "WatchAdButton"
	watch_btn.custom_minimum_size = Vector2(237.0, 62.0)
	watch_btn.tooltip_text = "Watch Ad"
	watch_btn.add_theme_stylebox_override("normal", empty)
	watch_btn.add_theme_stylebox_override("focus", empty)
	watch_btn.add_theme_stylebox_override("hover", hover)
	watch_btn.add_theme_stylebox_override("pressed", pressed)
	watch_btn.pressed.connect(_on_watch_ad_pressed)
	hbox.add_child(watch_btn)

	var skip_btn := Button.new()
	skip_btn.name = "SkipAdButton"
	skip_btn.custom_minimum_size = Vector2(237.0, 62.0)
	skip_btn.tooltip_text = "Give Up"
	skip_btn.add_theme_stylebox_override("normal", empty)
	skip_btn.add_theme_stylebox_override("focus", empty)
	skip_btn.add_theme_stylebox_override("hover", hover)
	skip_btn.add_theme_stylebox_override("pressed", pressed)
	skip_btn.pressed.connect(_on_skip_ad_pressed)
	hbox.add_child(skip_btn)

	ui_layer.add_child(panel)
	_ad_offer_panel = panel
	return _ad_offer_panel

func _hide_ad_offer_panel() -> void:
	if is_instance_valid(_ad_offer_panel):
		_ad_offer_panel.visible = false

func _indian_roads_revive_claim_id() -> String:
	return "%s:indian_roads_extra_life" % (_route_run_id if not _route_run_id.is_empty() else "indian_roads_%d" % _run_seq)

func _prompt_extra_life_ad() -> void:
	var panel := _ensure_ad_offer_panel()
	if not is_instance_valid(panel):
		_on_watch_ad_pressed()
		return
	current_state = ModeState.PAUSED
	get_tree().paused = true
	if is_instance_valid(active_vehicle) and active_vehicle.get("is_nitro_active") != null:
		active_vehicle.is_nitro_active = false
	if is_instance_valid(music_player) and music_player.playing:
		music_player.stream_paused = true
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.set_reward_context({
			"mode": "indian_roads",
			"claim_id": _indian_roads_revive_claim_id(),
			"reward_type": "extra_life",
			"bonus_coins": 0,
			"label": "WATCH AD — +1 EXTRA LIFE",
			"on_claimed": func(res: Dictionary) -> void: _on_revive_reward_result(res),
		})
	_ad_offer_pending = false
	panel.visible = true

func _on_watch_ad_pressed() -> void:
	if _extra_life_used or _ad_offer_pending:
		return
	_ad_offer_pending = true
	if is_instance_valid(_ad_offer_panel):
		var wb := _ad_offer_panel.find_child("WatchAdButton", true, false) as Button
		if is_instance_valid(wb):
			wb.disabled = true
	if _reward_provider == null:
		_reward_provider = SurvivalRewardProviderScript.new()
	_reward_provider.request_reward("extra_life", _on_revive_reward_result, _indian_roads_revive_claim_id())

func _on_revive_reward_result(result: Dictionary) -> void:
	_ad_offer_pending = false
	if is_instance_valid(_ad_offer_panel):
		var wb := _ad_offer_panel.find_child("WatchAdButton", true, false) as Button
		if is_instance_valid(wb):
			wb.disabled = false
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.clear_reward_context("indian_roads")
	_hide_ad_offer_panel()
	get_tree().paused = false
	current_state = ModeState.PLAYING
	if is_instance_valid(music_player) and music_player.stream_paused:
		music_player.stream_paused = false
	if bool(result.get("success", false)) and not _extra_life_used:
		_extra_life_used = true
		_revive_vehicle_in_place()
	else:
		_trigger_bumper_fail_restart()

func _on_skip_ad_pressed() -> void:
	_ad_offer_pending = false
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.clear_reward_context("indian_roads")
	_hide_ad_offer_panel()
	get_tree().paused = false
	current_state = ModeState.PLAYING
	if is_instance_valid(music_player) and music_player.stream_paused:
		music_player.stream_paused = false
	_trigger_bumper_fail_restart()

func _revive_vehicle_in_place() -> void:
	if not is_instance_valid(active_vehicle):
		return
	var target_x: float = active_vehicle.global_position.x
	var ground_y: float = active_vehicle.global_position.y + 48.0
	if is_instance_valid(active_terrain) and active_terrain.has_method("get_height_at"):
		ground_y = float(active_terrain.call("get_height_at", target_x))
	var recover_pos := Vector2(target_x, ground_y - 48.0)
	if active_vehicle.has_method("recover_vehicle"):
		active_vehicle.recover_vehicle(recover_pos)
	else:
		active_vehicle.global_position = recover_pos
		active_vehicle.rotation = 0.0
		active_vehicle.linear_velocity = Vector2.ZERO
		active_vehicle.angular_velocity = 0.0
		active_vehicle.set_active(true)
	if active_vehicle.current_fuel < 25.0:
		active_vehicle.current_fuel = minf(25.0, active_vehicle.max_fuel)
		if is_instance_valid(hud):
			hud.update_fuel(active_vehicle.current_fuel, active_vehicle.max_fuel)
	if is_instance_valid(_gameplay_director):
		_gameplay_director.revive(_gameplay_director.MAX_INTEGRITY, 2.5)
	if is_instance_valid(follow_camera):
		follow_camera.snap_to_target()
		follow_camera.reset_physics_interpolation()
	if is_instance_valid(hud):
		hud.show_announcement_toast("EXTRA CHANCE!", "Continuing from %dm — drive safe!" % int(round(session_distance_m)))

func _trigger_bumper_fail_restart() -> void:
	var is_bike := is_instance_valid(_gameplay_director) and _gameplay_director.is_bike_vehicle(active_vehicle)
	_trigger_restart_from_start("BIKE WRECKED!" if is_bike else "CAR BROKE!", "Slow down over bumps & try again...", true)

func _ensure_storm_controller() -> void:
	if not is_instance_valid(_storm_controller):
		_storm_controller = StormEventControllerScript.new()
		_storm_controller.name = "StormEventController"
		_storm_controller.storm_gap_crashed.connect(func(_hc): _pending_storm_crash_toast = true)
		add_child(_storm_controller)

func _ensure_obstacle_runtime() -> void:
	if not is_instance_valid(_obstacle_runtime):
		_obstacle_runtime = ObstacleRuntimeSystemScript.new()
		_obstacle_runtime.name = "ObstacleRuntimeSystem"
		_obstacle_runtime.clean_pass_rewarded.connect(_on_obstacle_clean_pass)
		_obstacle_runtime.hazard_impacted.connect(func(title: String):
			if is_instance_valid(_gameplay_director):
				_gameplay_director.on_hazard_impacted(title)
		)
		add_child(_obstacle_runtime)

func _ensure_gameplay_director() -> void:
	if not is_instance_valid(_gameplay_director):
		_gameplay_director = IndianRoadsGameplayDirectorScript.new()
		_gameplay_director.name = "IndianRoadsGameplayDirector"
		_gameplay_director.bonus_coins_awarded.connect(func(amt: int, _reason: String):
			if current_state != ModeState.PLAYING:
				return
			session_coins += maxi(0, amt)
			if is_instance_valid(hud) and active_route != null:
				hud.update_progress(session_distance_m, active_route.total_distance_m, session_coins)
		)
		_gameplay_director.chassis_wrecked.connect(func():
			if current_state != ModeState.PLAYING or _is_restarting_run:
				return
			if is_instance_valid(active_vehicle):
				active_vehicle.set_active(false)
			if not _extra_life_used:
				_prompt_extra_life_ad()
			else:
				_trigger_bumper_fail_restart()
		)
		_gameplay_director.vehicle_flipped.connect(func():
			if current_state != ModeState.PLAYING:
				return
			if is_instance_valid(follow_camera) and follow_camera.has_method("add_trauma"):
				follow_camera.add_trauma(0.65)
			if is_instance_valid(active_vehicle):
				active_vehicle.set_active(false)
			_trigger_restart_from_start("CAR FLIPPED!", "Keep the wheels down & try again...", true)
		)
		add_child(_gameplay_director)

func _on_veh_clean_landed(_bonus: int) -> void:
	if is_instance_valid(_gameplay_director):
		_gameplay_director.on_clean_landed()

func _on_veh_trick_performed(trick_name: String, _reward: int) -> void:
	if is_instance_valid(_gameplay_director):
		_gameplay_director.on_trick_performed(trick_name)

func _on_checkpoint_cleared(checkpoint_id: String, waypoint: WaypointData) -> void:
	if is_instance_valid(_gameplay_director):
		_gameplay_director.refresh_streak_timer()
		_gameplay_director.repair(10.0)
	super._on_checkpoint_cleared(checkpoint_id, waypoint)

func _on_landmark_reached(landmark_id: String, waypoint: WaypointData) -> void:
	if is_instance_valid(_gameplay_director):
		_gameplay_director.refresh_streak_timer()
	super._on_landmark_reached(landmark_id, waypoint)

func _on_obstacle_clean_pass(coins: int, hazard_title: String) -> void:
	if current_state != ModeState.PLAYING:
		return
	var extra := 0
	if is_instance_valid(_gameplay_director):
		extra = _gameplay_director.on_obstacle_clean_pass(coins, hazard_title)
	session_coins += maxi(0, coins + extra)
	if is_instance_valid(hud) and active_route != null:
		hud.update_progress(session_distance_m, active_route.total_distance_m, session_coins)

func _on_nitro_collected(amt: float) -> void:
	if is_instance_valid(hud) and hud.has_method("show_announcement_toast"):
		hud.show_announcement_toast("NITRO BOOST COLLECTED!", "+%d Nitro Energy" % int(amt))

func _on_storm_crater_coin_penalty(coin_loss: int) -> void:
	session_coins = maxi(0, session_coins - coin_loss)
	if is_instance_valid(hud) and active_route != null:
		hud.update_progress(session_distance_m, active_route.total_distance_m, session_coins)

func start_route(route: RouteData) -> void:
	_extra_life_used = false
	_ad_offer_pending = false
	_hide_ad_offer_panel()
	_pending_storm_crash_toast = false
	_eye_landmark_id = ""
	_last_prop_cull_x = -99999.0
	_cached_clouds_spr = null
	_cached_plains_layer = null
	_cached_plains_fade_spr = null
	_cached_pf_layer = null
	_cached_pf_layer_spr = null
	_cached_mid_layer = null
	_cached_mid_spr = null
	_cached_mid_fade_spr = null
	_cached_mf_layer = null
	_cached_mf_layer_spr = null
	_cached_landmarks.clear()
	_cached_glass_bridge = null
	super.start_route(route)
	_refresh_perf_node_caches()
	if active_route != null:
		_prewarm_bg_art_info(active_route.state_id)
	_ensure_storm_controller()
	_ensure_obstacle_runtime()
	if is_instance_valid(_storm_controller) and active_route != null:
		var w_ctrl: Node = _tn_weather if active_route.state_id == "tamil_nadu" else null
		_storm_controller.reset_for_route(
			self,
			active_terrain as IndianRoadTerrainV2,
			active_route.state_id,
			active_route.total_distance_m,
			w_ctrl,
			hud
		)
	if is_instance_valid(_obstacle_runtime) and active_route != null:
		_obstacle_runtime.reset_for_route(
			active_terrain as IndianRoadTerrainV2,
			active_route.state_id,
			active_vehicle,
			hud,
			follow_camera
		)
	_ensure_gameplay_director()
	_last_finish_record = {}
	if is_instance_valid(_gameplay_director) and active_route != null:
		_gameplay_director.bridge_system = _bridge_system
		_gameplay_director.reset_for_route(
			active_route.state_id,
			active_route.total_distance_m,
			active_terrain as IndianRoadTerrainV2,
			active_vehicle,
			hud,
			follow_camera
		)
		if is_instance_valid(active_vehicle):
			if not active_vehicle.hard_landed.is_connected(_gameplay_director.on_hard_landed):
				active_vehicle.hard_landed.connect(_gameplay_director.on_hard_landed)
			if not active_vehicle.clean_landed.is_connected(_on_veh_clean_landed):
				active_vehicle.clean_landed.connect(_on_veh_clean_landed)
			if not active_vehicle.trick_performed.is_connected(_on_veh_trick_performed):
				active_vehicle.trick_performed.connect(_on_veh_trick_performed)
	if is_instance_valid(music_player):
		music_player.stream_paused = false
		if not music_player.playing:
			music_player.play()

func _setup_terrain() -> void:
	if not is_instance_valid(terrain_slot):
		return

	for child in terrain_slot.get_children():
		child.queue_free()

	var terr_inst := IndianRoadTerrainV2Scene.instantiate() as IndianRoadTerrainV2
	terrain_slot.add_child(terr_inst)
	active_terrain = terr_inst as Variant

	terr_inst.generate_route(active_route)
	if is_instance_valid(_rain_fx):
		_rain_fx.queue_free()
	_rain_fx = RainRoadFXHelperScript.new()
	terr_inst.add_child(_rain_fx)
	_rain_fx.bind_terrain(terr_inst)
	if is_instance_valid(_bridge_system):
		_bridge_system.queue_free()
	_bridge_system = BridgeChallengeSystemScript.new()
	terr_inst.add_child(_bridge_system)
	if active_route != null:
		_bridge_system.reset_for_route(terr_inst, active_route.state_id, active_route.total_distance_m)
	terr_inst.checkpoint_cleared.connect(_on_checkpoint_cleared)
	terr_inst.landmark_reached.connect(_on_landmark_reached)
	terr_inst.destination_reached.connect(_on_destination_reached)
	if terr_inst.has_signal("coin_collected"):
		terr_inst.coin_collected.connect(_on_coin_collected)
	if terr_inst.has_signal("fuel_collected"):
		terr_inst.fuel_collected.connect(_on_fuel_collected)
	if terr_inst.has_signal("nitro_collected"):
		terr_inst.nitro_collected.connect(_on_nitro_collected)

const GoaWeatherControllerScript = preload("res://scripts/modes/indian_roads/GoaWeatherController.gd")
const KeralaWeatherControllerScript = preload("res://scripts/modes/indian_roads/KeralaWeatherController.gd")
const GujaratWeatherControllerScript = preload("res://scripts/modes/indian_roads/GujaratWeatherController.gd")
const RajasthanWeatherControllerScript = preload("res://scripts/modes/indian_roads/RajasthanWeatherController.gd")
const TelanganaWeatherControllerScript = preload("res://scripts/modes/indian_roads/TelanganaWeatherController.gd")

var _goa_env_zone: String = ""
var _goa_announced_zones: Dictionary = {}
var _goa_loc_mgr: GoaLocationManager = GoaLocationManager.new()
var _goa_weather: GoaWeatherController = null
var _kerala_env_zone: String = ""
var _kerala_announced_zones: Dictionary = {}
var _kerala_loc_mgr: KeralaLocationManager = KeralaLocationManager.new()
var _kerala_weather: KeralaWeatherController = null
var _rj_env_zone: String = ""
var _rj_announced_zones: Dictionary = {}
var _rj_loc_mgr: RajasthanLocationManager = RajasthanLocationManager.new()
var _rj_weather: RajasthanWeatherController = null
var _tg_env_zone: String = ""
var _tg_announced_zones: Dictionary = {}
var _tg_loc_mgr: TelanganaLocationManager = TelanganaLocationManager.new()
var _tg_weather: TelanganaWeatherController = null
var _tn_announced_zones: Dictionary = {}
var _tn_loc_mgr: TamilNaduLocationManager = TamilNaduLocationManager.new()
var _tn_weather: TamilNaduWeatherController = null
var _gujarat_env_zone: String = ""
var _gujarat_announced_zones: Dictionary = {}
var _gujarat_loc_mgr: GujaratLocationManager = GujaratLocationManager.new()
var _gujarat_weather: GujaratWeatherController = null

var _horizon_haze_layer: ParallaxLayer = null
var _horizon_haze_rect: TextureRect = null
var _horizon_haze_col: Color = Color(0.84, 0.90, 0.95, 0.18)

func _setup_parallax_textures() -> void:
	if active_route == null or not is_instance_valid(parallax_bg):
		return

	var state_id := active_route.state_id
	var sky_path := ""
	var bg_path := ""
	var mid_path := ""
	var cloud_path := ""
	_goa_env_zone = ""
	_goa_announced_zones.clear()
	if is_instance_valid(_goa_weather):
		var c_goa: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		var m_goa: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		_goa_weather.reset_weather(parallax_sky_sprite, c_goa, parallax_plains_sprite, m_goa)
	_kerala_env_zone = ""
	_kerala_announced_zones.clear()
	_reset_tn_zone_blend()
	_reset_multi_zone_blend()
	if is_instance_valid(_kerala_weather):
		var c_spr: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		var m_spr: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		_kerala_weather.reset_weather(parallax_sky_sprite, c_spr, parallax_plains_sprite, m_spr)
	_rj_env_zone = ""
	_rj_announced_zones.clear()
	if is_instance_valid(_rj_weather):
		var c_rj: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		_rj_weather.reset_weather(parallax_sky_sprite, c_rj, parallax_plains_sprite)
	_tg_env_zone = ""
	_tg_announced_zones.clear()
	if is_instance_valid(_tg_weather):
		var c_tg: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		var m_tg: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		_tg_weather.reset_weather(parallax_sky_sprite, c_tg, parallax_plains_sprite, m_tg)
	_tn_env_zone = ""
	_tn_announced_zones.clear()
	_reset_tn_zone_blend()
	if is_instance_valid(_tn_weather):
		var c_tn: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		var m_tn: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		_tn_weather.reset_weather(parallax_sky_sprite, c_tn, parallax_plains_sprite, m_tn)
	_gujarat_env_zone = ""
	_gujarat_announced_zones.clear()
	if is_instance_valid(_gujarat_weather):
		var c_gj: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		var m_gj: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
		_gujarat_weather.reset_weather(parallax_sky_sprite, c_gj, parallax_plains_sprite, m_gj)

	match state_id:
		"tamil_nadu":
			_tn_loc_mgr.reset(0.0)
			var tn_cfg := _tn_loc_mgr.get_zone_config(0)
			sky_path = tn_cfg["sky"]
			bg_path = tn_cfg["dist"]
			mid_path = tn_cfg["mid"]
			cloud_path = TamilNaduLocationManager.CLOUDS_DAY_PATH
			_tn_env_zone = tn_cfg["id"]
			_tn_announced_zones[_tn_env_zone] = true
			if not is_instance_valid(_tn_weather):
				_tn_weather = TamilNaduWeatherControllerScript.new()
				_tn_weather.name = "TamilNaduWeatherController"
				add_child(_tn_weather)
			var c_tn2: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_tn2: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_tn_weather.reset_weather(parallax_sky_sprite, c_tn2, parallax_plains_sprite, m_tn2)
			_tn_weather.update_weather(0.0, 0.0, parallax_bg, parallax_sky_sprite, c_tn2, parallax_plains_sprite, m_tn2)
		"goa":
			_goa_loc_mgr.reset()
			var goa_cfg := _goa_loc_mgr.get_zone_config(0)
			sky_path = goa_cfg["sky"]
			bg_path = goa_cfg["dist"]
			mid_path = goa_cfg["mid"]
			cloud_path = GoaLocationManager.CLOUDS_DAY_PATH
			_goa_env_zone = goa_cfg["id"]
			_goa_announced_zones[_goa_env_zone] = true
			if not is_instance_valid(_goa_weather):
				_goa_weather = GoaWeatherControllerScript.new()
				_goa_weather.name = "GoaWeatherController"
				add_child(_goa_weather)
			var c_goa2: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_goa2: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_goa_weather.ensure_cloud_layer(parallax_bg)
			_goa_weather.reset_weather(parallax_sky_sprite, c_goa2, parallax_plains_sprite, m_goa2)
			_goa_weather.update_weather(0.0, 0.0, parallax_bg, parallax_sky_sprite, c_goa2, parallax_plains_sprite, m_goa2)
		"kerala":
			_kerala_loc_mgr.reset(0.0)
			var k_cfg := _kerala_loc_mgr.get_zone_config(0)
			sky_path = k_cfg["sky"]
			bg_path = k_cfg["dist"]
			mid_path = k_cfg["mid"]
			cloud_path = "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/clouds_kerala_day.png"
			_kerala_env_zone = k_cfg["id"]
			_kerala_announced_zones[_kerala_env_zone] = true
			if not is_instance_valid(_kerala_weather):
				_kerala_weather = KeralaWeatherControllerScript.new()
				_kerala_weather.name = "KeralaWeatherController"
				add_child(_kerala_weather)
			var c_spr2: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_spr2: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_kerala_weather.ensure_cloud_layer(parallax_bg)
			_kerala_weather.reset_weather(parallax_sky_sprite, c_spr2, parallax_plains_sprite, m_spr2)
			_kerala_weather.update_weather(0.0, 0.0, parallax_bg, parallax_sky_sprite, c_spr2, parallax_plains_sprite, m_spr2)
		"rajasthan":
			_rj_loc_mgr.reset(0.0)
			var r_cfg := _rj_loc_mgr.get_zone_config(0)
			sky_path = r_cfg["sky"]
			bg_path = r_cfg["dist"]
			mid_path = r_cfg["mid"]
			cloud_path = RajasthanLocationManager.CLOUDS_PATH
			_rj_env_zone = r_cfg["id"]
			_rj_announced_zones[_rj_env_zone] = true
			if not is_instance_valid(_rj_weather):
				_rj_weather = RajasthanWeatherControllerScript.new()
				_rj_weather.name = "RajasthanWeatherController"
				add_child(_rj_weather)
			var c_rj2: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_rj_weather.ensure_layers(parallax_bg)
			_rj_weather.reset_weather(parallax_sky_sprite, c_rj2, parallax_plains_sprite)
			_rj_weather.update_weather(0.0, 0.0, parallax_bg, parallax_sky_sprite, c_rj2, parallax_plains_sprite)
		"gujarat":
			_gujarat_loc_mgr.reset(0.0)
			var g_cfg := _gujarat_loc_mgr.get_zone_config(0)
			sky_path = g_cfg["sky"]
			bg_path = g_cfg["dist"]
			mid_path = g_cfg["mid"]
			cloud_path = GujaratLocationManager.CLOUDS_PATH
			_gujarat_env_zone = g_cfg["id"]
			_gujarat_announced_zones[_gujarat_env_zone] = true
			if not is_instance_valid(_gujarat_weather):
				_gujarat_weather = GujaratWeatherControllerScript.new()
				_gujarat_weather.name = "GujaratWeatherController"
				add_child(_gujarat_weather)
			var c_gj2: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_gj2: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_gujarat_weather.reset_weather(parallax_sky_sprite, c_gj2, parallax_plains_sprite, m_gj2)
			_gujarat_weather.update_weather(0.0, 0.0, parallax_bg, parallax_sky_sprite, c_gj2, parallax_plains_sprite, m_gj2)
		"telangana":
			_tg_loc_mgr.reset(0.0)
			var t_cfg := _tg_loc_mgr.get_zone_config(0)
			sky_path = t_cfg["sky"]
			bg_path = t_cfg["dist"]
			mid_path = t_cfg["mid"]
			cloud_path = TelanganaLocationManager.CLOUDS_DAY_PATH
			_tg_env_zone = t_cfg["id"]
			_tg_announced_zones[_tg_env_zone] = true
			if not is_instance_valid(_tg_weather):
				_tg_weather = TelanganaWeatherControllerScript.new()
				_tg_weather.name = "TelanganaWeatherController"
				add_child(_tg_weather)
		_:
			sky_path = active_route.sky_texture_path
			bg_path = active_route.parallax_bg_path

	var is_scenic_v3 := (state_id in ["goa", "kerala", "rajasthan", "gujarat", "telangana", "tamil_nadu"])

	# 1. Sky Plane (motion_scale 0.01 for Goa/Kerala, 0.02 for others, centered at w * 0.5, h * 0.5)
	var sky_layer: ParallaxLayer = parallax_bg.get_node_or_null("SkyLayer")
	if is_instance_valid(sky_layer):
		sky_layer.motion_scale = Vector2(0.01, 0) if is_scenic_v3 else Vector2(0.02, 0)
	if is_instance_valid(parallax_sky_sprite) and ResourceLoader.exists(sky_path):
		var sky_tex: Texture2D = load(sky_path)
		parallax_sky_sprite.texture = sky_tex
		var w: float = float(sky_tex.get_width())
		var h: float = float(sky_tex.get_height())
		# Stretch 1280px skies cleanly to >=1920px so 20:9 mobile viewports never show a gray right-edge bar.
		var sky_w := maxf(w, 1920.0)
		parallax_sky_sprite.scale = Vector2(sky_w / maxf(1.0, w), 1.0)
		parallax_sky_sprite.position = Vector2(sky_w * 0.5, h * 0.5)
		if is_instance_valid(sky_layer):
			sky_layer.motion_mirroring = Vector2(sky_w, 0)

	# 2. Distant Horizon Plane (locked vertically to horizon — zero vertical bounce on hills)
	var plains_layer: ParallaxLayer = parallax_bg.get_node_or_null("PlainsLayer")
	if is_instance_valid(plains_layer):
		plains_layer.motion_scale = Vector2(0.11, 0.0) if is_scenic_v3 else Vector2(0.12, 0.0)
	if is_instance_valid(parallax_plains_sprite) and ResourceLoader.exists(bg_path):
		var bg_tex: Texture2D = load(bg_path)
		parallax_plains_sprite.texture = bg_tex
		parallax_plains_sprite.material = _get_shared_strip_material()
		var w: float = float(bg_tex.get_width())
		var h: float = float(bg_tex.get_height())
		if is_scenic_v3:
			# Natural 1:1 ratio, baseline extends to y=600 (540px after 0.9 zoom) so zero gap ever appears on road dips
			parallax_plains_sprite.scale = Vector2.ONE
			parallax_plains_sprite.position = Vector2(w * 0.5, 595.0 - h * 0.5)
		elif state_id == "tamil_nadu":
			# Keep sky open: place distant hills/sea lower, not as full-screen wall.
			parallax_plains_sprite.scale = Vector2(1.0, 0.78)
			parallax_plains_sprite.position = Vector2(w * 0.5, 520.0 - (h * 0.78) * 0.5)
		else:
			parallax_plains_sprite.scale = Vector2.ONE
			parallax_plains_sprite.position = Vector2(w * 0.5, h * 0.5)
		if is_instance_valid(plains_layer):
			plains_layer.motion_mirroring = Vector2(w, 0)

	# 3. Stylized Natural Clouds Layer (motion_scale 0.06)
	_setup_clouds_layer(cloud_path)

	# 3b. Endless-style Celestial Sun Glow Layer (behind clouds, keyed per state)
	_ensure_celestial_sun_layer(state_id)

	# 3c. Far Distant Mountain Ridge Silhouette (between Clouds & Plains for multi-plane depth)
	_ensure_distant_ridge_layer(state_id, _get_active_zone_id_for_state(state_id))

	# 4. Midground Landscape Layer (motion_scale 0.25)
	_setup_midground_layer(mid_path)

	# 4b. Atmospheric Horizon Haze Plane (aerial perspective separation between Plains & Midground)
	_ensure_horizon_haze_layer(state_id)

	if state_id == "telangana" and is_instance_valid(_tg_weather):
		_tg_weather.ensure_cloud_layer(parallax_bg)
		var c_tg2: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D
		var m_tg2: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
		_tg_weather.reset_weather(parallax_sky_sprite, c_tg2, parallax_plains_sprite, m_tg2)
		_tg_weather.update_weather(0.0, 0.0, parallax_bg, parallax_sky_sprite, c_tg2, parallax_plains_sprite, m_tg2)

	# Clean up any legacy single-texture village layer
	var old_village: Node = parallax_bg.get_node_or_null("VillageLayer")
	if is_instance_valid(old_village):
		old_village.visible = false

func _get_active_location_manager(state_id: String) -> RefCounted:
	match state_id:
		"goa":
			return _goa_loc_mgr
		"kerala":
			return _kerala_loc_mgr
		"rajasthan":
			return _rj_loc_mgr
		"gujarat":
			return _gujarat_loc_mgr
		"telangana":
			return _tg_loc_mgr
		"tamil_nadu":
			return _tn_loc_mgr
		_:
			return null

func _setup_ui() -> void:
	super._setup_ui()
	if not is_instance_valid(hud) or active_route == null:
		return
	var mgr: RefCounted = _get_active_location_manager(active_route.state_id)
	if hud.has_method("set_section_badge"):
		var badge: String = ""
		if mgr != null and mgr.has_method("get_zone_config"):
			var cfg: Dictionary = mgr.call("get_zone_config", 0)
			badge = str(cfg.get("badge", ""))
		hud.set_section_badge(badge)
	if active_route.state_id == "telangana" and hud.has_method("show_announcement_toast"):
		hud.show_announcement_toast("ROUTE STARTED: HYDERABAD", "Old Hyderabad • Charminar to Golconda Fort")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_F6 and is_instance_valid(active_terrain) and active_terrain.has_method("debug_print_sections"):
			active_terrain.debug_print_sections()
			get_viewport().set_input_as_handled()
		elif k == KEY_F7 and is_instance_valid(active_terrain) and active_terrain.has_method("toggle_debug_height_overlay"):
			active_terrain.toggle_debug_height_overlay()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	super._process(delta)
	if _is_run_live() and active_route != null:
		if is_instance_valid(active_vehicle) and active_vehicle.is_active:
			var rate := IndianRoadProfileDataScript.get_fuel_burn_rate(active_route.state_id)
			if rate > 0.0:
				var route_prog := clampf(session_distance_m / maxf(1.0, active_route.total_distance_m), 0.0, 1.0)
				# Gradual challenge progression: slightly easier start, steeper fuel demand in late stretch
				var progress_mult := lerpf(0.92, 1.18, route_prog)
				var accel := Input.get_action_strength("accelerate")
				var speed_px := absf(active_vehicle.linear_velocity.x)
				var burn_factor := 0.18 # Running engine idle burn while vehicle is active
				if accel > 0.1:
					var climb_load := 1.0 + clampf(-active_vehicle.rotation / 0.35, 0.0, 1.0) * 0.14
					burn_factor = (0.36 + 0.64 * accel) * climb_load
				elif speed_px > 25.0 or Input.is_action_pressed("brake_reverse"):
					burn_factor = 0.36
				var tension_mult: float = _gameplay_director.get_fuel_tension_mult() if is_instance_valid(_gameplay_director) else 1.0
				active_vehicle.consume_fuel(rate * burn_factor * progress_mult * tension_mult * minf(delta, 0.05))
	var c_spr_cached := _get_parallax_clouds_sprite()
	var m_spr_cached := _get_parallax_midground_sprite()
	if active_route != null and active_route.state_id == "goa":
		var goa_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_goa_loc_mgr.update_streaming(goa_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			GoaTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_goa_weather):
			_goa_weather.update_weather(goa_dist_m, delta, parallax_bg, parallax_sky_sprite, c_spr_cached, parallax_plains_sprite, m_spr_cached)
	if active_route != null and active_route.state_id == "kerala":
		var ker_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_kerala_loc_mgr.update_streaming(ker_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			KeralaTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
			var cam := get_viewport().get_camera_2d()
			if is_instance_valid(cam) and "scenic_vertical_offset" in cam:
				var vx_m := active_vehicle.global_position.x * 0.01
				var valara_w := smoothstep(835.0, 868.0, vx_m) * (1.0 - smoothstep(922.0, 955.0, vx_m))
				cam.scenic_vertical_offset = lerpf(0.0, -40.0, valara_w)
				cam.scenic_zoom_mult = lerpf(1.0, 0.86, valara_w)
		if is_instance_valid(_kerala_weather):
			_kerala_weather.update_weather(ker_dist_m, delta, parallax_bg, parallax_sky_sprite, c_spr_cached, parallax_plains_sprite, m_spr_cached)
	elif active_route != null and active_route.state_id == "rajasthan":
		var rj_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_rj_loc_mgr.update_streaming(rj_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			RajasthanTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_rj_weather):
			_rj_weather.update_weather(rj_dist_m, delta, parallax_bg, parallax_sky_sprite, c_spr_cached, parallax_plains_sprite)
	elif active_route != null and active_route.state_id == "telangana":
		var tg_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_tg_loc_mgr.update_streaming(tg_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			TelanganaTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_tg_weather):
			_tg_weather.update_weather(tg_dist_m, delta, parallax_bg, parallax_sky_sprite, c_spr_cached, parallax_plains_sprite, m_spr_cached)
	elif active_route != null and active_route.state_id == "tamil_nadu":
		var tn_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_tn_loc_mgr.update_streaming(tn_dist_m)
		_update_tamil_nadu_environment_zones(delta)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			TamilNaduTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if _is_run_live() and is_instance_valid(_storm_controller) and is_instance_valid(active_vehicle):
			_storm_controller.update(tn_dist_m, delta, active_vehicle, follow_camera, _on_storm_crater_coin_penalty)
		if is_instance_valid(_tn_weather):
			_tn_weather.update_weather(tn_dist_m, delta, parallax_bg, parallax_sky_sprite, c_spr_cached, parallax_plains_sprite, m_spr_cached)
		_apply_tn_blend_modulates()
	elif active_route != null and active_route.state_id == "gujarat":
		var gj_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_gujarat_loc_mgr.update_streaming(gj_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			GujaratTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_gujarat_weather):
			_gujarat_weather.update_weather(gj_dist_m, delta, parallax_bg, parallax_sky_sprite, c_spr_cached, parallax_plains_sprite, m_spr_cached)
	_update_state_environment_zones(delta)
	_apply_multi_blend_modulates()
	_update_clouds_parallax(delta)
	if active_route != null and active_route.state_id != "tamil_nadu" and is_instance_valid(_obstacle_runtime):
		_obstacle_runtime.update(delta, _is_run_live())
	if is_instance_valid(_gameplay_director):
		_gameplay_director.update(delta, session_distance_m, _is_run_live())
	if is_instance_valid(_bridge_system) and _is_run_live():
		_bridge_system.update_bridges(delta, active_vehicle, follow_camera)
	_update_world_rain_fx(delta)
	_layout_background_to_road(delta)
	_cull_far_props()
	_update_active_landmark_eye()

func _refresh_perf_node_caches() -> void:
	if is_instance_valid(parallax_bg):
		_cached_clouds_spr = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D
		_cached_plains_layer = parallax_bg.get_node_or_null("PlainsLayer")
		_cached_plains_fade_spr = _cached_plains_layer.get_node_or_null("PlainsFadeSprite") as Sprite2D if is_instance_valid(_cached_plains_layer) else null
		_cached_pf_layer = parallax_bg.get_node_or_null("PlainsFadeLayer")
		_cached_pf_layer_spr = _cached_pf_layer.get_node_or_null("PlainsFadeLayerSprite") as Sprite2D if is_instance_valid(_cached_pf_layer) else null
		_cached_mid_layer = parallax_bg.get_node_or_null("MidgroundLayer")
		_cached_mid_spr = _cached_mid_layer.get_node_or_null("MidgroundSprite") as Sprite2D if is_instance_valid(_cached_mid_layer) else null
		_cached_mid_fade_spr = _cached_mid_layer.get_node_or_null("MidgroundFadeSprite") as Sprite2D if is_instance_valid(_cached_mid_layer) else null
		_cached_mf_layer = parallax_bg.get_node_or_null("MidgroundFadeLayer")
		_cached_mf_layer_spr = _cached_mf_layer.get_node_or_null("MidgroundFadeLayerSprite") as Sprite2D if is_instance_valid(_cached_mf_layer) else null
	_cached_landmarks.clear()
	_cached_glass_bridge = null
	if is_instance_valid(active_terrain):
		var props := active_terrain.get_node_or_null("PropsContainer")
		if is_instance_valid(props):
			for ch in props.get_children():
				if ch is RoadsideLandmark:
					_cached_landmarks.append(ch as Node2D)
				elif ch.name == "KanyakumariGlassBridge":
					_cached_glass_bridge = ch as Node2D

func _cull_far_props() -> void:
	if not is_instance_valid(active_vehicle):
		return
	var car_x: float = active_vehicle.global_position.x
	if absf(car_x - _last_prop_cull_x) < 120.0:
		return
	_last_prop_cull_x = car_x
	for lm in _cached_landmarks:
		if is_instance_valid(lm):
			lm.visible = absf(lm.position.x - car_x) <= 2000.0
	if is_instance_valid(_cached_glass_bridge):
		_cached_glass_bridge.visible = car_x <= 11000.0

func _prewarm_bg_art_info(state_id: String) -> void:
	var zones: Array = []
	match state_id:
		"tamil_nadu": zones = TamilNaduLocationManager.ZONES
		"kerala": zones = KeralaLocationManager.ZONES
		"goa": zones = GoaLocationManager.ZONES
		"rajasthan": zones = RajasthanLocationManager.ZONES
		"gujarat": zones = GujaratLocationManager.ZONES
		"telangana": zones = TelanganaLocationManager.ZONES
	for z_raw in zones:
		var z: Dictionary = z_raw
		for key in ["dist", "mid"]:
			var p := str(z.get(key, ""))
			if p == "" or _bg_art_info_cache.has(p) or not ResourceLoader.exists(p):
				continue
			var tex := load(p) as Texture2D
			if tex != null:
				_bg_art_info(tex)

var _eye_landmark_id: String = ""
var _cached_parallax_bg_ref: Node = null
var _cached_clouds_sprite: Sprite2D = null
var _cached_midground_sprite: Sprite2D = null

func _refresh_parallax_sprite_cache() -> void:
	if _cached_parallax_bg_ref == parallax_bg:
		return
	_cached_parallax_bg_ref = parallax_bg
	if is_instance_valid(parallax_bg):
		_cached_clouds_sprite = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D
		_cached_midground_sprite = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
	else:
		_cached_clouds_sprite = null
		_cached_midground_sprite = null

func _get_parallax_clouds_sprite() -> Sprite2D:
	_refresh_parallax_sprite_cache()
	return _cached_clouds_sprite

func _get_parallax_midground_sprite() -> Sprite2D:
	_refresh_parallax_sprite_cache()
	return _cached_midground_sprite

func _update_active_landmark_eye() -> void:
	if not is_instance_valid(hud) or active_route == null or not is_instance_valid(active_vehicle):
		return
	if not hud.has_method("set_active_landmark_eye"):
		return
	var car_x: float = active_vehicle.global_position.x
	var best_lm: Dictionary = {}
	var best_dist: float = INF
	var landmarks: Array[Dictionary] = RoadsideLandmarkRegistry.get_landmarks_for_state(active_route.state_id)
	for lm_d in landmarks:
		if str(lm_d.get("placement_category", "")) == "drivable_structure":
			continue
		var lx: float = float(lm_d.get("distance_m", -9999.0)) * 100.0
		var dx: float = car_x - lx
		# Show single Eye icon strictly when landmark is within display range [-360px, +420px]
		if dx >= -360.0 and dx <= 420.0:
			var adx: float = absf(dx)
			if adx < best_dist:
				best_dist = adx
				best_lm = lm_d
	var new_id: String = str(best_lm.get("id", "")) if not best_lm.is_empty() else ""
	if new_id == _eye_landmark_id:
		return
	_eye_landmark_id = new_id
	if new_id == "":
		hud.set_active_landmark_eye({}, "")
		return
	var cat_info: Dictionary = LandmarkCatalogueData.get_landmark_info(new_id, active_route.state_id)
	# Never invent facts: if catalogue fell back to generic "Historical Landmark", keep real registry name/district
	if str(cat_info.get("name", "")) == "Historical Landmark" and str(best_lm.get("name", "")) != "":
		cat_info["name"] = str(best_lm.get("name", ""))
		cat_info["location"] = str(best_lm.get("district", ""))
		cat_info["description"] = ""
		cat_info["why_famous"] = ""
		cat_info["fact"] = ""
	var asset_path: String = str(best_lm.get("asset", ""))
	hud.set_active_landmark_eye(cat_info, asset_path)

func _update_world_rain_fx(delta: float) -> void:
	if not is_instance_valid(_rain_fx):
		return
	var rain_val := 0.0
	var wind_val := 1.0
	if active_route != null:
		match active_route.state_id:
			"tamil_nadu":
				if is_instance_valid(_tn_weather):
					_tn_weather.suppress_screen_rain_streaks = true
					rain_val = _tn_weather.get_rain_intensity()
					wind_val = 1.0 + 0.55 * float(_tn_weather._storm_blend)
			"kerala":
				if is_instance_valid(_kerala_weather):
					_kerala_weather.suppress_screen_rain_streaks = true
					rain_val = _kerala_weather.get_rain_intensity()
					wind_val = 1.15
			"goa":
				if is_instance_valid(_goa_weather):
					_goa_weather.suppress_screen_rain_streaks = true
					rain_val = _goa_weather.get_rain_intensity()
					wind_val = 0.95
			"gujarat":
				if is_instance_valid(_gujarat_weather):
					_gujarat_weather.suppress_screen_rain_streaks = true
					rain_val = _gujarat_weather.get_rain_intensity()
					wind_val = 0.90
	var cam := get_viewport().get_camera_2d() if get_viewport() != null else follow_camera
	_rain_fx.update_rain(delta, cam, active_vehicle, rain_val, wind_val)
	if is_instance_valid(_sun_layer):
		var sun_vis := clampf(1.0 - rain_val * 1.1, 0.16, 1.0)
		_sun_layer.modulate = Color(1.0, 1.0, 1.0, sun_vis)
		if is_instance_valid(_sun_mat):
			_sun_mat.set_shader_parameter("sun_visibility", sun_vis)

# BACKGROUND FIX: road-anchored distant / midground layout (all 6 states, every zone)
# The parallax art used to be pinned to fixed screen heights (595 / 610 - h/2) that were designed
# for a 0.9 camera zoom; the camera actually runs at 1.2+ (and zooms further with speed), and the
# layers never move vertically. The art therefore sat mostly BELOW where the road/land starts on
# screen and was hidden by the opaque ground. Now, every frame, each layer is placed so its solid
# art begins a fixed height above the road as it actually appears on screen, at any zoom, on any
# climb/bridge. A solid "skirt" in the image's own bottom colour extends below each image so lifting
# the art can never open a sky-coloured gap above the land.

## Screen-height fractions of solid art shown above the road (720px screen -> ~198px / ~112px)
const BG_DIST_RISE_FRAC := 0.275
const BG_MID_RISE_FRAC := 0.155
## How fast the road "horizon" follows terrain height changes (per second); filters speed bumps
const BG_HORIZON_FOLLOW := 9.5
const BG_SKIRT_NAME := "BgSkirt"
## Phones: the closer camera also enlarged the scenery, so most of each picture sat below the road.
## There the art is drawn at these sizes (at the PC camera's zoom) and stands on the road instead,
## which shows the whole picture. The midground is smaller so the skyline stays visible above it.
const PHONE_BG_DIST_SCALE := 0.68
const PHONE_BG_MID_SCALE := 0.50
## Part of the art's height hidden behind the road, so dips in the road never show its lower edge.
const PHONE_BG_SINK := 0.05
const PHONE_BG_FOLLOW := 4.0
## On a high hill the scenery drops at most this far (part of the screen height) below the average road.
const PHONE_BG_MAX_DROP := 0.15

var _bg_horizon_world_y: float = INF
var _bg_lowest_world_y: float = INF
static var _bg_art_info_cache: Dictionary = {}

func _layout_background_to_road(delta: float) -> void:
	if not is_instance_valid(parallax_bg) or not parallax_bg.visible:
		return
	if not is_instance_valid(follow_camera) or not is_instance_valid(active_terrain) or not active_terrain.has_method("get_height_at"):
		return
	var vp_rect := get_viewport().get_visible_rect()
	var screen_h := vp_rect.size.y
	# PC: keep distant & midground horizons locked to a steady screen baseline so ups/downs never bounce the background.
	var road_screen_y: float = screen_h * 0.65
	# Phones: the whole picture stands on the road instead (see PHONE_BG_* above).
	if MobileSupport.is_mobile():
		var cam_xf := follow_camera.get_canvas_transform()
		var inv := cam_xf.affine_inverse()
		# Average road height across the visible width = where the land starts on screen
		var left_x: float = (inv * Vector2(0.0, 0.0)).x
		var right_x: float = (inv * Vector2(vp_rect.size.x, 0.0)).x
		var sum := 0.0
		for i in 5:
			sum += float(active_terrain.get_height_at(lerpf(left_x, right_x, (float(i) + 0.5) / 5.0)))
		var target_y := sum / 5.0
		if _bg_horizon_world_y == INF or absf(target_y - _bg_horizon_world_y) > 400.0:
			_bg_horizon_world_y = target_y
		else:
			_bg_horizon_world_y = lerpf(_bg_horizon_world_y, target_y, clampf(BG_HORIZON_FOLLOW * delta, 0.0, 1.0))
		var center_x: float = (inv * (vp_rect.size * 0.5)).x
		road_screen_y = (cam_xf * Vector2(center_x, _bg_horizon_world_y)).y
		var lowest_y := (cam_xf * Vector2(center_x, _lowest_visible_road_y(left_x, right_x, delta))).y
		road_screen_y = clampf(lowest_y, road_screen_y, road_screen_y + screen_h * PHONE_BG_MAX_DROP)
		road_screen_y = clampf(road_screen_y, screen_h * 0.30, screen_h * 0.96)

	if is_instance_valid(_distant_ridge_layer):
		_distant_ridge_layer.visible = false
	if is_instance_valid(_sun_sprite):
		var sun_x := clampf(vp_rect.size.x * 0.77, 680.0, maxf(760.0, vp_rect.size.x - 140.0))
		_sun_sprite.position.x = sun_x

	_place_bg_sprite(parallax_plains_sprite, road_screen_y, screen_h * BG_DIST_RISE_FRAC, PHONE_BG_DIST_SCALE)
	if not is_instance_valid(_cached_plains_fade_spr) and is_instance_valid(_cached_plains_layer):
		_cached_plains_fade_spr = _cached_plains_layer.get_node_or_null("PlainsFadeSprite") as Sprite2D
	if is_instance_valid(_cached_plains_fade_spr) and _cached_plains_fade_spr.visible:
		_place_bg_sprite(_cached_plains_fade_spr, road_screen_y, screen_h * BG_DIST_RISE_FRAC, PHONE_BG_DIST_SCALE)
	# Created on the first zone crossfade, after the cache was filled
	if not is_instance_valid(_cached_pf_layer):
		_cached_pf_layer = parallax_bg.get_node_or_null("PlainsFadeLayer")
	if is_instance_valid(_cached_pf_layer) and not is_instance_valid(_cached_pf_layer_spr):
		_cached_pf_layer_spr = _cached_pf_layer.get_node_or_null("PlainsFadeLayerSprite") as Sprite2D
	if is_instance_valid(_cached_pf_layer) and _cached_pf_layer.visible and is_instance_valid(_cached_pf_layer_spr) and _cached_pf_layer_spr.visible:
		_place_bg_sprite(_cached_pf_layer_spr, road_screen_y, screen_h * BG_DIST_RISE_FRAC, PHONE_BG_DIST_SCALE)

	# Keep HorizonHazeLayer node present without rendering the milky mid-screen horizontal band
	if is_instance_valid(_horizon_haze_rect) and is_instance_valid(_horizon_haze_layer):
		_horizon_haze_rect.visible = false
		_horizon_haze_layer.visible = true

	if is_instance_valid(_cached_mid_layer):
		if not is_instance_valid(_cached_mid_spr):
			_cached_mid_spr = _cached_mid_layer.get_node_or_null("MidgroundSprite") as Sprite2D
		_place_bg_sprite(_cached_mid_spr, road_screen_y, screen_h * BG_MID_RISE_FRAC, PHONE_BG_MID_SCALE)
		if not is_instance_valid(_cached_mid_fade_spr):
			_cached_mid_fade_spr = _cached_mid_layer.get_node_or_null("MidgroundFadeSprite") as Sprite2D
		if is_instance_valid(_cached_mid_fade_spr) and _cached_mid_fade_spr.visible:
			_place_bg_sprite(_cached_mid_fade_spr, road_screen_y, screen_h * BG_MID_RISE_FRAC, PHONE_BG_MID_SCALE)
	# Created on the first zone crossfade, after the cache was filled
	if not is_instance_valid(_cached_mf_layer):
		_cached_mf_layer = parallax_bg.get_node_or_null("MidgroundFadeLayer")
	if is_instance_valid(_cached_mf_layer) and not is_instance_valid(_cached_mf_layer_spr):
		_cached_mf_layer_spr = _cached_mf_layer.get_node_or_null("MidgroundFadeLayerSprite") as Sprite2D
	if is_instance_valid(_cached_mf_layer) and _cached_mf_layer.visible and is_instance_valid(_cached_mf_layer_spr) and _cached_mf_layer_spr.visible:
		_place_bg_sprite(_cached_mf_layer_spr, road_screen_y, screen_h * BG_MID_RISE_FRAC, PHONE_BG_MID_SCALE)

## Moves a parallax sprite vertically so its solid art starts `rise` px above the road (screen px).
func _place_bg_sprite(spr: Sprite2D, road_screen_y: float, rise: float, phone_scale: float) -> void:
	if not is_instance_valid(spr) or spr.texture == null or not spr.visible:
		return
	if MobileSupport.is_mobile():
		_place_whole_bg_sprite_on_phone(spr, road_screen_y, phone_scale)
		return
	var art_top_screen_y := road_screen_y - rise
	var info := _bg_art_info(spr.texture)
	var parent_ci := spr.get_parent() as CanvasItem
	if parent_ci == null:
		return
	var pxf := parent_ci.get_global_transform_with_canvas()
	var sy := pxf.get_scale().y
	if absf(sy) < 0.0001:
		return
	# Local y (in the layer) that maps to the requested screen y
	var local_art_top := (art_top_screen_y - pxf.origin.y) / sy
	var tex_h := float(spr.texture.get_height())
	var spr_scale_y := spr.scale.y
	var top_edge_offset := (-tex_h * 0.5) if spr.centered else 0.0
	spr.position.y = local_art_top - (top_edge_offset + float(info["solid_top"])) * spr_scale_y
	_ensure_bg_skirt(spr, info)

## Phones: the scenery stands on the lowest road on the screen, so a dip never shows an empty strip
## under it. Eased, so it glides instead of following every bump.
func _lowest_visible_road_y(left_x: float, right_x: float, delta: float) -> float:
	var lowest := -INF
	for i in 13:
		lowest = maxf(lowest, float(active_terrain.get_height_at(lerpf(left_x, right_x, float(i) / 12.0))))
	if _bg_lowest_world_y == INF or absf(lowest - _bg_lowest_world_y) > 400.0:
		_bg_lowest_world_y = lowest
	else:
		_bg_lowest_world_y = lerpf(_bg_lowest_world_y, lowest, clampf(PHONE_BG_FOLLOW * delta, 0.0, 1.0))
	return _bg_lowest_world_y

func _place_whole_bg_sprite_on_phone(spr: Sprite2D, road_screen_y: float, art_scale: float) -> void:
	var layer := spr.get_parent() as ParallaxLayer
	if layer == null:
		return
	var pxf := layer.get_global_transform_with_canvas()
	var sy := pxf.get_scale().y
	if absf(sy) < 0.0001:
		return
	# Undo only the phone part of the zoom: the art still follows the camera's own zoom changes.
	var s: float = art_scale / follow_camera.get_phone_zoom_mult()
	var size := spr.texture.get_size() * s
	spr.scale = Vector2(s, s)
	if absf(layer.motion_mirroring.x - size.x) > 2.0:
		layer.motion_mirroring = Vector2(size.x, 0.0)
	var top := (road_screen_y - pxf.origin.y) / sy - size.y * (1.0 - PHONE_BG_SINK)
	spr.position = Vector2(0.0, top) + (size * 0.5 if spr.centered else Vector2.ZERO)
	_ensure_bg_skirt(spr, _bg_art_info(spr.texture))

## Textured ground continuation + solid backup skirt under parallax strips so deep valleys never show a flat cutoff line.
func _ensure_bg_skirt(spr: Sprite2D, info: Dictionary) -> void:
	var skirt := spr.get_node_or_null(BG_SKIRT_NAME) as Polygon2D
	if skirt == null:
		skirt = Polygon2D.new()
		skirt.name = BG_SKIRT_NAME
		skirt.show_behind_parent = true
		spr.add_child(skirt)
	var ext := spr.get_node_or_null("BgGroundExt") as Sprite2D
	if ext == null:
		ext = Sprite2D.new()
		ext.name = "BgGroundExt"
		ext.show_behind_parent = false
		ext.centered = false
		ext.region_enabled = true
		ext.flip_v = true
		var sm := ShaderMaterial.new()
		sm.shader = _get_ground_ext_shader()
		ext.material = sm
		spr.add_child(ext)
	if skirt.has_meta("tex") and skirt.get_meta("tex") == spr.texture:
		return
	skirt.set_meta("tex", spr.texture)
	var w := float(spr.texture.get_width())
	var h := float(spr.texture.get_height())
	var x0 := -w * 0.5 if spr.centered else 0.0
	var bottom := h * 0.5 if spr.centered else h
	# 1px overlap into the image bottom (drawn behind it) so there is never a hairline seam
	skirt.polygon = PackedVector2Array([
		Vector2(x0, bottom - 1.0), Vector2(x0 + w, bottom - 1.0),
		Vector2(x0 + w, bottom + 2400.0), Vector2(x0, bottom + 2400.0)])
	skirt.color = info["bottom_color"]
	skirt.visible = info["bottom_opaque"]

	# Seamless vertically-mirrored continuation of the lower ground band (only on opaque midground strips)
	var is_mid := ("Midground" in spr.name)
	ext.visible = is_mid and bool(info["bottom_opaque"])
	if ext.visible:
		var band_top := h * 0.66
		var band_h := h * 0.24
		ext.texture = spr.texture
		ext.region_rect = Rect2(0.0, band_top, w, band_h)
		ext.scale = Vector2(1.0, 2.55)
		ext.position = Vector2(x0, bottom - 48.0)
		var esm := ext.material as ShaderMaterial
		if esm != null:
			esm.set_shader_parameter("uv_y_top", band_top / maxf(1.0, h))
			esm.set_shader_parameter("uv_y_bot", (band_top + band_h) / maxf(1.0, h))

static var _ground_ext_shader: Shader = null
static func _get_ground_ext_shader() -> Shader:
	if _ground_ext_shader == null:
		_ground_ext_shader = Shader.new()
		_ground_ext_shader.code = """
shader_type canvas_item;
uniform float uv_y_top = 0.66;
uniform float uv_y_bot = 0.90;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// flip_v=true puts uv_y_bot at the top seam and uv_y_top at the bottom
	float t = clamp((uv_y_bot - UV.y) / max(0.001, uv_y_bot - uv_y_top), 0.0, 1.0);
	float top_fade = smoothstep(0.0, 0.26, t);
	float shade = mix(1.0, 0.68, t);
	COLOR = vec4(c.rgb * shade, c.a * top_fade) * COLOR;
}
"""
	return _ground_ext_shader

## Where the image's solid art begins (first row >30% opaque) and its bottom colour, measured on
## a small downscaled copy (cheap, ~1ms) and cached per texture for the whole session.
func _bg_art_info(tex: Texture2D) -> Dictionary:
	var cache_key: Variant = tex.resource_path if tex.resource_path != "" else tex.get_instance_id()
	if _bg_art_info_cache.has(cache_key):
		return _bg_art_info_cache[cache_key]
	var info := {"solid_top": 0, "bottom_color": Color(0, 0, 0, 0), "bottom_opaque": false}
	var img := tex.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img = img.duplicate()
			img.decompress()
		else:
			img = img.duplicate()
		var sw := 160
		var sh := maxi(8, int(round(float(img.get_height()) * float(sw) / float(img.get_width()))))
		img.resize(sw, sh, Image.INTERPOLATE_BILINEAR)
		var row_scale := float(tex.get_height()) / float(sh)
		for y in sh:
			var n := 0
			for x in sw:
				if img.get_pixel(x, y).a > 0.1:
					n += 1
			if n > int(sw * 0.3):
				info["solid_top"] = int(floor(float(y) * row_scale))
				break
		var acc := Color(0, 0, 0, 0)
		var cnt := 0
		for x in sw:
			var c := img.get_pixel(x, sh - 1)
			if c.a > 0.5:
				acc += c
				cnt += 1
		if cnt > int(sw * 0.6):
			acc /= float(cnt)
			acc.a = 1.0
			info["bottom_color"] = acc
			info["bottom_opaque"] = true
	_bg_art_info_cache[cache_key] = info
	return info

var _tn_env_zone: String = ""

# PERF (#3): zone-change texture gate. Waits (without blocking) for the background thread to
# finish loading the next zone's sky/distant/midground art, so crossing a zone boundary never
# forces a synchronous disk load + decode on the main thread. After ZONE_TEXTURE_MAX_WAIT_MS it
# proceeds anyway (finishing the in-flight load) so visuals can never get stuck on the old zone.
const ZONE_TEXTURE_MAX_WAIT_MS := 1500
var _zone_wait_key: String = ""
var _zone_wait_start_ms: int = 0

func _zone_textures_ready(mgr: RefCounted, zone_idx: int, key: String) -> bool:
	if mgr.is_zone_ready(zone_idx):
		_zone_wait_key = ""
		return true
	var now := Time.get_ticks_msec()
	if _zone_wait_key != key:
		_zone_wait_key = key
		_zone_wait_start_ms = now
		return false
	if now - _zone_wait_start_ms >= ZONE_TEXTURE_MAX_WAIT_MS:
		_zone_wait_key = ""
		return true
	return false

const TN_ZONE_BLEND_M := 16.0
const TN_BADGE_TRIGGER_ALPHA := 0.50

var _tn_blend_active: bool = false
var _tn_blend_zone: String = ""
var _tn_blend_cfg: Dictionary = {}
var _tn_blend_start_m: float = 0.0
var _tn_blend_elapsed_s: float = 0.0
var _tn_blend_alpha: float = 0.0
var _tn_blend_badge_shown: bool = false
var _tn_haze_from: Color = Color(0.84, 0.91, 0.96, 0.16)
var _tn_haze_to: Color = Color(0.84, 0.91, 0.96, 0.16)

func _get_or_create_fade_sprite(layer: Node, fade_name: String, ref_spr: Sprite2D) -> Sprite2D:
	if not is_instance_valid(layer) or not is_instance_valid(ref_spr):
		return null
	var f_spr := layer.get_node_or_null(fade_name) as Sprite2D
	if f_spr == null:
		f_spr = Sprite2D.new()
		f_spr.name = fade_name
		f_spr.visible = false
		layer.add_child(f_spr)
		# Place immediately after base sprite so cross-fade draws cleanly on top within same layer
		var base_idx := ref_spr.get_index()
		layer.move_child(f_spr, mini(layer.get_child_count() - 1, base_idx + 1))
	f_spr.centered = ref_spr.centered
	f_spr.flip_h = ref_spr.flip_h
	f_spr.scale = ref_spr.scale
	f_spr.position = ref_spr.position
	if fade_name in ["PlainsFadeSprite", "MidgroundFadeSprite"]:
		f_spr.material = _get_shared_strip_material()
	return f_spr

func _zone_haze_color(state_id: String, zone_id: String) -> Color:
	match state_id:
		"tamil_nadu":
			match zone_id:
				"kanyakumari_coast": return Color(0.84, 0.92, 0.98, 0.16)
				"tirunelveli_countryside": return Color(0.95, 0.90, 0.78, 0.15)
				"madurai_heritage": return Color(0.98, 0.87, 0.68, 0.18)
				"trichy_heritage", "central_northern_plains": return Color(0.76, 0.84, 0.92, 0.22)
				"chennai_city": return Color(0.98, 0.76, 0.58, 0.22)
		"goa":
			match zone_id:
				"north_goa": return Color(0.84, 0.92, 0.97, 0.17)
				"central_goa": return Color(0.92, 0.88, 0.80, 0.19)
				"east_goa": return Color(0.76, 0.88, 0.86, 0.26)
				"south_goa": return Color(0.98, 0.79, 0.60, 0.21)
		"kerala":
			if zone_id in ["valara", "cheeyappara", "neriamangalam"]:
				return Color(0.74, 0.87, 0.88, 0.28)
			elif zone_id in ["pallivasal", "munnar"]:
				return Color(0.72, 0.84, 0.90, 0.30)
			return Color(0.82, 0.90, 0.86, 0.20)
		"rajasthan":
			if zone_id in ["desert_transition", "thar_desert"]:
				return Color(0.98, 0.82, 0.55, 0.25)
			elif zone_id == "jaisalmer":
				return Color(0.98, 0.74, 0.48, 0.26)
			return Color(0.96, 0.86, 0.66, 0.18)
		"gujarat":
			if zone_id == "kutch_approach":
				return Color(0.78, 0.86, 0.92, 0.24)
			elif zone_id == "rann_of_kutch":
				return Color(0.98, 0.84, 0.64, 0.21)
			return Color(0.95, 0.88, 0.72, 0.17)
		"telangana":
			if zone_id in ["golconda_heritage", "golconda_destination"]:
				return Color(0.98, 0.76, 0.54, 0.24)
			return Color(0.92, 0.84, 0.74, 0.18)
	return Color(0.86, 0.90, 0.95, 0.16)

func _reset_tn_zone_blend() -> void:
	_tn_blend_active = false
	_tn_blend_zone = ""
	_tn_blend_cfg = {}
	_tn_blend_start_m = 0.0
	_tn_blend_elapsed_s = 0.0
	_tn_blend_alpha = 0.0
	_tn_blend_badge_shown = false
	if not is_instance_valid(parallax_bg):
		return
	for pair in [
		["SkyLayer", "SkyFadeSprite"],
		["CloudsLayer", "CloudsFadeSprite"],
		["PlainsLayer", "PlainsFadeSprite"],
		["MidgroundLayer", "MidgroundFadeSprite"]
	]:
		var layer := parallax_bg.get_node_or_null(pair[0])
		if is_instance_valid(layer):
			var fs := layer.get_node_or_null(pair[1]) as Sprite2D
			if is_instance_valid(fs):
				fs.visible = false
				fs.modulate.a = 0.0
	if is_instance_valid(parallax_plains_sprite):
		parallax_plains_sprite.modulate.a = 1.0
	var mid_reset_tn := parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
	if is_instance_valid(mid_reset_tn):
		mid_reset_tn.modulate.a = 1.0
	for lpair in [
		["SkyFadeLayer", "SkyFadeLayerSprite"],
		["CloudsFadeLayer", "CloudsFadeLayerSprite"],
		["PlainsFadeLayer", "PlainsFadeLayerSprite"],
		["MidgroundFadeLayer", "MidgroundFadeLayerSprite"]
	]:
		var fl := parallax_bg.get_node_or_null(lpair[0]) as ParallaxLayer
		if is_instance_valid(fl):
			fl.visible = false
			var fs2 := fl.get_node_or_null(lpair[1]) as Sprite2D
			if is_instance_valid(fs2):
				fs2.visible = false
				fs2.modulate.a = 0.0

func _begin_tn_zone_crossfade(cfg: Dictionary, tn_dist_m: float) -> void:
	_tn_blend_active = true
	_tn_blend_zone = cfg["id"]
	_tn_blend_cfg = cfg
	var min_m := float(cfg.get("min_m", tn_dist_m))
	_tn_blend_start_m = clampf(min_m, tn_dist_m - 6.0, tn_dist_m)
	_tn_blend_elapsed_s = 0.0
	_tn_blend_alpha = 0.0
	_tn_blend_badge_shown = false
	_tn_haze_from = _horizon_haze_col
	_tn_haze_to = _zone_haze_color("tamil_nadu", _tn_blend_zone)

	var sky_tex: Texture2D = _tn_loc_mgr.get_texture(cfg["sky"])
	var cloud_tex: Texture2D = _tn_loc_mgr.get_texture(cfg.get("clouds", ""))
	var dist_tex: Texture2D = _tn_loc_mgr.get_texture(cfg["dist"])
	var mid_tex: Texture2D = _tn_loc_mgr.get_texture(cfg["mid"])

	# Pre-warm downscaled skirt art info once before blending begins
	for tex: Texture2D in [dist_tex, mid_tex]:
		if tex:
			_bg_art_info(tex)

	var sky_layer := parallax_bg.get_node_or_null("SkyLayer") as ParallaxLayer
	if is_instance_valid(sky_layer) and is_instance_valid(parallax_sky_sprite) and sky_tex and parallax_sky_sprite.texture != sky_tex:
		var sw := float(sky_tex.get_width())
		var sh := float(sky_tex.get_height())
		var base_sw := float(parallax_sky_sprite.texture.get_width()) if parallax_sky_sprite.texture else sw
		var sf: Sprite2D
		if absf(sw - base_sw) <= 2.0:
			sf = _get_or_create_fade_sprite(sky_layer, "SkyFadeSprite", parallax_sky_sprite)
		else:
			sf = _get_or_create_fade_layer("SkyFadeLayer", "SkyFadeLayerSprite", sky_layer, parallax_sky_sprite, sw)
		if sf:
			var sky_w_sf := maxf(sw, 1920.0)
			sf.texture = sky_tex
			sf.scale = Vector2(sky_w_sf / maxf(1.0, sw), 1.0)
			sf.position = Vector2(sky_w_sf * 0.5, sh * 0.5)
			sf.visible = true
			sf.modulate = Color(parallax_sky_sprite.modulate.r, parallax_sky_sprite.modulate.g, parallax_sky_sprite.modulate.b, 0.0)

	var cloud_layer := parallax_bg.get_node_or_null("CloudsLayer") as ParallaxLayer
	var cloud_base := cloud_layer.get_node_or_null("CloudsSprite") as Sprite2D if is_instance_valid(cloud_layer) else null
	if is_instance_valid(cloud_layer) and is_instance_valid(cloud_base) and cloud_tex and cloud_base.texture != cloud_tex:
		var cw := float(cloud_tex.get_width())
		var ch := float(cloud_tex.get_height())
		var base_cw := float(cloud_base.texture.get_width()) if cloud_base.texture else cw
		var cf: Sprite2D
		if absf(cw - base_cw) <= 2.0:
			cf = _get_or_create_fade_sprite(cloud_layer, "CloudsFadeSprite", cloud_base)
		else:
			cf = _get_or_create_fade_layer("CloudsFadeLayer", "CloudsFadeLayerSprite", cloud_layer, cloud_base, cw)
		if cf:
			cf.texture = cloud_tex
			cf.scale = Vector2.ONE
			cf.position = Vector2(cw * 0.5, 36.0 + ch * 0.5)
			cf.visible = true
			cf.modulate = Color(cloud_base.modulate.r, cloud_base.modulate.g, cloud_base.modulate.b, 0.0)

	var plains_layer := parallax_bg.get_node_or_null("PlainsLayer") as ParallaxLayer
	if is_instance_valid(plains_layer) and is_instance_valid(parallax_plains_sprite) and dist_tex and parallax_plains_sprite.texture != dist_tex:
		var dw := float(dist_tex.get_width())
		var base_dw := float(parallax_plains_sprite.texture.get_width()) if parallax_plains_sprite.texture else dw
		var pf: Sprite2D
		if absf(dw - base_dw) <= 2.0:
			pf = _get_or_create_fade_sprite(plains_layer, "PlainsFadeSprite", parallax_plains_sprite)
		else:
			pf = _get_or_create_fade_layer("PlainsFadeLayer", "PlainsFadeLayerSprite", plains_layer, parallax_plains_sprite, dw)
		if pf:
			pf.texture = dist_tex
			pf.scale = Vector2.ONE
			pf.position = Vector2(dw * 0.5, parallax_plains_sprite.position.y)
			pf.visible = true
			pf.modulate = Color(parallax_plains_sprite.modulate.r, parallax_plains_sprite.modulate.g, parallax_plains_sprite.modulate.b, 0.0)

	var mid_layer := parallax_bg.get_node_or_null("MidgroundLayer") as ParallaxLayer
	var mid_base := mid_layer.get_node_or_null("MidgroundSprite") as Sprite2D if is_instance_valid(mid_layer) else null
	if is_instance_valid(mid_layer) and is_instance_valid(mid_base) and mid_tex and mid_base.texture != mid_tex:
		var mw := float(mid_tex.get_width())
		var base_mw := float(mid_base.texture.get_width()) if mid_base.texture else mw
		var mf: Sprite2D
		if absf(mw - base_mw) <= 2.0:
			mf = _get_or_create_fade_sprite(mid_layer, "MidgroundFadeSprite", mid_base)
		else:
			mf = _get_or_create_fade_layer("MidgroundFadeLayer", "MidgroundFadeLayerSprite", mid_layer, mid_base, mw)
		if mf:
			mf.texture = mid_tex
			mf.scale = Vector2.ONE
			mf.position = Vector2(mw * 0.5, mid_base.position.y)
			mf.visible = true
			mf.modulate = Color(mid_base.modulate.r, mid_base.modulate.g, mid_base.modulate.b, 0.0)

func _apply_tn_blend_modulates() -> void:
	if not _tn_blend_active or not is_instance_valid(parallax_bg):
		return
	var u := clampf(_tn_blend_alpha, 0.0, 1.0)
	var sky_a := smoothstep(0.0, 0.85, u)
	var dist_a := smoothstep(0.08, 0.92, u)
	var mid_a := smoothstep(0.18, 1.0, u)
	var sky_layer := parallax_bg.get_node_or_null("SkyLayer")
	if is_instance_valid(sky_layer) and is_instance_valid(parallax_sky_sprite):
		var bm := parallax_sky_sprite.modulate
		var sf := sky_layer.get_node_or_null("SkyFadeSprite") as Sprite2D
		if is_instance_valid(sf) and sf.visible:
			sf.modulate = Color(bm.r, bm.g, bm.b, sky_a)
		var sf2 := parallax_bg.get_node_or_null("SkyFadeLayer/SkyFadeLayerSprite") as Sprite2D
		if is_instance_valid(sf2) and sf2.visible:
			sf2.modulate = Color(bm.r, bm.g, bm.b, sky_a)
	var cloud_layer := parallax_bg.get_node_or_null("CloudsLayer")
	if is_instance_valid(cloud_layer):
		var cb := cloud_layer.get_node_or_null("CloudsSprite") as Sprite2D
		if is_instance_valid(cb):
			var cm := cb.modulate
			var cf := cloud_layer.get_node_or_null("CloudsFadeSprite") as Sprite2D
			if is_instance_valid(cf) and cf.visible:
				cf.modulate = Color(cm.r, cm.g, cm.b, sky_a * 0.96)
			var cf2 := parallax_bg.get_node_or_null("CloudsFadeLayer/CloudsFadeLayerSprite") as Sprite2D
			if is_instance_valid(cf2) and cf2.visible:
				cf2.modulate = Color(cm.r, cm.g, cm.b, sky_a * 0.96)
	var plains_layer := parallax_bg.get_node_or_null("PlainsLayer")
	if is_instance_valid(plains_layer) and is_instance_valid(parallax_plains_sprite):
		var pm := parallax_plains_sprite.modulate
		var pf := plains_layer.get_node_or_null("PlainsFadeSprite") as Sprite2D
		var pf2 := parallax_bg.get_node_or_null("PlainsFadeLayer/PlainsFadeLayerSprite") as Sprite2D
		var has_pf := (is_instance_valid(pf) and pf.visible) or (is_instance_valid(pf2) and pf2.visible)
		if has_pf:
			# Crossfade old -> 0 quickly enough so new buildings never ghost over ocean water
			parallax_plains_sprite.modulate = Color(pm.r, pm.g, pm.b, lerpf(1.0, 0.0, smoothstep(0.0, 0.72, dist_a)))
		if is_instance_valid(pf) and pf.visible:
			pf.modulate = Color(pm.r, pm.g, pm.b, smoothstep(0.14, 0.92, dist_a))
		if is_instance_valid(pf2) and pf2.visible:
			pf2.modulate = Color(pm.r, pm.g, pm.b, smoothstep(0.14, 0.92, dist_a))
	var mid_layer := parallax_bg.get_node_or_null("MidgroundLayer")
	if is_instance_valid(mid_layer):
		var mb := mid_layer.get_node_or_null("MidgroundSprite") as Sprite2D
		if is_instance_valid(mb):
			var mm := mb.modulate
			var mf := mid_layer.get_node_or_null("MidgroundFadeSprite") as Sprite2D
			var mf2 := parallax_bg.get_node_or_null("MidgroundFadeLayer/MidgroundFadeLayerSprite") as Sprite2D
			var target_mid_empty: bool = (str(_tn_blend_cfg.get("mid", "")) == "")
			var has_mf := (is_instance_valid(mf) and mf.visible) or (is_instance_valid(mf2) and mf2.visible)
			if has_mf or target_mid_empty:
				mb.modulate = Color(mm.r, mm.g, mm.b, lerpf(1.0, 0.0, smoothstep(0.0, 0.72, mid_a)))
			if is_instance_valid(mf) and mf.visible:
				mf.modulate = Color(mm.r, mm.g, mm.b, smoothstep(0.14, 0.92, mid_a))
			if is_instance_valid(mf2) and mf2.visible:
				mf2.modulate = Color(mm.r, mm.g, mm.b, smoothstep(0.14, 0.92, mid_a))
	var veil_boost := sin(u * PI) * 0.14
	_horizon_haze_col = _tn_haze_from.lerp(_tn_haze_to, sky_a)
	_horizon_haze_col.a = clampf(_horizon_haze_col.a + veil_boost, 0.0, 0.42)
	if is_instance_valid(_horizon_haze_rect):
		_horizon_haze_rect.modulate = _horizon_haze_col

func _commit_tn_zone_crossfade() -> void:
	if not _tn_blend_active:
		return
	var cfg := _tn_blend_cfg
	var zone: String = cfg.get("id", "")
	if zone == "":
		_reset_tn_zone_blend()
		return
	_tn_env_zone = zone

	if not _tn_blend_badge_shown:
		_announce_tn_zone_hud(cfg)
		_tn_blend_badge_shown = true

	var sky_tex: Texture2D = _tn_loc_mgr.get_texture(cfg.get("sky", ""))
	if is_instance_valid(parallax_sky_sprite) and sky_tex:
		parallax_sky_sprite.texture = sky_tex
		var sw := float(sky_tex.get_width())
		var sh := float(sky_tex.get_height())
		parallax_sky_sprite.scale = Vector2.ONE
		parallax_sky_sprite.position = Vector2(sw * 0.5, sh * 0.5)
		var sky_layer := parallax_bg.get_node_or_null("SkyLayer") as ParallaxLayer
		if is_instance_valid(sky_layer):
			sky_layer.motion_mirroring = Vector2(sw, 0)

	var cloud_tex: Texture2D = _tn_loc_mgr.get_texture(cfg.get("clouds", ""))
	var cloud_layer := parallax_bg.get_node_or_null("CloudsLayer") as ParallaxLayer
	var cloud_base := cloud_layer.get_node_or_null("CloudsSprite") as Sprite2D if is_instance_valid(cloud_layer) else null
	if is_instance_valid(cloud_base) and cloud_tex:
		cloud_base.texture = cloud_tex
		var cw := float(cloud_tex.get_width())
		var ch := float(cloud_tex.get_height())
		cloud_base.scale = Vector2.ONE
		cloud_base.position = Vector2(cw * 0.5, 36.0 + ch * 0.5)
		cloud_layer.motion_mirroring = Vector2(cw, 0)

	var dist_tex: Texture2D = _tn_loc_mgr.get_texture(cfg.get("dist", ""))
	if is_instance_valid(parallax_plains_sprite) and dist_tex:
		parallax_plains_sprite.texture = dist_tex
		var dw := float(dist_tex.get_width())
		var dh := float(dist_tex.get_height())
		parallax_plains_sprite.scale = Vector2.ONE
		parallax_plains_sprite.position = Vector2(dw * 0.5, 595.0 - dh * 0.5)
		var plains_layer := parallax_bg.get_node_or_null("PlainsLayer") as ParallaxLayer
		if is_instance_valid(plains_layer):
			plains_layer.motion_mirroring = Vector2(dw, 0)

	var mid_path: String = cfg.get("mid", "")
	_setup_midground_layer(mid_path)
	_ensure_distant_ridge_layer("tamil_nadu", zone)

	if is_instance_valid(parallax_plains_sprite):
		parallax_plains_sprite.modulate.a = 1.0
	var mid_base_tn := parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
	if is_instance_valid(mid_base_tn):
		mid_base_tn.modulate.a = 1.0

	_reset_tn_zone_blend()

func _announce_tn_zone_hud(cfg: Dictionary) -> void:
	var zone: String = cfg.get("id", "")
	if is_instance_valid(hud) and zone != "":
		if hud.has_method("set_section_badge"):
			hud.set_section_badge(cfg["badge"])
		if not _tn_announced_zones.has(zone):
			_tn_announced_zones[zone] = true
			if hud.has_method("show_announcement_toast"):
				hud.show_announcement_toast(cfg["title"], cfg["sub"])

func _update_tamil_nadu_environment_zones(delta: float = 0.016) -> void:
	if current_state != ModeState.PLAYING or active_route == null or active_route.state_id != "tamil_nadu" or not is_instance_valid(parallax_bg):
		return

	var tn_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
	var zone_idx := _tn_loc_mgr.get_zone_index(tn_dist_m)
	var cfg := _tn_loc_mgr.get_zone_config(zone_idx)
	var zone: String = cfg["id"]

	# If player jumped across multiple zones at once while blending, commit the active blend first
	if _tn_blend_active and zone != _tn_blend_zone:
		_commit_tn_zone_crossfade()

	if not _tn_blend_active:
		if zone == _tn_env_zone:
			return
		# PERF (#3): wait non-blockingly for background thread preloaded textures before blending
		if not _zone_textures_ready(_tn_loc_mgr, zone_idx, "tamil_nadu:" + zone):
			return
		_begin_tn_zone_crossfade(cfg, tn_dist_m)
		if tn_dist_m - float(cfg.get("min_m", tn_dist_m)) > 65.0:
			_commit_tn_zone_crossfade()
			return

	if _tn_blend_active:
		_tn_blend_elapsed_s += delta
		var dist_u := clampf((tn_dist_m - _tn_blend_start_m) / TN_ZONE_BLEND_M, 0.0, 1.0)
		var time_u := clampf(_tn_blend_elapsed_s / 3.0, 0.0, 1.0)
		var u := maxf(dist_u, time_u)
		_tn_blend_alpha = smoothstep(0.0, 1.0, u)
		if _tn_blend_alpha >= TN_BADGE_TRIGGER_ALPHA and not _tn_blend_badge_shown:
			_tn_blend_badge_shown = true
			_announce_tn_zone_hud(_tn_blend_cfg)
		if u >= 1.0:
			_commit_tn_zone_crossfade()

const MULTI_ZONE_BLEND_M := 16.0
const MULTI_BADGE_TRIGGER_ALPHA := 0.50

var _multi_blend_active: bool = false
var _multi_blend_state: String = ""
var _multi_blend_zone: String = ""
var _multi_blend_cfg: Dictionary = {}
var _multi_blend_start_m: float = 0.0
var _multi_blend_elapsed_s: float = 0.0
var _multi_blend_alpha: float = 0.0
var _multi_blend_badge_shown: bool = false
var _multi_blend_shoulder_from: Color = Color.WHITE
var _multi_blend_shoulder_to: Color = Color.WHITE
var _multi_blend_has_shoulder: bool = false
var _multi_haze_from: Color = Color(0.84, 0.90, 0.95, 0.18)
var _multi_haze_to: Color = Color(0.84, 0.90, 0.95, 0.18)

func _get_state_env_zone(state_id: String) -> String:
	match state_id:
		"goa": return _goa_env_zone
		"kerala": return _kerala_env_zone
		"rajasthan": return _rj_env_zone
		"gujarat": return _gujarat_env_zone
		"telangana": return _tg_env_zone
		_: return ""

func _set_state_env_zone(state_id: String, zone_id: String) -> void:
	match state_id:
		"goa": _goa_env_zone = zone_id
		"kerala": _kerala_env_zone = zone_id
		"rajasthan": _rj_env_zone = zone_id
		"gujarat": _gujarat_env_zone = zone_id
		"telangana": _tg_env_zone = zone_id

func _get_state_announced_dict(state_id: String) -> Dictionary:
	match state_id:
		"goa": return _goa_announced_zones
		"kerala": return _kerala_announced_zones
		"rajasthan": return _rj_announced_zones
		"gujarat": return _gujarat_announced_zones
		"telangana": return _tg_announced_zones
		_: return {}

func _ensure_horizon_haze_layer(state_id: String) -> void:
	if not is_instance_valid(parallax_bg):
		return
	match state_id:
		"kerala": _horizon_haze_col = _zone_haze_color("kerala", _kerala_env_zone if _kerala_env_zone != "" else "kochi")
		"goa": _horizon_haze_col = _zone_haze_color("goa", _goa_env_zone if _goa_env_zone != "" else "north_goa")
		"rajasthan": _horizon_haze_col = _zone_haze_color("rajasthan", _rj_env_zone if _rj_env_zone != "" else "jaipur")
		"gujarat": _horizon_haze_col = _zone_haze_color("gujarat", _gujarat_env_zone if _gujarat_env_zone != "" else "ahmedabad")
		"telangana": _horizon_haze_col = _zone_haze_color("telangana", _tg_env_zone if _tg_env_zone != "" else "old_hyderabad")
		"tamil_nadu": _horizon_haze_col = _zone_haze_color("tamil_nadu", _tn_env_zone if _tn_env_zone != "" else "kanyakumari_coast")
		_: _horizon_haze_col = Color(0.86, 0.90, 0.95, 0.14)

	if not is_instance_valid(_horizon_haze_layer):
		_horizon_haze_layer = ParallaxLayer.new()
		_horizon_haze_layer.name = "HorizonHazeLayer"
		_horizon_haze_layer.motion_scale = Vector2.ZERO
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.0),
			Color(1.0, 1.0, 1.0, 0.85),
			Color(1.0, 1.0, 1.0, 1.0),
			Color(1.0, 1.0, 1.0, 0.0),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.48, 0.72, 1.0])
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.width = 4
		gtex.height = 128
		gtex.fill_from = Vector2(0.5, 0.0)
		gtex.fill_to = Vector2(0.5, 1.0)
		_horizon_haze_rect = TextureRect.new()
		_horizon_haze_rect.name = "HorizonHazeRect"
		_horizon_haze_rect.texture = gtex
		_horizon_haze_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_horizon_haze_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_horizon_haze_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_horizon_haze_layer.add_child(_horizon_haze_rect)
		parallax_bg.add_child(_horizon_haze_layer)

	if is_instance_valid(_horizon_haze_rect):
		_horizon_haze_rect.visible = false
		_horizon_haze_rect.modulate = _horizon_haze_col
	var mid_layer := parallax_bg.get_node_or_null("MidgroundLayer")
	if is_instance_valid(mid_layer):
		parallax_bg.move_child(_horizon_haze_layer, maxi(0, mid_layer.get_index()))

func _get_or_create_fade_layer(layer_name: String, spr_name: String, base_layer: ParallaxLayer, ref_spr: Sprite2D, tex_w: float) -> Sprite2D:
	if not is_instance_valid(parallax_bg) or not is_instance_valid(base_layer) or not is_instance_valid(ref_spr):
		return null
	var fl := parallax_bg.get_node_or_null(layer_name) as ParallaxLayer
	if fl == null:
		fl = ParallaxLayer.new()
		fl.name = layer_name
		parallax_bg.add_child(fl)
	fl.motion_scale = base_layer.motion_scale
	fl.motion_mirroring = Vector2(tex_w, 0.0)
	fl.visible = true
	parallax_bg.move_child(fl, mini(parallax_bg.get_child_count() - 1, base_layer.get_index() + 1))
	var fs := fl.get_node_or_null(spr_name) as Sprite2D
	if fs == null:
		fs = Sprite2D.new()
		fs.name = spr_name
		fl.add_child(fs)
	fs.centered = ref_spr.centered
	fs.flip_h = ref_spr.flip_h
	fs.scale = Vector2.ONE
	fs.visible = true
	if spr_name in ["PlainsFadeLayerSprite", "MidgroundFadeLayerSprite"]:
		fs.material = _get_shared_strip_material()
	return fs

func _reset_multi_zone_blend() -> void:
	_multi_blend_active = false
	_multi_blend_state = ""
	_multi_blend_zone = ""
	_multi_blend_cfg = {}
	_multi_blend_start_m = 0.0
	_multi_blend_elapsed_s = 0.0
	_multi_blend_alpha = 0.0
	_multi_blend_badge_shown = false
	_multi_blend_has_shoulder = false
	if not is_instance_valid(parallax_bg):
		return
	for pair in [
		["SkyLayer", "SkyFadeSprite"],
		["CloudsLayer", "CloudsFadeSprite"],
		["PlainsLayer", "PlainsFadeSprite"],
		["MidgroundLayer", "MidgroundFadeSprite"]
	]:
		var l := parallax_bg.get_node_or_null(pair[0])
		if is_instance_valid(l):
			var fs := l.get_node_or_null(pair[1]) as Sprite2D
			if is_instance_valid(fs):
				fs.visible = false
				fs.modulate.a = 0.0
	if is_instance_valid(parallax_plains_sprite):
		parallax_plains_sprite.modulate.a = 1.0
	var mid_reset_tn := parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
	if is_instance_valid(mid_reset_tn):
		mid_reset_tn.modulate.a = 1.0
	for lpair in [
		["SkyFadeLayer", "SkyFadeLayerSprite"],
		["PlainsFadeLayer", "PlainsFadeLayerSprite"],
		["MidgroundFadeLayer", "MidgroundFadeLayerSprite"]
	]:
		var fl := parallax_bg.get_node_or_null(lpair[0]) as ParallaxLayer
		if is_instance_valid(fl):
			fl.visible = false
			var fs2 := fl.get_node_or_null(lpair[1]) as Sprite2D
			if is_instance_valid(fs2):
				fs2.visible = false
				fs2.modulate.a = 0.0

func _announce_state_zone_hud(state_id: String, cfg: Dictionary) -> void:
	var zone: String = cfg.get("id", "")
	if not is_instance_valid(hud) or zone == "":
		return
	if hud.has_method("set_section_badge"):
		hud.set_section_badge(str(cfg.get("badge", "")))
	var announced := _get_state_announced_dict(state_id)
	if not announced.has(zone):
		announced[zone] = true
		if hud.has_method("show_announcement_toast"):
			hud.show_announcement_toast(str(cfg.get("title", "")), str(cfg.get("sub", "")))

func _begin_multi_zone_crossfade(state_id: String, mgr: RefCounted, cfg: Dictionary, dist_m: float) -> void:
	_multi_blend_active = true
	_multi_blend_state = state_id
	_multi_blend_zone = str(cfg.get("id", ""))
	_multi_blend_cfg = cfg
	_multi_blend_start_m = clampf(float(cfg.get("min_m", dist_m)), dist_m - 6.0, dist_m)
	_multi_blend_elapsed_s = 0.0
	_multi_blend_alpha = 0.0
	_multi_blend_badge_shown = false

	_multi_blend_has_shoulder = cfg.has("shoulder") and is_instance_valid(active_terrain) and ("shoulder_color" in active_terrain)
	if _multi_blend_has_shoulder:
		_multi_blend_shoulder_from = active_terrain.shoulder_color
		_multi_blend_shoulder_to = cfg["shoulder"]
	_multi_haze_from = _horizon_haze_col
	_multi_haze_to = _zone_haze_color(state_id, _multi_blend_zone)

	var sky_tex: Texture2D = mgr.call("get_texture", str(cfg.get("sky", "")))
	var dist_tex: Texture2D = mgr.call("get_texture", str(cfg.get("dist", "")))
	var mid_tex: Texture2D = mgr.call("get_texture", str(cfg.get("mid", "")))
	for tex: Texture2D in [dist_tex, mid_tex]:
		if tex:
			_bg_art_info(tex)

	var sky_layer := parallax_bg.get_node_or_null("SkyLayer") as ParallaxLayer
	if is_instance_valid(sky_layer) and is_instance_valid(parallax_sky_sprite) and sky_tex and parallax_sky_sprite.texture != sky_tex:
		var sw := float(sky_tex.get_width())
		var sh := float(sky_tex.get_height())
		var base_sw := float(parallax_sky_sprite.texture.get_width()) if parallax_sky_sprite.texture else sw
		var sf: Sprite2D
		if absf(sw - base_sw) <= 2.0:
			sf = _get_or_create_fade_sprite(sky_layer, "SkyFadeSprite", parallax_sky_sprite)
		else:
			sf = _get_or_create_fade_layer("SkyFadeLayer", "SkyFadeLayerSprite", sky_layer, parallax_sky_sprite, sw)
		if sf:
			var sky_w_sf := maxf(sw, 1920.0)
			sf.texture = sky_tex
			sf.scale = Vector2(sky_w_sf / maxf(1.0, sw), 1.0)
			sf.position = Vector2(sky_w_sf * 0.5, sh * 0.5)
			sf.visible = true
			sf.modulate = Color(parallax_sky_sprite.modulate.r, parallax_sky_sprite.modulate.g, parallax_sky_sprite.modulate.b, 0.0)

	var plains_layer := parallax_bg.get_node_or_null("PlainsLayer") as ParallaxLayer
	if is_instance_valid(plains_layer) and is_instance_valid(parallax_plains_sprite) and dist_tex and parallax_plains_sprite.texture != dist_tex:
		var dw := float(dist_tex.get_width())
		var base_dw := float(parallax_plains_sprite.texture.get_width()) if parallax_plains_sprite.texture else dw
		var pf: Sprite2D
		if absf(dw - base_dw) <= 2.0:
			pf = _get_or_create_fade_sprite(plains_layer, "PlainsFadeSprite", parallax_plains_sprite)
		else:
			pf = _get_or_create_fade_layer("PlainsFadeLayer", "PlainsFadeLayerSprite", plains_layer, parallax_plains_sprite, dw)
		if pf:
			pf.texture = dist_tex
			pf.scale = Vector2.ONE
			pf.position = Vector2(dw * 0.5, parallax_plains_sprite.position.y)
			pf.visible = true
			pf.modulate = Color(parallax_plains_sprite.modulate.r, parallax_plains_sprite.modulate.g, parallax_plains_sprite.modulate.b, 0.0)

	var mid_layer := parallax_bg.get_node_or_null("MidgroundLayer") as ParallaxLayer
	var mid_base := mid_layer.get_node_or_null("MidgroundSprite") as Sprite2D if is_instance_valid(mid_layer) else null
	if is_instance_valid(mid_layer) and is_instance_valid(mid_base) and mid_tex and mid_base.texture != mid_tex:
		var mw := float(mid_tex.get_width())
		var base_mw := float(mid_base.texture.get_width()) if mid_base.texture else mw
		var mf: Sprite2D
		if absf(mw - base_mw) <= 2.0:
			mf = _get_or_create_fade_sprite(mid_layer, "MidgroundFadeSprite", mid_base)
		else:
			mf = _get_or_create_fade_layer("MidgroundFadeLayer", "MidgroundFadeLayerSprite", mid_layer, mid_base, mw)
		if mf:
			mf.texture = mid_tex
			mf.scale = Vector2.ONE
			mf.position = Vector2(mw * 0.5, mid_base.position.y)
			mf.visible = true
			mf.modulate = Color(mid_base.modulate.r, mid_base.modulate.g, mid_base.modulate.b, 0.0)

func _apply_multi_blend_modulates() -> void:
	if not _multi_blend_active or not is_instance_valid(parallax_bg):
		return
	var u := clampf(_multi_blend_alpha, 0.0, 1.0)
	var sky_a := smoothstep(0.0, 0.85, u)
	var dist_a := smoothstep(0.08, 0.92, u)
	var mid_a := smoothstep(0.18, 1.0, u)
	var sky_layer := parallax_bg.get_node_or_null("SkyLayer")
	if is_instance_valid(sky_layer) and is_instance_valid(parallax_sky_sprite):
		var bm := parallax_sky_sprite.modulate
		var sf := sky_layer.get_node_or_null("SkyFadeSprite") as Sprite2D
		if is_instance_valid(sf) and sf.visible:
			sf.modulate = Color(bm.r, bm.g, bm.b, sky_a)
		var sf2 := parallax_bg.get_node_or_null("SkyFadeLayer/SkyFadeLayerSprite") as Sprite2D
		if is_instance_valid(sf2) and sf2.visible:
			sf2.modulate = Color(bm.r, bm.g, bm.b, sky_a)
	var plains_layer := parallax_bg.get_node_or_null("PlainsLayer")
	if is_instance_valid(plains_layer) and is_instance_valid(parallax_plains_sprite):
		var pm := parallax_plains_sprite.modulate
		var pf := plains_layer.get_node_or_null("PlainsFadeSprite") as Sprite2D
		var pf2 := parallax_bg.get_node_or_null("PlainsFadeLayer/PlainsFadeLayerSprite") as Sprite2D
		var has_pf := (is_instance_valid(pf) and pf.visible) or (is_instance_valid(pf2) and pf2.visible)
		if has_pf:
			# Crossfade old -> 0 smoothly without leaving ghost buildings in sky/water
			parallax_plains_sprite.modulate = Color(pm.r, pm.g, pm.b, lerpf(1.0, 0.0, smoothstep(0.0, 0.72, dist_a)))
		if is_instance_valid(pf) and pf.visible:
			pf.modulate = Color(pm.r, pm.g, pm.b, smoothstep(0.14, 0.92, dist_a))
		if is_instance_valid(pf2) and pf2.visible:
			pf2.modulate = Color(pm.r, pm.g, pm.b, smoothstep(0.14, 0.92, dist_a))
	var mid_layer := parallax_bg.get_node_or_null("MidgroundLayer")
	if is_instance_valid(mid_layer):
		var mb := mid_layer.get_node_or_null("MidgroundSprite") as Sprite2D
		if is_instance_valid(mb):
			var mm := mb.modulate
			var mf := mid_layer.get_node_or_null("MidgroundFadeSprite") as Sprite2D
			var mf2 := parallax_bg.get_node_or_null("MidgroundFadeLayer/MidgroundFadeLayerSprite") as Sprite2D
			var target_mid_empty: bool = (str(_multi_blend_cfg.get("mid", "")) == "")
			var has_mf := (is_instance_valid(mf) and mf.visible) or (is_instance_valid(mf2) and mf2.visible)
			if has_mf or target_mid_empty:
				mb.modulate = Color(mm.r, mm.g, mm.b, lerpf(1.0, 0.0, smoothstep(0.0, 0.72, mid_a)))
			if is_instance_valid(mf) and mf.visible:
				mf.modulate = Color(mm.r, mm.g, mm.b, smoothstep(0.14, 0.92, mid_a))
			if is_instance_valid(mf2) and mf2.visible:
				mf2.modulate = Color(mm.r, mm.g, mm.b, smoothstep(0.14, 0.92, mid_a))
	if _multi_blend_has_shoulder and is_instance_valid(active_terrain):
		active_terrain.shoulder_color = _multi_blend_shoulder_from.lerp(_multi_blend_shoulder_to, dist_a)
	var veil_boost := sin(u * PI) * 0.14
	_horizon_haze_col = _multi_haze_from.lerp(_multi_haze_to, sky_a)
	_horizon_haze_col.a = clampf(_horizon_haze_col.a + veil_boost, 0.0, 0.42)
	if is_instance_valid(_horizon_haze_rect):
		_horizon_haze_rect.modulate = _horizon_haze_col

func _commit_multi_zone_crossfade() -> void:
	if not _multi_blend_active:
		return
	var state_id := _multi_blend_state
	var mgr := _get_active_location_manager(state_id)
	var cfg := _multi_blend_cfg
	var zone: String = str(cfg.get("id", ""))
	if mgr == null or zone == "":
		_reset_multi_zone_blend()
		return
	_set_state_env_zone(state_id, zone)

	if not _multi_blend_badge_shown:
		_announce_state_zone_hud(state_id, cfg)
		_multi_blend_badge_shown = true

	var sky_tex: Texture2D = mgr.call("get_texture", str(cfg.get("sky", "")))
	if is_instance_valid(parallax_sky_sprite) and sky_tex:
		parallax_sky_sprite.texture = sky_tex
		var sw := float(sky_tex.get_width())
		var sh := float(sky_tex.get_height())
		var sky_w := maxf(sw, 1920.0)
		parallax_sky_sprite.scale = Vector2(sky_w / maxf(1.0, sw), 1.0)
		parallax_sky_sprite.position = Vector2(sky_w * 0.5, sh * 0.5)
		parallax_sky_sprite.modulate.a = 1.0
		var sky_layer := parallax_bg.get_node_or_null("SkyLayer") as ParallaxLayer
		if is_instance_valid(sky_layer):
			sky_layer.motion_mirroring = Vector2(sky_w, 0)

	var dist_tex: Texture2D = mgr.call("get_texture", str(cfg.get("dist", "")))
	if is_instance_valid(parallax_plains_sprite) and dist_tex:
		parallax_plains_sprite.texture = dist_tex
		var dw := float(dist_tex.get_width())
		var dh := float(dist_tex.get_height())
		parallax_plains_sprite.scale = Vector2.ONE
		parallax_plains_sprite.position = Vector2(dw * 0.5, 595.0 - dh * 0.5)
		parallax_plains_sprite.modulate.a = 1.0
		var plains_layer := parallax_bg.get_node_or_null("PlainsLayer") as ParallaxLayer
		if is_instance_valid(plains_layer):
			plains_layer.motion_mirroring = Vector2(dw, 0)

	var mid_path: String = str(cfg.get("mid", ""))
	_setup_midground_layer(mid_path)
	_ensure_distant_ridge_layer(state_id, zone)
	var mid_base_m := parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
	if is_instance_valid(mid_base_m):
		mid_base_m.modulate.a = 1.0

	if _multi_blend_has_shoulder and is_instance_valid(active_terrain):
		active_terrain.shoulder_color = _multi_blend_shoulder_to
		active_terrain.queue_redraw()

	_reset_multi_zone_blend()

func _update_state_environment_zones(delta: float) -> void:
	if current_state != ModeState.PLAYING or active_route == null or not is_instance_valid(parallax_bg):
		return
	var state_id := active_route.state_id
	if state_id == "tamil_nadu":
		return
	var mgr := _get_active_location_manager(state_id)
	if mgr == null or not mgr.has_method("get_zone_index"):
		return

	var dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
	var zone_idx: int = int(mgr.call("get_zone_index", dist_m))
	var cfg: Dictionary = mgr.call("get_zone_config", zone_idx)
	var zone: String = str(cfg.get("id", ""))

	if _multi_blend_active and (_multi_blend_state != state_id or zone != _multi_blend_zone):
		_commit_multi_zone_crossfade()

	if not _multi_blend_active:
		if zone == _get_state_env_zone(state_id):
			return
		if not _zone_textures_ready(mgr, zone_idx, state_id + ":" + zone):
			return
		_begin_multi_zone_crossfade(state_id, mgr, cfg, dist_m)
		# If player jumped/teleported deep into the new zone (>65m past boundary), commit cleanly immediately
		if dist_m - float(cfg.get("min_m", dist_m)) > 65.0:
			_commit_multi_zone_crossfade()
			return

	if _multi_blend_active:
		_multi_blend_elapsed_s += delta
		var dist_u := clampf((dist_m - _multi_blend_start_m) / MULTI_ZONE_BLEND_M, 0.0, 1.0)
		var time_u := clampf(_multi_blend_elapsed_s / 3.0, 0.0, 1.0)
		var u := maxf(dist_u, time_u)
		_multi_blend_alpha = u
		if _multi_blend_alpha >= MULTI_BADGE_TRIGGER_ALPHA and not _multi_blend_badge_shown:
			_multi_blend_badge_shown = true
			_announce_state_zone_hud(state_id, _multi_blend_cfg)
		if u >= 1.0:
			_commit_multi_zone_crossfade()

func _update_clouds_parallax(delta: float) -> void:
	if not is_instance_valid(parallax_bg) or not parallax_bg.visible:
		return
	var cloud_layer := parallax_bg.get_node_or_null("CloudsLayer") as ParallaxLayer
	if is_instance_valid(cloud_layer) and cloud_layer.visible:
		var cw := maxf(1.0, cloud_layer.motion_mirroring.x)
		cloud_layer.motion_offset.x = fmod(cloud_layer.motion_offset.x - delta * 8.0, cw)
	var far_layer := parallax_bg.get_node_or_null("FarCloudsLayer") as ParallaxLayer
	if is_instance_valid(far_layer) and far_layer.visible:
		var fw := maxf(1.0, far_layer.motion_mirroring.x)
		far_layer.motion_offset.x = fmod(far_layer.motion_offset.x - delta * 3.5, fw)

func _setup_clouds_layer(cloud_path: String) -> void:
	if not is_instance_valid(parallax_bg):
		return

	var far_layer: ParallaxLayer = parallax_bg.get_node_or_null("FarCloudsLayer")
	var cloud_layer: ParallaxLayer = parallax_bg.get_node_or_null("CloudsLayer")
	if cloud_path != "" and ResourceLoader.exists(cloud_path):
		var tex: Texture2D = load(cloud_path)
		var w: float = float(tex.get_width())
		var h: float = float(tex.get_height())
		var sky_idx := 0
		var sky_node := parallax_bg.get_node_or_null("SkyLayer")
		if is_instance_valid(sky_node):
			sky_idx = sky_node.get_index()

		# Distant high-altitude atmospheric 2.5D cloud layer (depth parallax behind main clouds)
		if far_layer == null:
			far_layer = ParallaxLayer.new()
			far_layer.name = "FarCloudsLayer"
			var fspr := Sprite2D.new()
			fspr.name = "FarCloudsSprite"
			far_layer.add_child(fspr)
			parallax_bg.add_child(far_layer)
		parallax_bg.move_child(far_layer, sky_idx + 1)
		var cloud_w := maxf(w, 1920.0)
		var cloud_sx := cloud_w / maxf(1.0, w)
		far_layer.motion_scale = Vector2(0.025, 0.0)
		far_layer.motion_mirroring = Vector2(cloud_w, 0.0)
		far_layer.motion_offset = Vector2(-cloud_w * 0.43, 0.0)
		var fspr := far_layer.get_node_or_null("FarCloudsSprite") as Sprite2D
		if is_instance_valid(fspr):
			fspr.texture = tex
			fspr.flip_h = true
			fspr.scale = Vector2(cloud_sx, 0.68)
			var far_y_off := 62.0 if (active_route != null and active_route.state_id == "kerala") else 16.0
			fspr.position = Vector2(cloud_w * 0.5, far_y_off + (h * 0.68) * 0.5)
			fspr.modulate = Color(0.92, 0.96, 1.0, 0.40)
		far_layer.visible = true

		if cloud_layer == null:
			cloud_layer = ParallaxLayer.new()
			cloud_layer.name = "CloudsLayer"
			cloud_layer.motion_scale = Vector2(0.06, 0)
			cloud_layer.motion_mirroring = Vector2(cloud_w, 0)

			var spr := Sprite2D.new()
			spr.name = "CloudsSprite"
			spr.position = Vector2(cloud_w * 0.5, h * 0.5)
			cloud_layer.add_child(spr)
			parallax_bg.add_child(cloud_layer)
		parallax_bg.move_child(cloud_layer, far_layer.get_index() + 1)

		var is_scenic_v3 := (active_route != null and active_route.state_id in ["goa", "kerala", "rajasthan", "gujarat", "telangana", "tamil_nadu"])
		cloud_layer.motion_scale = Vector2(0.055, 0) if is_scenic_v3 else Vector2(0.06, 0)
		cloud_layer.motion_mirroring = Vector2(cloud_w, 0)
		var spr: Sprite2D = cloud_layer.get_node_or_null("CloudsSprite")
		if is_instance_valid(spr):
			spr.texture = tex
			if is_scenic_v3:
				# Position clouds below the 88px TopBar so full cloud tops show cleanly in the sky band
				var cy_off := 78.0 if (active_route != null and active_route.state_id == "kerala") else (26.0 if (active_route != null and active_route.state_id in ["goa", "gujarat", "rajasthan", "tamil_nadu"]) else 56.0)
				var sy := clampf(210.0 / maxf(1.0, h), 0.72, 1.0)
				spr.scale = Vector2(cloud_sx, sy)
				spr.position = Vector2(cloud_w * 0.5, cy_off + (h * sy) * 0.5)
				spr.modulate = Color(1.0, 1.0, 1.0, 0.94)
			else:
				spr.scale = Vector2(cloud_sx, 1.0)
				spr.position = Vector2(cloud_w * 0.5, h * 0.5)
				spr.modulate = Color(1.0, 1.0, 1.0, 0.85)
		cloud_layer.visible = true
	else:
		if is_instance_valid(far_layer):
			far_layer.visible = false
		if is_instance_valid(cloud_layer):
			cloud_layer.visible = false

func _setup_midground_layer(mid_path: String) -> void:
	if not is_instance_valid(parallax_bg):
		return

	var is_scenic_v3 := (active_route != null and active_route.state_id in ["goa", "kerala", "rajasthan", "gujarat", "telangana", "tamil_nadu"])
	var is_kerala := (active_route != null and active_route.state_id == "kerala")
	var is_rajasthan := (active_route != null and active_route.state_id == "rajasthan")
	var is_telangana := (active_route != null and active_route.state_id == "telangana")
	var is_tamil_nadu := (active_route != null and active_route.state_id == "tamil_nadu")
	var mid_layer: ParallaxLayer = parallax_bg.get_node_or_null("MidgroundLayer")
	if mid_path != "" and ResourceLoader.exists(mid_path):
		# PERF: use state-specific preloaded cache; Goa uses _goa_tex_cache to avoid sync load()
		var is_goa := (active_route != null and active_route.state_id == "goa")
		var is_gujarat := (active_route != null and active_route.state_id == "gujarat")
		var tex: Texture2D = _kerala_loc_mgr.get_texture(mid_path) if is_kerala else (_rj_loc_mgr.get_texture(mid_path) if is_rajasthan else (_tg_loc_mgr.get_texture(mid_path) if is_telangana else (_tn_loc_mgr.get_texture(mid_path) if is_tamil_nadu else (_gujarat_loc_mgr.get_texture(mid_path) if is_gujarat else (_goa_loc_mgr.get_texture(mid_path) if is_goa else null)))))
		if tex == null:
			tex = load(mid_path) as Texture2D
		var w: float = float(tex.get_width())
		var h: float = float(tex.get_height())
		if mid_layer == null:
			mid_layer = ParallaxLayer.new()
			mid_layer.name = "MidgroundLayer"
			mid_layer.motion_scale = Vector2(0.25, 0)
			mid_layer.motion_mirroring = Vector2(w, 0)
			var spr := Sprite2D.new()
			spr.name = "MidgroundSprite"
			spr.position = Vector2(w * 0.5, h * 0.5)
			mid_layer.add_child(spr)
			parallax_bg.add_child(mid_layer)

		# Clear any previous Goa cluster sprites when rebuilding
		for c in mid_layer.get_children():
			if c is Sprite2D and c.name != "MidgroundSprite":
				c.queue_free()

		var spr: Sprite2D = mid_layer.get_node_or_null("MidgroundSprite")
		if is_scenic_v3:
			_apply_goa_midground_layout(mid_layer, spr, tex, mid_path)
		else:
			mid_layer.motion_scale = Vector2(0.25, 0)
			mid_layer.motion_mirroring = Vector2(w, 0)
			if is_instance_valid(spr):
				spr.visible = true
				spr.texture = tex
				spr.scale = Vector2.ONE
				spr.modulate = Color(1, 1, 1, 1)
				spr.position = Vector2(w * 0.5, h * 0.5)
		mid_layer.visible = true
	else:
		if is_instance_valid(mid_layer):
			mid_layer.visible = false

func _apply_goa_midground_layout(mid_layer: ParallaxLayer, spr: Sprite2D, tex: Texture2D, _mid_path: String) -> void:
	# Natural 1:1 midground locked vertically to horizon (zero bounce on hills) with clean edge wrap.
	var w: float = float(tex.get_width())
	var h: float = float(tex.get_height())
	mid_layer.motion_scale = Vector2(0.24, 0.0)
	mid_layer.motion_mirroring = Vector2(w, 0)
	if is_instance_valid(spr):
		spr.visible = true
		spr.texture = tex
		spr.material = _get_shared_strip_material()
		spr.scale = Vector2.ONE
		spr.flip_h = false
		spr.modulate = Color(1.0, 1.0, 1.0, 0.98)
		spr.position = Vector2(w * 0.5, 610.0 - h * 0.5)

static func _get_shared_strip_material() -> ShaderMaterial:
	if _shared_strip_mat == null:
		_shared_strip_mat = ShaderMaterial.new()
		_shared_strip_mat.shader = SHADER_SEAMLESS_STRIP
	return _shared_strip_mat

func _get_active_zone_id_for_state(state_id: String) -> String:
	if state_id == "tamil_nadu":
		return _tn_env_zone
	return _get_state_env_zone(state_id)

func _get_sun_quad_texture() -> ImageTexture:
	if is_instance_valid(_shared_sun_quad_tex):
		return _shared_sun_quad_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_shared_sun_quad_tex = ImageTexture.create_from_image(img)
	return _shared_sun_quad_tex

func _ensure_celestial_sun_layer(state_id: String) -> void:
	if not is_instance_valid(parallax_bg):
		return
	var sky_node := parallax_bg.get_node_or_null("SkyLayer")
	var sky_idx := sky_node.get_index() if is_instance_valid(sky_node) else 0
	if not is_instance_valid(_sun_layer):
		_sun_layer = parallax_bg.get_node_or_null("CelestialSunLayer") as ParallaxLayer
	if not is_instance_valid(_sun_layer):
		_sun_layer = ParallaxLayer.new()
		_sun_layer.name = "CelestialSunLayer"
		_sun_layer.motion_scale = Vector2.ZERO
		_sun_layer.motion_mirroring = Vector2.ZERO
		parallax_bg.add_child(_sun_layer)
	if not is_instance_valid(_sun_sprite):
		_sun_sprite = _sun_layer.get_node_or_null("RealisticSunSprite") as Sprite2D
	if not is_instance_valid(_sun_sprite):
		_sun_sprite = Sprite2D.new()
		_sun_sprite.name = "RealisticSunSprite"
		_sun_sprite.texture = _get_sun_quad_texture()
		_sun_sprite.centered = true
		_sun_sprite.scale = Vector2(8.4, 8.4)
		_sun_mat = ShaderMaterial.new()
		_sun_mat.shader = SHADER_REALISTIC_SUN
		_sun_mat.set_shader_parameter("ignore_texture_alpha", false)
		_sun_sprite.material = _sun_mat
		_sun_layer.add_child(_sun_sprite)
	elif _sun_sprite.material is ShaderMaterial:
		_sun_mat = _sun_sprite.material as ShaderMaterial
	parallax_bg.move_child(_sun_layer, mini(parallax_bg.get_child_count() - 1, sky_idx + 1))

	var sun_pos := Vector2(985.0, 118.0)
	var core_col := Color(1.0, 0.99, 0.95, 1.0)
	var limb_col := Color(1.0, 0.91, 0.64, 1.0)
	var glow_col := Color(1.0, 0.85, 0.52, 1.0)
	var disc_r := 0.068
	var glow_str := 0.64
	var glow_fall := 4.4
	match state_id:
		"gujarat":
			core_col = Color(1.0, 0.98, 0.91, 1.0)
			limb_col = Color(1.0, 0.88, 0.56, 1.0)
			glow_col = Color(1.0, 0.81, 0.45, 1.0)
			sun_pos = Vector2(965.0, 118.0)
			disc_r = 0.070
			glow_str = 0.68
			glow_fall = 4.2
		"rajasthan":
			core_col = Color(1.0, 0.97, 0.88, 1.0)
			limb_col = Color(1.0, 0.84, 0.49, 1.0)
			glow_col = Color(1.0, 0.78, 0.39, 1.0)
			sun_pos = Vector2(955.0, 118.0)
			disc_r = 0.072
			glow_str = 0.72
			glow_fall = 4.0
		"kerala":
			core_col = Color(1.0, 0.99, 0.96, 1.0)
			limb_col = Color(1.0, 0.94, 0.76, 1.0)
			glow_col = Color(1.0, 0.90, 0.66, 1.0)
			sun_pos = Vector2(990.0, 116.0)
			disc_r = 0.062
			glow_str = 0.56
			glow_fall = 4.8
		"goa":
			core_col = Color(1.0, 0.98, 0.93, 1.0)
			limb_col = Color(1.0, 0.91, 0.64, 1.0)
			glow_col = Color(1.0, 0.85, 0.52, 1.0)
			sun_pos = Vector2(990.0, 118.0)
			disc_r = 0.068
			glow_str = 0.64
			glow_fall = 4.4
		"tamil_nadu":
			core_col = Color(1.0, 0.99, 0.95, 1.0)
			limb_col = Color(1.0, 0.92, 0.68, 1.0)
			glow_col = Color(1.0, 0.87, 0.56, 1.0)
			sun_pos = Vector2(990.0, 120.0)
			disc_r = 0.066
			glow_str = 0.62
			glow_fall = 4.5
		"telangana":
			core_col = Color(1.0, 0.98, 0.91, 1.0)
			limb_col = Color(1.0, 0.88, 0.58, 1.0)
			glow_col = Color(1.0, 0.82, 0.47, 1.0)
			sun_pos = Vector2(980.0, 132.0)
			disc_r = 0.070
			glow_str = 0.66
			glow_fall = 4.3
	_sun_base_color = limb_col
	if is_instance_valid(_sun_sprite):
		_sun_sprite.position = sun_pos
	if is_instance_valid(_sun_mat):
		_sun_mat.set_shader_parameter("core_color", core_col)
		_sun_mat.set_shader_parameter("limb_color", limb_col)
		_sun_mat.set_shader_parameter("glow_color", glow_col)
		_sun_mat.set_shader_parameter("disc_radius", disc_r)
		_sun_mat.set_shader_parameter("glow_strength", glow_str)
		_sun_mat.set_shader_parameter("glow_falloff", glow_fall)
		_sun_mat.set_shader_parameter("sun_visibility", 1.0)
	_sun_layer.visible = true
	_sun_layer.modulate = Color.WHITE

func _ensure_distant_ridge_layer(state_id: String, zone_id: String) -> void:
	if not is_instance_valid(parallax_bg):
		return
	var plains_layer := parallax_bg.get_node_or_null("PlainsLayer")
	var insert_idx := plains_layer.get_index() if is_instance_valid(plains_layer) else parallax_bg.get_child_count()
	if not is_instance_valid(_distant_ridge_layer):
		_distant_ridge_layer = parallax_bg.get_node_or_null("DistantRidgeLayer") as ParallaxLayer
	if not is_instance_valid(_distant_ridge_layer):
		_distant_ridge_layer = ParallaxLayer.new()
		_distant_ridge_layer.name = "DistantRidgeLayer"
		_distant_ridge_layer.motion_scale = Vector2(0.065, 0.025)
		_distant_ridge_layer.motion_mirroring = Vector2(2400.0, 0.0)
		parallax_bg.add_child(_distant_ridge_layer)
	parallax_bg.move_child(_distant_ridge_layer, clampi(insert_idx, 0, parallax_bg.get_child_count() - 1))
	# Keep synthetic grey-white distant ridge ribbon hidden so regional mountains and temples stay unobstructed
	_distant_ridge_layer.visible = false
	if is_instance_valid(_distant_ridge_poly):
		_distant_ridge_poly.visible = false
