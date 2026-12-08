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
const BGM_INDIAN_ROADS: AudioStream = preload("res://assets/audio/indian_roads/music/hitslab-indian-indian-music-634358.mp3")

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
	# Camera was teleported onto the vehicle: don't interpolate from its old position
	if is_instance_valid(follow_camera):
		follow_camera.reset_physics_interpolation()

func _on_vehicle_crashed() -> void:
	super._on_vehicle_crashed()

func _ready() -> void:
	_setup_audio()
	super._ready()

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

func _on_pause_requested() -> void:
	super._on_pause_requested()
	if is_instance_valid(music_player) and music_player.playing:
		music_player.stream_paused = true

func _on_resume_requested() -> void:
	super._on_resume_requested()
	if is_instance_valid(music_player) and music_player.stream_paused:
		music_player.stream_paused = false

func _on_restart_from_pause() -> void:
	super._on_restart_from_pause()
	if is_instance_valid(music_player):
		music_player.stream_paused = false
		if not music_player.playing:
			music_player.play()

func _on_main_menu_from_pause() -> void:
	if is_instance_valid(music_player):
		music_player.stop()
	super._on_main_menu_from_pause()

func _on_map_requested() -> void:
	super._on_map_requested()
	if is_instance_valid(music_player) and music_player.playing:
		music_player.stream_paused = true

func _on_map_closed() -> void:
	super._on_map_closed()
	if is_instance_valid(music_player) and music_player.stream_paused:
		music_player.stream_paused = false

func start_route(route: RouteData) -> void:
	super.start_route(route)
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
	terr_inst.checkpoint_cleared.connect(_on_checkpoint_cleared)
	terr_inst.landmark_reached.connect(_on_landmark_reached)
	terr_inst.destination_reached.connect(_on_destination_reached)
	if terr_inst.has_signal("coin_collected"):
		terr_inst.coin_collected.connect(_on_coin_collected)
	if terr_inst.has_signal("fuel_collected"):
		terr_inst.fuel_collected.connect(_on_fuel_collected)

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
var _ker_tw_sky: Tween = null
var _ker_tw_bg: Tween = null
var _ker_tw_mid: Tween = null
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
	if is_instance_valid(_ker_tw_sky):
		_ker_tw_sky.kill()
		_ker_tw_sky = null
	if is_instance_valid(_ker_tw_bg):
		_ker_tw_bg.kill()
		_ker_tw_bg = null
	if is_instance_valid(_ker_tw_mid):
		_ker_tw_mid.kill()
		_ker_tw_mid = null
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
		"kerala":
			_kerala_loc_mgr.reset(0.0)
			var k_cfg := _kerala_loc_mgr.get_zone_config(0)
			sky_path = k_cfg["sky"]
			bg_path = k_cfg["dist"]
			mid_path = k_cfg["mid"]
			cloud_path = "res://assets/backgrounds/kerala/sky/clouds_kerala_day.png"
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
		parallax_sky_sprite.scale = Vector2.ONE
		parallax_sky_sprite.position = Vector2(w * 0.5, h * 0.5)
		if is_instance_valid(sky_layer):
			sky_layer.motion_mirroring = Vector2(w, 0)

	# 2. Distant Horizon Plane
	var plains_layer: ParallaxLayer = parallax_bg.get_node_or_null("PlainsLayer")
	if is_instance_valid(plains_layer):
		plains_layer.motion_scale = Vector2(0.11, 0) if is_scenic_v3 else Vector2(0.12, 0)
	if is_instance_valid(parallax_plains_sprite) and ResourceLoader.exists(bg_path):
		var bg_tex: Texture2D = load(bg_path)
		parallax_plains_sprite.texture = bg_tex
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

	# 4. Midground Landscape Layer (motion_scale 0.25)
	_setup_midground_layer(mid_path)

	if state_id == "telangana" and is_instance_valid(_tg_weather):
		_tg_weather.ensure_cloud_layer(parallax_bg)
		var c_tg2: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D
		var m_tg2: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
		_tg_weather.reset_weather(parallax_sky_sprite, c_tg2, parallax_plains_sprite, m_tg2)

	# Clean up any legacy single-texture village layer
	var old_village: Node = parallax_bg.get_node_or_null("VillageLayer")
	if is_instance_valid(old_village):
		old_village.visible = false

