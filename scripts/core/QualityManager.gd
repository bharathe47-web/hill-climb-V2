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
## Phones with 3 GB of RAM or less start on LOW.
const AUTO_LOW_RAM_BYTES := 3 * 1024 * 1024 * 1024
const AUTO_DROP_AVG_MS := 20.0
const AUTO_DROP_DURATION_SEC := 10.0
## Only when the RAM size is unknown: judge the menu by its typical frame time, after it has settled.
const MENU_CHECK_SETTLE_SEC := 1.0
const MENU_CHECK_SEC := 3.0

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
var _total_ram: int = 0
var _menu_check_pending: bool = false
var _menu_open: bool = false
var _menu_check_sec: float = 0.0
var _menu_frame_ms: Array[float] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mode = SaveManager.get_quality_mode()
	_total_ram = _read_total_ram()
	_menu_check_pending = _total_ram <= 0
	_recompute_tier(true)
	print("[QualityManager] RAM %d MB, mode %d, starts on %s" % [_total_ram / 1048576, mode, "LOW" if _effective_low else "HIGH"])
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
	_menu_open = not active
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
	return _total_ram > 0 and _total_ram <= AUTO_LOW_RAM_BYTES

## Total RAM in bytes, or 0 if unknown. Godot does not report it on Android, so ask the kernel.
func _read_total_ram() -> int:
	var physical := int(OS.get_memory_info().get("physical", 0))
	if physical > 0:
		return physical
	if OS.get_name() != "Android":
		return 0
	# First line: "MemTotal:        1864104 kB". Godot's FileAccess may refuse files outside the
	# app's storage on Android, so read it through Java.
	var line := ""
	var java_file: Object = JavaClassWrapper.wrap("java.io.RandomAccessFile")
	if java_file != null:
		var reader: Object = java_file.RandomAccessFile("/proc/meminfo", "r")
		if reader != null:
			line = str(reader.readLine())
			reader.close()
	if not line.begins_with("MemTotal:"):
		var output: Array = []
		OS.execute("cat", ["/proc/meminfo"], output)
		line = str(output[0]) if not output.is_empty() else ""
	return line.get_slice("\n", 0).to_int() * 1024 if line.begins_with("MemTotal:") else 0

func _check_menu_speed(frame_ms: float) -> void:
	_menu_check_sec += frame_ms * 0.001
	if _menu_check_sec < MENU_CHECK_SETTLE_SEC:
		return
	_menu_frame_ms.append(frame_ms)
	if _menu_check_sec < MENU_CHECK_SETTLE_SEC + MENU_CHECK_SEC:
		return
	_menu_check_pending = false
	_menu_frame_ms.sort()
	var typical_ms := _menu_frame_ms[_menu_frame_ms.size() / 2]
	_menu_frame_ms.clear()
	if typical_ms > AUTO_DROP_AVG_MS:
		_auto_locked_low = true
		_recompute_tier(true)
		print("[QualityManager] Menu is slow (%.1f ms per frame): switched to LOW" % typical_ms)

func _process(delta: float) -> void:
	var now_us := Time.get_ticks_usec()
	var frame_ms := float(now_us - _last_tick_us) * 0.001
	_last_tick_us = now_us
	if mode != QualityMode.AUTO or _effective_low or get_tree().paused:
		return
	# Ignore extreme outlier spikes (> 500 ms, e.g. OS suspend / scene load).
	if frame_ms <= 0.0 or frame_ms > 500.0:
		return
	if not _in_gameplay:
		if _menu_check_pending and _menu_open:
			_check_menu_speed(frame_ms)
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
