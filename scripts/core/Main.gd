class_name MainController
extends Node

## MainController: Master scene switcher and lifecycle manager.
## Orchestrates clean transitions between MainMenu, Game (Endless Map), Survival, and Garage scenes.

const MENU_SCENE_PATH := "res://scenes/main/MainMenu.tscn"
const SETTINGS_SCENE_PATH := "res://scenes/main/SettingsMenu.tscn"
const GARAGE_SCENE_PATH := "res://scenes/modes/garage/VintageCarGarage.tscn"
const GAME_SCENE_PATH := "res://scenes/game/Game.tscn"
const SURVIVAL_SCENE_PATH := "res://scenes/modes/survival/Survival.tscn"
const INDIAN_ROADS_SCENE_PATH := "res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn"
const LOADING_SCENE_PATH := "res://scenes/loading/CarDestructionLoadingScreen.tscn"

## Optional overrides. Left empty, each mode loads on demand via load_threaded_request behind
## a lightweight loading overlay and is released when returning to the menu.
@export var default_game_scene: PackedScene
@export var default_menu_scene: PackedScene
@export var default_survival_scene: PackedScene
@export var default_garage_scene: PackedScene
@export var default_indian_roads_scene: PackedScene
@export var default_settings_scene: PackedScene
@export var start_with_menu: bool = true
@export var show_loading_screen_on_start: bool = true

const SaveManager = preload("res://scripts/core/SaveManager.gd")

@onready var scene_container: Node = $SceneContainer

var current_scene_node: Node = null
var _settings_instance: Node = null
var _pending_load_path: String = ""
var _pending_load_kind: String = ""
var _pending_survival_diff: int = -1
var _light_loader_layer: CanvasLayer = null
var _light_loader_bar: ProgressBar = null
var _light_loader_label: Label = null

func _ready() -> void:
	set_process(false)
	_apply_startup_audio_settings()
	if start_with_menu:
		load_menu()
	else:
		load_game()

## Lightweight on-demand loading overlay (zero atlas textures, ~0 KB VRAM).
func _show_light_loader(title: String = "LOADING...") -> void:
	if not is_instance_valid(_light_loader_layer):
		_light_loader_layer = CanvasLayer.new()
		_light_loader_layer.name = "LightLoadingLayer"
		_light_loader_layer.layer = 90
		var bg := ColorRect.new()
		bg.color = Color(0.08, 0.09, 0.12, 0.96)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_light_loader_layer.add_child(bg)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.add_child(center)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 14)
		center.add_child(box)
		_light_loader_label = Label.new()
		_light_loader_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_light_loader_label.add_theme_font_size_override("font_size", 24)
		_light_loader_label.add_theme_color_override("font_color", Color(0.98, 0.9, 0.7))
		box.add_child(_light_loader_label)
		_light_loader_bar = ProgressBar.new()
		_light_loader_bar.custom_minimum_size = Vector2(320.0, 22.0)
		_light_loader_bar.max_value = 100.0
		_light_loader_bar.show_percentage = true
		box.add_child(_light_loader_bar)
		add_child(_light_loader_layer)
	_light_loader_label.text = title
	_light_loader_bar.value = 0.0
	_light_loader_layer.visible = true

func _hide_light_loader() -> void:
	if is_instance_valid(_light_loader_layer):
		_light_loader_layer.visible = false

## Releases non-menu scene references so closed modes can be garbage-collected from RAM/VRAM.
func _release_mode_scene_refs() -> void:
	default_game_scene = null
	default_survival_scene = null
	default_indian_roads_scene = null
	default_garage_scene = null

## Kept for callers referencing the old startup helper; now opens the menu directly without the 90 MB atlas.
func load_startup_loading_screen() -> void:
	load_menu()

func _begin_threaded_mode_load(path: String, kind: String, label: String) -> void:
	if not is_instance_valid(scene_container):
		scene_container = get_node_or_null("SceneContainer")
	if not is_instance_valid(scene_container):
		push_error("MainController: SceneContainer is missing!")
		return
	if is_instance_valid(current_scene_node):
		current_scene_node.queue_free()
		current_scene_node = null
	_release_mode_scene_refs()
	_show_light_loader(label)
	_pending_load_path = path
	_pending_load_kind = kind
	var err := ResourceLoader.load_threaded_request(path, "PackedScene")
	if err != OK:
		var fallback := load(path) as PackedScene
		_finish_mode_load(fallback)
		return
	set_process(true)

