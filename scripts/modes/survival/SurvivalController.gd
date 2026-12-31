class_name SurvivalController
extends Node2D

## SurvivalController: Master controller for the Survival game mode.
## Owns authoritative run states, 3-life system, hit debouncing, extra-life reward gating,
## progressive difficulty scaling, spawner coordination for food obstacles, and Shared HUD binding.

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const MobileLayout = preload("res://scripts/ui/MobileLayout.gd")
const HapticsManager = preload("res://scripts/core/HapticsManager.gd")
const VehicleRegistry = preload("res://scripts/vehicle/VehicleRegistry.gd")
const SurvivalRewardProvider = preload("res://scripts/modes/survival/SurvivalRewardProvider.gd")
const GroundShadowClass = preload("res://scripts/components/survival_obstacles/ground_shadow.gd")
const ObstacleWarningClass = preload("res://scripts/components/survival_obstacles/obstacle_warning.gd")
const SurvivalDifficultyConfig = preload("res://scripts/modes/survival/SurvivalDifficultyConfig.gd")
const CollectibleSpawnerClass = preload("res://scripts/modes/survival/collectibles/SurvivalCollectibleSpawner.gd")
const PotholeHazardClass = preload("res://scripts/components/survival_obstacles/pothole_hazard.gd")
static var ShieldScene: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/survival/shield/survival_shield.tscn")
static var FinishLineScene: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/survival/finish/SurvivalFinishLine.tscn")
const LevelCompletePanelClass = preload("res://scripts/ui/survival/SurvivalLevelCompletePanel.gd")
const VictoryConfettiClass = preload("res://scripts/ui/survival/SurvivalVictoryConfetti.gd")

## Survival distance scale: 1 m of the distance counter = 100 world px of forward travel.
const PX_PER_METER: float = 100.0
## No new obstacles land within this many px before the finish line (keeps the approach clear).
const FINISH_OBSTACLE_CLEAR_ZONE: float = 1500.0
## The "FINISH AHEAD" toast shows once this many meters remain.
const FINISH_AHEAD_TOAST_METERS: float = 50.0
## After the finish the car coasts and brakes to a stop for at most this long, then is locked.
const FINISH_BRAKE_DURATION: float = 1.6
## Delay between crossing the line and the completion popup (lets the celebration play).
const LEVEL_COMPLETE_PANEL_DELAY: float = 1.1
## Reverse torque multiplier in Survival Mode so reverse is controlled without affecting braking or forward drive.
const SURVIVAL_REVERSE_TORQUE_SCALE: float = 0.45

static var DEFAULT_OBSTACLES: Array[PackedScene]:
	get: return [
		ModeArt.scene("res://scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn"),
		ModeArt.scene("res://scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn"),
		ModeArt.scene("res://scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn"),
		ModeArt.scene("res://scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn"),
		ModeArt.scene("res://scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn"),
		ModeArt.scene("res://scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn")
	]
static var PROXIMITY_HAZARDS: Array[PackedScene]:
	get: return [
		ModeArt.scene("res://scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn"),
		ModeArt.scene("res://scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn")
	]
static var DEFAULT_WARNING: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/survival/warnings/obstacle_warning.tscn")
static var DEFAULT_UNBURNED_ASTEROID: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/survival/obstacles/unburned_asteroid_obstacle.tscn")
static var DEFAULT_BURNING_ASTEROID: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn")
static var DEFAULT_POTHOLE: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/survival/hazards/pothole_hazard.tscn")

enum RunState {
	READY,
	PLAYING,
	PAUSED,
	FINISHED
}

signal return_to_main_menu_requested
signal run_started
signal run_paused(is_paused: bool)
signal run_finished(final_time: float, final_distance: float, reason: String)
signal lives_changed(current_lives: int, max_lives: int)
signal warning_requested(target_position: Vector2, duration: float)
signal survival_nitro_state_changed(can_buy: bool, cost: int, has_nitro: bool, charges: int)
signal survival_nitro_offer_opened(cost: int)
signal survival_nitro_purchased
signal survival_gems_changed(current: int, required: int)
signal survival_shield_state_changed(ready: bool, active: bool, remaining: float)
signal level_completed(difficulty: int, destination_m: float, distance_m: float, time_s: float)

@export var selected_difficulty: int = 0
@export var max_lives: int = 3
@export var invulnerability_duration: float = 0.8
@export var base_spawn_interval: float = 2.4
@export var min_spawn_interval: float = 0.9
@export var difficulty_scale_rate: float = 0.012
@export var spawn_interval: float = 2.4
@export var spawn_height_offset: float = -450.0
@export var warning_lead_time: float = 1.0
## Coins required to unlock/buy 1 nitro tank during a Survival run.
@export var nitro_coin_cost: int = 200

## Dedicated configuration to enable/disable obstacle spawning pipeline
@export var enable_obstacle_spawning: bool = false
## Spawns coin and fuel-can collectibles along the route (not required to survive).
@export var enable_collectibles: bool = true
## Survival fuel burn while accelerating, as a fraction of the vehicle's own fuel_burn_rate (0 = fuel never drains).
@export_range(0.0, 2.0) var fuel_burn_scale: float = 0.6
## Gradual fuel burn while coasting/driving without holding accelerate.
@export_range(0.0, 2.0) var idle_driving_fuel_burn_scale: float = 0.25
## Fuel units restored per collected red fuel can (clamped to vehicle max_fuel).
@export var fuel_refill_amount: float = 35.0
## Grace duration (s) once fuel hits zero and the car stops before ending the run.
@export var out_of_fuel_stop_grace: float = 1.0
## Maximum coasting duration (s) once fuel hits zero before ending the run.
@export var out_of_fuel_max_coast_duration: float = 4.0
@export var use_default_food_obstacles: bool = false

## Slots for food obstacle scenes (Idli, Dosa, Vada, Samosa, Murukku, Pani Puri, Jalebi, Coconut)
@export var obstacle_scenes: Array[PackedScene] = []
## Slot for ground warning indicator scene
@export var warning_scene: PackedScene = null
## Slot for unburned asteroid scene (Medium and Hard)
@export var unburned_asteroid_scene: PackedScene = null
## Slot for burning asteroid scene (Hard)
@export var burning_asteroid_scene: PackedScene = null
## Slot for pothole road hazard scene (Hard)
@export var pothole_scene: PackedScene = null

@onready var vehicle_slot: Node2D = get_node_or_null("VehicleSlot")
@onready var terrain_generator: TerrainGenerator = get_node_or_null("TerrainGenerator")
@onready var obstacle_container: Node2D = get_node_or_null("ObstacleContainer")
@onready var follow_camera: Camera2D = get_node_or_null("FollowCamera")
@onready var hud: Control = get_node_or_null("UILayer/SurvivalHUD")
@onready var heart_container: HBoxContainer = get_node_or_null("%HeartContainer")
@onready var game_over_panel: Control = get_node_or_null("%GameOverPanel")
@onready var ad_offer_panel: Control = get_node_or_null("%AdOfferPanel")
@onready var time_label: Label = get_node_or_null("%TimeLabel")
@onready var distance_label: Label = get_node_or_null("%DistanceLabel")
@onready var music_player: AudioStreamPlayer = get_node_or_null("%SurvivalMusicPlayer")
@onready var pause_menu: PauseMenuController = get_node_or_null("%PauseMenu")

@export var rollover_threshold_degrees: float = 140.0
@export var rollover_grace_duration: float = 1.0
var _rollover_timer: float = 0.0

const BGM_SURVIVAL_LOOP: AudioStream = preload("res://assets/audio/survival/music/converted/survival_main_theme_loop.ogg")
const BGM_SURVIVAL_EASY: AudioStream = preload("res://assets/audio/survival/music/converted/easy-survial.ogg")
const BGM_SURVIVAL_MEDIUM: AudioStream = preload("res://assets/audio/survival/music/converted/survival-mid.ogg")
const BGM_SURVIVAL_HARD: AudioStream = preload("res://assets/audio/survival/music/converted/hard.ogg")

const SFX_ASTEROID_NORMAL: AudioStream = preload("res://assets/audio/survival/sfx/asteroids/normal_asteroid_impact.wav")
const SFX_ASTEROID_FLAMING: AudioStream = preload("res://assets/audio/survival/sfx/asteroids/flaming_asteroid_impact.wav")
const SFX_FOOD_SQUISH: AudioStream = preload("res://assets/audio/survival/sfx/food/food_impact_soft_squish.wav")
const SFX_FOOD_CRISP_THUD: AudioStream = preload("res://assets/audio/survival/sfx/food/food_impact_crisp_thud.wav")
const SFX_FOOD_PANI_PURI: AudioStream = preload("res://assets/audio/survival/sfx/food/food_pani_puri_pop.wav")
const SFX_FOOD_COCONUT: AudioStream = preload("res://assets/audio/survival/sfx/food/food_coconut_bounce.wav")
const SFX_POTHOLE: AudioStream = preload("res://assets/audio/survival/sfx/other/pothole_suspension_thud.wav")
const SFX_WARNING: AudioStream = preload("res://assets/audio/survival/sfx/other/obstacle_warning_blip.wav")

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_index: int = 0

var current_state: RunState = RunState.READY
var current_lives: int = 3
var extra_life_used: bool = false
var is_invulnerable: bool = false
var _invulnerability_timer: float = 0.0
var _damaged_obstacle_ids: Dictionary = {}

var survival_time: float = 0.0
var survival_distance: float = 0.0
var _spawn_timer: float = 0.0
var _unburned_asteroid_timer: float = 0.0
var _burning_asteroid_timer: float = 0.0
var _next_unburned_interval: float = 4.0
var _next_burning_interval: float = 3.5
var _active_potholes: Array[Node2D] = []
var difficulty_config: Dictionary = {}
var _start_x: float = 0.0
var _run_generation: int = 0
var _run_id: String = ""
var _run_counter: int = 0
var _reward_request_active: bool = false
var _exit_busy: bool = false

var vehicle: Node = null
var collectible_spawner: SurvivalCollectibleSpawner = null
var reward_provider: SurvivalRewardProvider = null
var shield: SurvivalShield = null
var has_survival_nitro: bool = false
var survival_nitro_charges: int = 0
var _is_nitro_offer_open: bool = false
var _next_nitro_prompt_coins: int = 200
var _run_coins_banked: int = 0
const NITRO_PURCHASE_COOLDOWN_SEC: float = 0.35
var _is_purchasing_nitro: bool = false
var _nitro_purchase_cooldown: float = 0.0
var _nitro_unlock_toast_shown: bool = false

