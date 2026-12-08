extends SceneTree

## Regression test for the chunked road collision + chunked Goa drawing (perf fix #1/#2).
## For each scenic state: checks the collision chunks cover the whole road with no gaps, then
## drives the real vehicle across several chunk seams and asserts it never falls through or
## gets stuck on a seam.

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")

var _failures := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	RouteRegistry.dev_unlock_all_routes = true
	for st in ["goa", "kerala", "rajasthan", "telangana", "tamil_nadu"]:
		await _check_state(st)
	if _failures == 0:
		print("✓ ROAD CHUNK SEAM CHECKS PASSED FOR ALL 5 SCENIC STATES")
	else:
		printerr("✗ %d CHECK(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)

func _check_state(st: String) -> void:
	var mode = ModeScene.instantiate()
	mode.start_with_selection = false
	mode.default_state_id = st
	root.add_child(mode)
	for i in 10:
		await process_frame
	var terr: IndianRoadTerrainV2 = mode.active_terrain
	var veh = mode.active_vehicle

	# 1. Collision chunks: contiguous, share boundary points, top surface == road_points
	var sb := terr.collision_poly.get_parent()
	var chunks: Array[CollisionPolygon2D] = []
	for c in sb.get_children():
		if c is CollisionPolygon2D and String(c.name).begins_with("RoadCollisionChunk_"):
			chunks.append(c)
	_check(chunks.size() > 10, "%s: expected many collision chunks, got %d" % [st, chunks.size()])
	var surface := PackedVector2Array()
	for ci in chunks.size():
		var poly := chunks[ci].polygon
		var top := poly.slice(0, poly.size() - 2)
		if ci > 0:
			_check(top[0] == surface[surface.size() - 1], "%s: gap between collision chunks %d/%d" % [st, ci - 1, ci])
			top = top.slice(1)
		surface.append_array(top)
	_check(surface == terr.road_points, "%s: chunked collision surface must equal road_points exactly" % st)

	if st == "goa":
		_check(terr.has_meta("_goa_road_chunks"), "goa: spatial road chunks must be built")
		_check(terr.road_canvas.get_child_count() > 25, "goa: expected spatial road chunk nodes, got %d" % terr.road_canvas.get_child_count())

	# 2. Drive across seams (chunk seams at x = -1200 + 4000k)
	for seam_x in [18800.0, 42800.0, 70800.0]:
		terr = mode.active_terrain
		veh = mode.active_vehicle
		var start_x: float = seam_x - 900.0
		var pos := Vector2(start_x, terr.get_height_at(start_x) - 52.0)
		var slope_ang := atan2(terr.get_height_at(start_x + 40.0) - terr.get_height_at(start_x - 40.0), 80.0)
		if is_instance_valid(veh) and veh.has_method("reset_vehicle"):
			veh.reset_vehicle(pos)
			veh.rotation = slope_ang
			PhysicsServer2D.body_set_state(veh.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(slope_ang, pos))
		var vel_dir := Vector2(cos(slope_ang), sin(slope_ang)) * 520.0
		for rb in [veh, veh.rear_wheel, veh.front_wheel]:
			if is_instance_valid(rb):
				rb.linear_velocity = vel_dir
				PhysicsServer2D.body_set_state(rb.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, vel_dir)
		await physics_frame
		Input.action_press("accelerate")
		for i in 240:
			Input.action_release("tilt_left")
			Input.action_release("tilt_right")
			if not is_instance_valid(veh) or not veh.is_active:
				break
			if not veh.is_grounded and absf(veh.rotation) > 0.18:
				if veh.rotation > 0.0:
					Input.action_press("tilt_left")
				else:
					Input.action_press("tilt_right")
			await physics_frame
			if not is_instance_valid(veh) or veh.global_position.x >= seam_x + 320.0:
				break
		Input.action_release("tilt_left")
		Input.action_release("tilt_right")
		Input.action_release("accelerate")
		terr = mode.active_terrain
		var p: Vector2 = veh.global_position if is_instance_valid(veh) else Vector2.ZERO
		var ground: float = terr.get_height_at(p.x) if is_instance_valid(terr) else 382.0
		_check(is_instance_valid(veh) and p.y < ground + 30.0, "%s: vehicle fell through the road near seam %d (y=%.1f ground=%.1f)" % [st, int(seam_x), p.y, ground])
		_check(is_instance_valid(veh) and p.x > seam_x + 200.0, "%s: vehicle got stuck before seam %d (x=%.1f)" % [st, int(seam_x), p.x])
	print("  ✓ %s: %d collision chunks, seams driven cleanly" % [st, chunks.size()])
	mode.queue_free()
	await process_frame
