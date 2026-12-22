class_name RainRoadFXHelper
extends Node2D

## World-space realistic rain & wet-road interaction system for Indian Roads V2.
## Raindrops track actual terrain height via get_height_at(x), terminate cleanly at the road
## (never piercing underground cross-sections), trigger splashes & expanding puddles on impact,
## emit wheel water spray, and drive smooth wet-asphalt grip reduction on the vehicle.

const MAX_DROPS := 136
const MAX_SPLASHES := 84
const MAX_SPRAY := 32

var rain_intensity: float = 0.0
var road_wetness: float = 0.0
var wind_strength: float = 1.0

var _terrain: Node = null
var _drops: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _spray: Array[Dictionary] = []
var _cam_x: float = 640.0
var _cam_y: float = 360.0
var _view_w: float = 1280.0
var _view_h: float = 720.0
var _last_cam_x: float = 640.0
var _initialized_world: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	name = "RainRoadFX"
	z_index = 4
	_rng.seed = 20261215
	_init_pools()


func _init_pools() -> void:
	_drops.clear()
	for i in range(MAX_DROPS):
		var depth_layer := 1 if (i % 3 != 0) else 0
		var spd := _rng.randf_range(860.0, 1140.0) if depth_layer == 1 else _rng.randf_range(640.0, 840.0)
		_drops.append({
			"x": _rng.randf_range(0.0, 1600.0),
			"y": _rng.randf_range(-420.0, 500.0),
			"vx": -spd * _rng.randf_range(0.14, 0.21),
			"vy": spd,
			"len": _rng.randf_range(20.0, 36.0) if depth_layer == 1 else _rng.randf_range(13.0, 22.0),
			"alpha": _rng.randf_range(0.36, 0.62) if depth_layer == 1 else _rng.randf_range(0.20, 0.36),
			"width": _rng.randf_range(1.3, 2.0) if depth_layer == 1 else _rng.randf_range(0.9, 1.3),
			"layer": depth_layer,
		})
	_splashes.clear()
	for _i in range(MAX_SPLASHES):
		_splashes.append({"active": false})
	_spray.clear()
	for _j in range(MAX_SPRAY):
		_spray.append({"active": false})


func bind_terrain(terrain: Node) -> void:
	_terrain = terrain
	_initialized_world = false
	road_wetness = 0.0
	rain_intensity = 0.0
	for s in _splashes:
		s["active"] = false
	for p in _spray:
		p["active"] = false


func _query_road_y(wx: float) -> float:
	if is_instance_valid(_terrain) and _terrain.has_method("get_height_at"):
		return float(_terrain.call("get_height_at", wx))
	return 480.0


func _spawn_splash(wx: float, wy: float, drop_alpha: float, is_heavy: bool) -> void:
	var slope := 0.0
	if is_instance_valid(_terrain) and _terrain.has_method("get_height_at"):
		var yl := _query_road_y(wx - 8.0)
		var yr := _query_road_y(wx + 8.0)
		slope = clampf(atan2(yr - yl, 16.0), -0.58, 0.58)
	for s in _splashes:
		if not bool(s["active"]):
			s["active"] = true
			s["x"] = wx
			s["y"] = wy
			s["slope"] = slope
			s["age"] = 0.0
			s["life"] = _rng.randf_range(0.20, 0.32) if is_heavy else _rng.randf_range(0.16, 0.25)
			s["max_r"] = _rng.randf_range(11.0, 17.5) if is_heavy else _rng.randf_range(7.0, 12.0)
			s["alpha"] = clampf(drop_alpha * 1.15, 0.28, 0.72)
			s["dvx1"] = _rng.randf_range(-58.0, -24.0)
			s["dvy1"] = _rng.randf_range(-108.0, -58.0)
			s["dvx2"] = _rng.randf_range(24.0, 58.0)
			s["dvy2"] = _rng.randf_range(-96.0, -48.0)
			s["dx1"] = 0.0
			s["dy1"] = 0.0
			s["dx2"] = 0.0
			s["dy2"] = 0.0
			return


func _spawn_tire_spray(wx: float, wy: float, car_vx: float) -> void:
	var dir_sign := -1.0 if car_vx >= 0.0 else 1.0
	for p in _spray:
		if not bool(p["active"]):
			p["active"] = true
			p["x"] = wx
			p["y"] = wy
			p["vx"] = dir_sign * _rng.randf_range(45.0, 130.0) + car_vx * 0.12
			p["vy"] = _rng.randf_range(-115.0, -42.0)
			p["age"] = 0.0
			p["life"] = _rng.randf_range(0.18, 0.34)
			p["r"] = _rng.randf_range(1.6, 3.2)
			return


