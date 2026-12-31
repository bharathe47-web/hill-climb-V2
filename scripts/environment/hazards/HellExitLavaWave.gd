class_name HellExitLavaWave
extends LavaRiverHazard

## HellExitLavaWave: Advancing molten lava wall for the Hell exit chase (~952m..1000m + 1000*k).
## Extends LavaRiverHazard without modifying the Hell entry landslide hazard or its wiring.
## Once triggered, swells upward and advances toward hell_return_x, then halts at the portal
## mouth so reversing back into Hell remains lethal.

signal wave_stopped_at_portal(hazard: HellExitLavaWave, cycle_idx: int)

static var TEX_WAVE_MAGMA_BODY: Texture2D:
	get: return ModeArt.tex("res://assets/environments/hell/vfx/lava/hell_exit_lava_body_v2.webp")

@export var advance_speed_px: float = 185.0
@export var post_escape_surge_speed_px: float = 1120.0
@export var portal_world_x: float = 100000.0
@export var initial_swell_speed_px: float = 135.0
@export var rise_duration_sec: float = 0.55
@export var wave_crest_height: float = 210.0
@export var stop_leading_x: float = 99925.0

var is_advancing: bool = false
var is_stopped_at_portal: bool = false
var terrain_generator_ref: Node = null

var _rise_elapsed: float = 0.0
var _pulse_time: float = 0.0
var _wave_crest_wall: Polygon2D = null
var _wave_crust_ridge: Polygon2D = null
var _wave_crest_sprite: Sprite2D = null
var _wave_glow_sprite: Sprite2D = null
var _surge_cinders: CPUParticles2D = null
var _portal_stop_burst: CPUParticles2D = null

func _ready() -> void:
	super._ready()
	add_to_group("hell_exit_lava_waves")
	_disable_entry_catcher_wall()
	_setup_wave_front_visuals()
	set_physics_process(false)

func configure_chase_wave(
	width_px: float,
	depth_px: float,
	cycle_idx: int,
	target_stop_leading_x: float,
	speed_px: float = 185.0,
	terrain_gen: Node = null,
	portal_x: float = 100000.0
) -> void:
	configure(width_px, depth_px, cycle_idx)
	stop_leading_x = target_stop_leading_x
	portal_world_x = portal_x
	advance_speed_px = maxf(60.0, speed_px)
	terrain_generator_ref = terrain_gen
	_disable_entry_catcher_wall()
	_setup_wave_front_visuals()
	_sync_vertical_to_terrain()

func start_advancing() -> void:
	has_triggered = false
	is_advancing = true
	is_stopped_at_portal = false
	_rise_elapsed = 0.0
	_pulse_time = 0.0
	_sync_vertical_to_terrain()
	set_physics_process(true)
	if is_instance_valid(_surge_cinders):
		_surge_cinders.restart()
		_surge_cinders.emitting = true
	if _lava_material:
		_lava_material.set_shader_parameter("thermal_pulse_speed", 5.8)
		_lava_material.set_shader_parameter("thermal_pulse_amount", 0.45)

func get_leading_edge_x() -> float:
	return global_position.x + river_width * 0.5

func stop_advancing() -> void:
	is_advancing = false

func _disable_entry_catcher_wall() -> void:
	if is_instance_valid(_far_catcher_wall):
		_far_catcher_wall.collision_layer = 0
		var wall_shape := _far_catcher_wall.get_node_or_null("WallShape") as CollisionShape2D
		if wall_shape:
			wall_shape.set_deferred("disabled", true)
		_far_catcher_wall.queue_free()
		_far_catcher_wall = null

