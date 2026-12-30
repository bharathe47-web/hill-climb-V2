class_name VehicleController
extends RigidBody2D

## VehicleController: 2D physics-based vehicle controller.
## Dual-wheel suspension joints, dynamic RPM audio, air tilt flips, stunts & airtime detection, and upgrade tiers.

const LandingDustEffectClass = preload("res://scripts/components/effects/landing_dust_effect.gd")

signal crashed
signal fuel_changed(current: float, max_fuel: float)
signal nitro_changed(current: float, max_nitro: float)
signal nitro_state_changed(is_boosting: bool)
signal pothole_assist_hint(should_hint: bool)
signal upgraded(stat_name: String, level: int)
signal trick_performed(trick_name: String, reward_coins: int)
signal airtime_landed(duration: float, reward_coins: int)
signal hard_landed(severity: float)
signal clean_landed(bonus_coins: int)

@export_group("Upgrade Levels (1-5)")
## Engine Power level (1 to 5)
@export_range(1, 5) var engine_level: int = 1:
	set(val):
		engine_level = clampi(val, 1, 5)
		_recalculate_upgrades()

## Tire Grip level (1 to 5)
@export_range(1, 5) var grip_level: int = 1:
	set(val):
		grip_level = clampi(val, 1, 5)
		_recalculate_upgrades()

## Suspension Dampening level (1 to 5)
@export_range(1, 5) var suspension_level: int = 1:
	set(val):
		suspension_level = clampi(val, 1, 5)
		_recalculate_upgrades()

## Fuel Tank Capacity level (1 to 5)
@export_range(1, 5) var fuel_tank_level: int = 1:
	set(val):
		fuel_tank_level = clampi(val, 1, 5)
		_recalculate_upgrades()

@export_group("Base Stats (Level 1)")
@export var base_motor_torque: float = 92000.0
@export var base_brake_torque: float = 45000.0
@export var base_reverse_torque: float = 67500.0
@export var base_max_wheel_speed: float = 80.0
@export var base_wheel_friction: float = 1.6
@export var base_suspension_softness: float = 0.01
@export var base_max_fuel: float = 100.0

@export_group("Current Active Physics")
## Effective motor drive torque applied to wheels
@export var motor_torque: float = 75000.0
## Effective braking torque applied when reversing
@export var brake_torque: float = 45000.0
## Effective motor torque applied when driving backward
@export var reverse_torque: float = 67500.0
## Whether the vehicle is allowed to drive in reverse (false = brake only, no backward drive)
@export var allow_reverse: bool = true
## Multiplier applied to reverse_torque (e.g. reduced in Survival Mode without affecting braking)
@export var reverse_torque_scale: float = 1.0:
	set(val):
		reverse_torque_scale = maxf(val, 0.0)
		_recalculate_upgrades()
## Whether reverse input is temporarily blocked (e.g. within 10m of spawn)
var is_reverse_blocked: bool = false
## Additive smooth reverse-taper multiplier driven by edge guardians near biome gaps (1.0 = unthrottled)
var edge_guard_reverse_scale: float = 1.0:
	set(val):
		edge_guard_reverse_scale = clampf(val, 0.0, 1.0)
## Maximum rotational wheel velocity in radians/sec
@export var max_wheel_speed: float = 80.0
## Rotational torque applied for mid-air flips and tilt balancing
@export var air_tilt_torque: float = 16000.0
## Maximum rotational velocity in the air to prevent uncontrolled spinning
@export var max_air_angular_velocity: float = 3.8
## Angular damping applied when airborne without tilt input to assist clean landings
@export var airborne_angular_damping: float = 2.4

@export_group("Suspension Damper Stabilization")
## Compression velocity damping (multiple of wheel mass) — absorbs landing impacts smoothly
@export var suspension_compression_damping: float = 16.0
## Rebound velocity damping (multiple of wheel mass) — prevents pogo bounce & chassis shake
@export var suspension_rebound_damping: float = 28.0
## Lateral axle damping (multiple of wheel mass) — keeps wheels planted under heavy rear torque
@export var suspension_lateral_damping: float = 24.0

@export_group("Fuel")
## Whether acceleration consumes fuel
@export var consumes_fuel: bool = true
## Maximum fuel capacity
@export var max_fuel: float = 100.0
## Fuel burn rate in units per second of acceleration (scaled for smoother pacing speed)
@export var fuel_burn_rate: float = 3.35

@export_group("Global Pacing")
## Default global multipliers (0.90 speed / 0.95 torque for brisk, balanced Endless/Survival driving)
const NORMAL_SPEED_PACE_SCALE: float = 0.90
const NORMAL_ACCEL_PACE_SCALE: float = 0.95

## Active per-mode pacing & hill-climb tuning (configured for Indian Roads by controller)
var _indian_roads_hill_climb_active: bool = false
var _indian_state_surface_grip: float = 1.0
var _indian_state_roll_drag: float = 0.0
var _cruise_speed_cap_kmh: float = 0.0
var _speed_pace_scale: float = NORMAL_SPEED_PACE_SCALE
var _accel_pace_scale: float = NORMAL_ACCEL_PACE_SCALE
var _hill_grip_scale: float = 1.0
var _low_end_torque_boost: float = 1.0
var _wheelie_burst_time: float = 0.0
var _active_comp_damping: float = 16.0
var _active_rebound_damping: float = 28.0
var _active_lat_damping: float = 24.0
var _active_vert_spring: float = 38.0
var _active_air_tilt_scale: float = 1.0
var _active_max_air_ang_vel: float = 3.8
var _active_wheel_clamp: float = 16.0

## Subtle authentic road-surface feel per Indian state (grip_mult, rolling_drag)
const INDIAN_STATE_SURFACE_PROFILES := {
	"tamil_nadu": {"grip": 1.00, "drag": 0.00},
	"goa": {"grip": 0.93, "drag": 0.05},
	"kerala": {"grip": 0.84, "drag": 0.06},
	"rajasthan": {"grip": 0.78, "drag": 0.10},
	"gujarat": {"grip": 1.05, "drag": 0.00},
	"telangana": {"grip": 1.08, "drag": 0.00},
}

func configure_indian_roads_hill_climb_tuning(enabled: bool = true, max_kmh: float = 36.0, state_id: String = "") -> void:
	_indian_roads_hill_climb_active = enabled
	if enabled:
		var surf: Dictionary = INDIAN_STATE_SURFACE_PROFILES.get(state_id, {"grip": 1.0, "drag": 0.0})
		_indian_state_surface_grip = float(surf.get("grip", 1.0))
		_indian_state_roll_drag = float(surf.get("drag", 0.0))
		_cruise_speed_cap_kmh = maxf(1.0, max_kmh)
		# Classic grounded 2D hill-climb feel: heavier gravity keeps tires planted over crests,
		# zero rubber bounce absorbs potholes into the coilovers, and controlled torque climbs smoothly.
		_speed_pace_scale = 0.68
		_accel_pace_scale = 2.08
		_hill_grip_scale = 1.42 * _indian_state_surface_grip
		_low_end_torque_boost = 2.25
		_active_comp_damping = 10.5
		_active_rebound_damping = 18.5
		_active_lat_damping = 22.0
		_active_vert_spring = 26.0
		_active_air_tilt_scale = 1.85
		_active_max_air_ang_vel = 4.2
		_active_wheel_clamp = 18.0
		visual_travel_up = 13.0
		visual_travel_down = 11.0
		nitro_torque_multiplier = 1.82
		nitro_max_speed_multiplier = 1.65
		if is_inside_tree():
			_enable_indian_roads_physics()
	else:
		_indian_state_surface_grip = 1.0
		_indian_state_roll_drag = 0.0
		_cruise_speed_cap_kmh = 0.0
		_speed_pace_scale = NORMAL_SPEED_PACE_SCALE
		_accel_pace_scale = NORMAL_ACCEL_PACE_SCALE
		_hill_grip_scale = 1.0
		_low_end_torque_boost = 1.05
		_active_comp_damping = suspension_compression_damping
		_active_rebound_damping = suspension_rebound_damping
		_active_lat_damping = suspension_lateral_damping
		_active_vert_spring = 38.0
		_active_air_tilt_scale = 1.0
		_active_max_air_ang_vel = max_air_angular_velocity
		_active_wheel_clamp = 16.0
		visual_travel_up = 12.0
		visual_travel_down = 10.0
		gravity_scale = 1.0
		if is_instance_valid(rear_wheel):
			rear_wheel.gravity_scale = 1.0
		if is_instance_valid(front_wheel):
			front_wheel.gravity_scale = 1.0
		nitro_torque_multiplier = 1.6
		nitro_max_speed_multiplier = 1.28
	_recalculate_upgrades()

func _enable_indian_roads_physics() -> void:
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	gravity_scale = 2.05
	if physics_material_override:
		var cm := physics_material_override.duplicate() as PhysicsMaterial
		cm.bounce = 0.0
		physics_material_override = cm
	for w in [rear_wheel, front_wheel]:
		if is_instance_valid(w):
			w.continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
			w.gravity_scale = 2.05
			if w.physics_material_override:
				w.physics_material_override.bounce = 0.0

@export_group("Nitro Boost")
## Maximum nitro capacity (reduced to 50.0 globally so boosts are scarce & pickups matter)
@export var max_nitro: float = 50.0
## Current available nitro
@export var current_nitro: float = 50.0
## Nitro burn rate in units per second of boost
@export var nitro_consumption_rate: float = 25.0
## Nitro passive recharge rate in units per second when inactive (2.5/s -> 20s full passive refill)
@export var nitro_recharge_rate: float = 2.5
## Delay in seconds after releasing nitro before passive recharge begins
@export var nitro_recharge_cooldown: float = 0.5
var _nitro_cooldown_timer: float = 0.0
## Forward thrust applied directly along vehicle forward heading (transform.x)
@export var nitro_boost_force: float = 7000.0
## Motor torque multiplier while nitro is engaged
@export var nitro_torque_multiplier: float = 1.6
## Max wheel rotational speed multiplier while nitro is engaged
@export var nitro_max_speed_multiplier: float = 1.28
## Traction friction increase while nitro is engaged to climb steep pothole dips
@export var nitro_traction_boost: float = 0.5
## Minimum nitro energy required to start activation
@export var nitro_min_activation_energy: float = 8.0

@onready var rear_wheel: RigidBody2D = get_node_or_null("RearWheel")
@onready var front_wheel: RigidBody2D = get_node_or_null("FrontWheel")
@onready var rear_wheel_mount: Marker2D = get_node_or_null("RearWheelMount")
@onready var front_wheel_mount: Marker2D = get_node_or_null("FrontWheelMount")
@onready var rear_strut_mount: Marker2D = get_node_or_null("RearStrutMount")
@onready var front_strut_mount: Marker2D = get_node_or_null("FrontStrutMount")
@onready var rear_joint: PinJoint2D = get_node_or_null("RearJoint")
@onready var front_joint: PinJoint2D = get_node_or_null("FrontJoint")
@onready var crash_detector: Area2D = get_node_or_null("CrashDetector")
@onready var exhaust_particles: CPUParticles2D = get_node_or_null("ExhaustParticles")
@onready var boost_particles: CPUParticles2D = get_node_or_null("BoostParticles")
@onready var rear_dust: CPUParticles2D = get_node_or_null("RearDust")
@onready var engine_audio: AudioStreamPlayer2D = get_node_or_null("EngineAudio")
@onready var landing_audio: AudioStreamPlayer2D = get_node_or_null("LandingAudio")
@onready var skid_audio: AudioStreamPlayer2D = get_node_or_null("SkidAudio")
@onready var nitro_audio: AudioStreamPlayer2D = get_node_or_null("NitroAudio")
@onready var rear_strut: Line2D = get_node_or_null("RearStrutVisual")
@onready var front_strut: Line2D = get_node_or_null("FrontStrutVisual")

var nitro_flame: Node2D = null
var nitro_burst: Sprite2D = null
var nitro_sparks: CPUParticles2D = null
var _cached_follow_camera: Node = null
var _skid_dust: CPUParticles2D = null
var _ground_shadow: Sprite2D = null

var current_fuel: float = 100.0
var is_nitro_active: bool = false
var is_nitro_requested: bool = false
## When false (e.g. Survival mode) nitro can never fire, from the HUD button or the keyboard.
var nitro_enabled: bool = true
var is_grounded: bool = false
var was_grounded: bool = false
var is_active: bool = true
var _previous_linear_velocity: Vector2 = Vector2.ZERO
var _current_base_friction: float = 1.6
var _hazard_grip_mult: float = 1.0
var _rain_wetness: float = 0.0
var _rain_grip_mult: float = 1.0
var _hazard_drag_force: float = 0.0
var _hazard_steer_wobble: float = 0.0
var _hazard_wobble_phase: float = 0.0
var _pothole_stuck_timer: float = 0.0
var _pothole_hint_active: bool = false

