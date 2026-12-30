class_name ObstacleRuntimeSystem
extends Node2D

## ObstacleRuntimeSystem: Reusable, pooled runtime hazard controller for all upgraded maps
## (Goa, Kerala, Rajasthan, Gujarat, Telangana). Explicitly inactive on Tamil Nadu ("tamil_nadu").
## Drives moving heavy traffic, waterlogging/sand/gravel surface physics,
## visibility haze/dust gusts, warning SFX, camera trauma, clean-pass rewards, and ObstacleWarningHUD.

const Config = preload("res://scripts/modes/indian_roads/ObstacleConfigRegistry.gd")
const ObstacleWarningHUDScript = preload("res://scripts/modes/indian_roads/ObstacleWarningHUD.gd")
const ShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")
const RendererScript = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")

const WARN_SFX_PATH := "res://assets/audio/survival/sfx/other/obstacle_warning_blip.wav"
const THUD_SFX_PATH := "res://assets/audio/survival/sfx/other/pothole_suspension_thud.wav"
const HEAVY_HIT_SFX_PATH := "res://assets/audio/survival/sfx/asteroids/stone_rock_crash_heavy.wav"
const PASS_SFX_PATH := "res://assets/audio/sfx/pickups/coin_collection_sound.wav"
const CONE_TEX_PATH := "res://assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_traffic_cone.png"
const BARRICADE_TEX_PATH := "res://assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_barricade_yellow_black.png"

signal clean_pass_rewarded(coins: int, hazard_title: String)
signal hazard_impacted(hazard_title: String)

var _enabled: bool = false
var _state_id: String = ""
var _terrain: Node2D = null
var _vehicle: Node2D = null
var _hud: Node = null
var _obs_hud: ObstacleWarningHUDScript = null
var _camera: Node = null

var _hazards: Array[Dictionary] = []
var _scan_idx: int = 0
var _active_warning_uid: int = -1
var _warned_uids: Dictionary = {}
var _resolved_uids: Dictionary = {}
var _impact_cooldown_s: float = 0.0
var _elapsed_s: float = 0.0

var _warn_sfx: AudioStreamPlayer = null
var _hit_sfx: AudioStreamPlayer = null
var _pass_sfx: AudioStreamPlayer = null


func _ready() -> void:
	_warn_sfx = AudioStreamPlayer.new()
	_warn_sfx.name = "ObstacleWarnSFX"
	_warn_sfx.bus = &"SFX"
	add_child(_warn_sfx)

	_hit_sfx = AudioStreamPlayer.new()
	_hit_sfx.name = "ObstacleHitSFX"
	_hit_sfx.bus = &"SFX"
	add_child(_hit_sfx)

	_pass_sfx = AudioStreamPlayer.new()
	_pass_sfx.name = "ObstaclePassSFX"
	_pass_sfx.bus = &"SFX"
	add_child(_pass_sfx)


func reset_for_route(
	terrain: Node2D,
	state_id: String,
	vehicle: Node2D,
	hud: Node,
	camera: Node
) -> void:
	_clear_actors()
	_terrain = terrain
	_state_id = state_id
	_vehicle = vehicle
	_hud = hud
	_camera = camera
	_obs_hud = hud.get("obstacle_hud") if is_instance_valid(hud) else null
	_scan_idx = 0
	_active_warning_uid = -1
	_warned_uids.clear()
	_resolved_uids.clear()
	_impact_cooldown_s = 0.0
	_elapsed_s = 0.0

	_enabled = (not Config.is_state_excluded(state_id)) and is_instance_valid(terrain)
	if is_instance_valid(hud) and hud.has_method("set_obstacle_hud_enabled"):
		hud.set_obstacle_hud_enabled(_enabled)

	if not _enabled:
		if is_instance_valid(vehicle) and vehicle.has_method("set_hazard_surface_modifier"):
			vehicle.set_hazard_surface_modifier(1.0, 0.0, 0.0)
		return

	_build_hazards_from_terrain()


func _clear_actors() -> void:
	for h in _hazards:
		var actor: Node = h.get("actor", null)
		if is_instance_valid(actor):
			actor.queue_free()
	_hazards.clear()


