class_name GameScene
extends Node2D

## GameScene: Integration hub bringing together Vehicle, Terrain, Camera, and HUD.
## Owns vehicle spawn positioning, distance metric tracking, game-over detection, and local scene resets.

const GameManagerScript = preload("res://scripts/core/GameManager.gd")
const HapticsManager = preload("res://scripts/core/HapticsManager.gd")
const SaveManager = preload("res://scripts/core/SaveManager.gd")
const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const VehicleRegistry = preload("res://scripts/vehicle/VehicleRegistry.gd")
## Reverse torque multiplier in Endless Mode so reverse is controlled without affecting braking or forward drive.
const ENDLESS_REVERSE_TORQUE_SCALE: float = 0.45
## Exact scenery variants excluded from Endless Mode visuals only (kept on disk for other modes).
const ENDLESS_EXCLUDED_SCENERY_PATHS: Array[String] = [
	"res://assets/environment/countryside/signs/wooden_signpost.png",
	"res://assets/terrain/rocks/large_rock_boulder_01.png",
	"res://assets/environment/countryside/bushes/bush_cozy_green.png",
	"res://assets/environment/parallax/layer_04_forest_illustrated.png",
]

signal return_to_main_menu_requested

@export var spawn_position: Vector2 = Vector2(0.0, 382.0)
## Whether to use endless procedural terrain (true) or fixed TestTrack (false)
@export var use_procedural_terrain: bool = false

@onready var game_manager: Node = $GameManager
@onready var terrain_slot: Node2D = $TerrainSlot
@onready var vehicle_slot: Node2D = $VehicleSlot
@onready var follow_camera: Camera2D = $FollowCamera
@onready var ui_layer: CanvasLayer = $UILayer
@onready var hud: Node = get_node_or_null("UILayer/HUD")
@onready var results_screen: Control = get_node_or_null("UILayer/ResultsScreen")
@onready var pause_menu: Control = get_node_or_null("UILayer/PauseMenu")
@onready var music_player: AudioStreamPlayer = get_node_or_null("MusicPlayer")
@onready var ambience_player: AudioStreamPlayer = get_node_or_null("AmbiencePlayer")
@onready var biome_environment_host: Node2D = get_node_or_null("BiomeEnvironmentHost")

var vehicle: Node  # VehicleController — typed as Node to avoid parse-time class dependency
var start_x: float = 0.0
var _reverse_guard_start_x: float = 0.0
var _reverse_guard_one_shot: bool = false
var _stopped_timer: float = 0.0
var _is_executing_restart: bool = false

func _ready() -> void:
	_setup_vehicle()
	_setup_camera()
	setup_terrain()
	_setup_environment_host()
	_prune_marked_endless_scenery()
	_setup_ui()
	_setup_audio()
	
	var snowfall = get_node_or_null("SnowfallManager")
	if is_instance_valid(snowfall) and is_instance_valid(game_manager):
		snowfall.bind_game_manager(game_manager)
	
	if is_instance_valid(game_manager):
		game_manager.set("game_ref", self)
		game_manager.run_restarted.connect(_on_run_restarted)
		game_manager.run_finished.connect(_on_run_finished)
		game_manager.start_run()

