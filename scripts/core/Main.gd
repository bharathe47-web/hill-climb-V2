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

## Optional overrides. Left empty, each mode loads on demand via load_threaded_request while
## the menu stays on screen, and is released when returning to the menu.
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
var _pending_scene: PackedScene = null  # Loaded; waiting for the mode's art.

func _ready() -> void:
	set_process(false)
	_apply_startup_audio_settings()
	if start_with_menu and show_loading_screen_on_start:
		load_startup_loading_screen()
	elif start_with_menu:
		load_menu()
	else:
		load_game()

## Releases non-menu scene references so closed modes can be garbage-collected from RAM/VRAM.
func _release_mode_scene_refs() -> void:
	default_game_scene = null
	default_survival_scene = null
	default_indian_roads_scene = null
	default_garage_scene = null

## PERMANENT FEATURE - do not remove or bypass, including for performance work or in merges.
## tests/test_loading_screen.gd (run on every pull request) fails if it stops playing at startup.
## Plays the car destruction animation once, when the app starts. Only the menu and settings load
## behind it; modes still load on demand, so they do not add to the animation's texture memory.
func load_startup_loading_screen() -> void:
	# Loaded on demand and not kept, so its textures are freed again afterwards.
	_switch_scene(load(LOADING_SCENE_PATH) as PackedScene)
	var screen := current_scene_node as CarDestructionLoadingScreen
	if screen == null:
		load_menu()
		return
	screen.resources_ready.connect(func(scenes: Dictionary):
		# The screen stays on top while the menu is built, then shows 100 % and frees itself.
		current_scene_node = null
		if default_menu_scene == null:
			default_menu_scene = scenes[MENU_SCENE_PATH]
		if default_settings_scene == null:
			default_settings_scene = scenes[SETTINGS_SCENE_PATH]
		# If a mode was already asked for, opening the menu now would cancel it.
		if _pending_load_path.is_empty():
			load_menu()
		screen.complete()
	)
	screen.loading_failed.connect(func(_path: String): load_menu())
	screen.begin(PackedStringArray([MENU_SCENE_PATH, SETTINGS_SCENE_PATH]))

## No loading screen: the current scene stays until the mode is ready.
func _begin_threaded_mode_load(path: String, kind: String) -> void:
	if not _pending_load_path.is_empty():
		return  # The menu is still usable while a mode loads; ignore further mode clicks.
	if not is_instance_valid(scene_container):
		scene_container = get_node_or_null("SceneContainer")
	if not is_instance_valid(scene_container):
		push_error("MainController: SceneContainer is missing!")
		return
	_release_mode_scene_refs()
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
	if _pending_scene != null:
		if ModeArt.is_warm():
			_finish_mode_load(_pending_scene)
		return
	var status := ResourceLoader.load_threaded_get_status(_pending_load_path)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_pending_scene = ResourceLoader.load_threaded_get(_pending_load_path) as PackedScene
		if _pending_scene == null:
			_finish_mode_load(null)
			return
		ModeArt.start_warm_up(_pending_load_kind)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_error("MainController: threaded load failed for %s" % _pending_load_path)
		_pending_load_path = ""
		_pending_load_kind = ""
		set_process(false)
		load_menu()

func _finish_mode_load(packed: PackedScene) -> void:
	var kind := _pending_load_kind
	_pending_load_path = ""
	_pending_scene = null
	_pending_load_kind = ""
	set_process(false)
	if packed == null:
		load_menu()
		return
	_switch_scene(null)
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
	_pending_scene = null
	_pending_load_kind = ""
	set_process(false)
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
	_release_mode_art()

## Frees the closed mode's images once its nodes are gone (queue_free runs at the end of the frame).
func _release_mode_art() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if current_scene_node is MainMenuController and _pending_load_path.is_empty():
		ModeArt.release()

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
	_begin_threaded_mode_load(GAME_SCENE_PATH, "game")

func load_survival(difficulty: int = -1) -> void:
	_pending_survival_diff = difficulty
	if default_survival_scene != null:
		_switch_scene(null)
		_instantiate_survival(default_survival_scene, difficulty)
		return
	_begin_threaded_mode_load(SURVIVAL_SCENE_PATH, "survival")

func load_garage() -> void:
	if default_garage_scene != null:
		_switch_scene(null)
		_instantiate_simple_mode(default_garage_scene)
		return
	_begin_threaded_mode_load(GARAGE_SCENE_PATH, "garage")

func load_indian_roads() -> void:
	if default_indian_roads_scene != null:
		_switch_scene(null)
		_instantiate_simple_mode(default_indian_roads_scene)
		return
	_begin_threaded_mode_load(INDIAN_ROADS_SCENE_PATH, "indian_roads")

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
