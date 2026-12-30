class_name StormEventController
extends Node

## StormEventController: Weather-driven monsoon storm + lightning chasm + physical launch ramp controller.
## Coordinates storm warning/activation/clearing, offscreen runtime terrain chasm + raised launch ramp mutations,
## thunder/lightning FX, warning signboards, and gap fall restarts from true route start.

signal storm_state_changed(state_name: String)
signal storm_pothole_spawned(hole_cfg: Dictionary)
signal storm_gap_crashed(hole_cfg: Dictionary)

enum StormPhase { IDLE, WARNING, ACTIVE, CLEARING, DONE }

const SUPPORTED_STATES: Array[String] = ["tamil_nadu"]
const STORM_GAPS_ENABLED := false
const STORM_TRIGGER_MIN_FRAC := 0.25
const STORM_TRIGGER_MAX_FRAC := 0.35
const STORM_WARNING_LEAD_M := 22.0
const STORM_DURATION_M := 320.0
const STORM_MAX_TIME_S := 55.0
const MIN_STRIKE_SPACING_PX := 2500.0 # >= 25m between storm gaps

const THUNDER_SFX_PATH := "res://assets/audio/survival/sfx/asteroids/stone_rock_crash_heavy.wav"
const STRIKE_CRACK_SFX_PATH := "res://assets/audio/survival/sfx/asteroids/flaming_asteroid_impact.wav"
const THUD_SFX_PATH := "res://assets/audio/survival/sfx/other/pothole_suspension_thud.wav"
const WARN_SFX_PATH := "res://assets/audio/survival/sfx/other/obstacle_warning_blip.wav"

const SignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const TamilNaduLocationMgrScript = preload("res://scripts/modes/indian_roads/TamilNaduLocationManager.gd")

var phase: StormPhase = StormPhase.IDLE

var _state_id: String = ""
var _enabled: bool = false
var _total_distance_m: float = 1200.0
var _storm_trigger_m: float = 360.0
var _storm_end_m: float = 680.0
var _storm_elapsed_s: float = 0.0
var _strike_trigger_ms: Array[float] = []
var _next_strike_idx: int = 0
var _prepared_strikes: Array[Dictionary] = []
var _storm_potholes: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

var _controller: Node = null
var _terrain: IndianRoadTerrainV2 = null
var _weather: Node = null
var _hud: Node = null
var _sfx_player: AudioStreamPlayer = null
var _thunder_player: AudioStreamPlayer = null
var _active_camera: Node = null

func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "StormSFXPlayer"
	_sfx_player.bus = &"SFX"
	add_child(_sfx_player)
	_thunder_player = AudioStreamPlayer.new()
	_thunder_player.name = "StormThunderSFXPlayer"
	_thunder_player.bus = &"SFX"
	add_child(_thunder_player)

func reset_for_route(
	controller: Node,
	terrain: IndianRoadTerrainV2,
	state_id: String,
	total_distance_m: float,
	weather: Node,
	hud: Node
) -> void:
	for prev_p in _prepared_strikes:
		if is_instance_valid(_terrain) and _terrain.has_method("cleanup_prepared_storm_pothole"):
			_terrain.cleanup_prepared_storm_pothole(prev_p)
	_prepared_strikes.clear()

	_controller = controller
	_terrain = terrain
	_state_id = state_id
	_total_distance_m = maxf(200.0, total_distance_m)
	_weather = weather
	_hud = hud

	phase = StormPhase.IDLE
	_storm_elapsed_s = 0.0
	_next_strike_idx = 0
	_strike_trigger_ms.clear()
	_storm_potholes.clear()
	_active_camera = null
	_enabled = (state_id in SUPPORTED_STATES) and is_instance_valid(terrain)

	var base_seed := int(terrain.get_meta("obstacle_run_seed", 202612)) if is_instance_valid(terrain) else 202612
	_rng.seed = absi(base_seed * 31 + state_id.hash() + 97)

	_storm_trigger_m = _rng.randf_range(STORM_TRIGGER_MIN_FRAC, STORM_TRIGGER_MAX_FRAC) * _total_distance_m
	_storm_end_m = _storm_trigger_m + STORM_DURATION_M

	if STORM_GAPS_ENABLED:
		var strike_count := _rng.randi_range(1, 3)
		for si in range(strike_count):
			var tm := _storm_trigger_m + 2.0 + float(si) * 65.0
			# Avoid scheduling a strike commit right on a zone texture transition boundary (420m / 625m)
			for zb: float in [420.0, 625.0]:
				if absf(tm - zb) < 6.0:
					tm = zb + 8.0
			_strike_trigger_ms.append(tm)
			_prepared_strikes.append({})

	if is_instance_valid(_weather) and _weather.has_method("set_storm_active"):
		_weather.set_storm_active(false)

