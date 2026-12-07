class_name GujaratWeatherController
extends CanvasLayer

## GujaratWeatherController: Distance-driven weather & lighting director for Gujarat
## (Ahmedabad -> Saurashtra Countryside -> Semi-Arid Plains -> Little Rann -> Great Rann of Kutch).
## Synchronizes sky, volumetric clouds, distant/midground illustrated layers, heat haze,
## dusty wind particles, dark passing rain clouds + showers + puddles, and golden-hour sunset.

const MOTE_COUNT := 65
const RAIN_COUNT := 84
const VIEW_W := 1280.0
const VIEW_H := 720.0

var cloud_intensity: float = 0.0
var dust_intensity: float = 0.0
var light_rain_intensity: float = 0.0
var sunset_intensity: float = 0.0
var current_dist_m: float = 0.0

var _canvas: _GujaratAtmosphereOverlay = null
var _motes: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _time: float = 0.0


func _init() -> void:
	layer = 0


func _ready() -> void:
	_init_particles()
	_canvas = _GujaratAtmosphereOverlay.new()
	_canvas.name = "GujaratAtmosphereOverlay"
	_canvas.controller = self
	add_child(_canvas)
	visible = false


func _init_particles() -> void:
	_motes.clear()
	_drops.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	for i in range(MOTE_COUNT):
		_motes.append({
			"x": rng.randf_range(0.0, VIEW_W),
			"y": rng.randf_range(210.0, VIEW_H - 95.0),
			"vx": -rng.randf_range(120.0, 230.0),
			"vy": rng.randf_range(-10.0, 14.0),
			"r": rng.randf_range(1.4, 2.8),
			"alpha": rng.randf_range(0.22, 0.44),
		})
	for i in range(RAIN_COUNT):
		var spd := rng.randf_range(540.0, 800.0)
		_drops.append({
			"x": rng.randf_range(0.0, VIEW_W + 140.0),
			"y": rng.randf_range(0.0, VIEW_H),
			"len": rng.randf_range(15.0, 28.0),
			"vy": spd,
			"vx": -spd * rng.randf_range(0.15, 0.22),
			"alpha": rng.randf_range(0.30, 0.52),
			"width": rng.randf_range(1.2, 1.8),
		})


func ensure_rann_layer(parallax_bg: ParallaxBackground) -> void:
	# Legacy procedural rectangle layers removed in favor of high-detail illustrated PNG layers.
	if not is_instance_valid(parallax_bg):
		return
	for old_name in ["GujaratFarLayer", "GujaratMidLayer"]:
		var old_l := parallax_bg.get_node_or_null(old_name)
		if is_instance_valid(old_l):
			old_l.queue_free()


func reset_weather(
	sky_spr: Sprite2D = null,
	cloud_spr: Sprite2D = null,
	plains_spr: Sprite2D = null,
	mid_spr: Sprite2D = null
) -> void:
	current_dist_m = 0.0
	cloud_intensity = 0.0
	dust_intensity = 0.0
	light_rain_intensity = 0.0
	sunset_intensity = 0.0
	visible = false
	for spr in [sky_spr, cloud_spr, plains_spr, mid_spr]:
		if is_instance_valid(spr):
			spr.modulate = Color.WHITE
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()


