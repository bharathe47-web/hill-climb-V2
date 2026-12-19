extends SceneTree

## Automated tests for VehicleDriverMotion and layered VehicleDriverRig:
## - Verifies zero extra physics bodies/shapes inside DriverRig
## - Verifies unique get_visual_parts() (Character torso + HeadSprite, excluding Glass)
## - Verifies idle stability, accel backward lag, brake forward pitch, bump bounce
## - Verifies flip/airborne stability & boundedness (no upside-down counter-rotation)
## - Verifies hard_landed severity recoil and damped settle
## - Verifies reset_vehicle / recover_vehicle / freeze / showcase zero-motion invariants
## - Verifies Hell lava melt shader application and clean restore across all driver layers
## Run: godot --headless --path . --script tests/test_driver_secondary_motion.gd

const VehicleRegistry = preload("res://scripts/vehicle/VehicleRegistry.gd")
const HomeVehicleShowcaseScript = preload("res://scripts/ui/home/HomeVehicleShowcase.gd")

var failures: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _has_physics_nodes(node: Node) -> bool:
	if node is PhysicsBody2D or node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D or node is Joint2D or node is RayCast2D:
		return true
	for c in node.get_children():
		if _has_physics_nodes(c):
			return true
	return false

func _build_flat_world() -> Node2D:
	var w := Node2D.new()
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(60000, 200)
	shape.shape = rect
	ground.add_child(shape)
	ground.position = Vector2(20000, 320)
	w.add_child(ground)
	return w

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== 1. Structural & Physics-Safety Sweep Across All Registered Vehicles ===")
	for id in VehicleRegistry.get_vehicle_ids():
		var v: VehicleController = VehicleRegistry.instantiate_vehicle(id)
		var body := v.get_node_or_null("BodySprite")
		var rig := body.get_node_or_null(VehicleDriverRig.RIG_NAME) if body else null
		var motion := VehicleDriverRig.get_motion(v)
		var parts := VehicleDriverRig.get_visual_parts(v)
		_check(rig != null and motion != null, "%s: has DriverRig + VehicleDriverMotion" % id)
		_check(not _has_physics_nodes(rig), "%s: DriverRig has zero physics/collision/joint nodes" % id)
		_check(parts.size() == 2 and parts[0] != parts[1], "%s: get_visual_parts() returns 2 unique Sprite2Ds" % id)
		if parts.size() == 2:
			_check(String(parts[0].name) == "Character" and String(parts[1].name) == "HeadSprite", "%s: parts are Character + HeadSprite (no Glass)" % id)
		v.free()

	print("\n=== 2. Idle Stability, Acceleration Lag, Braking Pitch, Reset ===")
	var world := _build_flat_world()
	root.add_child(world)
	var veh: VehicleController = VehicleRegistry.instantiate_vehicle("blue_flame_truck")
	veh.position = Vector2(0, 185)
	world.add_child(veh)
	veh.set_active(true)
	var motion := VehicleDriverRig.get_motion(veh)

	# Settle onto ground cleanly
	for _i in 45:
		await physics_frame
	var idle_peak: float = 0.0
	for _i in 30:
		await physics_frame
		idle_peak = maxf(idle_peak, absf(float(motion.get_motion_state()["head_deg"])))
	_check(idle_peak < 1.2, "Idle driver stays calm (peak=%.3f deg)" % idle_peak)

	# Accelerate -> negative head_deg (backward lag)
	Input.action_press("accelerate")
	var min_accel_head := 0.0
	for _i in 35:
		await physics_frame
		min_accel_head = minf(min_accel_head, float(motion.get_motion_state()["head_deg"]))
	Input.action_release("accelerate")
	_check(min_accel_head < -1.5, "Acceleration creates backward head lag (min=%.2f deg)" % min_accel_head)

	# Brake -> positive head_deg (forward pitch)
	Input.action_press("brake_reverse")
	var max_brake_head := -999.0
	for _i in 24:
		await physics_frame
		max_brake_head = maxf(max_brake_head, float(motion.get_motion_state()["head_deg"]))
	Input.action_release("brake_reverse")
	_check(max_brake_head > 1.2, "Braking creates forward head pitch (max=%.2f deg)" % max_brake_head)

	# Reset returns immediately to neutral with zero residual velocities
	veh.reset_vehicle(Vector2(100, 185))
	var st_reset := motion.get_motion_state()
	_check(
		absf(float(st_reset["head_deg"])) < 0.001 and absf(float(st_reset["head_vel"])) < 0.001 and absf(float(st_reset["bounce_y"])) < 0.001,
		"reset_vehicle() clears all spring offsets and velocities to zero"
	)

	print("\n=== 3. Hard Landing Recoil, Settling & Flip Bounds ===")
	# Airborne spin (flip) + hard impact landing
	veh.recover_vehicle(Vector2(300, -120))
	await physics_frame
	for b in [veh, veh.rear_wheel, veh.front_wheel]:
		b.linear_velocity = Vector2(300, -250)
	veh.angular_velocity = 7.0
	var max_flip_head: float = 0.0
	var landed := false
	for _i in 150:
		await physics_frame
		var st := motion.get_motion_state()
		_check_finite_state(st)
		max_flip_head = maxf(max_flip_head, absf(float(st["head_deg"])))
		if veh.is_grounded and not landed:
			landed = true
			break
	_check(max_flip_head <= 16.5 and max_flip_head > 1.5, "Airborne spin/flip head lag bounded (peak=%.2f deg)" % max_flip_head)

	# Explicit hard landing severity recoil + damped settle
	veh.recover_vehicle(Vector2(600, 175))
	for _i in 25:
		await physics_frame
	veh.hard_landed.emit(0.9)
	var peak_land_bounce: float = 0.0
	var peak_land_head: float = 0.0
	for _i in 20:
		await physics_frame
		var st := motion.get_motion_state()
		peak_land_bounce = maxf(peak_land_bounce, absf(float(st["bounce_y"])))
		peak_land_head = maxf(peak_land_head, absf(float(st["head_deg"])))
	for _i in 65:
		await physics_frame
	var settled_st := motion.get_motion_state()
	_check(peak_land_bounce > 0.8 and peak_land_head > 2.5, "Hard landing drives compression (%.2f) and head nod (%.2f deg)" % [peak_land_bounce, peak_land_head])
	_check(absf(float(settled_st["head_deg"])) < 1.0 and absf(float(settled_st["bounce_y"])) < 0.6, "Landing recoil damps smoothly back to rest (head=%.2f, y=%.2f)" % [settled_st["head_deg"], settled_st["bounce_y"]])

	print("\n=== 4. Windowed Car Clipping, Motorcycle Profile & Lava Melt ===")
	var swat: VehicleController = VehicleRegistry.instantiate_vehicle("swat_van")
	swat.position = Vector2(1200, 185)
	world.add_child(swat)
	swat.set_active(true)
	var swat_rig := swat.get_node("BodySprite").get_node(VehicleDriverRig.RIG_NAME)
	_check(swat_rig is Polygon2D and swat_rig.clip_children == CanvasItem.CLIP_CHILDREN_ONLY, "Windowed car keeps Polygon2D window mask")
	swat.freeze_for_lava_melt(1.0, 260.0)
	for _i in 10:
		await process_frame
	var swat_parts := VehicleDriverRig.get_visual_parts(swat)
	var all_melted := swat_parts.size() == 2 and swat_parts[0].material is ShaderMaterial and swat_parts[1].material is ShaderMaterial
	_check(all_melted, "Hell lava melt shader applied to BOTH torso Character and HeadSprite")
	swat.clear_lava_melt_vfx(true)
	var all_restored := swat_parts[0].material == null and swat_parts[1].material == null
	_check(all_restored, "clear_lava_melt_vfx() cleanly restores both driver sprite materials")

	print("\n=== 5. Stationary Showcase Has Zero Gameplay Reactions ===")
	var showcase := HomeVehicleShowcaseScript.new()
	root.add_child(showcase)
	showcase.show_vehicle("racing_superbike")
	for _i in 30:
		await physics_frame
	var sc_motion := showcase.find_child("DriverMotionRoot", true, false)
	_check(sc_motion != null, "Showcase has DriverMotionRoot")
	if sc_motion != null:
		var sst: Dictionary = sc_motion.get_motion_state()
		_check(absf(float(sst["head_deg"])) < 0.001 and not bool(sst["active"]), "Showcase secondary motion stays inactive & neutral")

	world.queue_free()
	showcase.queue_free()
	await process_frame
	print("\nDriver secondary motion suite: %s (%d failure(s))" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)

func _check_finite_state(st: Dictionary) -> void:
	for k in ["head_deg", "head_vel", "torso_deg", "torso_vel", "bounce_y", "bounce_vel"]:
		var val: float = float(st[k])
		if is_nan(val) or is_inf(val):
			failures += 1
			push_error("Non-finite motion value in key: " + k)
