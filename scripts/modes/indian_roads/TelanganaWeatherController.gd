class_name TelanganaWeatherController
extends CanvasLayer

## TelanganaWeatherController: Distance-driven Hyderabad & Deccan atmosphere director (0-1000m).
## Coordinates warm Old City morning light & haze, passing mid-city overcast clouds,
## Hussain Sagar clear afternoon shimmer, dry Deccan plateau dust motes, and Golconda sunset glow.
## Synchronizes sky/cloud/horizon modulation plus reversible SunsetCloudLayer crossfade.

const RendererScript = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
const DUST_COUNT := 64
const VIEW_W := 1280.0
const VIEW_H := 720.0
const CLOUD_TILE_W := 1280.0
const SUNSET_CLOUDS_PATH := "res://assets/backgrounds/telangana/sky/clouds_hyd_sunset.png"

var sun_intensity: float = 0.35
var haze_intensity: float = 0.25
var overcast_intensity: float = 0.0
var sunset_intensity: float = 0.0
var dust_intensity: float = 0.0

var _overlay: _DeccanWeatherOverlay = null
var _sunset_cloud_layer: ParallaxLayer = null
var _sunset_cloud_sprite: Sprite2D = null
var _dust_motes: Array[Dictionary] = []
var _time: float = 0.0
var _cloud_drift_px: float = 0.0


func _init() -> void:
	layer = 0


func _ready() -> void:
	_init_dust()
	_overlay = _DeccanWeatherOverlay.new()
	_overlay.name = "TelanganaWeatherOverlay"
	_overlay.controller = self
	add_child(_overlay)
	visible = false


func _init_dust() -> void:
	_dust_motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	for i in range(DUST_COUNT):
		_dust_motes.append({
			"x": rng.randf_range(0.0, VIEW_W),
			"y": rng.randf_range(260.0, VIEW_H - 90.0),
			"vx": -rng.randf_range(24.0, 58.0),
			"vy": rng.randf_range(-6.0, 6.0),
			"rad": rng.randf_range(1.3, 2.8),
			"alpha": rng.randf_range(0.16, 0.38),
		})


func ensure_cloud_layer(parallax_bg: ParallaxBackground) -> void:
	if not is_instance_valid(parallax_bg):
		return
	if is_instance_valid(_sunset_cloud_layer) and _sunset_cloud_layer.get_parent() == parallax_bg:
		return

	var existing := parallax_bg.get_node_or_null("TelanganaSunsetCloudLayer") as ParallaxLayer
	if is_instance_valid(existing):
		_sunset_cloud_layer = existing
		_sunset_cloud_sprite = existing.get_node_or_null("SunsetCloudSprite") as Sprite2D
		if is_instance_valid(_sunset_cloud_sprite):
			return
		existing.queue_free()

	_sunset_cloud_layer = ParallaxLayer.new()
	_sunset_cloud_layer.name = "TelanganaSunsetCloudLayer"
	_sunset_cloud_layer.motion_scale = Vector2(0.05, 0.0)
	_sunset_cloud_layer.motion_mirroring = Vector2(CLOUD_TILE_W, 0.0)

	var tex: Texture2D = load(SUNSET_CLOUDS_PATH) as Texture2D if ResourceLoader.exists(SUNSET_CLOUDS_PATH) else null
	_sunset_cloud_sprite = Sprite2D.new()
	_sunset_cloud_sprite.name = "SunsetCloudSprite"
	if tex:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		_sunset_cloud_sprite.texture = tex
		_sunset_cloud_sprite.position = Vector2(tw * 0.5, 36.0 + th * 0.5)
		_sunset_cloud_layer.motion_mirroring = Vector2(tw, 0.0)
	_sunset_cloud_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_sunset_cloud_layer.add_child(_sunset_cloud_sprite)
	_sunset_cloud_layer.visible = false
	parallax_bg.add_child(_sunset_cloud_layer)

	var clouds_layer := parallax_bg.get_node_or_null("CloudsLayer")
	if is_instance_valid(clouds_layer):
		parallax_bg.move_child(_sunset_cloud_layer, clouds_layer.get_index() + 1)
	else:
		parallax_bg.move_child(_sunset_cloud_layer, mini(2, parallax_bg.get_child_count() - 1))


