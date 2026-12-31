class_name LavaRiverHazard
extends Area2D

## LavaRiverHazard: Churning foreground lava basin placed at the base of the
## Hell Landslide Collapse (~700m + 1000*k). Detecting first contact triggers
## vehicle freeze, heat-melt VFX, splash particles, and the black-screen reveal.

signal vehicle_entered_lava(hazard: LavaRiverHazard, vehicle: Node)

static var TEX_FOREGROUND_LAVA: Texture2D:
	get: return ModeArt.tex("res://assets/environments/hell/vfx/lava/foreground_lava_river.webp")
static var TEX_LAVA_STRIP: Texture2D:
	get: return ModeArt.tex("res://assets/environments/hell/vfx/lava/lava_strip8.png")
static var TEX_EMBER_ORB: Texture2D:
	get: return ModeArt.tex("res://assets/environments/hell/vfx/particles/floating_ember_orb.webp")
static var TEX_SPARK: Texture2D:
	get: return ModeArt.tex("res://assets/environments/hell/vfx/particles/volcanic_cinder_spark_01.webp")
const SHADER_MOLTEN_LAVA: Shader = preload("res://scripts/shaders/molten_lava_flow.gdshader")

@export var cycle_index: int = 0
@export var river_width: float = 960.0
@export var river_depth: float = 420.0

var has_triggered: bool = false

var _collision_shape: CollisionShape2D = null
var _far_catcher_wall: StaticBody2D = null
var _basin_fill: Polygon2D = null
var _deep_lava_sprite: Sprite2D = null
var _foreground_lava_sprite: Sprite2D = null
var _lava_material: ShaderMaterial = null
var _ember_particles: CPUParticles2D = null
var _splash_particles: CPUParticles2D = null
var _surface_ripple_ring: Sprite2D = null
var _sink_plume_embers: CPUParticles2D = null
var _sink_plume_smoke: CPUParticles2D = null
var _reaction_active: bool = false
var _reaction_target: Node2D = null
var _reaction_elapsed: float = 0.0
var _reaction_duration: float = 3.0

func _ready() -> void:
	set_process(false)
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	add_to_group("lava_river_hazards")

	_ensure_visuals_and_shape()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func configure(width_px: float, depth_px: float, cycle_idx: int) -> void:
	river_width = maxf(320.0, width_px)
	river_depth = maxf(180.0, depth_px)
	cycle_index = cycle_idx
	if is_inside_tree():
		_ensure_visuals_and_shape()