func _setup_wave_front_visuals() -> void:
	var half_w: float = river_width * 0.5

	# Tall collision envelope so hills and low jumps cannot skip over the surging wall.
	if is_instance_valid(_collision_shape):
		var rect := RectangleShape2D.new()
		rect.size = Vector2(river_width, river_depth + wave_crest_height + 60.0)
		_collision_shape.shape = rect
		_collision_shape.position = Vector2(0.0, (river_depth - wave_crest_height) * 0.5)

	# Hide inherited flat rectangular strips so the full-depth jagged WaveCrestWall renders cleanly with zero internal seams.
	if is_instance_valid(_basin_fill):
		_basin_fill.visible = false
	if is_instance_valid(_deep_lava_sprite):
		_deep_lava_sprite.visible = false
	if is_instance_valid(_foreground_lava_sprite):
		_foreground_lava_sprite.visible = false

	# Surging organic molten wave silhouette spanning from rolling magma swells down below the road surface.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77701 + cycle_index * 31
	var wall_pts := PackedVector2Array()
	var crest_pts := PackedVector2Array()
	var crest_steps: int = 24
	for s in range(crest_steps):
		var t: float = float(s) / float(crest_steps - 1)
		var px: float = lerpf(-half_w, half_w - 26.0, t)
		var envelope: float = lerpf(0.62, 1.0, pow(t, 0.7))
		var jag: float = sin(t * 15.0) * 16.0 + cos(t * 27.0) * 8.0 + rng.randf_range(-9.0, 10.0)
		var py: float = -wave_crest_height * envelope + jag
		wall_pts.append(Vector2(px, py))
		crest_pts.append(Vector2(px, py - 6.0))
	# Rolling curling leading magma lip extending down cleanly (no jagged sawtooth spikes)
	wall_pts.append(Vector2(half_w + 18.0, -wave_crest_height * 0.74))
	wall_pts.append(Vector2(half_w + 8.0, -wave_crest_height * 0.46))
	wall_pts.append(Vector2(half_w + 16.0, -wave_crest_height * 0.18))
	wall_pts.append(Vector2(half_w + 4.0, 16.0))
	wall_pts.append(Vector2(half_w + 10.0, 115.0))
	wall_pts.append(Vector2(half_w - 14.0, 230.0))
	wall_pts.append(Vector2(half_w - 52.0, river_depth))
	wall_pts.append(Vector2(-half_w, river_depth))

	var wall_uv := PackedVector2Array()
	for pt in wall_pts:
		wall_uv.append(Vector2((pt.x + half_w) * 0.85, (pt.y + wave_crest_height) * 0.85))

	_wave_crest_wall = get_node_or_null("WaveCrestWall") as Polygon2D
	if not _wave_crest_wall:
		_wave_crest_wall = Polygon2D.new()
		_wave_crest_wall.name = "WaveCrestWall"
		add_child(_wave_crest_wall)
	_wave_crest_wall.z_index = 24
	_wave_crest_wall.texture = TEX_WAVE_MAGMA_BODY
	_wave_crest_wall.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_wave_crest_wall.material = _lava_material
	_wave_crest_wall.color = Color(0.98, 0.90, 0.84, 0.98)
	_wave_crest_wall.polygon = wall_pts
	_wave_crest_wall.uv = wall_uv

	# Restrained incandescent magma crust lip along top crest & curling leading front
	crest_pts.append(Vector2(half_w + 18.0, -wave_crest_height * 0.74))
	crest_pts.append(Vector2(half_w + 8.0, -wave_crest_height * 0.46))
	crest_pts.append(Vector2(half_w + 16.0, -wave_crest_height * 0.18))
	for rev_idx in range(crest_pts.size() - 1, -1, -1):
		var c_pt := crest_pts[rev_idx]
		crest_pts.append(Vector2(c_pt.x - 5.0, c_pt.y + 9.0 + rng.randf_range(0.0, 5.0)))
	_wave_crust_ridge = get_node_or_null("WaveCrustRidge") as Polygon2D
	if not _wave_crust_ridge:
		_wave_crust_ridge = Polygon2D.new()
		_wave_crust_ridge.name = "WaveCrustRidge"
		add_child(_wave_crust_ridge)
	_wave_crust_ridge.z_index = 25
	_wave_crust_ridge.color = Color(1.0, 0.72, 0.24, 0.74)
	_wave_crust_ridge.polygon = crest_pts

	_wave_crest_sprite = get_node_or_null("WaveCrestSurface") as Sprite2D
	if not _wave_crest_sprite:
		_wave_crest_sprite = Sprite2D.new()
		_wave_crest_sprite.name = "WaveCrestSurface"
		add_child(_wave_crest_sprite)
	_wave_crest_sprite.visible = false

	# Restrained leading-edge warm halo (controlled soft glow, no large concentric orbs).
	_wave_glow_sprite = get_node_or_null("WaveLeadingGlow") as Sprite2D
	if not _wave_glow_sprite:
		_wave_glow_sprite = Sprite2D.new()
		_wave_glow_sprite.name = "WaveLeadingGlow"
		add_child(_wave_glow_sprite)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_wave_glow_sprite.texture = TEX_SPARK
	_wave_glow_sprite.material = add_mat
	_wave_glow_sprite.position = Vector2(half_w - 22.0, -wave_crest_height * 0.42)
	_wave_glow_sprite.scale = Vector2(0.60, 0.85)
	_wave_glow_sprite.modulate = Color(1.0, 0.40, 0.08, 0.10)
	_wave_glow_sprite.z_index = 26

	if is_instance_valid(_ember_particles):
		_ember_particles.texture = TEX_SPARK
		_ember_particles.position = Vector2(half_w * 0.25, -wave_crest_height * 0.65)
		_ember_particles.emission_rect_extents = Vector2(half_w * 0.75, 24.0)
		_ember_particles.amount = 24
		_ember_particles.scale_amount_min = 0.025
		_ember_particles.scale_amount_max = 0.065
		_ember_particles.color = Color(1.0, 0.58, 0.16, 0.85)

	# Rising fountain of molten sparks on the leading wave front.
	_surge_cinders = get_node_or_null("WaveSurgeCinders") as CPUParticles2D
	if not _surge_cinders:
		_surge_cinders = CPUParticles2D.new()
		_surge_cinders.name = "WaveSurgeCinders"
		add_child(_surge_cinders)
	_surge_cinders.z_index = 27
	_surge_cinders.material = add_mat
	_surge_cinders.texture = TEX_SPARK
	_surge_cinders.position = Vector2(half_w - 24.0, -wave_crest_height * 0.55)
	_surge_cinders.amount = 34
	_surge_cinders.lifetime = 0.85
	_surge_cinders.emitting = false
	_surge_cinders.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_surge_cinders.emission_rect_extents = Vector2(46.0, wave_crest_height * 0.45)
	_surge_cinders.direction = Vector2(0.45, -1.0).normalized()
	_surge_cinders.spread = 38.0
	_surge_cinders.initial_velocity_min = 140.0
	_surge_cinders.initial_velocity_max = 310.0
	_surge_cinders.gravity = Vector2(0.0, 320.0)
	_surge_cinders.scale_amount_min = 0.03
	_surge_cinders.scale_amount_max = 0.075
	_surge_cinders.color = Color(1.0, 0.62, 0.16, 0.92)

	# One-time explosive steam/magma impact burst when halting at the Return Portal mouth
	_portal_stop_burst = get_node_or_null("PortalStopBurst") as CPUParticles2D
	if not _portal_stop_burst:
		_portal_stop_burst = CPUParticles2D.new()
		_portal_stop_burst.name = "PortalStopBurst"
		add_child(_portal_stop_burst)
	_portal_stop_burst.z_index = 28
	_portal_stop_burst.material = add_mat
	_portal_stop_burst.texture = TEX_EMBER_ORB
	_portal_stop_burst.position = Vector2(half_w - 16.0, -wave_crest_height * 0.45)
	_portal_stop_burst.one_shot = true
	_portal_stop_burst.explosiveness = 0.92
	_portal_stop_burst.emitting = false
	_portal_stop_burst.amount = 44
	_portal_stop_burst.lifetime = 0.78
	_portal_stop_burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_portal_stop_burst.emission_rect_extents = Vector2(28.0, wave_crest_height * 0.45)
	_portal_stop_burst.direction = Vector2(-0.25, -1.0).normalized()
	_portal_stop_burst.spread = 58.0
	_portal_stop_burst.initial_velocity_min = 180.0
	_portal_stop_burst.initial_velocity_max = 460.0
	_portal_stop_burst.gravity = Vector2(0.0, 520.0)
	_portal_stop_burst.scale_amount_min = 0.08
	_portal_stop_burst.scale_amount_max = 0.22
	_portal_stop_burst.color = Color(1.0, 0.72, 0.24, 0.96)