func _build_hazards_from_terrain() -> void:
	if not is_instance_valid(_terrain) or not _terrain.has_meta("indian_obstacle_layout"):
		return
	var raw_layout: Array = _terrain.get_meta("indian_obstacle_layout", [])
	if raw_layout.is_empty():
		return

	var sorted: Array = raw_layout.duplicate()
	sorted.sort_custom(func(a, b): return float(a.get("x", 0.0)) < float(b.get("x", 0.0)))

	var total_len := float(_terrain.get("total_length_px")) if _terrain.get("total_length_px") != null else 120000.0
	var protected_spans: Array = _terrain.get_meta("protected_spans_px", [])
	var pothole_spans: Array = _terrain.get_meta("terrain_potholes", [])

	var uid_counter := 0
	for item_idx in range(sorted.size()):
		var item: Dictionary = sorted[item_idx]
		var ox := float(item.get("x", 0.0))
		var otype := int(item.get("type", 0))
		var spec := Config.get_hazard_spec(otype)
		if spec.is_empty():
			continue

		var max_patrol_x := ox + 4200.0
		# Clamp moving vehicle patrol so it never enters protected spans, seeded potholes, or fixed barricades
		max_patrol_x = minf(max_patrol_x, total_len - 5000.0)
		for sp in protected_spans:
			var v: Vector2 = sp
			if v.x > ox and v.x - 320.0 < max_patrol_x:
				max_patrol_x = maxf(ox + 200.0, v.x - 320.0)
		for ph_raw in pothole_spans:
			var ph: Dictionary = ph_raw
			var px0 := float(ph.get("x_start", float(ph.get("x", 0.0)) - 200.0))
			if px0 > ox and px0 - 280.0 < max_patrol_x:
				max_patrol_x = maxf(ox + 200.0, px0 - 280.0)
		for next_j in range(item_idx + 1, sorted.size()):
			var next_item: Dictionary = sorted[next_j]
			var next_x := float(next_item.get("x", 0.0))
			var next_type := int(next_item.get("type", 0))
			if next_type in [Config.HazardId.ROADWORK_BARRICADE, Config.HazardId.TRAFFIC_DIVERSION, Config.HazardId.FALLEN_BRANCH, Config.HazardId.WATER_TANKER, Config.HazardId.HEAVY_TRUCK]:
				if next_x > ox and next_x - 360.0 < max_patrol_x:
					max_patrol_x = maxf(ox + 200.0, next_x - 360.0)
					break

		var entry := {
			"uid": uid_counter,
			"x": ox,
			"spawn_x": ox,
			"max_patrol_x": max_patrol_x,
			"type": otype,
			"spec": spec,
			"scale": float(item.get("scale", 1.0)),
			"variant": int(item.get("variant", 0)),
			"phase": float(item.get("variant", 0)) * 1.15,
			"active_crossing": false,
			"yield_until_s": 0.0,
			"hit": false,
			"passed": false,
			"actor": null,
			"sub_sprite": null,
		}
		_spawn_dynamic_visual_if_needed(entry)
		_hazards.append(entry)
		uid_counter += 1