func _ensure_visuals_and_shape() -> void:
	var half_w: float = river_width * 0.5
	var half_h: float = river_depth * 0.5

	_collision_shape = get_node_or_null("CollisionShape2D")
	if not _collision_shape:
		_collision_shape = CollisionShape2D.new()
		_collision_shape.name = "CollisionShape2D"
		add_child(_collision_shape)
	var rect := RectangleShape2D.new()
	# Top edge sits right at the churning lava surface crest (-28px) so cars freeze cleanly on contact,
	# not high in mid-air above the river wave, while keeping 500px depth against tunneling.
	rect.size = Vector2(river_width, river_depth + 40.0)
	_collision_shape.shape = rect
	_collision_shape.position = Vector2(0.0, half_h - 8.0)

	_far_catcher_wall = get_node_or_null("FarCatcherWall")
	if not _far_catcher_wall:
		_far_catcher_wall = StaticBody2D.new()
		_far_catcher_wall.name = "FarCatcherWall"
		add_child(_far_catcher_wall)
	_far_catcher_wall.collision_layer = 1
	_far_catcher_wall.collision_mask = 0
	var wall_shape_node := _far_catcher_wall.get_node_or_null("WallShape") as CollisionShape2D
	if not wall_shape_node:
		wall_shape_node = CollisionShape2D.new()
		wall_shape_node.name = "WallShape"
		_far_catcher_wall.add_child(wall_shape_node)
	var wall_rect := RectangleShape2D.new()
	wall_rect.size = Vector2(80.0, 960.0)
	wall_shape_node.shape = wall_rect
	_far_catcher_wall.position = Vector2(half_w - 30.0, -180.0)

	_basin_fill = get_node_or_null("BasinFill")
	if not _basin_fill:
		_basin_fill = Polygon2D.new()
		_basin_fill.name = "BasinFill"
		add_child(_basin_fill)
	_basin_fill.z_index = -4
	_basin_fill.color = Color(0.55, 0.12, 0.03, 0.96)
	_basin_fill.polygon = PackedVector2Array([
		Vector2(-half_w, 12.0),
		Vector2(half_w, 12.0),
		Vector2(half_w, river_depth),
		Vector2(-half_w, river_depth)
	])

	if not _lava_material:
		_lava_material = ShaderMaterial.new()
		_lava_material.shader = SHADER_MOLTEN_LAVA
		_lava_material.set_shader_parameter("flow_velocity", Vector2(0.18, 0.0))
		_lava_material.set_shader_parameter("wave_amplitude", 0.035)
		_lava_material.set_shader_parameter("wave_frequency", 14.0)
		_lava_material.set_shader_parameter("wave_speed", 3.6)
	_lava_material.set_shader_parameter("magma_glow_tint", Color(1.0, 0.44, 0.08, 1.0))
	_lava_material.set_shader_parameter("thermal_pulse_speed", 3.2)
	_lava_material.set_shader_parameter("thermal_pulse_amount", 0.28)
	_lava_material.set_shader_parameter("ripple_center_uv_x", 0.5)
	_lava_material.set_shader_parameter("ripple_intensity", 0.0)

	_deep_lava_sprite = get_node_or_null("DeepLavaSurface")
	if not _deep_lava_sprite:
		_deep_lava_sprite = Sprite2D.new()
		_deep_lava_sprite.name = "DeepLavaSurface"
		add_child(_deep_lava_sprite)
	_deep_lava_sprite.texture = TEX_LAVA_STRIP
	_deep_lava_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_deep_lava_sprite.region_enabled = true
	_deep_lava_sprite.region_rect = Rect2(0.0, 0.0, river_width * 1.4, 192.0)
	_deep_lava_sprite.position = Vector2(0.0, 76.0)
	_deep_lava_sprite.z_index = 4
	_deep_lava_sprite.material = _lava_material

	_foreground_lava_sprite = get_node_or_null("ForegroundLavaWave")
	if not _foreground_lava_sprite:
		_foreground_lava_sprite = Sprite2D.new()
		_foreground_lava_sprite.name = "ForegroundLavaWave"
		add_child(_foreground_lava_sprite)
	_foreground_lava_sprite.texture = TEX_FOREGROUND_LAVA
	_foreground_lava_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_foreground_lava_sprite.region_enabled = true
	_foreground_lava_sprite.region_rect = Rect2(0.0, 0.0, river_width * 1.4, 148.0)
	_foreground_lava_sprite.position = Vector2(0.0, 48.0)
	_foreground_lava_sprite.z_index = 25
	_foreground_lava_sprite.material = _lava_material

	_ember_particles = get_node_or_null("AmbientEmbers")
	if not _ember_particles:
		_ember_particles = CPUParticles2D.new()
		_ember_particles.name = "AmbientEmbers"
		add_child(_ember_particles)
	_ember_particles.z_index = 26
	_ember_particles.position = Vector2(0.0, 6.0)
	_ember_particles.amount = 28
	_ember_particles.lifetime = 1.6
	_ember_particles.emitting = true
	_ember_particles.texture = TEX_EMBER_ORB
	_ember_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ember_particles.emission_rect_extents = Vector2(half_w * 0.85, 8.0)
	_ember_particles.direction = Vector2(0.0, -1.0)
	_ember_particles.spread = 28.0
	_ember_particles.initial_velocity_min = 45.0
	_ember_particles.initial_velocity_max = 140.0
	_ember_particles.gravity = Vector2(0.0, -35.0)
	_ember_particles.scale_amount_min = 0.25
	_ember_particles.scale_amount_max = 0.65
	_ember_particles.color = Color(1.0, 0.55, 0.14, 0.9)

	_splash_particles = get_node_or_null("LavaSplashBurst")
	if not _splash_particles:
		_splash_particles = CPUParticles2D.new()
		_splash_particles.name = "LavaSplashBurst"
		add_child(_splash_particles)
	_splash_particles.z_index = 28
	_splash_particles.one_shot = true
	_splash_particles.explosiveness = 0.88
	_splash_particles.emitting = false
	_splash_particles.amount = 36
	_splash_particles.lifetime = 0.85
	# Use transparent ember orbs with additive blending instead of the opaque black lightning box,
	# so glowing molten splash droplets burst without obscuring the vehicle melt.
	_splash_particles.texture = TEX_EMBER_ORB
	var splash_mat := CanvasItemMaterial.new()
	splash_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_splash_particles.material = splash_mat
	_splash_particles.direction = Vector2(0.0, -1.0)
	_splash_particles.spread = 62.0
	_splash_particles.initial_velocity_min = 210.0
	_splash_particles.initial_velocity_max = 480.0
	_splash_particles.gravity = Vector2(0.0, 620.0)
	_splash_particles.scale_amount_min = 0.06
	_splash_particles.scale_amount_max = 0.16
	_splash_particles.color = Color(1.0, 0.58, 0.14, 0.92)

	# Expanding lava surface ripple ring localized around sinking vehicle
	_surface_ripple_ring = get_node_or_null("LavaSurfaceRipple")
	if not _surface_ripple_ring:
		_surface_ripple_ring = Sprite2D.new()
		_surface_ripple_ring.name = "LavaSurfaceRipple"
		add_child(_surface_ripple_ring)
	_surface_ripple_ring.texture = TEX_EMBER_ORB
	_surface_ripple_ring.material = splash_mat
	_surface_ripple_ring.z_index = 27
	_surface_ripple_ring.visible = false
	_surface_ripple_ring.modulate = Color(1.0, 0.68, 0.22, 0.72)

	# Localized denser ember plume following vehicle X at lava surface during sink
	_sink_plume_embers = get_node_or_null("LavaSinkPlumeEmbers")
	if not _sink_plume_embers:
		_sink_plume_embers = CPUParticles2D.new()
		_sink_plume_embers.name = "LavaSinkPlumeEmbers"
		add_child(_sink_plume_embers)
	_sink_plume_embers.z_index = 28
	_sink_plume_embers.emitting = false
	_sink_plume_embers.amount = 48
	_sink_plume_embers.lifetime = 0.95
	_sink_plume_embers.texture = TEX_SPARK
	_sink_plume_embers.material = splash_mat
	_sink_plume_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sink_plume_embers.emission_rect_extents = Vector2(74.0, 10.0)
	_sink_plume_embers.direction = Vector2(0.0, -1.0)
	_sink_plume_embers.spread = 36.0
	_sink_plume_embers.initial_velocity_min = 160.0
	_sink_plume_embers.initial_velocity_max = 320.0
	_sink_plume_embers.gravity = Vector2(0.0, 90.0)
	_sink_plume_embers.scale_amount_min = 0.025
	_sink_plume_embers.scale_amount_max = 0.062
	_sink_plume_embers.color = Color(1.0, 0.68, 0.22, 0.95)

	# Rising dark-ash thermal smoke plume at the sinking contact point
	_sink_plume_smoke = get_node_or_null("LavaSinkPlumeSmoke")
	if not _sink_plume_smoke:
		_sink_plume_smoke = CPUParticles2D.new()
		_sink_plume_smoke.name = "LavaSinkPlumeSmoke"
		add_child(_sink_plume_smoke)
	_sink_plume_smoke.z_index = 27
	_sink_plume_smoke.emitting = false
	_sink_plume_smoke.amount = 22
	_sink_plume_smoke.lifetime = 1.25
	_sink_plume_smoke.texture = TEX_EMBER_ORB
	_sink_plume_smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sink_plume_smoke.emission_rect_extents = Vector2(66.0, 8.0)
	_sink_plume_smoke.direction = Vector2(0.0, -1.0)
	_sink_plume_smoke.spread = 24.0
	_sink_plume_smoke.initial_velocity_min = 75.0
	_sink_plume_smoke.initial_velocity_max = 145.0
	_sink_plume_smoke.gravity = Vector2(0.0, -65.0)
	_sink_plume_smoke.scale_amount_min = 0.04
	_sink_plume_smoke.scale_amount_max = 0.085
	var smoke_grad := Gradient.new()
	smoke_grad.set_color(0, Color(0.28, 0.16, 0.12, 0.0))
	smoke_grad.add_point(0.22, Color(0.24, 0.16, 0.14, 0.45))
	smoke_grad.set_color(smoke_grad.get_point_count() - 1, Color(0.14, 0.12, 0.12, 0.0))
	_sink_plume_smoke.color_ramp = smoke_grad

