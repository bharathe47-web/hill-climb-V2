class_name KeralaWeatherController
extends CanvasLayer

## KeralaWeatherController: Distance-driven Western Ghats monsoon weather system
## for the Kochi-to-Munnar route (680m forest humidity -> 1280-1800m Munnar monsoon).
## Coordinates overcast sky & illustrated dark storm clouds (inside ParallaxBackground),
## soft vertex-alpha mountain valley mist, and continuous diagonal rainfall streaks.

const DROP_COUNT := 132
## Real screen size: phones are wider than 1280 (stretch aspect "expand"). Updated every frame.
var _view_w := 1280.0
var _view_h := 720.0
const CLOUD_TILE_W := 1920.0
const MONSOON_CLOUDS_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/clouds_kerala_monsoon.png"

var overcast_intensity: float = 0.0
var mist_intensity: float = 0.0
var rain_intensity: float = 0.0

var _canvas: _MonsoonOverlay = null
var _monsoon_cloud_layer: ParallaxLayer = null
var _monsoon_cloud_sprite: Sprite2D = null
var _drops: Array[Dictionary] = []
var _time: float = 0.0
var _cloud_drift_px: float = 0.0
var suppress_screen_rain_streaks: bool = false

func get_rain_intensity() -> float:
	return clampf(rain_intensity, 0.0, 1.0)


func _init() -> void:
	layer = 0


func _ready() -> void:
	_init_drops()
	_canvas = _MonsoonOverlay.new()
	_canvas.name = "MonsoonOverlay"
	_canvas.controller = self
	add_child(_canvas)
	visible = false


func _init_drops() -> void:
	_drops.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261201
	for i in range(DROP_COUNT):
		var spd := rng.randf_range(640.0, 960.0)
		_drops.append({
			"x": rng.randf_range(0.0, _view_w + 180.0),
			"y": rng.randf_range(0.0, _view_h),
			"len": rng.randf_range(16.0, 34.0),
			"vy": spd,
			"vx": -spd * rng.randf_range(0.16, 0.24),
			"alpha": rng.randf_range(0.24, 0.50),
			"width": rng.randf_range(1.1, 1.9),
		})


func ensure_cloud_layer(parallax_bg: ParallaxBackground) -> void:
	if not is_instance_valid(parallax_bg):
		return
	if is_instance_valid(_monsoon_cloud_layer) and _monsoon_cloud_layer.get_parent() == parallax_bg:
		return

	var existing := parallax_bg.get_node_or_null("MonsoonCloudLayer") as ParallaxLayer
	if is_instance_valid(existing):
		_monsoon_cloud_layer = existing
		_monsoon_cloud_sprite = existing.get_node_or_null("MonsoonCloudSprite") as Sprite2D
		if is_instance_valid(_monsoon_cloud_sprite):
			return
		existing.queue_free()

	_monsoon_cloud_layer = ParallaxLayer.new()
	_monsoon_cloud_layer.name = "MonsoonCloudLayer"
	_monsoon_cloud_layer.motion_scale = Vector2(0.05, 0.0)
	_monsoon_cloud_layer.motion_mirroring = Vector2(CLOUD_TILE_W, 0.0)

	var tex: Texture2D = load(MONSOON_CLOUDS_PATH) as Texture2D if ResourceLoader.exists(MONSOON_CLOUDS_PATH) else null
	_monsoon_cloud_sprite = Sprite2D.new()
	_monsoon_cloud_sprite.name = "MonsoonCloudSprite"
	if tex:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var cw := maxf(tw, 1920.0)
		_monsoon_cloud_sprite.texture = tex
		_monsoon_cloud_sprite.scale = Vector2(cw / maxf(1.0, tw), 1.0)
		_monsoon_cloud_sprite.position = Vector2(cw * 0.5, 72.0 + th * 0.5)
		_monsoon_cloud_layer.motion_mirroring = Vector2(cw, 0.0)
	_monsoon_cloud_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_monsoon_cloud_layer.add_child(_monsoon_cloud_sprite)
	_monsoon_cloud_layer.visible = false
	parallax_bg.add_child(_monsoon_cloud_layer)

	var clouds_layer := parallax_bg.get_node_or_null("CloudsLayer")
	if is_instance_valid(clouds_layer):
		parallax_bg.move_child(_monsoon_cloud_layer, clouds_layer.get_index() + 1)
	else:
		parallax_bg.move_child(_monsoon_cloud_layer, mini(2, parallax_bg.get_child_count() - 1))


