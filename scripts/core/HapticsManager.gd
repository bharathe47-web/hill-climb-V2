class_name HapticsManager
extends RefCounted

## HapticsManager: Central authority for restrained, death-only handheld vibration.
## All gameplay modes route through play_death_haptic() so desktop targets stay silent,
## Settings -> Haptics is respected, and each run can pulse at most once until reset.

const SaveManager = preload("res://scripts/core/SaveManager.gd")

const DEATH_DURATION_MS: int = 100
const DEATH_AMPLITUDE: float = 0.50

static var _death_haptic_triggered_for_run: bool = false
static var _recording_enabled: bool = false
static var _recorded_pulses: Array[int] = []
static var _recorded_amplitudes: Array[float] = []

## Clears the per-run duplicate guard at genuine run start / restart without vibrating.
static func reset_run_guard() -> void:
	_death_haptic_triggered_for_run = false

## Triggers one short, restrained vibration for an authoritative fatal player death.
static func play_death_haptic() -> bool:
	if _death_haptic_triggered_for_run:
		return false
	_death_haptic_triggered_for_run = true
	if not SaveManager.get_haptics_enabled():
		return false
	if _recording_enabled:
		_recorded_pulses.append(DEATH_DURATION_MS)
		_recorded_amplitudes.append(DEATH_AMPLITUDE)
	if not OS.has_feature("mobile"):
		return false
	Input.vibrate_handheld(DEATH_DURATION_MS, DEATH_AMPLITUDE)
	return true