func _spawn_dynamic_visual_if_needed(entry: Dictionary) -> void:
	var htype := int(entry["type"])
	var ox := float(entry["x"])
	var obs_scale := float(entry["scale"])
	var gy := float(_terrain.call("get_height_at", ox)) if _terrain.has_method("get_height_at") else 0.0

	match htype:
		Config.HazardId.WATERLOGGED_ROAD:
			var wnode := _WaterloggedVisual.new()
			wnode.terrain_ref = _terrain
			wnode.center_x = ox
			wnode.half_span = 160.0 * obs_scale
			wnode.position = Vector2(ox, gy)
			wnode.z_index = 2
			wnode.rebuild_contour()
			add_child(wnode)
			entry["actor"] = wnode

		Config.HazardId.FOG_MIST_BANK, Config.HazardId.DUST_STORM_GUST:
			var vnode := _VisibilityBankVisual.new()
			vnode.is_dust = (htype == Config.HazardId.DUST_STORM_GUST)
			vnode.half_span = 200.0 * obs_scale
			vnode.position = Vector2(ox, gy)
			vnode.z_index = 6
			add_child(vnode)
			entry["actor"] = vnode

		Config.HazardId.WATER_TANKER, Config.HazardId.HEAVY_TRUCK:
			var vhl := _TrafficVehicleVisual.new()
			vhl.vehicle_kind = htype
			vhl.position = Vector2(ox, gy)
			vhl.rotation = _terrain_slope_at(ox)
			vhl.z_index = 4
			ShadowHelper.attach_shadow(vhl, Vector2(4.0, 3.0), 124.0, 15.0, 0.38, 0, true, true)
			add_child(vhl)
			entry["actor"] = vhl

		Config.HazardId.TRAFFIC_DIVERSION:
			var dnode := _TrafficDiversionVisual.new()
			var yl := float(_terrain.call("get_height_at", ox - 72.0)) if _terrain.has_method("get_height_at") else gy
			var yr := float(_terrain.call("get_height_at", ox + 72.0)) if _terrain.has_method("get_height_at") else gy
			dnode.position = Vector2(ox, maxf(gy, 0.5 * (yl + yr) + 1.0))
			dnode.rotation = clampf(atan2(yr - yl, 144.0), -0.52, 0.52)
			dnode.z_index = 3
			ShadowHelper.attach_shadow(dnode, Vector2(3.0, 2.5), 180.0, 12.0, 0.28, 0, true, true)
			add_child(dnode)
			entry["actor"] = dnode


func update(delta: float, is_playing: bool) -> void:
	if not _enabled or not is_instance_valid(_terrain) or not is_instance_valid(_vehicle):
		return
	if not is_playing or _hazards.is_empty():
		return

	_elapsed_s += delta
	_impact_cooldown_s = maxf(0.0, _impact_cooldown_s - delta)
	var vx := _vehicle.global_position.x
	var vy := _vehicle.global_position.y
	var vel_x: float = _vehicle.linear_velocity.x if _vehicle is RigidBody2D else 0.0
	var kmh: float = absf(vel_x) * 0.036

	while _scan_idx > 0 and float(_hazards[_scan_idx - 1]["x"]) >= vx - 900.0:
		_scan_idx -= 1
	while _scan_idx < _hazards.size() and float(_hazards[_scan_idx]["x"]) < vx - 900.0:
		var old_actor: Node = _hazards[_scan_idx].get("actor", null)
		if is_instance_valid(old_actor):
			old_actor.visible = false
		_scan_idx += 1

	var best_warn_uid := -1
	var best_warn_dist := INF
	var best_warn_entry: Dictionary = {}

	var worst_grip := 1.0
	var worst_drag := 0.0
	var worst_wobble := 0.0
	var worst_vis := 0.0
	var worst_vis_col := Color(0.76, 0.86, 0.94, 1.0)

	var end_i := mini(_hazards.size(), _scan_idx + 10)
	for i in range(_scan_idx, end_i):
		var h: Dictionary = _hazards[i]
		var spec: Dictionary = h["spec"]
		var behavior := int(spec.get("behavior", Config.Behavior.STATIC))
		var htype := int(h["type"])
		var hx := float(h["x"])
		var actor: Node2D = h.get("actor", null) as Node2D

		# Viewport culling on custom dynamic actors
		if is_instance_valid(actor):
			actor.visible = absf(hx - vx) < 1650.0

		# 1. Update dynamic motion for Moving Traffic
		if behavior == Config.Behavior.MOVING:
			_step_moving_vehicle(h, delta, vx)
			hx = float(h["x"])

		var dx := hx - vx
		var dist_m := dx * 0.01
		var lead_m := float(spec.get("warning_lead_m", 46.0))
		var half_span := float(spec.get("span_px", 80.0)) * 0.5 * float(h.get("scale", 1.0))

		# Evaluate continuous surface & visibility effects when vehicle is within [hx - half_span .. hx + half_span]
		if absf(dx) <= half_span + 26.0:
			var eff: Dictionary = spec.get("effect", {})
			if behavior == Config.Behavior.SURFACE or behavior == Config.Behavior.VISIBILITY:
				worst_grip = minf(worst_grip, float(eff.get("grip_mult", 1.0)))
				worst_drag = maxf(worst_drag, float(eff.get("drag", 0.0)))
				worst_wobble = maxf(worst_wobble, float(eff.get("wobble", 0.0)))
				if eff.has("visibility_dim"):
					worst_vis = maxf(worst_vis, float(eff["visibility_dim"]))
					if htype == Config.HazardId.DUST_STORM_GUST:
						worst_vis_col = Color(0.86, 0.66, 0.36, 1.0)
					else:
						worst_vis_col = Color(0.80, 0.87, 0.94, 1.0)

			# Speed-checked or active obstacle collision
			_check_hazard_collision(h, spec, dx, vy, kmh)

		# Detect clean pass / obstacle clearance without popup warning UI
		if not bool(h["passed"]) and vx > hx + half_span + 75.0:
			h["passed"] = true
			if not bool(h["hit"]):
				var uid_val := int(h["uid"])
				if not _resolved_uids.has(uid_val):
					_resolved_uids[uid_val] = true
					var bonus := int((spec.get("effect", {}) as Dictionary).get("pass_coins", 5))
					_play_sfx(_pass_sfx, PASS_SFX_PATH, -9.0, 1.12)
					clean_pass_rewarded.emit(bonus, str(spec.get("title", "HAZARD")))

	# Old obstacle alert system (cards/indicators/alerts) removed globally.
	if _vehicle.has_method("set_hazard_surface_modifier"):
		_vehicle.set_hazard_surface_modifier(worst_grip, worst_drag, worst_wobble)
	if is_instance_valid(_obs_hud):
		_obs_hud.set_visibility_effect(worst_vis, worst_vis_col)
		_obs_hud.hide_warning(-1)
		_active_warning_uid = -1