func reset_weather(sky_sprite: Sprite2D, clouds_sprite: Sprite2D, dist_sprite: Sprite2D, mid_sprite: Sprite2D) -> void:
	sun_intensity = 0.35
	haze_intensity = 0.25
	overcast_intensity = 0.0
	sunset_intensity = 0.0
	dust_intensity = 0.0
	_cloud_drift_px = 0.0
	visible = false

	if is_instance_valid(sky_sprite):
		sky_sprite.modulate = Color(1.0, 1.0, 1.0, sky_sprite.modulate.a)
	if is_instance_valid(clouds_sprite):
		clouds_sprite.modulate = Color(1.0, 1.0, 1.0, 0.96)
	if is_instance_valid(dist_sprite):
		dist_sprite.modulate = Color(1.0, 1.0, 1.0, dist_sprite.modulate.a)
	if is_instance_valid(mid_sprite):
		var ml := mid_sprite.get_parent() as CanvasItem
		if is_instance_valid(ml):
			ml.modulate = Color(1.0, 1.0, 1.0, ml.modulate.a)

	if is_instance_valid(_sunset_cloud_layer):
		_sunset_cloud_layer.visible = false
		_sunset_cloud_layer.motion_offset = Vector2.ZERO
	if is_instance_valid(_sunset_cloud_sprite):
		_sunset_cloud_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)


func update_weather(
	distance_m: float,
	delta: float,
	parallax_bg: ParallaxBackground,
	sky_sprite: Sprite2D,
	clouds_sprite: Sprite2D,
	dist_sprite: Sprite2D,
	mid_sprite: Sprite2D
) -> void:
	_time += delta

	# Distance-driven Hyderabad regional progression (purely reversible for driving in reverse)
	var old_city_w := 1.0 - smoothstep(190.0, 260.0, distance_m)
	var overcast_w := smoothstep(290.0, 345.0, distance_m) * (1.0 - smoothstep(395.0, 445.0, distance_m))
	var lake_w := smoothstep(430.0, 490.0, distance_m) * (1.0 - smoothstep(660.0, 710.0, distance_m))
	var sunset_w := smoothstep(620.0, 880.0, distance_m)
	var dry_plateau_w := smoothstep(680.0, 810.0, distance_m)

	sun_intensity = clampf(0.30 + old_city_w * 0.14 + lake_w * 0.20 - overcast_w * 0.25, 0.08, 0.55)
	haze_intensity = clampf(0.24 * old_city_w + 0.16 * overcast_w + 0.26 * dry_plateau_w, 0.08, 0.42)
	overcast_intensity = overcast_w * 0.58
	sunset_intensity = clampf(sunset_w * 0.88, 0.0, 0.88)
	dust_intensity = clampf(old_city_w * 0.22 + dry_plateau_w * 0.65, 0.0, 0.72)

	# Synchronize sky, clouds, far horizon & midground lighting across the whole frame
	var sky_tint := Color.WHITE
	var land_tint := Color.WHITE
	var day_cloud_rgb := Color.WHITE

	if overcast_intensity > 0.02:
		sky_tint = sky_tint.lerp(Color(0.74, 0.78, 0.84), overcast_intensity)
		land_tint = land_tint.lerp(Color(0.82, 0.84, 0.88), overcast_intensity * 0.75)
		day_cloud_rgb = day_cloud_rgb.lerp(Color(0.68, 0.72, 0.78), overcast_intensity)
	if sunset_intensity > 0.02:
		sky_tint = sky_tint.lerp(Color(1.0, 0.90, 0.80), sunset_intensity * 0.55)
		land_tint = land_tint.lerp(Color(1.0, 0.92, 0.82), sunset_intensity * 0.48)

	var day_cloud_alpha := clampf(1.0 - smoothstep(0.18, 0.74, sunset_intensity), 0.0, 1.0) * 0.96
	if is_instance_valid(sky_sprite):
		sky_sprite.modulate = Color(sky_tint.r, sky_tint.g, sky_tint.b, sky_sprite.modulate.a)
	if is_instance_valid(clouds_sprite):
		clouds_sprite.modulate = Color(day_cloud_rgb.r, day_cloud_rgb.g, day_cloud_rgb.b, day_cloud_alpha)
	if is_instance_valid(dist_sprite):
		dist_sprite.modulate = Color(land_tint.r, land_tint.g, land_tint.b, dist_sprite.modulate.a)
	if is_instance_valid(mid_sprite):
		var ml := mid_sprite.get_parent() as CanvasItem
		if is_instance_valid(ml):
			ml.modulate = Color(land_tint.r, land_tint.g, land_tint.b, ml.modulate.a)

	ensure_cloud_layer(parallax_bg)
	if is_instance_valid(_sunset_cloud_layer) and is_instance_valid(_sunset_cloud_sprite):
		var sunset_alpha := smoothstep(0.14, 0.72, sunset_intensity) * 0.96
		_sunset_cloud_layer.visible = (sunset_alpha > 0.01)
		if _sunset_cloud_layer.visible:
			_cloud_drift_px = fmod(_cloud_drift_px - delta * 6.0, CLOUD_TILE_W)
			_sunset_cloud_layer.motion_offset.x = _cloud_drift_px
			_sunset_cloud_sprite.modulate = Color(1.0, 0.95, 0.90, sunset_alpha)

	if dust_intensity > 0.03:
		for d in _dust_motes:
			d["x"] = float(d["x"]) + float(d["vx"]) * delta
			d["y"] = float(d["y"]) + (float(d["vy"]) + sin(_time * 1.6 + float(d["x"]) * 0.02) * 4.0) * delta
			if float(d["x"]) < -12.0:
				d["x"] = VIEW_W + 12.0
			if float(d["y"]) < 240.0 or float(d["y"]) > VIEW_H - 70.0:
				d["y"] = randf_range(280.0, VIEW_H - 95.0)

	visible = true
	if is_instance_valid(_overlay):
		_overlay.queue_redraw()


