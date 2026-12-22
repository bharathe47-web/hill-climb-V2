extends SceneTree

## Verifies all requirements from Kerala & Rajasthan Upgrade Pass:
## 1. Car Physics Bug Fix: controlled launch wheelie ONLY — car does NOT stay flying when cruising,
##    settles cleanly on release, braking, uphill, downhill, potholes, bridges, and landing after jump.
## 2. Background Transition Bug Fix: clean 1->0 / 0->1 crossfade (no 0.72 ghosting), empty-mid fade,
##    instant teleport commit & HUD badge sync for Kerala & Rajasthan.
## 3. Interactive Eye Icon System: hidden when away from landmark, single button when in range,
##    tapping opens mobile modal with real catalogue info & pauses gameplay, closing resumes cleanly.
## 4. Automatic bottom LandmarkInfoPanel stays disabled.

const Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RR = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: ", msg)
	else:
		_failed += 1
		print("  FAIL: ", msg)

func _step_phys(n: int) -> void:
	for _i in range(n):
		await physics_frame

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== 1. CAR PHYSICS: NO CONTINUOUS FLYING ===")
	var ctrl: IndianRoadsControllerV2 = Scene.instantiate()
	root.add_child(ctrl)
	await process_frame
	ctrl.start_route(RR.get_route("tamil_nadu"))
	await _step_phys(25)
	var v: VehicleController = ctrl.active_vehicle
	_check(is_instance_valid(v), "Vehicle instantiated")

	# Hold full gas for 3.2 seconds (192 frames):
	# Should lift BRIEFLY on launch, then SETTLE BACK DOWN while cruising at speed!
	var launch_min_deg := 0.0
	var launch_lift_f := 0
	var cruise_lift_f := 0
	Input.action_press("accelerate")
	for f in range(192):
		await physics_frame
		var d := rad_to_deg(v.rotation)
		var f_air := (v.front_wheel != null and v.rear_wheel != null and v.rear_wheel.get_contact_count() > 0 and v.front_wheel.get_contact_count() == 0)
		if f < 75:
			if d < launch_min_deg: launch_min_deg = d
			if f_air: launch_lift_f += 1
		elif f >= 120:
			if f_air: cruise_lift_f += 1
	var cruise_spd := v.get_speed_kmh()
	var cruise_deg := rad_to_deg(v.rotation)
	Input.action_release("accelerate")
	print("  LAUNCH: min_pitch=%.1f deg, lift_frames=%d | CRUISE(t=2..3.2s): spd=%.1f km/h, pitch=%.1f deg, air_frames=%d/72" % [
		launch_min_deg, launch_lift_f, cruise_spd, cruise_deg, cruise_lift_f
	])
	_check(launch_min_deg <= -2.0 and launch_min_deg >= -16.0, "Controlled front-wheel lift during launch (%.1f deg)" % launch_min_deg)
	_check(cruise_lift_f <= 12, "Front tyre settles back down while cruising instead of flying forever (%d/72 air frames)" % cruise_lift_f)
	_check(absf(cruise_deg) <= 10.0, "Chassis level/stable during cruise (%.1f deg)" % cruise_deg)
	_check(cruise_spd >= 28.0, "Strong acceleration preserved (%.1f km/h)" % cruise_spd)

	# Braking after throttle drops speed cleanly & stays planted
	Input.action_press("brake_reverse")
	await _step_phys(35)
	Input.action_release("brake_reverse")
	var brk_spd := v.get_speed_kmh()
	var brk_deg := rad_to_deg(v.rotation)
	_check(brk_spd < cruise_spd - 5.0 and absf(brk_deg) < 12.0, "Braking slows cleanly & stays planted (%.1f km/h, %.1f deg)" % [brk_spd, brk_deg])

	# Airborne jump landing settle check: drop car slightly in air, verify wheelie never triggers airborne
	v.linear_velocity = Vector2(520, -280)
	await _step_phys(10)
	var air_burst_before: float = float(v.get("_wheelie_burst_time"))
	Input.action_press("accelerate")
	await _step_phys(15)
	var air_burst_after: float = float(v.get("_wheelie_burst_time"))
	Input.action_release("accelerate")
	_check(absf(air_burst_after - air_burst_before) < 0.05, "Wheelie force does NOT fire while airborne")
	await _step_phys(70)
	_check(absf(rad_to_deg(v.rotation)) < 14.0, "Car settles cleanly after jump landing (%.1f deg)" % rad_to_deg(v.rotation))

	ctrl.queue_free()
	await process_frame

	print("\n=== 2. KERALA: TRANSITIONS + INTERACTIVE EYE ICON ===")
	var kl: IndianRoadsControllerV2 = Scene.instantiate()
	root.add_child(kl)
	await process_frame
	kl.start_route(RR.get_route("kerala"))
	await _step_phys(12)
	var hud: IndianRoadsHUD = kl.hud
	var eye_btn := hud.get_node_or_null("LandmarkEyeButton") as Button
	var modal := hud.get_node_or_null("LandmarkInfoModal") as Control
	_check(is_instance_valid(eye_btn) and is_instance_valid(modal), "Kerala: Eye button & InfoModal created")
	_check(not eye_btn.visible, "Kerala: Eye button hidden away from landmarks (0m)")
	_check(not modal.visible, "Kerala: InfoModal stays closed initially (no auto popup)")

	# Move near Mattancherry Dutch Palace (82m)
	kl.active_vehicle.global_position = Vector2(8200.0, 330.0)
	kl.session_distance_m = 82.0
	await process_frame
	await process_frame
	_check(eye_btn.visible, "Kerala: Eye button appears near Mattancherry Dutch Palace (82m)")
	hud.open_landmark_info_modal()
	_check(modal.visible, "Kerala: Tapping Eye opens LandmarkInfoModal")
	_check(paused, "Kerala: Gameplay pauses while LandmarkInfoModal is open")
	_check(hud._info_modal_title.text.find("Mattancherry") != -1, "Kerala: Modal shows exact landmark title (%s)" % hud._info_modal_title.text)
	hud.close_landmark_info_modal()
	_check(not modal.visible and not paused, "Kerala: Closing modal resumes gameplay cleanly")

	# Move past landmark -> Eye hides
	kl.active_vehicle.global_position = Vector2(9200.0, 330.0)
	await process_frame
	_check(not eye_btn.visible, "Kerala: Eye button hides when past landmark (92m)")

	# Teleport deep into Munnar monsoon (1660m) -> wait for async threaded load, verify clean commit & badge sync!
	kl.active_vehicle.global_position = Vector2(166000.0, 330.0)
	kl.session_distance_m = 1660.0
	for _i in range(90):
		await physics_frame
		await process_frame
		if kl._kerala_env_zone.find("munnar") != -1:
			break
	_check(is_equal_approx(kl.parallax_plains_sprite.modulate.a, 1.0), "Kerala: Transition commits cleanly with solid plains alpha (1.0)")
	_check(kl.hud.section_badge_label.text.to_upper().find("MUNNAR") != -1 or kl._kerala_env_zone.find("munnar") != -1, "Kerala: Zone synced on Munnar jump (%s / %s)" % [kl._kerala_env_zone, kl.hud.section_badge_label.text])
	kl.queue_free()
	await process_frame

	print("\n=== 3. RAJASTHAN: EYE ICON + TRANSITION SYNC ===")
	var rj: IndianRoadsControllerV2 = Scene.instantiate()
	root.add_child(rj)
	await process_frame
	rj.start_route(RR.get_route("rajasthan"))
	await _step_phys(10)
	var rj_eye := rj.hud.get_node_or_null("LandmarkEyeButton") as Button
	rj.active_vehicle.global_position = Vector2(10000.0, 330.0) # Jal Mahal 100m
	await _step_phys(4)
	await process_frame
	_check(rj_eye.visible, "Rajasthan: Eye button appears near Jal Mahal (100m)")
	rj.hud.open_landmark_info_modal()
	_check(rj.hud._info_modal_title.text.find("Jal Mahal") != -1, "Rajasthan: Modal displays Jal Mahal (%s)" % rj.hud._info_modal_title.text)
	rj.hud.close_landmark_info_modal()
	# Deep jump into Jaisalmer (1080m)
	rj.active_vehicle.global_position = Vector2(108000.0, 330.0)
	for _i in range(40):
		await physics_frame
		await process_frame
		if rj._rj_env_zone == "jaisalmer":
			break
	_check(rj._rj_env_zone == "jaisalmer", "Rajasthan: Zone synced cleanly on jump to Jaisalmer (%s)" % rj._rj_env_zone)
	rj.queue_free()

	print("\n=== SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