func _setup_ui() -> void:
	super._setup_ui()
	if is_instance_valid(hud) and active_route != null:
		if active_route.state_id == "goa" and hud.has_method("set_section_badge"):
			hud.set_section_badge("North Goa • Coastal Forts")
		elif active_route.state_id == "kerala" and hud.has_method("set_section_badge"):
			hud.set_section_badge("1. Kochi • Arabian Sea Coast")
		elif active_route.state_id == "rajasthan" and hud.has_method("set_section_badge"):
			hud.set_section_badge("1. Jaipur • Pink City Heritage")
		elif active_route.state_id == "telangana" and hud.has_method("set_section_badge"):
			hud.set_section_badge("OLD HYDERABAD")
			if hud.has_method("show_announcement_toast"):
				hud.show_announcement_toast("ROUTE STARTED: HYDERABAD", "Old Hyderabad • Charminar to Golconda Fort")
		elif active_route.state_id == "tamil_nadu" and hud.has_method("set_section_badge"):
			hud.set_section_badge("1. Kanyakumari Coast")
		elif hud.has_method("set_section_badge"):
			hud.set_section_badge("")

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
	if current_state == ModeState.PLAYING and active_route != null and active_route.state_id in ["goa", "kerala", "rajasthan"]:
		if is_instance_valid(active_vehicle) and active_vehicle.is_active:
			var accel := Input.get_action_strength("accelerate")
			if accel > 0.1:
				var rate := 1.45 if active_route.state_id == "goa" else (1.25 if active_route.state_id == "kerala" else 1.20)
				active_vehicle.consume_fuel(rate * accel * delta)
	if active_route != null and active_route.state_id == "goa":
		var goa_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_goa_loc_mgr.update_streaming(goa_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			GoaTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_goa_weather):
			var c_goa3: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_goa3: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_goa_weather.update_weather(goa_dist_m, delta, parallax_bg, parallax_sky_sprite, c_goa3, parallax_plains_sprite, m_goa3)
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
			var c_spr3: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_spr3: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_kerala_weather.update_weather(ker_dist_m, delta, parallax_bg, parallax_sky_sprite, c_spr3, parallax_plains_sprite, m_spr3)
	elif active_route != null and active_route.state_id == "rajasthan":
		var rj_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_rj_loc_mgr.update_streaming(rj_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			RajasthanTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_rj_weather):
			var c_rj3: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_rj_weather.update_weather(rj_dist_m, delta, parallax_bg, parallax_sky_sprite, c_rj3, parallax_plains_sprite)
	elif active_route != null and active_route.state_id == "telangana":
		var tg_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_tg_loc_mgr.update_streaming(tg_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			TelanganaTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_tg_weather):
			var c_tg3: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_tg3: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_tg_weather.update_weather(tg_dist_m, delta, parallax_bg, parallax_sky_sprite, c_tg3, parallax_plains_sprite, m_tg3)
	elif active_route != null and active_route.state_id == "tamil_nadu":
		var tn_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_tn_loc_mgr.update_streaming(tn_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			TamilNaduTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_tn_weather):
			var c_tn3: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_tn3: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_tn_weather.update_weather(tn_dist_m, delta, parallax_bg, parallax_sky_sprite, c_tn3, parallax_plains_sprite, m_tn3)
	elif active_route != null and active_route.state_id == "gujarat":
		var gj_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
		_gujarat_loc_mgr.update_streaming(gj_dist_m)
		if is_instance_valid(active_terrain) and is_instance_valid(active_vehicle):
			GujaratTerrainHelper.update_visible_chunks(active_terrain as IndianRoadTerrainV2, active_vehicle.global_position.x)
		if is_instance_valid(_gujarat_weather):
			var c_gj3: Sprite2D = parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			var m_gj3: Sprite2D = parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D if is_instance_valid(parallax_bg) else null
			_gujarat_weather.update_weather(gj_dist_m, delta, parallax_bg, parallax_sky_sprite, c_gj3, parallax_plains_sprite, m_gj3)
	_update_goa_environment_zones()
	_update_kerala_environment_zones()
	_update_rajasthan_environment_zones()
	_update_telangana_environment_zones()
	_update_tamil_nadu_environment_zones()
	_update_gujarat_environment_zones()
	_layout_background_to_road(delta)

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

