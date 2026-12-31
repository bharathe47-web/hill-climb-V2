class_name TerrainGenerator
extends Node2D

## TerrainGenerator: Procedural and segmented endless terrain manager.
## Spawns, aligns, recycles, and pools TerrainSegment instances ahead of and behind a target node.
## Intelligently distributes collectible Coin trails and Fuel canisters along terrain curves.
## Guarantees continuous collision geometry with zero gaps between adjacent segments.

const LavaRiverHazardClass = preload("res://scripts/environment/hazards/LavaRiverHazard.gd")
const HellExitLavaWaveClass = preload("res://scripts/environment/hazards/HellExitLavaWave.gd")

signal segment_spawned(segment: TerrainSegment)
signal segment_despawned(segment: TerrainSegment)
## Emitted once the finish pad (see set_finish_line) has been generated: the road is flat there.
signal finish_area_built(finish_world_x: float, surface_y: float)
signal landslide_collapse_entered(lip_world_pos: Vector2, cycle_idx: int)
signal lava_river_entered(hazard: LavaRiverHazardClass, vehicle: Node, cycle_idx: int)
signal hell_exit_lava_started(hazard: LavaRiverHazardClass, cycle_idx: int)
signal hell_exit_lava_stopped(hazard: LavaRiverHazardClass, cycle_idx: int)
signal lethal_lava_entered(hazard: LavaRiverHazardClass, vehicle: Node, cycle_idx: int)
signal heaven_exit_approach_entered(lip_world_pos: Vector2, cycle_idx: int)
signal heaven_exit_break_entered(lip_world_pos: Vector2, cycle_idx: int, drop_height: float)

@export var terrain_segment_scene: PackedScene = ModeArt.scene("res://scenes/terrain/TerrainSegment.tscn")
@export var coin_scene: PackedScene = ModeArt.scene("res://scenes/pickups/Coin.tscn")
@export var fuel_scene: PackedScene = ModeArt.scene("res://scenes/pickups/FuelPickup.tscn")
@export var target: Node2D
@export var auto_find_target: bool = true
@export var terrain_theme: TerrainSegment.TerrainTheme = TerrainSegment.TerrainTheme.COUNTRYSIDE

@export_group("Generation Limits")
## How far ahead of the target terrain should be generated (in pixels)
@export var generate_ahead_distance: float = 3000.0
## How far behind the target terrain should be removed (in pixels)
@export var despawn_behind_distance: float = 6000.0
@export var portal_despawn_behind_distance: float = 60000.0
## Default length of each generated terrain segment
@export var default_segment_length: float = 1000.0
## Starting origin position for terrain generation
@export var initial_spawn_point: Vector2 = Vector2(-1200.0, 420.0)

@export_group("Progression & Variety")
## Base amplitude for hills and valleys
@export var base_amplitude: float = 85.0
## Maximum climb or descent height delta per segment
@export var max_height_delta: float = 130.0
## Difficulty increase rate per 100 meters
@export var difficulty_growth: float = 0.15
## Frequency of flat transition segments (Hill climb style maintains naturally uneven continuous terrain)
@export var flat_segment_chance: float = 0.04

@export_group("Pickups Distribution")
@export var enable_pickups: bool = true
## Spacing between consecutive fuel canister spawns (in pixels, ~60 meters)
@export var fuel_interval_distance: float = 6000.0
## Probability of generating coins on a procedural segment
@export var coin_spawn_chance: float = 0.75
## Clearance distance above the top ground surface for coin center (px)
@export var coin_surface_clearance: float = 34.0
## Clearance distance above the top ground surface for fuel canister center (px)
@export var fuel_surface_clearance: float = 46.0

@export_group("Biome Profile")
## Active data-driven BiomeTerrainProfile resource (Normal Land, Heaven, or Hell)
@export var active_terrain_profile: Resource = null:
	set(val):
		active_terrain_profile = val

@export_group("Biome Profiles & Portals (Phase 2.3)")
## Endless-mode Normal -> Heaven -> Hell 300m cycle (portals + biome terrain).
## Leave ON for Endless. Set OFF for modes that must stay in a single biome (e.g. Survival).
@export var enable_biome_cycle: bool = true
@export var normal_terrain_profile: Resource = ModeArt.res("res://assets/terrain/profiles/normal_land_profile.tres")
@export var heaven_terrain_profile: Resource = ModeArt.res("res://assets/terrain/profiles/heaven_terrain_profile.tres")
@export var hell_terrain_profile: Resource = ModeArt.res("res://assets/terrain/profiles/hell_terrain_profile.tres")
@export var heaven_portal_scene: PackedScene = ModeArt.scene("res://scenes/environment/portals/HeavenPortal.tscn")
@export var hell_portal_scene: PackedScene = ModeArt.scene("res://scenes/environment/portals/HellPortal.tscn")
@export var return_portal_scene: PackedScene = ModeArt.scene("res://scenes/environment/portals/ReturnPortal.tscn")
@export var lava_river_hazard_scene: PackedScene = ModeArt.scene("res://scenes/environment/hazards/LavaRiverHazard.tscn")
@export var heaven_guardian_scene: PackedScene = ModeArt.scene("res://scenes/environment/HeavenGuardian.tscn")
@export var heaven_exit_guardian_scene: PackedScene = ModeArt.scene("res://scenes/environment/HeavenExitGuardian.tscn")
@export var heaven_exit_break_scene: PackedScene = ModeArt.scene("res://scenes/environment/HeavenExitBreak.tscn")
@export var hell_guardian_scene: PackedScene = ModeArt.scene("res://scenes/environment/HellGuardian.tscn")

const HEAVEN_RAMP_LENGTH: float = 1600.0
const HEAVEN_RAMP_EXIT_SLOPE: float = -0.78 # ~38.0 deg upward launch lip
const HEAVEN_LAUNCH_GAP: float = 350.0
const HEAVEN_LANDING_DROP: float = 960.0
const HEAVEN_EXIT_BREAK_GAP: float = 300.0
const HEAVEN_EXIT_FALL_DROP: float = 720.0
const LANDSLIDE_LENGTH: float = 2100.0
const LANDSLIDE_DROP: float = 920.0
const LANDSLIDE_HELL_GAP_END: float = 2500.0 # Hell terrain terrace starts at +25m past collapse lip (725m + 1000*k)
const HELL_EXIT_LAVA_WARN_DISTANCE: float = 5400.0 # ~54m before Return Portal (946m + 1000*k)
const HELL_EXIT_LAVA_WAVE_SPEED: float = 185.0
const HELL_EXIT_LAVA_WAVE_WIDTH: float = 1800.0
const HELL_EXIT_LAVA_WAVE_DEPTH: float = 680.0
const HELL_EXIT_LAVA_LEAD_BEHIND: float = 420.0
const HELL_EXIT_LAVA_PORTAL_STOP_OFFSET: float = 75.0

var active_portals: Array[Node2D] = []
var active_hazards: Array[Node2D] = []
var active_guardians: Array[Node2D] = []
var _spawned_heaven_ramp_cycles: Dictionary = {}
var _spawned_heaven_portal_cycles: Dictionary = {}
var _spawned_hell_portal_cycles: Dictionary = {}
var _spawned_return_portal_cycles: Dictionary = {}
var _spawned_landslide_cycles: Dictionary = {}
var _spawned_hell_exit_lava_cycles: Dictionary = {}
var _spawned_heaven_exit_cycles: Dictionary = {}
var _spawned_guardian_cycles: Dictionary = {}
var _pending_heaven_apron_cycles: Dictionary = {}
var _pending_normal_exit_apron_cycles: Dictionary = {}
var _pending_normal_return_apron_cycles: Dictionary = {}
var _pending_hell_apron_cycles: Dictionary = {}
var _hell_spawn_points: Dictionary = {}

const BranchingEncounterClass = preload("res://scripts/terrain/BranchingEncounter.gd")

@export_group("Branching Encounter Mode")
@export var enable_branching_encounters: bool = false

var progression_controller: BiomeProgressionController = null
var active_encounters: Array[Node2D] = []
var _spawned_encounter_indices: Dictionary = {} # enc_idx -> bool

var active_segments: Array[TerrainSegment] = []
var segment_pool: Array[TerrainSegment] = []
var next_attach_point: Vector2 = Vector2.ZERO
var current_slope: float = 0.0
var current_difficulty: float = 1.0
var segment_counter: int = 0
var distance_since_last_fuel: float = 0.0
var total_coins_spawned: int = 0
var total_fuel_spawned: int = 0
var rng := RandomNumberGenerator.new()

# Track all active pickups spawned across segments for clean recycling
var _spawned_pickups: Array[Node2D] = []
var _rear_wall_body: StaticBody2D = null
var _rear_wall_x: float = -INF