func _sync_vertical_to_terrain() -> void:
	if is_queued_for_deletion():
		return
	var surf_y: float = global_position.y
	if is_instance_valid(terrain_generator_ref) and not terrain_generator_ref.is_queued_for_deletion() and terrain_generator_ref.has_method("get_surface_y_at_world_x"):
		var sample_x: float = get_leading_edge_x()
		var next_pt = terrain_generator_ref.get("next_attach_point")
		if next_pt is Vector2 and (next_pt as Vector2).x >= sample_x + 200.0:
			var queried_y: float = float(terrain_generator_ref.get_surface_y_at_world_x(sample_x))
			if not is_nan(queried_y):
				surf_y = queried_y
	var rise_t: float = clampf(_rise_elapsed / maxf(0.05, rise_duration_sec), 0.0, 1.0)
	# Ease out from below ground (+210px) up to road-crest level during initial swell.
	var inv: float = 1.0 - rise_t
	var swell_offset: float = 210.0 * (inv * inv * inv)
	global_position.y = lerpf(global_position.y, surf_y + swell_offset, 0.35) if _rise_elapsed > 0.02 else (surf_y + swell_offset)

func _physics_process(delta: float) -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	_pulse_time += delta
	_rise_elapsed += delta

	if is_advancing and not has_triggered:
		var rise_t: float = clampf(_rise_elapsed / maxf(0.05, rise_duration_sec), 0.0, 1.0)
		var target_speed: float = advance_speed_px
		# Once player safely escapes across the Return Portal, surge quickly up to the portal mouth and halt.
		if is_inside_tree():
			for node in get_tree().get_nodes_in_group("vehicle"):
				if node is Node2D and "is_active" in node and bool(node.get("is_active")):
					if (node as Node2D).global_position.x >= portal_world_x + 45.0:
						target_speed = maxf(advance_speed_px, post_escape_surge_speed_px)
					break
		var curr_speed: float = lerpf(initial_swell_speed_px, target_speed, rise_t)
		global_position.x += curr_speed * delta
		_sync_vertical_to_terrain()

		var leading_x: float = get_leading_edge_x()
		if leading_x >= stop_leading_x:
			global_position.x = stop_leading_x - river_width * 0.5
			is_advancing = false
			is_stopped_at_portal = true
			if _lava_material:
				_lava_material.set_shader_parameter("thermal_pulse_speed", 3.6)
				_lava_material.set_shader_parameter("thermal_pulse_amount", 0.30)
			_play_portal_stop_impact()
			wave_stopped_at_portal.emit(self, cycle_index)

	# Visual boiling bob on wave crest sprites while alive.
	if is_instance_valid(_wave_crest_sprite):
		_wave_crest_sprite.position.y = -wave_crest_height * 0.68 + sin(_pulse_time * 9.0) * 6.0
	if is_instance_valid(_wave_glow_sprite):
		var glow_alpha: float = 0.78 if is_advancing else 0.56
		_wave_glow_sprite.modulate.a = glow_alpha + 0.16 * sin(_pulse_time * 7.2)

	# Failsafe overlap check against stationary/sleeping RigidBody2D vehicles once emerged.
	if not has_triggered and _rise_elapsed >= 0.35:
		for body in get_overlapping_bodies():
			var veh := _resolve_vehicle_node(body)
			if veh:
				_trigger_catch(veh)
				return
		if is_inside_tree():
			var lead_x: float = get_leading_edge_x()
			var back_x: float = global_position.x - river_width * 0.5
			var top_y: float = global_position.y - wave_crest_height - 15.0
			for node in get_tree().get_nodes_in_group("vehicle"):
				if node is Node2D and "is_active" in node and bool(node.get("is_active")):
					var pos: Vector2 = (node as Node2D).global_position
					if pos.x >= back_x and pos.x <= lead_x and pos.y >= top_y and pos.y <= global_position.y + river_depth:
						_trigger_catch(node)
						return