func reset_weather(sky_sprite: Sprite2D, clouds_sprite: Sprite2D, dist_sprite: Sprite2D, mid_sprite: Sprite2D) -> void:
	overcast_intensity = 0.0
	mist_intensity = 0.0
	rain_intensity = 0.0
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

	if is_instance_valid(_monsoon_cloud_layer):
		_monsoon_cloud_layer.visible = false
		_monsoon_cloud_layer.motion_offset = Vector2.ZERO
	if is_instance_valid(_monsoon_cloud_sprite):
		_monsoon_cloud_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)


func update_weather(
	distance_m: float,
	delta: float,
	parallax_bg: ParallaxBackground,
	sky_sprite: Sprite2D,
	clouds_sprite: Sprite2D,
	dist_sprite: Sprite2D,
	mid_sprite: Sprite2D
) -> void:
	if is_inside_tree():
		var screen_size := get_viewport().get_visible_rect().size
		_view_w = maxf(1280.0, screen_size.x)
		_view_h = maxf(720.0, screen_size.y)
	_time += delta
	# Subtle forest/gorge humidity across 680-1260m, deepening into full Western Ghats monsoon (1260-1800m)
	var pre_haze := smoothstep(680.0, 1260.0, distance_m) * 0.25
	var munnar_ov := smoothstep(1260.0, 1580.0, distance_m)
	overcast_intensity = maxf(pre_haze, munnar_ov)

	var gorge_mist := smoothstep(740.0, 1180.0, distance_m) * 0.24
	var munnar_mist := smoothstep(1310.0, 1600.0, distance_m) * 0.62
	mist_intensity = clampf(gorge_mist + munnar_mist, 0.0, 0.86)
	rain_intensity = smoothstep(1340.0, 1580.0, distance_m) * 0.94

	var active := (overcast_intensity > 0.01 or mist_intensity > 0.01 or rain_intensity > 0.01)

	# Synchronized sky, clear-cloud fade-out, luminous monsoon cloud roll-in, and landscape tone cooling
	var sky_tint := Color.WHITE.lerp(Color(0.60, 0.68, 0.78), overcast_intensity)
	var day_cloud_rgb := Color.WHITE.lerp(Color(0.78, 0.83, 0.90), overcast_intensity)
	var day_cloud_alpha := clampf(1.0 - smoothstep(0.22, 0.72, overcast_intensity), 0.0, 1.0) * 0.96
	var dist_tint := Color.WHITE.lerp(Color(0.72, 0.79, 0.86), overcast_intensity)
	var mid_tint := Color.WHITE.lerp(Color(0.78, 0.84, 0.89), overcast_intensity)

	if is_instance_valid(sky_sprite):
		sky_sprite.modulate = Color(sky_tint.r, sky_tint.g, sky_tint.b, sky_sprite.modulate.a)
	if is_instance_valid(clouds_sprite):
		clouds_sprite.modulate = Color(day_cloud_rgb.r, day_cloud_rgb.g, day_cloud_rgb.b, day_cloud_alpha)
	if is_instance_valid(dist_sprite):
		dist_sprite.modulate = Color(dist_tint.r, dist_tint.g, dist_tint.b, dist_sprite.modulate.a)
	if is_instance_valid(mid_sprite):
		var ml := mid_sprite.get_parent() as CanvasItem
		if is_instance_valid(ml):
			ml.modulate = Color(mid_tint.r, mid_tint.g, mid_tint.b, ml.modulate.a)

	ensure_cloud_layer(parallax_bg)
	if is_instance_valid(_monsoon_cloud_layer) and is_instance_valid(_monsoon_cloud_sprite):
		var deck_alpha := smoothstep(0.16, 0.76, overcast_intensity) * 0.96
		_monsoon_cloud_layer.visible = (deck_alpha > 0.01)
		if _monsoon_cloud_layer.visible:
			_cloud_drift_px = fmod(_cloud_drift_px - delta * (8.0 + 18.0 * rain_intensity), CLOUD_TILE_W)
			_monsoon_cloud_layer.motion_offset.x = _cloud_drift_px
			var storm_tint := Color(0.96, 0.98, 1.0).lerp(Color(0.86, 0.90, 0.96), overcast_intensity)
			_monsoon_cloud_sprite.modulate = Color(storm_tint.r, storm_tint.g, storm_tint.b, deck_alpha)

	if active and rain_intensity > 0.01:
		var active_count := int(roundf(float(DROP_COUNT) * rain_intensity))
		for i in range(active_count):
			var d := _drops[i]
			d["x"] += d["vx"] * delta
			d["y"] += d["vy"] * delta
			if d["y"] > _view_h + 24.0 or d["x"] < -40.0:
				d["y"] = -randf_range(6.0, 48.0)
				d["x"] = randf_range(-20.0, _view_w + 180.0)

	visible = active
	if active and is_instance_valid(_canvas):
		_canvas.queue_redraw()


