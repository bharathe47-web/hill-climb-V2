extends RefCounted

## MobileLayout: phone-only screen adjustments (notch spacing, bigger text and touch areas).
## Every caller checks MobileSupport.is_mobile() first, so PC layouts are never touched.
## Sizes are canvas units: the canvas is always 720 high, so 84 units is about 48 dp on a phone.

const TOUCH_MIN := 84.0
const TEXT_MIN := 15
## How much bigger the driving buttons (Gas, Brake, Nitro, Shield) are on a phone than on PC.
const DRIVE_SCALE := 1.4
## How far the speedometer moves left to stay clear of the bigger Gas pedal.
const SPEEDOMETER_SHIFT := 68.0
## Smallest side gap, so nothing sits in a rounded screen corner.
const MIN_SIDE_INSET := 14.0

## Test hook: side cutout in canvas units, or -1 to ask the device.
static var cutout_for_tests: float = -1.0

## Space to keep free on BOTH sides. The larger side is used for both, so the layout stays right
## when the phone is turned 180 degrees and the notch changes side.
static func side_inset(node: Node) -> float:
	if cutout_for_tests >= 0.0:
		return maxf(MIN_SIDE_INSET, cutout_for_tests)
	var window := node.get_window()
	if window == null or window.size.x <= 0:
		return MIN_SIDE_INSET
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0:
		return MIN_SIDE_INSET
	var left := float(safe.position.x - window.position.x)
	var right := float(window.position.x + window.size.x - safe.end.x)
	var to_canvas := node.get_viewport().get_visible_rect().size.x / float(window.size.x)
	# A cutout is never a large part of the screen; ignore nonsense values from the device.
	return clampf(maxf(left, right) * to_canvas, MIN_SIDE_INSET, 140.0)

## Insets a full-width control, moving everything anchored to its left and right edges inwards.
static func inset_sides(control: Control, inset: float) -> void:
	if is_instance_valid(control):
		control.offset_left = inset
		control.offset_right = -inset

## Enlarges a button's own decorations (rings, badges) together with the button.
static func scale_children(button: Control, factor: float) -> void:
	for child in button.get_children():
		if child is Control and child.name != "TouchArea":
			(child as Control).position *= factor
			(child as Control).scale = Vector2.ONE * factor

## Raises small text to a readable size. Larger text is left alone.
static func raise_text(root: Node, minimum: int = TEXT_MIN) -> void:
	if root is Label or root is Button:
		var c := root as Control
		if c.get_theme_font_size("font_size") < minimum:
			c.add_theme_font_size_override("font_size", minimum)
	for child in root.get_children():
		raise_text(child, minimum)

## Extends a button's touch area to at least `minimum` without changing how it looks:
## an invisible button centred on it passes its presses on.
static func extend_touch(button: BaseButton, minimum := Vector2(TOUCH_MIN, TOUCH_MIN)) -> void:
	if not is_instance_valid(button) or button.has_node("TouchArea"):
		return
	var area := Button.new()
	area.name = "TouchArea"
	area.focus_mode = Control.FOCUS_NONE
	for style in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		area.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	button.add_child(area)
	var fit := func() -> void:
		var target := button.size.max(minimum)
		area.position = (button.size - target) * 0.5
		area.size = target
	button.resized.connect(fit)
	fit.call()
	area.pressed.connect(func() -> void:
		if not button.disabled:
			button.pressed.emit()
	)