func get_storm_trigger_m() -> float:
	return _storm_trigger_m

func get_planned_strike_count() -> int:
	return _strike_trigger_ms.size()

func get_spawned_storm_potholes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _storm_potholes:
		out.append(e["hole_cfg"])
	return out

func update(dist_m: float, delta: float, vehicle: Node2D, camera: Node, coins_ref_cb: Callable = Callable()) -> void:
	if not _enabled or not is_instance_valid(_terrain) or not is_instance_valid(vehicle):
		return

	_active_camera = camera
	var player_x := vehicle.global_position.x
	_enforce_fallthrough_safety_net(vehicle)

	# 1. Phase state machine: Idle -> Warning -> Active -> Clearing -> Done
	if phase == StormPhase.IDLE and dist_m >= _storm_trigger_m - STORM_WARNING_LEAD_M:
		phase = StormPhase.WARNING
		_play_sfx(WARN_SFX_PATH, -8.0)
		if is_instance_valid(_hud) and _hud.has_method("show_announcement_toast"):
			_hud.show_announcement_toast("STORM APPROACHING!", "Heavy rain squall & lightning ahead")
		storm_state_changed.emit("warning")
		# Precompute Strike #0 height samples & off-tree CollisionPolygon2D during storm approach
		if not _strike_trigger_ms.is_empty():
			_prepare_strike_for_index(0, (_strike_trigger_ms[0] + _get_lookahead_m() + 6.0) * 100.0)

	if phase == StormPhase.WARNING and dist_m >= _storm_trigger_m:
		phase = StormPhase.ACTIVE
		_storm_elapsed_s = 0.0
		storm_state_changed.emit("active")
		if is_instance_valid(_weather) and _weather.has_method("set_storm_active"):
			_weather.set_storm_active(true)
		_play_sfx(THUNDER_SFX_PATH, -10.0, 0.72, true)

	if phase == StormPhase.ACTIVE:
		_storm_elapsed_s += delta
		# Prepare next upcoming strike well before its trigger distance if not yet scheduled
		if _next_strike_idx < _strike_trigger_ms.size() and _prepared_strikes[_next_strike_idx].is_empty():
			if dist_m >= _strike_trigger_ms[_next_strike_idx] - 18.0:
				_prepare_strike_for_index(_next_strike_idx, (_strike_trigger_ms[_next_strike_idx] + _get_lookahead_m() + 6.0) * 100.0)

		while _next_strike_idx < _strike_trigger_ms.size() and dist_m >= _strike_trigger_ms[_next_strike_idx]:
			var res := _attempt_storm_strike(_next_strike_idx, player_x, camera)
			_next_strike_idx += 1
			if _next_strike_idx < _strike_trigger_ms.size() and _prepared_strikes[_next_strike_idx].is_empty():
				_prepare_strike_for_index(_next_strike_idx, (_strike_trigger_ms[_next_strike_idx] + _get_lookahead_m() + 6.0) * 100.0)
			if not res:
				break

		if dist_m >= _storm_end_m or _storm_elapsed_s >= STORM_MAX_TIME_S:
			phase = StormPhase.CLEARING
			if is_instance_valid(_weather) and _weather.has_method("set_storm_active"):
				_weather.set_storm_active(false)
			if is_instance_valid(_hud) and _hud.has_method("show_announcement_toast"):
				_hud.show_announcement_toast("STORM CLEARING", "Skies breaking open along the highway")
			storm_state_changed.emit("clearing")
			phase = StormPhase.DONE

	# 2. Scan upcoming storm road gaps for fall/crash and clean crossing checks (pure physics jump off terrain ramp)
	for entry in _storm_potholes:
		var hole_cfg: Dictionary = entry["hole_cfg"]
		var x_start := float(hole_cfg.get("x_start", 0.0))
		var x_end := float(hole_cfg.get("x_end", x_start + 360.0))

		# Falling into a storm gap triggers crash/restart
		if not bool(entry.get("crashed", false)):
			if player_x > x_start + 20.0 and player_x < x_end - 20.0:
				var span_t := clampf((player_x - x_start) / maxf(1.0, x_end - x_start), 0.0, 1.0)
				var far_y := _terrain.get_height_at(x_end)
				var rim_line_y := lerpf(_terrain.get_height_at(x_start), far_y, span_t)
				# Use max(rim_line_y, far_y) so a steep launch lip drop only crashes once chassis falls below far lip height + 24px
				if vehicle.global_position.y > maxf(rim_line_y + 34.0, far_y + 18.0):
					_trigger_gap_crash(vehicle, entry, camera)

		if not bool(entry["crossed"]) and player_x >= x_end + 80.0:
			entry["crossed"] = true