func _process(_delta: float) -> void:
	if _pending_load_path.is_empty():
		set_process(false)
		return
	var prog: Array = []
	var status := ResourceLoader.load_threaded_get_status(_pending_load_path, prog)
	if not prog.is_empty() and is_instance_valid(_light_loader_bar):
		_light_loader_bar.value = clampf(float(prog[0]) * 100.0, 0.0, 100.0)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := ResourceLoader.load_threaded_get(_pending_load_path) as PackedScene
		_finish_mode_load(packed)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_error("MainController: threaded load failed for %s" % _pending_load_path)
		_pending_load_path = ""
		_pending_load_kind = ""
		set_process(false)
		_hide_light_loader()
		load_menu()

func _finish_mode_load(packed: PackedScene) -> void:
	var kind := _pending_load_kind
	_pending_load_path = ""
	_pending_load_kind = ""
	set_process(false)
	_hide_light_loader()
	if packed == null:
		load_menu()
		return
	match kind:
		"game":
			_instantiate_game(packed)
		"survival":
			_instantiate_survival(packed, _pending_survival_diff)
		"garage":
			_instantiate_simple_mode(packed)
		"indian_roads":
			_instantiate_simple_mode(packed)

## Returns the override if there is one, otherwise the scene at path.
func _scene_or_load(override: PackedScene, path: String) -> PackedScene:
	return override if override != null else load(path) as PackedScene

func _apply_startup_audio_settings() -> void:
	var music_vol := SaveManager.get_music_volume()
	var sound_vol := SaveManager.get_sound_volume()
	var music_db: float = linear_to_db(music_vol) if music_vol > 0.0001 else -80.0
	var sound_db: float = linear_to_db(sound_vol) if sound_vol > 0.0001 else -80.0

	var music_bus := AudioServer.get_bus_index("Music")
	if music_bus >= 0:
		AudioServer.set_bus_volume_db(music_bus, music_db)
	var amb_bus := AudioServer.get_bus_index("Ambience")
	if amb_bus >= 0:
		AudioServer.set_bus_volume_db(amb_bus, music_db)
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if sfx_bus >= 0:
		AudioServer.set_bus_volume_db(sfx_bus, sound_db)
	var ui_bus := AudioServer.get_bus_index("UI")
	if ui_bus >= 0:
		AudioServer.set_bus_volume_db(ui_bus, sound_db)

func load_menu() -> void:
	_pending_load_path = ""
	_pending_load_kind = ""
	set_process(false)
	_hide_light_loader()
	_release_mode_scene_refs()
	default_menu_scene = _scene_or_load(default_menu_scene, MENU_SCENE_PATH)
	_switch_scene(default_menu_scene)
	var qm := get_node_or_null("/root/QualityManager")
	if qm != null and qm.has_method("set_gameplay_active"):
		qm.set_gameplay_active(false)
	if is_instance_valid(current_scene_node):
		if current_scene_node.has_signal("start_game_requested") and not current_scene_node.start_game_requested.is_connected(load_game):
			current_scene_node.start_game_requested.connect(load_game)
		if current_scene_node.has_signal("start_survival_requested") and not current_scene_node.start_survival_requested.is_connected(load_survival):
			current_scene_node.start_survival_requested.connect(load_survival)
		if current_scene_node.has_signal("start_garage_requested") and not current_scene_node.start_garage_requested.is_connected(load_garage):
			current_scene_node.start_garage_requested.connect(load_garage)
		if current_scene_node.has_signal("start_indian_roads_requested") and not current_scene_node.start_indian_roads_requested.is_connected(load_indian_roads):
			current_scene_node.start_indian_roads_requested.connect(load_indian_roads)
		if current_scene_node.has_signal("settings_requested") and not current_scene_node.settings_requested.is_connected(open_settings):
			current_scene_node.settings_requested.connect(open_settings)