var _initial_rear_wheel_offset: Vector2 = Vector2(-36, 18)
var _initial_front_wheel_offset: Vector2 = Vector2(36, 18)

# Stunt and airtime tracking
var air_time: float = 0.0
var air_rotation_accum: float = 0.0
var _last_air_rotation: float = 0.0
var wheelie_time: float = 0.0

# Gated Heaven Ramp Launch & Cloud Ascent Assist
var is_heaven_ascent_active: bool = false
var is_on_heaven_launch_ramp: bool = false
var _heaven_ascent_time: float = 0.0
var _heaven_ramp_grace_timer: float = 0.0

## Activates capped nose-up climb assist during the Normal->Heaven ramp flight only.
func begin_heaven_ascent() -> void:
	is_heaven_ascent_active = true
	_heaven_ascent_time = 0.0

## Ends the gated Heaven climb assist (called on touchdown or reset).
func end_heaven_ascent() -> void:
	is_heaven_ascent_active = false
	_heaven_ascent_time = 0.0

# Hell Landslide Collapse & Lava Melt Sequence State
const SHADER_LAVA_MELT: Shader = preload("res://scripts/shaders/vehicle_lava_melt.gdshader")
var is_input_locked: bool = false
var is_landslide_sliding: bool = false
var is_melting_in_lava: bool = false
var is_heaven_exit_falling: bool = false
var _melt_tween: Tween = null
var _melt_part_entries: Array[Dictionary] = []
var _melted_nodes_orig_materials: Dictionary = {}
var _melt_base_transforms: Dictionary = {}
var _melt_lava_surface_y: float = 0.0
var _melt_mask_active: float = 0.0

func _snapshot_melt_base_transform(vt: Node) -> void:
	if not is_instance_valid(vt) or _melt_base_transforms.has(vt):
		return
	var snap := {}
	if vt is Node2D:
		var n2 := vt as Node2D
		snap["position"] = n2.position
		snap["rotation"] = n2.rotation
		snap["scale"] = n2.scale
		snap["skew"] = n2.skew
	if vt is CanvasItem:
		snap["modulate"] = (vt as CanvasItem).modulate
	_melt_base_transforms[vt] = snap

## Locks or unlocks all player vehicle inputs (used strictly during Hell landslide -> reveal).
func set_input_locked(locked: bool) -> void:
	is_input_locked = locked
	if locked:
		is_nitro_requested = false
		if is_nitro_active:
			_deactivate_nitro()
	else:
		is_landslide_sliding = false
		is_melting_in_lava = false
		is_heaven_exit_falling = false

## Begins controlled upright freefall through the broken Heaven exit gap with input locked.
func begin_heaven_exit_fall(min_forward_vx: float = 440.0) -> void:
	set_input_locked(true)
	is_heaven_exit_falling = true
	if linear_velocity.x < min_forward_vx:
		linear_velocity.x = min_forward_vx
		for w in [rear_wheel, front_wheel]:
			if is_instance_valid(w):
				w.linear_velocity.x = maxf(w.linear_velocity.x, min_forward_vx)

## Restores player control cleanly after landing and settling from the Heaven exit break.
func end_heaven_exit_fall() -> void:
	is_heaven_exit_falling = false
	set_input_locked(false)

## Begins the forced nose-down Hell landslide collapse slide with input locked.
func begin_landslide_slide() -> void:
	set_input_locked(true)
	is_landslide_sliding = true
	is_melting_in_lava = false
	if linear_velocity.x < 480.0:
		linear_velocity.x = 480.0
	if linear_velocity.y < 140.0:
		linear_velocity.y = maxf(linear_velocity.y, 140.0)
	apply_landslide_force(Vector2(280.0, 220.0), 4200.0)

## Applies directional slide impulse and nose-down torque during the Hell landslide.
func apply_landslide_force(impulse: Vector2, torque_impulse: float = 0.0) -> void:
	apply_central_impulse(impulse)
	if not is_zero_approx(torque_impulse):
		apply_torque_impulse(torque_impulse)

func _drive_landslide_slide(delta: float) -> void:
	# Accelerate downward along the crumbling ~24 deg embankment regardless of entry speed
	var target_vx: float = maxf(linear_velocity.x, 1180.0)
	target_vx = minf(target_vx, 1450.0)
	var new_vx: float = move_toward(linear_velocity.x, target_vx, delta * 620.0)
	var min_vy: float = new_vx * 0.36
	var new_vy: float = maxf(linear_velocity.y, move_toward(linear_velocity.y, min_vy, delta * 950.0))
	linear_velocity = Vector2(new_vx, new_vy)
	# Pitch nose-down cleanly over the broken crest into the lava river below
	var target_rot: float = 0.38
	var rot_err: float = wrapf(target_rot - rotation, -PI, PI)
	angular_velocity = lerpf(angular_velocity, clampf(rot_err * 6.5, -3.5, 3.5), clampf(delta * 8.0, 0.0, 1.0))

## Freezes vehicle physics on LavaRiverHazard contact and starts the char + submerge melt VFX.
func freeze_for_lava_melt(duration_sec: float = 3.0, lava_surface_world_y: float = INF) -> void:
	set_input_locked(true)
	is_landslide_sliding = false
	is_melting_in_lava = true
	_stop_effects()
	call_deferred("_apply_melt_freeze_if_active")
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	for w in [rear_wheel, front_wheel]:
		if is_instance_valid(w):
			w.linear_velocity = Vector2.ZERO
			w.angular_velocity = 0.0
	start_lava_melt_vfx(duration_sec, lava_surface_world_y)

func _apply_melt_freeze_if_active() -> void:
	if not is_melting_in_lava:
		return
	freeze = true
	for w in [rear_wheel, front_wheel]:
		if is_instance_valid(w):
			w.freeze = true

func _build_part_corners(vt: Node2D) -> Array[Vector2]:
	var corners: Array[Vector2] = []
	if vt is Sprite2D and (vt as Sprite2D).texture:
		var r: Rect2 = (vt as Sprite2D).get_rect()
		corners.append(r.position)
		corners.append(r.position + Vector2(r.size.x, 0.0))
		corners.append(r.position + Vector2(0.0, r.size.y))
		corners.append(r.position + r.size)
	else:
		corners.append(Vector2(-32.0, -32.0))
		corners.append(Vector2(32.0, -32.0))
		corners.append(Vector2(-32.0, 32.0))
		corners.append(Vector2(32.0, 32.0))
	return corners

func _compute_world_y_bounds(vt: Node2D, corners: Array[Vector2]) -> Vector2:
	var min_y: float = INF
	var max_y: float = -INF
	var xf: Transform2D = vt.global_transform
	for c in corners:
		var wy: float = (xf * c).y
		if wy < min_y:
			min_y = wy
		if wy > max_y:
			max_y = wy
	return Vector2(min_y, max_y)

