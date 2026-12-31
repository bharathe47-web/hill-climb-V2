class_name LeafFallController
extends Node2D

## LeafFallController: Self-contained ambient spring leaf & blossom-petal system
## for Endless Mode's 300m Normal Land countryside segments.
## Purely visual/cosmetic: zero gameplay, physics, camera, collision, or audio side effects.

signal segment_rolled(segment_id: int, enabled: bool)
signal leaf_fall_started(segment_id: int)
signal leaf_fall_stopped(segment_id: int)

const LEAF_FALL_CHANCE: float = 0.75
const LEAF_SPAWN_RATE: float = 12.0
const LEAF_START_LOCAL_M: float = 150.0
const LEAF_STOP_SPAWN_LOCAL_M: float = 280.0
const LEAF_HARD_CLEAR_LOCAL_M: float = 283.5
const POOL_SIZE: int = 44
const BACK_LAYER_RATIO: float = 0.55

static var LEAF_TEXTURES: Array[Texture2D]:
	get: return [
		ModeArt.tex("res://assets/effects/wind/leaves/leaf_01_oval.png"),
		ModeArt.tex("res://assets/effects/wind/leaves/leaf_02_teardrop.png"),
		ModeArt.tex("res://assets/effects/wind/leaves/leaf_05_heart.png"),
	]

static var PETAL_TEXTURES: Array[Texture2D]:
	get: return [
		ModeArt.tex("res://assets/effects/spring_leaf_fall/petal_01_pink.png"),
		ModeArt.tex("res://assets/effects/spring_leaf_fall/petal_02_white.png"),
	]

@export_group("Trigger Rules")
@export_range(0.0, 1.0, 0.01) var leaf_fall_chance: float = LEAF_FALL_CHANCE
@export var start_local_m: float = LEAF_START_LOCAL_M
@export var stop_spawn_local_m: float = LEAF_STOP_SPAWN_LOCAL_M
@export var hard_clear_local_m: float = LEAF_HARD_CLEAR_LOCAL_M

@export_group("Visual & Wind Feel")
@export_range(1.0, 40.0, 0.5) var spawn_rate: float = LEAF_SPAWN_RATE
@export var max_wind_speed_px: float = 125.0

var progression_controller: Node = null
var follow_camera: Camera2D = null
var terrain_generator: Node = null

var _back_layer: Node2D = null
var _front_layer: Node2D = null
var _rng := RandomNumberGenerator.new()
var _wind_noise_dir := FastNoiseLite.new()
var _wind_noise_gust := FastNoiseLite.new()
var _wind_time: float = 0.0
var _current_wind_x: float = 0.0
var _current_wind_y: float = 0.0
var _spawn_accum: float = 0.0

var _rolled_segments: Dictionary = {} # segment_id (int) -> bool
var _active_segment_id: int = -1
var _is_spawning: bool = false
var _was_flurry_visible: bool = false
var _global_fade_alpha: float = 1.0

var _pool: Array[Dictionary] = []

func _ready() -> void:
	z_index = 0
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.randomize()
	_setup_wind_noise()
	_ensure_layers_and_pool()

func _setup_wind_noise() -> void:
	_wind_noise_dir.seed = int(_rng.randi())
	_wind_noise_dir.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_wind_noise_dir.frequency = 0.022

	_wind_noise_gust.seed = int(_rng.randi())
	_wind_noise_gust.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_wind_noise_gust.frequency = 0.048

