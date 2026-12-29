extends SceneTree

## Phone framing of the camera in all driving modes: closer on long screens, constant while driving, the vehicle
## stays in place, and everything gameplay reads from the camera is the same as on PC.
## godot --headless --path . -s tests/test_mobile_survival_camera.gd

const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const Cam = preload("res://scripts/core/FollowCamera.gd")
var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(cond: bool, msg: String) -> void:
	print("  ✓ " + msg) if cond else printerr("  ✗ FAIL: " + msg)
	_failures += 0 if cond else 1

func _path(i: int, t: RigidBody2D) -> void:
	t.global_position = Vector2(i * 6.0, 300.0 + sin(i * 0.03) * 220.0)
	t.linear_velocity = Vector2(360.0 + 300.0 * sin(i * 0.02), 400.0 * cos(i * 0.03))

## Drives one camera along a fixed path; returns positions, gameplay zooms, real zooms and screen places.
func _drive(phone: bool, flag: bool) -> Dictionary:
	MobileSupport.force_mobile_for_tests = phone
	var t := RigidBody2D.new()
	t.freeze = true
	root.add_child(t)
	_path(0, t)
	var c := Cam.new()
	c.target = t
	c.phone_framing = flag
	root.add_child(c)
	c.set_physics_process(false)
	var out := {"pos": [], "gz": [], "mult": [], "place": [], "zoom": [], "offset": []}
	var view := root.get_visible_rect().size
	for i in 900:
		_path(i, t)
		c._physics_process(1.0 / 60.0)
		out.pos.append(c.global_position)
		out.gz.append(c.get_gameplay_zoom())
		out.zoom.append(c.zoom.x)
		out.mult.append(c.zoom.x / c.get_gameplay_zoom())
		out.offset.append(c.offset)
		out.place.append(((t.global_position - c.global_position - c.offset) * c.zoom.x + view * 0.5) / view)
	c.free()
	t.free()
	return out

func _run() -> void:
	for spec: Array in [["16:9", 1280], ["20:9", 1600], ["21:9", 1680]]:
		root.size = Vector2i(spec[1], 720)
		await process_frame
		var pc := _drive(false, true)
		var off := _drive(true, false)
		var phone := _drive(true, true)
		_check(pc.zoom == off.zoom and pc.offset.max() == Vector2.ZERO and pc.offset.min() == Vector2.ZERO, "%s: PC, and cameras without the flag, get no framing" % spec[0])
		var worst := 0.0
		for i in 900:
			worst = maxf(worst, maxf((pc.pos[i] - phone.pos[i]).length(), absf(pc.gz[i] - phone.gz[i]) * 100.0))
		_check(worst < 0.01, "%s: gameplay sees the same camera as on PC (%.5f)" % [spec[0], worst])
		_check(phone.mult.min() >= 1.05 and phone.mult.max() - phone.mult.min() < 0.001, "%s: closer, and constant while driving (x%.3f)" % [spec[0], phone.mult.max()])
		var xs: Array = phone.place.map(func(p: Vector2): return p.x)
		var ys: Array = phone.place.map(func(p: Vector2): return p.y)
		_check(xs.min() > 0.15 and xs.max() < 0.6 and ys.min() > 0.1 and ys.max() < 0.9, "%s: vehicle stays in view (x %.2f-%.2f, y %.2f-%.2f)" % [spec[0], xs.min(), xs.max(), ys.min(), ys.max()])
	for path: String in ["res://scenes/game/Game.tscn", "res://scenes/modes/survival/Survival.tscn", "res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn"]:
		var scene: Node = (load(path) as PackedScene).instantiate()
		_check(scene.get_node("FollowCamera").phone_framing, "%s uses the phone framing" % path.get_file())
		scene.free()
	print("RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)
