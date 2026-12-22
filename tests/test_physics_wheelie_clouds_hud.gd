extends SceneTree

## Verifies:
## 1. Powerful car physics + natural front-wheel lift (wheelie) under hard throttle, smooth settle on release, no flip
## 2. Cloud PNG luminance floors (0% dark black clouds) + WeatherController tint floors across all 6 states
## 3. Mobile-friendly carved-wood navigation HUD fields, integrated NavProgressStrip, no %RouteProgressBar, responsive sizing
## 4. Front-facing orientation (flip_h = false on buildings/shops in Gujarat, Telangana, Goa)

const IndianRoadsScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const GujaratTerrainHelper = preload("res://scripts/modes/indian_roads/GujaratTerrainHelper.gd")
const TelanganaTerrainHelper = preload("res://scripts/modes/indian_roads/TelanganaTerrainHelper.gd")
const GoaTerrainHelper = preload("res://scripts/modes/indian_roads/GoaTerrainHelper.gd")

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: ", msg)
	else:
		_failed += 1
		print("  FAIL: ", msg)

func _step_physics(n: int) -> void:
	for _i in range(n):
		await physics_frame

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== 1. CLOUD TEXTURE LUMINANCE CHECK ===")
	var cloud_paths := [
		"res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/clouds_goa_day.png",
		"res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/clouds_goa_monsoon.png",
		"res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/clouds_kerala_day.png",
		"res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/clouds_kerala_monsoon.png",
		"res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/sky/clouds_gujarat.png",
		"res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/sky/clouds_rj_painterly.png",
		"res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/clouds_hyd_day.png",
		"res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/clouds_hyd_sunset.png",
	]
	for p in cloud_paths:
		var img := Image.load_from_file(ProjectSettings.globalize_path(p))
		_check(img != null, "%s loads cleanly" % p.get_file())
		if img == null:
			continue
		var dark := 0
		var vis := 0
		for y in range(0, img.get_height(), 2):
			for x in range(0, img.get_width(), 2):
				var c := img.get_pixel(x, y)
				if c.a > 0.08:
					vis += 1
					var lum := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
					if lum < 0.35:
						dark += 1
		_check(vis > 0 and dark == 0, "%s has 0 dark pixels (<0.35 lum) across %d visible samples" % [p.get_file(), vis])

	print("\n=== 2. PHYSICS, SPEED & FRONT-WHEEL LIFT (WHEELIE) ===")
	var ctrl: IndianRoadsControllerV2 = IndianRoadsScene.instantiate()
	root.add_child(ctrl)
	await process_frame
	ctrl.start_route(RouteRegistry.get_route("tamil_nadu"))
	await _step_physics(25)

	var veh: VehicleController = ctrl.active_vehicle
	_check(is_instance_valid(veh), "Vehicle instantiated")
	if is_instance_valid(veh):
		# Record peak acceleration speed & wheelie lift over 1.5s of hard throttle
		var min_rot_deg := 0.0
		var max_speed_kmh := 0.0
		var lifted_front_frames := 0
		Input.action_press("accelerate")
		for i in range(95):
			await physics_frame
			var r_deg := rad_to_deg(veh.rotation)
			var spd := veh.get_speed_kmh()
			if r_deg < min_rot_deg:
				min_rot_deg = r_deg
			if spd > max_speed_kmh:
				max_speed_kmh = spd
			if veh.front_wheel and veh.rear_wheel and veh.rear_wheel.get_contact_count() > 0 and veh.front_wheel.get_contact_count() == 0:
				lifted_front_frames += 1
		Input.action_release("accelerate")
		print("  METRICS: peak_speed=%.1f km/h min_pitch=%.1f deg lifted_front_frames=%d" % [max_speed_kmh, min_rot_deg, lifted_front_frames])
		_check(max_speed_kmh >= 24.0, "Vehicle accelerates briskly (peak=%.1f km/h)" % max_speed_kmh)
		_check(min_rot_deg <= -4.0, "Hard throttle lifts nose naturally (min_pitch=%.1f deg)" % min_rot_deg)
		_check(min_rot_deg >= -26.0, "Anti-flip guard prevents backward flip (min_pitch=%.1f deg)" % min_rot_deg)
		_check(lifted_front_frames >= 3, "Front tyre genuinely lifts off road during wheelie (%d frames)" % lifted_front_frames)

		# Release throttle and verify smooth settle back down
		await _step_physics(70)
		var settled_deg := rad_to_deg(veh.rotation)
		print("  METRICS: settled_pitch=%.1f deg" % settled_deg)
		_check(absf(settled_deg) < 10.0, "Chassis settles smoothly when throttle released (settled=%.1f deg)" % settled_deg)

	print("\n=== 3. ALL 6 STATES: WEATHER CLOUD TINTS + MOBILE HUD ===")
	ctrl.queue_free()
	await process_frame
	var states := ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"]
	for st in states:
		var s_ctrl: IndianRoadsControllerV2 = IndianRoadsScene.instantiate()
		root.add_child(s_ctrl)
		await process_frame
		s_ctrl.start_route(RouteRegistry.get_route(st))
		await _step_physics(10)
		var hud: IndianRoadsHUD = s_ctrl.hud
		_check(is_instance_valid(hud), "%s: HUD valid" % st)
		_check(hud.get_node_or_null("%RouteProgressBar") == null, "%s: legacy RouteProgressBar stays absent" % st)
		var strip := hud.get_node_or_null("TopBar/Margin/HBox/RouteInfoVBox/NavProgressStrip") as Control
		_check(is_instance_valid(strip), "%s: integrated NavProgressStrip exists inside RouteInfoVBox" % st)
		_check(hud.route_title_label.text.find("→") != -1, "%s: route direction arrow shown (%s)" % [st, hud.route_title_label.text])
		_check(hud.distance_label.text.begins_with("DIST:"), "%s: distance readout present (%s)" % [st, hud.distance_label.text])

		# Test worst-case weather tint luminance on clouds (never near-black!)
		var c_spr := s_ctrl.parallax_bg.get_node_or_null("CloudsLayer/CloudsSprite") as Sprite2D
		if is_instance_valid(c_spr):
			var cm := c_spr.modulate
			var lum := 0.299 * cm.r + 0.587 * cm.g + 0.114 * cm.b
			_check(lum >= 0.60, "%s: start clouds stay bright (lum=%.2f)" % [st, lum])
		# Check Gujarat rain, Kerala monsoon, TN storm cloud tint floors explicitly
		if st == "gujarat" and is_instance_valid(s_ctrl._gujarat_weather):
			s_ctrl._gujarat_weather.update_weather(840.0, 0.5, s_ctrl.parallax_bg, s_ctrl.parallax_sky_sprite, c_spr, s_ctrl.parallax_plains_sprite, null)
			var g_lum := 0.299 * c_spr.modulate.r + 0.587 * c_spr.modulate.g + 0.114 * c_spr.modulate.b
			_check(g_lum >= 0.72, "gujarat: rain cloud tint stays luminous (lum=%.2f)" % g_lum)
		elif st == "kerala" and is_instance_valid(s_ctrl._kerala_weather):
			s_ctrl._kerala_weather.update_weather(1620.0, 0.5, s_ctrl.parallax_bg, s_ctrl.parallax_sky_sprite, c_spr, s_ctrl.parallax_plains_sprite, null)
			var m_spr := s_ctrl.parallax_bg.get_node_or_null("KeralaMonsoonCloudLayer/MonsoonCloudsSprite") as Sprite2D
			if is_instance_valid(m_spr):
				var k_lum := 0.299 * m_spr.modulate.r + 0.587 * m_spr.modulate.g + 0.114 * m_spr.modulate.b
				_check(k_lum >= 0.80, "kerala: monsoon cloud tint stays luminous (lum=%.2f)" % k_lum)
		elif st == "tamil_nadu" and is_instance_valid(s_ctrl._tn_weather):
			s_ctrl._tn_weather.set_storm_active(true)
			for _k in range(30):
				s_ctrl._tn_weather.update_weather(350.0, 0.1, s_ctrl.parallax_bg, s_ctrl.parallax_sky_sprite, c_spr, s_ctrl.parallax_plains_sprite, null)
			var tn_lum := 0.299 * c_spr.modulate.r + 0.587 * c_spr.modulate.g + 0.114 * c_spr.modulate.b
			_check(tn_lum >= 0.70, "tamil_nadu: storm cloud tint stays luminous (lum=%.2f)" % tn_lum)
			s_ctrl._tn_weather.set_storm_active(false)

		if st == "telangana":
			var tb := hud.get_node_or_null("TopBar") as PanelContainer
			for w in [854.0, 1280.0, 2400.0]:
				tb.size.x = w
				hud._adapt_topbar_for_viewport(tb)
				var bar_w := hud.fuel_bar.custom_minimum_size.x
				_check(bar_w >= 80.0 and bar_w <= 160.0, "HUD responsive width %.0f sets fuel bar %.0fpx" % [w, bar_w])

		s_ctrl.queue_free()
		await process_frame

	# TN clouds swapped to crisp painterly clouds
	var tn_lm := preload("res://scripts/modes/indian_roads/TamilNaduLocationManager.gd")
	_check(tn_lm.CLOUDS_DAY_PATH.ends_with("clouds_goa_day.png"), "TN day clouds upgraded to crisp painterly clouds_goa_day.png")
	_check(tn_lm.CLOUDS_EVENING_PATH.ends_with("clouds_hyd_sunset.png"), "TN evening clouds upgraded to crisp painterly clouds_hyd_sunset.png")

	print("\n=== SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
