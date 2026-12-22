class_name CarLoadingScreenController
extends Control

## CarLoadingScreenController: Strictly 2D vintage garage loading screen for SAMPLE GAME.
## Displays the selected garage vehicle (with wheels and driver) stationary from 1%-49%
## (ENGINE OFF), triggers subtle 2D vertical vibration + exhaust smoke once at 50% (ENGINE ON),
## and transitions smoothly at 100% after ~8 seconds and real threaded resource completion.

signal progress_changed(percent: float)
signal engine_started
signal loading_completed(loaded_scene: PackedScene)
signal loading_failed(scene_path: String)

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const VehicleRegistry = preload("res://scripts/vehicle/VehicleRegistry.gd")
const TEX_EXHAUST_SMOKE: Texture2D = preload("res://assets/vehicles/effects/exhaust_smoke_particle_01.png")

static var _active_instance: CarLoadingScreenController = null

@export var target_scene_path: String = "res://scenes/main/MainMenu.tscn"
@export var auto_transition: bool = true
@export var min_duration_sec: float = 8.0

@onready var title_label: Label = get_node_or_null("%TitleLabel")
@onready var loading_header_label: Label = get_node_or_null("%LoadingHeaderLabel")
@onready var status_label: Label = get_node_or_null("%StatusLabel")
@onready var percent_label: Label = get_node_or_null("%PercentLabel")
@onready var progress_bar: ProgressBar = get_node_or_null("%LoadingProgressBar")

@onready var spotlight_sprite: Sprite2D = get_node_or_null("GarageWorld/SpotlightBeam")
@onready var floor_glow: Sprite2D = get_node_or_null("GarageWorld/FloorGlow")
@onready var hazard_stripes: Node2D = get_node_or_null("GarageWorld/HazardPlatform/Stripes")
@onready var bar_stripes: Control = get_node_or_null("%BarStripes")

@onready var vehicle_root: Node2D = get_node_or_null("GarageWorld/VehicleRoot")
@onready var rear_shock_sprite: Sprite2D = get_node_or_null("GarageWorld/VehicleRoot/RearShock")
@onready var front_shock_sprite: Sprite2D = get_node_or_null("GarageWorld/VehicleRoot/FrontShock")
@onready var exhaust_pipe_sprite: Sprite2D = get_node_or_null("GarageWorld/VehicleRoot/ExhaustPipe")
@onready var rear_wheel_sprite: Sprite2D = get_node_or_null("GarageWorld/VehicleRoot/RearWheel")
@onready var front_wheel_sprite: Sprite2D = get_node_or_null("GarageWorld/VehicleRoot/FrontWheel")
@onready var body_sprite: Sprite2D = get_node_or_null("GarageWorld/VehicleRoot/BodySprite")
@onready var engine_glow_sprite: Sprite2D = get_node_or_null("GarageWorld/VehicleRoot/EngineStartGlow")
@onready var exhaust_particles: CPUParticles2D = get_node_or_null("GarageWorld/VehicleRoot/ExhaustParticles")

var _progress: float = 1.0 # 1.0 to 100.0
var _elapsed: float = 0.0
var _engine_on: bool = false
var _resource_ready: bool = false
var _resource_failed: bool = false
var _loaded_scene: PackedScene = null
var _transition_started: bool = false
var _is_duplicate: bool = false
var _vehicle_base_pos: Vector2 = Vector2(640.0, 405.0)
var _last_status_text: String = ""

func _ready() -> void:
	if is_instance_valid(_active_instance) and _active_instance != self:
		_is_duplicate = true
		queue_free()
		return
	_active_instance = self

	if is_instance_valid(title_label):
		title_label.text = "SAMPLE GAME"
	if is_instance_valid(vehicle_root):
		_vehicle_base_pos = vehicle_root.position

	_build_hazard_stripes()
	_load_selected_vehicle_2d()
	_set_engine_off_state()
	_update_ui(1.0)
	_begin_threaded_load()

func _exit_tree() -> void:
	if is_instance_valid(exhaust_particles):
		exhaust_particles.emitting = false
	if _active_instance == self:
		_active_instance = null

func is_engine_on() -> bool:
	return _engine_on

func _build_hazard_stripes() -> void:
	if not is_instance_valid(hazard_stripes) or hazard_stripes.get_child_count() > 0:
		return
	for i in range(44):
		var stripe := Polygon2D.new()
		var x := float(i) * 30.0
		stripe.polygon = PackedVector2Array([
			Vector2(x, 0.0),
			Vector2(x + 15.0, 0.0),
			Vector2(x + 5.0, 14.0),
			Vector2(x - 10.0, 14.0)
		])
		stripe.color = Color(0.95, 0.65, 0.12, 0.95)
		hazard_stripes.add_child(stripe)