func _setup_vehicle() -> void:
	var selected_id: String = SaveManager.get_selected_vehicle_id()
	for child in vehicle_slot.get_children():
		vehicle_slot.remove_child(child)
		child.queue_free()
	
	var chosen_vehicle: VehicleController = VehicleRegistry.instantiate_vehicle(selected_id)
	if not is_instance_valid(chosen_vehicle):
		chosen_vehicle = VehicleRegistry.instantiate_vehicle("blue_flame_truck")
	
	if is_instance_valid(chosen_vehicle):
		chosen_vehicle.name = "Vehicle"
		vehicle_slot.add_child(chosen_vehicle)
		vehicle = chosen_vehicle
	elif vehicle_slot.get_child_count() > 0:
		vehicle = vehicle_slot.get_child(0)
	
	if is_instance_valid(vehicle):
		vehicle.global_position = spawn_position
		start_x = spawn_position.x
		_reverse_guard_start_x = spawn_position.x
		_reverse_guard_one_shot = false
		if "reverse_torque_scale" in vehicle:
			vehicle.reverse_torque_scale = ENDLESS_REVERSE_TORQUE_SCALE
		if "is_reverse_blocked" in vehicle:
			vehicle.is_reverse_blocked = true
		if not vehicle.crashed.is_connected(_on_vehicle_crashed):
			vehicle.crashed.connect(_on_vehicle_crashed)
		if vehicle.has_signal("hard_landed") and not vehicle.hard_landed.is_connected(_on_vehicle_hard_landed):
			vehicle.hard_landed.connect(_on_vehicle_hard_landed)
		if is_instance_valid(game_manager) and game_manager.has_method("bind_vehicle"):
			game_manager.bind_vehicle(vehicle)

func setup_terrain() -> void:
	if not is_instance_valid(terrain_slot):
		return
	
	if use_procedural_terrain:
		# Remove static track if present
		var static_track = terrain_slot.get_node_or_null("TestTrack")
		if is_instance_valid(static_track):
			static_track.queue_free()
		
		var existing_gen = terrain_slot.get_node_or_null("TerrainGenerator")
		if not is_instance_valid(existing_gen):
			var gen: Node2D = Node2D.new()
			# Instantiate via preload to avoid parse-time class_name dependency
			var gen_script = load("res://scripts/terrain/TerrainGenerator.gd")
			gen.set_script(gen_script)
			gen.name = "TerrainGenerator"
			gen.set("target", vehicle)
			gen.set("auto_find_target", true)
			if gen.has_signal("biome_changed"):
				gen.connect("biome_changed", _on_biome_changed)
			if gen.has_signal("lethal_lava_entered"):
				gen.connect("lethal_lava_entered", _on_lethal_lava_entered)
			if gen.has_signal("hell_exit_lava_started"):
				gen.connect("hell_exit_lava_started", _on_hell_exit_lava_started)
			if gen.has_signal("hell_exit_lava_stopped"):
				gen.connect("hell_exit_lava_stopped", _on_hell_exit_lava_stopped)
			terrain_slot.add_child(gen)
	else:
		# Ensure TestTrack is present for controlled regression tests
		var existing_gen = terrain_slot.get_node_or_null("TerrainGenerator")
		if is_instance_valid(existing_gen):
			existing_gen.queue_free()
		
		var static_track = terrain_slot.get_node_or_null("TestTrack")
		if not is_instance_valid(static_track):
			var track_packed: PackedScene = ModeArt.scene("res://scenes/terrain/TestTrack.tscn")
			if track_packed:
				var track = track_packed.instantiate()
				track.name = "TestTrack"
				terrain_slot.add_child(track)

func _setup_camera() -> void:
	if is_instance_valid(follow_camera) and is_instance_valid(vehicle):
		follow_camera.set("target", vehicle)
		if follow_camera.has_method("snap_to_target"):
			follow_camera.snap_to_target()
		else:
			follow_camera.global_position = vehicle.global_position + Vector2(180.0, -50.0)

	# Rebuild / prune Endless parallax & test track instances cleanly without modifying shared .tscn files
	_prune_marked_endless_scenery()

func _prune_marked_endless_scenery() -> void:
	var targets: Array = [get_node_or_null("ParallaxEnvironment"), biome_environment_host, terrain_slot]
	if is_instance_valid(biome_environment_host):
		var normal_env = biome_environment_host.get("normal_environment")
		if is_instance_valid(normal_env) and not (normal_env in targets):
			targets.append(normal_env)
	for target_node in targets:
		if is_instance_valid(target_node):
			_prune_excluded_sprites_recursive(target_node)
			if target_node is ParallaxBackground:
				_ground_endless_parallax_trees(target_node as ParallaxBackground)

