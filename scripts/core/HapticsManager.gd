class_name HapticsManager
extends RefCounted

## HapticsManager: Lightweight static three-tier mobile vibration helper.
## All gameplay/camera events route through here so desktop platforms stay silent
## and the Settings -> Haptics toggle globally enables/disables feedback.

const SaveManager = preload("res://scripts/core/SaveManager.gd")

const LIGHT_DURATION_MS: int = 20
const MEDIUM_DURATION_MS: int = 45
const HEAVY_DURATION_MS: int = 80

static var _recording_enabled: bool = false
static var _recorded_pulses: Array[int] = []

static func light() -> void:
	_pulse(LIGHT_DURATION_MS)

static func medium() -> void:
	_pulse(MEDIUM_DURATION_MS)

static func heavy() -> void:
	_pulse(HEAVY_DURATION_MS)

static func _pulse(duration_ms: int) -> void:
	if not SaveManager.get_haptics_enabled():
		return
	if _recording_enabled:
		_recorded_pulses.append(duration_ms)
	if not OS.has_feature("mobile"):
		return
	Input.vibrate_handheld(duration_ms)
