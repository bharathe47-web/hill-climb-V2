class_name BiomeEnvironmentHost
extends Node2D

## BiomeEnvironmentHost: Runtime coordinator for live biome switching, multi-world parallax,
## audio crossfading (Music & Ambience buses), and performance-optimized VFX culling.
## Completely continuous Endless Map drive with zero scene reload between worlds.

signal biome_transition_started(from_biome: int, to_biome: int, transition_state: int)
signal biome_transition_completed(current_biome: int)
signal audio_crossfade_completed(bus_name: String, stream_name: String)
signal vehicle_teleported(new_x: float)

@export_group("Progression & Terrain")
@export var progression_controller: BiomeProgressionController
@export var terrain_generator: TerrainGenerator
@export var auto_spawn_transition_ramps: bool = true

@export_group("Environment Roots")
@export var normal_environment: Node
@export var heaven_environment: Node
@export var hell_environment: Node

@export_group("Terrain Profiles")
@export var normal_terrain_profile: Resource = ModeArt.res("res://assets/terrain/profiles/normal_land_profile.tres")
@export var heaven_terrain_profile: Resource = ModeArt.res("res://assets/terrain/profiles/heaven_terrain_profile.tres")
@export var hell_terrain_profile: Resource = ModeArt.res("res://assets/terrain/profiles/hell_terrain_profile.tres")

@export_group("Audio Settings")
@export var enable_audio_crossfade: bool = true
@export var music_crossfade_duration: float = 2.0
@export var ambience_crossfade_duration: float = 2.0
@export var normal_music_volume_db: float = -4.0
@export var heaven_music_volume_db: float = -4.0
@export var hell_music_volume_db: float = -3.0
@export var normal_ambience_volume_db: float = -14.0
@export var heaven_ambience_volume_db: float = -14.0
@export var hell_ambience_volume_db: float = -12.0

# Preloaded Audio Streams
const STREAM_NORMAL_MUSIC: AudioStream = preload("res://assets/audio/music/converted/normal.ogg")
const STREAM_NORMAL_AMBIENCE: AudioStream = preload("res://assets/audio/ambience/converted/countryside_wind_ambience.ogg")

const STREAM_HEAVEN_MUSIC: AudioStream = preload("res://assets/environments/heaven/audio/converted/heaven.ogg")
const STREAM_HEAVEN_AMBIENCE: AudioStream = preload("res://assets/environments/heaven/audio/converted/ambience_wind_soft.ogg")
const STREAM_HEAVEN_STINGER: AudioStream = preload("res://assets/environments/heaven/audio/wind_chimes_settle.ogg")
const STREAM_HEAVEN_ASCENT_WIND: AudioStream = preload("res://assets/environments/heaven/audio/ascent_wind_whoosh.ogg")

static var TEX_HEAVEN_CLOUD_FAR: Texture2D:
	get: return ModeArt.tex("res://assets/environments/heaven/vfx/clouds/heaven_transition_cloud_far.webp")
static var TEX_HEAVEN_CLOUD_MID: Texture2D:
	get: return ModeArt.tex("res://assets/environments/heaven/vfx/clouds/heaven_transition_cloud_mid.webp")
static var TEX_HEAVEN_CLOUD_NEAR: Texture2D:
	get: return ModeArt.tex("res://assets/environments/heaven/vfx/clouds/heaven_transition_cloud_near.webp")
static var TEX_HEAVEN_GOD_RAYS: Texture2D:
	get: return ModeArt.tex("res://assets/environments/heaven/vfx/light_masks/cone_composed_a.webp")
const SHADER_HEAVEN_ASCENT_FOG: Shader = preload("res://scripts/shaders/heaven_ascent_fog.gdshader")

const STREAM_HELL_MUSIC: AudioStream = preload("res://assets/environments/hell/audio/converted/hell.ogg")
const STREAM_HELL_AMBIENCE: AudioStream = preload("res://assets/environments/hell/audio/hell_fire_crackle.ogg")
const STREAM_HELL_RUMBLE: AudioStream = preload("res://assets/environments/hell/audio/hell_dark_ambient.ogg")
const STREAM_COLLAPSE_RUMBLE: AudioStream = preload("res://assets/environments/hell/audio/collapse_rumble.ogg")
const STREAM_LANDSLIDE_SCRAPE: AudioStream = preload("res://assets/environments/hell/audio/landslide_scrape_loop.ogg")
const STREAM_LAVA_SIZZLE: AudioStream = preload("res://assets/environments/hell/audio/lava_melt_sizzle.ogg")
const STREAM_LANDING_THUD: AudioStream = preload("res://assets/audio/sfx/vehicle/vehicle_landing_thud.wav")
const SHADER_HEAT_DISTORTION: Shader = preload("res://assets/environments/hell/vfx/particles/heat_distortion_shimmer.gdshader")
const LavaRiverHazardClass = preload("res://scripts/environment/hazards/LavaRiverHazard.gd")

@export var follow_camera: FollowCamera

# Audio Channels for smooth independent crossfading
var _music_player_a: AudioStreamPlayer
var _music_player_b: AudioStreamPlayer
var _active_music_player: AudioStreamPlayer
var _inactive_music_player: AudioStreamPlayer
var _music_tween: Tween

var _ambience_player_a: AudioStreamPlayer
var _ambience_player_b: AudioStreamPlayer
var _active_ambience_player: AudioStreamPlayer
var _inactive_ambience_player: AudioStreamPlayer
var _ambience_tween: Tween

var _stinger_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _ascent_wind_player: AudioStreamPlayer
var _ascent_wind_tween: Tween
var _landslide_scrape_player: AudioStreamPlayer
var _hell_fx_player: AudioStreamPlayer

# Transition Presentation Overlays (Phase 5)
var _overlay_layer: CanvasLayer
var _heaven_golden_flash: ColorRect
var _hell_darkness_vignette: ColorRect
var _cloud_tunnel_overlay: ColorRect
var _geyser_escape_flash: ColorRect
var _hell_heat_shimmer_overlay: ColorRect
var _lava_chase_edge_glow: TextureRect
var _lava_chase_warning_active: bool = false
var _lava_chase_pulse_time: float = 0.0
var _hell_black_layer: CanvasLayer
var _hell_black_overlay: ColorRect

# Heaven Ramp-Launch Cloud Ascent Layers & Fog Concealment
enum HeavenTransitionPhase {
	NONE = 0,
	ASCENT_CLIMB = 1,
	SWAP_HOLD = 2,
	DESCENT_CLEAR = 3
}

# Hell Landslide Collapse -> Lava Melt -> 2.0s Black Screen -> Reveal
enum HellTransitionPhase {
	NONE = 0,
	COLLAPSE_SLIDE = 1,
	LAVA_MELT = 2,
	BLACK_HOLD = 3,
	REVEAL_FADE = 4
}

const HELL_MELT_DURATION: float = 3.0
const HELL_BLACK_HOLD_DURATION: float = 2.0
const HELL_REVEAL_FADE_DURATION: float = 0.42

var _hell_phase: int = HellTransitionPhase.NONE
var _hell_phase_timer: float = 0.0
var _hell_cycle_index: int = 0
var _hell_swap_committed: bool = false
var _hell_black_hold_elapsed: float = 0.0
var _hell_fall_shake_triggered: bool = false
var _active_melt_lava: LavaRiverHazardClass = null

const HEAVEN_SWAP_FOG_THRESHOLD: float = 0.80

var _cloud_back_layer: CanvasLayer
var _cloud_front_layer: CanvasLayer
var _cloud_far_sprite: Sprite2D
var _cloud_mid_sprite: Sprite2D
var _cloud_near_sprite: Sprite2D
var _heaven_ascent_fog: ColorRect
var _heaven_god_rays: TextureRect

var _heaven_phase: int = HeavenTransitionPhase.NONE
var _heaven_swap_done: bool = false
var _heaven_phase_timer: float = 0.0
var _heaven_launch_y: float = 0.0
var _heaven_launch_vy: float = -700.0
var _heaven_expected_crest_time: float = 0.85
var _heaven_expected_rise: float = 250.0
var _heaven_fog_density: float = 0.0
var _heaven_fog_shader_time: float = 0.0
var _heaven_far_scroll: Vector2 = Vector2.ZERO
var _heaven_mid_scroll: Vector2 = Vector2.ZERO
var _heaven_near_scroll: Vector2 = Vector2.ZERO
var _heaven_last_cam_pos: Vector2 = Vector2.ZERO
var _heaven_cam_tracking_ready: bool = false
var _heaven_god_rays_alpha: float = 0.0
var _heaven_audio_swap_synced: bool = false

enum HeavenExitPhase { NONE, BREAK_FALL, SETTLE }
const HEAVEN_EXIT_SETTLE_DURATION: float = 0.24
var _heaven_exit_phase: int = HeavenExitPhase.NONE
var _heaven_exit_timer: float = 0.0
var _heaven_exit_lip_y: float = 350.0
var _heaven_exit_drop_h: float = 720.0
var _heaven_exit_swap_done: bool = false

# Runtime State Tracking
var current_biome: int = 0 # WorldCycleSchedule.BiomeType.NORMAL_LAND
var current_world_state: int = 0 # WorldCycleSchedule.WorldState.NORMAL_LAND_1
var is_in_transition: bool = false
var current_transition_progress: float = 0.0
var _is_audio_paused: bool = false
var _last_spawned_ramp_state: int = -1
var _transition_lock: bool = false

func _ready() -> void:
	_init_transition_overlays()
	_setup_audio_players()
	_resolve_environment_references()
	_bind_terrain_generator_signals()
	_apply_initial_visual_state()
	
	if progression_controller:
		_bind_progression_controller(progression_controller)

## Binds an external BiomeProgressionController to drive live runtime switching
func bind_progression_controller(controller: BiomeProgressionController) -> void:
	progression_controller = controller
	_bind_progression_controller(controller)
	if controller:
		var info: Dictionary = controller.get_current_state_info()
		if not info.is_empty():
			_on_progression_state_changed(-1, controller.current_state, info)

func _bind_progression_controller(controller: BiomeProgressionController) -> void:
	if not controller.state_changed.is_connected(_on_progression_state_changed):
		controller.state_changed.connect(_on_progression_state_changed)
	if not controller.transition_progress_updated.is_connected(_on_transition_progress_updated):
		controller.transition_progress_updated.connect(_on_transition_progress_updated)
	if not controller.progression_reset.is_connected(_on_progression_reset):
		controller.progression_reset.connect(_on_progression_reset)
	if not controller.cycle_completed.is_connected(_on_cycle_completed):
		controller.cycle_completed.connect(_on_cycle_completed)
	if not controller.nitro_launch_activated.is_connected(_on_nitro_launch_activated):
		controller.nitro_launch_activated.connect(_on_nitro_launch_activated)
	if not controller.heaven_portal_entered.is_connected(_on_heaven_portal_entered):
		controller.heaven_portal_entered.connect(_on_heaven_portal_entered)
	if not controller.hell_portal_entered.is_connected(_on_hell_portal_entered):
		controller.hell_portal_entered.connect(_on_hell_portal_entered)
	if not controller.return_portal_entered.is_connected(_on_return_portal_entered):
		controller.return_portal_entered.connect(_on_return_portal_entered)
	if not controller.biome_changed.is_connected(_on_biome_changed):
		controller.biome_changed.connect(_on_biome_changed)