# --- Optional fixed track end (Survival destination). Off by default: other modes stay endless. ---
## World x of the finish line; negative = endless track.
var finish_world_x: float = -1.0
## Flat, level road before the finish line (px), reached through a smooth easing segment.
var finish_approach_length: float = 1800.0
## Flat road past the finish line (px); terrain generation stops after it.
var finish_runout_length: float = 3200.0
## The finish pad starts this far before the line (px) and gets no auto-decorations.
var finish_pad_lead: float = 700.0
## Minimum length of the easing segment that levels the hills out (px).
const FINISH_MIN_EASE_LENGTH: float = 600.0
var _finish_area_built: bool = false
var _finish_surface_y: float = 0.0
var _suppress_segment_decorations: bool = false

func _ready() -> void:
	rng.randomize()
	next_attach_point = initial_spawn_point
	
	if auto_find_target and not is_instance_valid(target):
		_find_target()
	
	# Hook into GameManager restart signal if available in scene tree
	_connect_game_manager_signals()
	
	# Pre-seed initial track with safe starting segment
	_ensure_rear_wall()
	_generate_initial_track()

func _ensure_rear_wall() -> void:
	if is_instance_valid(_rear_wall_body):
		return
	_rear_wall_body = StaticBody2D.new()
	_rear_wall_body.name = "RearBoundaryWall"
	_rear_wall_body.collision_layer = 1
	_rear_wall_body.collision_mask = 2
	var shape_node := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32.0, 8000.0)
	shape_node.shape = rect
	_rear_wall_body.add_child(shape_node)
	add_child(_rear_wall_body)
	_rear_wall_body.global_position = Vector2(initial_spawn_point.x - 16.0, 400.0)
	_rear_wall_x = -INF

func _advance_rear_wall_to_active_edge() -> void:
	if active_segments.is_empty():
		return
	_ensure_rear_wall()
	var left_edge := active_segments[0].global_position.x
	var target_x := left_edge - 16.0
	if target_x > _rear_wall_x:
		_rear_wall_x = target_x
		var surf_y := active_segments[0].global_position.y + active_segments[0].get_surface_y_at(0.0)
		_rear_wall_body.global_position = Vector2(_rear_wall_x, surf_y)

func _set_segment_active(seg: TerrainSegment, active: bool) -> void:
	seg.visible = active
	seg.set_process(active)
	seg.set_physics_process(active)
	if "collision_polygon" in seg and is_instance_valid(seg.collision_polygon):
		seg.collision_polygon.set_deferred("disabled", not active)
	_set_segment_fx_active(seg, active)

func _set_segment_fx_active(node: Node, active: bool) -> void:
	for child in node.get_children():
		if child is CPUParticles2D or child is GPUParticles2D:
			child.emitting = active
		elif child is AnimatedSprite2D:
			if active:
				child.play()
			else:
				child.pause()
		if child.get_child_count() > 0:
			_set_segment_fx_active(child, active)

func _connect_game_manager_signals() -> void:
	if not is_inside_tree() or not get_tree():
		return
	var gm := get_tree().root.find_child("GameManager", true, false)
	if is_instance_valid(gm) and gm.has_signal("run_restarted"):
		if not gm.run_restarted.is_connected(_on_game_manager_restarted):
			gm.run_restarted.connect(_on_game_manager_restarted)

func _on_game_manager_restarted() -> void:
	reset_generator(initial_spawn_point)

func _find_target() -> void:
	if not is_inside_tree() or not get_tree():
		return
	# Attempt to locate Vehicle in scene tree
	var vehicle_node = get_tree().get_first_node_in_group("vehicle")
	if is_instance_valid(vehicle_node) and vehicle_node is Node2D:
		target = vehicle_node
		return
	
	# Look for node named "Vehicle" under parent or siblings
	var parent_node := get_parent()
	if parent_node:
		var candidate = parent_node.find_child("Vehicle", true, false)
		if is_instance_valid(candidate) and candidate is Node2D:
			target = candidate
			return
		
		# Alternatively find Camera2D
		var cam = parent_node.find_child("FollowCamera", true, false)
		if is_instance_valid(cam) and cam is Node2D:
			target = cam
			return

func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		if auto_find_target:
			_find_target()
		return
	
	var target_x: float = target.global_position.x
	_update_generation(target_x, 1)
	_update_culling(target_x)

## Generates flat safety stretch followed by introductory gentle hills
func _generate_initial_track() -> void:
	clear_terrain()
	_finish_area_built = false
	next_attach_point = initial_spawn_point
	current_slope = 0.0
	distance_since_last_fuel = fuel_interval_distance * 0.4 # Pre-charge fuel countdown
	
	# Segment 0: Flat runway at spawn extending through vehicle starting position
	var runway_length: float = maxf(220.0, 70.0 - initial_spawn_point.x)
	var flat_seg := _create_segment(TerrainSegment.SegmentType.FLAT, runway_length, 0.0, 0.0, 0.0, 0.0, 0.0)
	_attach_segment(flat_seg, false)
	
	# Segment 1: Gentle introductory hill with starter coins
	var intro_seg := _create_segment(TerrainSegment.SegmentType.GENTLE_HILLS, 700.0, 0.0, -35.0, 85.0, 0.0, -0.05)
	_attach_segment(intro_seg, enable_pickups)
	
	# Segment 2: Rolling starter wave with first fuel pickup
	var wave_seg := _create_segment(TerrainSegment.SegmentType.ROLLING_WAVES, 750.0, 0.0, 35.0, 95.0, -0.05, 0.0)
	_attach_segment(wave_seg, enable_pickups)

func _update_generation(target_x: float, max_per_frame: int = -1) -> void:
	var built_this_call := 0
	# Keep generating until the end of the track is far enough ahead of the target
	while next_attach_point.x < target_x + generate_ahead_distance:
		if max_per_frame > 0 and built_this_call >= max_per_frame and next_attach_point.x >= target_x + 1200.0:
			break
		built_this_call += 1
		if finish_world_x >= 0.0:
			if _finish_area_built:
				break # Fixed-length track: nothing is generated past the finish runout.
			var approach_start: float = finish_world_x - finish_approach_length
			if next_attach_point.x >= approach_start - FINISH_MIN_EASE_LENGTH - default_segment_length * 1.25:
				_build_finish_area()
				continue

		if _is_branching_mode_enabled():
			var safe_next_x := maxf(0.0, next_attach_point.x)
			var next_enc_idx: int = int(floor(safe_next_x / 100000.0))
			var gate_x: float = float(next_enc_idx) * 100000.0 + 50000.0 # 500m + (n * 1000m)
			var approach_start_x: float = gate_x - 2000.0

			if not _spawned_encounter_indices.has(next_enc_idx) and next_attach_point.x >= (approach_start_x - default_segment_length):
				# Smooth bridge to approach ramp start if needed
				if next_attach_point.x < approach_start_x:
					var bridge_len := approach_start_x - next_attach_point.x
					var bridge := _create_segment(TerrainSegment.SegmentType.FLAT, bridge_len, 0.0, 420.0 - next_attach_point.y, 0.0, current_slope, 0.0)
					_attach_segment(bridge, enable_pickups)

				# Spawn the branching encounter
				_spawned_encounter_indices[next_enc_idx] = true
				var encounter = BranchingEncounterClass.new()
				encounter.encounter_index = next_enc_idx
				encounter.gate_distance_m = 500.0 + (float(next_enc_idx) * 1000.0)
				if progression_controller:
					encounter.bind_progression_controller(progression_controller)
				add_child(encounter)
				active_encounters.append(encounter)

				# Next attach point resumes at merge point (1,000m)
				next_attach_point = Vector2(gate_x + 50000.0, 420.0)
				current_slope = 0.0
				continue

		if _is_recurring_900m_mode():
			_update_recurring_900m_generation()
			continue

		var seg := _generate_next_procedural_segment()
		_attach_segment(seg, enable_pickups)

func _is_recurring_900m_mode() -> bool:
	if not enable_biome_cycle:
		return false
	if _is_branching_mode_enabled():
		return false
	if is_instance_valid(progression_controller) and progression_controller.schedule:
		return progression_controller.schedule.schedule_mode == WorldCycleSchedule.ScheduleMode.RECURRING_900M
	return true

func get_biome_type_for_world_x(world_x: float) -> int:
	if not enable_biome_cycle:
		return 0 # Single-biome mode: always Normal Land
	return WorldCycleSchedule.get_biome_for_endless_distance(maxf(0.0, world_x) / 100.0)

func get_distance_to_next_biome_boundary(world_x: float) -> float:
	if not enable_biome_cycle:
		return 1.0e12 # No biome boundaries in single-biome mode
	var safe_x := maxf(0.0, world_x)
	if safe_x < 30000.0:
		return 30000.0 - safe_x
	var u: float = fposmod(safe_x - 30000.0, 100000.0)
	if u < 30000.0:
		return 30000.0 - u
	elif u < 40000.0:
		return 40000.0 - u
	elif u < 70000.0:
		return 70000.0 - u
	else:
		return 100000.0 - u