func get_lava_surface_world_y() -> float:
	return global_position.y - 4.0

func start_melt_reaction(veh: Node, duration_sec: float = 3.0) -> void:
	_reaction_target = veh as Node2D
	_reaction_active = true
	_reaction_elapsed = 0.0
	_reaction_duration = maxf(0.5, duration_sec)
	set_process(true)
	var surf_y := get_lava_surface_world_y()
	var rx := _reaction_target.global_position.x if is_instance_valid(_reaction_target) else global_position.x
	for plume in [_sink_plume_embers, _sink_plume_smoke]:
		if is_instance_valid(plume):
			plume.global_position = Vector2(rx, surf_y)
			plume.restart()
			plume.emitting = true
	if is_instance_valid(_surface_ripple_ring):
		_surface_ripple_ring.visible = true
		_surface_ripple_ring.global_position = Vector2(rx, surf_y + 2.0)
	_update_reaction_uniforms(rx)

func stop_melt_reaction() -> void:
	_reaction_active = false
	_reaction_target = null
	_reaction_elapsed = 0.0
	set_process(false)
	for plume in [_sink_plume_embers, _sink_plume_smoke]:
		if is_instance_valid(plume):
			plume.emitting = false
	if is_instance_valid(_surface_ripple_ring):
		_surface_ripple_ring.visible = false
	if _lava_material:
		_lava_material.set_shader_parameter("ripple_intensity", 0.0)
		_lava_material.set_shader_parameter("thermal_pulse_speed", 3.2)
		_lava_material.set_shader_parameter("thermal_pulse_amount", 0.28)

