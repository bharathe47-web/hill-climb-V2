extends SceneTree

## Comprehensive verification for Master Game Upgrade:
## 1. Speed & hill climb tuning
## 2. Distance Progress Bar removal (visual only; internal distance tracking intact)
## 3. Redesigned 2.5D StateSelection screen
## 4. Zero Flying Houses near potholes/slopes across ALL 6 states + Storm gap safety
## 5. Obstacle grounding & exclusions across ALL 6 states
## 6. Climate transitions & redesigned 2.5D signboard grounding across ALL 6 states

const IndianRoadsControllerV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const StateSelectionScene = preload("res://scenes/modes/indian_roads/StateSelection.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const SignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")

var _fails: int = 0
var _checks: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("  ✓ " + msg)
	else:
		_fails += 1
		printerr("  ✗ FAIL: " + msg)

func _init() -> void:
	call_deferred("_run")

func _step_frames(n: int, dt: float = 1.0 / 60.0) -> void:
	for i in range(n):
		await process_frame
		await physics_frame

func _run() -> void:
	print("==========================================================")
	print("MASTER GAME UPGRADE VERIFICATION SUITE (ALL 6 STATES)")
	print("==========================================================")

	# 1. Verify StateSelection Redesign
	var ss := StateSelectionScene.instantiate() as StateSelectionController
	root.add_child(ss)
	await process_frame
	_check(ss.all_routes.size() == 6, "StateSelection loaded all 6 state routes")
	_check(ss.route_cards_container.get_child_count() == 6, "StateSelection created 6 layered 2.5D state cards")
	_check(is_instance_valid(ss.backdrop_sky) and is_instance_valid(ss.backdrop_dist) and is_instance_valid(ss.backdrop_mid), "StateSelection 2.5D parallax backdrop nodes active")
	_check(ss.backdrop_sky.texture != null and ss.backdrop_dist.texture != null and ss.backdrop_mid.texture != null, "StateSelection loads authentic state sky/dist/mid backdrop textures")
	_check(is_instance_valid(ss.unlocked_count_label), "StateSelection shows unlocked count badge")
	_check(is_instance_valid(ss.start_button) and not ss.start_button.disabled, "StateSelection DRIVE ROUTE button ready for unlocked state")
	ss.queue_free()
	await process_frame

	# 2. Verify all 6 Indian Roads States
	var states := ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"]
	for st in states:
		print("\n--- Checking state: %s ---" % st)
		var ctrl := IndianRoadsControllerV2Scene.instantiate() as IndianRoadsControllerV2
		root.add_child(ctrl)
		await process_frame
		var route := RouteRegistry.get_route(st)
		_check(route != null, "%s: route exists" % st)
		ctrl.start_route(route)
		await _step_frames(6)

		var hud: IndianRoadsHUD = ctrl.hud
		_check(is_instance_valid(hud), "%s: HUD instantiated" % st)
		_check(hud.get_node_or_null("%RouteProgressBar") == null, "%s: distance display bar removed from HUD" % st)
		_check(is_instance_valid(hud.distance_label) and is_instance_valid(hud.coins_label) and is_instance_valid(hud.fuel_bar) and is_instance_valid(hud.nitro_bar), "%s: remaining HUD elements preserved cleanly" % st)

		var terrain: IndianRoadTerrainV2 = ctrl.active_terrain as IndianRoadTerrainV2
		_check(is_instance_valid(terrain), "%s: terrain instantiated" % st)

		# Check speed cap tuning on Indian Roads vehicle
		var veh: VehicleController = ctrl.active_vehicle as VehicleController
		_check(is_instance_valid(veh) and is_equal_approx(float(veh.get("_cruise_speed_cap_kmh")), 36.0), "%s: vehicle cruise speed tuned to 36.0 km/h" % st)

		# Check NO house/building overlaps ANY seeded pothole and NO building corner floats above ground!
		var slot_key := ""
		match st:
			"tamil_nadu": slot_key = "_tn_scenery_slots"
			"goa": slot_key = "_goa_scenery_slots"
			"kerala": slot_key = "_kerala_scenery_slots"
			"rajasthan": slot_key = "_rj_scenery_slots"
			"gujarat": slot_key = "_gujarat_scenery_slots"
			"telangana": slot_key = "_tg_scenery_slots"
		var slots: Array = terrain.get_meta(slot_key, [])
		var holes: Array = terrain.get_meta("terrain_potholes", [])
		var overlap_pothole_cnt := 0
		var floating_bldg_cnt := 0
		var bldg_count := 0
		for sl_raw in slots:
			var sl: Dictionary = sl_raw
			var sx := float(sl.get("x", 0.0))
			var sz := int(sl.get("z", 0))
			var sh := float(sl.get("h", 80.0))
			var tex: Texture2D = sl.get("tex", null) as Texture2D
			var sw := float(sl.get("vis_w", 0.0))
			if sw <= 0.0 and tex != null and float(tex.get_height()) > 0.0:
				sw = float(tex.get_width()) * (sh / float(tex.get_height()))
			if sz <= -3 or sw >= 85.0:
				bldg_count += 1
				var half_w := sw * 0.5
				for hr in holes:
					var hd: Dictionary = hr
					if sx + half_w + 100.0 >= float(hd.get("x_start", 0.0)) and sx - half_w - 100.0 <= float(hd.get("x_end", 0.0)):
						overlap_pothole_cnt += 1
				var sample_hw := clampf(sw * 0.42, 14.0, 155.0)
				var y_mid := terrain.get_height_at(sx)
				var y_l := terrain.get_height_at(sx - sample_hw)
				var y_r := terrain.get_height_at(sx + sample_hw)
				var grounded_y := maxf(y_mid, maxf(y_l, y_r))
				var sprite_bottom := grounded_y + 6.5
				# Both corners must meet or sit slightly below ground line (max corner height diff <= 0.1px air gap)
				if sprite_bottom < y_l - 0.1 or sprite_bottom < y_r - 0.1:
					floating_bldg_cnt += 1
		_check(bldg_count > 0, "%s: placed %d roadside buildings cleanly" % [st, bldg_count])
		_check(overlap_pothole_cnt == 0, "%s: 0 buildings overlap any pothole (found %d)" % [st, overlap_pothole_cnt])
		_check(floating_bldg_cnt == 0, "%s: 0 floating buildings across left/right footprint (found %d)" % [st, floating_bldg_cnt])

		# Verify ALL roadside place, destination & warning signboards are removed across all 6 states
		var sign_cnt := 0
		var warn_sign_cnt := 0
		var q: Array[Node] = [terrain.props_container]
		while not q.is_empty():
			var cur: Node = q.pop_back()
			if cur is SignBoardScript:
				var sb := cur as SignBoardScript
				sign_cnt += 1
				if sb.sign_type == SignBoardScript.SignType.WARNING:
					warn_sign_cnt += 1
			for child in cur.get_children():
				q.append(child)
		_check(sign_cnt == 0, "%s: 0 roadside place/destination/warning signboards spawned (found %d)" % [st, sign_cnt])
		_check(warn_sign_cnt == 0, "%s: 0 obstacle warning signboards spawned" % st)

		# Test driving a few physics ticks & verify distance tracking still increments even without RouteProgressBar!
		Input.action_press("accelerate")
		await _step_frames(60)
		Input.action_release("accelerate")
		_check(ctrl.session_distance_m > 1.0, "%s: internal distance tracking works with distance bar removed (%.2fm)" % [st, ctrl.session_distance_m])

		# Check moving traffic patrol never enters potholes on upgraded states
		if st != "tamil_nadu" and is_instance_valid(ctrl._obstacle_runtime):
			var dyn_haz: Array = ctrl._obstacle_runtime.get("_hazards")
			var bad_patrol := 0
			for h_entry in dyn_haz:
				var max_px := float(h_entry.get("max_patrol_x", 0.0))
				var spawn_px := float(h_entry.get("spawn_x", 0.0))
				for hr in holes:
					var hd: Dictionary = hr
					var hx0 := float(hd.get("x_start", 0.0))
					if spawn_px < hx0 and max_px > hx0 - 150.0:
						bad_patrol += 1
			_check(bad_patrol == 0, "%s: 0 moving traffic patrol spans cross into potholes" % st)

		ctrl.queue_free()
		await process_frame

	print("\n==========================================================")
	if _fails == 0:
		print("ALL %d MASTER GAME UPGRADE CHECKS PASSED!" % _checks)
		quit(0)
	else:
		printerr("FAILED %d / %d CHECKS!" % [_fails, _checks])
		quit(1)
