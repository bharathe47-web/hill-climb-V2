extends SceneTree

## Camera smoothness check for Indian Roads (#5). Run WINDOWED (not --headless):
##   godot --path . --script tests/test_camera_smoothness.gd
## Drives the real vehicle while injecting random frame-time spikes (like frame drops on a
## 60Hz screen) and measures how evenly the world scrolls on screen each rendered frame.
## "jitter" = stddev of per-frame screen scroll speed / mean speed (lower = smoother).
## With physics interpolation the jitter must be far lower than with the plain 60Hz camera.

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")

var _rng := RandomNumberGenerator.new()

## Samples the camera at the very END of each frame's process pass (after the Camera2D has
## applied this frame's interpolated transform), paired with this frame's engine delta.
class Recorder:
	extends Node
	var vp: Viewport
	var veh: Node2D
	var layer: ParallaxBackground
	var layer_speeds: Array[float] = []
	var _prev_layer := INF
	var rng: RandomNumberGenerator
	var speeds: Array[float] = []
	var _prev := Vector2.INF

	func _ready() -> void:
		process_priority = 100000

	func _process(delta: float) -> void:
		# Uneven frame pacing: mostly ~60fps with random spikes, like real frame drops
		var spike := 0
		if rng.randf() < 0.25:
			spike = rng.randi_range(4000, 14000)
		OS.delay_usec(8000 + spike)
		var xf := vp.get_canvas_transform()
		var center: Vector2 = xf.affine_inverse() * (vp.get_visible_rect().size * 0.5)
		if _prev != Vector2.INF and delta > 0.0:
			speeds.append((center.x - _prev.x) / delta)
		var lx: float = layer.scroll_offset.x
		if _prev_layer != INF and delta > 0.0:
			layer_speeds.append((lx - _prev_layer) / delta)
		_prev = center
		_prev_layer = lx

var _failures := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: test_camera_smoothness needs a window (renders frames)")
		quit()
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RouteRegistry.dev_unlock_all_routes = true
	# The mode must enable interpolation while running and restore the previous setting on exit
	physics_interpolation = false
	var probe = ModeScene.instantiate()
	probe.start_with_selection = false
	probe.default_state_id = "goa"
	root.add_child(probe)
	_check(physics_interpolation, "Indian Roads must enable physics interpolation while active")
	probe.queue_free()
	await process_frame
	await process_frame
	_check(not physics_interpolation, "Leaving Indian Roads must restore physics interpolation to its previous value")
	print("  ✓ interpolation enabled in Indian Roads and restored on exit")
	var results := {}
	for st in ["goa", "tamil_nadu"]:
		for interp in [false, true]:
			var r: Dictionary = await _measure(st, interp)
			results["%s_%s" % [st, "interp" if interp else "plain"]] = r
			print("%-11s %-7s road_jitter=%.3f  parallax_jitter=%.3f  avg_speed=%.0fpx/s frames=%d" % [
				st, "INTERP" if interp else "PLAIN", r.jitter, r.parallax_jitter, r.speed, r.frames])
	for st in ["goa", "tamil_nadu"]:
		var a: Dictionary = results[st + "_plain"]
		var b: Dictionary = results[st + "_interp"]
		_check(b.jitter < a.jitter * 0.6, "%s: interpolation should cut road scroll jitter (plain %.3f, interp %.3f)" % [st, a.jitter, b.jitter])
		_check(b.parallax_jitter < a.parallax_jitter * 0.6, "%s: parallax background must be smoothed too (plain %.3f, interp %.3f)" % [st, a.parallax_jitter, b.parallax_jitter])
	if _failures == 0:
		print("✓ CAMERA SMOOTHNESS CHECK PASSED")
	else:
		printerr("✗ %d CHECK(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)

func _measure(st: String, interp: bool) -> Dictionary:
	_rng.seed = 1234
	var mode = ModeScene.instantiate()
	mode.start_with_selection = false
	mode.default_state_id = st
	# Force the comparison case BEFORE the mode enters the tree (nodes pick the setting up on
	# entering). The mode itself turns interpolation on in _enter_tree, so override after too.
	physics_interpolation = interp
	root.add_child(mode)
	physics_interpolation = interp
	for i in 30:
		await process_frame
	var veh = mode.active_vehicle
	var vp := root.get_viewport()
	# Get rolling first
	Input.action_press("accelerate")
	for i in 120:
		await process_frame
	var rec := Recorder.new()
	rec.vp = vp
	rec.veh = veh
	rec.layer = mode.parallax_bg
	rec.rng = _rng
	root.add_child(rec)
	while rec.speeds.size() < 360:
		await process_frame
	var speeds: Array[float] = rec.speeds
	var layer_speeds: Array[float] = rec.layer_speeds
	var frames := speeds.size()
	rec.queue_free()
	Input.action_release("accelerate")
	mode.queue_free()
	await process_frame
	await process_frame
	return {"jitter": _cv(speeds), "parallax_jitter": _cv(layer_speeds), "speed": _mean(speeds), "frames": frames}

func _mean(a: Array[float]) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(1.0, float(a.size()))

## Frame-to-frame judder: spread of each frame's speed around a 15-frame rolling average,
## relative to mean speed. Real (slow) speed changes - slowing on a hill, a bump - don't count.
func _cv(a: Array[float]) -> float:
	var m := _mean(a)
	var s := 0.0
	var n := 0
	var half := 7
	for i in range(half, a.size() - half):
		var local := 0.0
		for j in range(i - half, i + half + 1):
			local += a[j]
		local /= float(half * 2 + 1)
		s += (a[i] - local) * (a[i] - local)
		n += 1
	return sqrt(s / maxf(1.0, float(n))) / maxf(1.0, absf(m))