var _bg_horizon_world_y: float = INF
static var _bg_art_info_cache: Dictionary = {}

func _layout_background_to_road(delta: float) -> void:
	if not is_instance_valid(parallax_bg) or not parallax_bg.visible:
		return
	if not is_instance_valid(follow_camera) or not is_instance_valid(active_terrain) or not active_terrain.has_method("get_height_at"):
		return
	var vp_rect := get_viewport().get_visible_rect()
	var screen_h := vp_rect.size.y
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
	var road_screen_y: float = (cam_xf * Vector2(center_x, _bg_horizon_world_y)).y
	road_screen_y = clampf(road_screen_y, screen_h * 0.30, screen_h * 0.96)

	_place_bg_sprite(parallax_plains_sprite, road_screen_y - screen_h * BG_DIST_RISE_FRAC)
	var mid_layer: Node = parallax_bg.get_node_or_null("MidgroundLayer")
	if is_instance_valid(mid_layer):
		_place_bg_sprite(mid_layer.get_node_or_null("MidgroundSprite") as Sprite2D, road_screen_y - screen_h * BG_MID_RISE_FRAC)

## Moves a parallax sprite vertically so its solid art starts at art_top_screen_y (screen px).
func _place_bg_sprite(spr: Sprite2D, art_top_screen_y: float) -> void:
	if not is_instance_valid(spr) or spr.texture == null or not spr.visible:
		return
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

## Solid colour block under the image, so the art can be lifted without a gap above the land.
func _ensure_bg_skirt(spr: Sprite2D, info: Dictionary) -> void:
	var skirt := spr.get_node_or_null(BG_SKIRT_NAME) as Polygon2D
	if skirt == null:
		skirt = Polygon2D.new()
		skirt.name = BG_SKIRT_NAME
		skirt.show_behind_parent = true
		spr.add_child(skirt)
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

## Where the image's solid art begins (first row >30% opaque) and its bottom colour, measured on
## a small downscaled copy (cheap, ~1ms) and cached per texture for the whole session.
func _bg_art_info(tex: Texture2D) -> Dictionary:
	if _bg_art_info_cache.has(tex):
		return _bg_art_info_cache[tex]
	var info := {"solid_top": 0, "bottom_color": Color(0, 0, 0, 0), "bottom_opaque": false}
	var img := tex.get_image()
	if img != null and not img.is_empty():
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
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
	_bg_art_info_cache[tex] = info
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

func _update_tamil_nadu_environment_zones() -> void:
	if current_state != ModeState.PLAYING or active_route == null or active_route.state_id != "tamil_nadu" or not is_instance_valid(parallax_bg):
		return

	var tn_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
	var zone_idx := _tn_loc_mgr.get_zone_index(tn_dist_m)
	var cfg := _tn_loc_mgr.get_zone_config(zone_idx)
	var zone: String = cfg["id"]
	if zone == _tn_env_zone:
		return
	# PERF (#3): don't swap until the zone's textures finished loading on the background thread
	if not _zone_textures_ready(_tn_loc_mgr, zone_idx, "tamil_nadu:" + zone):
		return
	_tn_env_zone = zone

	if is_instance_valid(hud):
		if hud.has_method("set_section_badge"):
			hud.set_section_badge(cfg["badge"])
		if not _tn_announced_zones.has(zone):
			_tn_announced_zones[zone] = true
			if hud.has_method("show_announcement_toast"):
				hud.show_announcement_toast(cfg["title"], cfg["sub"])

	_apply_v3_zone_visuals(
		_tn_loc_mgr.get_texture(cfg["sky"]),
		_tn_loc_mgr.get_texture(cfg["dist"]),
		cfg["mid"],
		"tamil_nadu"
	)