func update_weather(
	distance_m: float,
	delta: float,
	parallax_bg: ParallaxBackground = null,
	sky_spr: Sprite2D = null,
	cloud_spr: Sprite2D = null,
	plains_spr: Sprite2D = null,
	mid_spr: Sprite2D = null
) -> void:
	_time += delta
	current_dist_m = distance_m

	# Distance-driven Gujarat weather stages across 1150m:
	# 0-220m (Ahmedabad): Clear sunny daylight
	# 220-480m (Saurashtra): Cloudy + tranquil warm farmland light
	# 480-760m (Semi-Arid): Hot dry weather, horizon heat haze & dust gusts
	# 760-915m (Little Rann): Overcast rain clouds, passing rainfall & wet sheen
	# 915-1150m (Great Rann): Golden-hour sunset over white salt desert & Bhungas
	cloud_intensity = smoothstep(200.0, 275.0, distance_m) * (1.0 - smoothstep(450.0, 520.0, distance_m) * 0.45)

	var dust_in := smoothstep(465.0, 550.0, distance_m)
	var dust_out := 1.0 - smoothstep(735.0, 795.0, distance_m)
	dust_intensity = dust_in * dust_out * 0.92

	var rain_in := smoothstep(760.0, 805.0, distance_m)
	var rain_out := 1.0 - smoothstep(880.0, 925.0, distance_m)
	light_rain_intensity = rain_in * rain_out * 0.85

	sunset_intensity = smoothstep(920.0, 1025.0, distance_m)

	var active := (
		cloud_intensity > 0.01 or dust_intensity > 0.01
		or light_rain_intensity > 0.01 or sunset_intensity > 0.01
	)
	visible = active

	# Coordinated sky, clouds, and landscape color grading (preserving alpha for crossfade tweens)
	var sky_col := Color.WHITE
	var cloud_col := Color.WHITE
	var land_col := Color.WHITE

	if cloud_intensity > 0.01:
		sky_col = sky_col.lerp(Color(0.92, 0.96, 1.0), cloud_intensity * 0.35)
		cloud_col = cloud_col.lerp(Color(0.94, 0.95, 0.98), cloud_intensity * 0.45)

	if dust_intensity > 0.01:
		sky_col = sky_col.lerp(Color(1.0, 0.92, 0.78), dust_intensity * 0.48)
		cloud_col = cloud_col.lerp(Color(0.98, 0.90, 0.76), dust_intensity * 0.50)
		land_col = land_col.lerp(Color(1.0, 0.93, 0.82), dust_intensity * 0.30)

	if light_rain_intensity > 0.01:
		sky_col = sky_col.lerp(Color(0.56, 0.64, 0.75), light_rain_intensity * 0.88)
		cloud_col = cloud_col.lerp(Color(0.45, 0.50, 0.58), light_rain_intensity * 0.95)
		land_col = land_col.lerp(Color(0.76, 0.82, 0.88), light_rain_intensity * 0.65)

	if sunset_intensity > 0.01:
		sky_col = sky_col.lerp(Color(1.0, 0.74, 0.50), sunset_intensity * 0.88)
		cloud_col = cloud_col.lerp(Color(1.0, 0.78, 0.58), sunset_intensity * 0.85)
		land_col = land_col.lerp(Color(1.0, 0.90, 0.78), sunset_intensity * 0.55)

	if is_instance_valid(sky_spr):
		sky_spr.modulate = Color(sky_col.r, sky_col.g, sky_col.b, sky_spr.modulate.a)
	if is_instance_valid(cloud_spr):
		cloud_spr.modulate = Color(cloud_col.r, cloud_col.g, cloud_col.b, cloud_spr.modulate.a)
	if is_instance_valid(plains_spr):
		plains_spr.modulate = Color(land_col.r, land_col.g, land_col.b, plains_spr.modulate.a)
	if is_instance_valid(mid_spr):
		mid_spr.modulate = Color(land_col.r, land_col.g, land_col.b, mid_spr.modulate.a)

	if is_instance_valid(parallax_bg):
		ensure_rann_layer(parallax_bg)

	if dust_intensity > 0.01:
		var count := int(roundf(float(MOTE_COUNT) * dust_intensity))
		for i in range(count):
			var m: Dictionary = _motes[i]
			var nx := float(m["x"]) + float(m["vx"]) * delta
			var ny := float(m["y"]) + (float(m["vy"]) + sin(_time * 2.3 + float(i)) * 9.0) * delta
			if nx < -20.0:
				nx += VIEW_W + 40.0
			if ny < 180.0:
				ny = VIEW_H - 120.0
			elif ny > VIEW_H - 95.0:
				ny = 200.0
			m["x"] = nx
			m["y"] = ny

	if light_rain_intensity > 0.01:
		var rcount := int(roundf(float(RAIN_COUNT) * light_rain_intensity))
		for i in range(rcount):
			var d: Dictionary = _drops[i]
			var rx := float(d["x"]) + float(d["vx"]) * delta
			var ry := float(d["y"]) + float(d["vy"]) * delta
			if ry > VIEW_H + 30.0 or rx < -40.0:
				ry = -20.0 - fmod(ry, 30.0)
				rx = fmod(rx + VIEW_W + 180.0, VIEW_W + 140.0)
			d["x"] = rx
			d["y"] = ry

	if is_instance_valid(_canvas):
		_canvas.queue_redraw()