func _enforce_fallthrough_safety_net(vehicle: Node2D) -> void:
	var is_active_val = vehicle.get("is_active")
	if is_active_val != null and not bool(is_active_val):
		return
	var vx := vehicle.global_position.x
	# Never rescue a vehicle falling into a storm road gap (gaps must crash cleanly!)
	for entry in _storm_potholes:
		var hc: Dictionary = entry["hole_cfg"]
		if vx >= float(hc.get("x_start", 0.0)) - 250.0 and vx <= float(hc.get("x_end", 0.0)) + 250.0:
			return
	var vy := vehicle.global_position.y
	var surface_y := _terrain.get_height_at(vx)
	if vy > surface_y + 100.0:
		push_warning("StormEventController safety net recovered vehicle fall-through at x=%.1fm (y=%.1f > road_y=%.1f + 100)" % [vx * 0.01, vy, surface_y])
		var target_y := surface_y - 48.0
		var prev_vx := 0.0
		if vehicle is RigidBody2D:
			var rb := vehicle as RigidBody2D
			prev_vx = maxf(0.0, rb.linear_velocity.x)
		if vehicle.has_method("reset_vehicle"):
			var ang := atan2(_terrain.get_height_at(vx + 40.0) - _terrain.get_height_at(vx - 40.0), 80.0)
			vehicle.reset_vehicle(Vector2(vx, target_y))
			vehicle.rotation = ang
			PhysicsServer2D.body_set_state(vehicle.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(ang, Vector2(vx, target_y)))
			var new_vel := Vector2(prev_vx, 0.0)
			for part in [vehicle, vehicle.get("rear_wheel"), vehicle.get("front_wheel")]:
				if part is RigidBody2D and is_instance_valid(part):
					(part as RigidBody2D).linear_velocity = new_vel
					PhysicsServer2D.body_set_state((part as RigidBody2D).get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, new_vel)
		elif vehicle is RigidBody2D:
			var rb2 := vehicle as RigidBody2D
			rb2.global_position = Vector2(vx, target_y)
			rb2.linear_velocity = Vector2(prev_vx, 0.0)
			PhysicsServer2D.body_set_state(rb2.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, Vector2(vx, target_y)))
			PhysicsServer2D.body_set_state(rb2.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2(prev_vx, 0.0))