## Computes the max Y along the upper surface contour of a hill Polygon2D (excluding deep y=1600 base vertices).
func _get_hill_valley_bottom_y(poly: Polygon2D, fallback_y: float) -> float:
	if not is_instance_valid(poly) or poly.polygon.size() < 4:
		return fallback_y
	var max_surface_y := -INF
	for i in range(1, poly.polygon.size() - 1):
		var pt := poly.polygon[i]
		if pt.y < 1000.0 and pt.y > max_surface_y:
			max_surface_y = pt.y
	return max_surface_y if max_surface_y > -INF else fallback_y

## Returns the visual bottom Y of a Sprite2D accounting for centered flag, offset, and scale.
func _get_sprite_visual_bottom_y(sp: Sprite2D) -> float:
	var tex_h: float = float(sp.texture.get_height())
	var local_bottom: float = (tex_h * 0.5 if sp.centered else tex_h) + sp.offset.y
	return sp.position.y + local_bottom * absf(sp.scale.y)

## Grounds Endless parallax tree layers onto their hill contours and adds subtle root contact shadows for near trees.
func _ground_endless_parallax_trees(pe: ParallaxBackground) -> void:
	var mid_valley_y := _get_hill_valley_bottom_y(pe.get_node_or_null("MidHillsLayer/HillsBody") as Polygon2D, 364.0)
	var dist_forest := pe.get_node_or_null("DistantForestLayer")
	if is_instance_valid(dist_forest):
		var target_dist_bottom := mid_valley_y + 16.0
		for child in dist_forest.get_children():
			if child is Sprite2D and (child as Sprite2D).texture != null:
				var sp := child as Sprite2D
				var bottom_y := _get_sprite_visual_bottom_y(sp)
				if bottom_y < target_dist_bottom:
					sp.position.y += (target_dist_bottom - bottom_y)

	var near_valley_y := _get_hill_valley_bottom_y(pe.get_node_or_null("NearHillsLayer/NearHillsBody") as Polygon2D, 405.0)
	var mid_forest := pe.get_node_or_null("MidForestLayer")
	if is_instance_valid(mid_forest):
		var target_mid_bottom := near_valley_y + 17.0
		for child in mid_forest.get_children():
			if child is Sprite2D and (child as Sprite2D).texture != null:
				var sp := child as Sprite2D
				var bottom_y := _get_sprite_visual_bottom_y(sp)
				if bottom_y < target_mid_bottom:
					sp.position.y += (target_mid_bottom - bottom_y)

	var near_scenery := pe.get_node_or_null("NearSceneryLayer")
	if is_instance_valid(near_scenery):
		var tree_sprites: Array[Sprite2D] = []
		for child in near_scenery.get_children():
			if child is Sprite2D and child.name.begins_with("ForegroundScenery") and (child as Sprite2D).texture != null:
				tree_sprites.append(child as Sprite2D)
		for sp in tree_sprites:
			var shadow_name := sp.name + "ContactShadow"
			if near_scenery.get_node_or_null(shadow_name) != null:
				continue
			var tex_w := float(sp.texture.get_width()) * absf(sp.scale.x)
			var bottom_y := _get_sprite_visual_bottom_y(sp)
			var root_x := sp.position.x + sp.offset.x * sp.scale.x
			var shadow := _create_tree_contact_shadow(clampf(tex_w * 0.42, 42.0, 88.0), 10.0, Vector2(root_x, bottom_y - 5.0))
			shadow.name = shadow_name
			near_scenery.add_child(shadow)
			near_scenery.move_child(shadow, sp.get_index())