func _step_moving_vehicle(h: Dictionary, delta: float, player_x: float) -> void:
	var hx := float(h["x"])
	var actor: _TrafficVehicleVisual = h.get("actor", null) as _TrafficVehicleVisual
	if not is_instance_valid(actor):
		return
	var is_yielding := _elapsed_s < float(h.get("yield_until_s", 0.0))
	actor.modulate.a = 0.45 if is_yielding else 1.0

	if hx - player_x < 1400.0 and hx > player_x - 700.0 and hx < float(h["max_patrol_x"]):
		var spd := float((h["spec"] as Dictionary).get("speed_px_s", 240.0))
		if is_yielding:
			spd = maxf(spd * 1.9, 520.0)
		hx = minf(float(h["max_patrol_x"]), hx + spd * delta)
		h["x"] = hx
	var hy := float(_terrain.call("get_height_at", hx))
	var slope := _terrain_slope_at(hx)
	actor.position = Vector2(hx, hy)
	actor.rotation = slope
	actor.wheel_phase += delta * 11.0
	actor.queue_redraw()


func _check_hazard_collision(h: Dictionary, spec: Dictionary, dx: float, veh_y: float, kmh: float) -> void:
	var behavior := int(spec.get("behavior", Config.Behavior.STATIC))
	var road_y := float(_terrain.call("get_height_at", float(h["x"])))
	# Airborne clearance check: jumping cleanly over ground obstacles avoids collision!
	if veh_y < road_y - 78.0:
		return
	if _elapsed_s < float(h.get("yield_until_s", 0.0)):
		return

	var eff: Dictionary = spec.get("effect", {})
	var limit_kmh := float(spec.get("speed_limit_kmh", 20.0))

	if behavior == Config.Behavior.MOVING:
		var half_w := (spec.get("collision_extent", Vector2(40, 28)) as Vector2).x
		if absf(dx) > half_w + 30.0:
			return
		# Slow contact, or a truck coming from behind: it gives way instead of hitting the player.
		if dx <= 0.0 or kmh <= limit_kmh:
			h["yield_until_s"] = _elapsed_s + 2.6
		elif _impact_cooldown_s <= 0.0:
			h["hit"] = true
			h["yield_until_s"] = _elapsed_s + 2.6
			_trigger_hit(spec, float(eff.get("bump_dx", -190.0)), float(eff.get("bump_dy", -45.0)), HEAVY_HIT_SFX_PATH, 0.42)
	elif behavior == Config.Behavior.STATIC or int(h["type"]) == Config.HazardId.TRAFFIC_DIVERSION:
		# Speed breakers / rock clusters / barricades / diversion chutes penalize excessive speed
		var trigger_w := 32.0 if int(h["type"]) != Config.HazardId.TRAFFIC_DIVERSION else 70.0
		if absf(dx) <= trigger_w and kmh > limit_kmh and not bool(h["hit"]) and _impact_cooldown_s <= 0.0:
			h["hit"] = true
			_trigger_hit(spec, float(eff.get("bump_dx", -85.0)), float(eff.get("bump_dy", -45.0)), THUD_SFX_PATH, 0.30)