func get_profile_for_world_x(world_x: float) -> Resource:
	var b_type := get_biome_type_for_world_x(world_x)
	match b_type:
		1:
			return heaven_terrain_profile
		2:
			return hell_terrain_profile
		_:
			return normal_terrain_profile

func cull_outgoing_decorations(active_biome: int) -> void:
	for seg in active_segments:
		if is_instance_valid(seg) and seg is TerrainSegment:
			if seg.biome_type != active_biome:
				seg.set_decorations_visible(false)

func _spawn_heaven_ramp_and_portal(heaven_cycle_idx: int) -> void:
	_spawned_heaven_ramp_cycles[heaven_cycle_idx] = true
	var ramp_end_h: float = 0.5 * HEAVEN_RAMP_LENGTH * (current_slope + HEAVEN_RAMP_EXIT_SLOPE)
	spawn_transition_ramp(
		TerrainSegment.SegmentType.RAMP_NORMAL_TO_HEAVEN,
		HEAVEN_RAMP_LENGTH,
		ramp_end_h,
		0.0,
		HEAVEN_RAMP_EXIT_SLOPE,
		normal_terrain_profile
	)
	var lip_point := next_attach_point

	if not _spawned_heaven_portal_cycles.has(heaven_cycle_idx):
		_spawned_heaven_portal_cycles[heaven_cycle_idx] = true
		if heaven_portal_scene:
			var heaven_portal: HeavenPortal = heaven_portal_scene.instantiate() as HeavenPortal
			heaven_portal.cycle_index = heaven_cycle_idx
			heaven_portal.portal_distance_m = float(heaven_cycle_idx) * 1000.0 + 300.0
			heaven_portal.global_position = lip_point
			heaven_portal.traversed.connect(func(_p, c_idx): _on_portal_traversed(_p, c_idx, "heaven"))
			add_child(heaven_portal)
			active_portals.append(heaven_portal)

	# Advance attach point across the sky launch gap to the lowered Heaven landing viaduct
	next_attach_point = Vector2(lip_point.x + HEAVEN_LAUNCH_GAP, lip_point.y + HEAVEN_LANDING_DROP)
	current_slope = 0.0
	_pending_heaven_apron_cycles[heaven_cycle_idx] = true
	spawn_edge_guardian(next_attach_point, heaven_cycle_idx, "heaven")

## Spawns an edge guardian barrier + seamless safety apron behind biome launch gaps (per cycle).
func spawn_edge_guardian(pos: Vector2, cycle_idx: int, guardian_type: String = "heaven") -> void:
	var guard_key := "%s_%d" % [guardian_type, cycle_idx]
	if _spawned_guardian_cycles.has(guard_key):
		return
	_spawned_guardian_cycles[guard_key] = true

	var guardian: Node2D = null
	if guardian_type == "heaven" and heaven_guardian_scene:
		guardian = heaven_guardian_scene.instantiate() as Node2D
	elif guardian_type == "heaven_exit" and heaven_exit_guardian_scene:
		guardian = heaven_exit_guardian_scene.instantiate() as Node2D
	elif guardian_type == "hell" and hell_guardian_scene:
		guardian = hell_guardian_scene.instantiate() as Node2D
	if not is_instance_valid(guardian):
		return
	guardian.name = "%sGuardian_%d" % [guardian_type.capitalize().replace(" ", ""), cycle_idx]
	if "cycle_index" in guardian:
		guardian.cycle_index = cycle_idx
	guardian.global_position = pos
	add_child(guardian)
	active_guardians.append(guardian)

	# Short flat safety apron immediately behind the barrier (for Hell, stay past the 72100 landslide drop)
	var saved_attach := next_attach_point
	var saved_slope := current_slope
	var apron_len := 380.0 if guardian_type == "hell" else 700.0
	next_attach_point = Vector2(pos.x - apron_len, pos.y)
	current_slope = 0.0
	var safety_apron := _create_segment(TerrainSegment.SegmentType.FLAT, apron_len, 0.0, 0.0, 0.0, 0.0, 0.0)
	if is_instance_valid(safety_apron):
		if guardian_type == "hell":
			safety_apron.biome_type = 2
			safety_apron.terrain_profile = hell_terrain_profile
			safety_apron.is_floating_platform = false
		elif guardian_type == "heaven_exit":
			safety_apron.biome_type = 0
			safety_apron.terrain_profile = normal_terrain_profile
			safety_apron.is_floating_platform = false
		else:
			safety_apron.biome_type = 1
			safety_apron.terrain_profile = heaven_terrain_profile
			safety_apron.is_floating_platform = true
			safety_apron.platform_thickness = 120.0
		safety_apron.is_foreboding_runway = false
		safety_apron.add_decorations = false
		safety_apron.rebuild_segment()
		if safety_apron.get_parent() != null:
			safety_apron.get_parent().remove_child(safety_apron)
		safety_apron.position = Vector2(-apron_len, 0.0) - safety_apron.get_entry_point()
		guardian.add_child(safety_apron)
		if (guardian_type == "hell" or guardian_type == "heaven_exit") and safety_apron.has_method("align_bottom_to_global_depth"):
			safety_apron.align_bottom_to_global_depth(3500.0)
	next_attach_point = saved_attach
	current_slope = saved_slope

func _spawn_normal_runway_step(target_x: float, foreboding: bool = false) -> void:
	var dist_to_target: float = target_x - next_attach_point.x
	if dist_to_target <= default_segment_length * 1.45:
		var target_y: float = 420.0 if foreboding else 400.0
		var runway := _create_segment(
			TerrainSegment.SegmentType.FLAT,
			dist_to_target,
			0.0,
			clampf(target_y - next_attach_point.y, -45.0, 45.0),
			0.0,
			current_slope,
			0.06 if foreboding else 0.0
		)
		runway.is_foreboding_runway = foreboding
		if foreboding:
			runway.rebuild_segment()
		_attach_segment(runway, enable_pickups)
	elif dist_to_target <= default_segment_length * 3.1:
		var half_len := clampf(dist_to_target * 0.5, 240.0, 1100.0)
		var mid_runway := _create_segment(
			TerrainSegment.SegmentType.FLAT,
			half_len,
			0.0,
			clampf(400.0 - next_attach_point.y, -35.0, 35.0),
			0.0,
			current_slope,
			0.0
		)
		mid_runway.is_foreboding_runway = foreboding
		if foreboding:
			mid_runway.rebuild_segment()
		_attach_segment(mid_runway, enable_pickups)
	else:
		# Cap step length so remaining distance never drops below 240px (TerrainSegment's 200px minimum)
		var max_safe_len := dist_to_target - 260.0
		var custom_len := -1.0 if max_safe_len >= default_segment_length * 1.3 else clampf(max_safe_len, 240.0, default_segment_length)
		var seg := _generate_next_procedural_segment(custom_len, normal_terrain_profile)
		seg.is_foreboding_runway = foreboding
		if foreboding:
			seg.amplitude = minf(seg.amplitude, 45.0)
			seg.rebuild_segment()
		_attach_segment(seg, enable_pickups)

func _spawn_heaven_exit_break(cycle_idx: int, heaven_exit_x: float) -> void:
	_spawned_heaven_exit_cycles[cycle_idx] = true
	var lip_point := next_attach_point
	if heaven_exit_break_scene:
		var exit_break: Node2D = heaven_exit_break_scene.instantiate() as Node2D
		exit_break.name = "HeavenExitBreak_%d" % cycle_idx
		if "cycle_index" in exit_break:
			exit_break.cycle_index = cycle_idx
		if "break_gap_px" in exit_break:
			exit_break.break_gap_px = HEAVEN_EXIT_BREAK_GAP
		if "drop_height_px" in exit_break:
			exit_break.drop_height_px = HEAVEN_EXIT_FALL_DROP
		exit_break.global_position = lip_point
		if exit_break.has_signal("approach_entered"):
			exit_break.approach_entered.connect(func(lp: Vector2, ci: int): heaven_exit_approach_entered.emit(lp, ci))
		if exit_break.has_signal("break_triggered"):
			exit_break.break_triggered.connect(func(lp: Vector2, ci: int, dh: float): heaven_exit_break_entered.emit(lp, ci, dh))
		add_child(exit_break)
		active_hazards.append(exit_break)

	# Break void + drop down to Normal Land below, mirroring HEAVEN_LAUNCH_GAP / HEAVEN_LANDING_DROP
	next_attach_point = Vector2(heaven_exit_x + HEAVEN_EXIT_BREAK_GAP, lip_point.y + HEAVEN_EXIT_FALL_DROP)
	current_slope = 0.0
	_pending_normal_exit_apron_cycles[cycle_idx] = true
	spawn_edge_guardian(next_attach_point, cycle_idx, "heaven_exit")

