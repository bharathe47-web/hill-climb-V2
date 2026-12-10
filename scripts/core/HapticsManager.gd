class_name HapticsManager
extends RefCounted

## HapticsManager: Lightweight static three-tier mobile vibration helper.
## All gameplay/camera events route through here so desktop platforms stay silent
## and the Settings -> Haptics toggle globally enables/disables feedback.

const SaveManager = preload("res://scripts/core/SaveManager.gd")

const LOW_DURATION_MS: int = 15
const MID_DURATION_MS: int = 40
const HIGH_DURATION_MS: int = 75

static var _recording_enabled: bool = false
static var _recorded_pulses: Array[int] = []

static func low() -> void:
	_pulse(LOW_DURATION_MS)

static func mid() -> void:
	_pulse(MID_DURATION_MS)

static func high() -> void:
	_pulse(HIGH_DURATION_MS)

static func _pulse(duration_ms: int) -> void:
	if not SaveManager.get_haptics_enabled():
		return
	if _recording_enabled:
		_recorded_pulses.append(duration_ms)
	if not OS.has_feature("mobile"):
		return
	Input.vibrate_handheld(duration_ms)