# --- Destination / finish line (distance-based Survival) ---
## Destination for the selected difficulty (SurvivalDifficultyConfig.get_destination_distance).
var destination_distance_m: float = 0.0
## Fixed world x of the finish line for the current run.
var finish_world_x: float = -1.0
var is_level_completed: bool = false
var completed_distance_m: float = 0.0
var finish_line: SurvivalFinishLine = null
var _is_finish_pending: bool = false # Crossed the line in the same moment the last life was lost
var level_complete_panel: SurvivalLevelCompletePanel = null
## Screen-space confetti celebration; plays once per successful finish.
var victory_confetti: SurvivalVictoryConfetti = null
var has_played_victory_effect: bool = false
var _finish_brake_timer: float = 0.0
var _finish_ahead_toast_shown: bool = false
var _out_of_fuel_stop_timer: float = 0.0
var _out_of_fuel_coast_timer: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# This controller keeps running while paused, but falling obstacles must freeze with the car.
	if is_instance_valid(obstacle_container):
		obstacle_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	# The car too: otherwise air time (stunt coins) and nitro keep counting under the pause menu.
	if is_instance_valid(vehicle_slot):
		vehicle_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_init_audio()
	if reward_provider == null:
		reward_provider = SurvivalRewardProvider.new()

	# When run directly as standalone gameplay scene, enable obstacle spawning
	if get_tree().current_scene == self:
		enable_obstacle_spawning = true
		use_default_food_obstacles = true

	if (use_default_food_obstacles or get_tree().current_scene == self or obstacle_scenes.is_empty()):
		load_default_obstacles()

	_apply_difficulty_config()
	_setup_vehicle()
	_setup_shield()
	_setup_camera()
	_setup_finish_line()
	_setup_ui()
	_setup_collectibles()
	start_run()

func _get_bgm_for_difficulty(diff: int) -> AudioStream:
	match diff:
		SurvivalDifficultyConfig.Difficulty.EASY:
			return BGM_SURVIVAL_EASY
		SurvivalDifficultyConfig.Difficulty.MEDIUM:
			return BGM_SURVIVAL_MEDIUM
		SurvivalDifficultyConfig.Difficulty.HARD:
			return BGM_SURVIVAL_HARD
		_:
			return BGM_SURVIVAL_EASY

func _init_audio() -> void:
	# Ensure music player is available
	if not is_instance_valid(music_player):
		music_player = get_node_or_null("%SurvivalMusicPlayer")
	if not is_instance_valid(music_player):
		music_player = AudioStreamPlayer.new()
		music_player.name = "SurvivalMusicPlayer"
		music_player.volume_db = -6.0
		music_player.bus = &"Music"
		add_child(music_player)

	if is_instance_valid(music_player):
		music_player.stream = _get_bgm_for_difficulty(selected_difficulty)
		if not music_player.finished.is_connected(_on_music_finished):
			music_player.finished.connect(_on_music_finished)

	# Initialize 4-player SFX pool on "SFX" bus
	if _sfx_players.is_empty():
		for i in range(4):
			var asp := AudioStreamPlayer.new()
			asp.name = "SFXPoolPlayer_%d" % i
			asp.bus = &"SFX"
			add_child(asp)
			_sfx_players.append(asp)

func _on_music_finished() -> void:
	if is_inside_tree() and is_instance_valid(music_player) and current_state != RunState.FINISHED:
		music_player.play()

func _start_bgm() -> void:
	if is_instance_valid(music_player):
		if not music_player.playing:
			music_player.play()

func _stop_bgm() -> void:
	if is_instance_valid(music_player) and music_player.playing:
		music_player.stop()