func _spawn_landslide_and_lava(cycle_idx: int, landslide_start_x: float) -> void:
	_spawned_landslide_cycles[cycle_idx] = true
	var lip_point := next_attach_point
	spawn_transition_ramp(
		TerrainSegment.SegmentType.LANDSLIDE_COLLAPSE,
		LANDSLIDE_LENGTH,
		LANDSLIDE_DROP,
		0.0,
		0.58,
		normal_terrain_profile
	)

	# Physical collapse lip trigger right at 700m + 1000*k aligned identically with landslide_triggered
	var lip_trigger := Area2D.new()
	lip_trigger.name = "LandslideCollapseTrigger_%d" % cycle_idx
	lip_trigger.collision_layer = 0
	lip_trigger.collision_mask = 2
	lip_trigger.monitoring = true
	lip_trigger.monitorable = false
	lip_trigger.global_position = Vector2(lip_point.x, lip_point.y - 120.0)
	var trig_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(150.0, 620.0)
	trig_shape.shape = rect
	lip_trigger.add_child(trig_shape)
	lip_trigger.body_entered.connect(func(body: Node):
		if _is_vehicle_node(body) and not bool(lip_trigger.get_meta("triggered", false)):
			lip_trigger.set_meta("triggered", true)
			landslide_collapse_entered.emit(lip_point, cycle_idx)
	)
	add_child(lip_trigger)
	active_hazards.append(lip_trigger)

	# Bubbling foreground LavaRiverHazard sitting at the bottom of the landslide basin
	var lava: LavaRiverHazardClass = null
	if lava_river_hazard_scene:
		lava = lava_river_hazard_scene.instantiate() as LavaRiverHazardClass
	else:
		lava = LavaRiverHazardClass.new()
	lava.global_position = Vector2(lip_point.x + 1960.0, lip_point.y + 810.0)
	add_child(lava)
	lava.configure(1120.0, 460.0, cycle_idx)
	lava.vehicle_entered_lava.connect(func(haz: LavaRiverHazardClass, veh: Node):
		lava_river_entered.emit(haz, veh, cycle_idx)
	)
	active_hazards.append(lava)

	# Advance past chasm onto safe volcanic Hell landing terrace (725m + 1000*k)
	var hell_terrace_x: float = landslide_start_x + LANDSLIDE_HELL_GAP_END
	next_attach_point = Vector2(hell_terrace_x, 420.0)
	current_slope = 0.0
	_pending_hell_apron_cycles[cycle_idx] = true
	spawn_edge_guardian(next_attach_point, cycle_idx, "hell")
	_hell_spawn_points[cycle_idx] = Vector2(hell_terrace_x + 250.0, 420.0)

func _spawn_hell_exit_lava_trigger(cycle_idx: int, warn_x: float, hell_return_x: float) -> void:
	_spawned_hell_exit_lava_cycles[cycle_idx] = true
	var surface_y: float = get_surface_y_at_world_x(warn_x)
	if is_nan(surface_y):
		surface_y = 420.0

	var warn_trigger := Area2D.new()
	warn_trigger.name = "HellExitLavaTrigger_%d" % cycle_idx
	warn_trigger.collision_layer = 0
	warn_trigger.collision_mask = 2
	warn_trigger.monitoring = true
	warn_trigger.monitorable = false
	warn_trigger.global_position = Vector2(warn_x, surface_y - 240.0)
	var trig_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(180.0, 900.0)
	trig_shape.shape = rect
	warn_trigger.add_child(trig_shape)
	warn_trigger.body_entered.connect(func(body: Node):
		if _is_vehicle_node(body) and not bool(warn_trigger.get_meta("triggered", false)):
			warn_trigger.set_meta("triggered", true)
			call_deferred("_spawn_hell_exit_lava_wave", cycle_idx, warn_x, hell_return_x)
	)
	add_child(warn_trigger)
	active_hazards.append(warn_trigger)

func _spawn_hell_exit_lava_wave(cycle_idx: int, warn_x: float, hell_return_x: float) -> void:
	if not is_inside_tree() or not _spawned_hell_exit_lava_cycles.has(cycle_idx):
		return
	var wave_node: Node = lava_river_hazard_scene.instantiate() if lava_river_hazard_scene else HellExitLavaWaveClass.new()
	if not (wave_node is HellExitLavaWaveClass):
		wave_node.set_script(HellExitLavaWaveClass)
	var wave: HellExitLavaWaveClass = wave_node as HellExitLavaWaveClass
	wave.name = "HellExitLavaWave_%d" % cycle_idx

	var half_w: float = HELL_EXIT_LAVA_WAVE_WIDTH * 0.5
	var surface_y: float = get_surface_y_at_world_x(warn_x - HELL_EXIT_LAVA_LEAD_BEHIND)
	if is_nan(surface_y):
		surface_y = 420.0
	wave.global_position = Vector2(warn_x - half_w - HELL_EXIT_LAVA_LEAD_BEHIND, surface_y)

	add_child(wave)
	wave.configure_chase_wave(
		HELL_EXIT_LAVA_WAVE_WIDTH,
		HELL_EXIT_LAVA_WAVE_DEPTH,
		cycle_idx,
		hell_return_x - HELL_EXIT_LAVA_PORTAL_STOP_OFFSET,
		HELL_EXIT_LAVA_WAVE_SPEED,
		self,
		hell_return_x
	)
	wave.vehicle_entered_lava.connect(func(haz: LavaRiverHazardClass, veh: Node):
		lethal_lava_entered.emit(haz, veh, cycle_idx)
	)
	wave.wave_stopped_at_portal.connect(func(haz: HellExitLavaWaveClass, ci: int):
		hell_exit_lava_stopped.emit(haz, ci)
	)
	active_hazards.append(wave)
	wave.start_advancing()
	hell_exit_lava_started.emit(wave, cycle_idx)

func _is_vehicle_node(body: Node) -> bool:
	if not body:
		return false
	if body is RigidBody2D and (body.name == "Vehicle" or body.is_in_group("vehicle") or body.get("current_nitro") != null):
		return true
	var p := body.get_parent()
	return p != null and (p.name == "Vehicle" or p.is_in_group("vehicle"))

func _is_foreboding_normal_x(_world_x: float) -> bool:
	return false

## Returns a safe grounded Hell spawn position right past the lava basin for reset_vehicle().
func get_hell_entry_spawn_point(cycle_idx: int) -> Vector2:
	var landslide_start_x: float = 70000.0 + float(cycle_idx) * 100000.0
	var spawn_x: float = landslide_start_x + LANDSLIDE_HELL_GAP_END + 250.0
	if next_attach_point.x < spawn_x + 400.0:
		_update_generation(spawn_x + 600.0)
	var surf_y: float = get_surface_y_at_world_x(spawn_x)
	if is_nan(surf_y):
		surf_y = 420.0
	return Vector2(spawn_x, surf_y - 38.0)

