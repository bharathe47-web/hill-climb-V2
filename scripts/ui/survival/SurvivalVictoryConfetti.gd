class_name SurvivalVictoryConfetti
extends Control

## SurvivalVictoryConfetti: one-shot, screen-space confetti celebration for the Survival finish.
##
## A single CPUParticles2D burst falls from the top of the screen, on every quality level.
## Input passes straight through (MOUSE_FILTER_IGNORE), so the completion buttons stay usable.
## Playback: play_once() runs the burst a single time, then hides it and emits finished;
## reset() stops and clears it (restart / exit). Only one emitter is ever created.

signal finished

const BURST_LIFETIME := 2.4
## A little longer than the particle lifetime, so the last pieces fade before hiding.
const BURST_DURATION := 2.6

var _burst: CPUParticles2D = null
var _is_playing: bool = false

func _init() -> void:
	name = "SurvivalVictoryConfetti"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func is_playing() -> bool:
	return _is_playing

## Starts the celebration once. Calls while it is already playing are ignored (never restarts).
func play_once() -> void:
	if _is_playing:
		return
	_is_playing = true
	visible = true
	if not is_instance_valid(_burst):
		_create_burst()
	var area := size if size.x > 0.0 else get_viewport_rect().size
	_burst.position = Vector2(area.x * 0.5, 0.0)
	_burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_burst.emission_rect_extents = Vector2(area.x * 0.45, 10.0)
	_burst.restart()
	get_tree().create_timer(BURST_DURATION, true).timeout.connect(func():
		if _is_playing:
			_on_burst_finished()
	)

func _create_burst() -> void:
	_burst = CPUParticles2D.new()
	_burst.name = "ConfettiBurst"
	_burst.one_shot = true
	_burst.explosiveness = 0.85
	_burst.amount = 36
	_burst.lifetime = BURST_LIFETIME
	_burst.direction = Vector2(0.0, 1.0)
	_burst.spread = 55.0
	_burst.initial_velocity_min = 90.0
	_burst.initial_velocity_max = 260.0
	_burst.gravity = Vector2(0.0, 220.0)
	_burst.scale_amount_min = 4.0
	_burst.scale_amount_max = 8.0
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 0.85, 0.2), Color(0.95, 0.35, 0.45), Color(0.3, 0.85, 1.0)])
	_burst.color_ramp = grad
	_burst.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_burst)

## Stops any playback and returns to the initial hidden state (used on restart / exit).
func reset() -> void:
	_is_playing = false
	if is_instance_valid(_burst):
		_burst.emitting = false
	visible = false

func _on_burst_finished() -> void:
	reset()
	finished.emit()

func _exit_tree() -> void:
	reset()
