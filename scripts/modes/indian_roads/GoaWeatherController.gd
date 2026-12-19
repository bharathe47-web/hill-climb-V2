class_name GoaWeatherController
extends CanvasLayer

## GoaWeatherController: Distance-driven regional weather & atmospheric lighting for Goa (0-1200m).
## - North Goa (0-310m): Bright tropical coastal daylight, crisp white cumulus clouds & sun bloom
## - Central Goa (310-620m): Warm afternoon coastal & Mandovi river urban haze
## - East Goa (620-900m): Western Ghats rainforest humidity, monsoon cloud deck, drifting mist & gentle rain near Dudhsagar
## - South Goa (900-1200m): Clearing golden coastal light, warm sunset glow & Arabian Sea horizon shimmer

const RendererScript = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
const MONSOON_CLOUDS_PATH := "res://assets/backgrounds/goa/sky/clouds_goa_monsoon.png"

var _overlay: Node2D = null
var _time: float = 0.0
var _dist_m: float = 0.0

var _sunlight_intensity: float = 0.25
var _haze_intensity: float = 0.0
var _monsoon_cloud_alpha: float = 0.0
var _mist_intensity: float = 0.0
var _rain_intensity: float = 0.0
var _sunset_intensity: float = 0.0
var _rain_drops: Array[Dictionary] = []
var suppress_screen_rain_streaks: bool = false

func get_rain_intensity() -> float:
	return clampf(_rain_intensity, 0.0, 1.0)

func _init() -> void:
	layer = 0

func _ready() -> void:
	_overlay = Node2D.new()
	_overlay.name = "GoaWeatherOverlay"
	_overlay.draw.connect(_draw_weather)
	add_child(_overlay)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261203
	_rain_drops.clear()
	for i in range(60):
		_rain_drops.append({
			"x": rng.randf_range(0.0, 1400.0),
			"y": rng.randf_range(0.0, 800.0),
			"len": rng.randf_range(16.0, 32.0),
			"speed": rng.randf_range(680.0, 920.0),
		})

func ensure_cloud_layer(parallax_bg: ParallaxBackground) -> void:
	if not is_instance_valid(parallax_bg):
		return
	var cloud_layer: ParallaxLayer = parallax_bg.get_node_or_null("GoaMonsoonCloudLayer")
	if cloud_layer != null:
		return
	if not ResourceLoader.exists(MONSOON_CLOUDS_PATH):
		return
	var tex := load(MONSOON_CLOUDS_PATH) as Texture2D
	if tex == null:
		return
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	cloud_layer = ParallaxLayer.new()
	cloud_layer.name = "GoaMonsoonCloudLayer"
	cloud_layer.motion_scale = Vector2(0.075, 0.0)
	cloud_layer.motion_mirroring = Vector2(w, 0.0)
	var spr := Sprite2D.new()
	spr.name = "MonsoonCloudsSprite"
	spr.texture = tex
	spr.position = Vector2(w * 0.5, 30.0 + h * 0.5)
	spr.modulate = Color(0.95, 0.97, 1.0, 0.0)
	cloud_layer.add_child(spr)
	parallax_bg.add_child(cloud_layer)
	if parallax_bg.get_child_count() > 2:
		parallax_bg.move_child(cloud_layer, 2)

func reset_weather(sky_spr: Sprite2D, cloud_spr: Sprite2D, plains_spr: Sprite2D, mid_spr: Sprite2D) -> void:
	_dist_m = 0.0
	_sunlight_intensity = 0.25
	_haze_intensity = 0.0
	_monsoon_cloud_alpha = 0.0
	_mist_intensity = 0.0
	_rain_intensity = 0.0
	_sunset_intensity = 0.0
	visible = false
	for spr in [sky_spr, cloud_spr, plains_spr, mid_spr]:
		if is_instance_valid(spr):
			spr.modulate = Color(1.0, 1.0, 1.0, spr.modulate.a)