func _create_tree_contact_shadow(width: float, height: float, pos: Vector2) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	const SEGMENTS := 20
	for i in range(SEGMENTS):
		var angle := (float(i) / float(SEGMENTS)) * TAU
		pts.append(Vector2(cos(angle) * width * 0.5, sin(angle) * height * 0.5))
	poly.polygon = pts
	poly.color = Color(0.08, 0.20, 0.06, 0.28)
	poly.position = pos
	return poly

func _prune_excluded_sprites_recursive(root_node: Node) -> void:
	for child in root_node.get_children():
		if child is Sprite2D:
			var sp := child as Sprite2D
			if sp.texture != null and sp.texture.resource_path in ENDLESS_EXCLUDED_SCENERY_PATHS:
				root_node.remove_child(sp)
				sp.queue_free()
				continue
		if child.get_child_count() > 0:
			_prune_excluded_sprites_recursive(child)

func _setup_ui() -> void:
	if is_instance_valid(hud):
		# Endless mode uses the wooden arcade HUD look (opt-in; HUD.tscn itself is unchanged).
		if hud.has_method("apply_wooden_skin"):
			hud.apply_wooden_skin()
	# Endless uses the wooden pause menu too (opt-in; PauseMenu.tscn itself is unchanged).
	if is_instance_valid(pause_menu) and pause_menu.has_method("apply_wooden_skin"):
		pause_menu.apply_wooden_skin()
	# Endless uses the wooden game-over results panel (opt-in; ResultsScreen.tscn unchanged).
	if is_instance_valid(results_screen) and results_screen.has_method("apply_wooden_skin"):
		results_screen.apply_wooden_skin()
	if is_instance_valid(hud):
		if is_instance_valid(game_manager):
			hud.bind_game_manager(game_manager)
		if is_instance_valid(vehicle):
			hud.bind_vehicle(vehicle)
		var prog_ctrl: Node = get_node_or_null("BiomeProgressionController")
		if is_instance_valid(prog_ctrl):
			if is_instance_valid(vehicle) and prog_ctrl.has_method("bind_vehicle"):
				prog_ctrl.bind_vehicle(vehicle)
			if hud.has_method("bind_progression_controller"):
				hud.bind_progression_controller(prog_ctrl)
			
	if is_instance_valid(results_screen) and results_screen.has_method("bind_game_manager"):
		results_screen.bind_game_manager(game_manager)
		if not results_screen.menu_requested.is_connected(exit_to_main_menu):
			results_screen.menu_requested.connect(exit_to_main_menu)
		
	if is_instance_valid(pause_menu):
		if pause_menu.has_method("bind_game_manager"):
			pause_menu.bind_game_manager(game_manager)
		if pause_menu.has_signal("menu_requested") and not pause_menu.menu_requested.is_connected(exit_to_main_menu):
			pause_menu.menu_requested.connect(exit_to_main_menu)

func _setup_audio() -> void:
	if is_instance_valid(biome_environment_host):
		# BiomeEnvironmentHost coordinates dynamic multi-world audio crossfades
		if is_instance_valid(music_player):
			music_player.stop()
		if is_instance_valid(ambience_player):
			ambience_player.stop()
		return

	if is_instance_valid(music_player):
		if not music_player.finished.is_connected(_on_music_finished):
			music_player.finished.connect(_on_music_finished)
	if is_instance_valid(ambience_player):
		if not ambience_player.finished.is_connected(_on_ambience_finished):
			ambience_player.finished.connect(_on_ambience_finished)