func _update_recurring_900m_generation() -> void:
	var safe_x: float = maxf(0.0, next_attach_point.x)

	# Opening Normal Land [0m, 300m) leading to Heaven launch ramp #0 at 300m
	if safe_x < 30000.0 and not _spawned_heaven_ramp_cycles.has(0):
		var ramp_start_0: float = 30000.0 - HEAVEN_RAMP_LENGTH
		if safe_x < ramp_start_0:
			_spawn_normal_runway_step(ramp_start_0, false)
		else:
			_spawn_heaven_ramp_and_portal(0)
		return

	var shifted: float = maxf(0.0, safe_x - 30000.0)
	var cycle_idx: int = int(floor(shifted / 100000.0))
	var loop_base_x: float = 30000.0 + float(cycle_idx) * 100000.0
	var heaven_exit_x: float = loop_base_x + 30000.0     # 600m + 1000*k
	var landslide_start_x: float = loop_base_x + 40000.0 # 700m + 1000*k
	var hell_return_x: float = loop_base_x + 70000.0     # 1000m + 1000*k
	var next_heaven_x: float = loop_base_x + 100000.0    # 1300m + 1000*k

	# 1. Heaven Section [300m..600m) + 1000*k
	if safe_x < heaven_exit_x:
		var dist_to_normal: float = heaven_exit_x - safe_x
		if _pending_heaven_apron_cycles.has(cycle_idx):
			_pending_heaven_apron_cycles.erase(cycle_idx)
			var apron_len := minf(1350.0, dist_to_normal)
			var prev_prof := active_terrain_profile
			active_terrain_profile = heaven_terrain_profile
			var apron_seg := _create_segment(TerrainSegment.SegmentType.FLAT, apron_len, 0.0, -35.0, 0.0, 0.0, 0.0)
			_attach_segment(apron_seg, enable_pickups)
			active_terrain_profile = prev_prof
			return
		if dist_to_normal < default_segment_length * 1.35:
			var seg := _generate_next_procedural_segment(dist_to_normal, heaven_terrain_profile)
			_attach_segment(seg, enable_pickups)
		else:
			var seg := _generate_next_procedural_segment(-1.0, heaven_terrain_profile)
			_attach_segment(seg, enable_pickups)
		return

	# 1b. Heaven Exit Collapse Gap (angel breaks the marble road at 600m + 1000*k)
	if safe_x >= heaven_exit_x and not _spawned_heaven_exit_cycles.has(cycle_idx):
		_spawn_heaven_exit_break(cycle_idx, heaven_exit_x)
		return

	# 2. Short Normal Runway [603m..700m) + 1000*k (NO HellPortal archway trigger!)
	if safe_x < landslide_start_x and not _spawned_landslide_cycles.has(cycle_idx):
		if _pending_normal_exit_apron_cycles.has(cycle_idx):
			_pending_normal_exit_apron_cycles.erase(cycle_idx)
			var apron_len := minf(1500.0, landslide_start_x - safe_x)
			if apron_len >= 220.0:
				var prev_prof := active_terrain_profile
				active_terrain_profile = normal_terrain_profile
				var apron_seg := _create_segment(TerrainSegment.SegmentType.FLAT, apron_len, 0.0, 0.0, 0.0, 0.0, 0.0)
				_attach_segment(apron_seg, enable_pickups)
				active_terrain_profile = prev_prof
				return
		_spawn_normal_runway_step(landslide_start_x, false)
		return

	# 3. Landslide Collapse + LavaRiverHazard at 700m + 1000*k
	if safe_x >= landslide_start_x and not _spawned_landslide_cycles.has(cycle_idx):
		_spawn_landslide_and_lava(cycle_idx, landslide_start_x)
		return

	# 4. Hell Playable Section [725m..1000m) + 1000*k
	if safe_x < hell_return_x:
		var dist_to_return: float = hell_return_x - safe_x
		if _pending_hell_apron_cycles.has(cycle_idx):
			_pending_hell_apron_cycles.erase(cycle_idx)
			var apron_len := minf(950.0, dist_to_return)
			var prev_prof := active_terrain_profile
			active_terrain_profile = hell_terrain_profile
			var apron_seg := _create_segment(TerrainSegment.SegmentType.FLAT, apron_len, 0.0, 0.0, 0.0, 0.0, 0.0)
			_attach_segment(apron_seg, enable_pickups)
			active_terrain_profile = prev_prof
		elif dist_to_return < default_segment_length * 1.35:
			var seg := _generate_next_procedural_segment(dist_to_return, hell_terrain_profile)
			_attach_segment(seg, enable_pickups)
		else:
			var seg := _generate_next_procedural_segment(-1.0, hell_terrain_profile)
			_attach_segment(seg, enable_pickups)
		var lava_warn_x: float = hell_return_x - HELL_EXIT_LAVA_WARN_DISTANCE
		if not _spawned_hell_exit_lava_cycles.has(cycle_idx) and next_attach_point.x >= lava_warn_x:
			_spawn_hell_exit_lava_trigger(cycle_idx, lava_warn_x, hell_return_x)
		return

	# 5. Return Portal at 1000m + 1000*k (Hell -> Normal Land)
	if not _spawned_return_portal_cycles.has(cycle_idx):
		_spawned_return_portal_cycles[cycle_idx] = true
		if return_portal_scene:
			var ret_portal: ReturnPortal = return_portal_scene.instantiate() as ReturnPortal
			ret_portal.cycle_index = cycle_idx
			ret_portal.portal_distance_m = float(cycle_idx) * 1000.0 + 1000.0
			ret_portal.global_position = Vector2(hell_return_x, next_attach_point.y)
			ret_portal.traversed.connect(func(_p, c_idx): _on_portal_traversed(_p, c_idx, "return"))
			add_child(ret_portal)
			active_portals.append(ret_portal)
		_pending_normal_return_apron_cycles[cycle_idx] = true

	# 6. Post-Hell Normal Return Runway [1000m..1300m) + 1000*k -> Next Heaven Ramp
	var next_heaven_cycle: int = cycle_idx + 1
	var next_ramp_start: float = next_heaven_x - HEAVEN_RAMP_LENGTH
	if safe_x < next_ramp_start and not _spawned_heaven_ramp_cycles.has(next_heaven_cycle):
		if _pending_normal_return_apron_cycles.has(cycle_idx):
			_pending_normal_return_apron_cycles.erase(cycle_idx)
			var apron_len := minf(850.0, next_ramp_start - safe_x)
			if apron_len >= 220.0:
				var prev_prof := active_terrain_profile
				active_terrain_profile = normal_terrain_profile
				var apron_seg := _create_segment(TerrainSegment.SegmentType.FLAT, apron_len, 0.0, 0.0, 0.0, current_slope, 0.0)
				_attach_segment(apron_seg, enable_pickups)
				active_terrain_profile = prev_prof
				return
		_spawn_normal_runway_step(next_ramp_start, false)
	elif not _spawned_heaven_ramp_cycles.has(next_heaven_cycle):
		_spawn_heaven_ramp_and_portal(next_heaven_cycle)

func _on_portal_traversed(_portal: Node2D, cycle_idx: int, portal_type: String) -> void:
	if portal_type == "heaven":
		if is_instance_valid(progression_controller):
			progression_controller.enter_portal(float(cycle_idx) * 1000.0 + 300.0)
	elif portal_type == "hell":
		cull_outgoing_decorations(2)
		if is_instance_valid(progression_controller):
			progression_controller.enter_portal(float(cycle_idx) * 1000.0 + 700.0)
	elif portal_type == "return":
		cull_outgoing_decorations(0)
		if is_instance_valid(progression_controller):
			progression_controller.enter_portal(float(cycle_idx) * 1000.0 + 1000.0)

func _update_culling(target_x: float) -> void:
	var cull_threshold := target_x - despawn_behind_distance
	while not active_segments.is_empty():
		var first_seg := active_segments[0]
		var exit_global_x := first_seg.global_position.x + first_seg.segment_length
		if exit_global_x < cull_threshold:
			active_segments.remove_at(0)
			segment_despawned.emit(first_seg)
			
			# Recycle pickups attached to this segment
			_cull_pickups_for_segment(first_seg)
			
			# Pool segment instead of freeing to avoid GC spikes; disable collision, processing, and FX
			_set_segment_active(first_seg, false)
			segment_pool.append(first_seg)
			_advance_rear_wall_to_active_edge()
		else:
			break

	# Always reconcile encounter nodes. If the controller switches back to the
	# fixed world cycle while an encounter is still alive, remove that obsolete
	# branch instead of leaving it attached forever.
	var branching_enabled := _is_branching_mode_enabled()
	var remaining_enc: Array[Node2D] = []
	for enc in active_encounters:
		if not is_instance_valid(enc):
			continue
		if not branching_enabled:
			enc.queue_free()
			continue
		var gate_dist = enc.get("gate_distance_m")
		var realm_len = enc.get("realm_total_length")
		var exit_x: float = 0.0
		if gate_dist != null and realm_len != null:
			exit_x = (float(gate_dist) * 100.0) + float(realm_len)
		else:
			exit_x = enc.global_position.x
		if exit_x < cull_threshold:
			enc.queue_free()
		else:
			remaining_enc.append(enc)
	active_encounters = remaining_enc

	# Cull portals behind their own, more generous despawn threshold
	var portal_cull_threshold := target_x - portal_despawn_behind_distance
	var remaining_portals: Array[Node2D] = []
	for portal in active_portals:
		if not is_instance_valid(portal):
			continue
		if portal.global_position.x < portal_cull_threshold:
			portal.queue_free()
		else:
			remaining_portals.append(portal)
	active_portals = remaining_portals

	var remaining_hazards: Array[Node2D] = []
	for hazard in active_hazards:
		if not is_instance_valid(hazard):
			continue
		if hazard.global_position.x < portal_cull_threshold:
			hazard.queue_free()
		else:
			remaining_hazards.append(hazard)
	active_hazards = remaining_hazards

	var remaining_guardians: Array[Node2D] = []
	for guard in active_guardians:
		if not is_instance_valid(guard):
			continue
		if guard.global_position.x < portal_cull_threshold:
			guard.queue_free()
		else:
			remaining_guardians.append(guard)
	active_guardians = remaining_guardians

func _cull_pickups_for_segment(seg: TerrainSegment) -> void:
	var remaining: Array[Node2D] = []
	for p in _spawned_pickups:
		if is_instance_valid(p):
			if p.get_parent() == seg or seg.is_ancestor_of(p):
				p.queue_free()
			else:
				remaining.append(p)
	_spawned_pickups = remaining

