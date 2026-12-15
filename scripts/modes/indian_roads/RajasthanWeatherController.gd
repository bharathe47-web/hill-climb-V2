class_name RajasthanWeatherController
extends CanvasLayer

## RajasthanWeatherController: Distance-driven desert sunshine, warm haze, dusty wind & golden sunset
## for the 1,200m Jaipur -> Jaisalmer route.
## Uses smooth vertex-alpha washes, radial desert solar glow, roadside drifting dust streaks,
## and coordinated parallax lighting (no cartoon polygons, no dark monsoon storm over Thar).

const RendererScript = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
const DUST_COUNT := 84
const VIEW_W := 1280.0
const VIEW_H := 720.0

var sun_intensity: float = 0.28
var haze_intensity: float = 0.0
var dust_intensity: float = 0.0
var cloud_intensity: float = 0.45
var sunset_intensity: float = 0.0
var current_dist_m: float = 0.0

var _canvas: _RajasthanAtmosphereOverlay = null
var _dust: Array[Dictionary] = []
var _time: float = 0.0

func _init() -> void:
	layer = 0

func _ready() -> void:
	_init_particles()
	_canvas = _RajasthanAtmosphereOverlay.new()
	_canvas.name = "RajasthanAtmosphereOverlay"
	_canvas.controller = self
	add_child(_canvas)
	visible = false

func _init_particles() -> void:
	_dust.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	for i in range(DUST_COUNT):
		_dust.append({
			"x": rng.randf_range(0.0, VIEW_W),
			"y": rng.randf_range(260.0, VIEW_H - 90.0),
			"vx": -rng.randf_range(135.0, 260.0),
			"vy": rng.randf_range(-16.0, 14.0),
			"r": rng.randf_range(1.4, 2.8),
			"alpha": rng.randf_range(0.16, 0.36),
		})

func ensure_layers(parallax_bg: ParallaxBackground) -> void:
	# Clean up any legacy procedural rectangle decks so painterly ParallaxBackground art renders cleanly at full opacity
	if not is_instance_valid(parallax_bg):
		return
	for legacy_name in ["RajasthanFarLayer", "RajasthanMidLayer"]:
		var legacy := parallax_bg.get_node_or_null(legacy_name)
		if is_instance_valid(legacy):
			legacy.queue_free()

func reset_weather(
	sky_spr: Sprite2D = null,
	cloud_spr: Sprite2D = null,
	plains_spr: Sprite2D = null
) -> void:
	current_dist_m = 0.0
	sun_intensity = 0.28
	haze_intensity = 0.0
	dust_intensity = 0.0
	cloud_intensity = 0.45
	sunset_intensity = 0.0
	visible = false
	for spr in [sky_spr, cloud_spr, plains_spr]:
		if is_instance_valid(spr):
			spr.modulate = Color(1.0, 1.0, 1.0, spr.modulate.a)
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()

