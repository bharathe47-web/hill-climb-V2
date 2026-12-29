extends Node

## QualityManager: Global frame-rate cap and LOW/HIGH quality tier coordinator.
## Physics stays locked at 60 ticks/s; only Engine.max_fps and visual multipliers change.

signal tier_changed(is_low: bool)

enum QualityMode { AUTO = 0, LOW = 1, HIGH = 2 }

const SaveManager = preload("res://scripts/core/SaveManager.gd")

const LOW_MAX_FPS := 30
const HIGH_MAX_FPS := 60
const LOW_PARTICLE_MULT := 0.4
const HIGH_PARTICLE_MULT := 1.0
## ~4 GiB physical RAM threshold (with small OS reserve slack so 4 GB phones pick LOW).
const AUTO_LOW_RAM_BYTES := 4_300_000_000
const AUTO_DROP_AVG_MS := 20.0
const AUTO_DROP_DURATION_SEC := 10.0

var mode: int = QualityMode.AUTO
var _effective_low: bool = false
var _auto_locked_low: bool = false
var _in_gameplay: bool = false
var _slow_accum_sec: float = 0.0
var _frame_ms_sum: float = 0.0
var _frame_count: int = 0
var _last_tick_us: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mode = SaveManager.get_quality_mode()
	_recompute_tier(true)
	_last_tick_us = Time.get_ticks_usec()

func is_low() -> bool:
	return _effective_low

func get_particle_multiplier() -> float:
	return LOW_PARTICLE_MULT if _effective_low else HIGH_PARTICLE_MULT

func get_mode() -> int:
	return mode

func set_mode(new_mode: int) -> void:
	mode = clampi(new_mode, QualityMode.AUTO, QualityMode.HIGH)
	SaveManager.set_quality_mode(mode)
	_auto_locked_low = false
	_reset_auto_window()
	_recompute_tier(true)

## Called by game modes when active gameplay starts/ends (ignores loading screens & transitions).
func set_gameplay_active(active: bool) -> void:
	_in_gameplay = active
	_reset_auto_window()

func scale_particle_amount(base_amount: int) -> int:
	if not _effective_low:
		return maxi(1, base_amount)
	return maxi(1, int(round(float(base_amount) * LOW_PARTICLE_MULT)))

func apply_to_particles(node: Node) -> void:
	if node is CPUParticles2D or node is GPUParticles2D:
		if not node.has_meta(&"qm_base_amount"):
			node.set_meta(&"qm_base_amount", int(node.get("amount")))
		var base_amt := int(node.get_meta(&"qm_base_amount"))
		node.set("amount", scale_particle_amount(base_amt))

func _reset_auto_window() -> void:
	_slow_accum_sec = 0.0
	_frame_ms_sum = 0.0
	_frame_count = 0

func _recompute_tier(force_apply: bool = false) -> void:
	var want_low := false
	match mode:
		QualityMode.LOW:
			want_low = true
		QualityMode.HIGH:
			want_low = false
		_:
			want_low = _auto_locked_low or _detect_low_ram()
	var changed := (want_low != _effective_low)
	_effective_low = want_low
	if changed or force_apply:
		if DisplayServer.get_name() != "headless":
			Engine.max_fps = LOW_MAX_FPS if _effective_low else HIGH_MAX_FPS
		# shortcut: content_scale_mode=VIEWPORT not flipped automatically until HUD sharpness is verified on a real phone.
		if changed:
			tier_changed.emit(_effective_low)

func _detect_low_ram() -> bool:
	var info: Dictionary = OS.get_memory_info()
	if info.has("physical"):
		var phys := int(info["physical"])
		if phys > 0 and phys <= AUTO_LOW_RAM_BYTES:
			return true
	return false

func _process(delta: float) -> void:
	var now_us := Time.get_ticks_usec()
	var frame_ms := float(now_us - _last_tick_us) * 0.001
	_last_tick_us = now_us
	if mode != QualityMode.AUTO or _effective_low or not _in_gameplay or get_tree().paused:
		return
	# Ignore extreme outlier spikes (> 500 ms, e.g. OS suspend / scene load).
	if frame_ms <= 0.0 or frame_ms > 500.0:
		return
	_frame_ms_sum += frame_ms
	_frame_count += 1
	_slow_accum_sec += delta
	if _slow_accum_sec >= AUTO_DROP_DURATION_SEC:
		var avg_ms := _frame_ms_sum / maxf(1.0, float(_frame_count))
		if avg_ms > AUTO_DROP_AVG_MS:
			_auto_locked_low = true
			_recompute_tier(true)
			print("[QualityManager] Auto dropped to LOW (avg %.1f ms over %.1f s)" % [avg_ms, _slow_accum_sec])
		_reset_auto_window()