func _ensure_layers_and_pool() -> void:
	if not is_instance_valid(_back_layer):
		_back_layer = Node2D.new()
		_back_layer.name = "LeafBackLayer"
		_back_layer.z_index = -2 # Behind vehicle (-1) and terrain crust (0), ahead of parallax sky (-100)
		add_child(_back_layer)

	if not is_instance_valid(_front_layer):
		_front_layer = Node2D.new()
		_front_layer.name = "LeafFrontLayer"
		_front_layer.z_index = 4 # In front of vehicle & terrain, well behind UI CanvasLayers
		add_child(_front_layer)

	if not _pool.is_empty():
		return

	var back_count: int = int(round(float(POOL_SIZE) * BACK_LAYER_RATIO))
	for i in range(POOL_SIZE):
		var is_back: bool = i < back_count
		var spr := Sprite2D.new()
		spr.name = "SpringParticle_%d" % i
		spr.visible = false
		spr.centered = true
		if is_back:
			_back_layer.add_child(spr)
		else:
			_front_layer.add_child(spr)

		_pool.append({
			"sprite": spr,
			"active": false,
			"is_back": is_back,
			"is_petal": false,
			"pos": Vector2.ZERO,
			"base_scale": 0.13,
			"base_alpha": 1.0,
			"fall_speed": 80.0,
			"wind_sens": 1.0,
			"sway_amp": 26.0,
			"sway_freq": 2.0,
			"tumble_freq": 3.0,
			"rot_speed": 1.0,
			"phase": 0.0,
			"age": 0.0,
		})

func bind(prog_ctrl: Node, cam: Camera2D, terrain_gen: Node = null) -> void:
	progression_controller = prog_ctrl
	follow_camera = cam
	terrain_generator = terrain_gen

	if is_instance_valid(progression_controller):
		if progression_controller.has_signal("progression_reset") and not progression_controller.progression_reset.is_connected(_on_progression_reset):
			progression_controller.progression_reset.connect(_on_progression_reset)

func _on_progression_reset() -> void:
	reset_controller()

## Resets rolled decisions and returns all pooled particles immediately.
func reset_controller(new_seed: int = -1) -> void:
	if new_seed >= 0:
		_rng.seed = new_seed
	else:
		_rng.randomize()
	_setup_wind_noise()
	_rolled_segments.clear()
	_active_segment_id = -1
	_is_spawning = false
	_was_flurry_visible = false
	_spawn_accum = 0.0
	_wind_time = 0.0
	_global_fade_alpha = 0.0
	clear_all_leaves()

func clear_all_leaves() -> void:
	for item in _pool:
		item["active"] = false
		var spr: Sprite2D = item["sprite"]
		if is_instance_valid(spr):
			spr.visible = false

func get_pool_size() -> int:
	return _pool.size()

func get_active_leaf_count() -> int:
	var c: int = 0
	for item in _pool:
		if bool(item["active"]):
			c += 1
	return c

func get_segment_roll(segment_id: int) -> Variant:
	if _rolled_segments.has(segment_id):
		return bool(_rolled_segments[segment_id])
	return null

func get_current_wind() -> Dictionary:
	return {
		"velocity_x": _current_wind_x,
		"velocity_y": _current_wind_y,
		"time": _wind_time,
	}

## Pure eligibility evaluator for the current progression state dictionary.
## Only long 300m Normal Land countryside segments in RECURRING_900M Endless mode qualify.
func is_eligible_300m_normal_segment(state_info: Dictionary) -> bool:
	if state_info.is_empty():
		return false
	if is_instance_valid(progression_controller):
		var sched = progression_controller.get("schedule")
		if sched == null or int(sched.get("schedule_mode")) != WorldCycleSchedule.ScheduleMode.RECURRING_900M:
			return false
	if int(state_info.get("active_biome", -1)) != WorldCycleSchedule.BiomeType.NORMAL_LAND:
		return false
	# "normal_land_start" corresponds strictly to the 300m Normal segments ([0..300m) and [1000..1300m)+1000k).
	# The short 100m Normal runway uses "normal_land_foreboding" and is explicitly excluded.
	if String(state_info.get("profile_key", "")) != "normal_land_start":
		return false
	return true

