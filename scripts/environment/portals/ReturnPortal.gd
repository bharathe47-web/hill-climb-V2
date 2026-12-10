class_name ReturnPortal
extends Node2D

## ReturnPortal: Physical gateway spawned at the 900m boundary (Hell -> Normal Land).
## Features warm limestone pillars entwined with green countryside vines,
## pastoral golden-emerald vortex, and sunny sparkles. Preserves vehicle momentum.

signal traversed(portal: ReturnPortal, cycle_index: int)

@export var cycle_index: int = 0
@export var portal_distance_m: float = 900.0
@export var fade_start_distance: float = 780.0
@export var fade_end_distance: float = 220.0

var is_traversed: bool = false
var _approach_visibility: float = 1.0
var _max_reached_visibility: float = 0.0
var _base_scale: Vector2 = Vector2.ONE
var _vortex_base_scale: Vector2 = Vector2(0.78, 0.88)
var _base_glow_alpha: float = 0.32
var _base_vortex_alpha: float = 0.78
var _base_arch_alpha: float = 1.0
var _cached_vehicle: Node2D = null

@onready var trigger_area: Area2D = $TriggerArea
@onready var glow_sprite: Sprite2D = get_node_or_null("Glow")
@onready var arch_sprite: Sprite2D = get_node_or_null("Arch")
@onready var vortex_sprite: Sprite2D = $Vortex
@onready var sparkles_particles: CPUParticles2D = $Sparkles
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

func _ready() -> void:
	_base_scale = scale
	if vortex_sprite:
		_vortex_base_scale = vortex_sprite.scale
		_base_vortex_alpha = vortex_sprite.modulate.a
	if glow_sprite:
		_base_glow_alpha = glow_sprite.modulate.a
	if arch_sprite:
		_base_arch_alpha = arch_sprite.modulate.a
	if trigger_area and not trigger_area.body_entered.is_connected(_on_body_entered):
		trigger_area.body_entered.connect(_on_body_entered)
	_update_approach_visibility()

func _process(delta: float) -> void:
	_update_approach_visibility()
	if vortex_sprite:
		vortex_sprite.rotation += 1.4 * delta
		var pulse := 1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.004)
		vortex_sprite.scale = _vortex_base_scale * pulse

func _update_approach_visibility() -> void:
	var vis_target := 1.0
	if not is_traversed:
		if not is_instance_valid(_cached_vehicle) and is_inside_tree():
			_cached_vehicle = get_tree().get_first_node_in_group("vehicle") as Node2D
		if is_instance_valid(_cached_vehicle):
			var dist := global_position.x - _cached_vehicle.global_position.x
			var span := maxf(1.0, fade_start_distance - fade_end_distance)
			var raw_t := clampf(1.0 - (dist - fade_end_distance) / span, 0.0, 1.0)
			var smooth_t := raw_t * raw_t * (3.0 - 2.0 * raw_t)
			_max_reached_visibility = maxf(_max_reached_visibility, smooth_t)
			vis_target = _max_reached_visibility
	_approach_visibility = vis_target
	scale = _base_scale * lerpf(0.84, 1.0, _approach_visibility)
	if arch_sprite:
		arch_sprite.modulate.a = _base_arch_alpha * _approach_visibility
	if glow_sprite:
		glow_sprite.modulate.a = _base_glow_alpha * _approach_visibility
	if vortex_sprite:
		vortex_sprite.modulate.a = _base_vortex_alpha * _approach_visibility
	if sparkles_particles:
		sparkles_particles.modulate.a = _approach_visibility
		sparkles_particles.emitting = _approach_visibility > 0.15

func _on_body_entered(body: Node) -> void:
	if is_traversed:
		return
	if _is_vehicle(body):
		trigger_traversal()

func _is_vehicle(body: Node) -> bool:
	if not body:
		return false
	if body is RigidBody2D and (body.name == "Vehicle" or body.is_in_group("vehicle") or body.get("current_nitro") != null):
		return true
	if body.get_parent() and (body.get_parent().name == "Vehicle" or body.get_parent().is_in_group("vehicle")):
		return true
	return false

func trigger_traversal() -> void:
	if is_traversed:
		return
	is_traversed = true
	
	if sparkles_particles:
		sparkles_particles.amount = 40
		sparkles_particles.speed_scale = 1.8
	
	if audio_player and audio_player.stream:
		audio_player.play()
	
	traversed.emit(self, cycle_index)
