class_name LavaRiverHazard
extends Area2D

## LavaRiverHazard: Churning foreground lava basin placed at the base of the
## Hell Landslide Collapse (~700m + 1000*k). Detecting first contact triggers
## vehicle freeze, heat-melt VFX, splash particles, and the black-screen reveal.

signal vehicle_entered_lava(hazard: LavaRiverHazard, vehicle: Node)

const TEX_FOREGROUND_LAVA: Texture2D = preload("res://assets/environments/hell/vfx/lava/foreground_lava_river.png")
const TEX_LAVA_STRIP: Texture2D = preload("res://assets/environments/hell/vfx/lava/lava_strip8.png")
const TEX_EMBER_ORB: Texture2D = preload("res://assets/environments/hell/vfx/particles/floating_ember_orb.png")
const TEX_SPARK: Texture2D = preload("res://assets/environments/hell/vfx/particles/volcanic_cinder_spark_01.png")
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

func _ready() -> void:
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
	# Generous vertical catcher so slow and high-speed entries always register cleanly.
	rect.size = Vector2(river_width, river_depth + 160.0)
	_collision_shape.shape = rect
	_collision_shape.position = Vector2(0.0, half_h - 40.0)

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