func update_weather(
	distance_m: float,
	delta: float,
	parallax_bg: ParallaxBackground = null,
	sky_spr: Sprite2D = null,
	cloud_spr: Sprite2D = null,
	plains_spr: Sprite2D = null
) -> void:
	_time += delta
	current_dist_m = distance_m

	# Progressive Rajasthan atmosphere (Jaipur morning -> Countryside -> Historic haze -> Desert Transition dust -> Bright Thar Sun -> Jaisalmer Sunset)
	var country_w := smoothstep(165.0, 230.0, distance_m) * (1.0 - smoothstep(380.0, 440.0, distance_m))
	var historic_w := smoothstep(380.0, 445.0, distance_m) * (1.0 - smoothstep(580.0, 640.0, distance_m))
	var trans_w := smoothstep(560.0, 635.0, distance_m) * (1.0 - smoothstep(785.0, 845.0, distance_m))
	var thar_w := smoothstep(775.0, 845.0, distance_m) * (1.0 - smoothstep(970.0, 1040.0, distance_m))

	cloud_intensity = lerpf(0.75, 0.48, smoothstep(180.0, 420.0, distance_m))
	cloud_intensity = lerpf(cloud_intensity, 0.26, smoothstep(580.0, 860.0, distance_m))
	cloud_intensity = lerpf(cloud_intensity, 0.55, smoothstep(960.0, 1100.0, distance_m))

	sun_intensity = clampf(0.26 + country_w * 0.10 + thar_w * 0.16 + historic_w * 0.08, 0.22, 0.48)
	haze_intensity = clampf(historic_w * 0.42 + trans_w * 0.62 + thar_w * 0.46, 0.0, 0.68)
	dust_intensity = clampf(trans_w * 0.72 + thar_w * 0.58 + smoothstep(980.0, 1140.0, distance_m) * 0.24, 0.0, 0.78)
	sunset_intensity = smoothstep(945.0, 1085.0, distance_m)

	visible = true

	# Coordinate subtle color grading across Sky, Clouds, Distant, and Midground (preserving alpha!)
	var sky_tint := Color.WHITE
	sky_tint = sky_tint.lerp(Color(1.03, 0.99, 0.92), haze_intensity * 0.50)
	sky_tint = sky_tint.lerp(Color(1.06, 0.90, 0.76), sunset_intensity * 0.72)

	var dist_tint := Color.WHITE
	dist_tint = dist_tint.lerp(Color(1.04, 0.98, 0.90), haze_intensity * 0.45)
	dist_tint = dist_tint.lerp(Color(1.07, 0.91, 0.77), sunset_intensity * 0.65)

	var mid_tint := Color.WHITE
	mid_tint = mid_tint.lerp(Color(1.03, 0.98, 0.92), dust_intensity * 0.35)
	mid_tint = mid_tint.lerp(Color(1.06, 0.92, 0.79), sunset_intensity * 0.60)

	if is_instance_valid(sky_spr):
		sky_spr.modulate = Color(sky_tint.r, sky_tint.g, sky_tint.b, sky_spr.modulate.a)
	if is_instance_valid(plains_spr):
		plains_spr.modulate = Color(dist_tint.r, dist_tint.g, dist_tint.b, plains_spr.modulate.a)
	if is_instance_valid(cloud_spr):
		var c_tint := Color.WHITE.lerp(Color(1.05, 0.88, 0.74), sunset_intensity * 0.78)
		cloud_spr.modulate = Color(c_tint.r, c_tint.g, c_tint.b, clampf(cloud_intensity + 0.22, 0.30, 0.94))
	if is_instance_valid(parallax_bg):
		ensure_layers(parallax_bg)
		var m_spr := parallax_bg.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
		if is_instance_valid(m_spr):
			m_spr.modulate = Color(mid_tint.r, mid_tint.g, mid_tint.b, m_spr.modulate.a)

	if dust_intensity > 0.01:
		var dcount := int(roundf(float(DUST_COUNT) * dust_intensity))
		for i in range(mini(dcount, _dust.size())):
			var d: Dictionary = _dust[i]
			var nx := float(d["x"]) + float(d["vx"]) * delta
			var ny := float(d["y"]) + (float(d["vy"]) + sin(_time * 2.3 + float(i)) * 8.0) * delta
			if nx < -24.0:
				nx += VIEW_W + 48.0
			if ny < 240.0:
				ny = VIEW_H - 105.0
			elif ny > VIEW_H - 90.0:
				ny = 260.0
			d["x"] = nx
			d["y"] = ny

	if is_instance_valid(_canvas):
		_canvas.queue_redraw()