func _generate_next_procedural_segment(custom_length: float = -1.0, profile_override: Resource = null, forced_end_slope: float = NAN) -> TerrainSegment:
	segment_counter += 1
	var progress_m := maxf(0.0, (next_attach_point.x - initial_spawn_point.x) / 100.0)
	current_difficulty = 1.0 + (progress_m / 250.0) * difficulty_growth
	current_difficulty = clampf(current_difficulty, 1.0, 3.0)
	
	var dist_to_boundary := get_distance_to_next_biome_boundary(next_attach_point.x)
	if profile_override != null:
		active_terrain_profile = profile_override
	else:
		active_terrain_profile = get_profile_for_world_x(next_attach_point.x)

	var b_type := get_biome_type_for_world_x(next_attach_point.x)
	var is_heaven := (b_type == 1) or (active_terrain_profile != null and str(active_terrain_profile.get("profile_name")).begins_with("Heaven"))

	var seg_type := _select_segment_type(current_difficulty, is_heaven)
	var seg_length := default_segment_length * rng.randf_range(0.9, 1.25)
	if custom_length > 0.0:
		seg_length = custom_length
	elif is_heaven:
		# Long, elegant viaduct spans for graceful continuity
		seg_length = clampf(seg_length, 900.0, 1300.0)

	# Strictly clamp segment length so it never crosses a biome boundary
	if seg_length >= dist_to_boundary or dist_to_boundary < default_segment_length * 1.35:
		seg_length = dist_to_boundary

	var amp: float = 0.0
	var height_change: float = 0.0
	var start_slope: float = current_slope
	var target_slope: float = 0.0

	if is_heaven:
		# Heaven Elevated Viaduct: gentle, smooth continuous undulations (no deep V-shaped dips, no abrupt climbs)
		start_slope = clampf(start_slope, -0.06, 0.06)
		if seg_type == TerrainSegment.SegmentType.FLAT:
			seg_length = minf(rng.randf_range(700.0, 1000.0), dist_to_boundary) if custom_length <= 0.0 else seg_length
			amp = 0.0
			height_change = 0.0
			target_slope = 0.0
		else:
			amp = 26.0 * rng.randf_range(0.9, 1.1)
			var heaven_baseline_y := 350.0
			var heaven_center_bias := (heaven_baseline_y - next_attach_point.y) * 0.20
			height_change = rng.randf_range(-25.0, 25.0) * 0.6 + heaven_center_bias
			height_change = clampf(height_change, -32.0, 32.0)
			
			var predicted_end_y := next_attach_point.y + height_change
			if predicted_end_y < 260.0:
				height_change = absf(height_change) + 10.0
			elif predicted_end_y > 440.0:
				height_change = -absf(height_change) - 10.0
			
			target_slope = clampf((height_change / seg_length) * 0.70, -0.06, 0.06)
	elif seg_type == TerrainSegment.SegmentType.FLAT:
		# Relatively short flat section for momentum transition
		seg_length = minf(rng.randf_range(300.0, 480.0), dist_to_boundary) if custom_length <= 0.0 else seg_length
		amp = 0.0
		height_change = 0.0
		target_slope = 0.0
	else:
		amp = base_amplitude * clampf(current_difficulty, 1.0, 2.0) * rng.randf_range(0.9, 1.15)
		# The last Hell piece before the Return Portal takes whatever length is left. Shrink its hill
		# with its length, or a full-size hill is squeezed into a near-vertical wall.
		var short_scale := 1.0
		if custom_length > 0.0 and b_type == 2:
			short_scale = clampf(seg_length / default_segment_length, 0.0, 1.0)
		amp *= short_scale
		# Height delta with spring bias towards comfortable baseline y = 380
		height_change = rng.randf_range(-max_height_delta, max_height_delta)
		var center_bias := (380.0 - next_attach_point.y) * 0.35
		height_change = clampf(height_change + center_bias, -max_height_delta, max_height_delta)
		
		# Safety clamp bounds
		var predicted_end_y := next_attach_point.y + height_change
		if predicted_end_y < 180.0:
			height_change = absf(height_change) + 20.0
		elif predicted_end_y > 500.0:
			height_change = -absf(height_change) - 20.0
		height_change *= short_scale
		
		# Target slope naturally aligns with height change, bounded for smooth drivability (-0.20 to +0.20)
		target_slope = clampf((height_change / seg_length) * 0.85, -0.20, 0.20)
		target_slope += rng.randf_range(-0.03, 0.03)
		target_slope = clampf(target_slope, -0.20, 0.20)
	
	if not is_nan(forced_end_slope):
		target_slope = forced_end_slope

	return _create_segment(seg_type, seg_length, 0.0, height_change, amp, start_slope, target_slope)

func _select_segment_type(_diff: float, is_heaven: bool = false) -> TerrainSegment.SegmentType:
	if is_heaven:
		# Classical Heaven viaduct only uses gentle harmonic waves and causeways (never motocross pits or washboard bumps)
		var h_roll := rng.randf()
		if h_roll < 0.50:
			return TerrainSegment.SegmentType.GENTLE_HILLS
		elif h_roll < 0.80:
			return TerrainSegment.SegmentType.ROLLING_WAVES
		else:
			return TerrainSegment.SegmentType.FLAT
	var roll := rng.randf()
	if roll < flat_segment_chance:
		return TerrainSegment.SegmentType.FLAT

	var remaining_roll := (roll - flat_segment_chance) / maxf(0.001, 1.0 - flat_segment_chance)
	if remaining_roll < 0.55:
		# 55% Continuous rolling terrain (smooth waves and gentle undulating hills)
		if rng.randf() < 0.50:
			return TerrainSegment.SegmentType.GENTLE_HILLS
		else:
			return TerrainSegment.SegmentType.ROLLING_WAVES
	elif remaining_roll < 0.80:
		# 25% Moderate hills and natural valleys
		if rng.randf() < 0.50:
			return TerrainSegment.SegmentType.VALLEY_DIP
		else:
			return TerrainSegment.SegmentType.STEEP_CLIMB
	elif remaining_roll < 0.92:
		# 12% Bumpy washboard and double crests
		if rng.randf() < 0.50:
			return TerrainSegment.SegmentType.BUMPY_WASHBOARD
		else:
			return TerrainSegment.SegmentType.DOUBLE_CREST
	else:
		# 8% Dynamic crest jumps and plateau drops
		if rng.randf() < 0.60:
			return TerrainSegment.SegmentType.JUMP_RAMP
		else:
			return TerrainSegment.SegmentType.PLATEAU_DROP

func _resolve_hell_exit_seam_x(seg_biome_type: int, start_wx: float, end_wx: float) -> float:
	if not enable_biome_cycle or end_wx < 99500.0:
		return -1.0
	var mid_cycle: float = roundf(0.5 * (start_wx + end_wx) / 100000.0)
	if mid_cycle < 1.0:
		return -1.0
	var seam_x: float = mid_cycle * 100000.0
	if seg_biome_type == 2 and end_wx >= seam_x - 380.0 and start_wx <= seam_x + 1.0:
		return seam_x
	if seg_biome_type == 0 and start_wx >= seam_x - 1.0 and start_wx <= seam_x + 440.0:
		return seam_x
	return -1.0

func _create_segment(
	type: TerrainSegment.SegmentType,
	length_val: float,
	start_h: float,
	end_h: float,
	amp: float,
	start_s: float = 0.0,
	end_s: float = 0.0
) -> TerrainSegment:
	var seg: TerrainSegment
	
	# Recycle from pool if available
	if not segment_pool.is_empty():
		seg = segment_pool.pop_back()
		_set_segment_active(seg, true)
		seg.set_decorations_visible(true) # cull_outgoing_decorations() may have hidden them
	elif terrain_segment_scene:
		seg = terrain_segment_scene.instantiate() as TerrainSegment
	else:
		seg = TerrainSegment.new()
	
	seg.theme = terrain_theme
	seg.add_decorations = not _suppress_segment_decorations
	seg.start_world_x = next_attach_point.x
	seg.end_world_x = next_attach_point.x + length_val
	seg.start_distance_m = seg.start_world_x / 100.0
	seg.end_distance_m = seg.end_world_x / 100.0
	seg.biome_type = 0 if type == TerrainSegment.SegmentType.LANDSLIDE_COLLAPSE else get_biome_type_for_world_x(seg.start_world_x)
	seg.hell_exit_seam_x = _resolve_hell_exit_seam_x(seg.biome_type, seg.start_world_x, seg.end_world_x)
	seg.is_foreboding_runway = _is_foreboding_normal_x(seg.start_world_x) and type != TerrainSegment.SegmentType.LANDSLIDE_COLLAPSE
	if type == TerrainSegment.SegmentType.LANDSLIDE_COLLAPSE:
		seg.terrain_profile = normal_terrain_profile
	else:
		var expected_profile := get_profile_for_world_x(seg.start_world_x)
		if active_terrain_profile != null and get_biome_type_for_world_x(seg.start_world_x) == get_biome_type_for_world_x(next_attach_point.x):
			seg.terrain_profile = active_terrain_profile
		else:
			seg.terrain_profile = expected_profile
	if seg.biome_type == 1:
		seg.is_floating_platform = true
		seg.platform_thickness = 120.0
	else:
		seg.is_floating_platform = false
	seg.segment_type = type
	seg.segment_length = length_val
	seg.start_height = start_h
	seg.end_height = end_h
	seg.amplitude = amp
	seg.start_slope = start_s
	seg.end_slope = end_s
	match type:
		TerrainSegment.SegmentType.FLAT:
			seg.samples_count = clampi(int(length_val / 200.0), 8, 12)
		TerrainSegment.SegmentType.GENTLE_HILLS, TerrainSegment.SegmentType.ROLLING_WAVES:
			seg.samples_count = clampi(int(length_val / 48.0), 14, 48)
		_:
			seg.samples_count = clampi(int(length_val / 28.0), 16, 72)
	seg.rebuild_segment()
	return seg