func start_lava_melt_vfx(duration_sec: float = 3.0, lava_surface_world_y: float = INF) -> void:
	clear_lava_melt_vfx(false)
	if is_instance_valid(_ground_shadow):
		_ground_shadow.visible = false
	_melt_lava_surface_y = lava_surface_world_y if not is_inf(lava_surface_world_y) else (global_position.y + 18.0)
	_melt_mask_active = 0.0

	var visual_targets: Array[Node2D] = []
	for node_name in ["BodySprite", "DriverSprite"]:
		var n := get_node_or_null(node_name) as Node2D
		if is_instance_valid(n):
			visual_targets.append(n)
	for w in [rear_wheel, front_wheel]:
		if is_instance_valid(w):
			for child in w.get_children():
				if child is CanvasItem:
					visual_targets.append(child as Node2D)

	var driver_motion := VehicleDriverRig.get_motion(self)
	if is_instance_valid(driver_motion):
		driver_motion.set_melt_suspended(true)
	var driver_parts := VehicleDriverRig.get_visual_parts(self)
	var highest_top_y: float = INF
	var lowest_bot_y: float = -INF
	for vt in visual_targets:
		_snapshot_melt_base_transform(vt)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_LAVA_MELT
		mat.set_shader_parameter("char_progress", 0.0)
		mat.set_shader_parameter("submerge_fraction", 0.0)
		mat.set_shader_parameter("melt_progress", 0.0)
		var ldown := vt.global_transform.basis_xform_inv(Vector2(0.0, 1.0)).normalized()
		mat.set_shader_parameter("local_down", ldown)
		mat.set_shader_parameter("distortion_strength", 0.048)
		_melted_nodes_orig_materials[vt] = (vt as CanvasItem).material
		(vt as CanvasItem).material = mat
		var corners := _build_part_corners(vt)
		var bounds := _compute_world_y_bounds(vt, corners)
		highest_top_y = minf(highest_top_y, bounds.x)
		lowest_bot_y = maxf(lowest_bot_y, bounds.y)
		_melt_part_entries.append({"node": vt, "material": mat, "corners": corners})

	for dp in driver_parts:
		if not is_instance_valid(dp) or _melted_nodes_orig_materials.has(dp):
			continue
		var cmat := ShaderMaterial.new()
		cmat.shader = SHADER_LAVA_MELT
		cmat.set_shader_parameter("char_progress", 0.0)
		cmat.set_shader_parameter("submerge_fraction", 0.0)
		cmat.set_shader_parameter("melt_progress", 0.0)
		var cldown := dp.global_transform.basis_xform_inv(Vector2(0.0, 1.0)).normalized()
		cmat.set_shader_parameter("local_down", cldown)
		cmat.set_shader_parameter("distortion_strength", 0.048)
		_melted_nodes_orig_materials[dp] = dp.material
		dp.material = cmat
		var ccorners := _build_part_corners(dp)
		var cbounds := _compute_world_y_bounds(dp, ccorners)
		highest_top_y = minf(highest_top_y, cbounds.x)
		lowest_bot_y = maxf(lowest_bot_y, cbounds.y)
		_melt_part_entries.append({"node": dp, "material": cmat, "corners": ccorners})

	if is_inf(highest_top_y):
		highest_top_y = global_position.y - 48.0
	if is_inf(lowest_bot_y):
		lowest_bot_y = global_position.y + 24.0

	_update_lava_melt_submerge()

	if is_inside_tree():
		# Two-beat realistic melt (no artificial uniform/squash scale):
		# Stage 1 (~0.36s): char/heat pre-stage warms & reddens metal on lava contact without dissolving.
		# Stage 2 (~2.64s): parts sink smoothly down below lava_surface_world_y (wheels first, roof last).
		var char_dur: float = clampf(duration_sec * 0.12, 0.30, 0.42)
		var sink_dur: float = maxf(0.25, duration_sec - char_dur)
		var contact_settle: float = clampf((_melt_lava_surface_y - lowest_bot_y) + 6.0, 4.0, 26.0)
		var needed_sink: float = clampf((_melt_lava_surface_y - highest_top_y) + 26.0, 86.0, 260.0)

		_melt_tween = create_tween()
		_melt_tween.set_parallel(true)

		# Stage 1: Pure char/heat ramp (0 -> 1) cleanly before submerge masking begins
		_melt_tween.tween_method(func(v: float):
			for entry in _melt_part_entries:
				var m := entry["material"] as ShaderMaterial
				if is_instance_valid(m):
					m.set_shader_parameter("char_progress", v)
		, 0.0, 1.0, char_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		# Stage 2: Smooth engagement of submerge mask right as sinking starts
		_melt_tween.tween_property(self, "_melt_mask_active", 1.0, 0.18).set_delay(char_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		# Smooth melt_progress uniform progression aligned cleanly across the 3.0s duration
		var early_melt_dur: float = maxf(0.18, duration_sec * 0.28)
		var late_melt_dur: float = maxf(0.25, duration_sec - char_dur - early_melt_dur)
		_melt_tween.tween_method(func(v: float):
			for entry in _melt_part_entries:
				var m := entry["material"] as ShaderMaterial
				if is_instance_valid(m):
					m.set_shader_parameter("melt_progress", v)
		, 0.0, 0.22, early_melt_dur).set_delay(char_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_melt_tween.tween_method(func(v: float):
			for entry in _melt_part_entries:
				var m := entry["material"] as ShaderMaterial
				if is_instance_valid(m):
					m.set_shader_parameter("melt_progress", v)
		, 0.22, 1.0, late_melt_dur).set_delay(char_dur + early_melt_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

		for vt in visual_targets:
			var base_pos: Vector2 = vt.position
			var parent_node := vt.get_parent() as Node2D
			var settle_local := parent_node.global_transform.basis_xform_inv(Vector2(0.0, contact_settle)) if is_instance_valid(parent_node) else Vector2(0.0, contact_settle)
			var sink_local := parent_node.global_transform.basis_xform_inv(Vector2(0.0, needed_sink)) if is_instance_valid(parent_node) else Vector2(0.0, needed_sink)
			# Slight initial buoyancy contact settle, then physical world-downward sink past lava surface
			_melt_tween.tween_property(vt, "position", base_pos + settle_local, char_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_melt_tween.tween_property(vt, "position", base_pos + sink_local, sink_dur).set_delay(char_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

func _update_lava_melt_submerge() -> void:
	if not is_melting_in_lava or _melt_part_entries.is_empty():
		return
	for entry in _melt_part_entries:
		var n := entry["node"] as Node2D
		var m := entry["material"] as ShaderMaterial
		if not is_instance_valid(n) or not is_instance_valid(m):
			continue
		var corners: Array[Vector2] = entry["corners"]
		var bounds := _compute_world_y_bounds(n, corners)
		var part_h: float = maxf(18.0, bounds.y - bounds.x)
		var raw_submerge: float = clampf((bounds.y - _melt_lava_surface_y) / part_h, 0.0, 1.0)
		m.set_shader_parameter("submerge_fraction", raw_submerge * _melt_mask_active)

func clear_lava_melt_vfx(unfreeze_bodies: bool = true) -> void:
	if is_instance_valid(_melt_tween) and _melt_tween.is_valid():
		_melt_tween.kill()
	_melt_tween = null
	_melt_mask_active = 0.0
	if is_instance_valid(_ground_shadow):
		_ground_shadow.visible = true
	for vt in _melted_nodes_orig_materials.keys():
		if is_instance_valid(vt) and vt is CanvasItem:
			var ci := vt as CanvasItem
			ci.material = _melted_nodes_orig_materials[vt]
			ci.modulate.a = 1.0
	_melted_nodes_orig_materials.clear()
	_melt_part_entries.clear()
	if is_inside_tree():
		for haz in get_tree().get_nodes_in_group("lava_river_hazards"):
			if is_instance_valid(haz) and haz.has_method("stop_melt_reaction"):
				haz.stop_melt_reaction()
	for node_name in ["BodySprite", "DriverSprite"]:
		var n := get_node_or_null(node_name) as Node2D
		if is_instance_valid(n):
			n.modulate.a = 1.0
			if _melt_base_transforms.has(n):
				var snap: Dictionary = _melt_base_transforms[n]
				n.scale = snap.get("scale", n.scale)
				n.skew = snap.get("skew", 0.0)
				n.modulate = snap.get("modulate", Color.WHITE)
				n.position = snap.get("position", n.position)
				n.rotation = snap.get("rotation", n.rotation)
			if _vis_body_base.has(n):
				n.position = _vis_body_base[n][0]
				n.rotation = _vis_body_base[n][1]
	for w in [rear_wheel, front_wheel]:
		if is_instance_valid(w):
			for child in w.get_children():
				if child is CanvasItem:
					var ci := child as CanvasItem
					ci.modulate.a = 1.0
					if _melt_base_transforms.has(child):
						var snap_w: Dictionary = _melt_base_transforms[child]
						ci.modulate = snap_w.get("modulate", Color.WHITE)
						if child is Node2D:
							var n2 := child as Node2D
							n2.scale = snap_w.get("scale", n2.scale)
							n2.skew = snap_w.get("skew", 0.0)
							n2.position = snap_w.get("position", n2.position)
							n2.rotation = snap_w.get("rotation", n2.rotation)
					elif child is Node2D:
						(child as Node2D).position = Vector2.ZERO
						(child as Node2D).skew = 0.0
	var driver_motion := VehicleDriverRig.get_motion(self)
	if is_instance_valid(driver_motion):
		driver_motion.set_melt_suspended(false)
		driver_motion.reset_motion()
	if unfreeze_bodies:
		freeze = false
		if is_instance_valid(rear_wheel):
			rear_wheel.freeze = false
		if is_instance_valid(front_wheel):
			front_wheel.freeze = false

# --- PERF: cached shock sprite references (avoid get_node_or_null every frame) ---
var _rear_shock: Sprite2D = null
var _front_shock: Sprite2D = null

# --- PERF: pre-allocated strut point arrays (avoid PackedVector2Array alloc every frame) ---
var _rear_strut_pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _front_strut_pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])

# --- PERF: cached physics materials for wheels (avoid duplicate() every nitro toggle/upgrade) ---
var _rear_phys_mat: PhysicsMaterial = null
var _front_phys_mat: PhysicsMaterial = null

# --- PERF: last-emitted nitro integer percent to suppress redundant HUD updates ---
var _last_nitro_pct_emitted: int = -1

func _ready() -> void:
	if rear_wheel_mount:
		_initial_rear_wheel_offset = rear_wheel_mount.position
		if rear_joint:
			rear_joint.position = rear_wheel_mount.position
	elif rear_wheel:
		_initial_rear_wheel_offset = rear_wheel.position

	if front_wheel_mount:
		_initial_front_wheel_offset = front_wheel_mount.position
		if front_joint:
			front_joint.position = front_wheel_mount.position
	elif front_wheel:
		_initial_front_wheel_offset = front_wheel.position

	current_fuel = max_fuel
	current_nitro = max_nitro
	_recalculate_upgrades()
	nitro_changed.emit(current_nitro, max_nitro)
	
	if crash_detector and not crash_detector.body_entered.is_connected(_on_crash_detector_body_entered):
		crash_detector.body_entered.connect(_on_crash_detector_body_entered)
	
	if is_inside_tree() and engine_audio and not engine_audio.playing:
		engine_audio.play()
	
	add_to_group("vehicle")
	can_sleep = false
	if rear_wheel:
		rear_wheel.can_sleep = false
		rear_wheel.angular_damp = 0.05
		rear_wheel.contact_monitor = true
		rear_wheel.max_contacts_reported = 4
		if not rear_wheel.is_in_group("vehicle"):
			rear_wheel.add_to_group("vehicle")
	if front_wheel:
		front_wheel.can_sleep = false
		front_wheel.angular_damp = 0.05
		front_wheel.contact_monitor = true
		front_wheel.max_contacts_reported = 4
		if not front_wheel.is_in_group("vehicle"):
			front_wheel.add_to_group("vehicle")
	_ensure_nitro_visuals()

	# PERF: cache shock sprite refs once so _update_struts never calls get_node_or_null
	_rear_shock = get_node_or_null("RearShock") as Sprite2D
	_front_shock = get_node_or_null("FrontShock") as Sprite2D

	# PERF: cache (or create) physics materials once per wheel so _apply_wheel_friction
	# never duplicates — it just mutates the already-unique material in place.
	if rear_wheel:
		if rear_wheel.physics_material_override:
			_rear_phys_mat = rear_wheel.physics_material_override.duplicate() as PhysicsMaterial
			rear_wheel.physics_material_override = _rear_phys_mat
		else:
			_rear_phys_mat = PhysicsMaterial.new()
			_rear_phys_mat.friction = base_wheel_friction
			rear_wheel.physics_material_override = _rear_phys_mat
	if front_wheel:
		if front_wheel.physics_material_override:
			_front_phys_mat = front_wheel.physics_material_override.duplicate() as PhysicsMaterial
			front_wheel.physics_material_override = _front_phys_mat
		else:
			_front_phys_mat = PhysicsMaterial.new()
			_front_phys_mat.friction = base_wheel_friction
			front_wheel.physics_material_override = _front_phys_mat
	if _indian_roads_hill_climb_active:
		_enable_indian_roads_physics()

func _process(delta: float) -> void:
	if is_melting_in_lava:
		_update_lava_melt_submerge()
		return
	_update_wheel_visuals(delta)
	_update_struts()
	_update_ground_shadow()

## Lazily creates a flat, elliptical ground-contact shadow beneath the vehicle. There's no
## ground raycast here, so "distance to ground" is approximated from air_time instead of a
## true height check: it stays solid while grounded and eases out the longer the vehicle has
## been airborne, which reads convincingly for this game's jump/stunt-driven arcs without the
## cost or risk of adding a new raycast system.
func _ensure_ground_shadow() -> void:
	if is_instance_valid(_ground_shadow):
		return
	if not is_inside_tree():
		return
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var shadow := Sprite2D.new()
	shadow.name = "GroundContactShadow"
	shadow.texture = ImageTexture.create_from_image(img)
	shadow.modulate = Color(0.0, 0.0, 0.0, 0.3)
	shadow.scale = Vector2(16.0, 4.0)
	shadow.position = Vector2(2.0, 30.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/shaders/soft_blob_shadow.gdshader")
	mat.set_shader_parameter("inner_radius", 0.25)
	mat.set_shader_parameter("outer_radius", 1.0)
	shadow.material = mat
	add_child(shadow)
	move_child(shadow, 0) # Draw behind the chassis/wheel sprites, same z as the ground beneath
	_ground_shadow = shadow

func _update_ground_shadow() -> void:
	_ensure_ground_shadow()
	if not is_instance_valid(_ground_shadow):
		return
	# Counter the chassis's own rotation so the shadow stays flat against the ground
	# regardless of how tilted or flipped the vehicle currently is.
	_ground_shadow.rotation = -rotation
	var air_fade: float = clampf(air_time / 0.6, 0.0, 1.0)
	var target_alpha: float = lerpf(0.3, 0.0, air_fade)
	var target_scale: float = lerpf(1.0, 0.65, air_fade)
	_ground_shadow.modulate.a = lerpf(_ground_shadow.modulate.a, target_alpha, 0.25)
	var base_scale := Vector2(16.0, 4.0)
	_ground_shadow.scale = _ground_shadow.scale.lerp(base_scale * target_scale, 0.25)

func _physics_process(delta: float) -> void:
	if not is_active:
		_stop_effects()
		return
	if is_melting_in_lava:
		if not freeze:
			freeze = true
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		_update_lava_melt_submerge()
		return
	
	_check_ground_contact()
	_track_stunts(delta)
	_update_nitro(delta)
	_check_pothole_assist(delta)
	_handle_input(delta)
	_apply_suspension_damping()
	_enforce_wheel_attachment_safety()
	_update_audio(delta)
	_update_particles()
	
	was_grounded = is_grounded
	_previous_linear_velocity = linear_velocity

func set_nitro_active(active: bool) -> void:
	is_nitro_requested = active

func _update_nitro(delta: float) -> void:
	var action_pressed: bool = false
	if not is_input_locked:
		action_pressed = is_nitro_requested or Input.is_action_pressed("nitro")
		if not action_pressed and (Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_SPACE)):
			action_pressed = true
	else:
		is_nitro_requested = false
	
	var can_boost: bool = nitro_enabled and is_active and action_pressed and (is_nitro_active or current_nitro >= nitro_min_activation_energy) and current_nitro > 0.0
	
	if can_boost:
		_nitro_cooldown_timer = nitro_recharge_cooldown
		if not is_nitro_active:
			_activate_nitro()
		current_nitro = maxf(0.0, current_nitro - nitro_consumption_rate * delta)
		# PERF: only signal when integer percent changed (suppress 60Hz churn)
		var pct: int = int((current_nitro / max_nitro) * 100.0)
		if pct != _last_nitro_pct_emitted or current_nitro <= 0.0:
			_last_nitro_pct_emitted = pct
			nitro_changed.emit(current_nitro, max_nitro)
		if current_nitro <= 0.0:
			_deactivate_nitro()
	else:
		if is_nitro_active:
			_deactivate_nitro()
		var recharge_delta: float = delta
		if _nitro_cooldown_timer > 0.0:
			if delta >= _nitro_cooldown_timer:
				recharge_delta = delta - _nitro_cooldown_timer
				_nitro_cooldown_timer = 0.0
			else:
				_nitro_cooldown_timer -= delta
				recharge_delta = 0.0
		if nitro_recharge_rate > 0.0 and recharge_delta > 0.0 and current_nitro < max_nitro:
			current_nitro = minf(max_nitro, current_nitro + nitro_recharge_rate * recharge_delta)
			var pct: int = int((current_nitro / max_nitro) * 100.0)
			if pct != _last_nitro_pct_emitted:
				_last_nitro_pct_emitted = pct
				nitro_changed.emit(current_nitro, max_nitro)

func _ensure_nitro_visuals() -> void:
	if is_instance_valid(nitro_flame):
		return
	
	var exhaust_pos := Vector2(-54, 4)
	if boost_particles:
		exhaust_pos = boost_particles.position
	elif rear_wheel_mount:
		exhaust_pos = rear_wheel_mount.position + Vector2(-20, -10)
	
	# 1. Main Nitro Flame
	var flame_root := Node2D.new()
	flame_root.name = "NitroFlame"
	flame_root.position = exhaust_pos
	flame_root.visible = false
	add_child(flame_root)
	nitro_flame = flame_root
	
	var flame_spr := Sprite2D.new()
	flame_spr.name = "FlameSprite"
	flame_spr.texture = preload("res://assets/effects/nitro/nitro_flame.png")
	flame_spr.scale = Vector2(0.35, 0.35)
	flame_spr.offset = Vector2(-150, 0)
	flame_root.add_child(flame_spr)
	
	# Animated core flame loop using nitro_flame_01, 02, 03
	var anim_flame := AnimatedSprite2D.new()
	anim_flame.name = "AnimatedCore"
	var frames := SpriteFrames.new()
	frames.add_animation("burn")
	frames.set_animation_loop("burn", true)
	frames.set_animation_speed("burn", 15.0)
	var f1: Texture2D = preload("res://assets/effects/nitro/nitro_flame_01.png")
	var f2: Texture2D = preload("res://assets/effects/nitro/nitro_flame_02.png")
	var f3: Texture2D = preload("res://assets/effects/nitro/nitro_flame_03.png")
	frames.add_frame("burn", f1)
	frames.add_frame("burn", f2)
	frames.add_frame("burn", f3)
	anim_flame.sprite_frames = frames
	anim_flame.play("burn")
	anim_flame.rotation = PI
	anim_flame.position = Vector2(-25, 0)
	anim_flame.scale = Vector2(0.5, 0.5)
	flame_root.add_child(anim_flame)
	
	# 2. Nitro Flame Burst (activation flare)
	var burst_spr := Sprite2D.new()
	burst_spr.name = "NitroBurst"
	burst_spr.texture = preload("res://assets/effects/nitro/nitro_flame_burst.png")
	burst_spr.position = exhaust_pos
	burst_spr.scale = Vector2(0.38, 0.38)
	burst_spr.offset = Vector2(-140, 0)
	burst_spr.visible = false
	add_child(burst_spr)
	nitro_burst = burst_spr
	
	# 3. Nitro Spark Particles
	var sparks := CPUParticles2D.new()
	sparks.name = "NitroSparks"
	sparks.position = exhaust_pos
	sparks.emitting = false
	sparks.amount = 16
	sparks.lifetime = 0.4
	sparks.texture = preload("res://assets/effects/nitro/nitro_particle_spark.png")
	sparks.direction = Vector2(-1, 0)
	sparks.spread = 25.0
	sparks.gravity = Vector2(0, 40)
	sparks.initial_velocity_min = 150.0
	sparks.initial_velocity_max = 280.0
	sparks.scale_amount_min = 0.15
	sparks.scale_amount_max = 0.35
	sparks.color = Color(0.2, 0.85, 1.0, 0.9)
	add_child(sparks)
	nitro_sparks = sparks

## Lazily finds the FollowCamera once (mirrors the pattern used by pothole_hazard.gd) rather
## than requiring a wired export, so this works across every mode's scene tree unmodified.
func _get_follow_camera() -> Node:
	if is_instance_valid(_cached_follow_camera):
		return _cached_follow_camera
	if is_inside_tree():
		var cam := get_tree().root.find_child("FollowCamera", true, false)
		if is_instance_valid(cam):
			_cached_follow_camera = cam
	return _cached_follow_camera

var _realm_flash_tween: Tween = null

## A brief color pulse on the vehicle itself (not just the background) at the instant it
## crosses a biome portal, so the car visibly reacts to being pulled into the new realm
## instead of only the screen around it changing.
func flash_realm_tint(tint: Color) -> void:
	if _realm_flash_tween and _realm_flash_tween.is_valid():
		_realm_flash_tween.kill()
	modulate = Color.WHITE
	_realm_flash_tween = create_tween()
	_realm_flash_tween.tween_property(self, "modulate", tint, 0.1).set_trans(Tween.TRANS_SINE)
	_realm_flash_tween.tween_property(self, "modulate", Color.WHITE, 0.4).set_trans(Tween.TRANS_SINE)

func _activate_nitro() -> void:
	is_nitro_active = true
	nitro_state_changed.emit(true)
	_apply_wheel_friction(_current_base_friction + nitro_traction_boost)
	if boost_particles:
		boost_particles.emitting = true
	if not is_instance_valid(nitro_flame):
		_ensure_nitro_visuals()
	if nitro_flame:
		nitro_flame.visible = true
	if nitro_sparks:
		nitro_sparks.emitting = true
	if nitro_burst:
		nitro_burst.visible = true
		nitro_burst.modulate.a = 1.0
		var tw := create_tween()
		if tw:
			tw.tween_property(nitro_burst, "modulate:a", 0.0, 0.18).from(1.0)
			tw.tween_callback(func(): if is_instance_valid(nitro_burst): nitro_burst.visible = false)
	if is_inside_tree() and nitro_audio and not nitro_audio.playing:
		nitro_audio.play()

	# Camera punch only (the cyan screen-flash overlay was removed): just for the vehicle
	# under active player control, so showcase/preview instances (e.g. the Garage/home-screen
	# display) never trigger it.
	if is_active:
		var cam := _get_follow_camera()
		if is_instance_valid(cam) and cam.has_method("trigger_nitro_punch"):
			cam.trigger_nitro_punch()

func _deactivate_nitro() -> void:
	if is_nitro_active:
		is_nitro_active = false
		nitro_state_changed.emit(false)
		_apply_wheel_friction(_current_base_friction)
		if boost_particles:
			boost_particles.emitting = false
		if nitro_flame:
			nitro_flame.visible = false
		if nitro_burst:
			nitro_burst.visible = false
		if nitro_sparks:
			nitro_sparks.emitting = false
		if nitro_audio and nitro_audio.playing:
			nitro_audio.stop()

func _check_pothole_assist(delta: float) -> void:
	if is_input_locked:
		_pothole_stuck_timer = 0.0
		if _pothole_hint_active:
			_pothole_hint_active = false
			pothole_assist_hint.emit(false)
		return
	var accel_input: float = Input.get_axis("brake_reverse", "accelerate")
	var is_trying_to_move: bool = accel_input > 0.1 or Input.get_action_strength("accelerate") > 0.1
	var is_struggling_speed: bool = absf(linear_velocity.x) < 45.0
	var is_tilted_up: bool = rotation < -0.12 or absf(rotation) > 0.18
	
	if is_grounded and is_trying_to_move and is_struggling_speed and is_tilted_up:
		_pothole_stuck_timer += delta
		if _pothole_stuck_timer >= 0.35 and not _pothole_hint_active:
			_pothole_hint_active = true
			pothole_assist_hint.emit(true)
	else:
		if _pothole_hint_active and (linear_velocity.x > 70.0 or not is_grounded or not is_trying_to_move):
			_pothole_hint_active = false
			pothole_assist_hint.emit(false)
		_pothole_stuck_timer = maxf(0.0, _pothole_stuck_timer - delta * 2.0)

func _reset_stunt_and_ascent_state() -> void:
	air_time = 0.0
	air_rotation_accum = 0.0
	_last_air_rotation = 0.0
	wheelie_time = 0.0
	is_heaven_ascent_active = false
	is_on_heaven_launch_ramp = false
	_heaven_ascent_time = 0.0
	_heaven_ramp_grace_timer = 0.0

func lock_vehicle() -> void:
	is_active = false
	is_nitro_requested = false
	_deactivate_nitro()
	_stop_effects()
	_reset_stunt_and_ascent_state()
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	set_deferred("freeze", true)
	if is_instance_valid(rear_wheel):
		rear_wheel.linear_velocity = Vector2.ZERO
		rear_wheel.angular_velocity = 0.0
		rear_wheel.set_deferred("freeze", true)
	if is_instance_valid(front_wheel):
		front_wheel.linear_velocity = Vector2.ZERO
		front_wheel.angular_velocity = 0.0
		front_wheel.set_deferred("freeze", true)

func unlock_vehicle() -> void:
	set_deferred("freeze", false)
	if is_instance_valid(rear_wheel):
		rear_wheel.set_deferred("freeze", false)
	if is_instance_valid(front_wheel):
		front_wheel.set_deferred("freeze", false)
	is_active = true
	if is_inside_tree() and engine_audio and not engine_audio.playing:
		engine_audio.play()

func set_active(active: bool) -> void:
	if active:
		unlock_vehicle()
	else:
		lock_vehicle()

func _check_ground_contact() -> void:
	var rear_contact: bool = (rear_wheel.contact_monitor and rear_wheel.get_contact_count() > 0) if rear_wheel else false
	var front_contact: bool = (front_wheel.contact_monitor and front_wheel.get_contact_count() > 0) if front_wheel else false
	is_grounded = rear_contact or front_contact

	# Detect wheel contact with the Normal->Heaven transition launch ramp
	var on_ramp := false
	if rear_wheel and rear_wheel.contact_monitor and rear_contact:
		for b in rear_wheel.get_colliding_bodies():
			if b is Node and (b as Node).is_in_group("heaven_launch_ramp"):
				on_ramp = true
				break
	if not on_ramp and front_wheel and front_wheel.contact_monitor and front_contact:
		for b in front_wheel.get_colliding_bodies():
			if b is Node and (b as Node).is_in_group("heaven_launch_ramp"):
				on_ramp = true
				break
	is_on_heaven_launch_ramp = on_ramp
	if on_ramp:
		_heaven_ramp_grace_timer = 0.16
	elif _heaven_ramp_grace_timer > 0.0:
		_heaven_ramp_grace_timer = maxf(0.0, _heaven_ramp_grace_timer - get_physics_process_delta_time())

	if is_heaven_ascent_active and is_grounded and _heaven_ascent_time > 0.35:
		end_heaven_ascent()
	
	# Detect hard landing thud + reward skillful flat two-wheel landing on Indian Roads
	if not was_grounded and is_grounded:
		var impact_y: float = _previous_linear_velocity.y
		if impact_y > 140.0:
			_play_landing_sound()
			var severity: float = clampf((impact_y - 140.0) / 300.0, 0.2, 1.0)
			hard_landed.emit(severity)
			_spawn_landing_dust(severity)
		if _indian_roads_hill_climb_active and air_time >= 0.35 and linear_velocity.x > 60.0:
			# Match vehicle pitch against the actual ground slope normal (works on hills, not just flat road).
			var slope_angle: float = 0.0
			if is_inside_tree():
				var space := get_world_2d().direct_space_state
				var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0.0, 96.0))
				q.collision_mask = 1
				q.exclude = [get_rid()]
				if is_instance_valid(rear_wheel):
					q.exclude.append(rear_wheel.get_rid())
				if is_instance_valid(front_wheel):
					q.exclude.append(front_wheel.get_rid())
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					var n: Vector2 = hit["normal"]
					slope_angle = atan2(n.x, -n.y)
			if absf(wrapf(rotation - slope_angle, -PI, PI)) < 0.28:
				var surge_bonus: float = clampf(air_time * 70.0, 30.0, 95.0)
				# Never aim the landing boost upward on an uphill face (prevents sky launch over the next crest).
				var surge_dir := transform.x.normalized()
				surge_dir.y = maxf(0.0, surge_dir.y)
				if surge_dir.length_squared() > 0.001:
					apply_central_impulse(surge_dir.normalized() * (surge_bonus * mass * 0.40))
				_spawn_landing_dust(0.32)

## Spawns the (previously unused) LandingDustEffect at the wheel contact point on a hard
## landing, with size/ring/opacity scaled continuously by impact severity: a light bounce
## gets a small poof, a hard slam gets a bigger cloud plus a ground ring.
func _spawn_landing_dust(severity: float) -> void:
	if _indian_roads_hill_climb_active:
		return
	var contact_point: Vector2 = global_position + Vector2(0, 26)
	if is_instance_valid(rear_wheel) and is_instance_valid(front_wheel):
		contact_point = (rear_wheel.global_position + front_wheel.global_position) * 0.5
	elif is_instance_valid(rear_wheel):
		contact_point = rear_wheel.global_position
	var dust_parent: Node = get_parent() if is_instance_valid(get_parent()) else get_tree().root
	var anim_name: String = "mushroom_cloud" if severity > 0.45 else "impact_poof"
	var eff_scale: float = lerpf(0.14, 0.3, severity)
	var with_ring: bool = severity > 0.65
	LandingDustEffectClass.spawn_at(dust_parent, contact_point, anim_name, eff_scale, with_ring, true)

func _track_stunts(delta: float) -> void:
	var rear_contact: bool = (rear_wheel.contact_monitor and rear_wheel.get_contact_count() > 0) if rear_wheel else false
	var front_contact: bool = (front_wheel.contact_monitor and front_wheel.get_contact_count() > 0) if front_wheel else false

	if not is_grounded:
		air_time += delta
		var delta_rot: float = wrapf(rotation - _last_air_rotation, -PI, PI)
		air_rotation_accum += delta_rot
		_last_air_rotation = rotation
		
		# Check completed 360 degree flips (TAU radians)
		if air_rotation_accum >= TAU * 0.95:
			air_rotation_accum -= TAU
			trick_performed.emit("Backflip", 20)
		elif air_rotation_accum <= -TAU * 0.95:
			air_rotation_accum += TAU
			trick_performed.emit("Frontflip", 20)
		wheelie_time = 0.0
	else:
		# Vehicle just landed from airborne
		if not was_grounded and is_active:
			if air_time >= 1.2:
				var air_reward: int = int(air_time * 10)
				airtime_landed.emit(air_time, air_reward)
			elif air_time >= 0.75 and absf(rotation) < 0.25:
				# Clean landing bonus when touching down flat after jump
				clean_landed.emit(5)
		
		air_time = 0.0
		air_rotation_accum = 0.0
		_last_air_rotation = rotation
		
		# Wheelie detection: rear wheel grounded, front wheel in the air, driving forward
		if rear_contact and not front_contact and linear_velocity.x > 50.0 and is_active:
			wheelie_time += delta
			if wheelie_time >= 1.0:
				wheelie_time = 0.0
				trick_performed.emit("Wheelie", 10)
		else:
			wheelie_time = 0.0

func _handle_input(delta: float) -> void:
	if is_input_locked:
		if is_landslide_sliding and not is_melting_in_lava:
			_drive_landslide_slide(delta)
		elif is_heaven_exit_falling:
			var target_rot: float = 0.08
			var rot_err: float = wrapf(target_rot - rotation, -PI, PI)
			angular_velocity = lerpf(angular_velocity, clampf(rot_err * 6.5, -3.2, 3.2), clampf(delta * 9.0, 0.0, 1.0))
		return

	var accel_input: float = Input.get_axis("brake_reverse", "accelerate")
	var tilt_input: float = Input.get_axis("tilt_left", "tilt_right")
	
	# Apply forward nitro thrust force along vehicle body local X
	if is_nitro_active:
		var thrust_vec: Vector2 = transform.x
		if not is_grounded:
			# When airborne, mitigate excessive downward thrust if vehicle is pitched nose-down
			if thrust_vec.y > 0.2:
				thrust_vec.y = 0.2
				thrust_vec = thrust_vec.normalized()
		apply_central_force(thrust_vec * nitro_boost_force)
		
		# Pitch stabilization during nitro thrust
		if is_grounded:
			var rear_contact: bool = rear_wheel and rear_wheel.get_contact_count() > 0
			var front_contact: bool = front_wheel and front_wheel.get_contact_count() > 0
			if rear_contact and not front_contact and rotation < -0.28:
				# Prevent excessive backward flip during nitro boost while still allowing a controlled wheelie
				apply_torque(clampf((-rotation - 0.24) * 42000.0, 0.0, 26000.0))
		else:
			# In air, stabilize extreme pitch angles under nitro (skip during gated Heaven climb)
			if not is_heaven_ascent_active and absf(rotation) > 0.35:
				apply_torque(-signf(rotation) * air_tilt_torque * 0.5)
	
	# Low fuel sputtering physical warning when tank < 15%
	var sputter_mult: float = 1.0
	if consumes_fuel and current_fuel < 15.0 and current_fuel > 0.0:
		sputter_mult = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
	
	var active_motor_torque: float = motor_torque * (nitro_torque_multiplier if is_nitro_active else 1.0)
	var active_max_speed: float = max_wheel_speed * (nitro_max_speed_multiplier if is_nitro_active else 1.0)
	var has_cap: bool = (_cruise_speed_cap_kmh > 0.0)
	var curr_kmh: float = get_speed_kmh()
	var cap_px_per_sec: float = (_cruise_speed_cap_kmh / 3.6) * 100.0 if has_cap else INF
	# In Indian Roads mode, keep tires hugging terrain crests with smooth downforce + gentle top-end drag.
	if _indian_roads_hill_climb_active:
		if is_grounded and _indian_state_roll_drag > 0.0 and linear_velocity.x > 35.0:
			var roll_drag: float = clampf(linear_velocity.x * mass * _indian_state_roll_drag * 0.42, 0.0, mass * 160.0)
			apply_central_force(-Vector2(roll_drag, 0.0))
		# Speed-sensitive aero downforce keeps the car glued to hills/rollers instead of flying off crests.
		if linear_velocity.x > 260.0 and not is_heaven_ascent_active:
			var df_ratio: float = clampf((linear_velocity.x - 260.0) / 700.0, 0.0, 1.4)
			var downforce: float = mass * (680.0 * df_ratio + 420.0 * df_ratio * df_ratio)
			apply_central_force(Vector2(0.0, downforce))
		# Smoothly cap upward catapult speed off steep crests / pothole lips (gravity pulls car right back onto tarmac).
		if not is_heaven_ascent_active and linear_velocity.y < -140.0:
			var excess_up: float = -linear_velocity.y - 140.0
			var hold_down: float = clampf(excess_up * mass * 16.0, 0.0, mass * 2600.0)
			apply_central_force(Vector2(0.0, hold_down))
		# Gentle aerodynamic cap around cruise speed so hills stay fast and exciting without launching into orbit.
		var aero_thresh_kmh: float = _cruise_speed_cap_kmh * 1.04
		if not is_nitro_active and curr_kmh > aero_thresh_kmh:
			var aero_excess: float = curr_kmh - aero_thresh_kmh
			var aero_force: float = clampf(aero_excess * mass * 36.0, 0.0, mass * 950.0)
			apply_central_force(-Vector2(aero_force * signf(linear_velocity.x), 0.0))
	elif has_cap and not is_nitro_active and is_grounded and linear_velocity.x > cap_px_per_sec:
		var excess_vx: float = linear_velocity.x - cap_px_per_sec
		var gov_force: float = clampf(excess_vx * mass * 5.2, 0.0, mass * 900.0)
		apply_central_force(-Vector2(gov_force, 0.0))
	if _hazard_drag_force > 0.0 and is_grounded and linear_velocity.x > 45.0:
		var h_drag: float = clampf(linear_velocity.x * mass * _hazard_drag_force * 0.45, 0.0, mass * 520.0)
		apply_central_force(-Vector2(h_drag, 0.0))
	if _hazard_steer_wobble > 0.0 and is_grounded and linear_velocity.length() > 40.0:
		_hazard_wobble_phase += delta * 14.0
		apply_torque(sin(_hazard_wobble_phase) * 9500.0 * _hazard_steer_wobble)

	if accel_input > 0.05:
		if consumes_fuel and current_fuel <= 0.0:
			# Out of fuel, cut off drive power
			pass
		else:
			# Hill Climb Racing-inspired rear-wheel-drive dominant torque delivery across all modes:
			# rear tyre bites strongly (1.25x), front wheel provides balanced assist (0.55x),
			# and rear spin headroom opens under steep climbs / loose ground / heavy throttle.
			var w_ref: float = maxf(absf(rear_wheel.angular_velocity) if rear_wheel else 0.0, absf(front_wheel.angular_velocity) if front_wheel else 0.0)
			var low_end_mult: float = lerpf(_low_end_torque_boost, 1.0, clampf(w_ref / maxf(1.0, active_max_speed), 0.0, 1.0))
			var cap_taper: float = 1.0
			if not is_nitro_active and has_cap:
				if _indian_roads_hill_climb_active:
					# Keep punchy climb torque below cruise speed, smoothly tapering above it.
					cap_taper = lerpf(0.32, 1.0, 1.0 - smoothstep(_cruise_speed_cap_kmh * 0.86, _cruise_speed_cap_kmh * 1.12, curr_kmh))
				elif curr_kmh <= _cruise_speed_cap_kmh:
					# Keep rear tyre actively driven on hills while gently feathering as speed reaches cruise cap
					cap_taper = lerpf(0.34, 1.0, smoothstep(0.0, 1.0, (_cruise_speed_cap_kmh - curr_kmh) / 3.2))
				else:
					cap_taper = clampf(((_cruise_speed_cap_kmh + 1.4) - curr_kmh) * 0.28, 0.0, 0.34)
			var effective_accel: float = accel_input * sputter_mult * low_end_mult * cap_taper
			var low_grip_or_climb: bool = (_hazard_grip_mult < 0.90) or is_nitro_active or (is_grounded and rotation < -0.14)
			var rear_max_speed: float = active_max_speed * (1.34 if low_grip_or_climb else 1.15)
			var rear_bias: float = 1.45 if _indian_roads_hill_climb_active else 1.34
			var front_bias: float = 0.42 if _indian_roads_hill_climb_active else 0.58
			if rear_wheel and rear_wheel.angular_velocity < rear_max_speed:
				var rear_factor: float = clampf((rear_max_speed - rear_wheel.angular_velocity) / (rear_max_speed * 0.14), 0.0, 1.0)
				rear_wheel.apply_torque(active_motor_torque * rear_bias * effective_accel * rear_factor)
			if front_wheel and front_wheel.angular_velocity < active_max_speed:
				var front_factor: float = clampf((active_max_speed - front_wheel.angular_velocity) / (active_max_speed * 0.14), 0.0, 1.0)
				front_wheel.apply_torque(active_motor_torque * front_bias * effective_accel * front_factor)

			var r_hit: bool = rear_wheel != null and rear_wheel.get_contact_count() > 0
			var f_hit: bool = front_wheel != null and front_wheel.get_contact_count() > 0
			var mass_scale: float = clampf(mass / 10.0, 0.55, 1.45)
			if _indian_roads_hill_climb_active:
				# Controlled weight-transfer wheelie lift: lively launch squat without turning the
				# front bumper into a sky-launch ramp on hill crests.
				if r_hit and is_grounded and not is_heaven_ascent_active:
					var wheelie_drive: float = clampf(accel_input * sputter_mult, 0.0, 1.0)
					var speed_fade: float = lerpf(1.0, 0.15, smoothstep(10.0, 30.0, curr_kmh))
					var target_wheelie: float = -0.26
					if rotation > target_wheelie:
						var lift_room: float = clampf((rotation - target_wheelie) / 0.26, 0.0, 1.0)
						apply_torque(-16000.0 * mass_scale * wheelie_drive * speed_fade * lift_room)
					elif rotation < -0.28 and not f_hit:
						apply_torque(clampf((-rotation - 0.26) * 58000.0 * mass_scale, 0.0, 36000.0 * mass_scale))
			else:
				# Physics-coupled launch weight transfer (controlled, brief front-wheel lift / wheelie):
				# Triggers ONLY while rear tyre is grounded under strong low/mid-speed acceleration
				# (or brief nitro burst), never continuously while cruising or airborne.
				var lift_speed_ceiling: float = 36.0 if is_nitro_active else 22.0
				var can_burst: bool = (curr_kmh < lift_speed_ceiling) and (_wheelie_burst_time < 1.05) and (rotation < 0.22)
				if not r_hit or curr_kmh < 5.0 or (r_hit and f_hit and curr_kmh > 18.0 and not is_nitro_active):
					if curr_kmh < 5.0:
						_wheelie_burst_time = 0.0
				if r_hit and is_grounded and not is_heaven_ascent_active and accel_input > 0.35 and front_wheel != null and can_burst:
					var throttle_strength: float = clampf((accel_input - 0.30) / 0.70, 0.0, 1.0)
					var speed_band: float = 1.0 - smoothstep(8.0, lift_speed_ceiling, curr_kmh)
					if is_nitro_active:
						speed_band = maxf(speed_band, 0.45 * (1.0 - smoothstep(26.0, 44.0, curr_kmh)))
					var burst_fade: float = 1.0 - smoothstep(0.55, 1.05, _wheelie_burst_time)
					var target_pitch: float = -0.21 if is_nitro_active else -0.17
					if rotation > target_pitch and speed_band > 0.02 and burst_fade > 0.02:
						_wheelie_burst_time += delta
						var angle_headroom: float = clampf((rotation - target_pitch) / 0.17, 0.0, 1.0)
						var lift_f: float = 7800.0 * mass_scale * throttle_strength * speed_band * burst_fade * angle_headroom * sputter_mult
						var up_dir: Vector2 = -transform.y
						front_wheel.apply_central_force(up_dir * lift_f)
						rear_wheel.apply_central_force(-up_dir * (lift_f * 0.60))
						apply_torque(-lift_f * 16.0)
				elif r_hit and not f_hit and rotation < -0.04 and not is_heaven_ascent_active:
					apply_torque(clampf((-rotation) * 34000.0 * mass_scale, 0.0, 22000.0 * mass_scale))
				if is_grounded and r_hit and not f_hit and rotation < -0.24 and linear_velocity.x > 18.0 and not is_heaven_ascent_active:
					apply_torque(clampf((-rotation - 0.22) * 64000.0 * mass_scale, 0.0, 42000.0 * mass_scale))
				
	elif accel_input < -0.05:
		_wheelie_burst_time = 0.0
		# Brake / Reverse
		var can_reverse: bool = allow_reverse and not is_reverse_blocked
		if rear_wheel:
			if rear_wheel.angular_velocity > 0.0:
				# Braking from forward motion
				var rear_brake_factor: float = clampf((active_max_speed * 0.5 + rear_wheel.angular_velocity) / (active_max_speed * 0.2), 0.0, 1.0)
				rear_wheel.apply_torque(brake_torque * accel_input * rear_brake_factor)
			elif can_reverse and rear_wheel.angular_velocity > -active_max_speed * 0.5:
				# Reversing backward with stronger reverse torque
				var rear_reverse_factor: float = clampf((active_max_speed * 0.5 + rear_wheel.angular_velocity) / (active_max_speed * 0.2), 0.0, 1.0)
				rear_wheel.apply_torque(reverse_torque * edge_guard_reverse_scale * accel_input * rear_reverse_factor)
		if front_wheel:
			if front_wheel.angular_velocity > 0.0:
				# Braking from forward motion
				var front_brake_factor: float = clampf((active_max_speed * 0.5 + front_wheel.angular_velocity) / (active_max_speed * 0.2), 0.0, 1.0)
				front_wheel.apply_torque(brake_torque * 0.75 * accel_input * front_brake_factor)
			elif can_reverse and front_wheel.angular_velocity > -active_max_speed * 0.5:
				# Reversing backward with stronger reverse torque
				var front_reverse_factor: float = clampf((active_max_speed * 0.5 + front_wheel.angular_velocity) / (active_max_speed * 0.2), 0.0, 1.0)
				front_wheel.apply_torque(reverse_torque * edge_guard_reverse_scale * 0.75 * accel_input * front_reverse_factor)
		# Braking levels a wheelie crisply by pitching nose forward toward the slope.
		if _indian_roads_hill_climb_active and is_grounded and rotation < -0.08:
			var nose_drop_scale: float = clampf(mass / 10.0, 0.55, 1.45)
			apply_torque(clampf((-rotation) * 52000.0 * nose_drop_scale, 0.0, 38000.0 * nose_drop_scale) * absf(accel_input))
	else:
		_wheelie_burst_time = 0.0
		# Smooth front-wheel settle back to road when throttle is released after a wheelie
		if is_grounded and not is_heaven_ascent_active and rear_wheel != null and front_wheel != null:
			if rear_wheel.get_contact_count() > 0 and front_wheel.get_contact_count() == 0 and rotation < -0.03:
				var settle_scale: float = clampf(mass / 10.0, 0.55, 1.45)
				apply_torque(clampf((-rotation) * 38000.0 * settle_scale, 0.0, 22000.0 * settle_scale))
	
	# Air rotation and flip control
	# In Indian Roads, either dedicated tilt keys OR Gas/Brake pedals pitch the car cleanly
	# (classic two-pedal balance on both desktop and mobile touch buttons).
	# Gas (accel > 0) = nose UP / backflip (-rotation); Brake (accel < 0) = nose DOWN / frontflip (+rotation).
	var eff_pitch: float = tilt_input
	if _indian_roads_hill_climb_active and absf(eff_pitch) < 0.05 and absf(accel_input) > 0.05:
		eff_pitch = -accel_input
	elif _indian_roads_hill_climb_active and absf(tilt_input) > 0.05 and is_equal_approx(tilt_input, accel_input):
		# project.godot maps accelerate==tilt_right (D/Right) and brake==tilt_left (A/Left):
		# invert for authentic Gas=nose-UP / Brake=nose-DOWN balance.
		eff_pitch = -tilt_input

	var eff_air_torque: float = air_tilt_torque * _active_air_tilt_scale
	var eff_max_ang_vel: float = _active_max_air_ang_vel
	var suppress_accel_coupled_nose_dive: bool = (is_on_heaven_launch_ramp or _heaven_ramp_grace_timer > 0.0 or is_heaven_ascent_active) and accel_input > 0.05 and tilt_input > 0.05
	if not is_grounded:
		if is_heaven_ascent_active:
			_heaven_ascent_time += delta
			if tilt_input < -0.1:
				var can_spin_back: bool = angular_velocity > -max_air_angular_velocity
				if can_spin_back:
					apply_torque(air_tilt_torque * tilt_input)
			elif linear_velocity.y < 140.0:
				var vel_angle: float = atan2(linear_velocity.y, maxf(linear_velocity.x, 220.0))
				var climb_target: float = clampf(vel_angle - 0.16, -0.78, -0.26)
				var climb_err: float = wrapf(climb_target - rotation, -PI, PI)
				angular_velocity = lerpf(angular_velocity, clampf(climb_err * 5.0, -2.2, 2.2), clampf(delta * 6.0, 0.0, 1.0))
			else:
				var land_target: float = clampf(atan2(linear_velocity.y, maxf(linear_velocity.x, 320.0)) * 0.22, -0.08, 0.16)
				var land_err: float = wrapf(land_target - rotation, -PI, PI)
				angular_velocity = lerpf(angular_velocity, clampf(land_err * 4.5, -2.5, 2.5), clampf(delta * 5.0, 0.0, 1.0))
		elif absf(eff_pitch) > 0.08 and not suppress_accel_coupled_nose_dive:
			if _indian_roads_hill_climb_active:
				# Mass-consistent angular acceleration so bikes, hatchbacks, and heavy trucks
				# all share crisp, predictable two-pedal balance (lighter rigs stay slightly snappier).
				var agility: float = clampf(lerpf(1.22, 0.88, (mass - 5.0) / 7.0), 0.84, 1.25)
				var target_w: float = signf(eff_pitch) * eff_max_ang_vel * agility
				var ang_accel: float = 8.5 * agility * absf(eff_pitch)
				angular_velocity = move_toward(angular_velocity, target_w, ang_accel * delta)
			else:
				var can_spin: bool = (eff_pitch > 0.0 and angular_velocity < eff_max_ang_vel) or (eff_pitch < 0.0 and angular_velocity > -eff_max_ang_vel)
				if can_spin:
					apply_torque(eff_air_torque * eff_pitch)
				else:
					angular_velocity = lerpf(angular_velocity, signf(eff_pitch) * eff_max_ang_vel, 5.0 * delta)
		elif _indian_roads_hill_climb_active:
			# Grounded crest tracking: keep nose aligned gently along flight path so small hops land smoothly on both wheels.
			angular_velocity = lerpf(angular_velocity, 0.0, 2.2 * delta)
			var vel_tilt: float = clampf(atan2(linear_velocity.y, maxf(linear_velocity.x, 180.0)) * 0.45, -0.35, 0.35)
			var err: float = wrapf(vel_tilt - rotation, -PI, PI)
			angular_velocity += clampf(err * 5.0, -2.6, 2.6) * delta
		else:
			angular_velocity = lerpf(angular_velocity, 0.0, airborne_angular_damping * delta)
			var upright_error: float = wrapf(-rotation, -PI, PI)
			angular_velocity += clampf(upright_error * 4.0, -3.0, 3.0) * delta
	elif absf(tilt_input) > 0.1 and not suppress_accel_coupled_nose_dive:
		# Subtle ground pitch assist (respects inverted Gas=back / Brake=forward on Indian Roads)
		var g_pitch: float = eff_pitch if _indian_roads_hill_climb_active else tilt_input
		apply_torque(eff_air_torque * 0.22 * g_pitch)

func _update_struts() -> void:
	var rear_mount := Vector2(-36, 4)
	var front_mount := Vector2(41, 4)
	if rear_strut_mount:
		rear_mount = rear_strut_mount.position
	elif name == "MonsterTruck":
		rear_mount = Vector2(-42, 6)
	elif name == "DuneBuggy":
		rear_mount = Vector2(-38, 4)

	if front_strut_mount:
		front_mount = front_strut_mount.position
	elif name == "MonsterTruck":
		front_mount = Vector2(47, 6)
	elif name == "DuneBuggy":
		front_mount = Vector2(38, 4)

	# Visual suspension: struts run from the (visually lifted/tilted) body mount to the
	# DRAWN wheel position, so they always connect body and wheel. Render-only.
	rear_mount = _vis_body_point(rear_mount)
	front_mount = _vis_body_point(front_mount)

	if rear_strut and rear_wheel:
		var local_rear: Vector2 = _vis_rear_local if _vis_ready else to_local(rear_wheel.global_position)
		_rear_strut_pts[0] = rear_mount
		_rear_strut_pts[1] = local_rear
		rear_strut.points = _rear_strut_pts
		if is_instance_valid(_rear_shock):
			_rear_shock.position = (rear_mount + local_rear) * 0.5
			_rear_shock.rotation = (local_rear - rear_mount).angle() - PI * 0.5
			var dist: float = rear_mount.distance_to(local_rear)
			_rear_shock.scale = Vector2(0.12, clampf(dist / 140.0, 0.08, 0.22))

	if front_strut and front_wheel:
		var local_front: Vector2 = _vis_front_local if _vis_ready else to_local(front_wheel.global_position)
		_front_strut_pts[0] = front_mount
		_front_strut_pts[1] = local_front
		front_strut.points = _front_strut_pts
		if is_instance_valid(_front_shock):
			_front_shock.position = (front_mount + local_front) * 0.5
			_front_shock.rotation = (local_front - front_mount).angle() - PI * 0.5
			var dist: float = front_mount.distance_to(local_front)
			_front_shock.scale = Vector2(0.12, clampf(dist / 140.0, 0.08, 0.22))

func _apply_suspension_damping() -> void:
	# Hydraulic coilover velocity damper + lateral axle control along chassis axes.
	# Uses equal-and-opposite wheel/chassis forces so airborne arcs keep zero net impulse
	# while compression/rebound shocks settle smoothly without pogo bounce or chassis tremor.
	var fwd: Vector2 = transform.x.normalized()
	var down: Vector2 = transform.y.normalized()
	var pairs := [
		[rear_wheel, _initial_rear_wheel_offset],
		[front_wheel, _initial_front_wheel_offset],
	]
	for pair in pairs:
		var w: RigidBody2D = pair[0] as RigidBody2D
		if not is_instance_valid(w):
			continue
		var mount_local: Vector2 = pair[1] as Vector2
		var mount_offset_world: Vector2 = transform.basis_xform(mount_local)
		var mount_vel: Vector2 = linear_velocity + Vector2(-angular_velocity * mount_offset_world.y, angular_velocity * mount_offset_world.x)
		var rel_vel: Vector2 = w.linear_velocity - mount_vel
		var v_vert: float = rel_vel.dot(down)
		var v_lat: float = rel_vel.dot(fwd)
		var local_disp: Vector2 = to_local(w.global_position) - mount_local
		var damp_v: float = _active_comp_damping if v_vert < 0.0 else _active_rebound_damping
		var f_vert: float = clampf(-v_vert * w.mass * damp_v - local_disp.y * w.mass * _active_vert_spring, -11000.0, 11000.0)
		var f_lat: float = clampf(-v_lat * w.mass * _active_lat_damping - local_disp.x * w.mass * 145.0, -10000.0, 10000.0)
		var total_f: Vector2 = down * f_vert + fwd * f_lat
		w.apply_central_force(total_f)
		apply_force(-total_f, mount_offset_world)

func _enforce_wheel_attachment_safety() -> void:
	# Unbreakable safety constraint: prevent physics solver exploding beyond _active_wheel_clamp px under extreme shock
	if rear_wheel:
		var current_r_local: Vector2 = to_local(rear_wheel.global_position)
		var r_drift: float = current_r_local.distance_to(_initial_rear_wheel_offset)
		if r_drift > _active_wheel_clamp:
			var corrected_local: Vector2 = _initial_rear_wheel_offset + (current_r_local - _initial_rear_wheel_offset).limit_length(_active_wheel_clamp)
			var corrected_global: Vector2 = to_global(corrected_local)
			rear_wheel.global_position = corrected_global
			PhysicsServer2D.body_set_state(rear_wheel.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(rear_wheel.rotation, corrected_global))
	if front_wheel:
		var current_f_local: Vector2 = to_local(front_wheel.global_position)
		var f_drift: float = current_f_local.distance_to(_initial_front_wheel_offset)
		if f_drift > _active_wheel_clamp:
			var corrected_local: Vector2 = _initial_front_wheel_offset + (current_f_local - _initial_front_wheel_offset).limit_length(_active_wheel_clamp)
			var corrected_global: Vector2 = to_global(corrected_local)
			front_wheel.global_position = corrected_global
			PhysicsServer2D.body_set_state(front_wheel.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(front_wheel.rotation, corrected_global))

func _update_particles() -> void:
	var accel_input: float = 0.0 if is_input_locked else Input.get_axis("brake_reverse", "accelerate")
	var is_accelerating: bool = accel_input > 0.05 and (not consumes_fuel or current_fuel > 0.0)
	
	if exhaust_particles:
		exhaust_particles.emitting = is_accelerating
	
	if rear_dust:
		var wheel_spinning: bool = rear_wheel and absf(rear_wheel.angular_velocity) > 6.5
		rear_dust.emitting = is_grounded and ((is_accelerating and wheel_spinning) or absf(rear_wheel.angular_velocity if rear_wheel else 0.0) > 12.0 or linear_velocity.length() > 35.0)

	# Distinct skid dust puff: reuses the exact same hard-braking / wheel-spin conditions
	# that already drive SkidAudio, so the visual and audio skid cues trigger in lockstep.
	var is_braking_hard: bool = accel_input < -0.15 and is_grounded and linear_velocity.length() > 60.0
	var is_wheel_spinning_in_place: bool = is_grounded and rear_wheel and absf(rear_wheel.angular_velocity) > 40.0 and linear_velocity.length() < 70.0
	if (is_braking_hard or is_wheel_spinning_in_place) and is_active:
		_ensure_skid_dust()
		if _skid_dust:
			_skid_dust.emitting = true
	elif is_instance_valid(_skid_dust):
		_skid_dust.emitting = false

## Lazily creates a dedicated skid-dust puff emitter, separate from the continuous rolling
## RearDust, so a hard-braking skid reads as a distinctly punchier burst of ground debris.
func _ensure_skid_dust() -> void:
	if is_instance_valid(_skid_dust):
		return
	var anchor_pos: Vector2 = Vector2(-35, 28)
	if rear_wheel_mount:
		anchor_pos = rear_wheel_mount.position + Vector2(0, 20)
	var puff := CPUParticles2D.new()
	puff.name = "SkidDustPuff"
	puff.position = anchor_pos
	puff.emitting = false
	puff.amount = 16
	puff.lifetime = 0.45
	puff.texture = load("res://assets/vehicles/effects/dust_effects/ground_movement_dust/ground_dust_01.png")
	puff.direction = Vector2(-1, -0.25)
	puff.spread = 40.0
	puff.gravity = Vector2(0, 70)
	puff.initial_velocity_min = 55.0
	puff.initial_velocity_max = 120.0
	puff.scale_amount_min = 0.1
	puff.scale_amount_max = 0.26
	puff.color = Color(0.8, 0.72, 0.58, 0.85)
	add_child(puff)
	_skid_dust = puff

## Modulate engine pitch (RPM) dynamically based on wheel angular velocity and throttle
func _update_audio(delta: float) -> void:
	if engine_audio:
		if is_inside_tree() and not engine_audio.playing and is_active:
			engine_audio.play()
		
		var rear_ratio: float = absf(rear_wheel.angular_velocity) / max_wheel_speed if rear_wheel else 0.0
		var front_ratio: float = absf(front_wheel.angular_velocity) / max_wheel_speed if front_wheel else 0.0
		var wheel_speed_ratio: float = clampf(maxf(rear_ratio, front_ratio), 0.0, 1.0)
		var throttle_ratio: float = 0.0 if is_input_locked else clampf(Input.get_action_strength("accelerate"), 0.0, 1.0)
		
		# Blend physical wheel speed with throttle response for authentic revving
		var speed_ratio: float = clampf((wheel_speed_ratio * 0.65) + (throttle_ratio * 0.35), 0.0, 1.0)
		var target_pitch: float = lerpf(0.8, 2.2, speed_ratio)
		if is_nitro_active:
			target_pitch = maxf(target_pitch, 2.4)
		engine_audio.pitch_scale = lerpf(engine_audio.pitch_scale, target_pitch, 12.0 * delta)
	
	# Tire Skid / Screech audio
	if skid_audio:
		var accel_input: float = 0.0 if is_input_locked else Input.get_axis("brake_reverse", "accelerate")
		var is_braking_hard: bool = accel_input < -0.15 and is_grounded and linear_velocity.length() > 60.0
		var is_wheel_spinning: bool = is_grounded and rear_wheel and absf(rear_wheel.angular_velocity) > 40.0 and linear_velocity.length() < 70.0
		
		if (is_braking_hard or is_wheel_spinning) and is_active:
			if is_inside_tree() and not skid_audio.playing:
				skid_audio.play()
			skid_audio.volume_db = lerpf(skid_audio.volume_db, -6.0, 10.0 * delta)
		else:
			skid_audio.volume_db = lerpf(skid_audio.volume_db, -80.0, 10.0 * delta)
			if skid_audio.volume_db < -50.0 and skid_audio.playing:
				skid_audio.stop()

func _play_landing_sound() -> void:
	if is_inside_tree() and landing_audio and not landing_audio.playing:
		landing_audio.play()

func _stop_effects() -> void:
	_deactivate_nitro()
	if exhaust_particles:
		exhaust_particles.emitting = false
	if rear_dust:
		rear_dust.emitting = false
	if engine_audio and engine_audio.playing:
		engine_audio.stop()
	if skid_audio and skid_audio.playing:
		skid_audio.stop()

func _on_crash_detector_body_entered(body: Node) -> void:
	if not is_active or is_input_locked or is_landslide_sliding or is_melting_in_lava or is_heaven_exit_falling:
		return
	if body == self or body == rear_wheel or body == front_wheel:
		return
	
	is_active = false
	air_time = 0.0
	air_rotation_accum = 0.0
	wheelie_time = 0.0
	_stop_effects()
	crashed.emit()

# --- UPGRADE SYSTEM HELPERS ---

## Recalculates effective physics variables from base values and current upgrade tiers
func _recalculate_upgrades() -> void:
	# 1. Engine Power: +20% torque and +12% top speed per level (scaled by active mode profile)
	motor_torque = base_motor_torque * _accel_pace_scale * (1.0 + (engine_level - 1) * 0.20)
	brake_torque = base_brake_torque * (1.0 + (engine_level - 1) * 0.15)
	reverse_torque = base_reverse_torque * (1.0 + (engine_level - 1) * 0.15) * reverse_torque_scale
	max_wheel_speed = base_max_wheel_speed * _speed_pace_scale * (1.0 + (engine_level - 1) * 0.12)
	
	# 2. Tire Grip: +22% friction per level + hill-climb grip multiplier
	var eff_friction: float = base_wheel_friction * _hill_grip_scale * (1.0 + (grip_level - 1) * 0.22)
	_current_base_friction = eff_friction
	_apply_wheel_friction(_current_base_friction + (nitro_traction_boost if is_nitro_active else 0.0))
	
	# 3. Suspension: firmer damping, maintains aligned joint travel across upgrade tiers
	var eff_softness: float = clampf(0.16 - (suspension_level - 1) * 0.015, 0.08, 0.18) if _indian_roads_hill_climb_active else clampf(base_suspension_softness - (suspension_level - 1) * 0.005, 0.03, 0.11)
	if rear_joint:
		rear_joint.softness = eff_softness
	if front_joint:
		front_joint.softness = eff_softness
	
	# 4. Fuel Tank Capacity: +25% capacity per level
	var old_max: float = max_fuel if max_fuel > 0.0 else base_max_fuel
	max_fuel = base_max_fuel * (1.0 + (fuel_tank_level - 1) * 0.25)
	if old_max > 0.0:
		current_fuel = minf(max_fuel, current_fuel * (max_fuel / old_max))
	else:
		current_fuel = max_fuel

func _apply_wheel_friction(friction_val: float) -> void:
	# PERF: mutate the pre-cached unique physics materials instead of duplicating every call
	var final_fric: float = maxf(0.18, friction_val * _hazard_grip_mult * _rain_grip_mult)
	if _rear_phys_mat:
		_rear_phys_mat.friction = final_fric
	elif rear_wheel and rear_wheel.physics_material_override:
		rear_wheel.physics_material_override = rear_wheel.physics_material_override.duplicate()
		rear_wheel.physics_material_override.friction = final_fric
	if _front_phys_mat:
		_front_phys_mat.friction = final_fric
	elif front_wheel and front_wheel.physics_material_override:
		front_wheel.physics_material_override = front_wheel.physics_material_override.duplicate()
		front_wheel.physics_material_override.friction = final_fric


## Smoothly applies wet-road grip loss from active rain/puddles without interfering with hazard zones.
func set_rain_wetness(intensity: float = 0.0) -> void:
	var clamped := clampf(intensity, 0.0, 1.0)
	var new_grip := lerpf(1.0, 0.78, clamped)
	var changed := absf(new_grip - _rain_grip_mult) > 0.01
	_rain_wetness = clamped
	_rain_grip_mult = new_grip
	if changed:
		_apply_wheel_friction(_current_base_friction + (nitro_traction_boost if is_nitro_active else 0.0))


## Applies temporary surface grip/drag/steer wobble from road hazards (waterlogging, sand, gravel, dust gusts).
## Passing defaults (1.0, 0.0, 0.0) cleanly restores normal traction. Zero effect when never called.
func set_hazard_surface_modifier(grip_mult: float = 1.0, drag_force: float = 0.0, steer_wobble: float = 0.0) -> void:
	var new_grip := clampf(grip_mult, 0.30, 1.25)
	var new_drag := clampf(drag_force, 0.0, 4.0)
	var new_wobble := clampf(steer_wobble, 0.0, 2.0)
	var changed := absf(new_grip - _hazard_grip_mult) > 0.01
	_hazard_grip_mult = new_grip
	_hazard_drag_force = new_drag
	_hazard_steer_wobble = new_wobble
	if changed:
		_apply_wheel_friction(_current_base_friction + (nitro_traction_boost if is_nitro_active else 0.0))


## Applies a controlled physics bump and speed reduction on non-fatal obstacle hits.
func apply_hazard_bump(delta_vx: float, delta_vy: float) -> void:
	if not is_active:
		return
	var impulse := Vector2(delta_vx, delta_vy)
	apply_central_impulse(impulse * mass * 0.48)

## Returns dictionary containing current upgrade levels and calculated effective stats
func get_stats() -> Dictionary:
	var curr_friction: float = base_wheel_friction
	if rear_wheel and rear_wheel.physics_material_override:
		curr_friction = rear_wheel.physics_material_override.friction
	
	var curr_softness: float = base_suspension_softness
	if rear_joint:
		curr_softness = rear_joint.softness
	
	return {
		"engine_power": {
			"level": engine_level,
			"motor_torque": motor_torque,
			"max_wheel_speed": max_wheel_speed,
			"multiplier": 1.0 + (engine_level - 1) * 0.20
		},
		"tire_grip": {
			"level": grip_level,
			"friction": curr_friction,
			"multiplier": 1.0 + (grip_level - 1) * 0.22
		},
		"suspension": {
			"level": suspension_level,
			"softness": curr_softness,
			"multiplier": 1.0 + (suspension_level - 1) * 0.15
		},
		"fuel_tank": {
			"level": fuel_tank_level,
			"max_fuel": max_fuel,
			"multiplier": 1.0 + (fuel_tank_level - 1) * 0.25
		}
	}

## Applies a tier upgrade (1 to 5) to the specified stat
func apply_upgrade(stat_name: String, level: int) -> void:
	var target_level: int = clampi(level, 1, 5)
	var key: String = stat_name.to_lower().strip_edges()
	var canonical_name: String = ""
	
	match key:
		"engine", "engine_power", "engine power":
			engine_level = target_level
			canonical_name = "engine_power"
		"tire", "tire_grip", "grip", "tire grip":
			grip_level = target_level
			canonical_name = "tire_grip"
		"suspension", "suspension_dampening", "suspension dampening":
			suspension_level = target_level
			canonical_name = "suspension"
		"fuel", "fuel_tank", "fuel_capacity", "fuel tank", "fuel tank capacity":
			fuel_tank_level = target_level
			canonical_name = "fuel_tank"
		_:
			push_warning("VehicleController: Unknown upgrade stat name '%s'" % stat_name)
			return
	
	_recalculate_upgrades()
	upgraded.emit(canonical_name, target_level)

## Serializes current upgrade levels into a Dictionary for SaveManager persistence
func serialize_upgrades() -> Dictionary:
	return {
		"engine_level": engine_level,
		"grip_level": grip_level,
		"suspension_level": suspension_level,
		"fuel_tank_level": fuel_tank_level
	}

## Restores upgrade levels from a Dictionary provided by SaveManager
func deserialize_upgrades(data: Dictionary) -> void:
	if data.has("engine_level"):
		engine_level = clampi(int(data["engine_level"]), 1, 5)
	if data.has("grip_level"):
		grip_level = clampi(int(data["grip_level"]), 1, 5)
	if data.has("suspension_level"):
		suspension_level = clampi(int(data["suspension_level"]), 1, 5)
	if data.has("fuel_tank_level"):
		fuel_tank_level = clampi(int(data["fuel_tank_level"]), 1, 5)
	_recalculate_upgrades()

func consume_fuel(amount: float) -> void:
	if not consumes_fuel:
		return
	if current_fuel <= 0.0:
		return
	current_fuel = maxf(0.0, current_fuel - amount)
	fuel_changed.emit(current_fuel, max_fuel)

func refuel(amount: float) -> void:
	current_fuel = clampf(current_fuel + amount, 0.0, max_fuel)
	fuel_changed.emit(current_fuel, max_fuel)

func refill_nitro(amount: float = 50.0) -> void:
	current_nitro = clampf(current_nitro + amount, 0.0, max_nitro)
	_last_nitro_pct_emitted = int((current_nitro / max_nitro) * 100.0) if max_nitro > 0.0 else 0
	nitro_changed.emit(current_nitro, max_nitro)

## Sets nitro energy directly (clamped to [0, max_nitro]) and syncs HUD/state.
func set_nitro_amount(amount: float) -> void:
	current_nitro = clampf(amount, 0.0, max_nitro)
	_nitro_cooldown_timer = 0.0
	_last_nitro_pct_emitted = int((current_nitro / max_nitro) * 100.0) if max_nitro > 0.0 else 0
	if current_nitro <= 0.0:
		is_nitro_requested = false
		_deactivate_nitro()
	nitro_changed.emit(current_nitro, max_nitro)

func get_speed_kmh() -> float:
	return (linear_velocity.length() / 100.0) * 3.6

func reset_vehicle(at_position: Vector2) -> void:
	is_active = true
	set_input_locked(false)
	edge_guard_reverse_scale = 1.0
	_hazard_grip_mult = 1.0
	_rain_wetness = 0.0
	_rain_grip_mult = 1.0
	_hazard_drag_force = 0.0
	_hazard_steer_wobble = 0.0
	_hazard_wobble_phase = 0.0
	is_landslide_sliding = false
	is_melting_in_lava = false
	is_heaven_exit_falling = false
	clear_lava_melt_vfx(true)
	freeze = false
	if is_instance_valid(rear_wheel):
		rear_wheel.freeze = false
	if is_instance_valid(front_wheel):
		front_wheel.freeze = false
	current_fuel = max_fuel
	current_nitro = max_nitro
	is_nitro_requested = false
	_nitro_cooldown_timer = 0.0
	_deactivate_nitro()
	_pothole_stuck_timer = 0.0
	_pothole_hint_active = false
	_reset_stunt_and_ascent_state()
	fuel_changed.emit(current_fuel, max_fuel)
	nitro_changed.emit(current_nitro, max_nitro)
	pothole_assist_hint.emit(false)
	
	global_position = at_position
	rotation = 0.0
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	
	var chassis_transform := Transform2D(0.0, at_position)
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, chassis_transform)
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, 0.0)
	
	if rear_wheel:
		rear_wheel.position = _initial_rear_wheel_offset
		rear_wheel.rotation = 0.0
		rear_wheel.linear_velocity = Vector2.ZERO
		rear_wheel.angular_velocity = 0.0
		var rear_transform := Transform2D(0.0, at_position + _initial_rear_wheel_offset)
		PhysicsServer2D.body_set_state(rear_wheel.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, rear_transform)
		PhysicsServer2D.body_set_state(rear_wheel.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		PhysicsServer2D.body_set_state(rear_wheel.get_rid(), PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, 0.0)
		
	if front_wheel:
		front_wheel.position = _initial_front_wheel_offset
		front_wheel.rotation = 0.0
		front_wheel.linear_velocity = Vector2.ZERO
		front_wheel.angular_velocity = 0.0
		var front_transform := Transform2D(0.0, at_position + _initial_front_wheel_offset)
		PhysicsServer2D.body_set_state(front_wheel.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, front_transform)
		PhysicsServer2D.body_set_state(front_wheel.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		PhysicsServer2D.body_set_state(front_wheel.get_rid(), PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, 0.0)
	reset_physics_interpolation()
	if is_instance_valid(rear_wheel):
		rear_wheel.reset_physics_interpolation()
	if is_instance_valid(front_wheel):
		front_wheel.reset_physics_interpolation()
	
	_update_wheel_visuals()
	_update_struts()
	var driver_motion := VehicleDriverRig.get_motion(self)
	if is_instance_valid(driver_motion):
		driver_motion.reset_motion()
	
	if is_inside_tree() and engine_audio and not engine_audio.playing:
		engine_audio.play()
	if skid_audio and skid_audio.playing:
		skid_audio.stop()

# =========================================================================
# VISUAL SUSPENSION (render-only — car physics is NOT changed)
# The physics wheels hang on soft PinJoint2Ds, so they drift relative to the chassis
# (measured: up to ~18 px sideways and ~29 px up into the body on landings). The baked
# body art cannot follow that, so wheels looked detached / pushed into the body.
# This only re-positions SPRITES each frame:
#  * sideways drift  -> the drawn wheel stays under its mount (±visual_wheel_slide px)
#  * up/down         -> the drawn wheel stays where the physics wheel is (on the ground),
#                       with a small visible suspension travel; anything beyond that is
#                       absorbed by gently lifting/tilting the drawn body (body art, driver,
#                       exhaust, nitro effects), so wheels never sink into the ground.
# Wheel RigidBodies, joints, collision shapes, forces and the chassis are untouched.
# =========================================================================

@export_group("Visual Suspension (render only)")
## Max sideways offset (px) of a drawn wheel from its mount.
@export var visual_wheel_slide: float = 3.5
## Visible suspension travel (px): how far a drawn wheel may move up into / down away from the body.
@export var visual_travel_up: float = 12.0
@export var visual_travel_down: float = 10.0
## Max distance (px) the drawn body may be lifted/lowered to keep the wheels attached.
@export var visual_body_max_offset: float = 20.0

const _BODY_VISUAL_NODES: Array[String] = ["BodySprite", "DriverSprite", "ExhaustPipe", "ExhaustParticles", "BoostParticles", "NitroFlame", "NitroBurst", "NitroSparks"]

var _vis_ready: bool = false
var _vis_body_base: Dictionary = {}  # Node2D -> [base position, base rotation]
var _vis_pivot: Vector2 = Vector2.ZERO
var _vis_body_shift: float = 0.0
var _vis_body_tilt: float = 0.0
var _vis_rear_local: Vector2 = Vector2.ZERO
var _vis_front_local: Vector2 = Vector2.ZERO

## Maps a chassis-local point on the body to where it is currently DRAWN (lift + tilt).
func _vis_body_point(p: Vector2) -> Vector2:
	if not _vis_ready:
		return p
	return (p - _vis_pivot).rotated(_vis_body_tilt) + _vis_pivot + Vector2(0.0, _vis_body_shift)

## Part of a wheel's vertical offset that is beyond the visible suspension travel.
func _vis_excess(dy: float) -> float:
	if dy < -visual_travel_up:
		return dy + visual_travel_up
	if dy > visual_travel_down:
		return dy - visual_travel_down
	return 0.0

func _vis_place_wheel_sprites(wheel: RigidBody2D, local_pos: Vector2) -> void:
	var target := to_global(local_pos)
	for child in wheel.get_children():
		if child is Node2D and not (child is CollisionShape2D or child is CollisionPolygon2D):
			(child as Node2D).global_position = target

func _update_wheel_visuals(delta: float = 0.0) -> void:
	if not is_instance_valid(rear_wheel):
		return
	var first_init := not _vis_ready
	if not _vis_ready:
		for n in _BODY_VISUAL_NODES:
			var node := get_node_or_null(n) as Node2D
			if node:
				_vis_body_base[node] = [node.position, node.rotation]
		_vis_ready = true

	var rm: Vector2 = _initial_rear_wheel_offset
	var fm: Vector2 = _initial_front_wheel_offset
	var has_front := is_instance_valid(front_wheel)

	var dr: Vector2 = to_local(rear_wheel.global_position) - rm
	var er: float = _vis_excess(dr.y)
	var er_c: float = clampf(er, -visual_body_max_offset, visual_body_max_offset)
	var df := Vector2.ZERO
	var ef := 0.0
	var ef_c := 0.0
	if has_front:
		df = to_local(front_wheel.global_position) - fm
		ef = _vis_excess(df.y)
		ef_c = clampf(ef, -visual_body_max_offset, visual_body_max_offset)

	var target_pivot: Vector2 = (rm + fm) * 0.5 if has_front else rm
	var target_shift: float = ((er_c + ef_c) * 0.5) if has_front else er_c
	var target_tilt: float = atan2(ef_c - er_c, maxf(1.0, fm.x - rm.x)) if has_front else 0.0

	var smooth_a: float = 1.0 if (first_init or delta <= 0.0) else (1.0 - exp(-36.0 * delta))
	_vis_pivot = target_pivot
	_vis_body_shift = lerpf(_vis_body_shift, target_shift, smooth_a)
	_vis_body_tilt = lerpf(_vis_body_tilt, target_tilt, smooth_a)

	for node in _vis_body_base.keys():
		if is_instance_valid(node):
			var base: Array = _vis_body_base[node]
			node.position = _vis_body_point(base[0])
			node.rotation = base[1] + _vis_body_tilt

	# Drawn wheels stay anchored cleanly under their mount without entering the body, while rotation mirrors Physics RearWheel/FrontWheel.
	var rmv := _vis_body_point(rm)
	var rear_target := Vector2(rmv.x + clampf(dr.x, -visual_wheel_slide, visual_wheel_slide), rmv.y + (dr.y - er))
	_vis_rear_local = rear_target if smooth_a >= 0.999 else _vis_rear_local.lerp(rear_target, smooth_a)
	_vis_place_wheel_sprites(rear_wheel, _vis_rear_local)
	if has_front:
		var fmv := _vis_body_point(fm)
		var front_target := Vector2(fmv.x + clampf(df.x, -visual_wheel_slide, visual_wheel_slide), fmv.y + (df.y - ef))
		_vis_front_local = front_target if smooth_a >= 0.999 else _vis_front_local.lerp(front_target, smooth_a)
		_vis_place_wheel_sprites(front_wheel, _vis_front_local)
## Recovers the vehicle to an upright position safely while preserving current fuel and nitro progress
func recover_vehicle(at_position: Vector2) -> void:
	is_active = true
	is_nitro_requested = false
	_deactivate_nitro()
	_pothole_stuck_timer = 0.0
	_pothole_hint_active = false
	_reset_stunt_and_ascent_state()
	pothole_assist_hint.emit(false)

	# 1. Synchronize chassis transform via Node and PhysicsServer2D
	global_position = at_position
	rotation = 0.0
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0

	var chassis_transform := Transform2D(0.0, at_position)
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, chassis_transform)
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, 0.0)

	# 2. Synchronize Rear Wheel transform and momentum in PhysicsServer2D
	if rear_wheel:
		rear_wheel.position = _initial_rear_wheel_offset
		rear_wheel.rotation = 0.0
		rear_wheel.linear_velocity = Vector2.ZERO
		rear_wheel.angular_velocity = 0.0
		var rear_transform := Transform2D(0.0, at_position + _initial_rear_wheel_offset)
		PhysicsServer2D.body_set_state(rear_wheel.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, rear_transform)
		PhysicsServer2D.body_set_state(rear_wheel.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		PhysicsServer2D.body_set_state(rear_wheel.get_rid(), PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, 0.0)

	# 3. Synchronize Front Wheel transform and momentum in PhysicsServer2D
	if front_wheel:
		front_wheel.position = _initial_front_wheel_offset
		front_wheel.rotation = 0.0
		front_wheel.linear_velocity = Vector2.ZERO
		front_wheel.angular_velocity = 0.0
		var front_transform := Transform2D(0.0, at_position + _initial_front_wheel_offset)
		PhysicsServer2D.body_set_state(front_wheel.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, front_transform)
		PhysicsServer2D.body_set_state(front_wheel.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		PhysicsServer2D.body_set_state(front_wheel.get_rid(), PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, 0.0)

	# 4. Re-align suspension pin joints
	if rear_joint:
		rear_joint.position = _initial_rear_wheel_offset
	if front_joint:
		front_joint.position = _initial_front_wheel_offset

	_apply_wheel_friction(_current_base_friction)
	_update_wheel_visuals()
	_update_struts()
	var driver_motion := VehicleDriverRig.get_motion(self)
	if is_instance_valid(driver_motion):
		driver_motion.reset_motion()

	if is_inside_tree() and engine_audio and not engine_audio.playing:
		engine_audio.play()
	if skid_audio and skid_audio.playing:
		skid_audio.stop()