func update_rain(delta: float, cam: Camera2D, vehicle: Node, target_rain_intensity: float, target_wind: float = 1.0) -> void:
	rain_intensity = clampf(target_rain_intensity, 0.0, 1.0)
	wind_strength = clampf(target_wind, 0.5, 2.2)

	# Build up road wetness quickly in rain, dry gradually once rain stops
	if rain_intensity > 0.03:
		road_wetness = move_toward(road_wetness, clampf(maxf(0.45, rain_intensity * 1.05), 0.0, 1.0), delta * 0.65)
	else:
		road_wetness = move_toward(road_wetness, 0.0, delta * 0.16)

	var vp_size := Vector2(1280.0, 720.0)
	if get_viewport() != null:
		vp_size = get_viewport().get_visible_rect().size
		if vp_size.x < 10.0 or vp_size.y < 10.0:
			vp_size = Vector2(1280.0, 720.0)

	var zoom_vec := Vector2.ONE
	if is_instance_valid(cam):
		zoom_vec = cam.zoom
		var sc := cam.get_screen_center_position()
		_cam_x = sc.x
		_cam_y = sc.y
	elif is_instance_valid(vehicle) and vehicle is Node2D:
		_cam_x = (vehicle as Node2D).global_position.x
		_cam_y = (vehicle as Node2D).global_position.y - 60.0

	_view_w = vp_size.x / maxf(0.25, zoom_vec.x)
	_view_h = vp_size.y / maxf(0.25, zoom_vec.y)

	var left_bound := _cam_x - _view_w * 0.62
	var right_bound := _cam_x + _view_w * 0.72
	var top_bound := _cam_y - _view_h * 0.58
	var bottom_bound := _cam_y + _view_h * 0.60

	if not _initialized_world:
		_initialized_world = true
		_last_cam_x = _cam_x
		for d in _drops:
			var sx := _rng.randf_range(left_bound, right_bound)
			var ry := _query_road_y(sx)
			d["x"] = sx
			d["y"] = _rng.randf_range(top_bound, ry - 4.0)
	elif absf(_cam_x - _last_cam_x) > _view_w * 1.4:
		# Handle camera snap / restart without waiting for drops to cross screen
		for d in _drops:
			var sx := _rng.randf_range(left_bound, right_bound)
			var ry := _query_road_y(sx)
			d["x"] = sx
			d["y"] = _rng.randf_range(top_bound, ry - 4.0)
	_last_cam_x = _cam_x

	# Apply wet road grip smoothly to vehicle without blocking controls
	if is_instance_valid(vehicle) and vehicle.has_method("set_rain_wetness"):
		vehicle.set_rain_wetness(road_wetness * 0.90)

	var active_drops := mini(MAX_DROPS, maxi(44, int(roundf(float(MAX_DROPS) * sqrt(rain_intensity))))) if rain_intensity > 0.03 else 0
	for i in range(active_drops):
		var d := _drops[i]
		var vx: float = float(d["vx"]) * wind_strength
		var vy: float = float(d["vy"])
		var nx: float = float(d["x"]) + vx * delta
		var ny: float = float(d["y"]) + vy * delta
		d["x"] = nx
		d["y"] = ny

		var road_y := _query_road_y(nx)
		if is_instance_valid(_terrain) and _terrain.has_method("is_inside_storm_gap") and bool(_terrain.call("is_inside_storm_gap", nx)):
			road_y += 95.0

		if ny >= road_y:
			# Spawn impact splash right at the road surface when inside visible horizontal window
			if nx >= _cam_x - _view_w * 0.56 and nx <= _cam_x + _view_w * 0.56:
				_spawn_splash(nx, road_y, float(d["alpha"]), int(d["layer"]) == 1)
			var rx := _rng.randf_range(left_bound, right_bound)
			d["x"] = rx
			d["y"] = top_bound - _rng.randf_range(10.0, 220.0)
		elif nx < left_bound - 120.0 or nx > right_bound + 140.0 or ny > bottom_bound + 120.0:
			var rx2 := _rng.randf_range(left_bound, right_bound)
			d["x"] = rx2
			d["y"] = top_bound - _rng.randf_range(10.0, 180.0)

	# Advance ground splashes & bouncing crown droplets
	for s in _splashes:
		if not bool(s["active"]):
			continue
		var age := float(s["age"]) + delta
		var life := float(s["life"])
		if age >= life:
			s["active"] = false
			continue
		s["age"] = age
		s["dx1"] = float(s["dx1"]) + float(s["dvx1"]) * delta
		s["dy1"] = float(s["dy1"]) + float(s["dvy1"]) * delta
		s["dvy1"] = float(s["dvy1"]) + 460.0 * delta
		s["dx2"] = float(s["dx2"]) + float(s["dvx2"]) * delta
		s["dy2"] = float(s["dy2"]) + float(s["dvy2"]) * delta
		s["dvy2"] = float(s["dvy2"]) + 460.0 * delta

	# Vehicle tire water spray when driving over wet tarmac
	if road_wetness > 0.12 and is_instance_valid(vehicle) and ("is_grounded" in vehicle) and bool(vehicle.get("is_grounded")):
		var vel: Vector2 = vehicle.get("linear_velocity") if ("linear_velocity" in vehicle) else Vector2.ZERO
		if absf(vel.x) > 55.0:
			var rw: Node2D = vehicle.get("rear_wheel") as Node2D if ("rear_wheel" in vehicle) else null
			var fw: Node2D = vehicle.get("front_wheel") as Node2D if ("front_wheel" in vehicle) else null
			if is_instance_valid(rw) and _rng.randf() < clampf(road_wetness * 0.85, 0.2, 0.85):
				var wrx := rw.global_position.x
				_spawn_tire_spray(wrx, _query_road_y(wrx) - 2.0, vel.x)
			if is_instance_valid(fw) and absf(vel.x) > 130.0 and _rng.randf() < road_wetness * 0.45:
				var wfx := fw.global_position.x
				_spawn_tire_spray(wfx, _query_road_y(wfx) - 2.0, vel.x)

	for p in _spray:
		if not bool(p["active"]):
			continue
		var page := float(p["age"]) + delta
		if page >= float(p["life"]):
			p["active"] = false
			continue
		p["age"] = page
		p["x"] = float(p["x"]) + float(p["vx"]) * delta
		p["y"] = float(p["y"]) + float(p["vy"]) * delta
		p["vy"] = float(p["vy"]) + 420.0 * delta

	visible = (rain_intensity > 0.01 or road_wetness > 0.01)
	if visible:
		queue_redraw()