func _setup_environment_host() -> void:
	if not is_instance_valid(biome_environment_host):
		biome_environment_host = get_node_or_null("BiomeEnvironmentHost")
	
	if not is_instance_valid(biome_environment_host) and use_procedural_terrain:
		var prog_ctrl: Node = get_node_or_null("BiomeProgressionController")
		if not is_instance_valid(prog_ctrl):
			var prog_script: GDScript = load("res://scripts/progression/BiomeProgressionController.gd")
			prog_ctrl = prog_script.new()
			prog_ctrl.name = "BiomeProgressionController"
			add_child(prog_ctrl)
			if is_instance_valid(game_manager) and prog_ctrl.has_method("connect_to_game_manager"):
				prog_ctrl.connect_to_game_manager(game_manager)

		var host_script: GDScript = load("res://scripts/environment/BiomeEnvironmentHost.gd")
		var host: Node2D = host_script.new()
		host.name = "BiomeEnvironmentHost"
		host.set("progression_controller", prog_ctrl)
		var gen = terrain_slot.get_node_or_null("TerrainGenerator")
		if is_instance_valid(gen):
			host.set("terrain_generator", gen)
			if gen.has_method("bind_progression_controller"):
				gen.bind_progression_controller(prog_ctrl)
		if is_instance_valid(vehicle) and prog_ctrl.has_method("bind_vehicle"):
			prog_ctrl.bind_vehicle(vehicle)
		var normal_env = get_node_or_null("ParallaxEnvironment")
		if is_instance_valid(normal_env):
			host.set("normal_environment", normal_env)
		if is_instance_valid(follow_camera):
			host.set("follow_camera", follow_camera)
		add_child(host)
		biome_environment_host = host
		
		if is_instance_valid(hud) and hud.has_method("bind_progression_controller"):
			hud.bind_progression_controller(prog_ctrl)

	if use_procedural_terrain:
		_setup_ambient_controllers()

	if is_instance_valid(biome_environment_host) and biome_environment_host.has_signal("vehicle_teleported"):
		if not biome_environment_host.is_connected("vehicle_teleported", notify_vehicle_teleported):
			biome_environment_host.connect("vehicle_teleported", notify_vehicle_teleported)

func _setup_ambient_controllers() -> void:
	var prog_ctrl: Node = get_node_or_null("BiomeProgressionController")
	if not is_instance_valid(prog_ctrl):
		return
	var gen: Node = terrain_slot.get_node_or_null("TerrainGenerator") if is_instance_valid(terrain_slot) else null
	var specs := [
		["LeafFallController", "res://scripts/environment/LeafFallController.gd"],
		["HeavenFeatherController", "res://scripts/environment/HeavenFeatherController.gd"],
		["HellEmberController", "res://scripts/environment/HellEmberController.gd"],
	]
	for entry in specs:
		var ctrl_name: String = entry[0]
		if is_instance_valid(get_node_or_null(ctrl_name)):
			continue
		var script_res: GDScript = load(entry[1])
		if not script_res:
			continue
		var ctrl: Node2D = script_res.new()
		ctrl.name = ctrl_name
		add_child(ctrl)
		if ctrl.has_method("bind"):
			ctrl.bind(prog_ctrl, follow_camera, gen)

## Updates the 10m reverse-protection origin after mid-run teleports (e.g. Hell entry) without altering run distance start_x.
func notify_vehicle_teleported(new_x: float) -> void:
	_reverse_guard_start_x = new_x
	_reverse_guard_one_shot = true
	if is_instance_valid(vehicle) and "is_reverse_blocked" in vehicle:
		vehicle.is_reverse_blocked = true

func _on_music_finished() -> void:
	if is_instance_valid(music_player):
		music_player.play()

func _on_ambience_finished() -> void:
	if is_instance_valid(ambience_player):
		ambience_player.play()

func _on_run_finished(_dist: float, _coins: int = 0, _reason: String = "") -> void:
	if is_instance_valid(music_player):
		music_player.volume_db = -22.0