## Evaluates trigger roll & spawn/fade window from progression state info.
## Returns status dict for both live stepping and deterministic unit tests.
func evaluate_window_for_state(state_info: Dictionary) -> Dictionary:
	var eligible: bool = is_eligible_300m_normal_segment(state_info)
	if not eligible:
		if _was_flurry_visible and _active_segment_id >= 0:
			leaf_fall_stopped.emit(_active_segment_id)
		_active_segment_id = -1
		_is_spawning = false
		_was_flurry_visible = false
		_global_fade_alpha = 0.0
		return {
			"eligible": false,
			"segment_id": -1,
			"rolled": false,
			"local_distance_m": 0.0,
			"should_spawn": false,
			"should_clear": true,
			"fade_alpha": 0.0,
		}

	var seg_id: int = int(state_info.get("heaven_cycle_index", 0))
	var local_m: float = float(state_info.get("biome_local_distance", 0.0))

	if not _rolled_segments.has(seg_id):
		var roll_ok: bool = _rng.randf() < leaf_fall_chance
		_rolled_segments[seg_id] = roll_ok
		segment_rolled.emit(seg_id, roll_ok)

	var rolled: bool = bool(_rolled_segments[seg_id])
	_active_segment_id = seg_id

	if not rolled:
		_is_spawning = false
		_was_flurry_visible = false
		_global_fade_alpha = 0.0
		return {
			"eligible": true,
			"segment_id": seg_id,
			"rolled": false,
			"local_distance_m": local_m,
			"should_spawn": false,
			"should_clear": true,
			"fade_alpha": 0.0,
		}

	var should_spawn: bool = (local_m >= start_local_m and local_m < stop_spawn_local_m)
	var should_clear: bool = (local_m < start_local_m or local_m >= hard_clear_local_m)
	var fade_alpha: float = 0.0
	if not should_clear:
		if local_m < stop_spawn_local_m:
			fade_alpha = clampf((local_m - start_local_m) / 2.5, 0.25, 1.0)
		else:
			fade_alpha = clampf((hard_clear_local_m - local_m) / maxf(0.5, hard_clear_local_m - stop_spawn_local_m), 0.0, 1.0)

	if should_spawn and not _was_flurry_visible:
		_was_flurry_visible = true
		_seed_initial_flurry()
		leaf_fall_started.emit(seg_id)
	elif should_clear and _was_flurry_visible:
		_was_flurry_visible = false
		leaf_fall_stopped.emit(seg_id)

	_is_spawning = should_spawn
	_global_fade_alpha = fade_alpha
	return {
		"eligible": true,
		"segment_id": seg_id,
		"rolled": true,
		"local_distance_m": local_m,
		"should_spawn": should_spawn,
		"should_clear": should_clear,
		"fade_alpha": fade_alpha,
	}

func _process(delta: float) -> void:
	step(delta)

## Advances wind, progression window evaluation, spawning, and pooled particle motion.
## Callable directly from headless deterministic tests as well as normal runtime _process.
func step(delta: float) -> void:
	var dt := minf(maxf(delta, 0.0), 0.05)
	if dt <= 0.0:
		return

	var status := {
		"should_spawn": false,
		"should_clear": true,
		"fade_alpha": 0.0,
	}
	if is_instance_valid(progression_controller) and progression_controller.has_method("get_current_state_info"):
		status = evaluate_window_for_state(progression_controller.get_current_state_info())

	if bool(status["should_clear"]):
		if get_active_leaf_count() > 0:
			clear_all_leaves()
		_spawn_accum = 0.0
		return

	_update_wind(dt)

	if bool(status["should_spawn"]):
		var qm := get_node_or_null("/root/QualityManager")
		var q_mult: float = qm.get_particle_multiplier() if (qm != null and qm.has_method("get_particle_multiplier")) else 1.0
		_spawn_accum += spawn_rate * q_mult * dt
		while _spawn_accum >= 1.0:
			_spawn_accum -= 1.0
			_spawn_from_pool()

	_update_active_leaves(dt, float(status["fade_alpha"]))

func _seed_initial_flurry() -> void:
	# Stagger a light handful across upper air at 150m entry so spring atmosphere feels immediate
	# without dumping everything at once.
	var cam_rect := _get_camera_world_rect()
	for _i in range(8):
		_spawn_from_pool(cam_rect, true)

