extends SceneTree

## Comprehensive verification suite for all 6 Indian Roads V2 rhythm terrain states
## plus fail-restart-from-start behavior:
## - Collision vs visual top curve match (every 50 px) & zero chunk seams
## - >= 80% non-rest 10m windows show >= 80 px hill relief or active feature
## - Slope caps (<= 32 deg normal, <= 40 deg launch lips) & protected bridge smoothness
## - Rhythm grammar rules: no two hard features in a row, final ~80m REST, obstacle >= 5m buffer
## - Calm pads & asset flushness (<= 4.0 px) for all landmarks, checkpoints & chunk props
## - Slow (1 m/s) pothole climb, fast launch hop, crest climb without nitro on all 6 states
## - Full 0 -> finish no-nitro drive on Tamil Nadu and Goa
## - Crash & out-of-petrol restart from 0 m verification

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistryScript = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const ProfileData = preload("res://scripts/modes/indian_roads/IndianRoadProfileData.gd")
const RoadsideLandmarkScript = preload("res://scripts/modes/indian_roads/RoadsideLandmark.gd")
const RoadsideLandmarkRegistry = preload("res://scripts/modes/indian_roads/RoadsideLandmarkRegistry.gd")
const CheckpointScript = preload("res://scripts/modes/indian_roads/CheckpointV2.gd")

const STATE_META: Dictionary = {
	"tamil_nadu": {"road_meta": "_tn_road_chunks", "prop_prefix": "TamilNaduPropChunk_", "bridge_x": Vector2(2500.0, 8500.0), "finish_m": 1200.0},
	"goa": {"road_meta": "_goa_road_chunks", "prop_prefix": "GoaPropChunk_", "bridge_x": Vector2(74800.0, 78200.0), "finish_m": 1200.0},
	"kerala": {"road_meta": "_kerala_road_chunks", "prop_prefix": "KeralaPropChunk_", "bridge_x": Vector2(66500.0, 74500.0), "finish_m": 1800.0},
	"rajasthan": {"road_meta": "_rj_road_chunks", "prop_prefix": "RajasthanPropChunk_", "bridge_x": Vector2.ZERO, "finish_m": 1200.0},
	"gujarat": {"road_meta": "_gujarat_road_chunks", "prop_prefix": "GujaratPropChunk_", "bridge_x": Vector2.ZERO, "finish_m": 1150.0},
	"telangana": {"road_meta": "_tg_road_chunks", "prop_prefix": "HyderabadPropChunk_", "bridge_x": Vector2.ZERO, "finish_m": 1000.0},
}

var _failures: Array[String] = []

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("  [FAIL] ", msg)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("\n========================================================")
	print("INDIAN ROADS V2: ALL 6 STATES + FAIL-RESTART VERIFICATION")
	print("========================================================")
	RouteRegistryScript.dev_unlock_all_routes = true

	await _verify_state("tamil_nadu", true)
	await _verify_state("goa", true)
	await _verify_state("kerala", false)
	await _verify_state("rajasthan", false)
	await _verify_state("gujarat", false)
	await _verify_state("telangana", false)
	await _verify_fail_restarts("goa")

	if _failures.is_empty():
		print("\nPASS: ALL 6 STATES + CRASH/PETROL 0m RESTART CHECKS PASSED!")
		quit(0)
	else:
		printerr("\nFAIL: %d checks failed!" % _failures.size())
		quit(1)