func _on_body_entered(body: Node) -> void:
	if has_triggered or _rise_elapsed < 0.35:
		return
	var veh := _resolve_vehicle_node(body)
	if veh:
		_trigger_catch(veh)

func _trigger_catch(veh: Node) -> void:
	if has_triggered:
		return
	has_triggered = true
	is_advancing = false
	play_splash_burst(veh.global_position if veh is Node2D else global_position)
	vehicle_entered_lava.emit(self, veh)

func _play_portal_stop_impact() -> void:
	if is_instance_valid(_portal_stop_burst):
		_portal_stop_burst.restart()
		_portal_stop_burst.emitting = true
	if is_instance_valid(_splash_particles):
		_splash_particles.global_position = Vector2(get_leading_edge_x() - 18.0, global_position.y - wave_crest_height * 0.35)
		_splash_particles.restart()
		_splash_particles.emitting = true
	if is_instance_valid(_wave_glow_sprite):
		var tw_g := create_tween()
		tw_g.set_parallel(true)
		tw_g.tween_property(_wave_glow_sprite, "scale", Vector2(2.3, 3.0), 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_g.tween_property(_wave_glow_sprite, "modulate", Color(1.0, 0.85, 0.45, 1.0), 0.08)
		tw_g.chain().set_parallel(true)
		tw_g.tween_property(_wave_glow_sprite, "scale", Vector2(1.4, 2.2), 0.34).set_trans(Tween.TRANS_SINE)
		tw_g.tween_property(_wave_glow_sprite, "modulate", Color(1.0, 0.48, 0.12, 0.65), 0.34)
	if is_instance_valid(_wave_crest_wall):
		var tw_w := create_tween()
		tw_w.tween_property(_wave_crest_wall, "scale", Vector2(1.02, 1.12), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_w.tween_property(_wave_crest_wall, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BOUNCE)

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [TEX_WAVE_MAGMA_BODY]
