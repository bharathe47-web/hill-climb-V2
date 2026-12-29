extends RefCounted

## MobileSupport: the single place that decides whether phone-only behaviour is switched on.
## On PC every helper here does nothing, so desktop controls and behaviour stay unchanged.

## Lets automated tests exercise the phone behaviour on a PC. Never set by the game itself.
static var force_mobile_for_tests: bool = false

static func is_mobile() -> bool:
	return force_mobile_for_tests or OS.has_feature("mobile")

## True when a phone sends the game to the background (Home, a call, screen lock, app switch).
static func is_going_to_background(what: int) -> bool:
	return (what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == MainLoop.NOTIFICATION_APPLICATION_PAUSED) and is_mobile()

## On PC the A/D keys drive AND tilt the car. The touch pedals call this next to their driving
## action so a phone player gets the same air control: Gas = tilt_right, Brake = tilt_left.
static func set_pedal_tilt(tilt_action: StringName, held: bool) -> void:
	if not is_mobile():
		return
	if held:
		Input.action_press(tilt_action)
	else:
		Input.action_release(tilt_action)