class _GujaratAtmosphereOverlay extends Node2D:
	var controller: GujaratWeatherController = null

	func _draw() -> void:
		if controller == null:
			return
		var ci := controller.cloud_intensity
		var di := controller.dust_intensity
		var ri := controller.light_rain_intensity
		var si := controller.sunset_intensity
		var t := controller._time

		# Cloudy sky soft atmospheric veil (smooth gradient with zero hard bottom edge)
		if ci > 0.01:
			draw_polygon(
				PackedVector2Array([Vector2(0.0, 0.0), Vector2(VIEW_W, 0.0), Vector2(VIEW_W, 280.0), Vector2(0.0, 280.0)]),
				PackedColorArray([
					Color(0.86, 0.90, 0.95, ci * 0.10), Color(0.86, 0.90, 0.95, ci * 0.10),
					Color(0.86, 0.90, 0.95, 0.0), Color(0.86, 0.90, 0.95, 0.0)
				])
			)

		# Hot dry weather: horizon shimmer bands & dusty wind streaks
		if di > 0.01:
			draw_polygon(
				PackedVector2Array([Vector2(0.0, 140.0), Vector2(VIEW_W, 140.0), Vector2(VIEW_W, 440.0), Vector2(0.0, 440.0)]),
				PackedColorArray([
					Color(0.92, 0.78, 0.54, 0.0), Color(0.92, 0.78, 0.54, 0.0),
					Color(0.92, 0.78, 0.54, di * 0.14), Color(0.92, 0.78, 0.54, di * 0.14)
				])
			)
			for hi in range(3):
				var hy := 320.0 + float(hi) * 28.0 + sin(t * 2.5 + float(hi)) * 3.0
				draw_rect(Rect2(0.0, hy, VIEW_W, 9.0), Color(1.0, 0.88, 0.64, di * 0.05))
			var count := int(roundf(float(controller._motes.size()) * di))
			for i in range(count):
				var m: Dictionary = controller._motes[i]
				var pos := Vector2(float(m["x"]), float(m["y"]))
				var col := Color(0.94, 0.84, 0.64, clampf(float(m["alpha"]) * di * 1.3, 0.0, 0.60))
				draw_circle(pos, float(m["r"]), col)
				draw_line(pos, pos + Vector2(18.0, 1.5), Color(col.r, col.g, col.b, col.a * 0.55), 1.4, true)

		# Overcast rainy weather: dark monsoon mist, crisp diagonal rain & road splash ticks
		if ri > 0.01:
			draw_rect(Rect2(0.0, 0.0, VIEW_W, VIEW_H), Color(0.20, 0.27, 0.36, ri * 0.16))
			draw_polygon(
				PackedVector2Array([Vector2(0.0, 190.0), Vector2(VIEW_W, 190.0), Vector2(VIEW_W, 430.0), Vector2(0.0, 430.0)]),
				PackedColorArray([
					Color(0.68, 0.74, 0.82, 0.0), Color(0.68, 0.74, 0.82, 0.0),
					Color(0.68, 0.74, 0.82, ri * 0.08), Color(0.68, 0.74, 0.82, ri * 0.08)
				])
			)
			var rcount := int(roundf(float(controller._drops.size()) * ri))
			for i in range(rcount):
				var d: Dictionary = controller._drops[i]
				var p1 := Vector2(float(d["x"]), float(d["y"]))
				var dir := Vector2(float(d["vx"]), float(d["vy"])).normalized()
				var p2 := p1 - dir * float(d["len"])
				draw_line(p1, p2, Color(0.88, 0.93, 0.99, float(d["alpha"]) * ri), float(d["width"]), true)

		# Golden-hour sunset glow over the White Rann salt flats (seamless smooth vertical falloff)
		if si > 0.01:
			draw_polygon(
				PackedVector2Array([Vector2(0.0, 0.0), Vector2(VIEW_W, 0.0), Vector2(VIEW_W, 385.0), Vector2(0.0, 385.0)]),
				PackedColorArray([
					Color(0.98, 0.56, 0.24, si * 0.22), Color(0.98, 0.56, 0.24, si * 0.22),
					Color(1.0, 0.78, 0.44, 0.0), Color(1.0, 0.78, 0.44, 0.0)
				])
			)
			draw_polygon(
				PackedVector2Array([Vector2(0.0, 160.0), Vector2(VIEW_W, 160.0), Vector2(VIEW_W, 420.0), Vector2(0.0, 420.0)]),
				PackedColorArray([
					Color(1.0, 0.76, 0.42, 0.0), Color(1.0, 0.76, 0.42, 0.0),
					Color(1.0, 0.82, 0.50, si * 0.14), Color(1.0, 0.82, 0.50, si * 0.14)
				])
			)
