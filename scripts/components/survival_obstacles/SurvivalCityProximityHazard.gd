class_name SurvivalCityProximityHazard
extends Node2D

## SurvivalCityProximityHazard: Roadside proximity-triggered hazard for Survival Mode
## (Falling Traffic Signal and Falling Streetlight).
## Starts upright beside the road. Triggers ONLY when the player's vehicle enters
## ProximityTrigger during active gameplay, animates through leaning poses to the
## fallen road state, activates HazardHitbox at the falling/fallen stage, and
## cleanly resets to upright on race restart.

signal obstacle_hit(obstacle_id: String, hit_position: Vector2)

enum PoleState {
	IDLE,
	PROXIMITY_TRIGGERED,
	FALLING,
	LANDED
}

@export var obstacle_id: String = "falling_traffic_signal"
@export var upright_texture: Texture2D = null
@export var leaning_textures: Array[Texture2D] = []
@export var fallen_texture: Texture2D = null
@export var base_texture: Texture2D = null
@export var impact_texture: Texture2D = null
@export var pole_scale: Vector2 = Vector2(0.45, 0.45)
@export var fallen_scale_multiplier: float = 1.0
@export var fall_duration: float = 0.46
@export var fall_direction: float = 1.0 # 1.0 = topples right, -1.0 = topples left

var can_damage_vehicle: bool = true
var has_touched_ground: bool = false

@onready var pole_sprite: Sprite2D = get_node_or_null("PoleSprite")
@onready var base_sprite: Sprite2D = get_node_or_null("BaseSprite")
@onready var impact_sprite: Sprite2D = get_node_or_null("ImpactSprite")
@onready var proximity_trigger: Area2D = get_node_or_null("ProximityTrigger")
@onready var hazard_hitbox: Area2D = get_node_or_null("HazardHitbox")

var pole_state: PoleState = PoleState.IDLE
var _triggered: bool = false
var _is_landed: bool = false
var _has_hit_vehicle: bool = false
var _ready_settled: bool = false
var _fall_tween: Tween = null
var _initial_local_pos: Vector2 = Vector2.ZERO
var _initial_rot: float = 0.0
var _initial_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	_initial_local_pos = position
	_initial_rot = rotation
	_initial_scale = scale

	if is_instance_valid(proximity_trigger):
		if not proximity_trigger.body_entered.is_connected(_on_proximity_body_entered):
			proximity_trigger.body_entered.connect(_on_proximity_body_entered)
		if not proximity_trigger.area_entered.is_connected(_on_proximity_area_entered):
			proximity_trigger.area_entered.connect(_on_proximity_area_entered)
	if is_instance_valid(hazard_hitbox):
		if not hazard_hitbox.body_entered.is_connected(_on_hazard_body_entered):
			hazard_hitbox.body_entered.connect(_on_hazard_body_entered)
		if not hazard_hitbox.area_entered.is_connected(_on_hazard_area_entered):
			hazard_hitbox.area_entered.connect(_on_hazard_area_entered)

	reset_hazard()
	# Prevent false activation on the exact initialization frame.
	call_deferred("_mark_settled")

func _mark_settled() -> void:
	_ready_settled = true

func reset_hazard() -> void:
	if is_instance_valid(_fall_tween):
		_fall_tween.kill()
		_fall_tween = null
	pole_state = PoleState.IDLE
	_triggered = false
	_is_landed = false
	_has_hit_vehicle = false
	can_damage_vehicle = false
	has_touched_ground = false
	position = _initial_local_pos
	rotation = _initial_rot
	scale = _initial_scale
	modulate = Color.WHITE

	if is_instance_valid(pole_sprite):
		pole_sprite.texture = upright_texture
		pole_sprite.scale = pole_scale
		pole_sprite.rotation = 0.0
		pole_sprite.flip_h = fall_direction < 0.0
		if upright_texture != null:
			pole_sprite.position = Vector2(0.0, -float(upright_texture.get_height()) * pole_scale.y * 0.5)
	if is_instance_valid(base_sprite):
		base_sprite.visible = false
		base_sprite.texture = base_texture
	if is_instance_valid(impact_sprite):
		impact_sprite.visible = false
		impact_sprite.texture = impact_texture
	if is_instance_valid(proximity_trigger):
		proximity_trigger.set_deferred("monitoring", true)
	if is_instance_valid(hazard_hitbox):
		hazard_hitbox.set_deferred("monitoring", false)
		hazard_hitbox.set_deferred("monitorable", false)