func _load_selected_vehicle_2d() -> void:
	var veh_id: String = SaveManager.get_selected_vehicle_id()
	if not VehicleRegistry.has_vehicle(veh_id):
		veh_id = "blue_flame_truck"

	var temp_veh := VehicleRegistry.instantiate_vehicle(veh_id)
	if is_instance_valid(temp_veh):
		_copy_2d_sprites(temp_veh)
		temp_veh.free()
		return

	var entry: Dictionary = VehicleRegistry.get_vehicle(veh_id)
	var preview_path: String = str(entry.get("preview_path", ""))
	if preview_path != "" and is_instance_valid(body_sprite):
		var tex := load(preview_path) as Texture2D
		if tex != null:
			body_sprite.texture = tex
			body_sprite.scale = Vector2(0.28, 0.28)

func _find_wheel_sprite(wheel_node: Node) -> Sprite2D:
	if not is_instance_valid(wheel_node):
		return null
	for candidate_name in ["TireSprite", "WheelSprite", "Sprite2D"]:
		var spr := wheel_node.get_node_or_null(candidate_name) as Sprite2D
		if is_instance_valid(spr):
			return spr
	for ch in wheel_node.get_children():
		if ch is Sprite2D:
			return ch as Sprite2D
	return null

func _copy_2d_sprites(veh: Node) -> void:
	var src_body := veh.get_node_or_null("BodySprite") as Sprite2D
	if is_instance_valid(src_body) and is_instance_valid(body_sprite):
		body_sprite.texture = src_body.texture
		body_sprite.position = src_body.position
		body_sprite.scale = src_body.scale
		body_sprite.centered = src_body.centered
		body_sprite.offset = src_body.offset
		body_sprite.flip_h = src_body.flip_h
		var src_rig := src_body.get_node_or_null("DriverRig")
		if is_instance_valid(src_rig):
			var rig_copy := src_rig.duplicate()
			if is_instance_valid(rig_copy):
				body_sprite.add_child(rig_copy)

	var src_rw := veh.get_node_or_null("RearWheel") as Node2D
	var src_rw_spr := _find_wheel_sprite(src_rw)
	if is_instance_valid(src_rw) and is_instance_valid(src_rw_spr) and is_instance_valid(rear_wheel_sprite):
		rear_wheel_sprite.texture = src_rw_spr.texture
		rear_wheel_sprite.position = src_rw.position
		rear_wheel_sprite.scale = src_rw_spr.scale

	var src_fw := veh.get_node_or_null("FrontWheel") as Node2D
	var src_fw_spr := _find_wheel_sprite(src_fw)
	if is_instance_valid(src_fw) and is_instance_valid(src_fw_spr) and is_instance_valid(front_wheel_sprite):
		front_wheel_sprite.texture = src_fw_spr.texture
		front_wheel_sprite.position = src_fw.position
		front_wheel_sprite.scale = src_fw_spr.scale

	var src_rs := veh.get_node_or_null("RearShock") as Sprite2D
	if is_instance_valid(src_rs) and is_instance_valid(rear_shock_sprite):
		rear_shock_sprite.texture = src_rs.texture
		rear_shock_sprite.position = src_rs.position
		rear_shock_sprite.scale = src_rs.scale

	var src_fs := veh.get_node_or_null("FrontShock") as Sprite2D
	if is_instance_valid(src_fs) and is_instance_valid(front_shock_sprite):
		front_shock_sprite.texture = src_fs.texture
		front_shock_sprite.position = src_fs.position
		front_shock_sprite.scale = src_fs.scale

	var src_ex := veh.get_node_or_null("ExhaustPipe") as Sprite2D
	if is_instance_valid(src_ex) and is_instance_valid(exhaust_pipe_sprite):
		exhaust_pipe_sprite.texture = src_ex.texture
		exhaust_pipe_sprite.position = src_ex.position
		exhaust_pipe_sprite.scale = src_ex.scale

	var src_ep := veh.get_node_or_null("ExhaustParticles") as CPUParticles2D
	if is_instance_valid(src_ep) and is_instance_valid(exhaust_particles):
		exhaust_particles.position = src_ep.position

func _set_engine_off_state() -> void:
	_engine_on = false
	if is_instance_valid(vehicle_root):
		vehicle_root.position = _vehicle_base_pos
	if is_instance_valid(exhaust_particles):
		exhaust_particles.texture = TEX_EXHAUST_SMOKE
		exhaust_particles.emitting = false
	if is_instance_valid(engine_glow_sprite):
		engine_glow_sprite.visible = false
		engine_glow_sprite.modulate.a = 0.0