func _trigger_hit(spec: Dictionary, dvx: float, dvy: float, sfx_path: String, trauma: float) -> void:
	_impact_cooldown_s = 1.15
	if _vehicle.has_method("apply_hazard_bump"):
		_vehicle.apply_hazard_bump(dvx, dvy)
	if is_instance_valid(_camera) and _camera.has_method("add_trauma"):
		_camera.add_trauma(trauma)
	_play_sfx(_hit_sfx, sfx_path, -3.5, 1.0)
	var title := str(spec.get("title", "HAZARD"))
	var msg := "Hit %s above %.0f km/h!" % [title.to_lower(), float(spec.get("speed_limit_kmh", 18.0))]
	if is_instance_valid(_obs_hud):
		_obs_hud.trigger_impact_feedback(title, msg)
	hazard_impacted.emit(title)


func _terrain_slope_at(x: float) -> float:
	if _terrain.has_method("get_slope_angle_at"):
		return clampf(float(_terrain.call("get_slope_angle_at", x)), -0.60, 0.60)
	var dy := float(_terrain.call("get_height_at", x + 22.0)) - float(_terrain.call("get_height_at", x - 22.0))
	return clampf(atan2(dy, 44.0), -0.60, 0.60)


func _play_sfx(player: AudioStreamPlayer, path: String, vol_db: float, pitch: float) -> void:
	if not is_instance_valid(player) or not ResourceLoader.exists(path):
		return
	var st := load(path) as AudioStream
	if st:
		player.stream = st
		player.volume_db = vol_db
		player.pitch_scale = pitch
		player.play()


class _WaterloggedVisual extends Node2D:
	var terrain_ref: Node2D = null
	var center_x: float = 0.0
	var half_span: float = 160.0
	var _surf_pts := PackedVector2Array()
	var _depth_pts := PackedVector2Array()

	func rebuild_contour() -> void:
		_surf_pts.clear()
		_depth_pts.clear()
		if not is_instance_valid(terrain_ref) or not terrain_ref.has_method("get_height_at"):
			return
		var samples := 16
		var cy := float(terrain_ref.call("get_height_at", center_x))
		for i in range(samples + 1):
			var u := float(i) / float(samples)
			var wx := center_x + lerpf(-half_span, half_span, u)
			var wy := float(terrain_ref.call("get_height_at", wx)) - cy
			# Flush on tarmac surface (zero rising blue wall!)
			_surf_pts.append(Vector2(wx - center_x, wy - 0.8 * sin(PI * u)))
		_depth_pts.append_array(_surf_pts)
		for i in range(samples, -1, -1):
			var u := float(i) / float(samples)
			var p := _surf_pts[i]
			_depth_pts.append(Vector2(p.x, p.y + 4.5 * sin(PI * u) + 1.2))

	func _draw() -> void:
		if _depth_pts.size() < 4:
			return
		draw_colored_polygon(_depth_pts, Color(0.11, 0.24, 0.33, 0.56))
		if _surf_pts.size() >= 4:
			# Subtle wet surface meniscus & elongated storm puddle specular glint
			draw_polyline(_surf_pts, Color(0.58, 0.78, 0.88, 0.42), 1.5, true)
			var step_i := maxi(1, _surf_pts.size() / 5)
			for k in range(2, _surf_pts.size() - 2, step_i):
				var p := _surf_pts[k]
				draw_line(p + Vector2(-16.0, 1.8), p + Vector2(16.0, 1.8), Color(0.84, 0.94, 1.0, 0.48), 1.2, true)