func _get_lookahead_m() -> float:
	match _state_id:
		"tamil_nadu":
			return TamilNaduLocationMgrScript.PRELOAD_LOOKAHEAD_M
		_:
			return 140.0

func _prepare_strike_for_index(idx: int, scan_start_hint: float) -> void:
	if not STORM_GAPS_ENABLED or idx < 0 or idx >= _prepared_strikes.size():
		return
	var scan_start_x := maxf(18000.0, scan_start_hint)
	# Reserve >= 25m beyond any already-prepared/spawned crater so multi-strike batches never collide
	for prev_entry in _storm_potholes:
		var px := float((prev_entry["hole_cfg"] as Dictionary).get("x", -99999.0))
		if px > 0.0:
			scan_start_x = maxf(scan_start_x, px + MIN_STRIKE_SPACING_PX)
	for pi in range(idx):
		var pr: Dictionary = _prepared_strikes[pi]
		if bool(pr.get("ok", false)):
			var px2 := float((pr["hole_cfg"] as Dictionary).get("x", -99999.0))
			if px2 > 0.0:
				scan_start_x = maxf(scan_start_x, px2 + MIN_STRIKE_SPACING_PX)

	var scan_max_x := minf(_terrain.total_length_px - 9000.0, scan_start_x + 28000.0)
	var chosen_x := _find_best_storm_strike_x(scan_start_x, scan_max_x, idx)
	if chosen_x < 0.0:
		_prepared_strikes[idx] = {"ok": false, "skipped": true}
		return
	var hole_cfg := _terrain.build_storm_pothole_cfg(chosen_x, _rng, idx)
	_prepared_strikes[idx] = _terrain.prepare_storm_pothole(hole_cfg)

func _attempt_storm_strike(strike_idx: int, player_x: float, camera: Node) -> bool:
	if not STORM_GAPS_ENABLED:
		return false
	var lookahead_px := (_get_lookahead_m() + 6.0) * 100.0
	var min_required_x := maxf(18000.0, player_x + lookahead_px)
	var prep: Dictionary = _prepared_strikes[strike_idx] if strike_idx >= 0 and strike_idx < _prepared_strikes.size() else {}

	# Check if prebuilt strike exists, is still ahead of lookahead, and passes spacing vs committed potholes
	var needs_rebuild := false
	if prep.is_empty() or not bool(prep.get("ok", false)):
		if bool(prep.get("skipped", false)):
			return false
		needs_rebuild = true
	else:
		var prep_hole: Dictionary = prep["hole_cfg"]
		if float(prep_hole.get("x", -99999.0)) < min_required_x or not _is_storm_pothole_x_clear(float(prep_hole.get("x", -99999.0)), true):
			_terrain.cleanup_prepared_storm_pothole(prep)
			needs_rebuild = true

	if needs_rebuild:
		var scan_max_x := _terrain.total_length_px - 9000.0
		var chosen_x := _find_best_storm_strike_x(min_required_x, scan_max_x, strike_idx)
		if chosen_x < 0.0:
			return false
		var hole_cfg := _terrain.build_storm_pothole_cfg(chosen_x, _rng, strike_idx)
		prep = _terrain.prepare_storm_pothole(hole_cfg)
		if not bool(prep.get("ok", false)):
			return false

	if not _terrain.commit_prepared_storm_pothole(prep):
		return false

	if strike_idx >= 0 and strike_idx < _prepared_strikes.size():
		_prepared_strikes[strike_idx] = {}

	var committed_hole: Dictionary = prep["hole_cfg"]
	var gap_entry := {
		"hole_cfg": committed_hole,
		"crossed": false,
		"crashed": false,
		"fall_trigger": null,
	}
	_spawn_gap_warning_and_trigger(gap_entry, camera)
	_storm_potholes.append(gap_entry)

	# Synced lightning bolt + screen flash + close thunder-crack SFX + camera shake
	if is_instance_valid(_weather) and _weather.has_method("trigger_lightning_flash"):
		_weather.trigger_lightning_flash(
			_rng.randf_range(760.0, 1120.0),
			int(committed_hole.get("bolt_seed", 0)),
			int(committed_hole.get("branch_count", 2))
		)
	_play_sfx(STRIKE_CRACK_SFX_PATH, -1.5, 1.15, true)
	if is_instance_valid(camera) and camera.has_method("add_trauma"):
		camera.add_trauma(0.45)
	storm_pothole_spawned.emit(committed_hole)
	return true

