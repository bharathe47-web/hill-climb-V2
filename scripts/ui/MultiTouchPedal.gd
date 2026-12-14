class_name MultiTouchPedal
extends Node

## MultiTouchPedal: makes a TextureButton pedal respond to ANY finger, independently.
##
## A plain BaseButton only reacts to mouse events, and Godot emulates the mouse from the FIRST
## touch only. So with two TextureButton pedals, holding Gas with one finger made Brake dead to a
## second finger (and vice-versa). TouchScreenButton pedals (Indian Roads HUD) don't have this
## problem; this helper gives the TextureButton pedals (Endless / Survival HUD) the same behaviour.
##
## INPUT ROUTING ONLY: it never touches vehicle physics and never presses actions itself. It
## emits the pedal's own `button_down` / `button_up` signals, so the HUD's existing
## _on_gas_down/_on_gas_up/_on_brake_down/_on_brake_up handlers stay the single input path.
##   - Each pedal tracks its own set of touch indices: holding, releasing and multi-finger
##     presses on one pedal never affect the other pedal.
##   - button_down fires once when the first finger lands, button_up once when the last lifts
##     (no duplicated input events).
##   - The button's own mouse handling is masked off, so the emulated mouse of finger 0 can't
##     fire a second, duplicate press. Desktop mouse still works because the project has
##     pointing/emulate_touch_from_mouse=true (a click arrives here as touch index 0).
##   - A finger lifted anywhere (even after sliding off the pedal), the pedal being hidden or
##     freed, or the app losing focus always releases the pedal: no stuck accelerator/brake.
##
## Usage (one line per pedal; repeat calls are harmless):
##   MultiTouchPedal.attach(gas_pedal)
##   MultiTouchPedal.attach(brake_pedal)

const NODE_NAME := "MultiTouchPedal"

var _pedal: BaseButton = null
var _touches: Dictionary = {}  # touch index -> true
var _holding: bool = false

## Adds (or returns the existing) helper under `pedal`. Returns null when it can't be set up.
static func attach(pedal: BaseButton) -> MultiTouchPedal:
	if not is_instance_valid(pedal):
		return null
	var existing := pedal.get_node_or_null(NODE_NAME) as MultiTouchPedal
	if existing:
		return existing
	var helper := MultiTouchPedal.new()
	helper.name = NODE_NAME
	pedal.add_child(helper)
	return helper

func _ready() -> void:
	# Keep tracking finger releases while the tree is paused, so a pedal held when the game
	# pauses is still released when the finger lifts. New presses can't start while paused:
	# a paused pedal (Control) receives no gui_input.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pedal = get_parent() as BaseButton
	if _pedal == null:
		set_process_input(false)
		return
	# Ignore (emulated) mouse in BaseButton itself: touches are handled below instead.
	_pedal.button_mask = 0
	# Never take keyboard focus, so ui_accept (Space/Enter) can't press a pedal by accident.
	_pedal.focus_mode = Control.FOCUS_NONE
	# Toggle mode is used only so the pressed texture can be shown with set_pressed_no_signal();
	# with the mouse masked off and no focus, the player can never toggle it directly.
	_pedal.toggle_mode = true
	_pedal.set_pressed_no_signal(false)
	_pedal.gui_input.connect(_on_pedal_gui_input)
	_pedal.visibility_changed.connect(_on_visibility_changed)

func _exit_tree() -> void:
	_release_all()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()

## Whether at least one finger is currently holding this pedal.
func is_held() -> bool:
	return _holding

func _on_pedal_gui_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed:
		if _pedal.disabled or not _pedal.is_visible_in_tree():
			return
		_touches[touch.index] = true
	else:
		_touches.erase(touch.index)
	_pedal.accept_event()
	_sync()

## Safety net: a finger that slid off the pedal is released wherever it lifts.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch and not touch.pressed and _touches.has(touch.index):
		_touches.erase(touch.index)
		_sync()

func _on_visibility_changed() -> void:
	if is_instance_valid(_pedal) and not _pedal.is_visible_in_tree():
		_release_all()

func _release_all() -> void:
	_touches.clear()
	_sync()

func _sync() -> void:
	var want: bool = not _touches.is_empty()
	if want == _holding or not is_instance_valid(_pedal):
		return
	_holding = want
	_pedal.set_pressed_no_signal(want)
	if want:
		_pedal.button_down.emit()
	else:
		_pedal.button_up.emit()