class _VisibilityBankVisual extends Node2D:
	var is_dust: bool = false
	var half_span: float = 200.0

	func _draw() -> void:
		# Soft overlapping horizontal feathered mist/dust wisps (no hard-edged soap-bubble circles)
		var glow := RendererScript.get_soft_glow_texture()
		if glow == null:
			return
		var base := Color(0.86, 0.68, 0.42, 0.16) if is_dust else Color(0.86, 0.92, 0.97, 0.17)
		var hi := Color(0.95, 0.80, 0.54, 0.12) if is_dust else Color(0.95, 0.98, 1.0, 0.13)
		for i in range(-2, 3):
			var px := float(i) * (half_span * 0.36)
			var py := -34.0 - float(absi(i) % 2) * 18.0
			var rx := 145.0
			var ry := 42.0
			draw_texture_rect(glow, Rect2(px - rx, py - ry, rx * 2.0, ry * 2.0), false, base)
			draw_texture_rect(glow, Rect2(px - rx * 0.72, py - ry * 0.62 - 8.0, rx * 1.44, ry * 1.24), false, hi)


class _TrafficVehicleVisual extends Node2D:
	var vehicle_kind: int = Config.HazardId.WATER_TANKER
	var wheel_phase: float = 0.0

	func _draw() -> void:
		var is_tanker := (vehicle_kind == Config.HazardId.WATER_TANKER)
		var base_col := Color(0.18, 0.56, 0.78) if is_tanker else Color(0.74, 0.24, 0.16)
		# Chassis underframe & rear mudguards
		draw_rect(Rect2(-54.0, -19.0, 106.0, 7.0), Color(0.14, 0.15, 0.18))
		draw_rect(Rect2(-52.0, -49.0, 70.0, 32.0), base_col)
		# 2.5D cylindrical/bevel volume highlighting from upper-left sun
		draw_rect(Rect2(-52.0, -49.0, 70.0, 10.0), base_col.lightened(0.28))
		draw_rect(Rect2(-52.0, -49.0, 70.0, 3.5), Color(0.92, 0.96, 1.0, 0.42))
		draw_rect(Rect2(-52.0, -25.0, 70.0, 8.0), base_col.darkened(0.34))
		# Tanker ribs or cargo slats
		for sx in [-38.0, -20.0, -2.0, 12.0]:
			draw_line(Vector2(sx, -48.0), Vector2(sx, -18.0), Color(0.08, 0.10, 0.14, 0.45), 1.6, true)
		if is_tanker:
			# Reflective metallic highway band on tank barrel
			draw_rect(Rect2(-50.0, -34.0, 66.0, 4.0), Color(0.95, 0.98, 1.0, 0.55))
		else:
			# Painted truck tarp ridge & side reflector
			draw_rect(Rect2(-52.0, -53.0, 70.0, 5.0), Color(0.22, 0.44, 0.26))
			draw_rect(Rect2(-46.0, -29.0, 18.0, 3.0), Color(1.0, 0.85, 0.20))
		draw_rect(Rect2(-52.0, -49.0, 70.0, 32.0), Color(0.10, 0.12, 0.16), false, 1.4)
		# Forward cab facing +X with beveled roof & windshield reflection
		draw_colored_polygon(PackedVector2Array([
			Vector2(18.0, -17.0), Vector2(18.0, -45.0), Vector2(44.0, -45.0),
			Vector2(52.0, -30.0), Vector2(52.0, -17.0)
		]), Color(0.92, 0.68, 0.14))
		draw_colored_polygon(PackedVector2Array([
			Vector2(18.0, -45.0), Vector2(44.0, -45.0), Vector2(47.0, -39.0), Vector2(18.0, -39.0)
		]), Color(1.0, 0.88, 0.44))
		draw_colored_polygon(PackedVector2Array([
			Vector2(28.0, -40.0), Vector2(43.0, -40.0), Vector2(49.0, -30.0), Vector2(28.0, -30.0)
		]), Color(0.56, 0.84, 0.98, 0.92))
		draw_line(Vector2(30.0, -39.0), Vector2(39.0, -31.0), Color(1.0, 1.0, 1.0, 0.55), 2.0, true)
		# Chrome front bumper + warm headlight beam cone hint + rear tail-light
		draw_rect(Rect2(48.0, -21.0, 6.0, 5.0), Color(0.76, 0.80, 0.86))
		draw_circle(Vector2(52.0, -24.0), 2.8, Color(1.0, 0.95, 0.68))
		draw_circle(Vector2(-52.0, -22.0), 3.2, Color(1.0, 0.22, 0.16))
		# Heavy dual-rim wheels with lug contrast & spokes
		for wx in [-38.0, -14.0, 37.0]:
			draw_circle(Vector2(wx, -11.5), 11.8, Color(0.10, 0.11, 0.14))
			draw_circle(Vector2(wx, -11.5), 7.8, Color(0.24, 0.26, 0.30))
			draw_circle(Vector2(wx, -11.5), 5.2, Color(0.68, 0.72, 0.78))
			var sp := Vector2(cos(wheel_phase), sin(wheel_phase)) * 6.5
			var sp2 := Vector2(-sp.y, sp.x)
			draw_line(Vector2(wx, -11.5) - sp, Vector2(wx, -11.5) + sp, Color(0.26, 0.28, 0.32), 1.8)
			draw_line(Vector2(wx, -11.5) - sp2, Vector2(wx, -11.5) + sp2, Color(0.26, 0.28, 0.32), 1.8)


