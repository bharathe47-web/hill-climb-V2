class_name SurvivalVictoryConfetti
extends Control

## SurvivalVictoryConfetti: one-shot, screen-space confetti celebration for the Survival finish.
##
## Source: 01bugs/confetti_transparent.webm (1280x720, 30 fps, 10 s, VP9 with real alpha).
## Godot 4 can't play WebM, so the clip was converted to Ogg Theora, which Godot plays on every
## platform including Android. Theora has no alpha channel, so each frame is "packed": colour
## (premultiplied) on top, alpha mask below, at 960x540 per half. The packed_alpha_video shader
## recombines them, so the original confetti colours, motion and soft edges are kept and no black
## rectangle is ever drawn.
##
## Layout: covers the viewport at the video's 16:9 aspect (cover-fit, centred, never stretched).
## Input passes straight through (MOUSE_FILTER_IGNORE), so the completion buttons stay usable.
## Playback: play_once() runs the clip a single time. When it finishes, the player is hidden and its
## stream released; reset() stops and clears it (restart / exit). Only one player is ever created.

signal finished

const VIDEO_PATH := "res://assets/effects/survival/confetti/confetti_packed_alpha.ogv"
const PACKED_ALPHA_SHADER: Shader = preload("res://scripts/shaders/packed_alpha_video.gdshader")
## Aspect of one half of the packed video (the visible image).
const VIDEO_ASPECT := 16.0 / 9.0
## Slight transparency so the gate, car and completion text always read through the confetti.
const OVERLAY_OPACITY := 0.95

var _player: VideoStreamPlayer = null
var _low_burst: CPUParticles2D = null
var _is_playing: bool = false

func _init() -> void:
	name = "SurvivalVictoryConfetti"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player = VideoStreamPlayer.new()
	_player.name = "ConfettiVideo"
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.expand = true
	_player.loop = false
	_player.autoplay = false
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	var mat := ShaderMaterial.new()
	mat.shader = PACKED_ALPHA_SHADER
	mat.set_shader_parameter("opacity", OVERLAY_OPACITY)
	_player.material = mat
	add_child(_player)
	_player.finished.connect(_on_video_finished)
	resized.connect(_layout)
	_layout()

func is_playing() -> bool:
	return _is_playing

## Starts the celebration once. Calls while it is already playing are ignored (never restarts).
func play_once() -> void:
	if _is_playing:
		return
	var qm := get_node_or_null("/root/QualityManager")
	if qm != null and qm.has_method("is_low") and qm.is_low():
		_play_low_particle_burst()
		return
	var stream := load(VIDEO_PATH) as VideoStream
	if stream == null:
		push_warning("SurvivalVictoryConfetti: could not load %s" % VIDEO_PATH)
		return
	_is_playing = true
	_player.stream = stream
	_layout()
	visible = true
	_player.visible = true
	_player.play()

func _play_low_particle_burst() -> void:
	_is_playing = true
	visible = true
	if is_instance_valid(_player):
		_player.visible = false
	if not is_instance_valid(_low_burst):
		_low_burst = CPUParticles2D.new()
		_low_burst.name = "LowConfettiBurst"
		_low_burst.one_shot = true
		_low_burst.explosiveness = 0.85
		_low_burst.amount = 36
		_low_burst.lifetime = 2.4
		_low_burst.direction = Vector2(0.0, 1.0)
		_low_burst.spread = 55.0
		_low_burst.initial_velocity_min = 90.0
		_low_burst.initial_velocity_max = 260.0
		_low_burst.gravity = Vector2(0.0, 220.0)
		_low_burst.scale_amount_min = 4.0
		_low_burst.scale_amount_max = 8.0
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1.0, 0.85, 0.2), Color(0.95, 0.35, 0.45), Color(0.3, 0.85, 1.0)])
		_low_burst.color_ramp = grad
		_low_burst.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_low_burst)
	var area := size if size.x > 0.0 else get_viewport_rect().size
	_low_burst.position = Vector2(area.x * 0.5, 0.0)
	_low_burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_low_burst.emission_rect_extents = Vector2(area.x * 0.45, 10.0)
	_low_burst.restart()
	get_tree().create_timer(2.6, true).timeout.connect(func():
		if _is_playing:
			_on_video_finished()
	)

## Stops any playback and returns to the initial hidden state (used on restart / exit).
func reset() -> void:
	_is_playing = false
	if is_instance_valid(_player):
		_player.stop()
		_player.stream = null
	if is_instance_valid(_low_burst):
		_low_burst.emitting = false
	visible = false

func _on_video_finished() -> void:
	reset()
	finished.emit()

## Cover-fit at 16:9: fills the screen on any aspect ratio, centred, never stretched.
func _layout() -> void:
	if not is_instance_valid(_player):
		return
	var area: Vector2 = size
	if area.x <= 0.0 or area.y <= 0.0:
		area = get_viewport_rect().size
	var w: float = maxf(area.x, area.y * VIDEO_ASPECT)
	var h: float = w / VIDEO_ASPECT
	_player.position = (area - Vector2(w, h)) * 0.5
	_player.size = Vector2(w, h)

func _exit_tree() -> void:
	reset()