func _process(delta: float) -> void:
	if is_instance_valid(pause_menu) and pause_menu.handled_key_this_frame():
		return
	if Input.is_action_just_pressed("restart"):
		restart_game()
		return
	if Input.is_action_just_pressed("pause") and is_instance_valid(game_manager):
		if game_manager.current_state != GameManagerScript.RunState.FINISHED:
			game_manager.toggle_pause()
			if is_instance_valid(biome_environment_host) and biome_environment_host.has_method("set_audio_paused"):
				biome_environment_host.set_audio_paused(game_manager.current_state == GameManagerScript.RunState.PAUSED)
		return
		
	if not is_instance_valid(vehicle) or not is_instance_valid(game_manager):
		return
	
	if game_manager.current_state == GameManagerScript.RunState.PLAYING and vehicle.is_active:
		# Distance in meters (100 pixels = 1 meter), strictly monotonic from spawn_x
		var dist_meters: float = maxf(0.0, (vehicle.global_position.x - start_x) / 100.0)
		if dist_meters < 0.005:
			dist_meters = 0.0
		game_manager.update_distance(dist_meters)
		if "is_reverse_blocked" in vehicle:
			var guard_dist_meters: float = maxf(0.0, (vehicle.global_position.x - _reverse_guard_start_x) / 100.0)
			if _reverse_guard_one_shot and guard_dist_meters >= 10.0:
				_reverse_guard_one_shot = false
				_reverse_guard_start_x = start_x
				guard_dist_meters = dist_meters
			vehicle.is_reverse_blocked = guard_dist_meters < 10.0
		
		# Check Out of Fuel game-over condition (skip while locked in Hell transition sequence):
		# When fuel is depleted and vehicle has naturally coasted to a halt
		if vehicle.current_fuel <= 0.0 and not bool(vehicle.get("is_input_locked")):
			if vehicle.linear_velocity.length() < 18.0:
				_stopped_timer += delta
				if _stopped_timer >= 1.0:
					game_manager.finish_run("out_of_fuel")
			else:
				_stopped_timer = 0.0
		else:
			_stopped_timer = 0.0

func _on_vehicle_hard_landed(severity: float) -> void:
	if is_instance_valid(follow_camera) and follow_camera.has_method("add_trauma"):
		follow_camera.add_trauma(severity * 0.4)

func _on_hell_exit_lava_started(_hazard: Node, _cycle_idx: int) -> void:
	if is_instance_valid(follow_camera) and follow_camera.has_method("trigger_lava_chase_rumble"):
		follow_camera.trigger_lava_chase_rumble()

func _on_hell_exit_lava_stopped(_hazard: Node, _cycle_idx: int) -> void:
	if is_instance_valid(follow_camera):
		if follow_camera.has_method("trigger_lava_portal_stop_slam"):
			follow_camera.trigger_lava_portal_stop_slam()
		elif follow_camera.has_method("end_lava_chase_rumble"):
			follow_camera.end_lava_chase_rumble()

func _on_lethal_lava_entered(_hazard: Node, _veh: Node, _cycle_idx: int) -> void:
	if is_instance_valid(follow_camera):
		if follow_camera.has_method("end_lava_chase_rumble"):
			follow_camera.end_lava_chase_rumble()
		if follow_camera.has_method("add_trauma"):
			follow_camera.add_trauma(0.45)
	if is_instance_valid(game_manager) and game_manager.current_state == GameManagerScript.RunState.PLAYING:
		game_manager.finish_run("caught_by_lava")

func _on_vehicle_crashed() -> void:
	if is_instance_valid(follow_camera) and follow_camera.has_method("add_trauma"):
		follow_camera.add_trauma(0.7)
	if is_instance_valid(game_manager) and game_manager.current_state == GameManagerScript.RunState.PLAYING:
		game_manager.finish_run("crashed")

func _on_run_restarted() -> void:
	# When BiomeEnvironmentHost is active, IT owns music for the whole run (it crossfades
	# between Normal/Heaven/Hell tracks). This standalone player was only ever meant to be the
	# simple default for modes without a biome host, so it must stay silent here too — resuming
	# it unconditionally on every restart was exactly what caused Normal Land's music to keep
	# playing underneath Heaven/Hell forever after the first retry of a run.
	if not is_instance_valid(biome_environment_host):
		if is_instance_valid(music_player):
			music_player.volume_db = -12.0
			if not music_player.playing:
				music_player.play()
	_stopped_timer = 0.0