func _spawn_gap_warning_and_trigger(entry: Dictionary, camera: Node) -> void:
	if not is_instance_valid(_terrain) or not is_instance_valid(_terrain.props_container):
		return
	if camera != null:
		_active_camera = camera
	var hole_cfg: Dictionary = entry["hole_cfg"]
	var x0 := float(hole_cfg.get("x_start", 0.0))
	var x1 := float(hole_cfg.get("x_end", x0 + 400.0))
	var xc := (x0 + x1) * 0.5

	# 1. Upcoming obstacle warning signboard removed per gameplay update

	# 2. Fall/Crash Area2D trigger spanning inside the gap cleanly below road top
	var trigger := Area2D.new()
	trigger.name = "StormGapFallTrigger_%d" % int(roundf(xc))
	trigger.collision_layer = 0
	trigger.collision_mask = 2 # Vehicle layer
	trigger.monitoring = true
	trigger.monitorable = false

	var col_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var trig_w := maxf(160.0, (x1 - x0) - 36.0)
	rect.size = Vector2(trig_w, 700.0)
	col_shape.shape = rect
	trigger.add_child(col_shape)

	var far_lip_y := _terrain.get_height_at(x1)
	var near_lip_y := _terrain.get_height_at(x0)
	trigger.position = Vector2(xc, maxf(far_lip_y + 24.0, near_lip_y + 38.0) + 350.0)
	trigger.body_entered.connect(_on_gap_fall_body_entered.bind(entry))
	_terrain.props_container.add_child(trigger)
	entry["fall_trigger"] = trigger

func _on_gap_fall_body_entered(body: Node, entry: Dictionary) -> void:
	if not _enabled or bool(entry.get("crashed", false)):
		return
	var veh := _resolve_vehicle_node(body)
	if veh == null:
		return
	_trigger_gap_crash(veh, entry, _active_camera)

func _resolve_vehicle_node(node: Node) -> Node2D:
	# Walk up to the chassis RigidBody2D (which owns signal 'crashed'); wheels are also in group 'vehicle'.
	var curr := node
	while curr != null:
		if curr.has_signal("crashed"):
			return curr as Node2D
		curr = curr.get_parent()
	return null

func _trigger_gap_crash(vehicle: Node2D, entry: Dictionary, camera: Node) -> void:
	if bool(entry.get("crashed", false)):
		return
	entry["crashed"] = true
	_play_sfx(THUD_SFX_PATH, -1.0)
	if is_instance_valid(camera) and camera.has_method("add_trauma"):
		camera.add_trauma(0.55)

	# Stop vehicle cleanly so it doesn't fall indefinitely offscreen, then invoke standard crash/restart flow
	if is_instance_valid(vehicle):
		for part in [vehicle, vehicle.get("rear_wheel"), vehicle.get("front_wheel")]:
			if part is RigidBody2D and is_instance_valid(part):
				var rb := part as RigidBody2D
				rb.linear_velocity = Vector2.ZERO
				rb.angular_velocity = 0.0
				rb.set_deferred("freeze", true)
		if vehicle.has_method("_stop_effects"):
			vehicle._stop_effects()
		vehicle.set("is_active", false)
		storm_gap_crashed.emit(entry["hole_cfg"])
		if vehicle.has_signal("crashed"):
			vehicle.crashed.emit()

