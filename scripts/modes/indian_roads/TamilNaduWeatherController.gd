class_name TamilNaduWeatherController
extends CanvasLayer

## TamilNaduWeatherController: Distance-driven regional weather & lighting director for Tamil Nadu (0-1200m).
## - 0-160m (Kanyakumari Coast): Bright tropical marine sunlight, ocean haze shimmer
## - 160-420m (Tirunelveli Countryside): Warm bright daylight over palmyra red-earth plains
## - 420-625m (Madurai Heritage): Warm golden afternoon glow over granite ridges & gopurams
## - 625-1035m (Trichy & Central Plains): Passing tropical cloud deck + gentle refreshing rain shower (780-950m)
## - 1035-1200m (Coromandel & Chennai): Golden-coral coastal evening glow along Marina Beach

const CLOUDS_EVENING_PATH := "res://assets/backgrounds/tamil_nadu/sky/clouds_tn_evening.png"

var _overlay: Node2D = null
var _time: float = 0.0
var _dist_m: float = 0.0

var _sunlight_intensity: float = 0.25
var _golden_intensity: float = 0.0
var _cloud_cover: float = 0.0
var _rain_intensity: float = 0.0
var _sunset_intensity: float = 0.0
var _evening_clouds_applied: bool = false
var _rain_drops: Array[Dictionary] = []

func _init() -> void:
	layer = 0

func _ready() -> void:
	_overlay = Node2D.new()
	_overlay.name = "TamilNaduWeatherOverlay"
	_overlay.draw.connect(_draw_weather)
	add_child(_overlay)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	_rain_drops.clear()
	for i in range(64):
		_rain_drops.append({
			"x": rng.randf_range(0.0, 1400.0),
			"y": rng.randf_range(0.0, 800.0),
			"len": rng.randf_range(16.0, 30.0),
			"speed": rng.randf_range(680.0, 920.0),
		})

