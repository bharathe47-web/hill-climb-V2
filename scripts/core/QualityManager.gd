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
## LOW draws Survival and Endless at this share of the screen resolution. Menus stay at full
## resolution so small text is sharp.
const LOW_GAMEPLAY_RENDER_SCALE := 0.75
## ~4 GiB physical RAM threshold (with small OS reserve slack so 4 GB phones pick LOW).
const AUTO_LOW_RAM_BYTES := 4_300_000_000
const AUTO_DROP_AVG_MS := 20.0
const AUTO_DROP_DURATION_SEC := 10.0

const LOW_HIDDEN_PARALLAX := {
	"ParallaxEnvironment": ["DistantCloudsLayer", "DistantForestLayer"],
	"HeavenEnvironment": ["DistantCloudsLayer", "DoveFlockLayer", "NearFloraLayer"],
	"HellEnvironment": ["LavaThermalLayer"],
	"DestroyedCityEnvironment": ["ForegroundPropsLayer"],
}
const GROUP_SCALED_PARTICLES := &"qm_scaled_particles"
const GROUP_LOW_HIDDEN_PARALLAX := &"qm_low_hidden_parallax"

var mode: int = QualityMode.AUTO
var _effective_low: bool = false
var _auto_locked_low: bool = false
var _in_gameplay: bool = false
var _slow_accum_sec: float = 0.0
var _frame_ms_sum: float = 0.0
var _frame_count: int = 0
var _last_tick_us: int = 0
var _render_scale: float = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mode = SaveManager.get_quality_mode()
	_recompute_tier(true)
	get_tree().node_added.connect(_on_node_added)
	_sweep_tree(get_tree().root)
	# The window resets its drawing size when it changes, so set ours again afterwards.
	get_tree().root.size_changed.connect(func(): _apply_render_scale.call_deferred(true))
	_last_tick_us = Time.get_ticks_usec()

func _sweep_tree(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_sweep_tree(child)

func _on_node_added(node: Node) -> void:
	if node is CPUParticles2D or node is GPUParticles2D:
		if not node.is_in_group(GROUP_SCALED_PARTICLES):
			node.add_to_group(GROUP_SCALED_PARTICLES)
		apply_to_particles(node)
	elif node is ParallaxLayer:
		var p := node.get_parent()
		if p != null and LOW_HIDDEN_PARALLAX.has(p.name) and node.name in LOW_HIDDEN_PARALLAX[p.name]:
			if not node.is_in_group(GROUP_LOW_HIDDEN_PARALLAX):
				node.add_to_group(GROUP_LOW_HIDDEN_PARALLAX)
			node.visible = not _effective_low

func _apply_tier_to_tree() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(GROUP_SCALED_PARTICLES):
		if is_instance_valid(n):
			apply_to_particles(n)
	for l in get_tree().get_nodes_in_group(GROUP_LOW_HIDDEN_PARALLAX):
		if is_instance_valid(l) and l is CanvasItem:
			l.visible = not _effective_low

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
	_apply_render_scale()

func scale_particle_amount(base_amount: int) -> int:
	if not _effective_low:
		return maxi(1, base_amount)
	return maxi(1, int(round(float(base_amount) * LOW_PARTICLE_MULT)))

func apply_to_particles(node: Node) -> void:
	if node is CPUParticles2D or node is GPUParticles2D:
		if not node.has_meta(&"qm_base_amount"):
			node.set_meta(&"qm_base_amount", int(node.get("amount")))
		var base_amt := int(node.get_meta(&"qm_base_amount"))
		var want_amt := scale_particle_amount(base_amt)
		if int(node.get("amount")) != want_amt:
			node.set("amount", want_amt)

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
		_apply_tier_to_tree()
		_apply_render_scale()
		if changed:
			tier_changed.emit(_effective_low)

## Draws the game with fewer pixels and stretches it to the screen. Done on the RenderingServer so
## layout and touch positions do not change.
func _apply_render_scale(force: bool = false) -> void:
	var want := LOW_GAMEPLAY_RENDER_SCALE if _effective_low and _in_gameplay else 1.0
	if DisplayServer.get_name() == "headless" or (want == _render_scale and (want == 1.0 or not force)):
		return
	_render_scale = want
	var window := get_tree().root
	var rid := window.get_viewport_rid()
	var screen := Vector2(window.size)
	var target := (screen * want).round()
	RenderingServer.viewport_set_size(rid, int(target.x), int(target.y))
	RenderingServer.viewport_set_global_canvas_transform(rid,
		Transform2D.IDENTITY.scaled(target / screen) * window.get_final_transform())
	RenderingServer.viewport_attach_to_screen(rid, Rect2(Vector2.ZERO, screen), DisplayServer.MAIN_WINDOW_ID)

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
