class_name CarDestructionLoadingScreen
extends CanvasLayer

## Loading screen built from car_destruction_loading_wildroute.mp4.
##
## In the video 0-8 s is exactly 0-100 %, so the timeline is driven by real threaded loading
## progress instead of a clock: car position, impacts, damage, bar fill and percentage all follow it.
## While a load stalls, an impact already in motion plays out and the car then keeps driving in place.
##
## Usage: begin(paths) -> resources_ready(scenes) -> owner builds the scene -> complete() -> frees itself.

signal progress_changed(percent: int)
signal resources_ready(scenes: Dictionary)
signal loading_failed(scene_path: String)
signal finished

const Frames = preload("res://scripts/loading/CarDestructionFrames.gd")

const STAGE_SIZE := Vector2(1280.0, 720.0)
const FULL_FRAME := 480.0 ## Video frame at which the video shows 100 %.
const VIDEO_FPS := 60.0
## Stretches of plain driving, in video frames. The gaps are the barrel, tyre and metal sheet impacts.
const CALM_WINDOWS: Array[Vector2] = [Vector2(0, 96), Vector2(172, 216), Vector2(292, 350), Vector2(426, 478)]
const READY_CAP := 0.99 ## 100 % is reserved for complete().

const BAR_POS := Vector2(278.0, 566.0)
const BAR_SIZE := Vector2(724.0, 130.0)
const BAR_FULL_OFFSET := Vector2(0.0, 134.0) ## Full bar inside the bar texture; the empty one is at 0,0.
const FILL_TOP := 590.0
const FILL_BOTTOM := 660.0
const FILL_LEFT := 330.0
const FILL_EDGE_START := 344.3 ## Fill edge at 0 %, measured at y = 620.
const FILL_EDGE_TRAVEL := 487.5
const FILL_EDGE_SLANT := -0.225
const NUMBER_POS := Vector2(850.0, 596.0)
const NUMBER_SIZE := Vector2(124.0, 60.0)
const NUMBER_COLUMNS := 8
const BANNER_POS := Vector2(299.0, 16.0)
const BANNER_SIZE := Vector2(682.0, 325.0)
const BANNER_ENTRANCE_SEC := 0.45

@export var atlases: Array[Texture2D] = []
@export var banner_texture: Texture2D
@export var bar_texture: Texture2D
@export var number_texture: Texture2D
## Fastest the bar may run from 0 to 100 %, so the three impacts stay readable on fast devices.
@export var min_sweep_sec: float = 4.0
## How long the finished 100 % state stays visible.
@export var complete_hold_sec: float = 0.25

@onready var canvas: Control = $Canvas

var progress: float = 0.0 ## Displayed progress, 0-1. Never decreases and never exceeds real progress.
var real_progress: float = 0.0

var _paths := PackedStringArray()
var _scenes := {}
var _failed := false
var _handed_over := false
var _completed := false
var _hold := 0.0
var _timeline := 0.0 ## Position in video frames.
var _drive_clock := 0.0 ## Keeps wheels turning in video frames, even while _timeline waits.
var _banner_time := 0.0
var _last_percent := -1

func _ready() -> void:
	canvas.draw.connect(_draw_stage)
	_emit_percent()

func begin(paths: PackedStringArray) -> void:
	_paths = paths
	for path in _paths:
		var err := ERR_FILE_NOT_FOUND
		if ResourceLoader.exists(path):
			err = ResourceLoader.load_threaded_request(path, "PackedScene")
		if err != OK:
			_fail(path)
			return

## Call once the destination scene is in the tree. Shows 100 %, then removes the screen.
func complete() -> void:
	_completed = true
	progress = 1.0
	_timeline = FULL_FRAME
	_banner_time = BANNER_ENTRANCE_SEC
	_emit_percent()
	canvas.queue_redraw()

func displayed_percent() -> int:
	return int(floorf(progress * 100.0 + 0.0001))

func _process(delta: float) -> void:
	if _failed:
		return
	# A long frame (scene being built) must not make the animation jump.
	var dt := minf(delta, 0.05)
	_banner_time = minf(_banner_time + dt, BANNER_ENTRANCE_SEC)
	if _completed:
		_hold += dt
		_timeline = minf(FULL_FRAME + _hold * VIDEO_FPS, float((Frames.CAR_X.size() - 1) * Frames.FRAME_STEP))
		canvas.queue_redraw()
		if _hold >= complete_hold_sec:
			finished.emit()
			queue_free()
		return

	_poll()
	if _failed:
		return
	progress = maxf(progress, move_toward(progress, minf(real_progress, READY_CAP), dt / maxf(min_sweep_sec, 0.1)))
	_advance_timeline(dt)
	_emit_percent()
	canvas.queue_redraw()

	if not _handed_over and _scenes.size() == _paths.size() and progress >= READY_CAP:
		_handed_over = true
		resources_ready.emit(_scenes)