## Authoritative 8-Phase atomic restart transaction
func execute_restart_transaction() -> void:
	if _is_executing_restart:
		return
	_is_executing_restart = true

	var prog_ctrl: BiomeProgressionController = get_node_or_null("BiomeProgressionController")
	if not is_instance_valid(prog_ctrl):
		var host_cand = get_node_or_null("BiomeEnvironmentHost")
		if is_instance_valid(host_cand) and host_cand.get("progression_controller"):
			prog_ctrl = host_cand.get("progression_controller") as BiomeProgressionController

	var host: BiomeEnvironmentHost = biome_environment_host as BiomeEnvironmentHost
	var gen: TerrainGenerator = null
	if is_instance_valid(terrain_slot):
		gen = terrain_slot.get_node_or_null("TerrainGenerator") as TerrainGenerator

	# PHASE 1: FREEZE
	get_tree().paused = false
	if is_instance_valid(game_manager):
		game_manager.save_abandoned_run()
		game_manager.set("is_restart_in_progress", true)
		game_manager.current_state = GameManagerScript.RunState.READY
	if is_instance_valid(prog_ctrl):
		prog_ctrl.is_restart_in_progress = true
	if is_instance_valid(vehicle):
		if vehicle.has_method("set_active"):
			vehicle.set_active(false)

	# PHASE 2: RESET PROGRESSION
	if is_instance_valid(prog_ctrl):
		prog_ctrl.reset_progression()

	# PHASE 3: CLEAR OLD CONTENT
	if is_instance_valid(gen):
		gen.clear_terrain()
	_reset_pickups()

	# PHASE 4: RESET ENVIRONMENT
	if is_instance_valid(host):
		host._on_progression_reset()
	else:
		var normal_env = get_node_or_null("ParallaxEnvironment")
		if is_instance_valid(normal_env):
			normal_env.visible = true
			if normal_env.has_method("reset_environment_state"):
				normal_env.reset_environment_state()

	# PHASE 5: REBUILD TERRAIN
	if is_instance_valid(gen):
		gen.reset_generator(spawn_position + Vector2(-1200.0, 38.0))
	_prune_marked_endless_scenery()

	# PHASE 6: RESET VEHICLE & CAMERA
	_stopped_timer = 0.0
	start_x = spawn_position.x
	_reverse_guard_start_x = spawn_position.x
	_reverse_guard_one_shot = false
	if is_instance_valid(vehicle):
		vehicle.reset_vehicle(spawn_position)
		if "is_reverse_blocked" in vehicle:
			vehicle.is_reverse_blocked = true
		if vehicle.has_method("set_active"):
			vehicle.set_active(true)
	if is_instance_valid(follow_camera) and is_instance_valid(vehicle):
		if follow_camera.has_method("end_lava_chase_rumble"):
			follow_camera.end_lava_chase_rumble()
		if follow_camera.has_method("snap_to_target"):
			follow_camera.snap_to_target()
		else:
			follow_camera.global_position = vehicle.global_position + Vector2(180.0, -50.0)

	# PHASE 7: RESET RUN STATS & HUD
	if is_instance_valid(game_manager):
		game_manager.current_distance = 0.0
		game_manager.coins_collected = 0
		game_manager.run_time = 0.0
		game_manager.finish_reason = ""
		game_manager.is_new_record = false
		if is_instance_valid(vehicle):
			if "current_fuel" in vehicle:
				game_manager.current_fuel = float(vehicle.current_fuel)
			if "max_fuel" in vehicle:
				game_manager.max_fuel = float(vehicle.max_fuel)
		else:
			game_manager.current_fuel = game_manager.max_fuel
		game_manager.distance_updated.emit(0.0)
		game_manager.fuel_updated.emit(game_manager.current_fuel, game_manager.max_fuel)
		game_manager.coins_updated.emit(0)

	if is_instance_valid(pause_menu):
		pause_menu.visible = false
	if is_instance_valid(results_screen):
		results_screen.visible = false

	# PHASE 8: START GAMEPLAY
	if is_instance_valid(host):
		host.activate_biome_exclusive(WorldCycleSchedule.BiomeType.NORMAL_LAND)
	if is_instance_valid(prog_ctrl):
		prog_ctrl.is_restart_in_progress = false
	if is_instance_valid(game_manager):
		HapticsManager.reset_run_guard()
		game_manager.set("is_restart_in_progress", false)
		game_manager.current_state = GameManagerScript.RunState.PLAYING
		game_manager.run_restarted.emit()
		game_manager.run_started.emit()

	_is_executing_restart = false