func _instantiate_game(game_scene: PackedScene) -> void:
	var game_inst = game_scene.instantiate()
	# Enable procedural terrain BEFORE add_child so _ready() initializes it immediately without frame flicker
	if game_inst.has_method("setup_terrain"):
		game_inst.set("use_procedural_terrain", true)
	scene_container.add_child(game_inst)
	current_scene_node = game_inst
	var qm := get_node_or_null("/root/QualityManager")
	if qm != null and qm.has_method("set_gameplay_active"):
		qm.set_gameplay_active(true)
	if current_scene_node.has_signal("return_to_main_menu_requested") and not current_scene_node.return_to_main_menu_requested.is_connected(load_menu):
		current_scene_node.return_to_main_menu_requested.connect(load_menu)

func _instantiate_survival(survival_scene: PackedScene, difficulty: int) -> void:
	var surv_inst = survival_scene.instantiate()
	var target_diff: int = difficulty
	if target_diff < 0:
		target_diff = SaveManager.get_survival_difficulty()
	surv_inst.set("selected_difficulty", target_diff)
	surv_inst.set("enable_obstacle_spawning", true)
	surv_inst.set("use_default_food_obstacles", true)
	if surv_inst.has_method("load_default_obstacles"):
		surv_inst.load_default_obstacles()
	scene_container.add_child(surv_inst)
	current_scene_node = surv_inst
	var qm := get_node_or_null("/root/QualityManager")
	if qm != null and qm.has_method("set_gameplay_active"):
		qm.set_gameplay_active(true)
	if current_scene_node.has_signal("return_to_main_menu_requested") and not current_scene_node.return_to_main_menu_requested.is_connected(load_menu):
		current_scene_node.return_to_main_menu_requested.connect(load_menu)

func _instantiate_simple_mode(mode_scene: PackedScene) -> void:
	var inst = mode_scene.instantiate()
	scene_container.add_child(inst)
	current_scene_node = inst
	if current_scene_node.has_signal("return_to_main_menu_requested") and not current_scene_node.return_to_main_menu_requested.is_connected(load_menu):
		current_scene_node.return_to_main_menu_requested.connect(load_menu)

func load_game() -> void:
	if default_game_scene != null:
		_switch_scene(null)
		_instantiate_game(default_game_scene)
		return
	_begin_threaded_mode_load(GAME_SCENE_PATH, "game", "LOADING ENDLESS...")

func load_survival(difficulty: int = -1) -> void:
	_pending_survival_diff = difficulty
	if default_survival_scene != null:
		_switch_scene(null)
		_instantiate_survival(default_survival_scene, difficulty)
		return
	_begin_threaded_mode_load(SURVIVAL_SCENE_PATH, "survival", "LOADING SURVIVAL...")

func load_garage() -> void:
	if default_garage_scene != null:
		_switch_scene(null)
		_instantiate_simple_mode(default_garage_scene)
		return
	_begin_threaded_mode_load(GARAGE_SCENE_PATH, "garage", "LOADING GARAGE...")

func load_indian_roads() -> void:
	if default_indian_roads_scene != null:
		_switch_scene(null)
		_instantiate_simple_mode(default_indian_roads_scene)
		return
	_begin_threaded_mode_load(INDIAN_ROADS_SCENE_PATH, "indian_roads", "LOADING INDIAN ROADS...")

func _switch_scene(new_scene: PackedScene) -> void:
	close_settings()
	if not is_instance_valid(scene_container):
		scene_container = get_node_or_null("SceneContainer")
	if not is_instance_valid(scene_container):
		push_error("MainController: SceneContainer is missing!")
		return

	if is_instance_valid(current_scene_node):
		current_scene_node.queue_free()
		current_scene_node = null
	
	if new_scene:
		current_scene_node = new_scene.instantiate()
		scene_container.add_child(current_scene_node)

func open_settings() -> void:
	if is_instance_valid(_settings_instance):
		return
	default_settings_scene = _scene_or_load(default_settings_scene, SETTINGS_SCENE_PATH)
	if default_settings_scene:
		_settings_instance = default_settings_scene.instantiate()
		if _settings_instance.has_signal("close_requested"):
			_settings_instance.close_requested.connect(close_settings)
		if is_instance_valid(scene_container):
			scene_container.add_child(_settings_instance)
		else:
			add_child(_settings_instance)

func close_settings() -> void:
	if is_instance_valid(_settings_instance):
		_settings_instance.queue_free()
		_settings_instance = null