func _poll() -> void:
	if _paths.is_empty() or _scenes.size() == _paths.size():
		return
	var total := 0.0
	for path in _paths:
		if _scenes.has(path):
			total += 1.0
			continue
		var amount: Array = []
		match ResourceLoader.load_threaded_get_status(path, amount):
			ResourceLoader.THREAD_LOAD_LOADED:
				var scene := ResourceLoader.load_threaded_get(path) as PackedScene
				if scene == null:
					_fail(path)
					return
				_scenes[path] = scene
				total += 1.0
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				total += float(amount[0]) if not amount.is_empty() else 0.0
			_:
				_fail(path)
				return
	real_progress = maxf(real_progress, total / float(_paths.size()))

func _fail(path: String) -> void:
	_failed = true
	push_error("CarDestructionLoadingScreen: could not load '%s'" % path)
	# Deferred so the owner can connect its handlers before begin() reports a bad path.
	loading_failed.emit.call_deferred(path)

func _advance_timeline(dt: float) -> void:
	var before := _timeline
	_timeline = maxf(_timeline, progress * FULL_FRAME)
	# Never freeze a falling obstacle in mid-air: let the impact play out at video speed.
	if _calm_window(_timeline) < 0 and _timeline < CALM_WINDOWS[-1].y:
		_timeline = maxf(_timeline, before + dt * VIDEO_FPS)
	_drive_clock += maxf(_timeline - before, dt * VIDEO_FPS)

func _calm_window(at: float) -> int:
	for i in CALM_WINDOWS.size():
		if at >= CALM_WINDOWS[i].x and at <= CALM_WINDOWS[i].y:
			return i
	return -1

func _emit_percent() -> void:
	var percent := displayed_percent()
	if percent != _last_percent:
		_last_percent = percent
		progress_changed.emit(percent)

func _car_x(at: float) -> float:
	var f := clampf(at / Frames.FRAME_STEP, 0.0, float(Frames.CAR_X.size() - 1))
	var i := int(f)
	return lerpf(Frames.CAR_X[i], Frames.CAR_X[mini(i + 1, Frames.CAR_X.size() - 1)], f - i)

func _draw_stage() -> void:
	var area := canvas.size
	canvas.draw_set_transform(((area - STAGE_SIZE) * 0.5).round())

	# While driving, frames come from the running clock and are shifted to where the car belongs.
	var source := _timeline
	var window := _calm_window(_timeline)
	if window >= 0:
		var span := CALM_WINDOWS[window]
		source = span.x + fposmod(_drive_clock - span.x, span.y - span.x)
	var index := clampi(int(source / Frames.FRAME_STEP), 0, Frames.CAR_X.size() - 1)
	var shift := 0.0
	if window >= 0:
		shift = _car_x(_timeline) - Frames.CAR_X[index]
	for piece in range(Frames.FIRST_PIECE[index], Frames.FIRST_PIECE[index + 1]):
		var p := piece * 7
		var size := Vector2(Frames.PIECES[p + 3], Frames.PIECES[p + 4])
		canvas.draw_texture_rect_region(
			atlases[Frames.PIECES[p]],
			Rect2(Vector2(Frames.PIECES[p + 5] + shift, Frames.PIECES[p + 6]), size),
			Rect2(Vector2(Frames.PIECES[p + 1], Frames.PIECES[p + 2]), size))

	_draw_banner()
	_draw_bar()

func _draw_banner() -> void:
	if banner_texture == null:
		return
	var t := clampf(_banner_time / BANNER_ENTRANCE_SEC, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - t, 3.0)
	if ease <= 0.0:
		return
	var size := BANNER_SIZE * lerpf(0.94, 1.0, ease)
	var pos := BANNER_POS + (BANNER_SIZE - size) * 0.5
	canvas.draw_texture_rect(banner_texture, Rect2(pos, size), false, Color(1.0, 1.0, 1.0, ease))

func _draw_bar() -> void:
	canvas.draw_texture_rect_region(bar_texture, Rect2(BAR_POS, BAR_SIZE), Rect2(Vector2.ZERO, BAR_SIZE))
	if progress >= 1.0:
		canvas.draw_texture_rect_region(bar_texture, Rect2(BAR_POS, BAR_SIZE), Rect2(BAR_FULL_OFFSET, BAR_SIZE))
	elif progress > 0.0:
		var edge := FILL_EDGE_START + FILL_EDGE_TRAVEL * progress
		var points := PackedVector2Array([
			Vector2(FILL_LEFT, FILL_TOP),
			Vector2(edge + (FILL_TOP - 620.0) * FILL_EDGE_SLANT, FILL_TOP),
			Vector2(edge + (FILL_BOTTOM - 620.0) * FILL_EDGE_SLANT, FILL_BOTTOM),
			Vector2(FILL_LEFT, FILL_BOTTOM)])
		var uvs := PackedVector2Array()
		for point in points:
			uvs.append((point - BAR_POS + BAR_FULL_OFFSET) / bar_texture.get_size())
		canvas.draw_colored_polygon(points, Color.WHITE, uvs, bar_texture)
	var percent := displayed_percent()
	var cell := Vector2(percent % NUMBER_COLUMNS, floorf(float(percent) / NUMBER_COLUMNS))
	canvas.draw_texture_rect_region(number_texture, Rect2(NUMBER_POS, NUMBER_SIZE), Rect2(cell * NUMBER_SIZE, NUMBER_SIZE))
