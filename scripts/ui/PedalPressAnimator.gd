class_name PedalPressAnimator
extends Node

## PedalPressAnimator: visual press/release animation for the Gas and Brake pedals.
##
## When the pedal is held, it folds back on its bottom hinge: it gets shorter, its top leans
## toward the screen centre, it sinks slightly and darkens. On release it springs back upright.
## The look follows the reference capture in 01bugs/.
##
## This component is VISUAL ONLY. It never presses or releases input actions: the HUD's existing
## button_down/button_up handlers (or a TouchScreenButton's own `action`) stay the single input
## path. The pressed state is read back from the button and from the input action, so:
##   - touch, mouse and keyboard (A/D, arrows) all animate the same way,
##   - if the action is released, the pedal always returns upright (no stuck visuals).
## The deformation is a vertex shader, so the button's touch rect never moves under the finger.
##
## Usage (one line per pedal; repeat calls are harmless):
##   PedalPressAnimator.attach(gas_pedal, &"accelerate", -1.0)    # right pedal leans left
##   PedalPressAnimator.attach(brake_pedal, &"brake_reverse", 1.0) # left pedal leans right

const NODE_NAME := "PedalPressAnimator"
const PEDAL_SHADER: Shader = preload("res://scripts/shaders/pedal_press.gdshader")

## Seconds for a full press (0 -> 1). Short so the pedal feels instant under the finger.
@export var press_time: float = 0.07
## Seconds for a full release (1 -> 0), with a small spring overshoot.
@export var release_time: float = 0.16

var action: StringName = &""
## +1 leans the top to the right (left pedal), -1 to the left (right pedal).
var lean_dir: float = 1.0

var _pedal: CanvasItem = null
var _material: ShaderMaterial = null
var _tween: Tween = null
var _is_down: bool = false
var _press_amount: float = 0.0

## Adds (or returns the existing) animator under `pedal`. Returns null when it can't be set up.
static func attach(pedal: CanvasItem, input_action: StringName, lean_direction: float) -> PedalPressAnimator:
	if not is_instance_valid(pedal):
		return null
	var existing := pedal.get_node_or_null(NODE_NAME) as PedalPressAnimator
	if existing:
		return existing
	var anim := PedalPressAnimator.new()
	anim.name = NODE_NAME
	anim.action = input_action
	anim.lean_dir = signf(lean_direction) if lean_direction != 0.0 else 1.0
	pedal.add_child(anim)
	return anim

func _ready() -> void:
	# Keep running while the tree is paused so a pedal released on pause still springs back.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pedal = get_parent() as CanvasItem
	if _pedal == null:
		set_process(false)
		return
	if _pedal.material != null:
		push_warning("PedalPressAnimator: %s already has a material; press animation disabled." % _pedal.name)
		set_process(false)
		return
	_material = ShaderMaterial.new()
	_material.shader = PEDAL_SHADER
	_material.set_shader_parameter("lean_dir", lean_dir)
	_pedal.material = _material
	_apply_press(0.0)

func _exit_tree() -> void:
	if _tween:
		_tween.kill()
		_tween = null

func _process(_delta: float) -> void:
	var down := _read_pressed()
	if down != _is_down:
		_is_down = down
		_animate_to(1.0 if down else 0.0)

## Current animation progress (0 = upright, 1 = fully pressed; may briefly dip below 0 on the
## spring-back overshoot).
func get_press_amount() -> float:
	return _press_amount

func is_shown_pressed() -> bool:
	return _is_down

func _read_pressed() -> bool:
	if not _pedal.is_visible_in_tree():
		return false
	if _pedal is BaseButton and (_pedal as BaseButton).is_pressed():
		return true
	if _pedal is TouchScreenButton and (_pedal as TouchScreenButton).is_pressed():
		return true
	return action != &"" and InputMap.has_action(action) and Input.is_action_pressed(action)

func _animate_to(target: float) -> void:
	if _tween:
		_tween.kill()
	# Start from the current value so switching mid-animation never jumps or flickers.
	var distance: float = clampf(absf(target - _press_amount), 0.0, 1.0)
	_tween = create_tween()
	if target > 0.5:
		_tween.tween_method(_apply_press, _press_amount, target, maxf(press_time * distance, 0.01)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_method(_apply_press, _press_amount, target, maxf(release_time * distance, 0.01)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _apply_press(value: float) -> void:
	_press_amount = value
	if _material == null:
		return
	_update_hinge()
	_material.set_shader_parameter("press", value)

## The hinge is the bottom-centre of the art as actually drawn. HUD skins swap textures and
## resize the pedals after _ready, so it is recomputed on every update (cheap arithmetic).
func _update_hinge() -> void:
	var tex: Texture2D = null
	var drawn_pos := Vector2.ZERO
	var drawn_size := Vector2.ONE
	if _pedal is TextureButton:
		var tb := _pedal as TextureButton
		tex = tb.texture_normal
		drawn_size = tb.size
		if tex and tb.ignore_texture_size and tb.stretch_mode == TextureButton.STRETCH_KEEP_ASPECT_CENTERED:
			var ts := tex.get_size()
			if ts.x > 0.0 and ts.y > 0.0:
				var s: float = minf(tb.size.x / ts.x, tb.size.y / ts.y)
				drawn_size = ts * s
				drawn_pos = (tb.size - drawn_size) * 0.5
		elif tex and not tb.ignore_texture_size:
			drawn_size = tex.get_size()
	elif _pedal is TouchScreenButton:
		tex = (_pedal as TouchScreenButton).texture_normal
		if tex:
			drawn_size = tex.get_size()
	elif _pedal is Control:
		drawn_size = (_pedal as Control).size
	_material.set_shader_parameter("hinge", Vector2(drawn_pos.x + drawn_size.x * 0.5, drawn_pos.y + drawn_size.y))
	_material.set_shader_parameter("art_height", maxf(drawn_size.y, 1.0))