func _update_goa_environment_zones() -> void:
	if current_state != ModeState.PLAYING or active_route == null or active_route.state_id != "goa" or not is_instance_valid(parallax_bg):
		return
	var goa_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
	var zone_idx := _goa_loc_mgr.get_zone_index(goa_dist_m)
	var cfg := _goa_loc_mgr.get_zone_config(zone_idx)
	var zone: String = cfg["id"]
	if zone == _goa_env_zone:
		return
	if not _zone_textures_ready(_goa_loc_mgr, zone_idx, "goa:" + zone):
		return
	_goa_env_zone = zone

	if is_instance_valid(hud):
		if hud.has_method("set_section_badge"):
			hud.set_section_badge(cfg["badge"])
		if not _goa_announced_zones.has(zone):
			_goa_announced_zones[zone] = true
			if hud.has_method("show_announcement_toast"):
				hud.show_announcement_toast(cfg["title"], cfg["sub"])

	_apply_v3_zone_visuals(
		_goa_loc_mgr.get_texture(cfg["sky"]),
		_goa_loc_mgr.get_texture(cfg["dist"]),
		cfg["mid"],
		"goa"
	)

	var target_shoulder: Color = cfg["shoulder"]
	if is_instance_valid(active_terrain):
		var tw_col := create_tween()
		if is_instance_valid(tw_col):
			tw_col.tween_property(active_terrain, "shoulder_color", target_shoulder, 1.0)
			tw_col.tween_callback(func():
				if is_instance_valid(active_terrain):
					active_terrain.queue_redraw()
			)
		else:
			active_terrain.shoulder_color = target_shoulder
			active_terrain.queue_redraw()

func _update_kerala_environment_zones() -> void:
	if current_state != ModeState.PLAYING or active_route == null or active_route.state_id != "kerala" or not is_instance_valid(parallax_bg):
		return

	var ker_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
	var zone_idx := _kerala_loc_mgr.get_zone_index(ker_dist_m)
	var cfg := _kerala_loc_mgr.get_zone_config(zone_idx)
	var zone: String = cfg["id"]

	if zone == _kerala_env_zone:
		return
	# PERF (#3): don't swap until the zone's textures finished loading on the background thread
	if not _zone_textures_ready(_kerala_loc_mgr, zone_idx, "kerala:" + zone):
		return
	_kerala_env_zone = zone

	var sky_path: String = cfg["sky"]
	var bg_path: String = cfg["dist"]
	var mid_path: String = cfg["mid"]

	if is_instance_valid(hud):
		if hud.has_method("set_section_badge"):
			hud.set_section_badge(cfg["badge"])
		if not _kerala_announced_zones.has(zone):
			_kerala_announced_zones[zone] = true
			if hud.has_method("show_announcement_toast"):
				hud.show_announcement_toast(cfg["title"], cfg["sub"])

	# Crossfade Sky from async preloaded cache (kill previous tween so older zones never overwrite newer ones)
	var sky_tex: Texture2D = _kerala_loc_mgr.get_texture(sky_path)
	if is_instance_valid(parallax_sky_sprite) and sky_tex and parallax_sky_sprite.texture != sky_tex:
		if is_instance_valid(_ker_tw_sky):
			_ker_tw_sky.kill()
		_ker_tw_sky = create_tween()
		if is_instance_valid(_ker_tw_sky):
			_ker_tw_sky.tween_property(parallax_sky_sprite, "modulate:a", 0.55, 0.25)
			_ker_tw_sky.tween_callback(func():
				if active_route == null or active_route.state_id != "kerala": return
				if not is_instance_valid(parallax_sky_sprite): return
				parallax_sky_sprite.texture = sky_tex
				var w := float(sky_tex.get_width())
				var h := float(sky_tex.get_height())
				parallax_sky_sprite.scale = Vector2.ONE
				parallax_sky_sprite.position = Vector2(w * 0.5, h * 0.5)
				var sky_layer: ParallaxLayer = parallax_bg.get_node_or_null("SkyLayer")
				if is_instance_valid(sky_layer):
					sky_layer.motion_mirroring = Vector2(w, 0)
			)
			_ker_tw_sky.tween_property(parallax_sky_sprite, "modulate:a", 1.0, 0.35)

	# Crossfade Distant Mountains / Waterfall / Tea Slopes from preloaded cache
	var bg_tex: Texture2D = _kerala_loc_mgr.get_texture(bg_path)
	if is_instance_valid(parallax_plains_sprite) and bg_tex and parallax_plains_sprite.texture != bg_tex:
		if is_instance_valid(_ker_tw_bg):
			_ker_tw_bg.kill()
		_ker_tw_bg = create_tween()
		if is_instance_valid(_ker_tw_bg):
			_ker_tw_bg.tween_property(parallax_plains_sprite, "modulate:a", 0.25, 0.22)
			_ker_tw_bg.tween_callback(func():
				if active_route == null or active_route.state_id != "kerala": return
				if not is_instance_valid(parallax_plains_sprite): return
				parallax_plains_sprite.texture = bg_tex
				var w := float(bg_tex.get_width())
				var h := float(bg_tex.get_height())
				parallax_plains_sprite.scale = Vector2.ONE
				parallax_plains_sprite.position = Vector2(w * 0.5, 595.0 - h * 0.5)
				var plains_layer: ParallaxLayer = parallax_bg.get_node_or_null("PlainsLayer")
				if is_instance_valid(plains_layer):
					plains_layer.motion_mirroring = Vector2(w, 0)
			)
			_ker_tw_bg.tween_property(parallax_plains_sprite, "modulate:a", 1.0, 0.35)
		else:
			parallax_plains_sprite.texture = bg_tex
			parallax_plains_sprite.modulate.a = 1.0
			var w := float(bg_tex.get_width())
			var h := float(bg_tex.get_height())
			parallax_plains_sprite.scale = Vector2.ONE
			parallax_plains_sprite.position = Vector2(w * 0.5, 595.0 - h * 0.5)

	# Crossfade Midground Layer smoothly (kill previous tween so older zones never overwrite newer ones)
	var mid_layer: ParallaxLayer = parallax_bg.get_node_or_null("MidgroundLayer")
	if is_instance_valid(mid_layer):
		if is_instance_valid(_ker_tw_mid):
			_ker_tw_mid.kill()
		_ker_tw_mid = create_tween()
		if is_instance_valid(_ker_tw_mid):
			_ker_tw_mid.tween_property(mid_layer, "modulate:a", 0.22, 0.20)
			_ker_tw_mid.tween_callback(func():
				if not is_instance_valid(self) or active_route == null or active_route.state_id != "kerala": return
				_setup_midground_layer(mid_path)
				var ml: ParallaxLayer = parallax_bg.get_node_or_null("MidgroundLayer") if is_instance_valid(parallax_bg) else null
				if is_instance_valid(ml):
					ml.modulate.a = 0.22
					_ker_tw_mid = create_tween()
					if is_instance_valid(_ker_tw_mid):
						_ker_tw_mid.tween_property(ml, "modulate:a", 1.0, 0.35)
			)
		else:
			_setup_midground_layer(mid_path)
			mid_layer.modulate.a = 1.0
	else:
		_setup_midground_layer(mid_path)