func _update_wind(dt: float) -> void:
	_wind_time += dt
	# Smooth slowly-drifting multi-octave simplex wind so both direction and strength evolve naturally.
	var dir_sample: float = _wind_noise_dir.get_noise_1d(_wind_time * 3.0)
	var gust_sample: float = _wind_noise_gust.get_noise_1d(_wind_time * 5.0 + 37.0)
	var drift_wave: float = sin(_wind_time * 0.27) * 0.34 + sin(_wind_time * 0.11 + 1.4) * 0.28
	var normalized_x: float = clampf(dir_sample * 1.15 + drift_wave + gust_sample * 0.32, -1.0, 1.0)
	_current_wind_x = normalized_x * max_wind_speed_px
	_current_wind_y = (gust_sample * 12.0 + cos(_wind_time * 0.43) * 5.0)

func _get_camera_world_rect() -> Rect2:
	var vp_size := Vector2(1280.0, 720.0)
	var vp := get_viewport()
	if vp:
		var r := vp.get_visible_rect().size
		if r.x > 10.0 and r.y > 10.0:
			vp_size = r
	var center := Vector2.ZERO
	var zoom := Vector2.ONE
	if is_instance_valid(follow_camera):
		center = follow_camera.get_screen_center_position() if follow_camera.is_inside_tree() else follow_camera.global_position
		if follow_camera.zoom.x > 0.01 and follow_camera.zoom.y > 0.01:
			zoom = follow_camera.zoom
	var world_size := Vector2(vp_size.x / zoom.x, vp_size.y / zoom.y)
	return Rect2(center - world_size * 0.5, world_size)

func _spawn_from_pool(cam_rect_override: Rect2 = Rect2(), upper_scatter: bool = false) -> void:
	var slot_idx: int = -1
	for i in range(_pool.size()):
		if not bool(_pool[i]["active"]):
			slot_idx = i
			break
	if slot_idx < 0:
		return

	var item := _pool[slot_idx]
	var spr: Sprite2D = item["sprite"]
	if not is_instance_valid(spr):
		return

	var cam_rect := cam_rect_override if cam_rect_override.size.x > 1.0 else _get_camera_world_rect()
	var is_back: bool = bool(item["is_back"])
	# ~50% spring green leaves, ~50% pink/white blossom petals
	var is_petal: bool = _rng.randf() < 0.50
	item["is_petal"] = is_petal

	if is_petal:
		var ptex: Texture2D = PETAL_TEXTURES[_rng.randi() % PETAL_TEXTURES.size()]
		spr.texture = ptex
		var sc: float = _rng.randf_range(0.30, 0.39) * (0.80 if is_back else 1.0)
		item["base_scale"] = sc
		item["fall_speed"] = _rng.randf_range(38.0, 60.0) * (0.86 if is_back else 1.0)
		item["wind_sens"] = _rng.randf_range(1.42, 1.85)
		item["sway_amp"] = _rng.randf_range(32.0, 52.0)
		item["sway_freq"] = _rng.randf_range(2.1, 3.6)
		item["tumble_freq"] = _rng.randf_range(3.2, 5.4)
		item["rot_speed"] = _rng.randf_range(-3.0, 3.0)
	else:
		var ltex: Texture2D = LEAF_TEXTURES[_rng.randi() % LEAF_TEXTURES.size()]
		spr.texture = ltex
		var sc: float = _rng.randf_range(0.120, 0.165) * (0.80 if is_back else 1.0)
		item["base_scale"] = sc
		item["fall_speed"] = _rng.randf_range(72.0, 108.0) * (0.86 if is_back else 1.0)
		item["wind_sens"] = _rng.randf_range(0.66, 0.92)
		item["sway_amp"] = _rng.randf_range(18.0, 32.0)
		item["sway_freq"] = _rng.randf_range(1.4, 2.5)
		item["tumble_freq"] = _rng.randf_range(2.0, 3.5)
		item["rot_speed"] = _rng.randf_range(-2.1, 2.1)

	# Spawn across the full horizontal camera horizon (plus upwind/side fill so driving fast stays lush)
	var spawn_x: float
	var spawn_y: float
	if upper_scatter:
		spawn_x = cam_rect.position.x + _rng.randf_range(-40.0, cam_rect.size.x + 120.0)
		spawn_y = cam_rect.position.y + _rng.randf_range(-10.0, cam_rect.size.y * 0.34)
	elif _rng.randf() < 0.80:
		var wind_lead: float = clampf(-_current_wind_x * 1.4, -200.0, 200.0)
		spawn_x = cam_rect.position.x + _rng.randf_range(-120.0, cam_rect.size.x + 220.0) + wind_lead
		spawn_y = cam_rect.position.y - _rng.randf_range(12.0, 68.0)
	else:
		# Side-entry from whichever side wind pushes from (plus slight ahead bias)
		var enter_left: bool = (_current_wind_x > 10.0)
		spawn_x = (cam_rect.position.x - _rng.randf_range(8.0, 96.0)) if enter_left else (cam_rect.end.x + _rng.randf_range(8.0, 96.0))
		spawn_y = cam_rect.position.y + _rng.randf_range(0.0, cam_rect.size.y * 0.45)

	item["pos"] = Vector2(spawn_x, spawn_y)
	item["base_alpha"] = _rng.randf_range(0.74, 0.88) if is_back else _rng.randf_range(0.86, 0.98)
	item["phase"] = _rng.randf_range(0.0, TAU)
	item["age"] = 0.0
	item["active"] = true

	var tint := Color(0.90, 0.95, 0.90, 0.0) if is_back else Color(1.0, 1.0, 1.0, 0.0)
	spr.modulate = tint
	spr.global_position = item["pos"]
	spr.rotation = _rng.randf_range(0.0, TAU)
	spr.scale = Vector2(item["base_scale"], item["base_scale"])
	spr.visible = true