class _MonsoonOverlay extends Node2D:
	var controller: KeralaWeatherController = null

	func _draw() -> void:
		if not is_instance_valid(controller):
			return
		var view_w := controller._view_w
		var view_h := controller._view_h
		var ov := controller.overcast_intensity
		var mi := controller.mist_intensity
		var ri := controller.rain_intensity

		# 1. Soft gradient atmospheric storm gloom wash (zero horizontal rectangle seam lines)
		if ov > 0.01:
			var top_c := Color(0.11, 0.16, 0.24, 0.34 * ov)
			var mid_c := Color(0.16, 0.22, 0.30, 0.18 * ov)
			var bot_c := Color(0.22, 0.28, 0.34, 0.06 * ov)
			draw_polygon(
				PackedVector2Array([Vector2(0, 0), Vector2(view_w, 0), Vector2(view_w, 340), Vector2(0, 340)]),
				PackedColorArray([top_c, top_c, mid_c, mid_c])
			)
			draw_polygon(
				PackedVector2Array([Vector2(0, 340), Vector2(view_w, 340), Vector2(view_w, view_h), Vector2(0, view_h)]),
				PackedColorArray([mid_c, mid_c, bot_c, bot_c])
			)

		# 2. Smooth vertex-alpha drifting Western Ghats valley mist bands (feathered to 0 at edges)
		if mi > 0.01:
			var t := controller._time
			var bands := [
				{"y0": 175.0, "y1": 295.0, "a": 0.18 * mi},
				{"y0": 265.0, "y1": 395.0, "a": 0.24 * mi},
				{"y0": 355.0, "y1": 485.0, "a": 0.20 * mi},
			]
			for b in bands:
				var yc: float = (b["y0"] + b["y1"]) * 0.5 + sin(t * 0.45 + b["y0"] * 0.02) * 8.0
				var half_h: float = (b["y1"] - b["y0"]) * 0.5
				var z_col := Color(0.76, 0.83, 0.88, 0.0)
				var m_col := Color(0.76, 0.83, 0.88, b["a"])
				draw_polygon(
					PackedVector2Array([Vector2(0, yc - half_h), Vector2(view_w, yc - half_h), Vector2(view_w, yc), Vector2(0, yc)]),
					PackedColorArray([z_col, z_col, m_col, m_col])
				)
				draw_polygon(
					PackedVector2Array([Vector2(0, yc), Vector2(view_w, yc), Vector2(view_w, yc + half_h), Vector2(0, yc + half_h)]),
					PackedColorArray([m_col, m_col, z_col, z_col])
				)

		# 3. Wind-slanted monsoon rainfall streaks (skipped when world-space RainRoadFX handles road splashes)
		if ri > 0.01 and not controller.suppress_screen_rain_streaks:
			var active_count := int(roundf(float(DROP_COUNT) * ri))
			for i in range(active_count):
				var d := controller._drops[i]
				var p1 := Vector2(d["x"], d["y"])
				var p2 := p1 + Vector2(d["vx"], d["vy"]).normalized() * float(d["len"])
				draw_line(p1, p2, Color(0.84, 0.91, 0.98, d["alpha"] * ri), float(d["width"]), true)
