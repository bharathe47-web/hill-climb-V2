extends SceneTree

## Regression test for "backgrounds buried in the land" (all 6 Indian Roads states).
##   godot --path . --script tests/test_background_road_anchor.gd   (windowed)
## While really driving, every rendered frame it measures how much distant + midground solid art
## shows above the road line, and how much the art wobbles vertically relative to the land.
## Pass: art always clearly visible (never buried) and no frame-to-frame shake.

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")

const MIN_DIST_VISIBLE_PX := 120.0
const MIN_MID_VISIBLE_PX := 55.0
const MAX_WOBBLE_PX := 2.5

var _failures := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)

## Samples at the very end of each frame (after camera + parallax + layout updated)
class Recorder:
	extends Node
	var mode
	var dist_vis: Array[float] = []
	var mid_vis: Array[float] = []

	func _ready() -> void:
		process_priority = 100000

	func _process(_d: float) -> void:
		var cam: Camera2D = mode.follow_camera
		var terr = mode.active_terrain
		var cx: float = cam.get_screen_center_position().x
		var road_y: float = (cam.get_canvas_transform() * Vector2(cx, terr.get_height_at(cx))).y
		dist_vis.append(road_y - _art_top(mode.parallax_plains_sprite))
		var ml = mode.parallax_bg.get_node_or_null("MidgroundLayer")
		if ml:
			mid_vis.append(road_y - _art_top(ml.get_node_or_null("MidgroundSprite")))

	func _art_top(spr: Sprite2D) -> float:
		var info: Dictionary = mode._bg_art_info(spr.texture)
		var xf := spr.get_global_transform_with_canvas()
		return (xf * Vector2(0.0, spr.get_rect().position.y + float(info["solid_top"]))).y

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: needs a window")
		quit()
		return
	RouteRegistry.dev_unlock_all_routes = true
	for st in RouteRegistry.get_state_order():
		await _drive(st)
	if _failures == 0:
		print("✓ BACKGROUNDS VISIBLE ABOVE THE ROAD IN ALL 6 STATES (no burying, no shake)")
	else:
		printerr("✗ %d CHECK(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)

func _drive(st: String) -> void:
	var mode = ModeScene.instantiate()
	mode.start_with_selection = false
	mode.default_state_id = st
	root.add_child(mode)
	for i in 30:
		await process_frame
	var rec := Recorder.new()
	rec.mode = mode
	root.add_child(rec)
	Input.action_press("accelerate")
	for i in 420:
		await process_frame
	Input.action_release("accelerate")
	var d: Array[float] = rec.dist_vis.slice(30)
	var m: Array[float] = rec.mid_vis.slice(30)
	var wob_d := _wobble(d)
	var wob_m := _wobble(m)
	print("  %-11s drove to %4.0fm | distant art above road: min %4.0fpx avg %4.0fpx | midground: min %4.0fpx avg %4.0fpx | wobble %.2f / %.2f px" % [
		st, mode.session_distance_m, d.min(), _mean(d), m.min(), _mean(m), wob_d, wob_m])
	_check(d.min() >= MIN_DIST_VISIBLE_PX, "%s: distant art buried (min %.0fpx visible)" % [st, d.min()])
	_check(m.min() >= MIN_MID_VISIBLE_PX, "%s: midground art buried (min %.0fpx visible)" % [st, m.min()])
	_check(wob_d <= MAX_WOBBLE_PX and wob_m <= MAX_WOBBLE_PX, "%s: background shakes vertically (%.2f / %.2f px)" % [st, wob_d, wob_m])
	rec.queue_free()
	mode.queue_free()
	await process_frame
	await process_frame

func _mean(a: Array[float]) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(1.0, float(a.size()))

## High-frequency vertical shake: RMS of the second difference (ignores slow, smooth drift)
func _wobble(a: Array[float]) -> float:
	var s := 0.0
	var n := 0
	for i in range(2, a.size()):
		var dd := a[i] - 2.0 * a[i - 1] + a[i - 2]
		s += dd * dd
		n += 1
	return sqrt(s / maxf(1.0, float(n)))