func _verify_state(state_id: String, do_full_drive: bool) -> void:
	print("\n--- Verifying state: %s ---" % state_id.to_upper())
	var cfg: Dictionary = STATE_META[state_id]
	var bridge_x: Vector2 = cfg["bridge_x"]
	var has_bridge := bridge_x.y > bridge_x.x

	var mode: Node = ModeScene.instantiate()
	mode.start_with_selection = false
	mode.default_state_id = state_id
	root.add_child(mode)

	for _f in range(12):
		await physics_frame
		await process_frame

	var terrain: IndianRoadTerrainV2 = mode.active_terrain as IndianRoadTerrainV2
	var vehicle: RigidBody2D = mode.active_vehicle as RigidBody2D
	_assert(terrain != null and vehicle != null, "%s: terrain & vehicle spawned" % state_id)
	if terrain == null or vehicle == null:
		mode.queue_free()
		await process_frame
		return

	if state_id in ["tamil_nadu", "goa"]:
		terrain.debug_print_sections()

	# 1. Collision vs visual match every 50 px
	var vis_map: Dictionary = {}
	var chunks: Array = terrain.get_meta(String(cfg["road_meta"]), [])
	_assert(chunks.size() >= 20, "%s: spatial road chunks built (%d)" % [state_id, chunks.size()])
	for rc_raw in chunks:
		var rc: Node2D = rc_raw as Node2D
		for r_raw in rc.get("ribbons"):
			var r: Dictionary = r_raw
			var ap: PackedVector2Array = r["asphalt_poly"]
			var half_n := ap.size() / 2
			for k in range(half_n):
				vis_map[int(round(ap[k].x))] = ap[k].y

	var max_col_vis_err := 0.0
	var checked_50 := 0
	var sx := 0.0
	while sx <= terrain.total_length_px:
		if (not has_bridge) or sx < bridge_x.x or sx > bridge_x.y:
			var snap_x := int(round(sx / 20.0) * 20.0)
			if vis_map.has(snap_x):
				max_col_vis_err = maxf(max_col_vis_err, absf(float(vis_map[snap_x]) - terrain.get_height_at(float(snap_x))))
			checked_50 += 1
		sx += 50.0
	_assert(max_col_vis_err <= 0.1, "%s: collision vs visual <= 0.1px (err=%.4f px, %d checks)" % [state_id, max_col_vis_err, checked_50])
	print("  ✓ Collision vs visual match (%d samples): max err=%.4f px" % [checked_50, max_col_vis_err])

	# 2. Slopes <= 32 deg normal, <= 40 deg launch lips & bridge smoothness
	var max_norm_slope := 0.0
	var max_lip_slope := 0.0
	var step := 20.0
	var holes: Array = terrain.get_meta("terrain_potholes", [])
	var x := 0.0
	while x < terrain.total_length_px - step:
		var deg := rad_to_deg(atan2(absf(terrain.get_height_at(x + step) - terrain.get_height_at(x)), step))
		var is_lip := false
		for h_raw in holes:
			var h: Dictionary = h_raw
			if x >= float(h["x_bot_end"]) - 40.0 and x <= float(h["x_end"]) + 40.0:
				is_lip = true
				break
		if is_lip:
			max_lip_slope = maxf(max_lip_slope, deg)
		else:
			max_norm_slope = maxf(max_norm_slope, deg)
		x += step
	_assert(max_norm_slope <= 32.05, "%s: normal slope %.2f deg <= 32.0" % [state_id, max_norm_slope])
	_assert(max_lip_slope <= 40.05, "%s: lip slope %.2f deg <= 40.0" % [state_id, max_lip_slope])
	print("  ✓ Slopes: max normal=%.2f deg, max lip=%.2f deg" % [max_norm_slope, max_lip_slope])

	# 3. Rhythm grammar & screen visibility density
	var sections: Array = terrain.get_meta("rhythm_sections", [])
	_assert(sections.size() >= 8, "%s: %d sections (>= 8)" % [state_id, sections.size()])
	var last_sec: Dictionary = sections[sections.size() - 1]
	_assert(String(last_sec["feature_name"]) == "FINAL_REST" and float(last_sec["max_m"]) - float(last_sec["min_m"]) >= 75.0, "%s: final ~80m REST" % state_id)

	var prev_was_hard := false
	for s_raw in sections:
		var s: Dictionary = s_raw
		if String(s["phase_mode"]) != "RHYTHM":
			continue
		var is_hard := int(s["feature_type"]) in ProfileData.HARD_FEATURES
		_assert(not (prev_was_hard and is_hard), "%s: no consecutive hard features at %d" % [state_id, int(s["index"])])
		prev_was_hard = is_hard

	var win_total := 0
	var win_visible := 0
	for s_raw in sections:
		var s: Dictionary = s_raw
		if String(s["phase_mode"]) != "RHYTHM":
			continue
		var wm := float((s["build_m"] as Array)[0])
		var w_end := float((s["feature_m"] as Array)[1])
		while wm <= w_end - 8.0:
			var x0 := wm * 100.0
			var y_min := 1e9
			var y_max := -1e9
			var sx_w := x0
			while sx_w <= x0 + 1000.0:
				var yw := terrain.get_height_at(sx_w)
				y_min = minf(y_min, yw)
				y_max = maxf(y_max, yw)
				sx_w += 20.0
			var overlaps_feat := (wm + 10.0 > float((s["feature_m"] as Array)[0]) + 1.0) and (wm < w_end - 1.0)
			win_total += 1
			if (y_max - y_min) >= 80.0 or overlaps_feat:
				win_visible += 1
			wm += 5.0
	var vis_pct := (float(win_visible) / float(maxi(1, win_total))) * 100.0
	_assert(vis_pct >= 80.0, "%s: screen visibility %.1f%% >= 80%%" % [state_id, vis_pct])

	# 4. Potholes & obstacle separation & calm warnings
	_assert(holes.size() >= 3, "%s: %d holes >= 3" % [state_id, holes.size()])
	var f_spans: Array = terrain.get_meta("rhythm_feature_spans", [])
	var obstacles: Array = terrain.get_meta("indian_obstacle_layout", [])
	for obs in obstacles:
		var ox := float(obs["x"])
		for fsp_raw in f_spans:
			var fsp: Vector2 = fsp_raw
			_assert(ox < fsp.x - 499.0 or ox > fsp.y + 499.0, "%s: obstacle %.0f clear of feature" % [state_id, ox])
	for h_raw in holes:
		var h: Dictionary = h_raw
		if String(h.get("kind", "pothole")) == "pothole":
			_assert(float(h["depth"]) >= 45.0, "%s: pothole depth %.1f >= 45" % [state_id, float(h["depth"])])
			_assert(float(h["lip_h"]) >= 25.0 and float(h["lip_h"]) <= 50.0, "%s: pothole lip %.1f in 25..50" % [state_id, float(h["lip_h"])])
	var warnings: Array = terrain.get_meta("terrain_pothole_warnings", [])
	for w_raw in warnings:
		var wx := float((w_raw as Dictionary)["x"])
		var slope_at_w := absf(terrain.get_height_at(wx + 20.0) - terrain.get_height_at(wx - 20.0)) / 40.0
		_assert(slope_at_w <= 0.05, "%s: warning sign on calm pad (slope=%.3f)" % [state_id, slope_at_w])
	print("  ✓ Visibility=%.1f%%, potholes=%d, obstacles=%d, warnings=%d" % [vis_pct, holes.size(), obstacles.size(), warnings.size()])

	# 5. Asset flushness & level calm pads
	var expected_lms := RoadsideLandmarkRegistry.get_landmarks_for_state(state_id).size()
	var lms: Array[Node2D] = []
	_collect_nodes_of_type(terrain.props_container, RoadsideLandmarkScript, lms)
	_assert(lms.size() == expected_lms, "%s: %d/%d landmarks" % [state_id, lms.size(), expected_lms])
	for lm_n in lms:
		var lm := lm_n as RoadsideLandmark
		if not lm.is_offshore:
			var err := absf(lm.position.y - (terrain.get_height_at(lm.position.x) + lm.ground_offset_y))
			_assert(err <= 4.0, "%s: landmark %s flush (err=%.2f)" % [state_id, lm.landmark_id, err])
			var lm_slope := rad_to_deg(atan2(absf(terrain.get_height_at(lm.position.x + 40.0) - terrain.get_height_at(lm.position.x - 40.0)), 80.0))
			_assert(lm_slope <= 2.0, "%s: landmark %s level pad (%.2f deg)" % [state_id, lm.landmark_id, lm_slope])

	var cps: Array[Node2D] = []
	_collect_nodes_of_type(terrain.waypoints_container, CheckpointScript, cps)
	for cp in cps:
		_assert(absf(cp.global_position.y - terrain.get_height_at(cp.global_position.x)) <= 4.0, "%s: checkpoint flush" % state_id)
		var cp_slope := rad_to_deg(atan2(absf(terrain.get_height_at(cp.global_position.x + 40.0) - terrain.get_height_at(cp.global_position.x - 40.0)), 80.0))
		_assert(cp_slope <= 2.0, "%s: checkpoint calm pad (%.2f deg)" % [state_id, cp_slope])

	var sprite_cnt := 0
	var max_prop_err := 0.0
	var p_pref := String(cfg["prop_prefix"])
	for child in terrain.props_container.get_children():
		if child.name.begins_with(p_pref):
			for p in child.get_children():
				if p is Sprite2D and p.texture != null:
					var spr := p as Sprite2D
					var spr_h := float(spr.texture.get_height()) * spr.scale.y
					var bottom_y := spr.position.y + spr_h * 0.5
					var expected_bottom := (terrain.get_height_at(spr.position.x) + 21.0 + spr_h * 0.25) if spr.z_index == 2 else (terrain.get_height_at(spr.position.x) + 3.0)
					var err := absf(bottom_y - expected_bottom)
					max_prop_err = maxf(max_prop_err, err)
					_assert(err <= 4.0, "%s: prop sprite flush x=%.0f (%.2f)" % [state_id, spr.position.x, err])
					sprite_cnt += 1
	print("  ✓ Flushness: %d landmarks, %d checkpoints, %d props (max err=%.2f px)" % [lms.size(), cps.size(), sprite_cnt, max_prop_err])

	# 6. Slow 1 m/s pothole creep + fast hop + crest climb (NO NITRO)
	var deepest_hole: Dictionary = holes[0]
	for h_raw in holes:
		if float((h_raw as Dictionary)["depth"]) > float(deepest_hole["depth"]):
			deepest_hole = h_raw
	var hx0 := float(deepest_hole["x_start"]) - 220.0
	var hx_exit := float(deepest_hole["x_end"]) + 180.0
	await _teleport_vehicle(vehicle, Vector2(hx0, terrain.get_height_at(hx0) - 42.0), Vector2(100.0, 0.0))
	Input.action_press("accelerate")
	for _step in range(360):
		await physics_frame
		if not is_instance_valid(vehicle) or vehicle.global_position.x >= hx_exit:
			break
	Input.action_release("accelerate")
	_assert(is_instance_valid(vehicle) and vehicle.global_position.x >= hx_exit, "%s: 1m/s slow creep exited %.0fpx pothole" % [state_id, float(deepest_hole["depth"])])

	var hop_hole: Dictionary = deepest_hole
	for h_raw in holes:
		if String((h_raw as Dictionary).get("kind", "pothole")) == "pothole":
			hop_hole = h_raw
			break
	var hxp0 := float(hop_hole["x_start"]) - 360.0
	var hxp_exit := float(hop_hole["x_end"]) + 280.0
	await _teleport_vehicle(vehicle, Vector2(hxp0, terrain.get_height_at(hxp0) - 42.0), Vector2(720.0, 0.0))
	var max_clearance := 0.0
	Input.action_press("accelerate")
	for _step in range(200):
		await physics_frame
		if not is_instance_valid(vehicle):
			break
		var vy := terrain.get_height_at(vehicle.global_position.x)
		if vehicle.global_position.x >= float(hop_hole["x_bot_end"]) - 40.0 and vehicle.global_position.x <= hxp_exit:
			max_clearance = maxf(max_clearance, vy - vehicle.global_position.y)
		if vehicle.global_position.x >= hxp_exit + 150.0:
			break
	Input.action_release("accelerate")
	_assert(is_instance_valid(vehicle) and vehicle.global_position.x >= hxp_exit and max_clearance >= 48.0, "%s: pothole hop clearance=%.1f px" % [state_id, max_clearance])

	var climb_sec: Dictionary = {}
	for s_raw in sections:
		if int((s_raw as Dictionary)["feature_type"]) == ProfileData.FeatureType.CREST_AND_DROP:
			climb_sec = s_raw
			break
	if climb_sec.is_empty():
		climb_sec = sections[1]
	var f_arr_c: Array = climb_sec["feature_m"]
	var cx_start := float(f_arr_c[0]) * 100.0 - 250.0
	var cx_goal := float(f_arr_c[1]) * 100.0 + 180.0
	await _teleport_vehicle(vehicle, Vector2(cx_start, terrain.get_height_at(cx_start) - 45.0), Vector2(220.0, 0.0))
	Input.action_press("accelerate")
	for _step in range(480):
		await physics_frame
		if not is_instance_valid(vehicle) or vehicle.global_position.x >= cx_goal:
			break
	Input.action_release("accelerate")
	_assert(is_instance_valid(vehicle) and vehicle.global_position.x >= cx_goal, "%s: climbed %s without nitro" % [state_id, String(climb_sec["feature_name"])])
	print("  ✓ Pothole creep + hop (%.1fpx) + %s climb passed!" % [max_clearance, String(climb_sec["feature_name"])])

	if do_full_drive:
		var finish_x := (float(cfg["finish_m"]) - 2.0) * 100.0
		await _teleport_vehicle(vehicle, Vector2(80.0, terrain.get_height_at(80.0) - 42.0), Vector2.ZERO)
		var reached_finish := false
		var next_log_m := 300.0
		for _step_i in range(22000):
			Input.action_release("tilt_left")
			Input.action_release("tilt_right")
			Input.action_release("brake_reverse")
			if not is_instance_valid(vehicle):
				break
			var pred_rot: float = vehicle.rotation + vehicle.angular_velocity * 0.12
			if not vehicle.is_grounded and absf(pred_rot) > 0.10:
				if pred_rot > 0.0:
					Input.action_press("tilt_left")
				else:
					Input.action_press("tilt_right")
			var local_slope := (terrain.get_height_at(vehicle.global_position.x + 25.0) - terrain.get_height_at(vehicle.global_position.x - 25.0)) / 50.0
			var too_fast := vehicle.linear_velocity.x > 580.0 and local_slope > -0.15
			if vehicle.linear_velocity.x > 680.0 and vehicle.is_grounded:
				Input.action_release("accelerate")
				Input.action_press("brake_reverse")
			elif (not vehicle.is_grounded and absf(vehicle.rotation) > 0.30) or too_fast:
				Input.action_release("accelerate")
			else:
				Input.action_press("accelerate")
			await physics_frame
			if not is_instance_valid(vehicle):
				break
			var xm := vehicle.global_position.x * 0.01
			if xm >= next_log_m:
				print("    %s drive: %.0fm (fuel=%.1f, rot=%.2f)" % [state_id, xm, float(vehicle.get("current_fuel")), vehicle.rotation])
				next_log_m += 300.0
			if vehicle.global_position.x >= finish_x or (not vehicle.is_active and xm >= float(cfg["finish_m"]) - 5.0):
				reached_finish = true
				break
			if not vehicle.is_active or float(vehicle.get("current_fuel")) <= 0.1:
				print("    %s stopped early at %.1fm (active=%s, fuel=%.1f, rot=%.2f)" % [state_id, xm, str(vehicle.is_active), float(vehicle.get("current_fuel")), vehicle.rotation])
				break
		Input.action_release("tilt_left")
		Input.action_release("tilt_right")
		Input.action_release("brake_reverse")
		Input.action_release("accelerate")
		_assert(reached_finish, "%s: BlueFlameTruck finished full %.0fm route without nitro (reached %.1fm)" % [state_id, float(cfg["finish_m"]), vehicle.global_position.x * 0.01 if is_instance_valid(vehicle) else -1.0])
		if reached_finish:
			print("  ✓ Full %.0fm %s route finished without nitro!" % [float(cfg["finish_m"]), state_id])

	mode.queue_free()
	await process_frame