## Spawns a dedicated transition ramp segment attaching seamlessly to the current track
func spawn_transition_ramp(
	ramp_type: TerrainSegment.SegmentType,
	length_val: float = 1200.0,
	height_change: float = 0.0,
	amp: float = 85.0,
	target_exit_slope: float = 0.0,
	override_profile: Resource = null
) -> TerrainSegment:
	var start_s := current_slope
	var prev_prof := active_terrain_profile
	if override_profile != null:
		active_terrain_profile = override_profile
	var seg := _create_segment(ramp_type, length_val, 0.0, height_change, amp, start_s, target_exit_slope)
	_attach_segment(seg, enable_pickups)
	active_terrain_profile = prev_prof
	return seg

func _attach_segment(seg: TerrainSegment, allow_pickups: bool = true) -> void:
	if seg.get_parent() != self:
		add_child(seg)
	
	seg.global_position = next_attach_point - seg.get_entry_point()
	if seg.has_method("align_bottom_to_global_depth"):
		seg.align_bottom_to_global_depth(3500.0)
	seg.reset_physics_interpolation()
	active_segments.append(seg)
	segment_spawned.emit(seg)
	current_slope = seg.get_exit_slope()
	
	# Spawn collectibles on this segment if requested
	if allow_pickups and enable_pickups:
		_populate_segment_pickups(seg)
	
	# Update next attachment point to match segment's exit point
	var exit_local := seg.get_exit_point()
	next_attach_point = seg.global_position + exit_local
	distance_since_last_fuel += seg.segment_length

func _populate_segment_pickups(seg: TerrainSegment) -> void:
	# 0. Pre-launch nitro boost guarantee: spawn fuel at ~272m before each Heaven ramp (300 + 1000*k - 28m)
	var seg_start_x: float = seg.global_position.x
	var seg_end_x: float = seg_start_x + seg.segment_length
	var safe_start := maxf(0.0, seg_start_x)
	var next_heaven_x: float = WorldCycleSchedule.get_next_heaven_distance_m(safe_start / 100.0) * 100.0
	var nitro_boost_target: float = next_heaven_x - 2800.0
	if seg_start_x <= nitro_boost_target and seg_end_x >= nitro_boost_target and fuel_scene:
		var local_fx: float = clampf(nitro_boost_target - seg_start_x, 50.0, seg.segment_length - 50.0)
		_spawn_fuel_on_segment(seg, local_fx)
		distance_since_last_fuel = 0.0
		return

	# 1. Fuel canister placement
	if distance_since_last_fuel >= fuel_interval_distance and fuel_scene:
		distance_since_last_fuel = 0.0
		_spawn_fuel_on_segment(seg, seg.segment_length * 0.5)
		return # Avoid overcrowding fuel segment with too many coins
	
	# 2. Coin patterns placement
	if rng.randf() <= coin_spawn_chance and coin_scene:
		_spawn_coins_on_segment(seg)

func _spawn_fuel_on_segment(seg: TerrainSegment, local_x: float) -> void:
	var safe_y := _calculate_safe_pickup_y(seg, local_x, fuel_surface_clearance, 18.0)
	var fuel_inst := fuel_scene.instantiate() as Node2D
	seg.add_child(fuel_inst)
	fuel_inst.position = Vector2(local_x, safe_y)
	fuel_inst.add_to_group("pickups")
	if active_terrain_profile and fuel_inst.has_method("apply_biome_theme"):
		fuel_inst.apply_biome_theme(str(active_terrain_profile.get("profile_name")))
	_spawned_pickups.append(fuel_inst)
	total_fuel_spawned += 1

func _calculate_safe_pickup_y(seg: TerrainSegment, local_x: float, base_clearance: float, half_extent: float = 16.0) -> float:
	var center_surf_y := seg.get_surface_y_at(local_x)
	var left_surf_y := seg.get_surface_y_at(maxf(0.0, local_x - half_extent))
	var right_surf_y := seg.get_surface_y_at(minf(seg.segment_length, local_x + half_extent))
	# In Godot 2D coordinates, smaller Y is higher in the air.
	# The highest point of ground across the footprint is minf of the surface Y values.
	var highest_ground_y := minf(center_surf_y, minf(left_surf_y, right_surf_y))
	
	# Target Y maintains at least base_clearance at center and ensures bottom clears highest ground point
	var safe_y := minf(center_surf_y - base_clearance, highest_ground_y - (half_extent + 6.0))
	
	# Verify against collision polygon geometry to ensure no bounding point is inside ground
	if is_instance_valid(seg.collision_polygon) and not seg.collision_polygon.polygon.is_empty():
		var poly := seg.collision_polygon.polygon
		var iterations := 0
		while iterations < 15:
			var test_points := [
				Vector2(local_x, safe_y),
				Vector2(local_x, safe_y + half_extent),
				Vector2(local_x - half_extent * 0.7, safe_y + half_extent * 0.7),
				Vector2(local_x + half_extent * 0.7, safe_y + half_extent * 0.7),
				Vector2(local_x - half_extent, safe_y),
				Vector2(local_x + half_extent, safe_y)
			]
			var penetrated := false
			for pt in test_points:
				if Geometry2D.is_point_in_polygon(pt, poly):
					penetrated = true
					break
			if not penetrated:
				break
			safe_y -= 2.0
			iterations += 1
	return safe_y

func _spawn_coins_on_segment(seg: TerrainSegment) -> void:
	var seg_type := seg.segment_type
	var num_coins := rng.randi_range(3, 5)
	total_coins_spawned += num_coins
	
	match seg_type:
		TerrainSegment.SegmentType.JUMP_RAMP, TerrainSegment.SegmentType.RAMP_NORMAL_TO_HEAVEN:
			# Arc of coins soaring off the crest lip
			var start_x := seg.segment_length * 0.55
			var span := seg.segment_length * 0.35
			for i in range(num_coins):
				var t := float(i) / float(maxi(1, num_coins - 1))
				var cx := start_x + (t * span)
				var arc_height := sin(t * PI) * 55.0
				var safe_y := _calculate_safe_pickup_y(seg, cx, coin_surface_clearance, 16.0)
				var coin_inst := coin_scene.instantiate() as Node2D
				seg.add_child(coin_inst)
				coin_inst.position = Vector2(cx, safe_y - arc_height)
				coin_inst.add_to_group("pickups")
				if active_terrain_profile and coin_inst.has_method("apply_biome_theme"):
					coin_inst.apply_biome_theme(str(active_terrain_profile.get("profile_name")))
				_spawned_pickups.append(coin_inst)
				
		TerrainSegment.SegmentType.DOUBLE_CREST, TerrainSegment.SegmentType.PLATEAU_DROP:
			# Evenly spaced contour trail across the elevated feature
			var start_x := seg.segment_length * 0.25
			var span := seg.segment_length * 0.5
			for i in range(num_coins):
				var t := float(i) / float(maxi(1, num_coins - 1))
				var cx := start_x + (t * span)
				var safe_y := _calculate_safe_pickup_y(seg, cx, coin_surface_clearance, 16.0)
				var coin_inst := coin_scene.instantiate() as Node2D
				seg.add_child(coin_inst)
				coin_inst.position = Vector2(cx, safe_y)
				coin_inst.add_to_group("pickups")
				if active_terrain_profile and coin_inst.has_method("apply_biome_theme"):
					coin_inst.apply_biome_theme(str(active_terrain_profile.get("profile_name")))
				_spawned_pickups.append(coin_inst)
				
		_:
			# Standard contour trail following hill / slope
			var start_x := seg.segment_length * 0.3
			var span := seg.segment_length * 0.4
			for i in range(num_coins):
				var t := float(i) / float(maxi(1, num_coins - 1))
				var cx := start_x + (t * span)
				var safe_y := _calculate_safe_pickup_y(seg, cx, coin_surface_clearance, 16.0)
				var coin_inst := coin_scene.instantiate() as Node2D
				seg.add_child(coin_inst)
				coin_inst.position = Vector2(cx, safe_y)
				coin_inst.add_to_group("pickups")
				if active_terrain_profile and coin_inst.has_method("apply_biome_theme"):
					coin_inst.apply_biome_theme(str(active_terrain_profile.get("profile_name")))
				_spawned_pickups.append(coin_inst)

