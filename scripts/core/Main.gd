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

## Optional overrides. Left empty, all scenes load from the paths above once, behind the startup
## loading screen, and are kept so every mode opens immediately from the menu.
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

func _ready() -> void:
	_apply_startup_audio_settings()
	if start_with_menu and show_loading_screen_on_start:
		load_startup_loading_screen()
	elif start_with_menu:
		load_menu()
	else:
		load_game()

## The only place the loading screen is shown: once, when the app starts.
func load_startup_loading_screen() -> void:
	# Loaded on demand and not kept, so its textures are freed again afterwards.
	_switch_scene(load(LOADING_SCENE_PATH))
	var screen := current_scene_node as CarDestructionLoadingScreen
	if screen == null:
		load_menu()
		return
	screen.resources_ready.connect(func(scenes: Dictionary):
		# The screen stays on top while the menu is built, then shows 100 % and frees itself.
		current_scene_node = null
		_on_startup_loaded(scenes)
		screen.complete()
	)
	screen.loading_failed.connect(func(_path: String): load_menu())
	screen.begin(PackedStringArray([
		MENU_SCENE_PATH, GARAGE_SCENE_PATH, SETTINGS_SCENE_PATH,
		GAME_SCENE_PATH, SURVIVAL_SCENE_PATH, INDIAN_ROADS_SCENE_PATH,
	]))

func _on_startup_loaded(scenes: Dictionary) -> void:
	default_menu_scene = _loaded_unless_set(default_menu_scene, scenes[MENU_SCENE_PATH])
	default_garage_scene = _loaded_unless_set(default_garage_scene, scenes[GARAGE_SCENE_PATH])
	default_settings_scene = _loaded_unless_set(default_settings_scene, scenes[SETTINGS_SCENE_PATH])
	default_game_scene = _loaded_unless_set(default_game_scene, scenes[GAME_SCENE_PATH])
	default_survival_scene = _loaded_unless_set(default_survival_scene, scenes[SURVIVAL_SCENE_PATH])
	default_indian_roads_scene = _loaded_unless_set(default_indian_roads_scene, scenes[INDIAN_ROADS_SCENE_PATH])
	load_menu()

func _loaded_unless_set(override: PackedScene, loaded: PackedScene) -> PackedScene:
	return override if override != null else loaded

## Returns the override if there is one, otherwise the scene at path (already cached after a load).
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
	default_menu_scene = _scene_or_load(default_menu_scene, MENU_SCENE_PATH)
	_switch_scene(default_menu_scene)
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

func load_game() -> void:
	if not is_instance_valid(scene_container):
		scene_container = get_node_or_null("SceneContainer")
	if not is_instance_valid(scene_container):
		push_error("MainController: SceneContainer is missing!")
		return

	if is_instance_valid(current_scene_node):
		current_scene_node.queue_free()
		current_scene_node = null
	
	var game_scene := _scene_or_load(default_game_scene, GAME_SCENE_PATH)
	if game_scene:
		var game_inst = game_scene.instantiate()
		# Enable procedural terrain BEFORE add_child so _ready() initializes it immediately without frame flicker
		if game_inst.has_method("setup_terrain"):
			game_inst.set("use_procedural_terrain", true)
		scene_container.add_child(game_inst)
		current_scene_node = game_inst
		
		if current_scene_node.has_signal("return_to_main_menu_requested") and not current_scene_node.return_to_main_menu_requested.is_connected(load_menu):
			current_scene_node.return_to_main_menu_requested.connect(load_menu)

func load_survival(difficulty: int = -1) -> void:
	if not is_instance_valid(scene_container):
		scene_container = get_node_or_null("SceneContainer")
	if not is_instance_valid(scene_container):
		push_error("MainController: SceneContainer is missing!")
		return

	if is_instance_valid(current_scene_node):
		current_scene_node.queue_free()
		current_scene_node = null
	
	var survival_scene := _scene_or_load(default_survival_scene, SURVIVAL_SCENE_PATH)
	if survival_scene:
		var surv_inst = survival_scene.instantiate()
		var target_diff: int = difficulty
		if target_diff < 0:
			target_diff = SaveManager.get_survival_difficulty()
		surv_inst.set("selected_difficulty", target_diff)
		# Explicitly enable obstacle spawning and default food hazards for active Survival gameplay
		surv_inst.set("enable_obstacle_spawning", true)
		surv_inst.set("use_default_food_obstacles", true)
		if surv_inst.has_method("load_default_obstacles"):
			surv_inst.load_default_obstacles()
		scene_container.add_child(surv_inst)
		current_scene_node = surv_inst
		
		if current_scene_node.has_signal("return_to_main_menu_requested") and not current_scene_node.return_to_main_menu_requested.is_connected(load_menu):
			current_scene_node.return_to_main_menu_requested.connect(load_menu)

func load_garage() -> void:
	if not is_instance_valid(scene_container):
		scene_container = get_node_or_null("SceneContainer")
	if not is_instance_valid(scene_container):
		push_error("MainController: SceneContainer is missing!")
		return

	if is_instance_valid(current_scene_node):
		current_scene_node.queue_free()
		current_scene_node = null
	
	default_garage_scene = _scene_or_load(default_garage_scene, GARAGE_SCENE_PATH)
	if default_garage_scene:
		var garage_inst = default_garage_scene.instantiate()
		scene_container.add_child(garage_inst)
		current_scene_node = garage_inst
		
		if current_scene_node.has_signal("return_to_main_menu_requested") and not current_scene_node.return_to_main_menu_requested.is_connected(load_menu):
			current_scene_node.return_to_main_menu_requested.connect(load_menu)

func load_indian_roads() -> void:
	if not is_instance_valid(scene_container):
		scene_container = get_node_or_null("SceneContainer")
	if not is_instance_valid(scene_container):
		push_error("MainController: SceneContainer is missing!")
		return

	if is_instance_valid(current_scene_node):
		current_scene_node.queue_free()
		current_scene_node = null

	var roads_scene := _scene_or_load(default_indian_roads_scene, INDIAN_ROADS_SCENE_PATH)
	if roads_scene:
		var roads_inst = roads_scene.instantiate()
		scene_container.add_child(roads_inst)
		current_scene_node = roads_inst

		if current_scene_node.has_signal("return_to_main_menu_requested") and not current_scene_node.return_to_main_menu_requested.is_connected(load_menu):
			current_scene_node.return_to_main_menu_requested.connect(load_menu)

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