func _update_rajasthan_environment_zones() -> void:
	if current_state != ModeState.PLAYING or active_route == null or active_route.state_id != "rajasthan" or not is_instance_valid(parallax_bg):
		return

	var rj_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
	var zone_idx := _rj_loc_mgr.get_zone_index(rj_dist_m)
	var cfg := _rj_loc_mgr.get_zone_config(zone_idx)
	var zone: String = cfg["id"]
	if zone == _rj_env_zone:
		return
	# PERF (#3): don't swap until the zone's textures finished loading on the background thread
	if not _zone_textures_ready(_rj_loc_mgr, zone_idx, "rajasthan:" + zone):
		return
	_rj_env_zone = zone

	if is_instance_valid(hud):
		if hud.has_method("set_section_badge"):
			hud.set_section_badge(cfg["badge"])
		if not _rj_announced_zones.has(zone):
			_rj_announced_zones[zone] = true
			if hud.has_method("show_announcement_toast"):
				hud.show_announcement_toast(cfg["title"], cfg["sub"])

	_apply_v3_zone_visuals(
		_rj_loc_mgr.get_texture(cfg["sky"]),
		_rj_loc_mgr.get_texture(cfg["dist"]),
		cfg["mid"],
		"rajasthan"
	)

func _update_gujarat_environment_zones() -> void:
	if current_state != ModeState.PLAYING or active_route == null or active_route.state_id != "gujarat" or not is_instance_valid(parallax_bg):
		return

	var gj_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
	var zone_idx := _gujarat_loc_mgr.get_zone_index(gj_dist_m)
	var cfg := _gujarat_loc_mgr.get_zone_config(zone_idx)
	var zone: String = cfg["id"]
	if zone == _gujarat_env_zone:
		return
	if not _zone_textures_ready(_gujarat_loc_mgr, zone_idx, "gujarat:" + zone):
		return
	_gujarat_env_zone = zone

	if is_instance_valid(hud):
		if hud.has_method("set_section_badge"):
			hud.set_section_badge(cfg["badge"])
		if not _gujarat_announced_zones.has(zone):
			_gujarat_announced_zones[zone] = true
			if hud.has_method("show_announcement_toast"):
				hud.show_announcement_toast(cfg["title"], cfg["sub"])

	_apply_v3_zone_visuals(
		_gujarat_loc_mgr.get_texture(cfg["sky"]),
		_gujarat_loc_mgr.get_texture(cfg["dist"]),
		cfg["mid"],
		"gujarat"
	)