func update_weather(
	dist_m: float,
	delta: float,
	parallax_bg: ParallaxBackground,
	sky_spr: Sprite2D,
	cloud_spr: Sprite2D,
	plains_spr: Sprite2D,
	mid_spr: Sprite2D
) -> void:
	_dist_m = dist_m
	_time += delta
	visible = true

	# Smoothly blended weather targets across the 4 Goa regions (0 -> 1200m)
	# North Goa (0-310): bright tropical sunlight
	var north_w := 1.0 - smoothstep(260.0, 340.0, dist_m)
	# Central Goa (310-620): warm urban + Mandovi coastal haze
	var central_in := smoothstep(275.0, 345.0, dist_m)
	var central_out := 1.0 - smoothstep(575.0, 645.0, dist_m)
	var central_w := clampf(central_in * central_out, 0.0, 1.0)
	# East Goa (620-900): Western Ghats lush cloud cover, forest mist & Dudhsagar drizzle
	var east_in := smoothstep(585.0, 650.0, dist_m)
	var east_out := 1.0 - smoothstep(865.0, 935.0, dist_m)
	var east_w := clampf(east_in * east_out, 0.0, 1.0)
	var falls_w := clampf(smoothstep(710.0, 775.0, dist_m) * (1.0 - smoothstep(855.0, 895.0, dist_m)), 0.0, 1.0)
	# South Goa (900-1200): coastal sunset & sea shimmer
	var south_w := smoothstep(875.0, 945.0, dist_m)

	var target_sunlight := clampf(north_w * 0.30 + central_w * 0.14 + south_w * 0.18, 0.0, 0.35)
	var target_haze := clampf(central_w * 0.48 + east_w * 0.12 + south_w * 0.10, 0.0, 0.6)
	var target_monsoon_clouds := clampf(east_w * 0.85, 0.0, 0.90)
	var target_mist := clampf(east_w * 0.72 + falls_w * 0.28, 0.0, 0.95)
	var target_rain := clampf(falls_w * 0.65, 0.0, 0.70)
	var target_sunset := clampf(south_w * 0.88, 0.0, 0.92)

	var k := clampf(delta * 2.2, 0.0, 1.0)
	_sunlight_intensity = lerpf(_sunlight_intensity, target_sunlight, k)
	_haze_intensity = lerpf(_haze_intensity, target_haze, k)
	_monsoon_cloud_alpha = lerpf(_monsoon_cloud_alpha, target_monsoon_clouds, k)
	_mist_intensity = lerpf(_mist_intensity, target_mist, k)
	_rain_intensity = lerpf(_rain_intensity, target_rain, k)
	_sunset_intensity = lerpf(_sunset_intensity, target_sunset, k)

	# Coordinate parallax color grading while preserving alpha for zone crossfade tweens
	var base_sky := Color(1.0, 1.0, 1.0)
	base_sky = base_sky.lerp(Color(1.03, 1.01, 0.97), central_w * 0.5)
	base_sky = base_sky.lerp(Color(0.84, 0.90, 0.93), east_w * 0.85)
	base_sky = base_sky.lerp(Color(1.06, 0.92, 0.80), _sunset_intensity * 0.80)

	var dist_tint := Color(1.0, 1.0, 1.0)
	dist_tint = dist_tint.lerp(Color(1.02, 0.99, 0.93), central_w * 0.6)
	dist_tint = dist_tint.lerp(Color(0.82, 0.91, 0.88), east_w * 0.75)
	dist_tint = dist_tint.lerp(Color(1.07, 0.92, 0.80), _sunset_intensity * 0.72)

	var mid_tint := Color(1.0, 1.0, 1.0)
	mid_tint = mid_tint.lerp(Color(1.02, 1.00, 0.96), central_w * 0.45)
	mid_tint = mid_tint.lerp(Color(0.88, 0.94, 0.89), east_w * 0.60)
	mid_tint = mid_tint.lerp(Color(1.05, 0.93, 0.83), _sunset_intensity * 0.62)

	if is_instance_valid(sky_spr):
		sky_spr.modulate = Color(base_sky.r, base_sky.g, base_sky.b, sky_spr.modulate.a)
	if is_instance_valid(plains_spr):
		plains_spr.modulate = Color(dist_tint.r, dist_tint.g, dist_tint.b, plains_spr.modulate.a)
	if is_instance_valid(mid_spr):
		mid_spr.modulate = Color(mid_tint.r, mid_tint.g, mid_tint.b, mid_spr.modulate.a)
	if is_instance_valid(cloud_spr):
		var ct := Color(1.0, 1.0, 1.0).lerp(Color(1.06, 0.90, 0.78), _sunset_intensity * 0.75)
		cloud_spr.modulate = Color(ct.r, ct.g, ct.b, clampf(0.92 - east_w * 0.45, 0.35, 0.96))

	if is_instance_valid(parallax_bg):
		var m_layer: ParallaxLayer = parallax_bg.get_node_or_null("GoaMonsoonCloudLayer")
		if is_instance_valid(m_layer):
			var m_spr: Sprite2D = m_layer.get_node_or_null("MonsoonCloudsSprite")
			if is_instance_valid(m_spr):
				m_spr.modulate.a = _monsoon_cloud_alpha
				m_layer.visible = _monsoon_cloud_alpha > 0.02

	if _rain_intensity > 0.02:
		for drop in _rain_drops:
			var spd := float(drop["speed"]) * delta
			drop["x"] = fposmod(float(drop["x"]) - spd * 0.22, 1400.0)
			drop["y"] = fposmod(float(drop["y"]) + spd, 800.0)

	if is_instance_valid(_overlay):
		_overlay.queue_redraw()