func _reset_pickups() -> void:
	var pickups = get_tree().get_nodes_in_group("pickups")
	for p in pickups:
		if is_instance_valid(p) and p.has_method("reset_pickup"):
			p.reset_pickup()
			
	if is_instance_valid(terrain_slot):
		_reset_pickups_in_node(terrain_slot)

func _reset_pickups_in_node(parent: Node) -> void:
	for child in parent.get_children():
		if is_instance_valid(child):
			if child.has_method("reset_pickup"):
				child.reset_pickup()
			if child.get_child_count() > 0:
				_reset_pickups_in_node(child)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Deferred so a screen opened by this press can't receive the same Back press.
		_on_back_requested.call_deferred()
	elif MobileSupport.is_going_to_background(what):
		if is_instance_valid(game_manager):
			game_manager.save_run_progress()
		_pause_run_if_playing()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(game_manager):
		game_manager.save_run_progress()

## Android Back: driving = pause, paused = resume, Game Over = main menu.
func _on_back_requested() -> void:
	if not is_instance_valid(game_manager):
		return
	match game_manager.current_state:
		GameManagerScript.RunState.PLAYING:
			_pause_run_if_playing()
		GameManagerScript.RunState.PAUSED:
			if is_instance_valid(pause_menu):
				pause_menu._on_resume_pressed()
		GameManagerScript.RunState.FINISHED:
			exit_to_main_menu()

func _pause_run_if_playing() -> void:
	if is_instance_valid(game_manager) and game_manager.current_state == GameManagerScript.RunState.PLAYING:
		game_manager.pause_run(true)

func restart_game() -> void:
	if is_instance_valid(game_manager):
		game_manager.restart_run()
	else:
		execute_restart_transaction()

func exit_to_main_menu() -> void:
	if is_instance_valid(game_manager):
		game_manager.save_abandoned_run()
		game_manager.pause_run(false)
	else:
		get_tree().paused = false
	return_to_main_menu_requested.emit()
	if get_parent() == get_tree().root:
		get_tree().change_scene_to_file("res://scenes/main/MainMenu.tscn")

func _on_biome_changed(new_biome: int, biome_name: String) -> void:
	var parallax = find_child("ParallaxEnvironment", true, false)
	if is_instance_valid(parallax) and parallax.has_method("set_biome_theme"):
		parallax.set_biome_theme(new_biome)
	if is_instance_valid(hud) and hud.has_method("show_toast"):
		var toast_color := Color(0.25, 0.9, 0.55)
		match new_biome:
			1: toast_color = Color(1.0, 0.92, 0.35)
			2: toast_color = Color(1.0, 0.35, 0.15)
		hud.show_toast("ENTERING " + biome_name.to_upper() + "!", "Endless Biome Exploration", toast_color)
	if is_instance_valid(ambience_player):
		match new_biome:
			1:
				ambience_player.pitch_scale = 1.15
			2:
				ambience_player.pitch_scale = 0.85
			_:
				ambience_player.pitch_scale = 1.0