## Setup dual audio channels for clickless, non-leaking crossfading
func _setup_audio_players() -> void:
	_music_player_a = AudioStreamPlayer.new()
	_music_player_a.name = "MusicPlayerA"
	_music_player_a.bus = &"Music"
	add_child(_music_player_a)

	_music_player_b = AudioStreamPlayer.new()
	_music_player_b.name = "MusicPlayerB"
	_music_player_b.bus = &"Music"
	add_child(_music_player_b)

	_active_music_player = _music_player_a
	_inactive_music_player = _music_player_b

	_ambience_player_a = AudioStreamPlayer.new()
	_ambience_player_a.name = "AmbiencePlayerA"
	_ambience_player_a.bus = &"Ambience"
	add_child(_ambience_player_a)

	_ambience_player_b = AudioStreamPlayer.new()
	_ambience_player_b.name = "AmbiencePlayerB"
	_ambience_player_b.bus = &"Ambience"
	add_child(_ambience_player_b)

	_active_ambience_player = _ambience_player_a
	_inactive_ambience_player = _ambience_player_b

	_stinger_player = AudioStreamPlayer.new()
	_stinger_player.name = "StingerPlayer"
	_stinger_player.bus = &"Music"
	add_child(_stinger_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "TransitionSFXPlayer"
	_sfx_player.bus = &"SFX"
	if is_instance_valid(_overlay_layer):
		_overlay_layer.add_child(_sfx_player)
	else:
		add_child(_sfx_player)

	_ascent_wind_player = AudioStreamPlayer.new()
	_ascent_wind_player.name = "AscentWindPlayer"
	_ascent_wind_player.bus = &"Ambience"
	_ascent_wind_player.stream = STREAM_HEAVEN_ASCENT_WIND
	_ascent_wind_player.volume_db = -60.0
	add_child(_ascent_wind_player)

	_landslide_scrape_player = AudioStreamPlayer.new()
	_landslide_scrape_player.name = "LandslideScrapePlayer"
	_landslide_scrape_player.bus = &"SFX"
	_landslide_scrape_player.stream = STREAM_LANDSLIDE_SCRAPE
	_landslide_scrape_player.volume_db = -8.0
	add_child(_landslide_scrape_player)

	_hell_fx_player = AudioStreamPlayer.new()
	_hell_fx_player.name = "HellTransitionFXPlayer"
	_hell_fx_player.bus = &"SFX"
	_hell_fx_player.volume_db = -6.0
	add_child(_hell_fx_player)

	# Start initial Normal Land audio
	_active_music_player.stream = STREAM_NORMAL_MUSIC
	_active_music_player.volume_db = normal_music_volume_db
	if is_inside_tree():
		_active_music_player.play()

	_active_ambience_player.stream = STREAM_NORMAL_AMBIENCE
	_active_ambience_player.volume_db = normal_ambience_volume_db
	if is_inside_tree():
		_active_ambience_player.play()

func _make_cloud_band_sprite(node_name: String, tex: Texture2D, scale_val: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = node_name
	spr.texture = tex
	spr.centered = false
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	var tex_h: float = float(tex.get_height()) if tex else 384.0
	spr.region_rect = Rect2(0.0, 0.0, 2600.0, tex_h)
	spr.scale = scale_val
	spr.modulate = Color(1.0, 1.0, 1.0, 0.0)
	spr.visible = false
	return spr

func _init_transition_overlays() -> void:
	if is_instance_valid(_overlay_layer):
		return

	# Behind vehicle/world (layer -1) but in front of sky ParallaxBackground (-100)
	_cloud_back_layer = CanvasLayer.new()
	_cloud_back_layer.name = "HeavenAscentCloudBackLayer"
	_cloud_back_layer.layer = -1
	_cloud_far_sprite = _make_cloud_band_sprite("FarCloudBand", TEX_HEAVEN_CLOUD_FAR, Vector2(1.45, 1.35))
	_cloud_far_sprite.position = Vector2(-320.0, -40.0)
	_cloud_back_layer.add_child(_cloud_far_sprite)
	_cloud_mid_sprite = _make_cloud_band_sprite("MidCloudBand", TEX_HEAVEN_CLOUD_MID, Vector2(1.30, 1.25))
	_cloud_mid_sprite.position = Vector2(-320.0, 40.0)
	_cloud_back_layer.add_child(_cloud_mid_sprite)
	add_child(_cloud_back_layer)

	# In front of vehicle/world (layer 3) so the car visibly flies between cloud layers
	_cloud_front_layer = CanvasLayer.new()
	_cloud_front_layer.name = "HeavenAscentCloudFrontLayer"
	_cloud_front_layer.layer = 3
	_cloud_near_sprite = _make_cloud_band_sprite("NearCloudBand", TEX_HEAVEN_CLOUD_NEAR, Vector2(1.35, 1.30))
	_cloud_near_sprite.position = Vector2(-320.0, 100.0)
	_cloud_front_layer.add_child(_cloud_near_sprite)
	add_child(_cloud_front_layer)
	
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "TransitionOverlayLayer"
	_overlay_layer.layer = 5 # Below HUD (10), above world (0) and Near clouds (3)

	_heaven_ascent_fog = ColorRect.new()
	_heaven_ascent_fog.name = "HeavenAscentFogOverlay"
	_heaven_ascent_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heaven_ascent_fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_heaven_ascent_fog.color = Color.WHITE
	var fog_mat := ShaderMaterial.new()
	fog_mat.shader = SHADER_HEAVEN_ASCENT_FOG
	fog_mat.set_shader_parameter("fog_density", 0.0)
	fog_mat.set_shader_parameter("time_offset", 0.0)
	fog_mat.set_shader_parameter("warmth", 0.0)
	_heaven_ascent_fog.material = fog_mat
	_heaven_ascent_fog.visible = false
	_overlay_layer.add_child(_heaven_ascent_fog)

	_heaven_god_rays = TextureRect.new()
	_heaven_god_rays.name = "HeavenAscentGodRays"
	_heaven_god_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heaven_god_rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_heaven_god_rays.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_heaven_god_rays.stretch_mode = TextureRect.STRETCH_SCALE
	_heaven_god_rays.texture = TEX_HEAVEN_GOD_RAYS
	var rays_mat := CanvasItemMaterial.new()
	rays_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_heaven_god_rays.material = rays_mat
	_heaven_god_rays.modulate = Color(1.0, 0.94, 0.72, 0.0)
	_heaven_god_rays.visible = false
	_overlay_layer.add_child(_heaven_god_rays)
	
	_heaven_golden_flash = ColorRect.new()
	_heaven_golden_flash.name = "HeavenGoldenFlash"
	_heaven_golden_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heaven_golden_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_heaven_golden_flash.color = Color(1.0, 0.95, 0.75, 0.0)
	_heaven_golden_flash.material = _make_radial_mask_material(false, 1.1)
	_heaven_golden_flash.visible = false
	_overlay_layer.add_child(_heaven_golden_flash)
	
	_hell_darkness_vignette = ColorRect.new()
	_hell_darkness_vignette.name = "HellDarknessVignette"
	_hell_darkness_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hell_darkness_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hell_darkness_vignette.color = Color(0.12, 0.02, 0.02, 0.0)
	_hell_darkness_vignette.material = _make_radial_mask_material(true, 0.85)
	_hell_darkness_vignette.visible = false
	_overlay_layer.add_child(_hell_darkness_vignette)
	
	_cloud_tunnel_overlay = ColorRect.new()
	_cloud_tunnel_overlay.name = "CloudTunnelOverlay"
	_cloud_tunnel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloud_tunnel_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cloud_tunnel_overlay.color = Color(0.95, 0.98, 1.0, 0.0)
	_cloud_tunnel_overlay.material = _make_radial_mask_material(false, 1.3)
	_cloud_tunnel_overlay.visible = false
	_overlay_layer.add_child(_cloud_tunnel_overlay)
	
	_geyser_escape_flash = ColorRect.new()
	_geyser_escape_flash.name = "GeyserEscapeFlash"
	_geyser_escape_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_geyser_escape_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_geyser_escape_flash.color = Color(1.0, 0.45, 0.15, 0.0)
	_geyser_escape_flash.material = _make_radial_mask_material(true, 0.7)
	_geyser_escape_flash.visible = false
	_overlay_layer.add_child(_geyser_escape_flash)

	_hell_heat_shimmer_overlay = ColorRect.new()
	_hell_heat_shimmer_overlay.name = "HellHeatShimmerOverlay"
	_hell_heat_shimmer_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hell_heat_shimmer_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hell_heat_shimmer_overlay.color = Color(1.0, 1.0, 1.0, 1.0)
	var shimmer_mat := ShaderMaterial.new()
	shimmer_mat.shader = SHADER_HEAT_DISTORTION
	shimmer_mat.set_shader_parameter("distortion_strength", 0.0)
	_hell_heat_shimmer_overlay.material = shimmer_mat
	_hell_heat_shimmer_overlay.visible = false
	_overlay_layer.add_child(_hell_heat_shimmer_overlay)

	_lava_chase_edge_glow = TextureRect.new()
	_lava_chase_edge_glow.name = "LavaChaseEdgeGlow"
	_lava_chase_edge_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lava_chase_edge_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lava_chase_edge_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lava_chase_edge_glow.stretch_mode = TextureRect.STRETCH_SCALE
	var edge_grad := Gradient.new()
	edge_grad.set_color(0, Color(1.0, 0.28, 0.04, 0.65))
	edge_grad.add_point(0.18, Color(1.0, 0.16, 0.02, 0.24))
	edge_grad.set_color(edge_grad.get_point_count() - 1, Color(1.0, 0.10, 0.0, 0.0))
	var edge_tex := GradientTexture2D.new()
	edge_tex.gradient = edge_grad
	edge_tex.fill_from = Vector2(0.0, 0.5)
	edge_tex.fill_to = Vector2(0.45, 0.5)
	_lava_chase_edge_glow.texture = edge_tex
	_lava_chase_edge_glow.modulate.a = 0.0
	_lava_chase_edge_glow.visible = false
	_overlay_layer.add_child(_lava_chase_edge_glow)

	add_child(_overlay_layer)

	# Top-most plain solid black blackout layer for the 2.0s Hell spawn hold
	_hell_black_layer = CanvasLayer.new()
	_hell_black_layer.name = "HellBlackoutOverlayLayer"
	_hell_black_layer.layer = 14
	_hell_black_overlay = ColorRect.new()
	_hell_black_overlay.name = "HellBlackOverlay"
	_hell_black_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hell_black_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hell_black_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_hell_black_overlay.visible = false
	_hell_black_layer.add_child(_hell_black_overlay)
	add_child(_hell_black_layer)

## Builds a ShaderMaterial that reshapes a flat ColorRect flash into a radial mask: edge-weighted
## (dark/danger closing in from the screen's rim, used for Hell's descent and the geyser eruption)
## or center-weighted (a radiant glow blooming outward, used for Heaven's light and the cloud
## tunnel). Purely a spatial reshape of the existing tweened alpha — no other transition code
## needs to change.
func _make_radial_mask_material(edge_weighted: bool, falloff_softness: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/shaders/screen_radial_mask.gdshader")
	mat.set_shader_parameter("edge_weighted", edge_weighted)
	mat.set_shader_parameter("falloff_softness", falloff_softness)
	return mat

var _cached_vehicle_ref: Node = null
var _bound_terrain_gen: TerrainGenerator = null
var _last_scenery_vp_size: Vector2 = Vector2.ZERO
var _last_scenery_zoom_mult: float = -1.0

## Lazily finds the active vehicle via its "vehicle" group membership (set in
## VehicleController._ready), mirroring the lookup pattern already used for follow_camera.
func _get_vehicle() -> Node:
	if is_instance_valid(_cached_vehicle_ref):
		return _cached_vehicle_ref
	if is_inside_tree():
		# The "vehicle" group also contains the wheel RigidBody2Ds, so match on a method only
		# the vehicle body itself defines rather than assuming group-list ordering.
		for n in get_tree().get_nodes_in_group("vehicle"):
			if n.has_method("flash_realm_tint"):
				_cached_vehicle_ref = n
				break
	return _cached_vehicle_ref

func _resolve_environment_references() -> void:
	if not follow_camera and is_inside_tree():
		var tree_root := get_tree().root
		if tree_root:
			var cam = tree_root.find_child("FollowCamera", true, false)
			if is_instance_valid(cam) and cam is FollowCamera:
				follow_camera = cam
	# Check direct children first (e.g. when instantiated from BiomeEnvironmentHost.tscn)
	if not normal_environment:
		var cand: Node = get_node_or_null("ParallaxEnvironment")
		if cand and is_instance_valid(cand) and not cand.is_queued_for_deletion():
			normal_environment = cand
		elif get_parent():
			var p_cand: Node = get_parent().find_child("ParallaxEnvironment", true, false)
			if p_cand and is_instance_valid(p_cand) and not p_cand.is_queued_for_deletion():
				normal_environment = p_cand
		if not normal_environment:
			var normal_packed: PackedScene = load("res://scenes/environment/ParallaxEnvironment.tscn")
			if normal_packed:
				normal_environment = normal_packed.instantiate()
				add_child(normal_environment)

	if not heaven_environment:
		var cand: Node = get_node_or_null("HeavenEnvironment")
		if cand and is_instance_valid(cand) and not cand.is_queued_for_deletion():
			heaven_environment = cand
		elif get_parent():
			var p_cand: Node = get_parent().find_child("HeavenEnvironment", true, false)
			if p_cand and is_instance_valid(p_cand) and not p_cand.is_queued_for_deletion():
				heaven_environment = p_cand
		if not heaven_environment:
			var heaven_packed: PackedScene = load("res://scenes/environment/heaven/HeavenEnvironment.tscn")
			if heaven_packed:
				heaven_environment = heaven_packed.instantiate()
				add_child(heaven_environment)

	if not hell_environment:
		var cand: Node = get_node_or_null("HellEnvironment")
		if cand and is_instance_valid(cand) and not cand.is_queued_for_deletion():
			hell_environment = cand
		elif get_parent():
			var p_cand: Node = get_parent().find_child("HellEnvironment", true, false)
			if p_cand and is_instance_valid(p_cand) and not p_cand.is_queued_for_deletion():
				hell_environment = p_cand
		if not hell_environment:
			var hell_packed: PackedScene = load("res://scenes/environment/hell/HellEnvironment.tscn")
			if hell_packed:
				hell_environment = hell_packed.instantiate()
				add_child(hell_environment)

	# If terrain_generator is not wired, search under parent or scene tree
	if not terrain_generator:
		var parent_node := get_parent()
		if parent_node:
			terrain_generator = parent_node.find_child("TerrainGenerator", true, false) as TerrainGenerator

func _bind_terrain_generator_signals() -> void:
	if not is_instance_valid(terrain_generator):
		return
	if terrain_generator.has_signal("landslide_collapse_entered") and not terrain_generator.landslide_collapse_entered.is_connected(_on_landslide_collapse_entered):
		terrain_generator.landslide_collapse_entered.connect(_on_landslide_collapse_entered)
	if terrain_generator.has_signal("lava_river_entered") and not terrain_generator.lava_river_entered.is_connected(_on_lava_river_entered):
		terrain_generator.lava_river_entered.connect(_on_lava_river_entered)
	if terrain_generator.has_signal("heaven_exit_approach_entered") and not terrain_generator.heaven_exit_approach_entered.is_connected(_on_heaven_exit_approach_entered):
		terrain_generator.heaven_exit_approach_entered.connect(_on_heaven_exit_approach_entered)
	if terrain_generator.has_signal("heaven_exit_break_entered") and not terrain_generator.heaven_exit_break_entered.is_connected(_on_heaven_exit_break_entered):
		terrain_generator.heaven_exit_break_entered.connect(_on_heaven_exit_break_entered)
	if terrain_generator.has_signal("hell_exit_lava_started") and not terrain_generator.hell_exit_lava_started.is_connected(_on_hell_exit_lava_started):
		terrain_generator.hell_exit_lava_started.connect(_on_hell_exit_lava_started)
	if terrain_generator.has_signal("hell_exit_lava_stopped") and not terrain_generator.hell_exit_lava_stopped.is_connected(_on_hell_exit_lava_stopped):
		terrain_generator.hell_exit_lava_stopped.connect(_on_hell_exit_lava_stopped)
	if terrain_generator.has_signal("lethal_lava_entered") and not terrain_generator.lethal_lava_entered.is_connected(_on_lethal_lava_entered_cue):
		terrain_generator.lethal_lava_entered.connect(_on_lethal_lava_entered_cue)

func _apply_initial_visual_state() -> void:
	activate_biome_exclusive(WorldCycleSchedule.BiomeType.NORMAL_LAND)

## Safe profile resolver providing cosmetic fallback without breaking physics
func _get_safe_profile(requested_profile: Resource) -> Resource:
	if requested_profile != null:
		return requested_profile
	if normal_terrain_profile != null:
		return normal_terrain_profile
	# Ultimate fallback: generate dynamic fallback profile
	var fallback := BiomeTerrainProfile.create_normal_land_profile()
	return fallback

## Authoritative, mutually exclusive biome activation.
## Exactly ONE environment root is active/visible; the other two are completely hidden and stopped.
func activate_biome_exclusive(target_biome: int) -> void:
	current_biome = target_biome
	var is_normal: bool = (target_biome == WorldCycleSchedule.BiomeType.NORMAL_LAND)
	var is_heaven: bool = (target_biome == WorldCycleSchedule.BiomeType.HEAVEN)
	var is_hell: bool = (target_biome == WorldCycleSchedule.BiomeType.HELL)

	_set_hierarchy_active(normal_environment, is_normal)
	_set_hierarchy_active(heaven_environment, is_heaven)
	_set_hierarchy_active(hell_environment, is_hell)

	if terrain_generator and is_instance_valid(terrain_generator):
		terrain_generator.cull_outgoing_decorations(target_biome)
		match target_biome:
			WorldCycleSchedule.BiomeType.HEAVEN:
				terrain_generator.active_terrain_profile = _get_safe_profile(heaven_terrain_profile)
			WorldCycleSchedule.BiomeType.HELL:
				terrain_generator.active_terrain_profile = _get_safe_profile(hell_terrain_profile)
			_:
				terrain_generator.active_terrain_profile = _get_safe_profile(normal_terrain_profile)

## Recursively toggles visibility, processes, particle emissions, and animations for an environment root
func _set_hierarchy_active(root_node: Node, active: bool) -> void:
	if not is_instance_valid(root_node) or root_node.is_queued_for_deletion():
		return

	if root_node.has_method("set_environment_active"):
		root_node.set_environment_active(active)
		if root_node == heaven_environment:
			return
	else:
		if "visible" in root_node:
			root_node.visible = active
		root_node.set_process(active)
		root_node.set_physics_process(active)

	_recursive_walk_active(root_node, active)

func _recursive_walk_active(node: Node, active: bool) -> void:
	var qm := get_node_or_null("/root/QualityManager")
	var is_low_tier: bool = qm != null and qm.has_method("is_low") and qm.is_low()
	for child in node.get_children():
		if child is CanvasItem:
			child.visible = active and not (is_low_tier and child.is_in_group(&"qm_low_hidden_parallax"))
			child.modulate.a = 1.0 if active else 0.0
		elif child is CanvasLayer:
			child.visible = active

		if child is CPUParticles2D or child is GPUParticles2D:
			child.emitting = active

		if child is AnimatedSprite2D:
			if active:
				child.play()
			else:
				child.pause()

		child.set_process(active)
		child.set_physics_process(active)

		if child.get_child_count() > 0:
			_recursive_walk_active(child, active)

## Sets visual opacity and automatically enables/disables processes and emitters (delegates to exclusive activation)
func _set_environment_opacity(env: Node, alpha: float) -> void:
	if not is_instance_valid(env) or env.is_queued_for_deletion():
		return
	var is_visible := alpha > 0.5
	_set_hierarchy_active(env, is_visible)

## Handles state transition from BiomeProgressionController
func _on_progression_state_changed(old_state: int, new_state: int, state_info: Dictionary) -> void:
	current_world_state = new_state
	is_in_transition = state_info.get("is_transition", false)
	var target_biome: int = state_info.get("active_biome", state_info.get("biome", 0))

	# While the Hell landslide -> lava melt -> blackout sequence owns the screen,
	# never cut abruptly or cancel on micro-oscillations near 700m.
	if _hell_phase != HellTransitionPhase.NONE:
		return

	# In Recurring Endless mode or Branching mode, resolve directly from active_biome
	if progression_controller and progression_controller.schedule and (
		progression_controller.schedule.schedule_mode == WorldCycleSchedule.ScheduleMode.BRANCHING_1000M or
		progression_controller.schedule.schedule_mode == WorldCycleSchedule.ScheduleMode.RECURRING_900M
	):
		if new_state == WorldCycleSchedule.WorldState.LANDSLIDE_TO_HELL:
			var veh_ls := _get_vehicle()
			if is_instance_valid(veh_ls):
				_begin_hell_landslide_sequence(int(state_info.get("cycle_index", 0)))
			return
		match target_biome:
			WorldCycleSchedule.BiomeType.HEAVEN:
				_enter_heaven_state()
			WorldCycleSchedule.BiomeType.HELL:
				var local_d: float = float(state_info.get("biome_local_distance", 999.0))
				if local_d < 26.0 and is_instance_valid(_get_vehicle()):
					_begin_hell_landslide_sequence(int(state_info.get("cycle_index", 0)))
				else:
					_enter_hell_state()
			WorldCycleSchedule.BiomeType.NORMAL_LAND:
				_enter_normal_land_state()
		return

	match new_state:
		WorldCycleSchedule.WorldState.NORMAL_LAND_1, WorldCycleSchedule.WorldState.NORMAL_LAND_2, \
		WorldCycleSchedule.WorldState.NORMAL_APPROACH, WorldCycleSchedule.WorldState.RAMP_WARNING, \
		WorldCycleSchedule.WorldState.NORMAL_MERGE:
			_enter_normal_land_state()

		WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HEAVEN, WorldCycleSchedule.WorldState.NORMAL_TO_HEAVEN_PORTAL:
			_enter_transition_to_heaven()

		WorldCycleSchedule.WorldState.HEAVEN_ENTRY, WorldCycleSchedule.WorldState.HEAVEN, WorldCycleSchedule.WorldState.HEAVEN_ACTIVE:
			_enter_heaven_state()

		WorldCycleSchedule.WorldState.TRANSITION_HEAVEN_TO_NORMAL:
			_enter_transition_from_heaven()

		WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HELL, WorldCycleSchedule.WorldState.HEAVEN_TO_HELL_PORTAL:
			_enter_transition_to_hell()

		WorldCycleSchedule.WorldState.HELL_ENTRY, WorldCycleSchedule.WorldState.HELL, WorldCycleSchedule.WorldState.HELL_ACTIVE:
			_enter_hell_state()

		WorldCycleSchedule.WorldState.TRANSITION_HELL_TO_NORMAL, WorldCycleSchedule.WorldState.HELL_TO_NORMAL_PORTAL:
			_enter_transition_from_hell()

		WorldCycleSchedule.WorldState.EXIT_TRANSITION:
			if state_info.get("from_biome", -1) == WorldCycleSchedule.BiomeType.HEAVEN:
				_enter_transition_from_heaven()
			else:
				_enter_transition_from_hell()

## Transition progress update (no visual opacity crossfades — atomic portal switching only)
func _on_transition_progress_updated(progress: float, _transition_state: int) -> void:
	current_transition_progress = progress

# ----------------------------------------------------
# State Entry Handlers
# ----------------------------------------------------

## Explicitly activates the visual and audio state for a specific biome
func apply_biome_state(biome_type: int) -> void:
	match biome_type:
		WorldCycleSchedule.BiomeType.HEAVEN:
			_enter_heaven_state()
		WorldCycleSchedule.BiomeType.HELL:
			_enter_hell_state()
		_:
			_enter_normal_land_state()

func _enter_normal_land_state() -> void:
	if _heaven_exit_phase == HeavenExitPhase.BREAK_FALL and not _heaven_exit_swap_done:
		return
	_abort_heaven_ascent_transition()
	_last_spawned_ramp_state = -1
	activate_biome_exclusive(WorldCycleSchedule.BiomeType.NORMAL_LAND)

	# Reset transition overlays
	if is_instance_valid(_heaven_golden_flash):
		_heaven_golden_flash.color.a = 0.0
	if is_instance_valid(_hell_darkness_vignette):
		_hell_darkness_vignette.color.a = 0.0
	if is_instance_valid(_cloud_tunnel_overlay):
		_cloud_tunnel_overlay.color.a = 0.0
	if is_instance_valid(_geyser_escape_flash):
		_geyser_escape_flash.color.a = 0.0
	_stop_lava_chase_warning()

	crossfade_music(STREAM_NORMAL_MUSIC, normal_music_volume_db, music_crossfade_duration)
	crossfade_ambience(STREAM_NORMAL_AMBIENCE, normal_ambience_volume_db, ambience_crossfade_duration)
	biome_transition_completed.emit(current_biome)

func _should_spawn_sequential_ramps() -> bool:
	if not auto_spawn_transition_ramps or not terrain_generator:
		return false
	if terrain_generator.enable_branching_encounters:
		return false
	if progression_controller and progression_controller.schedule:
		if progression_controller.schedule.schedule_mode == WorldCycleSchedule.ScheduleMode.BRANCHING_1000M:
			return false
		if progression_controller.schedule.schedule_mode == WorldCycleSchedule.ScheduleMode.RECURRING_900M:
			return false
	return true

func _enter_transition_to_heaven() -> void:
	current_biome = WorldCycleSchedule.BiomeType.HEAVEN
	if terrain_generator and is_instance_valid(terrain_generator):
		terrain_generator.active_terrain_profile = _get_safe_profile(heaven_terrain_profile)
	biome_transition_started.emit(current_biome, WorldCycleSchedule.BiomeType.HEAVEN, WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HEAVEN)
	
	# Spawn Transition Ramp 1: Normal Land -> Heaven (sequential mode only)
	if _should_spawn_sequential_ramps() and _last_spawned_ramp_state != WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HEAVEN:
		_last_spawned_ramp_state = WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HEAVEN
		var heaven_prof := _get_safe_profile(heaven_terrain_profile)
		terrain_generator.spawn_transition_ramp(
			TerrainSegment.SegmentType.RAMP_NORMAL_TO_HEAVEN,
			1200.0, -100.0, 95.0, 0.0, heaven_prof
		)

	# Play celestial entry chime stinger
	if _stinger_player and STREAM_HEAVEN_STINGER and is_inside_tree():
		_stinger_player.stream = STREAM_HEAVEN_STINGER
		_stinger_player.volume_db = -8.0
		_stinger_player.play()

	# Heaven Ascent Golden Light presentation (Phase 5)
	if is_instance_valid(_heaven_golden_flash):
		var tw := _create_overlay_tween()
		tw.tween_property(_heaven_golden_flash, "color:a", 0.32, 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_heaven_golden_flash, "color:a", 0.0, 1.3).set_trans(Tween.TRANS_SINE)

	if is_instance_valid(_hell_darkness_vignette):
		_hell_darkness_vignette.color.a = 0.0

func _get_heaven_cycle_offset_m(dist_m: float) -> float:
	var safe_d: float = maxf(0.0, dist_m)
	if safe_d < 300.0:
		return safe_d
	var u: float = fposmod(safe_d - 300.0, 1000.0)
	if u < 300.0:
		return 300.0 + u
	if u >= 700.0:
		return u - 700.0
	return -1.0

func _should_run_cloud_ascent_transition() -> bool:
	if not progression_controller or not progression_controller.schedule:
		return false
	if progression_controller.schedule.schedule_mode != WorldCycleSchedule.ScheduleMode.RECURRING_900M:
		return false
	if _heaven_swap_done and current_biome == WorldCycleSchedule.BiomeType.HEAVEN:
		return false
	var cycle_pos: float = _get_heaven_cycle_offset_m(progression_controller.current_cumulative_distance)
	if cycle_pos < 295.0 or cycle_pos >= 340.0:
		return false
	var veh := _get_vehicle()
	if not is_instance_valid(veh):
		return false
	if veh is RigidBody2D and (veh as RigidBody2D).freeze:
		return false
	return true

func _enter_heaven_state() -> void:
	_last_spawned_ramp_state = -1
	if _heaven_phase != HeavenTransitionPhase.NONE:
		return
	if _should_run_cloud_ascent_transition():
		_begin_heaven_ascent_transition()
		return
	activate_biome_exclusive(WorldCycleSchedule.BiomeType.HEAVEN)
	crossfade_music(STREAM_HEAVEN_MUSIC, heaven_music_volume_db, music_crossfade_duration)
	crossfade_ambience(STREAM_HEAVEN_AMBIENCE, heaven_ambience_volume_db, ambience_crossfade_duration)
	biome_transition_completed.emit(current_biome)

func _begin_heaven_ascent_transition() -> void:
	_heaven_phase = HeavenTransitionPhase.ASCENT_CLIMB
	_heaven_swap_done = false
	_heaven_audio_swap_synced = false
	_heaven_phase_timer = 0.0
	_heaven_fog_density = 0.0
	_heaven_fog_shader_time = 0.0
	_heaven_cam_tracking_ready = false
	is_in_transition = true

	var veh := _get_vehicle()
	if is_instance_valid(veh):
		if veh.has_method("begin_heaven_ascent"):
			veh.begin_heaven_ascent()
		if veh is Node2D:
			_heaven_launch_y = (veh as Node2D).global_position.y
		if veh is RigidBody2D:
			_heaven_launch_vy = minf((veh as RigidBody2D).linear_velocity.y, -380.0)
		else:
			_heaven_launch_vy = -650.0
	else:
		_heaven_launch_y = 0.0
		_heaven_launch_vy = -650.0

	_heaven_expected_crest_time = clampf(-_heaven_launch_vy / 980.0, 0.50, 1.35)
	_heaven_expected_rise = maxf(100.0, (_heaven_launch_vy * _heaven_launch_vy) / (2.0 * 980.0))

	if is_instance_valid(follow_camera) and follow_camera.has_method("trigger_heaven_ascent_climb"):
		follow_camera.trigger_heaven_ascent_climb()

	_start_ascent_wind()
	biome_transition_started.emit(current_biome, WorldCycleSchedule.BiomeType.HEAVEN, WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HEAVEN)

func _execute_heaven_biome_swap() -> void:
	_heaven_swap_done = true
	_heaven_phase = HeavenTransitionPhase.SWAP_HOLD
	_heaven_phase_timer = 0.0

	# Atomic swap happens strictly while fog/cloud mist obscures the viewport
	activate_biome_exclusive(WorldCycleSchedule.BiomeType.HEAVEN)

	# Sync music & ambience crossfade start to the exact visual swap moment
	_heaven_audio_swap_synced = true
	crossfade_music(STREAM_HEAVEN_MUSIC, heaven_music_volume_db, music_crossfade_duration)
	crossfade_ambience(STREAM_HEAVEN_AMBIENCE, heaven_ambience_volume_db, ambience_crossfade_duration)

	# Secondary golden warmth highlight + chimes at the climb crest
	play_stinger(STREAM_HEAVEN_STINGER, -7.0)
	if is_instance_valid(_heaven_golden_flash):
		var tw := _create_overlay_tween()
		tw.tween_property(_heaven_golden_flash, "color:a", 0.26, 0.25).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_heaven_golden_flash, "color:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
	var veh := _get_vehicle()
	if is_instance_valid(veh):
		veh.flash_realm_tint(Color(1.25, 1.18, 0.82, 1.0))

func _finish_heaven_ascent_transition() -> void:
	_heaven_phase = HeavenTransitionPhase.NONE
	_heaven_fog_density = 0.0
	is_in_transition = false
	_apply_transition_cloud_alphas(0.0, 0.0, 0.0, 0.0)
	_apply_heaven_fog_shader(0.0, 0.0)
	if is_instance_valid(_heaven_god_rays):
		_heaven_god_rays.modulate.a = 0.0
		_heaven_god_rays.visible = false
	if is_instance_valid(follow_camera) and follow_camera.has_method("end_heaven_ascent_climb"):
		follow_camera.end_heaven_ascent_climb()
	_fade_out_ascent_wind(0.35)
	biome_transition_completed.emit(current_biome)

func _abort_heaven_ascent_transition() -> void:
	_heaven_phase = HeavenTransitionPhase.NONE
	_heaven_swap_done = false
	_heaven_audio_swap_synced = false
	_heaven_phase_timer = 0.0
	_heaven_fog_density = 0.0
	_heaven_cam_tracking_ready = false
	_heaven_god_rays_alpha = 0.0
	_apply_transition_cloud_alphas(0.0, 0.0, 0.0, 0.0)
	_apply_heaven_fog_shader(0.0, 0.0)
	if is_instance_valid(_heaven_god_rays):
		_heaven_god_rays.modulate.a = 0.0
		_heaven_god_rays.visible = false
	if is_instance_valid(follow_camera) and follow_camera.has_method("end_heaven_ascent_climb"):
		follow_camera.end_heaven_ascent_climb()
	var veh := _get_vehicle()
	if is_instance_valid(veh) and veh.has_method("end_heaven_ascent"):
		veh.end_heaven_ascent()
	_stop_ascent_wind_immediate()

func _start_ascent_wind() -> void:
	if not is_instance_valid(_ascent_wind_player) or not STREAM_ASCENT_WIND_OK():
		return
	if _ascent_wind_tween and _ascent_wind_tween.is_valid():
		_ascent_wind_tween.kill()
	_ascent_wind_player.volume_db = -32.0
	if is_inside_tree():
		_ascent_wind_player.play()
	_ascent_wind_tween = create_tween()
	_ascent_wind_tween.tween_property(_ascent_wind_player, "volume_db", -8.0, 0.28).set_trans(Tween.TRANS_SINE)

func STREAM_ASCENT_WIND_OK() -> bool:
	return is_instance_valid(STREAM_HEAVEN_ASCENT_WIND)

func _fade_out_ascent_wind(duration: float) -> void:
	if not is_instance_valid(_ascent_wind_player) or not _ascent_wind_player.playing:
		return
	if _ascent_wind_tween and _ascent_wind_tween.is_valid():
		_ascent_wind_tween.kill()
	_ascent_wind_tween = create_tween()
	_ascent_wind_tween.tween_property(_ascent_wind_player, "volume_db", -60.0, duration).set_trans(Tween.TRANS_SINE)
	_ascent_wind_tween.tween_callback(func():
		if is_instance_valid(_ascent_wind_player):
			_ascent_wind_player.stop()
	)

func _stop_ascent_wind_immediate() -> void:
	if _ascent_wind_tween and _ascent_wind_tween.is_valid():
		_ascent_wind_tween.kill()
	if is_instance_valid(_ascent_wind_player):
		_ascent_wind_player.stop()
		_ascent_wind_player.volume_db = -60.0

func _apply_heaven_fog_shader(density: float, warmth: float) -> void:
	if not is_instance_valid(_heaven_ascent_fog):
		return
	_heaven_ascent_fog.visible = density > 0.002
	var mat := _heaven_ascent_fog.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("fog_density", clampf(density, 0.0, 1.0))
		mat.set_shader_parameter("time_offset", _heaven_fog_shader_time)
		mat.set_shader_parameter("warmth", clampf(warmth, 0.0, 1.0))

func _apply_transition_cloud_alphas(far_a: float, mid_a: float, near_a: float, climb_prog: float) -> void:
	if is_instance_valid(_cloud_far_sprite):
		_cloud_far_sprite.visible = far_a > 0.004
		_cloud_far_sprite.modulate.a = clampf(far_a, 0.0, 1.0)
		_cloud_far_sprite.position.y = lerpf(-60.0, 80.0, clampf(climb_prog, 0.0, 1.4)) + _heaven_far_scroll.y
	if is_instance_valid(_cloud_mid_sprite):
		_cloud_mid_sprite.visible = mid_a > 0.004
		_cloud_mid_sprite.modulate.a = clampf(mid_a, 0.0, 1.0)
		_cloud_mid_sprite.position.y = lerpf(-20.0, 180.0, clampf(climb_prog, 0.0, 1.4)) + _heaven_mid_scroll.y
	if is_instance_valid(_cloud_near_sprite):
		_cloud_near_sprite.visible = near_a > 0.004
		_cloud_near_sprite.modulate.a = clampf(near_a, 0.0, 1.0)
		_cloud_near_sprite.position.y = lerpf(40.0, 260.0, clampf(climb_prog, 0.0, 1.4)) + _heaven_near_scroll.y

func _update_heaven_cloud_parallax(delta: float) -> void:
	var ref_pos := Vector2.ZERO
	if is_instance_valid(follow_camera):
		ref_pos = follow_camera.global_position
	else:
		var veh := _get_vehicle()
		if is_instance_valid(veh) and veh is Node2D:
			ref_pos = (veh as Node2D).global_position
	if not _heaven_cam_tracking_ready:
		_heaven_last_cam_pos = ref_pos
		_heaven_cam_tracking_ready = true
	var cam_delta := ref_pos - _heaven_last_cam_pos
	_heaven_last_cam_pos = ref_pos

	_heaven_far_scroll.x = fposmod(_heaven_far_scroll.x + cam_delta.x * 0.14 + 18.0 * delta, 768.0)
	_heaven_mid_scroll.x = fposmod(_heaven_mid_scroll.x + cam_delta.x * 0.36 + 44.0 * delta, 768.0)
	_heaven_near_scroll.x = fposmod(_heaven_near_scroll.x + cam_delta.x * 0.78 + 92.0 * delta, 768.0)

	_heaven_far_scroll.y = clampf(_heaven_far_scroll.y - cam_delta.y * 0.06, -90.0, 90.0)
	_heaven_mid_scroll.y = clampf(_heaven_mid_scroll.y - cam_delta.y * 0.14, -140.0, 140.0)
	_heaven_near_scroll.y = clampf(_heaven_near_scroll.y - cam_delta.y * 0.24, -180.0, 180.0)

	if is_instance_valid(_cloud_far_sprite):
		_cloud_far_sprite.region_rect.position.x = _heaven_far_scroll.x
	if is_instance_valid(_cloud_mid_sprite):
		_cloud_mid_sprite.region_rect.position.x = _heaven_mid_scroll.x
	if is_instance_valid(_cloud_near_sprite):
		_cloud_near_sprite.region_rect.position.x = _heaven_near_scroll.x

func _update_heaven_approach_clouds(delta: float) -> void:
	if not progression_controller or not progression_controller.schedule:
		return
	if progression_controller.schedule.schedule_mode != WorldCycleSchedule.ScheduleMode.RECURRING_900M:
		return
	if current_biome != WorldCycleSchedule.BiomeType.NORMAL_LAND:
		if is_instance_valid(_cloud_far_sprite) and _cloud_far_sprite.visible:
			_apply_transition_cloud_alphas(0.0, 0.0, 0.0, 0.0)
		return
	var cycle_pos: float = _get_heaven_cycle_offset_m(progression_controller.current_cumulative_distance)
	if cycle_pos >= 150.0 and cycle_pos < 300.0:
		var t_app: float = clampf((cycle_pos - 150.0) / 140.0, 0.0, 1.0)
		_update_heaven_cloud_parallax(delta)
		_apply_transition_cloud_alphas(t_app * 0.26, 0.0, 0.0, 0.0)
	else:
		if is_instance_valid(_cloud_far_sprite) and _cloud_far_sprite.visible:
			_apply_transition_cloud_alphas(0.0, 0.0, 0.0, 0.0)

## Phones: only the road and vehicle come closer. The scenery keeps its normal size and height on the
## screen (as in Survival); zoomed as well, the hills and trees would sink behind the road.
func _keep_scenery_size_on_phones() -> void:
	if not is_instance_valid(follow_camera) or not is_inside_tree():
		return
	var vp_size := get_viewport().get_visible_rect().size
	var zoom_mult := follow_camera.get_phone_zoom_mult()
	if vp_size.is_equal_approx(_last_scenery_vp_size) and is_equal_approx(zoom_mult, _last_scenery_zoom_mult):
		return
	_last_scenery_vp_size = vp_size
	_last_scenery_zoom_mult = zoom_mult
	var wanted := Vector2.ONE / zoom_mult
	for env in [normal_environment, heaven_environment, hell_environment]:
		if is_instance_valid(env) and env is ParallaxBackground and not env.scale.is_equal_approx(wanted):
			env.scale = wanted

func _process(delta: float) -> void:
	_keep_scenery_size_on_phones()
	if terrain_generator != _bound_terrain_gen:
		_bound_terrain_gen = terrain_generator
		_bind_terrain_generator_signals()

	if _hell_phase != HellTransitionPhase.NONE:
		_process_hell_landslide_transition(delta)

	if _heaven_exit_phase != HeavenExitPhase.NONE:
		_process_heaven_exit_transition(delta)

	_update_lava_chase_edge_pulse(delta)
	for ov in [_heaven_golden_flash, _hell_darkness_vignette, _cloud_tunnel_overlay, _geyser_escape_flash]:
		if is_instance_valid(ov):
			var want_vis: bool = ov.color.a > 0.002
			if ov.visible != want_vis:
				ov.visible = want_vis

	if _heaven_phase == HeavenTransitionPhase.NONE:
		_update_heaven_approach_clouds(delta)
		return

	_heaven_fog_shader_time += delta
	_update_heaven_cloud_parallax(delta)

	var veh := _get_vehicle()
	var veh_vy: float = veh.linear_velocity.y if (is_instance_valid(veh) and veh is RigidBody2D) else 0.0
	var veh_y: float = veh.global_position.y if (is_instance_valid(veh) and veh is Node2D) else _heaven_launch_y
	var veh_grounded: bool = bool(veh.get("is_grounded")) if (is_instance_valid(veh) and veh.get("is_grounded") != null) else false

	match _heaven_phase:
		HeavenTransitionPhase.ASCENT_CLIMB:
			_heaven_phase_timer += delta
			var time_prog: float = clampf(_heaven_phase_timer / maxf(0.35, _heaven_expected_crest_time), 0.0, 1.35)
			var alt_rise: float = maxf(0.0, _heaven_launch_y - veh_y)
			var alt_prog: float = clampf(alt_rise / maxf(80.0, _heaven_expected_rise), 0.0, 1.0)
			var climb_prog: float = maxf(time_prog, alt_prog * 0.92)
			if veh_vy >= -40.0 and _heaven_phase_timer > 0.22:
				climb_prog = maxf(climb_prog, 0.78 + (_heaven_phase_timer - 0.22) * 1.4)
			climb_prog = clampf(climb_prog, 0.0, 1.1)

			var far_a: float = lerpf(0.28, 0.85, clampf(climb_prog / 0.45, 0.0, 1.0))
			var mid_a: float = lerpf(0.0, 0.92, clampf((climb_prog - 0.12) / 0.55, 0.0, 1.0))
			var near_a: float = lerpf(0.0, 0.96, clampf((climb_prog - 0.30) / 0.55, 0.0, 1.0))
			_apply_transition_cloud_alphas(far_a, mid_a, near_a, climb_prog)

			var target_fog: float = smoothstep(0.20, 0.90, climb_prog)
			_heaven_fog_density = maxf(_heaven_fog_density, target_fog)
			if veh_vy >= 0.0 and not _heaven_swap_done:
				_heaven_fog_density = move_toward(_heaven_fog_density, 1.0, delta * 3.5)
			if progression_controller:
				var h_off: float = _get_heaven_cycle_offset_m(progression_controller.current_cumulative_distance)
				if h_off >= 345.0:
					_heaven_fog_density = 1.0
			_apply_heaven_fog_shader(_heaven_fog_density, 0.0)

			if _heaven_fog_density >= HEAVEN_SWAP_FOG_THRESHOLD and not _heaven_swap_done:
				_execute_heaven_biome_swap()

		HeavenTransitionPhase.SWAP_HOLD:
			_heaven_phase_timer += delta
			_heaven_fog_density = move_toward(_heaven_fog_density, 1.0, delta * 4.0)
			_apply_transition_cloud_alphas(0.85, 0.92, 0.95, 1.0)
			_apply_heaven_fog_shader(_heaven_fog_density, clampf(_heaven_phase_timer / 0.20, 0.0, 1.0))

			if _heaven_phase_timer >= 0.20 and (veh_vy >= 20.0 or _heaven_phase_timer >= 0.42):
				_heaven_phase = HeavenTransitionPhase.DESCENT_CLEAR
				_heaven_phase_timer = 0.0
				_fade_out_ascent_wind(0.55)
				if is_instance_valid(follow_camera) and follow_camera.has_method("end_heaven_ascent_climb"):
					follow_camera.end_heaven_ascent_climb()

		HeavenTransitionPhase.DESCENT_CLEAR:
			_heaven_phase_timer += delta
			var clear_speed: float = 1.65 if not veh_grounded else 2.8
			_heaven_fog_density = maxf(0.0, _heaven_fog_density - delta * clear_speed)
			var fade_k: float = clampf(_heaven_fog_density, 0.0, 1.0)
			_apply_transition_cloud_alphas(0.82 * fade_k, 0.88 * fade_k, 0.92 * fade_k, 1.0 + (1.0 - fade_k) * 0.35)
			_apply_heaven_fog_shader(_heaven_fog_density, 1.0)

			if is_instance_valid(_heaven_god_rays):
				_heaven_god_rays_alpha = move_toward(_heaven_god_rays_alpha, 0.34 * sin(fade_k * PI), delta * 2.5)
				_heaven_god_rays.modulate.a = _heaven_god_rays_alpha
				_heaven_god_rays.visible = _heaven_god_rays_alpha > 0.005

			if _heaven_fog_density <= 0.002:
				_finish_heaven_ascent_transition()

func _on_heaven_exit_approach_entered(_lip_world_pos: Vector2, _cycle_idx: int) -> void:
	if _heaven_exit_phase != HeavenExitPhase.NONE or _hell_phase != HellTransitionPhase.NONE:
		return
	play_stinger(STREAM_HEAVEN_STINGER, -10.0)

func _on_heaven_exit_break_entered(lip_world_pos: Vector2, _cycle_idx: int, drop_height: float) -> void:
	if _heaven_exit_phase != HeavenExitPhase.NONE or _hell_phase != HellTransitionPhase.NONE:
		return
	_abort_heaven_ascent_transition()
	_heaven_exit_phase = HeavenExitPhase.BREAK_FALL
	_heaven_exit_timer = 0.0
	_heaven_exit_lip_y = lip_world_pos.y
	_heaven_exit_drop_h = maxf(200.0, drop_height)
	_heaven_exit_swap_done = false
	is_in_transition = true

	var veh := _get_vehicle()
	if is_instance_valid(veh) and veh.has_method("begin_heaven_exit_fall"):
		veh.begin_heaven_exit_fall(440.0)
	if is_instance_valid(follow_camera) and follow_camera.has_method("trigger_heaven_road_break_shake"):
		follow_camera.trigger_heaven_road_break_shake()
	if _sfx_player and STREAM_LANDING_THUD and is_inside_tree():
		_sfx_player.stream = STREAM_LANDING_THUD
		_sfx_player.volume_db = -3.0
		_sfx_player.play()
	if is_instance_valid(_heaven_golden_flash):
		var tw_flash := _create_overlay_tween()
		tw_flash.set_ignore_time_scale(true)
		tw_flash.tween_interval(0.055)
		tw_flash.tween_property(_heaven_golden_flash, "color:a", 0.38, 0.04).set_trans(Tween.TRANS_EXPO)
		tw_flash.tween_property(_heaven_golden_flash, "color:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD)
	_start_ascent_wind()
	biome_transition_started.emit(current_biome, WorldCycleSchedule.BiomeType.NORMAL_LAND, WorldCycleSchedule.WorldState.TRANSITION_HEAVEN_TO_NORMAL)

func _execute_heaven_exit_normal_swap() -> void:
	_heaven_exit_swap_done = true
	activate_biome_exclusive(WorldCycleSchedule.BiomeType.NORMAL_LAND)
	crossfade_music(STREAM_NORMAL_MUSIC, normal_music_volume_db, music_crossfade_duration)
	crossfade_ambience(STREAM_NORMAL_AMBIENCE, normal_ambience_volume_db, ambience_crossfade_duration)
	if is_instance_valid(_cloud_tunnel_overlay):
		var tw := _create_overlay_tween()
		tw.tween_property(_cloud_tunnel_overlay, "color:a", 0.24, 0.18).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_cloud_tunnel_overlay, "color:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)

func _process_heaven_exit_transition(delta: float) -> void:
	_heaven_exit_timer += delta
	var veh := _get_vehicle()
	match _heaven_exit_phase:
		HeavenExitPhase.BREAK_FALL:
			var veh_y: float = veh.global_position.y if (is_instance_valid(veh) and veh is Node2D) else _heaven_exit_lip_y
			var fall_prog: float = clampf((veh_y - _heaven_exit_lip_y) / maxf(1.0, _heaven_exit_drop_h), 0.0, 1.2)
			if not _heaven_exit_swap_done and (fall_prog >= 0.42 or _heaven_exit_timer >= 0.52):
				_execute_heaven_exit_normal_swap()
			var veh_grounded: bool = is_instance_valid(veh) and "is_grounded" in veh and bool(veh.get("is_grounded"))
			var landed: bool = veh_grounded and veh_y >= (_heaven_exit_lip_y + _heaven_exit_drop_h - 140.0) and _heaven_exit_timer >= 0.35
			if landed or _heaven_exit_timer >= 2.2:
				if not _heaven_exit_swap_done:
					_execute_heaven_exit_normal_swap()
				play_landing_thud()
				_fade_out_ascent_wind(0.25)
				_heaven_exit_phase = HeavenExitPhase.SETTLE
				_heaven_exit_timer = 0.0
		HeavenExitPhase.SETTLE:
			if _heaven_exit_timer >= HEAVEN_EXIT_SETTLE_DURATION:
				_finish_heaven_exit_transition()

func _finish_heaven_exit_transition() -> void:
	_heaven_exit_phase = HeavenExitPhase.NONE
	_heaven_exit_timer = 0.0
	_heaven_exit_swap_done = false
	is_in_transition = false
	var veh := _get_vehicle()
	if is_instance_valid(veh) and veh.has_method("end_heaven_exit_fall"):
		veh.end_heaven_exit_fall()
	biome_transition_completed.emit(WorldCycleSchedule.BiomeType.NORMAL_LAND)

func _abort_heaven_exit_transition() -> void:
	_heaven_exit_phase = HeavenExitPhase.NONE
	_heaven_exit_timer = 0.0
	_heaven_exit_swap_done = false
	var veh := _get_vehicle()
	if is_instance_valid(veh) and veh.has_method("end_heaven_exit_fall"):
		veh.end_heaven_exit_fall()

func _enter_transition_from_heaven() -> void:
	current_biome = WorldCycleSchedule.BiomeType.NORMAL_LAND
	if terrain_generator and is_instance_valid(terrain_generator):
		terrain_generator.active_terrain_profile = _get_safe_profile(normal_terrain_profile)
	biome_transition_started.emit(current_biome, WorldCycleSchedule.BiomeType.NORMAL_LAND, WorldCycleSchedule.WorldState.TRANSITION_HEAVEN_TO_NORMAL)

	# Spawn Transition Ramp 2: Heaven -> Normal Land (sequential mode only)
	if _should_spawn_sequential_ramps() and _last_spawned_ramp_state != WorldCycleSchedule.WorldState.TRANSITION_HEAVEN_TO_NORMAL:
		_last_spawned_ramp_state = WorldCycleSchedule.WorldState.TRANSITION_HEAVEN_TO_NORMAL
		var normal_prof := _get_safe_profile(normal_terrain_profile)
		terrain_generator.spawn_transition_ramp(
			TerrainSegment.SegmentType.RAMP_HEAVEN_TO_NORMAL,
			1200.0, 100.0, 90.0, 0.0, normal_prof
		)

	# Cloud Tunnel presentation on return descent (Phase 5)
	if is_instance_valid(_cloud_tunnel_overlay):
		var tw := _create_overlay_tween()
		tw.tween_property(_cloud_tunnel_overlay, "color:a", 0.28, 0.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_cloud_tunnel_overlay, "color:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE)

func _enter_transition_to_hell() -> void:
	current_biome = WorldCycleSchedule.BiomeType.HELL
	if terrain_generator and is_instance_valid(terrain_generator):
		terrain_generator.active_terrain_profile = _get_safe_profile(hell_terrain_profile)
	biome_transition_started.emit(current_biome, WorldCycleSchedule.BiomeType.HELL, WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HELL)

	# Spawn Transition Ramp 3: Normal Land -> Hell (sequential mode only)
	if _should_spawn_sequential_ramps() and _last_spawned_ramp_state != WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HELL:
		_last_spawned_ramp_state = WorldCycleSchedule.WorldState.TRANSITION_NORMAL_TO_HELL
		var hell_prof := _get_safe_profile(hell_terrain_profile)
		terrain_generator.spawn_transition_ramp(
			TerrainSegment.SegmentType.RAMP_NORMAL_TO_HELL,
			1200.0, 80.0, 110.0, 0.0, hell_prof
		)

	# Hell Descent Atmospheric Darkening & Rumble presentation (Phase 5)
	if is_instance_valid(_hell_darkness_vignette):
		var tw := _create_overlay_tween()
		tw.tween_property(_hell_darkness_vignette, "color:a", 0.38, 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_hell_darkness_vignette, "color:a", 0.16, 1.0).set_trans(Tween.TRANS_SINE)

	if is_instance_valid(_heaven_golden_flash):
		_heaven_golden_flash.color.a = 0.0

	if _stinger_player and STREAM_HELL_RUMBLE and is_inside_tree():
		_stinger_player.stream = STREAM_HELL_RUMBLE
		_stinger_player.volume_db = -6.0
		_stinger_player.play()

	if is_instance_valid(follow_camera):
		follow_camera.trigger_hell_rumble()

func _on_landslide_collapse_entered(_lip_world_pos: Vector2, cycle_idx: int) -> void:
	_begin_hell_landslide_sequence(cycle_idx)

func _begin_hell_landslide_sequence(cycle_idx: int) -> void:
	if _hell_phase != HellTransitionPhase.NONE:
		return
	_abort_heaven_ascent_transition()
	_abort_heaven_exit_transition()
	_hell_phase = HellTransitionPhase.COLLAPSE_SLIDE
	_hell_phase_timer = 0.0
	_hell_cycle_index = cycle_idx
	_hell_swap_committed = false
	_hell_black_hold_elapsed = 0.0
	_hell_fall_shake_triggered = false
	if is_instance_valid(_active_melt_lava) and _active_melt_lava.has_method("stop_melt_reaction"):
		_active_melt_lava.stop_melt_reaction()
	_active_melt_lava = null
	is_in_transition = true

	var veh := _get_vehicle()
	if is_instance_valid(veh) and veh.has_method("begin_landslide_slide"):
		veh.begin_landslide_slide()

	if is_instance_valid(follow_camera) and follow_camera.has_method("trigger_hell_collapse_shake"):
		follow_camera.trigger_hell_collapse_shake()

	if is_instance_valid(_hell_fx_player) and STREAM_COLLAPSE_RUMBLE and is_inside_tree():
		_hell_fx_player.stream = STREAM_COLLAPSE_RUMBLE
		_hell_fx_player.volume_db = -4.0
		_hell_fx_player.play()
	if is_instance_valid(_landslide_scrape_player) and STREAM_LANDSLIDE_SCRAPE and is_inside_tree():
		_landslide_scrape_player.volume_db = -8.0
		_landslide_scrape_player.play()

	if is_instance_valid(_hell_darkness_vignette):
		var tw := _create_overlay_tween()
		tw.tween_property(_hell_darkness_vignette, "color:a", 0.22, 0.45).set_trans(Tween.TRANS_SINE)

	biome_transition_started.emit(current_biome, WorldCycleSchedule.BiomeType.HELL, WorldCycleSchedule.WorldState.LANDSLIDE_TO_HELL)

func _on_lava_river_entered(hazard: LavaRiverHazardClass, veh: Node, cycle_idx: int) -> void:
	if _hell_phase >= HellTransitionPhase.LAVA_MELT:
		return
	if _hell_phase == HellTransitionPhase.NONE:
		_hell_cycle_index = cycle_idx
		_hell_swap_committed = false
		_hell_black_hold_elapsed = 0.0
		is_in_transition = true
	_enter_lava_melt_phase(veh if is_instance_valid(veh) else _get_vehicle(), hazard)

func _enter_lava_melt_phase(veh: Node, hazard: LavaRiverHazardClass = null) -> void:
	_hell_phase = HellTransitionPhase.LAVA_MELT
	_hell_phase_timer = 0.0

	if not is_instance_valid(hazard) and is_instance_valid(terrain_generator):
		for h in terrain_generator.active_hazards:
			if is_instance_valid(h) and h is LavaRiverHazardClass and int((h as LavaRiverHazardClass).cycle_index) == _hell_cycle_index:
				hazard = h as LavaRiverHazardClass
				break
	_active_melt_lava = hazard

	if is_instance_valid(_landslide_scrape_player) and _landslide_scrape_player.playing:
		_landslide_scrape_player.stop()
	if is_instance_valid(_hell_fx_player) and STREAM_LAVA_SIZZLE and is_inside_tree():
		_hell_fx_player.stream = STREAM_LAVA_SIZZLE
		_hell_fx_player.volume_db = -3.0
		_hell_fx_player.play()
	play_stinger(STREAM_HELL_RUMBLE, -5.0)

	var target_veh: Node = veh if (is_instance_valid(veh) and veh.has_method("freeze_for_lava_melt")) else _get_vehicle()
	var lava_surf_y: float = hazard.get_lava_surface_world_y() if (is_instance_valid(hazard) and hazard.has_method("get_lava_surface_world_y")) else (
		(target_veh as Node2D).global_position.y + 18.0 if is_instance_valid(target_veh) and target_veh is Node2D else 0.0
	)
	if is_instance_valid(target_veh) and target_veh.has_method("freeze_for_lava_melt"):
		target_veh.freeze_for_lava_melt(HELL_MELT_DURATION, lava_surf_y)
	if is_instance_valid(hazard) and hazard.has_method("start_melt_reaction"):
		hazard.start_melt_reaction(target_veh, HELL_MELT_DURATION)

	if is_instance_valid(follow_camera):
		if follow_camera.has_method("trigger_hell_melt_focus"):
			follow_camera.trigger_hell_melt_focus()
		if follow_camera.has_method("trigger_hell_melt_shake"):
			follow_camera.trigger_hell_melt_shake()

	if is_instance_valid(_hell_heat_shimmer_overlay):
		_hell_heat_shimmer_overlay.visible = true
		var mat := _hell_heat_shimmer_overlay.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("distortion_strength", 0.032)

	if is_instance_valid(_geyser_escape_flash):
		var tw_f := _create_overlay_tween()
		tw_f.tween_property(_geyser_escape_flash, "color:a", 0.44, 0.25).set_trans(Tween.TRANS_SINE)
		tw_f.tween_property(_geyser_escape_flash, "color:a", 0.18, maxf(0.5, HELL_MELT_DURATION - 0.35)).set_trans(Tween.TRANS_SINE)

	if is_instance_valid(_hell_darkness_vignette):
		var tw_v := _create_overlay_tween()
		tw_v.tween_property(_hell_darkness_vignette, "color:a", 0.56, maxf(0.8, HELL_MELT_DURATION * 0.82)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _enter_hell_black_hold_phase() -> void:
	_hell_phase = HellTransitionPhase.BLACK_HOLD
	_hell_phase_timer = 0.0
	_hell_black_hold_elapsed = 0.0
	if is_instance_valid(_active_melt_lava) and _active_melt_lava.has_method("stop_melt_reaction"):
		_active_melt_lava.stop_melt_reaction()
	_active_melt_lava = null

	if is_instance_valid(_hell_heat_shimmer_overlay):
		_hell_heat_shimmer_overlay.visible = false
		var mat := _hell_heat_shimmer_overlay.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("distortion_strength", 0.0)
	if is_instance_valid(_geyser_escape_flash):
		_geyser_escape_flash.color.a = 0.0
	_stop_lava_chase_warning()
	if is_instance_valid(_hell_darkness_vignette):
		_hell_darkness_vignette.color.a = 0.0
	if is_instance_valid(_hell_black_overlay):
		_hell_black_overlay.visible = true
		_hell_black_overlay.color = Color(0.0, 0.0, 0.0, 1.0)

	_commit_hell_biome_swap()

func _commit_hell_biome_swap() -> void:
	if _hell_swap_committed:
		return
	_hell_swap_committed = true

	var hell_spawn_pos := Vector2(72750.0 + float(_hell_cycle_index) * 100000.0, 382.0)
	if is_instance_valid(terrain_generator) and terrain_generator.has_method("get_hell_entry_spawn_point"):
		hell_spawn_pos = terrain_generator.get_hell_entry_spawn_point(_hell_cycle_index)

	var veh := _get_vehicle()
	if is_instance_valid(veh):
		if veh.has_method("reset_vehicle"):
			veh.reset_vehicle(hell_spawn_pos)
		vehicle_teleported.emit(hell_spawn_pos.x)
		if veh.has_method("set_input_locked"):
			veh.set_input_locked(true)

	activate_biome_exclusive(WorldCycleSchedule.BiomeType.HELL)
	crossfade_music(STREAM_HELL_MUSIC, hell_music_volume_db, music_crossfade_duration)
	crossfade_ambience(STREAM_HELL_AMBIENCE, hell_ambience_volume_db, ambience_crossfade_duration)

	if is_instance_valid(follow_camera):
		if follow_camera.has_method("end_hell_collapse_framing"):
			follow_camera.end_hell_collapse_framing()
		if follow_camera.has_method("update_biome_framing"):
			follow_camera.update_biome_framing(WorldCycleSchedule.BiomeType.HELL)
		if follow_camera.has_method("snap_to_target"):
			follow_camera.snap_to_target()

	if is_instance_valid(progression_controller):
		progression_controller.update_distance(maxf(0.0, hell_spawn_pos.x / 100.0))

func _enter_hell_reveal_fade_phase() -> void:
	_hell_phase = HellTransitionPhase.REVEAL_FADE
	_hell_phase_timer = 0.0

func _finish_hell_landslide_transition() -> void:
	_hell_phase = HellTransitionPhase.NONE
	_hell_phase_timer = 0.0
	is_in_transition = false
	if is_instance_valid(_hell_black_overlay):
		_hell_black_overlay.color.a = 0.0
		_hell_black_overlay.visible = false
	var veh := _get_vehicle()
	if is_instance_valid(veh) and veh.has_method("set_input_locked"):
		veh.set_input_locked(false)
	biome_transition_completed.emit(WorldCycleSchedule.BiomeType.HELL)

func _abort_hell_landslide_transition() -> void:
	_hell_phase = HellTransitionPhase.NONE
	_hell_phase_timer = 0.0
	_hell_swap_committed = false
	_hell_black_hold_elapsed = 0.0
	_hell_fall_shake_triggered = false
	if is_instance_valid(_active_melt_lava) and _active_melt_lava.has_method("stop_melt_reaction"):
		_active_melt_lava.stop_melt_reaction()
	_active_melt_lava = null
	if is_instance_valid(_landslide_scrape_player) and _landslide_scrape_player.playing:
		_landslide_scrape_player.stop()
	if is_instance_valid(_hell_fx_player) and _hell_fx_player.playing:
		_hell_fx_player.stop()
	if is_instance_valid(_hell_heat_shimmer_overlay):
		_hell_heat_shimmer_overlay.visible = false
		var mat := _hell_heat_shimmer_overlay.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("distortion_strength", 0.0)
	if is_instance_valid(_hell_black_overlay):
		_hell_black_overlay.color.a = 0.0
		_hell_black_overlay.visible = false
	if is_instance_valid(follow_camera) and follow_camera.has_method("end_hell_collapse_framing"):
		follow_camera.end_hell_collapse_framing()
	var veh := _get_vehicle()
	if is_instance_valid(veh):
		if veh.has_method("clear_lava_melt_vfx"):
			veh.clear_lava_melt_vfx(true)
		if veh.has_method("set_input_locked"):
			veh.set_input_locked(false)

func _process_hell_landslide_transition(delta: float) -> void:
	_hell_phase_timer += delta
	match _hell_phase:
		HellTransitionPhase.COLLAPSE_SLIDE:
			var veh := _get_vehicle()
			if not _hell_fall_shake_triggered and is_instance_valid(veh) and "is_grounded" in veh and not bool(veh.get("is_grounded")):
				_hell_fall_shake_triggered = true
				if is_instance_valid(follow_camera) and follow_camera.has_method("trigger_hell_fall_shake"):
					follow_camera.trigger_hell_fall_shake(1.30)
			# Check overlap directly with active LavaRiverHazard if fast physics stepped past signal
			if is_instance_valid(veh) and veh is Node2D and is_instance_valid(terrain_generator):
				for haz in terrain_generator.active_hazards:
					if is_instance_valid(haz) and haz is LavaRiverHazardClass:
						var lava_h: LavaRiverHazardClass = haz as LavaRiverHazardClass
						if not lava_h.has_triggered and absf((veh as Node2D).global_position.x - lava_h.global_position.x) <= lava_h.river_width * 0.45 and (veh as Node2D).global_position.y >= lava_h.global_position.y - 35.0:
							lava_h.has_triggered = true
							lava_h.play_splash_burst((veh as Node2D).global_position)
							_enter_lava_melt_phase(veh, lava_h)
							return
			# Failsafe timeout so extreme test cases cannot hang on the slope
			if _hell_phase_timer >= 3.8:
				_enter_lava_melt_phase(veh)

		HellTransitionPhase.LAVA_MELT:
			if _hell_phase_timer >= HELL_MELT_DURATION:
				_enter_hell_black_hold_phase()

		HellTransitionPhase.BLACK_HOLD:
			_hell_black_hold_elapsed += delta
			if _hell_phase_timer >= HELL_BLACK_HOLD_DURATION:
				_enter_hell_reveal_fade_phase()

		HellTransitionPhase.REVEAL_FADE:
			var k: float = clampf(_hell_phase_timer / HELL_REVEAL_FADE_DURATION, 0.0, 1.0)
			if is_instance_valid(_hell_black_overlay):
				_hell_black_overlay.color.a = 1.0 - k
			if k >= 1.0:
				_finish_hell_landslide_transition()

func _enter_hell_state() -> void:
	if _hell_phase != HellTransitionPhase.NONE:
		return
	_abort_heaven_ascent_transition()
	_abort_heaven_exit_transition()
	_last_spawned_ramp_state = -1
	activate_biome_exclusive(WorldCycleSchedule.BiomeType.HELL)
	crossfade_music(STREAM_HELL_MUSIC, hell_music_volume_db, music_crossfade_duration)
	crossfade_ambience(STREAM_HELL_AMBIENCE, hell_ambience_volume_db, ambience_crossfade_duration)
	biome_transition_completed.emit(current_biome)

func _enter_transition_from_hell() -> void:
	current_biome = WorldCycleSchedule.BiomeType.NORMAL_LAND
	if terrain_generator and is_instance_valid(terrain_generator):
		terrain_generator.active_terrain_profile = _get_safe_profile(normal_terrain_profile)
	biome_transition_started.emit(current_biome, WorldCycleSchedule.BiomeType.NORMAL_LAND, WorldCycleSchedule.WorldState.TRANSITION_HELL_TO_NORMAL)

	# Spawn Transition Ramp 4: Hell -> Normal Land (sequential mode only)
	if _should_spawn_sequential_ramps() and _last_spawned_ramp_state != WorldCycleSchedule.WorldState.TRANSITION_HELL_TO_NORMAL:
		_last_spawned_ramp_state = WorldCycleSchedule.WorldState.TRANSITION_HELL_TO_NORMAL
		var normal_prof := _get_safe_profile(normal_terrain_profile)
		terrain_generator.spawn_transition_ramp(
			TerrainSegment.SegmentType.RAMP_HELL_TO_NORMAL,
			1200.0, -80.0, 105.0, 0.0, normal_prof
		)

	# Magma Geyser Escape Eruption Flash presentation (Phase 5)
	if is_instance_valid(_geyser_escape_flash):
		var tw := _create_overlay_tween()
		tw.tween_property(_geyser_escape_flash, "color:a", 0.38, 0.25).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_geyser_escape_flash, "color:a", 0.0, 1.4).set_trans(Tween.TRANS_SINE)

	if is_instance_valid(_hell_darkness_vignette):
		var tw2 := _create_overlay_tween()
		tw2.tween_property(_hell_darkness_vignette, "color:a", 0.0, 0.8)

## Plays physical landing sound and tactile camera trauma
func play_landing_thud() -> void:
	if _sfx_player and STREAM_LANDING_THUD and is_inside_tree():
		_sfx_player.stream = STREAM_LANDING_THUD
		_sfx_player.volume_db = -6.0
		_sfx_player.play()
	if is_instance_valid(follow_camera):
		follow_camera.trigger_landing_thud()

# ----------------------------------------------------
# Cycle & Reset Handlers
# ----------------------------------------------------

func _on_cycle_completed(old_cycle: int, new_cycle: int) -> void:
	# Cycle rollover verified; state smoothly loops back to Normal Land
	pass

## Full-screen colour fades. Tracked so a restart can stop them before they tint the new run.
var _overlay_tweens: Array[Tween] = []

func _create_overlay_tween() -> Tween:
	_overlay_tweens = _overlay_tweens.filter(func(t: Tween) -> bool: return t.is_valid())
	var tw := create_tween()
	_overlay_tweens.append(tw)
	return tw

func _on_progression_reset() -> void:
	_abort_heaven_ascent_transition()
	_abort_heaven_exit_transition()
	_abort_hell_landslide_transition()
	_transition_lock = false
	current_biome = WorldCycleSchedule.BiomeType.NORMAL_LAND
	current_world_state = WorldCycleSchedule.WorldState.NORMAL_LAND_1
	is_in_transition = false
	current_transition_progress = 0.0
	_last_spawned_ramp_state = -1

	_apply_initial_visual_state()

	# Reset parallax offsets to 0
	if normal_environment and normal_environment.has_method("reset_environment_state"):
		normal_environment.reset_environment_state()
	if heaven_environment and heaven_environment.has_method("reset_environment_state"):
		heaven_environment.reset_environment_state()
	if hell_environment and hell_environment.has_method("reset_environment_state"):
		hell_environment.reset_environment_state()

	# Stop fades still running from the old run, then reset overlay alphas to 0.0
	for tw in _overlay_tweens:
		if tw.is_valid():
			tw.kill()
	_overlay_tweens.clear()
	if is_instance_valid(_heaven_golden_flash):
		_heaven_golden_flash.color.a = 0.0
	if is_instance_valid(_hell_darkness_vignette):
		_hell_darkness_vignette.color.a = 0.0
	if is_instance_valid(_cloud_tunnel_overlay):
		_cloud_tunnel_overlay.color.a = 0.0
	if is_instance_valid(_geyser_escape_flash):
		_geyser_escape_flash.color.a = 0.0
	_stop_lava_chase_warning()

	# Reset audio channels immediately to Normal Land
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	if _ambience_tween and _ambience_tween.is_valid():
		_ambience_tween.kill()

	_inactive_music_player.stop()
	_inactive_ambience_player.stop()

	_active_music_player.stream = STREAM_NORMAL_MUSIC
	_active_music_player.volume_db = normal_music_volume_db
	if not _active_music_player.playing and is_inside_tree():
		_active_music_player.play()

	_active_ambience_player.stream = STREAM_NORMAL_AMBIENCE
	_active_ambience_player.volume_db = normal_ambience_volume_db
	if not _active_ambience_player.playing and is_inside_tree():
		_active_ambience_player.play()

# ----------------------------------------------------
# Audio Crossfade Engine
# ----------------------------------------------------

func crossfade_music(new_stream: AudioStream, target_db: float, duration: float) -> void:
	if not is_instance_valid(_active_music_player):
		_setup_audio_players()
	if not is_instance_valid(_active_music_player):
		return
		
	if not enable_audio_crossfade or not is_instance_valid(new_stream):
		if _active_music_player:
			_active_music_player.stream = new_stream
			_active_music_player.volume_db = target_db
			if not _active_music_player.playing and is_inside_tree():
				_active_music_player.play()
		return

	if _active_music_player.stream == new_stream and _active_music_player.playing:
		# Already playing requested stream; gently adjust volume if needed
		if not is_equal_approx(_active_music_player.volume_db, target_db):
			var tw := create_tween()
			tw.tween_property(_active_music_player, "volume_db", target_db, 0.5)
		return

	# Swap active and inactive players
	var outgoing := _active_music_player
	var incoming := _inactive_music_player
	_active_music_player = incoming
	_inactive_music_player = outgoing

	incoming.stream = new_stream
	incoming.volume_db = -60.0
	if is_inside_tree():
		incoming.play()

	if duration <= 0.05:
		incoming.volume_db = target_db
		outgoing.volume_db = -60.0
		outgoing.stop()
		audio_crossfade_completed.emit("Music", new_stream.resource_path.get_file())
		return

	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()

	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", target_db, duration)
	_music_tween.tween_property(outgoing, "volume_db", -60.0, duration)
	_music_tween.chain().tween_callback(func():
		outgoing.stop()
		audio_crossfade_completed.emit("Music", new_stream.resource_path.get_file())
	)

func crossfade_ambience(new_stream: AudioStream, target_db: float, duration: float) -> void:
	if not is_instance_valid(_active_ambience_player):
		_setup_audio_players()
	if not is_instance_valid(_active_ambience_player):
		return
		
	if not enable_audio_crossfade or not is_instance_valid(new_stream):
		if _active_ambience_player:
			_active_ambience_player.stream = new_stream
			_active_ambience_player.volume_db = target_db
			if not _active_ambience_player.playing and is_inside_tree():
				_active_ambience_player.play()
		return

	if _active_ambience_player.stream == new_stream and _active_ambience_player.playing:
		if not is_equal_approx(_active_ambience_player.volume_db, target_db):
			var tw := create_tween()
			tw.tween_property(_active_ambience_player, "volume_db", target_db, 0.5)
		return

	var outgoing := _active_ambience_player
	var incoming := _inactive_ambience_player
	_active_ambience_player = incoming
	_inactive_ambience_player = outgoing

	incoming.stream = new_stream
	incoming.volume_db = -60.0
	if is_inside_tree():
		incoming.play()

	if duration <= 0.05:
		incoming.volume_db = target_db
		outgoing.volume_db = -60.0
		outgoing.stop()
		audio_crossfade_completed.emit("Ambience", new_stream.resource_path.get_file())
		return

	if _ambience_tween and _ambience_tween.is_valid():
		_ambience_tween.kill()

	_ambience_tween = create_tween()
	_ambience_tween.set_parallel(true)
	_ambience_tween.tween_property(incoming, "volume_db", target_db, duration)
	_ambience_tween.tween_property(outgoing, "volume_db", -60.0, duration)
	_ambience_tween.chain().tween_callback(func():
		outgoing.stop()
		audio_crossfade_completed.emit("Ambience", new_stream.resource_path.get_file())
	)

## Handles pause / resume state
func set_audio_paused(paused: bool) -> void:
	_is_audio_paused = paused
	if _active_music_player:
		_active_music_player.stream_paused = paused
	if _inactive_music_player and _inactive_music_player.playing:
		_inactive_music_player.stream_paused = paused
	if _active_ambience_player:
		_active_ambience_player.stream_paused = paused
	if _inactive_ambience_player and _inactive_ambience_player.playing:
		_inactive_ambience_player.stream_paused = paused
	if _ascent_wind_player and _ascent_wind_player.playing:
		_ascent_wind_player.stream_paused = paused
	if _landslide_scrape_player and _landslide_scrape_player.playing:
		_landslide_scrape_player.stream_paused = paused
	if _hell_fx_player and _hell_fx_player.playing:
		_hell_fx_player.stream_paused = paused

## Diagnostics and telemetry helper
func get_telemetry() -> Dictionary:
	return {
		"current_biome": current_biome,
		"current_world_state": current_world_state,
		"is_in_transition": is_in_transition,
		"transition_progress": current_transition_progress,
		"active_music_stream": _active_music_player.stream.resource_path.get_file() if _active_music_player and _active_music_player.stream else "",
		"active_ambience_stream": _active_ambience_player.stream.resource_path.get_file() if _active_ambience_player and _active_ambience_player.stream else "",
		"normal_active": normal_environment.get("is_active") if normal_environment and "is_active" in normal_environment else false,
		"heaven_active": heaven_environment.get("is_active") if heaven_environment and "is_active" in heaven_environment else false,
		"hell_active": hell_environment.get("is_active") if hell_environment and "is_active" in hell_environment else false,
		"heaven_phase": _heaven_phase,
		"heaven_fog_density": _heaven_fog_density,
		"heaven_swap_done": _heaven_swap_done,
		"heaven_audio_swap_synced": _heaven_audio_swap_synced,
		"hell_phase": _hell_phase,
		"hell_black_hold_elapsed": _hell_black_hold_elapsed,
		"hell_black_alpha": _hell_black_overlay.color.a if is_instance_valid(_hell_black_overlay) else 0.0,
		"hell_swap_committed": _hell_swap_committed
	}

func play_stinger(strm: AudioStream, vol_db: float = -7.0) -> void:
	if is_instance_valid(_stinger_player) and is_instance_valid(strm) and is_inside_tree():
		_stinger_player.stream = strm
		_stinger_player.volume_db = vol_db
		_stinger_player.play()

func _on_nitro_launch_activated(_cycle_idx: int) -> void:
	if is_instance_valid(_heaven_golden_flash):
		var tw := _create_overlay_tween()
		tw.tween_property(_heaven_golden_flash, "color:a", 0.45, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_heaven_golden_flash, "color:a", 0.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	play_stinger(STREAM_HEAVEN_STINGER)
	if is_instance_valid(follow_camera):
		follow_camera.trigger_heaven_launch_surge()
	var veh := _get_vehicle()
	if is_instance_valid(veh):
		veh.flash_realm_tint(Color(1.3, 1.2, 0.75, 1.0))

func _on_heaven_portal_entered(_portal_dist_m: float, _cycle_idx: int) -> void:
	# Approach zone [270m, 300m) no longer fires a flat-ground flash or chimes prematurely;
	# visual/audio launch cues now fire from the ramp ascent sequence at the 300m lip.
	pass

func _on_hell_portal_entered(_portal_dist_m: float, _cycle_idx: int) -> void:
	if is_instance_valid(_hell_darkness_vignette):
		var tw := _create_overlay_tween()
		tw.tween_property(_hell_darkness_vignette, "color:a", 0.65, 0.15)
		tw.tween_property(_hell_darkness_vignette, "color:a", 0.0, 0.65)
	if is_instance_valid(_geyser_escape_flash):
		var tw2 := _create_overlay_tween()
		tw2.tween_property(_geyser_escape_flash, "color:a", 0.35, 0.1)
		tw2.tween_property(_geyser_escape_flash, "color:a", 0.0, 0.5)
	play_stinger(STREAM_HELL_RUMBLE)
	if is_instance_valid(follow_camera):
		follow_camera.trigger_hell_portal_slam()
	var veh := _get_vehicle()
	if is_instance_valid(veh):
		veh.flash_realm_tint(Color(1.3, 0.55, 0.45, 1.0))

func _on_return_portal_entered(_portal_dist_m: float, _cycle_idx: int) -> void:
	_stop_lava_chase_warning()
	if is_instance_valid(_cloud_tunnel_overlay):
		var tw := _create_overlay_tween()
		tw.tween_property(_cloud_tunnel_overlay, "color:a", 0.4, 0.2)
		tw.tween_property(_cloud_tunnel_overlay, "color:a", 0.0, 0.6)
	if is_instance_valid(follow_camera):
		if follow_camera.has_method("end_lava_chase_rumble"):
			follow_camera.end_lava_chase_rumble()
		follow_camera.trigger_return_portal_settle()
	var veh := _get_vehicle()
	if is_instance_valid(veh):
		veh.flash_realm_tint(Color(0.85, 1.25, 0.9, 1.0))

func _on_hell_exit_lava_started(_hazard: Node, _cycle_idx: int) -> void:
	_lava_chase_warning_active = true
	_lava_chase_pulse_time = 0.0
	if is_instance_valid(_lava_chase_edge_glow):
		_lava_chase_edge_glow.visible = true
		_lava_chase_edge_glow.modulate.a = 0.65
	if is_instance_valid(follow_camera) and follow_camera.has_method("trigger_lava_chase_rumble"):
		follow_camera.trigger_lava_chase_rumble()
	if is_instance_valid(_hell_fx_player) and STREAM_COLLAPSE_RUMBLE and is_inside_tree():
		_hell_fx_player.stream = STREAM_COLLAPSE_RUMBLE
		_hell_fx_player.volume_db = -5.0
		_hell_fx_player.play()

func _on_hell_exit_lava_stopped(_hazard: Node, _cycle_idx: int) -> void:
	_stop_lava_chase_warning()
	if is_instance_valid(follow_camera):
		if follow_camera.has_method("trigger_lava_portal_stop_slam"):
			follow_camera.trigger_lava_portal_stop_slam()
		elif follow_camera.has_method("end_lava_chase_rumble"):
			follow_camera.end_lava_chase_rumble()
	if is_instance_valid(_sfx_player) and STREAM_LANDING_THUD and is_inside_tree():
		_sfx_player.stream = STREAM_LANDING_THUD
		_sfx_player.volume_db = -2.0
		_sfx_player.play()
	play_stinger(STREAM_HELL_RUMBLE, -7.0)

func _on_lethal_lava_entered_cue(_hazard: Node, _veh: Node, _cycle_idx: int) -> void:
	_stop_lava_chase_warning()
	if is_instance_valid(_hell_fx_player) and STREAM_LAVA_SIZZLE and is_inside_tree():
		_hell_fx_player.stream = STREAM_LAVA_SIZZLE
		_hell_fx_player.volume_db = -4.0
		_hell_fx_player.play()

func _stop_lava_chase_warning() -> void:
	_lava_chase_warning_active = false
	_lava_chase_pulse_time = 0.0
	if is_instance_valid(_lava_chase_edge_glow):
		_lava_chase_edge_glow.modulate.a = 0.0
		_lava_chase_edge_glow.visible = false

func _update_lava_chase_edge_pulse(delta: float) -> void:
	if not is_instance_valid(_lava_chase_edge_glow):
		return
	if _lava_chase_warning_active:
		_lava_chase_pulse_time += delta
		_lava_chase_edge_glow.visible = true
		_lava_chase_edge_glow.modulate.a = 0.42 + 0.34 * (0.5 + 0.5 * sin(_lava_chase_pulse_time * 6.8))
	elif _lava_chase_edge_glow.visible:
		_lava_chase_edge_glow.modulate.a = move_toward(_lava_chase_edge_glow.modulate.a, 0.0, delta * 2.5)
		if _lava_chase_edge_glow.modulate.a <= 0.005:
			_lava_chase_edge_glow.visible = false

func _on_biome_changed(_old_biome: int, new_biome: int, cycle_idx: int) -> void:
	if _hell_phase != HellTransitionPhase.NONE:
		return
	if new_biome == WorldCycleSchedule.BiomeType.HELL and progression_controller and progression_controller.current_state == WorldCycleSchedule.WorldState.LANDSLIDE_TO_HELL and is_instance_valid(_get_vehicle()):
		_begin_hell_landslide_sequence(cycle_idx)
		return
	apply_biome_state(new_biome)

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [TEX_HEAVEN_CLOUD_FAR, TEX_HEAVEN_CLOUD_MID, TEX_HEAVEN_CLOUD_NEAR, TEX_HEAVEN_GOD_RAYS]