func _is_player_vehicle(node: Node) -> bool:
	var n: Node = node
	while n != null and n != get_tree().root:
		if n.is_in_group("vehicle") or n.name == "Vehicle":
			return true
		n = n.get_parent()
	return false

func _on_proximity_body_entered(body: Node2D) -> void:
	_try_trigger(body)

func _on_proximity_area_entered(area: Area2D) -> void:
	_try_trigger(area)

func _try_trigger(node: Node) -> void:
	if _triggered or not _ready_settled:
		return
	if not _is_player_vehicle(node):
		return
	_triggered = true
	pole_state = PoleState.PROXIMITY_TRIGGERED
	if is_instance_valid(proximity_trigger):
		proximity_trigger.set_deferred("monitoring", false)
	_start_fall_sequence()

func _start_fall_sequence() -> void:
	pole_state = PoleState.FALLING
	can_damage_vehicle = true
	_activate_hazard_hitbox()
	if is_instance_valid(base_sprite) and base_texture != null:
		base_sprite.texture = base_texture
		base_sprite.scale = pole_scale
		base_sprite.position = Vector2(0.0, -float(base_texture.get_height()) * pole_scale.y * 0.5)
		base_sprite.visible = true

	var step_count := leaning_textures.size()
	var step_time := fall_duration / float(maxi(1, step_count + 1))
	_fall_tween = create_tween()
	for i in range(step_count):
		var tex := leaning_textures[i]
		_fall_tween.tween_callback(func(): _apply_pose_texture(tex, 0.0))
		_fall_tween.tween_interval(step_time)
	_fall_tween.tween_callback(_reach_fallen_state)

func _apply_pose_texture(tex: Texture2D, y_shift: float) -> void:
	if not is_instance_valid(pole_sprite) or tex == null:
		return
	var scale_ratio: float = absf(pole_scale.x) / 0.48
	pole_sprite.scale = pole_scale
	pole_sprite.texture = tex
	pole_sprite.position = Vector2(fall_direction * 18.0 * scale_ratio, -float(tex.get_height()) * pole_scale.y * 0.5 + y_shift)

func _activate_hazard_hitbox() -> void:
	if is_instance_valid(hazard_hitbox) and pole_state == PoleState.FALLING and not _has_hit_vehicle:
		hazard_hitbox.set_deferred("monitoring", true)
		hazard_hitbox.set_deferred("monitorable", true)

func _disable_hazard_hitbox() -> void:
	if is_instance_valid(hazard_hitbox):
		hazard_hitbox.set_deferred("monitoring", false)
		hazard_hitbox.set_deferred("monitorable", false)

func _reach_fallen_state() -> void:
	var scale_ratio: float = absf(pole_scale.x) / 0.48
	if is_instance_valid(pole_sprite) and fallen_texture != null:
		var f_scale := pole_scale * fallen_scale_multiplier
		pole_sprite.scale = f_scale
		pole_sprite.texture = fallen_texture
		pole_sprite.position = Vector2(fall_direction * 42.0 * scale_ratio, -float(fallen_texture.get_height()) * f_scale.y * 0.5)
	pole_state = PoleState.LANDED
	_is_landed = true
	can_damage_vehicle = false
	_disable_hazard_hitbox()
	if is_instance_valid(impact_sprite) and impact_texture != null:
		impact_sprite.texture = impact_texture
		impact_sprite.position = Vector2(fall_direction * 52.0 * scale_ratio, -18.0 * scale_ratio)
		impact_sprite.scale = pole_scale * 0.9
		impact_sprite.modulate = Color.WHITE
		impact_sprite.visible = true
		var fx_tw := impact_sprite.create_tween()
		fx_tw.tween_property(impact_sprite, "modulate:a", 0.0, 0.40).set_delay(0.15)
		fx_tw.tween_callback(func(): impact_sprite.visible = false)

func _on_hazard_body_entered(body: Node2D) -> void:
	_try_hit_vehicle(body)

func _on_hazard_area_entered(area: Area2D) -> void:
	_try_hit_vehicle(area)

func _try_hit_vehicle(node: Node) -> void:
	if pole_state != PoleState.FALLING or _is_landed or _has_hit_vehicle or not can_damage_vehicle:
		return
	if not _is_player_vehicle(node):
		return
	_has_hit_vehicle = true
	_disable_hazard_hitbox()
	obstacle_hit.emit(obstacle_id, global_position)
	can_damage_vehicle = false