func _begin_threaded_load() -> void:
	if target_scene_path == "" or not ResourceLoader.exists(target_scene_path):
		_resource_failed = true
		push_error("CarLoadingScreenController: Invalid target scene '%s'" % target_scene_path)
		loading_failed.emit(target_scene_path)
		return
	var err := ResourceLoader.load_threaded_request(target_scene_path, "PackedScene")
	if err != OK:
		_resource_failed = true
		push_error("CarLoadingScreenController: Threaded load failed (%d) for '%s'" % [err, target_scene_path])
		loading_failed.emit(target_scene_path)

func _poll_threaded_load() -> void:
	if _resource_ready or _resource_failed:
		return
	var arr: Array = []
	var st := ResourceLoader.load_threaded_get_status(target_scene_path, arr)
	match st:
		ResourceLoader.THREAD_LOAD_LOADED:
			_resource_ready = true
			_loaded_scene = ResourceLoader.load_threaded_get(target_scene_path) as PackedScene
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_resource_failed = true
			push_error("CarLoadingScreenController: Resource load failed (%d) for '%s'" % [st, target_scene_path])
			loading_failed.emit(target_scene_path)

func _process(delta: float) -> void:
	if _is_duplicate:
		return
	_elapsed += delta
	_poll_threaded_load()

	# Subtle 2D garage spotlight pulse
	if is_instance_valid(spotlight_sprite):
		spotlight_sprite.modulate.a = 0.62 + 0.07 * sin(_elapsed * 1.8)
	if is_instance_valid(floor_glow):
		floor_glow.modulate.a = 0.48 + 0.06 * sin(_elapsed * 1.8 + 0.5)

	# Smooth ~8s presentation (1% -> 100%), capped at 96% until actual resource finishes loading
	var max_pct: float = 100.0 if _resource_ready else 96.0
	var rate: float = 99.0 / maxf(1.0, min_duration_sec)
	_progress = move_toward(_progress, max_pct, rate * delta)
	_update_ui(_progress)

	# Trigger engine startup once at exactly >= 50%
	if not _engine_on and _progress >= 50.0:
		_trigger_engine_startup()

	# Subtle 2D vertical vibration ONLY when engine is ON (>= 50%)
	if _engine_on and is_instance_valid(vehicle_root):
		vehicle_root.position.x = _vehicle_base_pos.x
		vehicle_root.position.y = _vehicle_base_pos.y + sin(_elapsed * 32.0) * 1.35
	elif is_instance_valid(vehicle_root):
		vehicle_root.position = _vehicle_base_pos

	if _progress >= 100.0 and _resource_ready and not _transition_started:
		_complete_loading()

func _trigger_engine_startup() -> void:
	_engine_on = true
	if is_instance_valid(exhaust_particles):
		exhaust_particles.emitting = true
	if is_instance_valid(engine_glow_sprite):
		engine_glow_sprite.visible = true
		var tw := create_tween()
		tw.tween_property(engine_glow_sprite, "modulate:a", 0.75, 0.20)
		tw.tween_property(engine_glow_sprite, "modulate:a", 0.25, 0.40)
	engine_started.emit()

func _update_ui(pct: float) -> void:
	var clamped := clampf(pct, 1.0, 100.0)
	if is_instance_valid(progress_bar):
		progress_bar.value = clamped
	if is_instance_valid(percent_label):
		percent_label.text = "%d%%" % int(roundf(clamped))
	var next_text := "LOADING GARAGE..."
	if clamped >= 100.0:
		next_text = "READY TO RACE!"
	elif clamped >= 71.0:
		next_text = "ENGINE RUNNING..."
	elif clamped >= 50.0:
		next_text = "STARTING ENGINE..."
	elif clamped >= 26.0:
		next_text = "PREPARING VEHICLE..."
	if is_instance_valid(status_label) and next_text != _last_status_text:
		_last_status_text = next_text
		status_label.text = next_text
	progress_changed.emit(clamped)

func _complete_loading() -> void:
	_transition_started = true
	_update_ui(100.0)
	if is_instance_valid(vehicle_root):
		vehicle_root.position = _vehicle_base_pos
	if is_instance_valid(exhaust_particles):
		exhaust_particles.emitting = false
	loading_completed.emit(_loaded_scene)
	if auto_transition and _loaded_scene != null and get_tree().current_scene == self:
		var tw := create_tween()
		tw.tween_interval(0.30)
		tw.tween_callback(func():
			if is_inside_tree() and _loaded_scene != null:
				get_tree().change_scene_to_packed(_loaded_scene)
		)