func _update_reaction_uniforms(world_x: float) -> void:
	if _lava_material and is_instance_valid(_foreground_lava_sprite):
		var reg_w: float = maxf(1.0, _foreground_lava_sprite.region_rect.size.x)
		var uv_x := clampf(0.5 + (world_x - _foreground_lava_sprite.global_position.x) / reg_w, 0.0, 1.0)
		_lava_material.set_shader_parameter("ripple_center_uv_x", uv_x)
		_lava_material.set_shader_parameter("ripple_intensity", 1.0)

func _process(delta: float) -> void:
	if not _reaction_active:
		return
	_reaction_elapsed += delta
	var surf_y := get_lava_surface_world_y()
	var rx := _reaction_target.global_position.x if is_instance_valid(_reaction_target) else global_position.x
	if is_instance_valid(_sink_plume_embers):
		_sink_plume_embers.global_position = Vector2(rx, surf_y)
	if is_instance_valid(_sink_plume_smoke):
		_sink_plume_smoke.global_position = Vector2(rx, surf_y)
	if is_instance_valid(_surface_ripple_ring):
		var cyc := fmod(_reaction_elapsed * 1.45, 1.0)
		_surface_ripple_ring.global_position = Vector2(rx, surf_y + 2.0)
		_surface_ripple_ring.scale = Vector2(lerpf(0.28, 1.35, cyc), lerpf(0.08, 0.28, cyc))
		_surface_ripple_ring.modulate.a = (1.0 - cyc) * 0.78
	_update_reaction_uniforms(rx)

func play_splash_burst(world_impact_pos: Vector2) -> void:
	if is_instance_valid(_splash_particles):
		_splash_particles.global_position = Vector2(world_impact_pos.x, global_position.y - 6.0)
		_splash_particles.restart()
		_splash_particles.emitting = true
	if _lava_material:
		_lava_material.set_shader_parameter("thermal_pulse_speed", 8.0)
		_lava_material.set_shader_parameter("thermal_pulse_amount", 0.52)

func _on_body_entered(body: Node) -> void:
	if has_triggered:
		return
	var veh := _resolve_vehicle_node(body)
	if veh:
		has_triggered = true
		play_splash_burst(veh.global_position if veh is Node2D else global_position)
		vehicle_entered_lava.emit(self, veh)

func _resolve_vehicle_node(body: Node) -> Node:
	if not body:
		return null
	if body.has_method("freeze_for_lava_melt"):
		return body
	var parent := body.get_parent()
	if parent and parent.has_method("freeze_for_lava_melt"):
		return parent
	if body is RigidBody2D and (body.name == "Vehicle" or body.get("current_nitro") != null):
		return body
	if parent and (parent.name == "Vehicle" or parent.get("current_nitro") != null):
		return parent
	return null

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [TEX_FOREGROUND_LAVA, TEX_LAVA_STRIP, TEX_EMBER_ORB, TEX_SPARK]
