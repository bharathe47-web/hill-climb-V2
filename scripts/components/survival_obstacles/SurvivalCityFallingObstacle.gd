class_name SurvivalCityFallingObstacle
extends Node2D

## SurvivalCityFallingObstacle: Controller for the 4 sky-falling abandoned-city
## obstacles in Survival Mode (Metal Sheet, AC Unit, Satellite Dish, Concrete Chunks).
## Integrates GroundShadow, wobble/rotation descent, landed pose swap, and impact burst.

signal obstacle_hit(obstacle_id: String, hit_position: Vector2)

static var GroundShadowScene: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/survival/shadows/ground_shadow.tscn")

@export var obstacle_id: String = "falling_metal_sheet"
@export var fall_speed: float = 410.0
@export var rotation_speed: float = 1.4
@export var wobble_amplitude: float = 0.0
@export var wobble_frequency: float = 5.0
@export var ground_y: float = 410.0
@export var can_damage_vehicle: bool = true
@export var pose_textures: Array[Texture2D] = []
@export var landed_texture: Texture2D = null
@export var impact_texture: Texture2D = null
@export var impact_scale: float = 0.42
@export var secondary_debris_texture: Texture2D = null
@export var target_visual_size: float = 96.0

var terrain_generator: Node = null
var has_touched_ground: bool = false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var hitbox: Area2D = get_node_or_null("Hitbox")
@onready var ground_shadow: Node2D = get_node_or_null("GroundShadow")

var _elapsed: float = 0.0
var _has_hit: bool = false
var _spawn_y: float = 0.0
var _total_fall: float = 600.0

func _ready() -> void:
	can_damage_vehicle = true
	has_touched_ground = false
	_spawn_y = global_position.y
	if is_instance_valid(sprite) and not pose_textures.is_empty():
		sprite.texture = pose_textures[randi() % pose_textures.size()]
	_apply_normalized_sprite_scale()
	if is_instance_valid(hitbox):
		if not hitbox.body_entered.is_connected(_on_body_entered):
			hitbox.body_entered.connect(_on_body_entered)
		if not hitbox.area_entered.is_connected(_on_area_entered):
			hitbox.area_entered.connect(_on_area_entered)
	if not is_instance_valid(ground_shadow):
		ground_shadow = GroundShadowScene.instantiate() as Node2D
		add_child(ground_shadow)
	_update_shadow()

func setup_spawn(target_x: float, spawn_y: float, surface_y: float, t_gen: Node) -> void:
	ground_y = surface_y
	terrain_generator = t_gen
	global_position = Vector2(target_x, spawn_y)
	_spawn_y = spawn_y
	_total_fall = maxf(100.0, surface_y - spawn_y)
	_update_shadow()

func _physics_process(delta: float) -> void:
	if _has_hit or has_touched_ground:
		return
	_elapsed += delta
	global_position.y += fall_speed * delta
	if is_instance_valid(sprite):
		if wobble_amplitude > 0.0:
			sprite.rotation = sin(_elapsed * wobble_frequency) * wobble_amplitude
		else:
			sprite.rotation += rotation_speed * delta
	_update_shadow()
	var bottom_y: float = global_position.y + _get_half_height()
	if bottom_y >= ground_y:
		_land_on_ground()

func _apply_normalized_sprite_scale() -> void:
	if not is_instance_valid(sprite) or not is_instance_valid(sprite.texture):
		return
	if target_visual_size <= 0.0:
		return
	var tex_size := sprite.texture.get_size()
	var max_dim := maxf(tex_size.x, tex_size.y)
	if max_dim > 0.0:
		var uniform_scale := target_visual_size / max_dim
		sprite.scale = Vector2(uniform_scale, uniform_scale)

func calculate_predicted_landing() -> Vector2:
	var gy := ground_y
	if is_instance_valid(terrain_generator) and terrain_generator.has_method("get_surface_y_at_world_x"):
		gy = terrain_generator.get_surface_y_at_world_x(global_position.x)
	return Vector2(global_position.x, gy)