func _update_active_leaves(dt: float, global_fade: float) -> void:
	var cam_rect := _get_camera_world_rect()
	var min_x: float = cam_rect.position.x - 320.0
	var max_x: float = cam_rect.end.x + 360.0
	var max_y: float = cam_rect.end.y + 48.0
	var check_terrain: bool = is_instance_valid(terrain_generator) and terrain_generator.has_method("get_surface_y_at_world_x")

	for item in _pool:
		if not bool(item["active"]):
			continue
		var spr: Sprite2D = item["sprite"]
		if not is_instance_valid(spr):
			item["active"] = false
			continue

		var age: float = float(item["age"]) + dt
		item["age"] = age
		var phase: float = float(item["phase"])
		var wind_sens: float = float(item["wind_sens"])

		var sway_vx: float = sin(age * float(item["sway_freq"]) + phase) * float(item["sway_amp"])
		var vx: float = _current_wind_x * wind_sens + sway_vx
		var vy: float = float(item["fall_speed"]) + _current_wind_y * wind_sens * 0.45

		var pos: Vector2 = item["pos"]
		pos.x += vx * dt
		pos.y += vy * dt
		item["pos"] = pos

		# Despawn cleanly if below road surface or out of camera horizon
		var hit_ground: bool = false
		if check_terrain and pos.y > cam_rect.position.y + 120.0:
			var sy: float = float(terrain_generator.get_surface_y_at_world_x(pos.x))
			if not is_nan(sy) and pos.y >= sy + 10.0:
				hit_ground = true

		if hit_ground or pos.y > max_y or pos.x < min_x or pos.x > max_x:
			item["active"] = false
			spr.visible = false
			continue

		var bs: float = float(item["base_scale"])
		var tumble: float = 0.54 + 0.46 * cos(age * float(item["tumble_freq"]) + phase)
		spr.global_position = pos
		spr.rotation += float(item["rot_speed"]) * dt
		spr.scale = Vector2(bs, bs * tumble)

		var spawn_in_alpha: float = clampf(age / 0.25, 0.0, 1.0)
		spr.modulate.a = float(item["base_alpha"]) * spawn_in_alpha * global_fade

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [LEAF_TEXTURES, PETAL_TEXTURES]