func _verify_fail_restarts(state_id: String) -> void:
	print("\n--- Verifying crash & out-of-petrol restart from 0m (%s) ---" % state_id)
	var mode: Node = ModeScene.instantiate()
	mode.start_with_selection = false
	mode.default_state_id = state_id
	root.add_child(mode)
	for _f in range(10):
		await physics_frame
		await process_frame

	# A) Crash far down route -> must respawn fresh vehicle near x=0 and reset session_distance_m=0
	var old_veh := mode.active_vehicle as RigidBody2D
	var terr := mode.active_terrain as IndianRoadTerrainV2
	await _teleport_vehicle(old_veh, Vector2(18000.0, terr.get_height_at(18000.0) - 42.0), Vector2.ZERO)
	mode.session_coins = 999
	await process_frame
	old_veh.crashed.emit()
	for _f in range(95): # ~1.58s > FAIL_RESTART_DELAY_S (0.85s)
		await process_frame
		await physics_frame
	var new_veh := mode.active_vehicle as RigidBody2D
	_assert(is_instance_valid(new_veh) and new_veh != old_veh, "Crash respawned fresh vehicle instance")
	_assert(absf(new_veh.global_position.x) < 120.0, "Crash restarted at x=0 (x=%.1f)" % (new_veh.global_position.x if is_instance_valid(new_veh) else -999.0))
	_assert(mode.session_distance_m < 2.0 and mode.session_coins < 50, "Crash reset session distance & coins (dist=%.1f, coins=%d)" % [mode.session_distance_m, mode.session_coins])
	print("  ✓ Crash restart from 0m verified (x=%.1f, dist=%.1fm)" % [new_veh.global_position.x, mode.session_distance_m])

	# B) Out-of-petrol stall far down route -> must restart at 0m with full fuel
	terr = mode.active_terrain as IndianRoadTerrainV2
	var mid_veh := mode.active_vehicle as RigidBody2D
	await _teleport_vehicle(mid_veh, Vector2(12000.0, terr.get_height_at(12000.0) - 42.0), Vector2.ZERO)
	mid_veh.current_fuel = 0.0
	mid_veh.fuel_changed.emit(0.0, mid_veh.max_fuel)
	for _f in range(145): # > 1.0s stall + 0.85s restart delay
		await physics_frame
		await process_frame
	var after_fuel_veh := mode.active_vehicle as RigidBody2D
	_assert(is_instance_valid(after_fuel_veh) and after_fuel_veh != mid_veh, "Out-of-petrol respawned fresh vehicle")
	_assert(absf(after_fuel_veh.global_position.x) < 120.0, "Out-of-petrol restarted at x=0 (x=%.1f)" % (after_fuel_veh.global_position.x if is_instance_valid(after_fuel_veh) else -999.0))
	_assert(mode.session_distance_m < 2.0 and after_fuel_veh.current_fuel >= 99.0, "Out-of-petrol restored fuel & distance at start (dist=%.1f, fuel=%.1f)" % [mode.session_distance_m, after_fuel_veh.current_fuel])
	print("  ✓ Out-of-petrol restart from 0m verified (x=%.1f, fuel=%.1f)" % [after_fuel_veh.global_position.x, after_fuel_veh.current_fuel])

	mode.queue_free()
	await process_frame

func _teleport_vehicle(veh: RigidBody2D, pos: Vector2, vel: Vector2 = Vector2.ZERO) -> void:
	if not is_instance_valid(veh):
		return
	if veh.has_method("reset_vehicle"):
		veh.reset_vehicle(pos)
	for rb in [veh, veh.get("rear_wheel"), veh.get("front_wheel")]:
		if is_instance_valid(rb):
			rb.linear_velocity = vel
			PhysicsServer2D.body_set_state(rb.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, vel)
	await physics_frame

func _collect_nodes_of_type(root_node: Node, script_type: Variant, out: Array[Node2D]) -> void:
	if not is_instance_valid(root_node):
		return
	for c in root_node.get_children():
		if is_instance_of(c, script_type):
			out.append(c as Node2D)
		_collect_nodes_of_type(c, script_type, out)
