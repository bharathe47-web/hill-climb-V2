extends CanvasLayer

## PerfOverlay: Lightweight debug performance HUD & 1 Hz logger.
## Active only in debug builds (or when FORCE_ENABLE_IN_RELEASE is toggled for a release benchmark).

const FORCE_ENABLE_IN_RELEASE := false
const LOG_INTERVAL_SEC := 1.0

var _label: Label = null
var _accum: float = 0.0
var _worst_frame_ms: float = 0.0
var _last_frame_us: int = 0
var _terrain_gen: Node = null
var _terrain_lookup_accum: float = 2.0

func _ready() -> void:
	if not OS.is_debug_build() and not FORCE_ENABLE_IN_RELEASE:
		set_process(false)
		visible = false
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.name = "PerfLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(8.0, 8.0)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(0.85, 1.0, 0.85, 0.92))
	_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.add_theme_constant_override("outline_size", 2)
	add_child(_label)
	_last_frame_us = Time.get_ticks_usec()

func _process(delta: float) -> void:
	var now_us := Time.get_ticks_usec()
	var frame_ms := float(now_us - _last_frame_us) * 0.001
	_last_frame_us = now_us
	if frame_ms > _worst_frame_ms:
		_worst_frame_ms = frame_ms

	_terrain_lookup_accum += delta
	if _terrain_lookup_accum >= 2.0:
		_terrain_lookup_accum = 0.0
		if not is_instance_valid(_terrain_gen):
			_terrain_gen = get_tree().root.find_child("TerrainGenerator", true, false)

	_accum += delta
	if _accum < LOG_INTERVAL_SEC:
		return
	_accum = 0.0

	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var proc_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var phys_obj := int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS))

	var seg_active := 0
	var seg_pool := 0
	if is_instance_valid(_terrain_gen):
		var act = _terrain_gen.get("active_segments")
		var pool = _terrain_gen.get("segment_pool")
		if act is Array:
			seg_active = act.size()
		if pool is Array:
			seg_pool = pool.size()

	var text := (
		"FPS %.0f | worst %.1f ms | proc %.1f ms | phys %.1f ms\n" % [fps, _worst_frame_ms, proc_ms, phys_ms]
		+ "draws %d | VRAM %.1f MB | RAM %.1f MB\n" % [draws, vram_mb, mem_mb]
		+ "nodes %d | phys2d %d | seg %d/%d" % [nodes, phys_obj, seg_active, seg_pool]
	)
	if is_instance_valid(_label):
		_label.text = text
	print("[PERF] ", text.replace("\n", " | "))
	_worst_frame_ms = 0.0