func _find_best_storm_strike_x(scan_start_x: float, scan_max_x: float, strike_idx: int) -> float:
	if scan_start_x > _terrain.total_length_px - 9000.0:
		push_warning("StormEventController: strike #%d skipped (scan_start %.1fm past route end limit %.1fm)" % [strike_idx, scan_start_x * 0.01, (_terrain.total_length_px - 9000.0) * 0.01])
		return -1.0

	var end_limit := minf(_terrain.total_length_px - 9000.0, scan_max_x)
	var cx := scan_start_x
	while cx <= end_limit:
		if _is_storm_pothole_x_clear(cx, false):
			return cx
		cx += 200.0

	# Tier 2 fallback: widen all the way up to route finish guard with slightly tighter non-protected margins
	var rej_summary := {}
	var probe_x := scan_start_x
	while probe_x <= end_limit:
		var reason := _get_rejection_reason(probe_x, false)
		rej_summary[reason] = int(rej_summary.get(reason, 0)) + 1
		probe_x += 400.0
	push_warning("StormEventController: strike #%d Tier 1 found 0 slots in [%.1fm..%.1fm] (%s); retrying with relaxed Tier 2 fallback" % [strike_idx, scan_start_x * 0.01, end_limit * 0.01, str(rej_summary)])

	var full_limit := _terrain.total_length_px - 9000.0
	cx = scan_start_x
	while cx <= full_limit:
		if _is_storm_pothole_x_clear(cx, true):
			return cx
		cx += 100.0

	push_warning("StormEventController: strike #%d could not find any clear slot before end of route [%.1fm..%.1fm]" % [strike_idx, scan_start_x * 0.01, full_limit * 0.01])
	return -1.0