func play_sfx(stream: AudioStream, vol_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if stream == null or _sfx_players.is_empty():
		return
	var chosen: AudioStreamPlayer = null
	for p in _sfx_players:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		chosen = _sfx_players[_next_sfx_index]
		_next_sfx_index = (_next_sfx_index + 1) % _sfx_players.size()

	chosen.stream = stream
	chosen.volume_db = vol_db
	chosen.pitch_scale = pitch_scale
	chosen.play()

func _play_obstacle_impact_sfx(obstacle_id: String, obstacle_node: Node = null) -> void:
	var id := obstacle_id.to_lower()
	if id == "" and is_instance_valid(obstacle_node):
		if "obstacle_id" in obstacle_node:
			id = str(obstacle_node.obstacle_id).to_lower()
		elif "burning" in obstacle_node.name.to_lower():
			id = "burning_asteroid"
		elif "unburned" in obstacle_node.name.to_lower():
			id = "unburned_asteroid"

	if "burning" in id or "flaming" in id:
		play_sfx(SFX_ASTEROID_FLAMING, 0.0)
	elif "unburned" in id or "asteroid" in id or "rock" in id or "concrete" in id or "ac_unit" in id:
		play_sfx(SFX_ASTEROID_NORMAL, -1.0)
	elif "tire" in id:
		play_sfx(SFX_FOOD_COCONUT, -1.0)
	elif "metal" in id or "barrel" in id or "satellite" in id or "traffic" in id or "streetlight" in id:
		play_sfx(SFX_POTHOLE, -2.0)
	elif "idli" in id or "jalebi" in id:
		play_sfx(SFX_FOOD_SQUISH, -1.0)
	elif "pani" in id or "puri" in id:
		play_sfx(SFX_FOOD_PANI_PURI, -1.0)
	elif "coconut" in id:
		play_sfx(SFX_FOOD_COCONUT, -1.0)
	elif "samosa" in id or "dosa" in id or "vada" in id or "murukku" in id:
		play_sfx(SFX_FOOD_CRISP_THUD, -1.0)
	else:
		play_sfx(SFX_FOOD_CRISP_THUD, -2.0)

func set_difficulty(diff: int) -> void:
	selected_difficulty = clampi(diff, 0, 2)
	SaveManager.set_survival_difficulty(selected_difficulty)
	_apply_difficulty_config()

func _apply_difficulty_config() -> void:
	difficulty_config = SurvivalDifficultyConfig.get_config(selected_difficulty)
	# Obstacles start at the difficulty's slowest interval and speed up to its fastest one.
	base_spawn_interval = float(difficulty_config.get("food_spawn_interval_max", base_spawn_interval))
	min_spawn_interval = float(difficulty_config.get("food_spawn_interval_min", min_spawn_interval))
	_schedule_next_unburned_asteroid()
	_schedule_next_burning_asteroid()
	if is_instance_valid(music_player):
		var target_stream := _get_bgm_for_difficulty(selected_difficulty)
		if music_player.stream != target_stream:
			var was_playing: bool = music_player.playing and not music_player.stream_paused
			music_player.stream = target_stream
			if was_playing or current_state == RunState.PLAYING:
				music_player.play()

func _schedule_next_unburned_asteroid() -> void:
	var min_i: float = float(difficulty_config.get("unburned_asteroid_interval_min", 3.0))
	var max_i: float = float(difficulty_config.get("unburned_asteroid_interval_max", 5.0))
	if max_i > min_i and min_i > 0.0:
		_next_unburned_interval = randf_range(min_i, max_i)
	else:
		_next_unburned_interval = 4.0

func _schedule_next_burning_asteroid() -> void:
	var min_i: float = float(difficulty_config.get("burning_asteroid_interval_min", 2.8))
	var max_i: float = float(difficulty_config.get("burning_asteroid_interval_max", 4.6))
	if max_i > min_i and min_i > 0.0:
		_next_burning_interval = randf_range(min_i, max_i)
	else:
		_next_burning_interval = 3.5

func load_default_obstacles() -> void:
	obstacle_scenes = DEFAULT_OBSTACLES.duplicate()
	if warning_scene == null:
		warning_scene = DEFAULT_WARNING
	if unburned_asteroid_scene == null:
		unburned_asteroid_scene = DEFAULT_UNBURNED_ASTEROID
	if burning_asteroid_scene == null:
		burning_asteroid_scene = DEFAULT_BURNING_ASTEROID
	if pothole_scene == null:
		pothole_scene = DEFAULT_POTHOLE

func get_terrain_surface_y(x: float) -> float:
	if is_instance_valid(terrain_generator) and terrain_generator.has_method("get_surface_y_at_world_x"):
		return terrain_generator.get_surface_y_at_world_x(x)
	return 410.0

## Computes the local horizontal span and lowest wheel/chassis clearance of a vehicle (read-only).
func _compute_vehicle_footprint(veh: Node2D) -> Dictionary:
	var min_x: float = -48.0
	var max_x: float = 48.0
	var max_bottom: float = 40.0
	if is_instance_valid(veh):
		var found_wheel := false
		for w_name in ["RearWheel", "FrontWheel"]:
			var w := veh.get_node_or_null(w_name) as Node2D
			if not is_instance_valid(w):
				continue
			var r: float = 16.0
			var cs := w.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if is_instance_valid(cs) and cs.shape is CircleShape2D:
				r = (cs.shape as CircleShape2D).radius * maxf(absf(cs.scale.x), absf(cs.scale.y))
			var wx: float = w.position.x
			var wy: float = w.position.y
			if not found_wheel:
				min_x = wx - r - 6.0
				max_x = wx + r + 6.0
				max_bottom = wy + r
				found_wheel = true
			else:
				min_x = minf(min_x, wx - r - 6.0)
				max_x = maxf(max_x, wx + r + 6.0)
				max_bottom = maxf(max_bottom, wy + r)
		var chassis_cs := veh.get_node_or_null("ChassisCollision") as CollisionShape2D
		if is_instance_valid(chassis_cs) and chassis_cs.shape is RectangleShape2D:
			var rect_sz := (chassis_cs.shape as RectangleShape2D).size * Vector2(absf(chassis_cs.scale.x), absf(chassis_cs.scale.y))
			min_x = minf(min_x, chassis_cs.position.x - rect_sz.x * 0.5)
			max_x = maxf(max_x, chassis_cs.position.x + rect_sz.x * 0.5)
			max_bottom = maxf(max_bottom, chassis_cs.position.y + rect_sz.y * 0.5)
	return {"min_x": min_x, "max_x": max_x, "max_bottom": max_bottom}

## Computes a safe upright spawn/recovery position strictly above the highest terrain point
## across the vehicle's full wheelbase so wheels never spawn buried inside slopes or valleys.
func _compute_safe_vehicle_spawn_pos(x: float, veh: Node2D = vehicle) -> Vector2:
	var fp := _compute_vehicle_footprint(veh)
	var min_x: float = float(fp["min_x"])
	var max_x: float = float(fp["max_x"])
	var max_bottom: float = float(fp["max_bottom"])
	var min_surface_y: float = get_terrain_surface_y(x)
	const SAMPLES := 8
	for i in range(SAMPLES + 1):
		var sample_x: float = x + lerpf(min_x, max_x, float(i) / float(SAMPLES))
		min_surface_y = minf(min_surface_y, get_terrain_surface_y(sample_x))
	const CLEARANCE_MARGIN := 6.0
	return Vector2(x, min_surface_y - max_bottom - CLEARANCE_MARGIN)

func _setup_vehicle() -> void:
	if not is_instance_valid(vehicle_slot):
		return

	for child in vehicle_slot.get_children():
		vehicle_slot.remove_child(child)
		child.queue_free()

	var selected_id: String = SaveManager.get_selected_vehicle_id()
	var veh: VehicleController = VehicleRegistry.instantiate_vehicle(selected_id)
	if not is_instance_valid(veh):
		veh = VehicleRegistry.instantiate_vehicle("blue_flame_truck")

	if is_instance_valid(veh):
		veh.name = "Vehicle"
		_configure_vehicle_for_survival(veh, false)
		veh.global_position = _compute_safe_vehicle_spawn_pos(0.0, veh)
		vehicle_slot.add_child(veh)
		vehicle = veh
		_configure_vehicle_for_survival(veh, false)
		if "allow_reverse" in veh:
			veh.allow_reverse = true
		_start_x = veh.global_position.x
		if is_instance_valid(terrain_generator):
			terrain_generator.target = veh
		if veh.has_signal("crashed") and not veh.crashed.is_connected(_on_vehicle_crashed):
			veh.crashed.connect(_on_vehicle_crashed)
		if veh.has_signal("nitro_changed") and not veh.nitro_changed.is_connected(_on_vehicle_nitro_changed):
			veh.nitro_changed.connect(_on_vehicle_nitro_changed)

## Creates the gemstone/shield node as a child of the vehicle so the bubble follows
## its position and rotation. Binds its state to the shared Survival HUD.
func _setup_shield() -> void:
	if not is_instance_valid(vehicle):
		return
	if not is_instance_valid(shield):
		shield = ShieldScene.instantiate() as SurvivalShield
		shield.name = "SurvivalShield"
		vehicle.add_child(shield)
		shield.position = Vector2(2.0, 3.0)
		if not shield.gems_changed.is_connected(_on_shield_gems_changed):
			shield.gems_changed.connect(_on_shield_gems_changed)
		if not shield.charge_ready_changed.is_connected(_on_shield_charge_ready_changed):
			shield.charge_ready_changed.connect(_on_shield_charge_ready_changed)
		if not shield.state_changed.is_connected(_on_shield_state_changed):
			shield.state_changed.connect(_on_shield_state_changed)
	shield.reset_run(false)
	_sync_shield_ui()

## Creates the coin / fuel-can spawner and binds its coin count to the HUD.
func _setup_collectibles() -> void:
	if not enable_collectibles:
		return
	var holder := Node2D.new()
	holder.name = "CollectibleContainer"
	add_child(holder)
	collectible_spawner = CollectibleSpawnerClass.new()
	collectible_spawner.name = "CollectibleSpawner"
	collectible_spawner.fuel_amount = fuel_refill_amount
	add_child(collectible_spawner)
	collectible_spawner.setup(vehicle, terrain_generator, obstacle_container, self, holder)
	if not collectible_spawner.coins_changed.is_connected(_on_survival_coins_changed):
		collectible_spawner.coins_changed.connect(_on_survival_coins_changed)
	if not collectible_spawner.gem_collected.is_connected(_on_gem_collected):
		collectible_spawner.gem_collected.connect(_on_gem_collected)
	if is_instance_valid(hud) and hud.has_method("set_survival_coins"):
		collectible_spawner.coins_changed.connect(hud.set_survival_coins)

func _setup_camera() -> void:
	if is_instance_valid(follow_camera) and is_instance_valid(vehicle):
		follow_camera.target = vehicle
		if follow_camera.has_method("snap_to_target"):
			follow_camera.snap_to_target()

func _setup_ui() -> void:
	if is_instance_valid(game_over_panel):
		game_over_panel.visible = false
	if is_instance_valid(ad_offer_panel):
		ad_offer_panel.visible = false
	_setup_level_complete_panel()
	
	if is_instance_valid(hud):
		if hud.has_method("bind_survival_controller"):
			hud.bind_survival_controller(self)
		if is_instance_valid(vehicle) and hud.has_method("bind_vehicle"):
			hud.bind_vehicle(vehicle)

	if is_instance_valid(pause_menu):
		pause_menu.bind_game_manager(self)
		# Survival uses the wooden pause menu (opt-in; PauseMenu.tscn itself is unchanged).
		if pause_menu.has_method("apply_wooden_skin"):
			pause_menu.apply_wooden_skin()
		if not pause_menu.menu_requested.is_connected(_on_menu_pressed):
			pause_menu.menu_requested.connect(_on_menu_pressed)

	if MobileSupport.is_mobile():
		for panel: Control in [game_over_panel, ad_offer_panel, level_complete_panel]:
			if is_instance_valid(panel):
				for btn: BaseButton in panel.find_children("*", "BaseButton", true, false):
					MobileLayout.extend_touch(btn, Vector2(0.0, MobileLayout.TOUCH_MIN))

	_update_heart_display()

func start_run() -> void:
	# Keep the coins of a run that is being restarted (no-op when they are already banked)
	_bank_survival_coins_to_wallet()

	# 1. Lock the old gameplay state
	HapticsManager.reset_run_guard()
	_is_finish_pending = false
	current_state = RunState.READY
	lock_vehicle()
	_rollover_timer = 0.0
	_out_of_fuel_stop_timer = 0.0
	_out_of_fuel_coast_timer = 0.0

	# 2. Release held driving and rotation inputs
	Input.action_release("accelerate")
	Input.action_release("brake_reverse")
	Input.action_release("tilt_left")
	Input.action_release("tilt_right")
	Input.action_release("nitro")

	# 3. Invalidate previous delayed obstacle-spawn callbacks
	_run_generation += 1
	_run_counter += 1
	_run_id = "survival_%d_%d" % [int(Time.get_unix_time_from_system()), _run_counter]
	_reward_request_active = false
	_exit_busy = false
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.hide_banner()
		ad_svc.clear_reward_context("survival")

	# 4. Clear old active obstacles and warning indicators
	_clear_active_obstacles()

	if is_instance_valid(game_over_panel):
		game_over_panel.visible = false
	if is_instance_valid(ad_offer_panel):
		ad_offer_panel.visible = false
	get_tree().paused = false

	# Destination for the selected difficulty: fixed finish line in world space. Set before the
	# terrain reset so the generator builds the finish pad at this x. 0.0 = vehicle spawn x below.
	_prepare_destination(0.0)

	# 5 & 6. Reset procedural terrain safely
	if is_instance_valid(terrain_generator):
		terrain_generator.reset_generator(terrain_generator.initial_spawn_point)

	# Place roadside proximity-triggered hazards (Traffic Signal & Streetlight) upright along the route (Medium & Hard only)
	difficulty_config = SurvivalDifficultyConfig.get_config(selected_difficulty)
	_next_roadside_hazard_x = ROADSIDE_HAZARD_FIRST_X
	_next_roadside_hazard_idx = 0
	_spawn_roadside_proximity_hazards()

	# 7. Calculate new ground surface position safely above the terrain contour
	var spawn_pos := _compute_safe_vehicle_spawn_pos(0.0, vehicle)

	# 8, 9, 10. Call existing VehicleController.reset_vehicle(spawn_pos)
	if is_instance_valid(vehicle):
		if vehicle.has_method("reset_vehicle"):
			vehicle.reset_vehicle(spawn_pos)
		else:
			vehicle.global_position = spawn_pos
			if vehicle is RigidBody2D:
				vehicle.linear_velocity = Vector2.ZERO
				vehicle.angular_velocity = 0.0
				vehicle.rotation = 0.0
		if "allow_reverse" in vehicle:
			vehicle.allow_reverse = true
		_configure_vehicle_for_survival(vehicle, false)
		_start_x = vehicle.global_position.x
		if is_instance_valid(terrain_generator):
			terrain_generator.target = vehicle

	# 11 & 12. Restore camera position and clear trauma/shake
	if is_instance_valid(follow_camera):
		follow_camera.target = vehicle
		if follow_camera.has_method("reset_camera"):
			follow_camera.reset_camera()
		elif follow_camera.has_method("snap_to_target"):
			follow_camera.snap_to_target()
		if "trauma" in follow_camera:
			follow_camera.trauma = 0.0

	var env_node := get_node_or_null("DestroyedCityEnvironment")
	if is_instance_valid(env_node) and env_node.has_method("reset_for_race_start"):
		env_node.reset_for_race_start()

	# 13. Reset HUD and three-life system
	current_lives = max_lives
	extra_life_used = false
	has_survival_nitro = false
	survival_nitro_charges = 0
	_is_nitro_offer_open = false
	_next_nitro_prompt_coins = nitro_coin_cost
	_run_coins_banked = 0
	_is_purchasing_nitro = false
	_nitro_purchase_cooldown = 0.0
	_nitro_unlock_toast_shown = false
	if is_instance_valid(shield):
		shield.reset_run(false)
	is_invulnerable = false
	_invulnerability_timer = 0.0
	_damaged_obstacle_ids.clear()
	survival_time = 0.0
	survival_distance = 0.0
	_spawn_timer = maxf(0.0, base_spawn_interval - 1.2) if enable_obstacle_spawning else 0.0
	_unburned_asteroid_timer = 0.0
	_burning_asteroid_timer = 0.0
	_apply_difficulty_config()

	_update_heart_display()
	lives_changed.emit(current_lives, max_lives)

	if is_instance_valid(hud):
		if hud.has_method("set_survival_destination"):
			hud.set_survival_destination(destination_distance_m)
		if hud.has_method("set_survival_stats"):
			hud.set_survival_stats(survival_time, survival_distance)
		if hud.has_method("hide_message_banner"):
			hud.hide_message_banner()
		if hud.has_method("hide_survival_nitro_offer"):
			hud.hide_survival_nitro_offer()

	if is_instance_valid(time_label):
		time_label.text = "TIME: 0.0s"
	if is_instance_valid(distance_label):
		distance_label.text = "DIST: 0m"

	if is_instance_valid(collectible_spawner):
		collectible_spawner.reset()

	_sync_shield_ui()

	# 14. Unlock gameplay only after reset is complete
	unlock_vehicle()
	current_state = RunState.PLAYING
	_start_bgm()
	run_started.emit()
	_sync_survival_nitro_ui()

## Centralized vehicle physics and input locking
func lock_vehicle() -> void:
	if is_instance_valid(vehicle):
		if vehicle.has_method("lock_vehicle"):
			vehicle.lock_vehicle()
		elif vehicle.has_method("set_active"):
			vehicle.set_active(false)
		elif vehicle is RigidBody2D:
			vehicle.linear_velocity = Vector2.ZERO
			vehicle.angular_velocity = 0.0
			vehicle.freeze = true

## Restores vehicle physics and controls
func unlock_vehicle() -> void:
	if is_instance_valid(vehicle):
		if vehicle.has_method("unlock_vehicle"):
			vehicle.unlock_vehicle()
		elif vehicle.has_method("set_active"):
			vehicle.set_active(true)
		elif vehicle is RigidBody2D:
			vehicle.freeze = false

func pause_run(is_paused: bool) -> void:
	if _is_nitro_offer_open:
		return
	# Out of lives: only the extra-life offer's own buttons may continue or end the run.
	if is_instance_valid(ad_offer_panel) and ad_offer_panel.visible:
		return
	if current_state != RunState.PLAYING and current_state != RunState.PAUSED:
		return
	current_state = RunState.PAUSED if is_paused else RunState.PLAYING
	get_tree().paused = is_paused
	_set_audio_paused(is_paused)

	run_paused.emit(is_paused)
	_sync_survival_nitro_ui()

func _set_audio_paused(is_paused: bool) -> void:
	if is_paused:
		if is_instance_valid(music_player) and music_player.playing:
			music_player.stream_paused = true
		for p in _sfx_players:
			if is_instance_valid(p) and p.playing:
				p.stream_paused = true
	else:
		if is_instance_valid(music_player) and music_player.stream_paused:
			music_player.stream_paused = false
		for p in _sfx_players:
			if is_instance_valid(p) and p.stream_paused:
				p.stream_paused = false

func toggle_pause() -> void:
	if current_state == RunState.PLAYING:
		pause_run(true)
	elif current_state == RunState.PAUSED:
		pause_run(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Deferred so a screen opened by this press can't receive the same Back press.
		_on_back_requested.call_deferred()
		return
	var is_background: bool = MobileSupport.is_going_to_background(what)
	# The app can be closed without another warning, so save this run's coins now.
	if (is_background or what == NOTIFICATION_WM_CLOSE_REQUEST) \
			and (current_state == RunState.PLAYING or current_state == RunState.PAUSED):
		_bank_survival_coins_to_wallet()
	if is_background and current_state == RunState.PLAYING:
		pause_run(true)

## Android Back: driving = pause, paused = resume, an open offer = its "no" choice,
## Game Over / level complete = main menu.
func _on_back_requested() -> void:
	match current_state:
		RunState.PLAYING:
			pause_run(true)
		RunState.PAUSED:
			if _is_nitro_offer_open:
				decline_survival_nitro_offer()
			elif is_instance_valid(ad_offer_panel) and ad_offer_panel.visible:
				finish_run("DECLINED EXTRA LIFE")
			elif is_instance_valid(pause_menu):
				pause_menu._on_resume_pressed()
		RunState.FINISHED:
			_on_menu_pressed()

func restart_run() -> void:
	if current_state == RunState.PAUSED:
		pause_run(false)
	start_run()

func _process(delta: float) -> void:
	if is_instance_valid(pause_menu) and pause_menu.handled_key_this_frame():
		return
	if Input.is_action_just_pressed("pause"):
		if _is_nitro_offer_open:
			return
		if current_state != RunState.FINISHED:
			toggle_pause()
		return
	if Input.is_action_just_pressed("restart"):
		start_run()
		return

	if current_state != RunState.PLAYING:
		return

	_check_vehicle_rollover(delta)

	survival_time += delta
	if is_instance_valid(vehicle):
		var dx: float = vehicle.global_position.x - _start_x
		survival_distance = maxf(survival_distance, dx / PX_PER_METER)
	_check_finish_ahead_toast()

	if is_instance_valid(hud) and hud.has_method("set_survival_stats"):
		hud.set_survival_stats(survival_time, survival_distance)

	if is_instance_valid(time_label):
		time_label.text = "TIME: %.1fs" % survival_time
	if is_instance_valid(distance_label):
		distance_label.text = "DIST: %dm" % int(survival_distance)

	if is_instance_valid(collectible_spawner):
		collectible_spawner.tick(delta)
	_burn_fuel(delta)
	_check_fuel_depletion(delta)

	# Update invulnerability cooldown
	if is_invulnerable:
		_invulnerability_timer -= delta
		if _invulnerability_timer <= 0.0:
			is_invulnerable = false

	# Dynamic difficulty scaling and hazard spawning
	if enable_obstacle_spawning:
		_spawn_roadside_proximity_hazards()

		# 1. Food Obstacles (with warning indicators)
		if difficulty_config.get("food_obstacles", true) and not obstacle_scenes.is_empty():
			var current_interval: float = maxf(min_spawn_interval, base_spawn_interval - (survival_time * difficulty_scale_rate))
			_spawn_timer += delta
			if _spawn_timer >= current_interval:
				_spawn_timer = 0.0
				_trigger_obstacle_spawn()

		# 2. Unburned Asteroids (WITHOUT warning indicators - Silent threat)
		if difficulty_config.get("unburned_asteroids", false) and unburned_asteroid_scene != null:
			_unburned_asteroid_timer += delta
			if _unburned_asteroid_timer >= _next_unburned_interval:
				_unburned_asteroid_timer = 0.0
				_schedule_next_unburned_asteroid()
				_trigger_unburned_asteroid_spawn()

		# 3. Burning Asteroids (WITHOUT warning indicators - Fiery threat, craters road)
		if difficulty_config.get("burning_asteroids", false) and burning_asteroid_scene != null:
			_burning_asteroid_timer += delta
			if _burning_asteroid_timer >= _next_burning_interval:
				_burning_asteroid_timer = 0.0
				_schedule_next_burning_asteroid()
				_trigger_burning_asteroid_spawn()

## Automatic Survival fuel consumption while driving (accelerating or moving/coasting).
## Stops when paused, locked, or run has ended. Fuel never drops below zero.
func _burn_fuel(delta: float) -> void:
	if not enable_collectibles or not is_instance_valid(vehicle):
		return
	if not bool(vehicle.get("is_active")) or bool(vehicle.get("is_input_locked")):
		return
	if not vehicle.has_method("consume_fuel"):
		return
	var scale_to_burn: float = 0.0
	if Input.is_action_pressed("accelerate"):
		scale_to_burn = fuel_burn_scale
	elif Input.is_action_pressed("brake_reverse") or (vehicle is RigidBody2D and absf((vehicle as RigidBody2D).linear_velocity.x) > 25.0):
		scale_to_burn = idle_driving_fuel_burn_scale
	if scale_to_burn > 0.0:
		vehicle.consume_fuel(float(vehicle.fuel_burn_rate) * scale_to_burn * delta)

## Triggers the existing Survival game-over flow once when fuel reaches zero and the car comes to a halt.
func _check_fuel_depletion(delta: float) -> void:
	if current_state != RunState.PLAYING or is_level_completed or not is_instance_valid(vehicle):
		_out_of_fuel_stop_timer = 0.0
		_out_of_fuel_coast_timer = 0.0
		return
	if not bool(vehicle.get("consumes_fuel")) or not ("current_fuel" in vehicle):
		return
	if float(vehicle.current_fuel) <= 0.0:
		_out_of_fuel_coast_timer += delta
		var speed: float = (vehicle as RigidBody2D).linear_velocity.length() if vehicle is RigidBody2D else 0.0
		if speed < 18.0:
			_out_of_fuel_stop_timer += delta
		else:
			_out_of_fuel_stop_timer = 0.0
		if _out_of_fuel_stop_timer >= out_of_fuel_stop_grace or _out_of_fuel_coast_timer >= out_of_fuel_max_coast_duration:
			finish_run("OUT OF FUEL!")
	else:
		_out_of_fuel_stop_timer = 0.0
		_out_of_fuel_coast_timer = 0.0

## Checks whether the vehicle is sustained upside-down beyond the configured grace period.
func _check_vehicle_rollover(delta: float) -> void:
	if current_state != RunState.PLAYING:
		return
	if not is_instance_valid(vehicle):
		_rollover_timer = 0.0
		return

	var rot: float = wrapf(vehicle.global_rotation, -PI, PI)
	var angle_deg: float = rad_to_deg(absf(rot))

	if angle_deg >= rollover_threshold_degrees:
		_rollover_timer += delta
		if _rollover_timer >= rollover_grace_duration:
			# FIX (issue 3): an overturn costs ONE life and the car is set back upright, on every
			# difficulty. Previously this called finish_run(), ending the whole run instantly
			# (no life deducted, no extra-life ad offer).
			_rollover_timer = 0.0
			_lose_life_and_recover("rollover")
	else:
		_rollover_timer = 0.0

## FIX (issues 1-3): one place for "the vehicle crashed / overturned".
## Deducts a life (debounced), then either puts the car back upright and drivable, or - if that
## was the last life - goes through the normal extra-life ad offer (all difficulties).
func _lose_life_and_recover(reason: String) -> void:
	if current_state != RunState.PLAYING:
		return
	register_obstacle_hit(reason)
	# Still racing (lives left, or the hit was inside the debounce window): the car must never be
	# left dead. If lives ran out, register_obstacle_hit() already paused for the ad offer.
	if current_state == RunState.PLAYING:
		_recover_vehicle_upright()

## Places the vehicle upright cleanly above the road at its current x and re-enables driving.
func _recover_vehicle_upright() -> void:
	if not is_instance_valid(vehicle):
		return
	var x: float = vehicle.global_position.x
	var pos := _compute_safe_vehicle_spawn_pos(x, vehicle)
	if vehicle.has_method("recover_vehicle"):
		vehicle.recover_vehicle(pos)
	elif vehicle.has_method("reset_vehicle"):
		vehicle.reset_vehicle(pos)
	else:
		vehicle.global_position = pos
		vehicle.rotation = 0.0
		if vehicle is RigidBody2D:
			vehicle.linear_velocity = Vector2.ZERO
			vehicle.angular_velocity = 0.0
	unlock_vehicle()
	_rollover_timer = 0.0

## Computes safe sky spawn Y above the camera viewport in world coordinates
func get_sky_spawn_y(target_x: float) -> float:
	var surface_y := get_terrain_surface_y(target_x)
	var spawn_y: float = surface_y + spawn_height_offset
	if is_instance_valid(follow_camera):
		var vp_h: float = float(ProjectSettings.get_setting("display/window/size/viewport_height", 720))
		# Without the phone framing, so obstacles drop from the same height on every device.
		var cam_zoom: float = follow_camera.get_gameplay_zoom() if follow_camera.has_method("get_gameplay_zoom") else follow_camera.zoom.y
		var half_vp_height := (vp_h * 0.5) / maxf(cam_zoom, 0.1)
		var cam_top_world_y := follow_camera.global_position.y - half_vp_height
		# Safe margin above visible top edge
		var offscreen_sky_y := cam_top_world_y - 80.0
		spawn_y = minf(spawn_y, offscreen_sky_y)
		spawn_y = maxf(spawn_y, surface_y - 750.0)
	else:
		spawn_y = minf(spawn_y, surface_y - 520.0)
	return spawn_y

func _trigger_obstacle_spawn() -> void:
	if not enable_obstacle_spawning or obstacle_scenes.is_empty():
		return

	var target_x: float = 0.0
	if is_instance_valid(vehicle):
		var veh_speed: float = 0.0
		if vehicle is RigidBody2D:
			veh_speed = maxf(0.0, (vehicle as RigidBody2D).linear_velocity.x)
		elif "linear_velocity" in vehicle:
			veh_speed = maxf(0.0, vehicle.linear_velocity.x)

		# Forward lead distance based on vehicle forward speed during obstacle fall duration (~0.9s)
		var lead_dist: float = veh_speed * 0.85
		target_x = vehicle.global_position.x + lead_dist + randf_range(140.0, 420.0)
	else:
		target_x = 200.0 + randf_range(50.0, 300.0)

	var surface_y := get_terrain_surface_y(target_x)
	var projected_ground_pos := Vector2(target_x, surface_y)

	# Spawn obstacle visibly from the sky above camera
	var obs := _spawn_obstacle_at(target_x)
	if not is_instance_valid(obs):
		return

	# Query obstacle for actual landing prediction and flight time
	var landing_pos: Vector2 = projected_ground_pos
	var impact_duration: float = warning_lead_time
	if obs.has_method("calculate_predicted_landing"):
		landing_pos = obs.calculate_predicted_landing()
	if obs.has_method("get_time_to_impact"):
		impact_duration = maxf(0.3, obs.get_time_to_impact())

	if bool(difficulty_config.get("food_warnings", true)):
		warning_requested.emit(landing_pos, impact_duration)
		if is_instance_valid(warning_scene):
			var w_inst := warning_scene.instantiate() as Node2D
			if is_instance_valid(w_inst):
				w_inst.global_position = landing_pos
				w_inst.z_index = 6
				if is_instance_valid(obstacle_container):
					obstacle_container.add_child(w_inst)
				else:
					add_child(w_inst)
				if w_inst.has_method("start_warning"):
					w_inst.start_warning(impact_duration)
				play_sfx(SFX_WARNING, -4.0)

var _last_obstacle_idx: int = -1

const ROADSIDE_HAZARD_FIRST_X: float = 1200.0
const ROADSIDE_HAZARD_SPACING: float = 1650.0
var _next_roadside_hazard_x: float = ROADSIDE_HAZARD_FIRST_X
var _next_roadside_hazard_idx: int = 0

## Places the signals/streetlights standing on road that has been generated so far. Asking for the
## surface height further ahead would make the terrain build the whole track up to the finish at once.
func _spawn_roadside_proximity_hazards() -> void:
	if not enable_obstacle_spawning or PROXIMITY_HAZARDS.is_empty():
		return
	if not bool(difficulty_config.get("proximity_hazards", false)):
		return
	var max_x: float = finish_world_x - FINISH_OBSTACLE_CLEAR_ZONE if finish_world_x > 0.0 else 48000.0
	while _next_roadside_hazard_x < max_x:
		var hx: float = _next_roadside_hazard_x
		if is_instance_valid(terrain_generator) and terrain_generator.next_attach_point.x < hx + 200.0:
			return
		var haz_scene: PackedScene = PROXIMITY_HAZARDS[_next_roadside_hazard_idx % PROXIMITY_HAZARDS.size()]
		if haz_scene != null:
			var haz := haz_scene.instantiate() as Node2D
			if is_instance_valid(haz):
				var sy: float = get_terrain_surface_y(hx)
				haz.global_position = Vector2(hx, sy)
				if is_instance_valid(obstacle_container):
					obstacle_container.add_child(haz)
				else:
					add_child(haz)
				if haz.has_signal("obstacle_hit") and not haz.obstacle_hit.is_connected(_on_obstacle_reported_hit):
					haz.obstacle_hit.connect(_on_obstacle_reported_hit.bind(haz))
		_next_roadside_hazard_idx += 1
		_next_roadside_hazard_x += ROADSIDE_HAZARD_SPACING

func _spawn_obstacle_at(target_x: float) -> Node2D:
	if not enable_obstacle_spawning or current_state != RunState.PLAYING or obstacle_scenes.is_empty():
		return null
	if _is_in_finish_clear_zone(target_x):
		return null

	var scene_idx := randi() % obstacle_scenes.size()
	if obstacle_scenes.size() > 1 and scene_idx == _last_obstacle_idx:
		scene_idx = (scene_idx + 1 + (randi() % (obstacle_scenes.size() - 1))) % obstacle_scenes.size()
	_last_obstacle_idx = scene_idx
	var selected_scene: PackedScene = obstacle_scenes[scene_idx]
	if selected_scene == null:
		return null

	var obs := selected_scene.instantiate() as Node2D
	if not is_instance_valid(obs):
		return null

	var surface_y := get_terrain_surface_y(target_x)
	var spawn_y := get_sky_spawn_y(target_x)

	if "ground_y" in obs:
		obs.ground_y = surface_y
	if "terrain_generator" in obs:
		obs.terrain_generator = terrain_generator

	obs.global_position = Vector2(target_x, spawn_y)

	if is_instance_valid(obstacle_container):
		obstacle_container.add_child(obs)
	else:
		add_child(obs)

	if obs.has_method("setup_spawn"):
		obs.setup_spawn(target_x, spawn_y, surface_y, terrain_generator)
	else:
		obs.global_position = Vector2(target_x, spawn_y)

	if obs.has_signal("obstacle_hit") and not obs.obstacle_hit.is_connected(_on_obstacle_reported_hit):
		obs.obstacle_hit.connect(_on_obstacle_reported_hit.bind(obs))

	return obs

func _trigger_unburned_asteroid_spawn() -> Node2D:
	if not enable_obstacle_spawning or current_state != RunState.PLAYING or unburned_asteroid_scene == null:
		return null
	if not bool(difficulty_config.get("unburned_asteroids", false)):
		return null

	var target_x: float = 0.0
	if is_instance_valid(vehicle):
		var veh_speed: float = 0.0
		if vehicle is RigidBody2D:
			veh_speed = maxf(0.0, (vehicle as RigidBody2D).linear_velocity.x)
		elif "linear_velocity" in vehicle:
			veh_speed = maxf(0.0, vehicle.linear_velocity.x)
		var lead_dist: float = veh_speed * 0.8
		target_x = vehicle.global_position.x + lead_dist + randf_range(160.0, 440.0)
	else:
		target_x = 250.0 + randf_range(50.0, 300.0)
	if _is_in_finish_clear_zone(target_x):
		return null

	var surface_y := get_terrain_surface_y(target_x)
	var spawn_y := get_sky_spawn_y(target_x)

	var ast := unburned_asteroid_scene.instantiate() as Node2D
	if not is_instance_valid(ast):
		return null

	ast.global_position = Vector2(target_x, spawn_y)
	if is_instance_valid(obstacle_container):
		obstacle_container.add_child(ast)
	else:
		add_child(ast)

	if ast.has_method("setup_spawn"):
		ast.setup_spawn(target_x, spawn_y, surface_y, terrain_generator)

	if ast.has_signal("obstacle_hit") and not ast.obstacle_hit.is_connected(_on_obstacle_reported_hit):
		ast.obstacle_hit.connect(_on_obstacle_reported_hit.bind(ast))

	# CRITICAL: NO WARNING SIGN CREATED FOR ASTEROIDS!
	return ast

func _trigger_burning_asteroid_spawn() -> Node2D:
	if not enable_obstacle_spawning or current_state != RunState.PLAYING or burning_asteroid_scene == null:
		return null

	var target_x: float = 0.0
	if is_instance_valid(vehicle):
		var veh_speed: float = 0.0
		if vehicle is RigidBody2D:
			veh_speed = maxf(0.0, (vehicle as RigidBody2D).linear_velocity.x)
		elif "linear_velocity" in vehicle:
			veh_speed = maxf(0.0, vehicle.linear_velocity.x)
		var lead_dist: float = veh_speed * 0.75
		target_x = vehicle.global_position.x + lead_dist + randf_range(180.0, 460.0)
	else:
		target_x = 300.0 + randf_range(50.0, 300.0)
	if _is_in_finish_clear_zone(target_x):
		return null

	var surface_y := get_terrain_surface_y(target_x)
	var spawn_y := get_sky_spawn_y(target_x)

	var b_ast := burning_asteroid_scene.instantiate() as Node2D
	if not is_instance_valid(b_ast):
		return null

	b_ast.global_position = Vector2(target_x, spawn_y)
	if "create_pothole_on_impact" in b_ast:
		# The pothole is created by _on_burning_asteroid_ground_impact(), so the asteroid must not add its own.
		b_ast.create_pothole_on_impact = false

	if is_instance_valid(obstacle_container):
		obstacle_container.add_child(b_ast)
	else:
		add_child(b_ast)

	if b_ast.has_method("setup_spawn"):
		b_ast.setup_spawn(target_x, spawn_y, surface_y, terrain_generator, follow_camera)

	if b_ast.has_signal("obstacle_hit") and not b_ast.obstacle_hit.is_connected(_on_obstacle_reported_hit):
		b_ast.obstacle_hit.connect(_on_obstacle_reported_hit.bind(b_ast))

	if b_ast.has_signal("burning_impact_occurred") and not b_ast.burning_impact_occurred.is_connected(_on_burning_asteroid_ground_impact):
		b_ast.burning_impact_occurred.connect(_on_burning_asteroid_ground_impact)

	# CRITICAL: NO WARNING SIGN CREATED FOR ASTEROIDS!
	return b_ast

func _on_burning_asteroid_ground_impact(impact_pos: Vector2, surface_angle: float) -> void:
	if bool(difficulty_config.get("potholes", false)):
		create_pothole_at(impact_pos, surface_angle)

func create_pothole_at(pos: Vector2, angle: float = 0.0) -> Node2D:
	if pothole_scene == null:
		return null
	var pot := pothole_scene.instantiate() as Node2D
	if not is_instance_valid(pot):
		return null

	if pot.has_method("setup_pothole"):
		pot.setup_pothole(pos, angle, terrain_generator, follow_camera)
	else:
		pot.global_position = pos
		pot.rotation = angle

	if is_instance_valid(obstacle_container):
		obstacle_container.add_child(pot)
	else:
		add_child(pot)

	_active_potholes.append(pot)
	if pot.has_signal("vehicle_entered_pothole"):
		pot.vehicle_entered_pothole.connect(func(_veh, _pos): play_sfx(SFX_POTHOLE, -2.0))
	return pot

func _on_obstacle_reported_hit(obstacle_id: String, hit_pos: Vector2, obs_ref: Node = null, _extra: Node = null) -> void:
	var actual_obs: Node = obs_ref if is_instance_valid(obs_ref) else _extra
	if is_instance_valid(actual_obs):
		var can_dmg: Variant = actual_obs.get("can_damage_vehicle")
		if can_dmg != null and not bool(can_dmg):
			return
		var touched_g: Variant = actual_obs.get("has_touched_ground")
		if touched_g != null and bool(touched_g):
			return
	if is_instance_valid(shield) and shield.is_protecting():
		shield.absorb_impact(hit_pos)
		return
	register_obstacle_hit(obstacle_id, actual_obs)

## Authoritative method to register an obstacle hit.
## Enforces debounce so multi-body vehicle collision in the same frame deducts only 1 life.
func register_obstacle_hit(_obstacle_id: String = "", obstacle_node: Node = null) -> bool:
	if current_state != RunState.PLAYING:
		return false
	if is_instance_valid(obstacle_node):
		var obs_instance_id: int = obstacle_node.get_instance_id()
		if _damaged_obstacle_ids.has(obs_instance_id):
			return false
		var can_dmg: Variant = obstacle_node.get("can_damage_vehicle")
		if can_dmg != null and not bool(can_dmg):
			return false
		var touched_g: Variant = obstacle_node.get("has_touched_ground")
		if touched_g != null and bool(touched_g):
			return false
		# The bubble absorbs obstacle hits instead of losing a life.
		if is_instance_valid(shield) and shield.is_protecting():
			_damaged_obstacle_ids[obs_instance_id] = true
			shield.absorb_impact((obstacle_node as Node2D).global_position if obstacle_node is Node2D else (vehicle as Node2D).global_position)
			return false
		_damaged_obstacle_ids[obs_instance_id] = true
	if is_invulnerable:
		return false

	# Play collision impact SFX for confirmed hit
	_play_obstacle_impact_sfx(_obstacle_id, obstacle_node)

	# Apply debounce invulnerability window
	is_invulnerable = true
	_invulnerability_timer = invulnerability_duration

	current_lives = maxi(0, current_lives - 1)
	_update_heart_display()
	lives_changed.emit(current_lives, max_lives)

	if current_lives <= 0:
		_handle_lives_depleted()

	return true

func _handle_lives_depleted() -> void:
	lock_vehicle()
	if not extra_life_used:
		_prompt_extra_life_ad()
	else:
		finish_run("NO LIVES REMAINING")

func _survival_claim_id() -> String:
	if _run_id.is_empty():
		_run_counter += 1
		_run_id = "survival_%d_%d" % [int(Time.get_unix_time_from_system()), _run_counter]
	return "%s:survival_extra_life" % _run_id

func _prompt_extra_life_ad() -> void:
	current_state = RunState.PAUSED
	lock_vehicle()
	_sync_survival_nitro_ui()
	var claim_id := _survival_claim_id()
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.set_reward_context({
			"mode": "survival",
			"claim_id": claim_id,
			"reward_type": "extra_life",
			"bonus_coins": 0,
			"label": "WATCH AD — +1 EXTRA LIFE",
			"on_claimed": func(res: Dictionary) -> void: _on_reward_result_received(res),
		})
	if is_instance_valid(ad_offer_panel):
		ad_offer_panel.visible = true
	else:
		request_ad_extra_life()

func request_ad_extra_life() -> void:
	if _reward_request_active:
		return
	if extra_life_used:
		finish_run("EXTRA LIFE ALREADY USED")
		return

	if reward_provider == null:
		reward_provider = SurvivalRewardProvider.new()

	_reward_request_active = true
	var claim_id := _survival_claim_id()
	if is_instance_valid(ad_offer_panel):
		var watch_btn := ad_offer_panel.find_child("WatchAdButton", true, false) as Button
		if is_instance_valid(watch_btn):
			watch_btn.disabled = true
	reward_provider.request_reward("extra_life", _on_reward_result_received, claim_id)

func _on_reward_result_received(result: Dictionary) -> void:
	_reward_request_active = false
	if is_instance_valid(ad_offer_panel):
		var watch_btn := ad_offer_panel.find_child("WatchAdButton", true, false) as Button
		if is_instance_valid(watch_btn):
			watch_btn.disabled = false
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.clear_reward_context("survival")
	var success: bool = bool(result.get("success", false))
	if success and not extra_life_used:
		extra_life_used = true
		current_lives = 1
		current_state = RunState.PLAYING
		if is_instance_valid(ad_offer_panel):
			ad_offer_panel.visible = false
		_update_heart_display()
		lives_changed.emit(current_lives, max_lives)
		# FIX: continue with the car upright and drivable (it may have died upside down / crashed)
		_recover_vehicle_upright()
		# Short grace period so the revived car isn't instantly hit again
		is_invulnerable = true
		_invulnerability_timer = maxf(invulnerability_duration, 1.5)
		_sync_survival_nitro_ui()
		if _is_finish_pending:
			_on_finish_line_crossed()
	else:
		if is_instance_valid(ad_offer_panel):
			ad_offer_panel.visible = false
		finish_run("EXTRA LIFE SKIPPED OR FAILED")

func _on_vehicle_crashed() -> void:
	# FIX (issue 2): the vehicle's roof crash detector switches the car off (is_active = false).
	# Previously Survival only deducted a life and never switched it back on, so the car stopped
	# dead mid-race (and inside the 0.8s debounce window it died without even losing a life).
	_lose_life_and_recover("crash")

func _is_fatal_survival_reason(reason: String) -> bool:
	var r: String = reason.strip_edges().to_upper()
	if r == "OUT OF FUEL!" or r.contains("COMPLETE"):
		return false
	return r in [
		"NO LIVES REMAINING",
		"EXTRA LIFE ALREADY USED",
		"EXTRA LIFE SKIPPED OR FAILED",
		"GAME OVER",
		"CRASHED",
	]

func finish_run(reason: String = "GAME OVER") -> void:
	# Reaching the finish line and finishing a run are exclusive end states triggered once.
	if current_state == RunState.FINISHED or is_level_completed:
		return
	_run_generation += 1
	_is_nitro_offer_open = false
	if is_instance_valid(hud) and hud.has_method("hide_survival_nitro_offer"):
		hud.hide_survival_nitro_offer()
	_bank_survival_coins_to_wallet()
	current_state = RunState.FINISHED
	if _is_fatal_survival_reason(reason):
		HapticsManager.play_death_haptic()
	if is_instance_valid(shield):
		shield.reset_run(false)
	_sync_shield_ui()
	Input.action_release("nitro")
	lock_vehicle()
	_sync_survival_nitro_ui()
	if is_instance_valid(ad_offer_panel):
		ad_offer_panel.visible = false
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.clear_reward_context("survival")
		# Only count final game-over (never after a lost life or before the extra-life offer).
		ad_svc.record_completed_session("survival")
	if is_instance_valid(game_over_panel):
		game_over_panel.visible = true
		var reason_lbl: Label = game_over_panel.get_node_or_null("%ReasonLabel")
		if is_instance_valid(reason_lbl):
			reason_lbl.text = reason
	run_finished.emit(survival_time, survival_distance, reason)

func _update_heart_display() -> void:
	if is_instance_valid(hud) and hud.has_method("set_survival_lives"):
		hud.set_survival_lives(current_lives, max_lives)

	if not is_instance_valid(heart_container):
		return

	var hearts := heart_container.get_children()
	for i in range(hearts.size()):
		var heart_rect = hearts[i] as TextureRect
		if is_instance_valid(heart_rect):
			if i < current_lives:
				heart_rect.texture = GameHUD.HEART_FULL_TEX
			else:
				heart_rect.texture = GameHUD.HEART_EMPTY_TEX

func _clear_active_obstacles() -> void:
	if is_instance_valid(obstacle_container):
		for child in obstacle_container.get_children():
			obstacle_container.remove_child(child)
			child.queue_free()
	for p in _active_potholes:
		if is_instance_valid(p):
			p.queue_free()
	_active_potholes.clear()
	for child in get_children():
		if child is ObstacleWarningClass or child.has_method("start_warning") or child is GroundShadowClass or child.has_method("update_landing_state") or child is PotholeHazardClass:
			remove_child(child)
			child.queue_free()

func _on_retry_pressed() -> void:
	if _exit_busy or _reward_request_active:
		return
	var ad_svc := get_node_or_null("/root/AdMobService")
	if current_state == RunState.FINISHED and ad_svc != null:
		_exit_busy = true
		ad_svc.try_show_interstitial("survival_exit", func() -> void:
			_exit_busy = false
			start_run()
		)
		return
	start_run()

func _on_menu_pressed() -> void:
	if _exit_busy or _reward_request_active:
		return
	var was_finished := (current_state == RunState.FINISHED)
	if is_instance_valid(victory_confetti):
		victory_confetti.reset()
	if is_instance_valid(shield):
		shield.reset_run(false)
		_sync_shield_ui()
	_is_nitro_offer_open = false
	if is_instance_valid(hud) and hud.has_method("hide_survival_nitro_offer"):
		hud.hide_survival_nitro_offer()
	_bank_survival_coins_to_wallet()
	_stop_bgm()
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.clear_reward_context("survival")
	if was_finished and ad_svc != null:
		_exit_busy = true
		ad_svc.try_show_interstitial("survival_exit", func() -> void:
			_exit_busy = false
			return_to_main_menu_requested.emit()
		)
		return
	return_to_main_menu_requested.emit()

func _exit_tree() -> void:
	_stop_bgm()

## Configures a vehicle for Survival Mode nitro rules:
## disabled until bought, zero passive recharge/drain so nitro only reduces on user use.
func _configure_vehicle_for_survival(veh: Node, unlocked: bool) -> void:
	if not is_instance_valid(veh):
		return
	if "reverse_torque_scale" in veh:
		veh.reverse_torque_scale = SURVIVAL_REVERSE_TORQUE_SCALE
	if "nitro_enabled" in veh:
		veh.nitro_enabled = unlocked
	if "nitro_recharge_rate" in veh:
		veh.nitro_recharge_rate = 0.0
	if "nitro_min_activation_energy" in veh:
		veh.nitro_min_activation_energy = 0.0
	var target_amount: float = float(veh.max_nitro) if (unlocked and "max_nitro" in veh) else 0.0
	if veh.has_method("set_nitro_amount"):
		veh.set_nitro_amount(target_amount)
	elif "current_nitro" in veh:
		veh.current_nitro = target_amount

## Returns how many nitro tanks (`200` coins each) the player can currently afford.
func get_max_affordable_nitro_charges() -> int:
	if not is_instance_valid(collectible_spawner) or nitro_coin_cost <= 0:
		return 0
	return collectible_spawner.coins_collected / nitro_coin_cost

## Returns true when the player has enough Survival coins to buy `charges` nitro tank(s).
func can_buy_survival_nitro(charges: int = 1) -> bool:
	if charges <= 0:
		return false
	if current_state != RunState.PLAYING and not _is_nitro_offer_open:
		return false
	if not is_instance_valid(collectible_spawner) or not is_instance_valid(vehicle):
		return false
	return collectible_spawner.coins_collected >= (nitro_coin_cost * charges)

## Pauses the run at a 200-coin milestone and asks the player to buy nitro (1x or Nx) or keep coins in wallet.
func _prompt_nitro_offer() -> void:
	if _is_nitro_offer_open or current_state != RunState.PLAYING:
		return
	_is_nitro_offer_open = true
	Input.action_release("accelerate")
	Input.action_release("brake_reverse")
	Input.action_release("tilt_left")
	Input.action_release("tilt_right")
	Input.action_release("nitro")
	current_state = RunState.PAUSED
	get_tree().paused = true
	_set_audio_paused(true)
	survival_nitro_offer_opened.emit(nitro_coin_cost)
	if is_instance_valid(hud) and hud.has_method("show_survival_nitro_offer"):
		var max_charges: int = maxi(1, get_max_affordable_nitro_charges())
		hud.show_survival_nitro_offer(nitro_coin_cost, collectible_spawner.coins_collected, max_charges)

func _close_nitro_offer_and_resume() -> void:
	_is_nitro_offer_open = false
	if is_instance_valid(hud) and hud.has_method("hide_survival_nitro_offer"):
		hud.hide_survival_nitro_offer()
	current_state = RunState.PLAYING
	get_tree().paused = false
	_set_audio_paused(false)
	_sync_survival_nitro_ui()
	if is_instance_valid(hud) and hud.has_method("reapply_held_pedals"):
		hud.reapply_held_pedals()

## Purchases `charges` nitro tank(s) when the player chooses YES on the pause prompt (or via direct call).
func accept_survival_nitro_offer(charges: int = 1) -> bool:
	return buy_survival_nitro(charges)

## Stores the collected coins in the player's wallet and resumes driving.
func decline_survival_nitro_offer() -> void:
	if not _is_nitro_offer_open:
		return
	_bank_survival_coins_to_wallet()
	if is_instance_valid(collectible_spawner):
		_next_nitro_prompt_coins = collectible_spawner.coins_collected + nitro_coin_cost
	_close_nitro_offer_and_resume()
	if is_instance_valid(hud) and hud.has_method("show_toast"):
		hud.show_toast("COINS SAVED!", "Stored in Wallet (%d total)" % SaveManager.get_total_coins(), Color(1.0, 0.85, 0.2))

## Handles Nitro button taps in Survival Mode:
## - If Nitro is already active, lets the player fire it immediately.
## - If not active and coins < 200, blocks activation and displays a top notification.
## - If not active and coins >= 200, deducts 200 coins once (with rapid-tap debounce) and returns true
##   so the caller can use the existing Nitro activation path.
func handle_survival_nitro_button_down() -> bool:
	if current_state != RunState.PLAYING or not is_instance_valid(vehicle):
		return false
	if has_survival_nitro:
		return true

	if _is_purchasing_nitro or _nitro_purchase_cooldown > 0.0:
		return false

	var cur_coins: int = collectible_spawner.coins_collected if is_instance_valid(collectible_spawner) else 0
	if cur_coins < nitro_coin_cost or not can_buy_survival_nitro(1):
		if is_instance_valid(hud) and hud.has_method("show_toast"):
			hud.show_toast(
				"Collect %d coins to unlock Nitro!" % nitro_coin_cost,
				"%d / %d Coins" % [cur_coins, nitro_coin_cost],
				Color(1.0, 0.72, 0.25)
			)
		return false

	_is_purchasing_nitro = true
	var bought: bool = buy_survival_nitro(1)
	if bought:
		_nitro_purchase_cooldown = NITRO_PURCHASE_COOLDOWN_SEC
	_is_purchasing_nitro = false
	return bought

## Purchases `charges` nitro tank(s) (`nitro_coin_cost` each) and stacks them (1x, 2x, 3x...).
func buy_survival_nitro(charges: int = 1) -> bool:
	if not can_buy_survival_nitro(charges):
		return false
	var total_cost: int = nitro_coin_cost * charges
	if not collectible_spawner.spend_coins(total_cost):
		return false
	# Keep SaveManager wallet consistent if any of the spent coins had previously been banked.
	if collectible_spawner.coins_collected < _run_coins_banked:
		SaveManager.spend_coins(_get_wallet_value(_run_coins_banked) - _get_wallet_value(collectible_spawner.coins_collected))
		_run_coins_banked = collectible_spawner.coins_collected

	var was_unlocked: bool = has_survival_nitro
	survival_nitro_charges += charges
	has_survival_nitro = true
	_next_nitro_prompt_coins = collectible_spawner.coins_collected + nitro_coin_cost
	if not was_unlocked:
		_configure_vehicle_for_survival(vehicle, true)
	survival_nitro_purchased.emit()
	if _is_nitro_offer_open:
		_close_nitro_offer_and_resume()
	else:
		_sync_survival_nitro_ui()
	if is_instance_valid(hud) and hud.has_method("show_toast"):
		var remaining: int = collectible_spawner.coins_collected if is_instance_valid(collectible_spawner) else 0
		var badge := "%dX NITRO ACTIVATED!" % survival_nitro_charges if survival_nitro_charges > 1 else "NITRO ACTIVATED!"
		hud.show_toast(badge, "-%d Coins (%d left)" % [total_cost, remaining], Color(0.25, 0.9, 1.0))
	return true

func _bank_survival_coins_to_wallet() -> void:
	if not is_instance_valid(collectible_spawner):
		return
	var unbanked: int = collectible_spawner.coins_collected - _run_coins_banked
	if unbanked > 0:
		var already_paid: int = _get_wallet_value(_run_coins_banked)
		_run_coins_banked += unbanked
		SaveManager.add_coins(_get_wallet_value(_run_coins_banked) - already_paid)

## Wallet coins paid for `run_coins`, after the difficulty multiplier (Easy 1x, Medium 1.5x, Hard 2x).
func _get_wallet_value(run_coins: int) -> int:
	return int(float(run_coins) * float(difficulty_config.get("score_multiplier", 1.0)))

## Adds stunt rewards (flips, big air, clean landings) to this run's coins.
func add_coins(amount: int) -> void:
	if current_state == RunState.PLAYING and is_instance_valid(collectible_spawner):
		collectible_spawner.add_coins(amount)

func _on_survival_coins_changed(total_coins: int) -> void:
	_sync_survival_nitro_ui()
	if current_state == RunState.PLAYING and not has_survival_nitro:
		if total_coins >= nitro_coin_cost:
			if not _nitro_unlock_toast_shown:
				_nitro_unlock_toast_shown = true
				if is_instance_valid(hud) and hud.has_method("show_toast"):
					hud.show_toast("NITRO UNLOCKED!", "Tap Nitro button anytime (%d Coins)" % nitro_coin_cost, Color(0.25, 0.9, 1.0))
		else:
			_nitro_unlock_toast_shown = false

# =========================================================================
# GEMSTONE COLLECTION + SHIELD
# =========================================================================

func _on_gem_collected(_gem: SurvivalGem) -> void:
	if is_instance_valid(shield):
		shield.collect_gem()

## Manual activation from the HUD Shield button. Locked until 5 gems are collected.
func handle_survival_shield_button() -> bool:
	if current_state != RunState.PLAYING:
		return false
	if not is_instance_valid(shield):
		return false
	var did_activate: bool = shield.activate()
	if did_activate and is_instance_valid(hud) and hud.has_method("show_toast"):
		hud.show_toast("SHIELD ACTIVE!", "10 seconds of protection", Color(0.25, 0.95, 1.0))
	return did_activate

func _on_shield_gems_changed(current: int, required: int) -> void:
	survival_gems_changed.emit(current, required)
	if is_instance_valid(hud) and hud.has_method("set_survival_gems"):
		hud.set_survival_gems(current, required)

func _on_shield_charge_ready_changed(ready: bool) -> void:
	if ready and is_instance_valid(hud) and hud.has_method("show_toast"):
		hud.show_toast("SHIELD READY!", "Tap the shield button (10s protection)", Color(0.25, 0.95, 1.0))
	_sync_shield_ui()

func _on_shield_state_changed(ready: bool, active: bool, remaining: float) -> void:
	if is_instance_valid(collectible_spawner) and collectible_spawner.is_gems_suppressed() != active:
		collectible_spawner.set_gems_suppressed(active)
	survival_shield_state_changed.emit(ready, active, remaining)
	if is_instance_valid(hud) and hud.has_method("set_survival_shield_state"):
		hud.set_survival_shield_state(ready, active, remaining)

func _sync_shield_ui() -> void:
	var ready: bool = false
	var active: bool = false
	var remaining: float = 0.0
	var gems: int = 0
	var required: int = SurvivalShield.GEMS_REQUIRED
	if is_instance_valid(shield):
		ready = shield.has_charge
		active = shield.is_active
		remaining = shield.time_remaining
		gems = shield.gems
	if is_instance_valid(collectible_spawner) and collectible_spawner.is_gems_suppressed() != active:
		collectible_spawner.set_gems_suppressed(active)
		required = SurvivalShield.GEMS_REQUIRED
	survival_gems_changed.emit(gems, required)
	survival_shield_state_changed.emit(ready, active, remaining)
	if is_instance_valid(hud):
		if hud.has_method("set_survival_gems"):
			hud.set_survival_gems(gems, required)
		if hud.has_method("set_survival_shield_state"):
			hud.set_survival_shield_state(ready, active, remaining)

## Public refresh used by the shared HUD when it binds mid-run.
func sync_shield_ui() -> void:
	_sync_shield_ui()

func _on_vehicle_nitro_changed(current: float, _max_val: float) -> void:
	if has_survival_nitro and current <= 0.0:
		survival_nitro_charges = maxi(0, survival_nitro_charges - 1)
		if survival_nitro_charges > 0:
			if is_instance_valid(vehicle) and vehicle.has_method("set_nitro_amount"):
				vehicle.set_nitro_amount(float(vehicle.max_nitro))
			_sync_survival_nitro_ui()
		else:
			has_survival_nitro = false
			var cur_coins: int = collectible_spawner.coins_collected if is_instance_valid(collectible_spawner) else 0
			_next_nitro_prompt_coins = maxi(nitro_coin_cost, cur_coins + 1) if cur_coins >= nitro_coin_cost else nitro_coin_cost
			_nitro_unlock_toast_shown = (cur_coins >= nitro_coin_cost)
			Input.action_release("nitro")
			if is_instance_valid(vehicle):
				if "nitro_enabled" in vehicle:
					vehicle.nitro_enabled = false
				if vehicle.has_method("set_nitro_active"):
					vehicle.set_nitro_active(false)
			_sync_survival_nitro_ui()

func _sync_survival_nitro_ui() -> void:
	var can_buy: bool = can_buy_survival_nitro(1)
	survival_nitro_state_changed.emit(can_buy, nitro_coin_cost, has_survival_nitro, survival_nitro_charges)
	if is_instance_valid(hud) and hud.has_method("set_survival_nitro_state"):
		hud.set_survival_nitro_state(can_buy, nitro_coin_cost, has_survival_nitro, survival_nitro_charges)

# =========================================================================
# DESTINATION & FINISH LINE (distance-based Survival)
# =========================================================================

## Creates the single finish-gate instance (reused across restarts) and hooks it to the terrain.
func _setup_finish_line() -> void:
	if is_instance_valid(finish_line):
		return
	finish_line = FinishLineScene.instantiate() as SurvivalFinishLine
	add_child(finish_line)
	# Draw order: after the terrain (road marking over the road), before the car.
	if is_instance_valid(vehicle_slot):
		move_child(finish_line, vehicle_slot.get_index())
	finish_line.setup(vehicle, follow_camera)
	finish_line.finish_crossed.connect(_on_finish_line_crossed)
	if is_instance_valid(terrain_generator) and not terrain_generator.finish_area_built.is_connected(_on_finish_area_built):
		terrain_generator.finish_area_built.connect(_on_finish_area_built)

func _setup_level_complete_panel() -> void:
	if is_instance_valid(level_complete_panel):
		return
	var ui_layer := get_node_or_null("UILayer")
	if not is_instance_valid(ui_layer):
		return
	level_complete_panel = LevelCompletePanelClass.new()
	ui_layer.add_child(level_complete_panel)
	level_complete_panel.restart_pressed.connect(restart_run)
	level_complete_panel.menu_pressed.connect(_on_menu_pressed)
	# Added after the panel so the confetti falls over the whole finish scene. It ignores input,
	# so the RESTART / MAIN MENU buttons stay usable underneath it.
	if not is_instance_valid(victory_confetti):
		victory_confetti = VictoryConfettiClass.new()
		ui_layer.add_child(victory_confetti)

## Resets the destination state for a new run of the selected difficulty.
func _prepare_destination(start_x: float) -> void:
	is_level_completed = false
	completed_distance_m = 0.0
	has_played_victory_effect = false
	if is_instance_valid(victory_confetti):
		victory_confetti.reset()
	_finish_brake_timer = 0.0
	_finish_ahead_toast_shown = false
	destination_distance_m = SurvivalDifficultyConfig.get_destination_distance(selected_difficulty)
	finish_world_x = start_x + destination_distance_m * PX_PER_METER
	if is_instance_valid(level_complete_panel):
		level_complete_panel.hide_panel()
	if is_instance_valid(finish_line):
		finish_line.setup(vehicle, follow_camera)
		finish_line.reset_for_run(finish_world_x)
	if is_instance_valid(terrain_generator):
		terrain_generator.set_finish_line(finish_world_x)

## The terrain generator built the flat finish pad: drop the gate onto the road there.
func _on_finish_area_built(world_x: float, surface_y: float) -> void:
	if is_instance_valid(finish_line) and is_equal_approx(world_x, finish_world_x):
		finish_line.place_at(world_x, surface_y)

func _is_in_finish_clear_zone(world_x: float) -> bool:
	return finish_world_x > 0.0 and world_x >= finish_world_x - FINISH_OBSTACLE_CLEAR_ZONE

func _check_finish_ahead_toast() -> void:
	if _finish_ahead_toast_shown or destination_distance_m <= 0.0:
		return
	var remaining: float = destination_distance_m - survival_distance
	if remaining > 0.0 and remaining <= FINISH_AHEAD_TOAST_METERS:
		_finish_ahead_toast_shown = true
		if is_instance_valid(hud) and hud.has_method("show_toast"):
			hud.show_toast("FINISH LINE AHEAD!", "%dm TO GO" % int(ceilf(remaining)), Color(1.0, 0.84, 0.16))

## The car physically crossed the finish line (SurvivalFinishLine trigger). Fires once per run.
func _on_finish_line_crossed() -> void:
	if is_level_completed:
		return
	if current_state != RunState.PLAYING:
		# The gate fires only once, so remember it for when the extra life is accepted.
		_is_finish_pending = current_state == RunState.PAUSED
		return
	_is_finish_pending = false
	is_level_completed = true
	current_state = RunState.FINISHED  # stops timers, spawning, damage, rollover and life loss
	_run_generation += 1               # invalidates any delayed spawn callbacks
	if is_instance_valid(vehicle):
		survival_distance = maxf(survival_distance, (vehicle.global_position.x - _start_x) / PX_PER_METER)
	completed_distance_m = survival_distance
	if is_instance_valid(hud) and hud.has_method("set_survival_stats"):
		hud.set_survival_stats(survival_time, survival_distance)

	# Hand control away from the player: the car coasts through the gate and brakes to a stop.
	for action in ["accelerate", "brake_reverse", "tilt_left", "tilt_right", "nitro"]:
		Input.action_release(action)
	if is_instance_valid(vehicle):
		if vehicle.has_method("set_nitro_active"):
			vehicle.set_nitro_active(false)
		if "is_active" in vehicle:
			vehicle.is_active = false
	_finish_brake_timer = FINISH_BRAKE_DURATION

	_is_nitro_offer_open = false
	if is_instance_valid(hud) and hud.has_method("hide_survival_nitro_offer"):
		hud.hide_survival_nitro_offer()
	_bank_survival_coins_to_wallet()
	_sync_survival_nitro_ui()

	if is_instance_valid(finish_line):
		finish_line.play_celebration()
	_play_victory_effect()

	var gen := _run_generation
	get_tree().create_timer(LEVEL_COMPLETE_PANEL_DELAY, true).timeout.connect(func():
		if gen == _run_generation and is_level_completed:
			_show_level_complete_panel()
	)
	level_completed.emit(selected_difficulty, destination_distance_m, completed_distance_m, survival_time)

## Confetti celebration: only for a genuinely completed level, and only once per run.
func _play_victory_effect() -> void:
	if not is_level_completed or has_played_victory_effect:
		return
	has_played_victory_effect = true
	if is_instance_valid(victory_confetti):
		victory_confetti.play_once()

func _show_level_complete_panel() -> void:
	if is_instance_valid(level_complete_panel):
		level_complete_panel.show_result(SurvivalDifficultyConfig.get_difficulty_name(selected_difficulty),
			destination_distance_m, completed_distance_m, survival_time)

## Post-finish braking: bleeds off the car's speed over a short distance, then locks it in place.
func _physics_process(delta: float) -> void:
	if _nitro_purchase_cooldown > 0.0 and current_state == RunState.PLAYING:
		_nitro_purchase_cooldown = maxf(0.0, _nitro_purchase_cooldown - delta)
	if _finish_brake_timer <= 0.0 or not is_level_completed:
		return
	_finish_brake_timer -= delta
	if not is_instance_valid(vehicle):
		_finish_brake_timer = 0.0
		return
	var damp: float = clampf(1.0 - 4.5 * delta, 0.0, 1.0)
	for body in [vehicle, vehicle.get("rear_wheel"), vehicle.get("front_wheel")]:
		if body is RigidBody2D:
			body.linear_velocity *= damp
			body.angular_velocity *= damp
	var speed: float = (vehicle as RigidBody2D).linear_velocity.length() if vehicle is RigidBody2D else 0.0
	if _finish_brake_timer <= 0.0 or speed < 12.0:
		_finish_brake_timer = 0.0
		lock_vehicle()

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [ShieldScene, FinishLineScene, DEFAULT_OBSTACLES, PROXIMITY_HAZARDS, DEFAULT_WARNING,
		DEFAULT_UNBURNED_ASTEROID, DEFAULT_BURNING_ASTEROID, DEFAULT_POTHOLE]