func _draw_weather() -> void:
	if not is_instance_valid(_overlay):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		return

	# 1. Soft tropical top-right coastal sun warmth (radial glow texture, zero hard ring seams)
	if _sunlight_intensity > 0.02 or _sunset_intensity > 0.05:
		var glow_tex := RendererScript.get_soft_glow_texture()
		var sun_c := Color(1.0, 0.95, 0.80).lerp(Color(1.0, 0.74, 0.42), _sunset_intensity)
		var sun_pos := Vector2(vp.x * (0.80 - 0.10 * _sunset_intensity), vp.y * (0.16 + 0.10 * _sunset_intensity))
		var pulse := 1.0 + 0.05 * sin(_time * 1.4)
		var r_outer := vp.x * 0.30 * pulse
		var a_base := clampf((_sunlight_intensity * 0.20 + _sunset_intensity * 0.24), 0.0, 0.28)
		if glow_tex:
			_overlay.draw_texture_rect(glow_tex, Rect2(sun_pos - Vector2(r_outer, r_outer), Vector2(r_outer * 2.0, r_outer * 2.0)), false, Color(sun_c.r, sun_c.g, sun_c.b, a_base * 0.55))
			var r_core := r_outer * 0.48
			_overlay.draw_texture_rect(glow_tex, Rect2(sun_pos - Vector2(r_core, r_core), Vector2(r_core * 2.0, r_core * 2.0)), false, Color(sun_c.r, sun_c.g, sun_c.b, a_base * 0.65))

	# 2. Central Goa / coastal warm Mandovi haze (smooth vertical fade)
	if _haze_intensity > 0.02:
		var top_y := vp.y * 0.24
		var mid_y := vp.y * 0.56
		var bot_y := vp.y * 0.84
		var hc := Color(0.95, 0.91, 0.80, _haze_intensity * 0.14)
		var ht := Color(0.95, 0.91, 0.80, 0.0)
		_overlay.draw_polygon(
			PackedVector2Array([Vector2(0, top_y), Vector2(vp.x, top_y), Vector2(vp.x, mid_y), Vector2(0, mid_y)]),
			PackedColorArray([ht, ht, hc, hc])
		)
		_overlay.draw_polygon(
			PackedVector2Array([Vector2(0, mid_y), Vector2(vp.x, mid_y), Vector2(vp.x, bot_y), Vector2(0, bot_y)]),
			PackedColorArray([hc, hc, ht, ht])
		)

	# 3. East Goa Western Ghats drifting valley mist bands (zero hard seams)
	if _mist_intensity > 0.02:
		for i in range(3):
			var band_y := vp.y * (0.38 + float(i) * 0.13) + sin(_time * 0.55 + float(i) * 1.6) * 8.0
			var half_h := 56.0 + float(i) * 16.0
			var ma := _mist_intensity * (0.14 - float(i) * 0.025)
			var mc := Color(0.88, 0.95, 0.93, ma)
			var mt := Color(0.88, 0.95, 0.93, 0.0)
			_overlay.draw_polygon(
				PackedVector2Array([Vector2(0, band_y - half_h), Vector2(vp.x, band_y - half_h), Vector2(vp.x, band_y), Vector2(0, band_y)]),
				PackedColorArray([mt, mt, mc, mc])
			)
			_overlay.draw_polygon(
				PackedVector2Array([Vector2(0, band_y), Vector2(vp.x, band_y), Vector2(vp.x, band_y + half_h), Vector2(0, band_y + half_h)]),
				PackedColorArray([mc, mc, mt, mt])
			)

	# 4. East Goa gentle monsoon rain around Dudhsagar Falls (skipped when world-space RainRoadFX is active)
	if _rain_intensity > 0.03 and not suppress_screen_rain_streaks:
		var count := int(round(_rain_drops.size() * _rain_intensity))
		var rcol := Color(0.84, 0.93, 0.98, _rain_intensity * 0.34)
		for idx in range(mini(count, _rain_drops.size())):
			var d := _rain_drops[idx]
			var sx := fposmod(float(d["x"]), vp.x + 80.0) - 20.0
			var sy := fposmod(float(d["y"]), vp.y + 80.0) - 40.0
			var l := float(d["len"])
			_overlay.draw_line(Vector2(sx, sy), Vector2(sx - l * 0.22, sy + l), rcol, 1.3, true)

	# 5. South Goa Palolem warm sunset horizon wash & coastal shimmer
	if _sunset_intensity > 0.02:
		var s_top := vp.y * 0.20
		var s_mid := vp.y * 0.52
		var s_bot := vp.y * 0.82
		var gw := Color(1.0, 0.68, 0.34, _sunset_intensity * 0.16)
		var g0 := Color(1.0, 0.68, 0.34, 0.0)
		_overlay.draw_polygon(
			PackedVector2Array([Vector2(0, s_top), Vector2(vp.x, s_top), Vector2(vp.x, s_mid), Vector2(0, s_mid)]),
			PackedColorArray([g0, g0, gw, gw])
		)
		_overlay.draw_polygon(
			PackedVector2Array([Vector2(0, s_mid), Vector2(vp.x, s_mid), Vector2(vp.x, s_bot), Vector2(0, s_bot)]),
			PackedColorArray([gw, gw, g0, g0])
		)