class _DeccanWeatherOverlay extends Node2D:
	var controller: TelanganaWeatherController = null

	func _draw() -> void:
		if not is_instance_valid(controller):
			return
		var si := controller.sun_intensity
		var hi := controller.haze_intensity
		var ov := controller.overcast_intensity
		var su := controller.sunset_intensity
		var du := controller.dust_intensity

		# 1. Deccan golden sun bloom & Golconda sunset horizon wash (radial glow texture, zero hard circles)
		if si > 0.05:
			var glow_tex := RendererScript.get_soft_glow_texture()
			var sun_pos := Vector2(VIEW_W * (0.24 if su < 0.35 else 0.72), VIEW_H * (0.19 + su * 0.08))
			var pulse := 1.0 + sin(controller._time * 0.9) * 0.04
			if glow_tex:
				var r1 := 140.0 * pulse
				var r2 := 62.0 * pulse
				draw_texture_rect(glow_tex, Rect2(sun_pos - Vector2(r1, r1), Vector2(r1 * 2.0, r1 * 2.0)), false, Color(1.0, 0.94, 0.78, 0.14 * si))
				draw_texture_rect(glow_tex, Rect2(sun_pos - Vector2(r2, r2), Vector2(r2 * 2.0, r2 * 2.0)), false, Color(1.0, 0.97, 0.86, 0.20 * si))

		if ov > 0.02:
			var top_ov := Color(0.28, 0.34, 0.44, 0.34 * ov)
			var mid_ov := Color(0.40, 0.46, 0.56, 0.14 * ov)
			var bot_ov := Color(0.40, 0.46, 0.56, 0.0)
			draw_polygon(
				PackedVector2Array([Vector2(0, 0), Vector2(VIEW_W, 0), Vector2(VIEW_W, 250), Vector2(0, 250)]),
				PackedColorArray([top_ov, top_ov, mid_ov, mid_ov])
			)
			draw_polygon(
				PackedVector2Array([Vector2(0, 250), Vector2(VIEW_W, 250), Vector2(VIEW_W, 430), Vector2(0, 430)]),
				PackedColorArray([mid_ov, mid_ov, bot_ov, bot_ov])
			)

		if su > 0.02:
			var z_col := Color(0.98, 0.62, 0.32, 0.0)
			var m_col := Color(0.98, 0.64, 0.34, 0.16 * su)
			draw_polygon(
				PackedVector2Array([Vector2(0, 140), Vector2(VIEW_W, 140), Vector2(VIEW_W, 430), Vector2(0, 430)]),
				PackedColorArray([z_col, z_col, m_col, m_col])
			)
			draw_polygon(
				PackedVector2Array([Vector2(0, 430), Vector2(VIEW_W, 430), Vector2(VIEW_W, VIEW_H), Vector2(0, VIEW_H)]),
				PackedColorArray([m_col, m_col, z_col, z_col])
			)

		# 2. Soft urban & Deccan granite plateau haze band along horizon
		if hi > 0.02:
			var hz0 := Color(0.92, 0.85, 0.74, 0.0)
			var hz1 := Color(0.92, 0.85, 0.74, 0.18 * hi)
			draw_polygon(
				PackedVector2Array([Vector2(0, 290), Vector2(VIEW_W, 290), Vector2(VIEW_W, 385), Vector2(0, 385)]),
				PackedColorArray([hz0, hz0, hz1, hz1])
			)
			draw_polygon(
				PackedVector2Array([Vector2(0, 385), Vector2(VIEW_W, 385), Vector2(VIEW_W, 480), Vector2(0, 480)]),
				PackedColorArray([hz1, hz1, hz0, hz0])
			)

		# 3. Subtle sunlit dry plateau dust motes
		if du > 0.04:
			var cnt := int(roundf(float(DUST_COUNT) * du))
			for i in range(cnt):
				var d := controller._dust_motes[i]
				draw_circle(
					Vector2(d["x"], d["y"]),
					float(d["rad"]),
					Color(0.96, 0.86, 0.68, float(d["alpha"]) * du)
				)