## Returns the surface Y in world coordinates at the given world_x
func get_surface_y_at_world_x(world_x: float) -> float:
	# Ensure procedural terrain exists at world_x if asking ahead
	if next_attach_point.x < world_x + 200.0:
		_update_generation(world_x)

	for seg in active_segments:
		if not is_instance_valid(seg):
			continue
		var seg_start_x := seg.global_position.x
		var seg_end_x := seg_start_x + seg.segment_length
		if world_x >= (seg_start_x - 0.1) and world_x <= (seg_end_x + 0.1):
			var local_x := clampf(world_x - seg_start_x, 0.0, seg.segment_length)
			return seg.global_position.y + seg.get_surface_y_at(local_x)
	for enc in active_encounters:
		if is_instance_valid(enc):
			var gate_x: float = enc.gate_distance_m * 100.0
			var realm_len: float = enc.realm_total_length
			if world_x >= (gate_x - enc.approach_ramp_length) and world_x <= (gate_x + realm_len):
				if enc.heaven_segment and enc.heaven_segment.visible:
					var h_start: float = enc.heaven_segment.global_position.x
					return enc.heaven_segment.global_position.y + enc.heaven_segment.get_surface_y_at(world_x - h_start)
				elif enc.hell_segment and enc.hell_segment.visible:
					var l_start: float = enc.hell_segment.global_position.x
					return enc.hell_segment.global_position.y + enc.hell_segment.get_surface_y_at(world_x - l_start)
				elif enc.approach_segment:
					var a_start: float = enc.approach_segment.global_position.x
					return enc.approach_segment.global_position.y + enc.approach_segment.get_surface_y_at(world_x - a_start)

	if not active_segments.is_empty():
		var first_seg = active_segments[0]
		if is_instance_valid(first_seg) and world_x < first_seg.global_position.x:
			return first_seg.global_position.y + first_seg.get_surface_y_at(0.0)
		var last_seg = active_segments.back()
		if is_instance_valid(last_seg) and world_x > (last_seg.global_position.x + last_seg.segment_length):
			return last_seg.global_position.y + last_seg.get_surface_y_at(last_seg.segment_length)

	return initial_spawn_point.y

## Clears all active segments and resets generation state
func clear_terrain() -> void:
	for p in _spawned_pickups:
		if is_instance_valid(p):
			p.visible = false
			if p.get_parent():
				p.get_parent().remove_child(p)
			p.queue_free()
	_spawned_pickups.clear()
	
	for seg in active_segments:
		if is_instance_valid(seg):
			seg.visible = false
			seg.set_process(false)
			seg.set_physics_process(false)
			if "collision_polygon" in seg and is_instance_valid(seg.collision_polygon):
				seg.collision_polygon.set_deferred("disabled", true)
			if seg.get_parent():
				seg.get_parent().remove_child(seg)
			seg.queue_free()
	active_segments.clear()
	
	for seg in segment_pool:
		if is_instance_valid(seg):
			if "collision_polygon" in seg and is_instance_valid(seg.collision_polygon):
				seg.collision_polygon.set_deferred("disabled", true)
			if seg.get_parent():
				seg.get_parent().remove_child(seg)
			seg.queue_free()
	segment_pool.clear()

	for enc in active_encounters:
		if is_instance_valid(enc):
			enc.visible = false
			enc.queue_free()
	active_encounters.clear()
	_spawned_encounter_indices.clear()

	for portal in active_portals:
		if is_instance_valid(portal):
			portal.visible = false
			portal.set_process(false)
			portal.queue_free()
	active_portals.clear()
	for hazard in active_hazards:
		if is_instance_valid(hazard):
			hazard.visible = false
			hazard.set_process(false)
			hazard.set_physics_process(false)
			if hazard is Area2D:
				(hazard as Area2D).monitoring = false
			if hazard.get_parent():
				hazard.get_parent().remove_child(hazard)
			hazard.queue_free()
	active_hazards.clear()
	for guard in active_guardians:
		if is_instance_valid(guard):
			guard.visible = false
			guard.queue_free()
	active_guardians.clear()
	_spawned_heaven_ramp_cycles.clear()
	_spawned_heaven_portal_cycles.clear()
	_spawned_hell_portal_cycles.clear()
	_spawned_return_portal_cycles.clear()
	_spawned_landslide_cycles.clear()
	_spawned_hell_exit_lava_cycles.clear()
	_spawned_heaven_exit_cycles.clear()
	_spawned_guardian_cycles.clear()
	_pending_heaven_apron_cycles.clear()
	_pending_normal_exit_apron_cycles.clear()
	_pending_normal_return_apron_cycles.clear()
	_pending_hell_apron_cycles.clear()
	_hell_spawn_points.clear()
	
	segment_counter = 0
	current_difficulty = 1.0
	current_slope = 0.0
	distance_since_last_fuel = 0.0
	total_coins_spawned = 0
	total_fuel_spawned = 0
	active_terrain_profile = normal_terrain_profile
	next_attach_point = initial_spawn_point
	_rear_wall_x = -INF
	if is_instance_valid(_rear_wall_body):
		_rear_wall_body.global_position = Vector2(initial_spawn_point.x - 16.0, initial_spawn_point.y)

## Returns the live branching state. The exported flag is an explicit manual
## override; controller mode is read dynamically so changing schedules at
## runtime cannot leave generation and culling out of sync.
func _is_branching_mode_enabled() -> bool:
	return enable_branching_encounters or (is_instance_valid(progression_controller) and progression_controller.is_branching_mode())

## Binds to BiomeProgressionController to wire branching triggers.
## Do not cache its mode in the exported override: the controller can change it.
func bind_progression_controller(ctrl: BiomeProgressionController) -> void:
	progression_controller = ctrl

## Enables a fixed track end at `world_x` (Survival destination); pass a negative value for an
## endless track. Takes effect on the next reset_generator() / generation pass.
func set_finish_line(world_x: float) -> void:
	finish_world_x = world_x
	_finish_area_built = false

func is_finish_area_built() -> bool:
	return _finish_area_built

func get_finish_surface_y() -> float:
	return _finish_surface_y

## Ends the track at finish_world_x: an easing segment levels the terrain off (matching the
## current slope, so there is no kink or gap), then one flat pad runs from the approach through
## the finish line into the runout. The pad near the line has no decorations so nothing clutters
## the gate.
func _build_finish_area() -> void:
	_finish_area_built = true
	var approach_start: float = finish_world_x - finish_approach_length
	var ease_len: float = maxf(FINISH_MIN_EASE_LENGTH, approach_start - next_attach_point.x)
	# Head toward the comfortable baseline height, at a gentle grade.
	var ease_dh: float = clampf(400.0 - next_attach_point.y, -ease_len * 0.12, ease_len * 0.12)
	var ease_seg := _create_segment(TerrainSegment.SegmentType.FLAT, ease_len, 0.0, ease_dh, 0.0, current_slope, 0.0)
	_attach_segment(ease_seg, enable_pickups)

	var pad_start: float = finish_world_x - finish_pad_lead
	if next_attach_point.x < pad_start - 1.0:
		var approach_seg := _create_segment(TerrainSegment.SegmentType.FLAT, pad_start - next_attach_point.x, 0.0, 0.0, 0.0, 0.0, 0.0)
		_attach_segment(approach_seg, enable_pickups)

	_suppress_segment_decorations = true
	var pad_len: float = maxf(200.0, finish_world_x + finish_runout_length - next_attach_point.x)
	var pad_seg := _create_segment(TerrainSegment.SegmentType.FLAT, pad_len, 0.0, 0.0, 0.0, 0.0, 0.0)
	_suppress_segment_decorations = false
	_attach_segment(pad_seg, false)

	_finish_surface_y = get_surface_y_at_world_x(finish_world_x)
	finish_area_built.emit(finish_world_x, _finish_surface_y)

## Resets generator to initial condition for a new run
func reset_generator(at_origin: Vector2 = Vector2(-1200.0, 420.0)) -> void:
	initial_spawn_point = at_origin
	_generate_initial_track()