func get_active_splash_count() -> int:
	var c := 0
	for s in _splashes:
		if bool(s["active"]):
			c += 1
	return c


func _draw() -> void:
	if not visible:
		return

	# 1. Wet road sheen & glistening surface puddle ribbons aligned cleanly along get_height_at(x)
	if road_wetness > 0.03 and is_instance_valid(_terrain) and _terrain.has_method("get_height_at"):
		var start_wx := floorf((_cam_x - _view_w * 0.55) / 36.0) * 36.0
		var end_wx := _cam_x + _view_w * 0.55
		var sheen_pts := PackedVector2Array()
		var wx := start_wx
		while wx <= end_wx:
			var wy := _query_road_y(wx)
			if is_instance_valid(_terrain) and _terrain.has_method("is_inside_storm_gap") and bool(_terrain.call("is_inside_storm_gap", wx)):
				if sheen_pts.size() >= 2:
					draw_polyline(sheen_pts, Color(0.68, 0.82, 0.96, road_wetness * 0.16), 5.0, true)
				sheen_pts.clear()
			else:
				sheen_pts.append(Vector2(wx, wy + 1.5))
			wx += 36.0
		if sheen_pts.size() >= 2:
			draw_polyline(sheen_pts, Color(0.68, 0.82, 0.96, road_wetness * 0.14), 4.0, true)

	# 2. World-space raindrops clipped strictly ABOVE get_height_at(x) so nothing draws through soil
	if rain_intensity > 0.03:
		var active_drops := mini(MAX_DROPS, maxi(44, int(roundf(float(MAX_DROPS) * sqrt(rain_intensity)))))
		var left_vis := _cam_x - _view_w * 0.58
		var right_vis := _cam_x + _view_w * 0.58
		var vis_gain := lerpf(0.55, 1.0, rain_intensity)
		for i in range(active_drops):
			var d := _drops[i]
			var dx: float = float(d["x"])
			if dx < left_vis or dx > right_vis:
				continue
			var tip_y: float = float(d["y"])
			var road_y := _query_road_y(dx)
			if tip_y > road_y:
				tip_y = road_y
			var dir := Vector2(float(d["vx"]) * wind_strength, float(d["vy"])).normalized()
			var tail := Vector2(dx, tip_y) - dir * float(d["len"])
			if tail.y > road_y:
				continue
			var dcol := Color(0.86, 0.94, 1.0, clampf(float(d["alpha"]) * vis_gain * 1.15, 0.22, 0.78))
			draw_line(tail, Vector2(dx, tip_y), dcol, float(d["width"]) * 1.15, true)

	# 3. Ground rain streaks (crisp upward bounce droplets; circular bubble-wave rings removed)
	for s in _splashes:
		if not bool(s["active"]):
			continue
		var age := float(s["age"])
		var life := maxf(0.01, float(s["life"]))
		var t := clampf(age / life, 0.0, 1.0)
		var fade := (1.0 - t) * (1.0 - t * 0.35)
		var sx := float(s["x"])
		var sy := float(s["y"])
		var a := float(s["alpha"]) * fade * 0.72
		var col_drop := Color(0.92, 0.97, 1.0, a)

		var p1 := Vector2(sx + float(s["dx1"]), sy + float(s["dy1"]))
		var p2 := Vector2(sx + float(s["dx2"]), sy + float(s["dy2"]))
		if p1.y <= sy + 2.0:
			draw_line(p1, Vector2(sx, sy), col_drop, 1.2, true)
		if p2.y <= sy + 2.0:
			draw_line(p2, Vector2(sx, sy), col_drop, 1.1, true)

	# 4. Tire water spray kickup in heavy wet driving
	for p in _spray:
		if not bool(p["active"]):
			continue
		var t := clampf(float(p["age"]) / maxf(0.01, float(p["life"])), 0.0, 1.0)
		var alpha := (1.0 - t) * 0.58 * road_wetness
		draw_circle(Vector2(float(p["x"]), float(p["y"])), float(p["r"]) * (1.0 - t * 0.35), Color(0.88, 0.95, 1.0, alpha))