class _TrafficDiversionVisual extends Node2D:
	func _draw() -> void:
		# Weighted 2.5D cones + hazard diversion board with post shading & reflective bands
		for cx in [-70.0, 70.0]:
			draw_rect(Rect2(cx - 11.0, -3.5, 22.0, 4.0), Color(0.12, 0.13, 0.15))
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 7.5, -3.5), Vector2(cx - 2.2, -23.0), Vector2(cx + 2.2, -23.0), Vector2(cx + 7.5, -3.5)]), Color(0.95, 0.38, 0.06))
			# Shaded right half for conical 3D roundness
			draw_colored_polygon(PackedVector2Array([Vector2(cx, -3.5), Vector2(cx, -23.0), Vector2(cx + 2.2, -23.0), Vector2(cx + 7.5, -3.5)]), Color(0.66, 0.22, 0.03, 0.65))
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 4.8, -10.5), Vector2(cx - 3.1, -16.0), Vector2(cx + 3.1, -16.0), Vector2(cx + 4.8, -10.5)]), Color(0.98, 0.99, 1.0))
		# Stand posts
		for px in [-20.0, 20.0]:
			draw_rect(Rect2(px - 2.5, -32.0, 5.0, 32.0), Color(0.32, 0.36, 0.42))
			draw_rect(Rect2(px - 2.5, -32.0, 2.0, 32.0), Color(0.62, 0.68, 0.74))
		draw_rect(Rect2(-26.0, -32.0, 52.0, 15.0), Color(0.94, 0.66, 0.08))
		draw_rect(Rect2(-26.0, -32.0, 52.0, 4.0), Color(1.0, 0.86, 0.38))
		draw_rect(Rect2(-26.0, -32.0, 52.0, 15.0), Color(0.10, 0.10, 0.12), false, 1.6)
		draw_line(Vector2(-13.0, -24.5), Vector2(12.0, -24.5), Color(0.10, 0.10, 0.12), 2.5, true)
		draw_colored_polygon(PackedVector2Array([Vector2(15.0, -24.5), Vector2(6.5, -28.5), Vector2(6.5, -20.5)]), Color(0.10, 0.10, 0.12))
