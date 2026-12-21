class_name SurvivalCityRollingObstacle
extends Node2D

## SurvivalCityRollingObstacle: Controller for rolling road obstacles in Survival Mode
## (Rolling Giant Tire and Rusty Rolling Barrel). Spawns on the road surface ahead of
## the player, rolls along the terrain contour, rotates proportionally to travel, and
## emits dust/impact effects.

signal obstacle_hit(obstacle_id: String, hit_position: Vector2)

@export var obstacle_id: String = "rolling_giant_tire"
@export var roll_speed: float = -150.0
@export var visual_radius: float = 36.0
@export var ground_y: float = 410.0
@export var can_damage_vehicle: bool = true
@export var variant_textures: Array[Texture2D] = []
@export var damaged_texture: Texture2D = null
@export var dust_texture: Texture2D = null
@export var dust_scale: float = 0.28

var terrain_generator: Node = null
var has_touched_ground: bool = false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var hitbox: Area2D = get_node_or_null("Hitbox")
@onready var dust_sprite: Sprite2D = get_node_or_null("DustSprite")

var _has_hit: bool = false
var _elapsed: float = 0.0

func _ready() -> void:
	can_damage_vehicle = true
	has_touched_ground = false
	if is_instance_valid(sprite) and not variant_textures.is_empty():
		sprite.texture = variant_textures[randi() % variant_textures.size()]
	if is_instance_valid(hitbox):
		if not hitbox.body_entered.is_connected(_on_body_entered):
			hitbox.body_entered.connect(_on_body_entered)
		if not hitbox.area_entered.is_connected(_on_area_entered):
			hitbox.area_entered.connect(_on_area_entered)
	if is_instance_valid(dust_sprite) and dust_texture != null:
		dust_sprite.texture = dust_texture
		dust_sprite.scale = Vector2(dust_scale, dust_scale)

func setup_spawn(target_x: float, _spawn_y: float, surface_y: float, t_gen: Node) -> void:
	terrain_generator = t_gen
	var spawn_x := target_x + 140.0
	var sy := surface_y
	if is_instance_valid(terrain_generator) and terrain_generator.has_method("get_surface_y_at_world_x"):
		sy = terrain_generator.get_surface_y_at_world_x(spawn_x)
	ground_y = sy
	global_position = Vector2(spawn_x, sy - visual_radius)

func _physics_process(delta: float) -> void:
	if _has_hit:
		return
	_elapsed += delta
	var dx: float = roll_speed * delta
	global_position.x += dx

	if is_instance_valid(terrain_generator) and terrain_generator.has_method("get_surface_y_at_world_x"):
		ground_y = terrain_generator.get_surface_y_at_world_x(global_position.x)
	global_position.y = ground_y - visual_radius

	if is_instance_valid(sprite):
		sprite.rotation += dx / maxf(12.0, visual_radius)
	if is_instance_valid(dust_sprite):
		dust_sprite.position = Vector2(visual_radius * 0.9, visual_radius * 0.65)
		dust_sprite.modulate.a = 0.65 + 0.25 * sin(_elapsed * 12.0)

	# Cleanup once far behind player vehicle
	var veh := get_tree().get_first_node_in_group("vehicle") as Node2D
	if is_instance_valid(veh) and global_position.x < veh.global_position.x - 950.0:
		queue_free()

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
	if _has_hit or not can_damage_vehicle:
		return
	if not _is_player_vehicle(node):
		return
	_has_hit = true
	if is_instance_valid(hitbox):
		hitbox.set_deferred("monitoring", false)
	if is_instance_valid(dust_sprite):
		dust_sprite.visible = false
	if is_instance_valid(sprite) and damaged_texture != null:
		sprite.texture = damaged_texture
	obstacle_hit.emit(obstacle_id, global_position)
	can_damage_vehicle = false
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position:y", global_position.y - 36.0, 0.22)
	tw.tween_property(self, "modulate:a", 0.0, 0.30).set_delay(0.10)
	tw.chain().tween_callback(queue_free)