class _RajasthanAtmosphereOverlay extends Node2D:
	var controller: RajasthanWeatherController = null

	func _draw() -> void:
		if controller == null:
			return
		var vp := get_viewport().get_visible_rect().size
		if vp.x < 10.0 or vp.y < 10.0:
			return
		var hi := controller.haze_intensity
		var di := controller.dust_intensity
		var si := controller.sunset_intensity
		var sun_i := controller.sun_intensity

		# 1. Warm Radial Desert Sunlight (soft radial glow texture, zero hard circular ring)
		var glow_tex := RendererScript.get_soft_glow_texture()
		var sun_col := Color(1.0, 0.94, 0.76).lerp(Color(1.0, 0.72, 0.38), si)
		var sun_pos := Vector2(vp.x * (0.76 - 0.14 * si), vp.y * (0.17 + 0.11 * si))
		var pulse := 1.0 + 0.04 * sin(controller._time * 1.1)
		var sun_r := vp.x * 0.28 * pulse
		var sun_a := clampf(sun_i * 0.24 + si * 0.18, 0.0, 0.26)
		if glow_tex:
			draw_texture_rect(glow_tex, Rect2(sun_pos - Vector2(sun_r, sun_r), Vector2(sun_r * 2.0, sun_r * 2.0)), false, Color(sun_col.r, sun_col.g, sun_col.b, sun_a * 0.55))
			var core_r := sun_r * 0.45
			draw_texture_rect(glow_tex, Rect2(sun_pos - Vector2(core_r, core_r), Vector2(core_r * 2.0, core_r * 2.0)), false, Color(sun_col.r, sun_col.g, sun_col.b, sun_a * 0.65))

		# 2. Smooth Golden-Amber Sunset Wash (vertex-alpha faded cleanly top & bottom)
		if si > 0.02:
			var s_top := vp.y * 0.16
			var s_mid := vp.y * 0.48
			var s_bot := vp.y * 0.80
			var gw := Color(1.0, 0.66, 0.30, si * 0.18)
			var g0 := Color(1.0, 0.66, 0.30, 0.0)
			draw_polygon(
				PackedVector2Array([Vector2(0, s_top), Vector2(vp.x, s_top), Vector2(vp.x, s_mid), Vector2(0, s_mid)]),
				PackedColorArray([g0, g0, gw, gw])
			)
			draw_polygon(
				PackedVector2Array([Vector2(0, s_mid), Vector2(vp.x, s_mid), Vector2(vp.x, s_bot), Vector2(0, s_bot)]),
				PackedColorArray([gw, gw, g0, g0])
			)

		# 3. Soft Desert Horizon Heat Haze (vertex-alpha faded cleanly above and below horizon)
		if hi > 0.02:
			var h_top := vp.y * 0.28
			var h_mid := vp.y * 0.56
			var h_bot := vp.y * 0.82
			var hc := Color(0.98, 0.87, 0.66, hi * 0.15)
			var ht := Color(0.98, 0.87, 0.66, 0.0)
			draw_polygon(
				PackedVector2Array([Vector2(0, h_top), Vector2(vp.x, h_top), Vector2(vp.x, h_mid), Vector2(0, h_mid)]),
				PackedColorArray([ht, ht, hc, hc])
			)
			draw_polygon(
				PackedVector2Array([Vector2(0, h_mid), Vector2(vp.x, h_mid), Vector2(vp.x, h_bot), Vector2(0, h_bot)]),
				PackedColorArray([hc, hc, ht, ht])
			)

		# 4. Windblown Fine Golden Sand & Dust Streaks Near Road
		if di > 0.02:
			var dcount := int(roundf(float(controller._dust.size()) * di))
			for i in range(mini(dcount, controller._dust.size())):
				var d: Dictionary = controller._dust[i]
				var pos := Vector2(fposmod(float(d["x"]), vp.x + 20.0), clampf(float(d["y"]), vp.y * 0.34, vp.y * 0.88))
				var d_col := Color(0.96, 0.82, 0.54, clampf(float(d["alpha"]) * di * 1.25, 0.0, 0.52))
				draw_circle(pos, float(d["r"]), d_col)
				draw_line(pos, pos + Vector2(18.0, 1.5), Color(d_col.r, d_col.g, d_col.b, d_col.a * 0.45), 1.3, true)