func _update_telangana_environment_zones() -> void:
	if current_state != ModeState.PLAYING or active_route == null or active_route.state_id != "telangana" or not is_instance_valid(parallax_bg):
		return

	var tg_dist_m: float = maxf(0.0, active_vehicle.global_position.x * 0.01) if is_instance_valid(active_vehicle) else session_distance_m
	var zone_idx := _tg_loc_mgr.get_zone_index(tg_dist_m)
	var cfg := _tg_loc_mgr.get_zone_config(zone_idx)
	var zone: String = cfg["id"]
	if zone == _tg_env_zone:
		return
	# PERF (#3): don't swap until the zone's textures finished loading on the background thread
	if not _zone_textures_ready(_tg_loc_mgr, zone_idx, "telangana:" + zone):
		return
	_tg_env_zone = zone

	if is_instance_valid(hud):
		if hud.has_method("set_section_badge"):
			hud.set_section_badge(cfg["badge"])
		if not _tg_announced_zones.has(zone):
			_tg_announced_zones[zone] = true
			if hud.has_method("show_announcement_toast"):
				hud.show_announcement_toast(cfg["title"], cfg["sub"])

	_apply_v3_zone_visuals(
		_tg_loc_mgr.get_texture(cfg["sky"]),
		_tg_loc_mgr.get_texture(cfg["dist"]),
		cfg["mid"],
		"telangana"
	)

func _apply_v3_zone_visuals(sky_tex: Texture2D, bg_tex: Texture2D, mid_path: String, expected_state_id: String = "rajasthan") -> void:
	if is_instance_valid(parallax_sky_sprite) and sky_tex and parallax_sky_sprite.texture != sky_tex:
		var tws := create_tween()
		if is_instance_valid(tws):
			tws.tween_property(parallax_sky_sprite, "modulate:a", 0.55, 0.30)
			tws.tween_callback(func():
				if active_route == null or active_route.state_id != expected_state_id: return
				if not is_instance_valid(parallax_sky_sprite): return
				parallax_sky_sprite.texture = sky_tex
				var w := float(sky_tex.get_width())
				var h := float(sky_tex.get_height())
				parallax_sky_sprite.scale = Vector2.ONE
				parallax_sky_sprite.position = Vector2(w * 0.5, h * 0.5)
				var sky_layer: ParallaxLayer = parallax_bg.get_node_or_null("SkyLayer")
				if is_instance_valid(sky_layer):
					sky_layer.motion_mirroring = Vector2(w, 0)
			)
			tws.tween_property(parallax_sky_sprite, "modulate:a", 1.0, 0.45)

	if is_instance_valid(parallax_plains_sprite) and bg_tex and parallax_plains_sprite.texture != bg_tex:
		var old_mod := parallax_plains_sprite.modulate
		var twp := create_tween()
		if is_instance_valid(twp):
			twp.tween_property(parallax_plains_sprite, "modulate:a", 0.25, 0.28)
			twp.tween_callback(func():
				if active_route == null or active_route.state_id != expected_state_id: return
				if not is_instance_valid(parallax_plains_sprite): return
				parallax_plains_sprite.texture = bg_tex
				var w := float(bg_tex.get_width())
				var h := float(bg_tex.get_height())
				parallax_plains_sprite.scale = Vector2.ONE
				parallax_plains_sprite.position = Vector2(w * 0.5, 595.0 - h * 0.5)
				var plains_layer: ParallaxLayer = parallax_bg.get_node_or_null("PlainsLayer")
				if is_instance_valid(plains_layer):
					plains_layer.motion_mirroring = Vector2(w, 0)
			)
			twp.tween_property(parallax_plains_sprite, "modulate:a", old_mod.a, 0.40)
		else:
			parallax_plains_sprite.texture = bg_tex
			var w := float(bg_tex.get_width())
			var h := float(bg_tex.get_height())
			parallax_plains_sprite.scale = Vector2.ONE
			parallax_plains_sprite.position = Vector2(w * 0.5, 595.0 - h * 0.5)

	var mid_layer: ParallaxLayer = parallax_bg.get_node_or_null("MidgroundLayer")
	if is_instance_valid(mid_layer):
		var twm := create_tween()
		if is_instance_valid(twm):
			twm.tween_property(mid_layer, "modulate:a", 0.22, 0.24)
			twm.tween_callback(func():
				if not is_instance_valid(self) or active_route == null or active_route.state_id != expected_state_id: return
				_setup_midground_layer(mid_path)
				var ml: ParallaxLayer = parallax_bg.get_node_or_null("MidgroundLayer") if is_instance_valid(parallax_bg) else null
				if is_instance_valid(ml):
					ml.modulate.a = 0.22
					var tw2 := create_tween()
					if is_instance_valid(tw2):
						tw2.tween_property(ml, "modulate:a", 1.0, 0.42)
			)
		else:
			_setup_midground_layer(mid_path)
	else:
		_setup_midground_layer(mid_path)