func reset_weather(sky_spr: Sprite2D, cloud_spr: Sprite2D, plains_spr: Sprite2D, mid_spr: Sprite2D) -> void:
	_dist_m = 0.0
	_sunlight_intensity = 0.25
	_golden_intensity = 0.0
	_cloud_cover = 0.0
	_rain_intensity = 0.0
	_sunset_intensity = 0.0
	_evening_clouds_applied = false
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

	var coast_w := 1.0 - smoothstep(140.0, 210.0, dist_m)
	var madurai_w := smoothstep(400.0, 470.0, dist_m) * (1.0 - smoothstep(590.0, 650.0, dist_m))
	var shower_w := smoothstep(760.0, 815.0, dist_m) * (1.0 - smoothstep(935.0, 995.0, dist_m))
	var chennai_w := smoothstep(1020.0, 1085.0, dist_m)

	_sunlight_intensity = lerpf(_sunlight_intensity, clampf(coast_w * 0.30 + (1.0 - shower_w) * 0.14, 0.05, 0.34), minf(1.0, delta * 3.0))
	_golden_intensity = lerpf(_golden_intensity, madurai_w * 0.28 + chennai_w * 0.22, minf(1.0, delta * 3.0))
	_cloud_cover = lerpf(_cloud_cover, shower_w * 0.72, minf(1.0, delta * 2.5))
	_rain_intensity = lerpf(_rain_intensity, shower_w * 0.75, minf(1.0, delta * 2.5))
	_sunset_intensity = lerpf(_sunset_intensity, chennai_w * 0.78, minf(1.0, delta * 2.5))

	# Switch cloud strip seamlessly to golden-coral evening cumulus entering Chennai coast
	if not _evening_clouds_applied and dist_m >= 1035.0 and is_instance_valid(cloud_spr):
		if ResourceLoader.exists(CLOUDS_EVENING_PATH):
			var eve_tex := load(CLOUDS_EVENING_PATH) as Texture2D
			if eve_tex:
				cloud_spr.texture = eve_tex
				_evening_clouds_applied = true

	for d in _rain_drops:
		if _rain_intensity > 0.03:
			var spd := float(d["speed"])
			d["y"] = float(d["y"]) + spd * delta
			d["x"] = float(d["x"]) - spd * 0.14 * delta
			if float(d["y"]) > 780.0:
				d["y"] = -40.0
				d["x"] = fmod(float(d["x"]) + 1520.0, 1400.0)

	# Harmonize parallax sprite tint with regional lighting
	var sky_tint := Color(1.0, 1.0, 1.0, 1.0)
	var land_tint := Color(1.0, 1.0, 1.0, 1.0)
	if _cloud_cover > 0.02:
		sky_tint = sky_tint.lerp(Color(0.84, 0.89, 0.96, 1.0), _cloud_cover * 0.45)
		land_tint = land_tint.lerp(Color(0.86, 0.90, 0.95, 1.0), _cloud_cover * 0.35)
	if _golden_intensity > 0.02:
		sky_tint = sky_tint.lerp(Color(1.0, 0.96, 0.90, 1.0), _golden_intensity * 0.55)
		land_tint = land_tint.lerp(Color(1.0, 0.97, 0.92, 1.0), _golden_intensity * 0.45)
	if _sunset_intensity > 0.02:
		sky_tint = sky_tint.lerp(Color(1.0, 0.90, 0.78, 1.0), _sunset_intensity * 0.55)
		land_tint = land_tint.lerp(Color(1.0, 0.93, 0.84, 1.0), _sunset_intensity * 0.40)

	if is_instance_valid(sky_spr):
		sky_spr.modulate = sky_tint
	if is_instance_valid(cloud_spr):
		cloud_spr.modulate = Color(land_tint.r, land_tint.g, land_tint.b, 0.96)
	if is_instance_valid(plains_spr):
		plains_spr.modulate = Color(land_tint.r, land_tint.g, land_tint.b, plains_spr.modulate.a)
	if is_instance_valid(mid_spr):
		mid_spr.modulate = Color(land_tint.r, land_tint.g, land_tint.b, mid_spr.modulate.a)

	if is_instance_valid(_overlay):
		_overlay.queue_redraw()

func _draw_weather() -> void:
	if not visible:
		return
	var vp := get_viewport()
	var sz := vp.get_visible_rect().size if vp else Vector2(1280.0, 720.0)
	var w := sz.x
	var h := sz.y

	# Coastal/morning soft sun bloom (Kanyakumari & open plains)
	if _sunlight_intensity > 0.04:
		var sun_pos := Vector2(w * 0.78, h * 0.17)
		var pulse := 1.0 + sin(_time * 1.1) * 0.04
		_overlay.draw_circle(sun_pos, 118.0 * pulse, Color(1.0, 0.97, 0.86, 0.08 * _sunlight_intensity))
		_overlay.draw_circle(sun_pos, 52.0 * pulse, Color(1.0, 0.98, 0.90, 0.16 * _sunlight_intensity))

	# Coromandel coastal evening glow
	if _sunset_intensity > 0.03:
		var eve_sun := Vector2(w * 0.25, h * 0.22)
		_overlay.draw_circle(eve_sun, 130.0, Color(1.0, 0.76, 0.45, 0.10 * _sunset_intensity))
		_overlay.draw_rect(Rect2(0.0, h * 0.35, w, h * 0.65), Color(1.0, 0.68, 0.36, 0.05 * _sunset_intensity))

	# Passing light shower streaks in central plains
	if _rain_intensity > 0.04:
		var rain_col := Color(0.84, 0.92, 1.0, clampf(0.24 * _rain_intensity, 0.0, 0.24))
		for d in _rain_drops:
			var dx := float(d["x"]) * (w / 1280.0)
			var dy := float(d["y"]) * (h / 720.0)
			var l := float(d["len"])
			_overlay.draw_line(Vector2(dx, dy), Vector2(dx - l * 0.14, dy + l), rain_col, 1.2, true)