func get_time_to_impact() -> float:
	var landing := calculate_predicted_landing()
	var dist := maxf(0.0, landing.y - (global_position.y + _get_half_height()))
	return dist / maxf(50.0, fall_speed)

func _get_half_height() -> float:
	if is_instance_valid(sprite) and is_instance_valid(sprite.texture):
		return float(sprite.texture.get_height()) * absf(sprite.scale.y) * 0.45
	return 24.0

func _update_shadow() -> void:
	if not is_instance_valid(ground_shadow) or not ground_shadow.has_method("update_landing_state"):
		return
	var gy := ground_y
	if is_instance_valid(terrain_generator) and terrain_generator.has_method("get_surface_y_at_world_x"):
		gy = terrain_generator.get_surface_y_at_world_x(global_position.x)
		ground_y = gy
	var alt := maxf(0.0, gy - (global_position.y + _get_half_height()))
	ground_shadow.update_landing_state(Vector2(global_position.x, gy), alt, _total_fall)

func _land_on_ground() -> void:
	if has_touched_ground:
		return
	has_touched_ground = true
	can_damage_vehicle = false
	global_position.y = ground_y - _get_half_height() * 0.7
	if is_instance_valid(hitbox):
		hitbox.set_deferred("monitoring", false)
		hitbox.set_deferred("monitorable", false)
	if is_instance_valid(ground_shadow):
		ground_shadow.visible = false
	if is_instance_valid(sprite) and landed_texture != null:
		sprite.texture = landed_texture
		sprite.rotation = 0.0
		_apply_normalized_sprite_scale()
	_spawn_impact_visual(Vector2(global_position.x, ground_y))
	var tw := create_tween()
	tw.tween_interval(0.55)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)

func _spawn_impact_visual(pos: Vector2) -> void:
	if impact_texture == null or not is_inside_tree():
		return
	var parent_node := get_parent() if is_instance_valid(get_parent()) else self
	var fx := Sprite2D.new()
	fx.texture = impact_texture
	fx.global_position = pos + Vector2(0.0, -18.0)
	fx.scale = Vector2(impact_scale * 0.5, impact_scale * 0.5)
	fx.z_index = 4
	parent_node.add_child(fx)
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(impact_scale, impact_scale), 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.45).set_delay(0.12)
	tw.chain().tween_callback(fx.queue_free)

	if secondary_debris_texture != null:
		for side in [-1.0, 1.0]:
			var deb := Sprite2D.new()
			deb.texture = secondary_debris_texture
			deb.global_position = pos + Vector2(side * 12.0, -10.0)
			deb.scale = Vector2(0.24, 0.24)
			deb.z_index = 3
			parent_node.add_child(deb)
			var dtw := deb.create_tween()
			dtw.set_parallel(true)
			dtw.tween_property(deb, "global_position", pos + Vector2(side * 46.0, -28.0), 0.28)
			dtw.tween_property(deb, "rotation", side * 2.2, 0.28)
			dtw.tween_property(deb, "modulate:a", 0.0, 0.35).set_delay(0.10)
			dtw.chain().tween_callback(deb.queue_free)

func _is_player_vehicle(node: Node) -> bool:
	var n: Node = node
	while n != null and n != get_tree().root:
		if n.is_in_group("vehicle") or n.name == "Vehicle":
			return true
		n = n.get_parent()
	return false

func _on_body_entered(body: Node2D) -> void:
	_try_hit(body)

func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)

func _try_hit(node: Node) -> void:
	if _has_hit or not can_damage_vehicle or has_touched_ground:
		return
	if not _is_player_vehicle(node):
		return
	_has_hit = true
	if is_instance_valid(hitbox):
		hitbox.set_deferred("monitoring", false)
	if is_instance_valid(ground_shadow):
		ground_shadow.visible = false
	obstacle_hit.emit(obstacle_id, global_position)
	can_damage_vehicle = false
	_spawn_impact_visual(global_position)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [GroundShadowScene]
