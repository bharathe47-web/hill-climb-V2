class_name HeavenPortal
extends Node2D

## HeavenPortal: Exit-lip trigger positioned at the crest of the Normal Land -> Heaven
## launch ramp (300m cycle boundary). Preserves signal compatibility (`traversed`)
## while retiring the old flat archway / zero-vertical-motion presentation.

signal traversed(portal: HeavenPortal, cycle_index: int)

@export var cycle_index: int = 0
@export var portal_distance_m: float = 300.0

var is_traversed: bool = false

@onready var trigger_area: Area2D = $TriggerArea
@onready var arch_sprite: Sprite2D = get_node_or_null("Arch")
@onready var glow_sprite: Sprite2D = get_node_or_null("Glow")
@onready var vortex_sprite: Sprite2D = $Vortex
@onready var sparkles_particles: CPUParticles2D = $Sparkles
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

func _ready() -> void:
	# Hide legacy flat archway/vortex sprites; the physical ramp is the transition cue
	if arch_sprite:
		arch_sprite.visible = false
	if vortex_sprite:
		vortex_sprite.visible = false
	if glow_sprite:
		glow_sprite.visible = false
	if trigger_area and not trigger_area.body_entered.is_connected(_on_body_entered):
		trigger_area.body_entered.connect(_on_body_entered)

func _process(_delta: float) -> void:
	pass

func _on_body_entered(body: Node) -> void:
	if is_traversed:
		return
	if _is_vehicle(body):
		var veh := body
		if body.get_parent() and (body.get_parent().name == "Vehicle" or body.get_parent().is_in_group("vehicle")):
			veh = body.get_parent()
		if is_instance_valid(veh) and veh.has_method("begin_heaven_ascent"):
			veh.begin_heaven_ascent()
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
		sparkles_particles.speed_scale = 2.0

	if audio_player and audio_player.stream:
		audio_player.play()

	traversed.emit(self, cycle_index)