func _get_rejection_reason(cand_x: float, allow_relaxed: bool) -> String:
	if cand_x < 18000.0 or cand_x > _terrain.total_length_px - 9000.0:
		return "out_of_route_bounds"
	if _state_id == "tamil_nadu" and cand_x >= 2000.0 and cand_x <= 9200.0:
		return "tn_glass_bridge"

	var crater_x0 := cand_x - (660.0 if allow_relaxed else 700.0)
	var crater_x1 := cand_x + (220.0 if allow_relaxed else 300.0)

	var protected_spans: Array = _terrain.get_meta("protected_spans_px", [])
	for sp in protected_spans:
		var v: Vector2 = sp
		if crater_x1 >= v.x and crater_x0 <= v.y:
			return "protected_span"

	# Keep storm gaps off near-vertical drops; physical world-horizon ramp handles normal rolling hills cleanly
	var max_rim_dy := 155.0 if allow_relaxed else 110.0
	var max_span_relief := 250.0 if allow_relaxed else 180.0
	var min_span_y := INF
	var max_span_y := -INF
	var sx := cand_x - (580.0 if allow_relaxed else 680.0)
	while sx <= crater_x1 + 1.0:
		var sy := _terrain.get_height_at(sx)
		min_span_y = minf(min_span_y, sy)
		max_span_y = maxf(max_span_y, sy)
		sx += 120.0
	var rim_dy := absf(_terrain.get_height_at(cand_x + 220.0) - _terrain.get_height_at(cand_x - 220.0))
	var uphill_rise := _terrain.get_height_at(cand_x - 160.0) - _terrain.get_height_at(cand_x + 170.0)
	if rim_dy > max_rim_dy or (max_span_y - min_span_y) > max_span_relief or uphill_rise > (6.0 if allow_relaxed else 2.0):
		return "steep_grade"

	if not allow_relaxed:
		var feat_spans: Array = _terrain.get_meta("rhythm_feature_spans", [])
		var feat_pad := 80.0
		var feat_runway_pad := 220.0
		for fsp in feat_spans:
			var fv: Vector2 = fsp
			if crater_x1 >= fv.x - feat_pad and crater_x0 - feat_runway_pad <= fv.y + feat_pad:
				return "rhythm_feature"

	# Protect the approach runway before the gap from obstacles and speed breakers
	var obs_runway_left := 180.0 if allow_relaxed else 400.0
	var obs_runway_right := 80.0 if allow_relaxed else 200.0
	var obs_layout: Array = _terrain.get_meta("indian_obstacle_layout", [])
	for obs_raw in obs_layout:
		var ox := float((obs_raw as Dictionary).get("x", -99999.0))
		if ox >= crater_x0 - obs_runway_left and ox <= crater_x1 + obs_runway_right:
			return "obstacle"

	var sb_pad_left := 140.0 if allow_relaxed else 300.0
	var sb_pad_right := 60.0 if allow_relaxed else 140.0
	for sbx_raw in _terrain.speed_breaker_x_positions:
		var sbx := float(sbx_raw)
		if sbx >= crater_x0 - sb_pad_left and sbx <= crater_x1 + sb_pad_right:
			return "speed_breaker_approach"

	var haz_clear := 280.0 if allow_relaxed else 500.0
	for hx in _terrain.hazard_zone_x_positions:
		if absf(cand_x - float(hx)) < haz_clear:
			return "hazard_zone"

	var hole_pad_left := 120.0 if allow_relaxed else 260.0
	var hole_pad_right := 40.0 if allow_relaxed else 120.0
	var existing_holes: Array = _terrain.get_meta("terrain_potholes", [])
	for h_raw in existing_holes:
		var h: Dictionary = h_raw
		if crater_x1 >= float(h.get("x_start", 0.0)) - hole_pad_right and crater_x0 <= float(h.get("x_end", 0.0)) + hole_pad_left:
			return "seeded_pothole"

	for entry in _storm_potholes:
		var prev_x := float((entry["hole_cfg"] as Dictionary).get("x", -99999.0))
		if absf(cand_x - prev_x) < MIN_STRIKE_SPACING_PX:
			return "storm_pothole_spacing"

	# NEVER allow storm gaps to spawn under or adjacent to placed houses/buildings (even in Tier 2 fallback)
	for slot_key in ["_tn_scenery_slots", "_goa_scenery_slots", "_kerala_scenery_slots", "_rj_scenery_slots", "_gujarat_scenery_slots", "_tg_scenery_slots"]:
		var slots: Array = _terrain.get_meta(slot_key, [])
		if slots.is_empty():
			continue
		for sl_raw in slots:
			var sl_d: Dictionary = sl_raw
			var sx_prop := float(sl_d.get("x", -99999.0))
			var sl_z := int(sl_d.get("z", 0))
			var vis_w := float(sl_d.get("vis_w", 120.0))
			var is_bldg := (sl_z <= -3) or (vis_w >= 115.0)
			if is_bldg:
				var bldg_pad := maxf(165.0, vis_w * 0.60 + 70.0)
				if sx_prop >= crater_x0 - bldg_pad - 60.0 and sx_prop <= crater_x1 + bldg_pad:
					return "calm_pad_building"
			elif not allow_relaxed:
				if sx_prop >= crater_x0 - 150.0 and sx_prop <= crater_x1 + 150.0:
					return "scenery_prop"

	return "clear"

func _is_storm_pothole_x_clear(cand_x: float, allow_relaxed: bool = false) -> bool:
	return _get_rejection_reason(cand_x, allow_relaxed) == "clear"

func _play_sfx(path: String, volume_db: float, pitch_scale: float = 1.0, use_thunder_channel: bool = false) -> void:
	var player := _thunder_player if (use_thunder_channel and is_instance_valid(_thunder_player)) else _sfx_player
	if not is_instance_valid(player) or not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream:
		player.stream = stream
		player.volume_db = volume_db
		player.pitch_scale = pitch_scale
		player.play()