func _setup_clouds_layer(cloud_path: String) -> void:
	if not is_instance_valid(parallax_bg):
		return

	var cloud_layer: ParallaxLayer = parallax_bg.get_node_or_null("CloudsLayer")
	if cloud_path != "" and ResourceLoader.exists(cloud_path):
		var tex: Texture2D = load(cloud_path)
		var w: float = float(tex.get_width())
		var h: float = float(tex.get_height())
		if cloud_layer == null:
			cloud_layer = ParallaxLayer.new()
			cloud_layer.name = "CloudsLayer"
			cloud_layer.motion_scale = Vector2(0.06, 0)
			cloud_layer.motion_mirroring = Vector2(w, 0)

			var spr := Sprite2D.new()
			spr.name = "CloudsSprite"
			spr.position = Vector2(w * 0.5, h * 0.5)
			cloud_layer.add_child(spr)
			parallax_bg.add_child(cloud_layer)
			parallax_bg.move_child(cloud_layer, 1)

		var is_scenic_v3 := (active_route != null and active_route.state_id in ["goa", "kerala", "rajasthan", "gujarat", "telangana", "tamil_nadu"])
		cloud_layer.motion_scale = Vector2(0.05, 0) if is_scenic_v3 else Vector2(0.06, 0)
		cloud_layer.motion_mirroring = Vector2(w, 0)
		var spr: Sprite2D = cloud_layer.get_node_or_null("CloudsSprite")
		if is_instance_valid(spr):
			spr.texture = tex
			if is_scenic_v3:
				var cy_off := 36.0 if (active_route != null and active_route.state_id in ["goa", "gujarat", "kerala", "rajasthan", "tamil_nadu"]) else 88.0
				spr.position = Vector2(w * 0.5, cy_off + h * 0.5)
				spr.modulate = Color(1.0, 1.0, 1.0, 0.96)
			else:
				spr.position = Vector2(w * 0.5, h * 0.5)
				spr.modulate = Color(1.0, 1.0, 1.0, 0.85)
		cloud_layer.visible = true
	else:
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
	# Goa-only: crisp 1:1 natural midground aligned to road horizon, no repeated house boxes.
	var w: float = float(tex.get_width())
	var h: float = float(tex.get_height())
	mid_layer.motion_scale = Vector2(0.24, 0)
	mid_layer.motion_mirroring = Vector2(w, 0)
	if is_instance_valid(spr):
		spr.visible = true
		spr.texture = tex
		spr.scale = Vector2.ONE
		spr.flip_h = false
		spr.modulate = Color(1.0, 1.0, 1.0, 0.98)
		spr.position = Vector2(w * 0.5, 610.0 - h * 0.5)
