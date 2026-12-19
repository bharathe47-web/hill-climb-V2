class_name TamilNaduWeatherController
extends CanvasLayer

## TamilNaduWeatherController: Distance-driven regional weather & lighting director for Tamil Nadu (0-1200m).
## - 0-160m (Kanyakumari Coast): Bright tropical marine sunlight, ocean haze shimmer
## - 160-420m (Tirunelveli Countryside): Warm bright daylight over palmyra red-earth plains
## - 420-625m (Madurai Heritage): Warm golden afternoon glow over granite ridges & gopurams
## - 625-1035m (Trichy & Central Plains): Passing tropical cloud deck + gentle refreshing rain shower (780-950m)
## - 1035-1200m (Coromandel & Chennai): Golden-coral coastal evening glow along Marina Beach

const RendererScript = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
const CLOUDS_EVENING_PATH := "res://assets/backgrounds/telangana/sky/clouds_hyd_sunset.png"

var _overlay: Node2D = null
var _time: float = 0.0
var _dist_m: float = 0.0

var _sunlight_intensity: float = 0.25
var _golden_intensity: float = 0.0
var _cloud_cover: float = 0.0
var _rain_intensity: float = 0.0
var _sunset_intensity: float = 0.0
var _evening_clouds_applied: bool = false
var _storm_active: bool = false
var _storm_blend: float = 0.0
var _lightning_flash: float = 0.0
var _screen_flash_spike: float = 0.0
var _bolt_pts: PackedVector2Array = PackedVector2Array()
var _bolt_branches: Array[PackedVector2Array] = []
var _bolt_tip: Vector2 = Vector2.ZERO
var _rain_drops: Array[Dictionary] = []
var suppress_screen_rain_streaks: bool = false

func get_rain_intensity() -> float:
	return clampf(maxf(_rain_intensity, _storm_blend), 0.0, 1.0)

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
	_storm_active = false
	_storm_blend = 0.0
	_lightning_flash = 0.0
	_screen_flash_spike = 0.0
	_bolt_pts.clear()
	_bolt_branches.clear()
	_bolt_tip = Vector2.ZERO
	visible = false
	for spr in [sky_spr, cloud_spr, plains_spr, mid_spr]:
		if is_instance_valid(spr):
			spr.modulate = Color(1.0, 1.0, 1.0, spr.modulate.a)

## Enables or clears dynamic monsoon storm lighting & heavy rain.
func set_storm_active(active: bool) -> void:
	_storm_active = active

## Triggers a dramatic seeded screen-space lightning bolt (1-3 forks), radial impact flash,
## and crisp 1-2 frame whole-screen flash overlay toward the ahead strike direction.
func trigger_lightning_flash(screen_x_hint: float = 980.0, bolt_seed: int = 0, branch_count: int = 2) -> void:
	_lightning_flash = 1.0
	_screen_flash_spike = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(bolt_seed if bolt_seed != 0 else (int(Time.get_ticks_usec()) ^ int(screen_x_hint * 13.0)))
	_bolt_pts.clear()
	_bolt_branches.clear()

	var cur_x := clampf(screen_x_hint + rng.randf_range(-70.0, 70.0), 220.0, 1180.0)
	var cur_y := 8.0
	_bolt_pts.append(Vector2(cur_x, cur_y))
	var steps := 8 + (rng.randi() % 3)
	var end_y := rng.randf_range(440.0, 510.0)
	for i in range(1, steps + 1):
		var u := float(i) / float(steps)
		cur_y = lerpf(8.0, end_y, u)
		cur_x += rng.randf_range(-38.0, 38.0)
		_bolt_pts.append(Vector2(cur_x, cur_y))
	_bolt_tip = _bolt_pts[_bolt_pts.size() - 1]

	var n_forks := clampi(branch_count, 1, 3)
	for fi in range(n_forks):
		var start_idx := clampi(2 + fi * 2, 1, _bolt_pts.size() - 2)
		var origin_pt := _bolt_pts[start_idx]
		var br := PackedVector2Array([origin_pt])
		var dir_x := -1.0 if ((fi + bolt_seed) % 2 == 0) else 1.0
		var bx := origin_pt.x
		var by := origin_pt.y
		for bi in range(3):
			bx += dir_x * rng.randf_range(18.0, 52.0)
			by += rng.randf_range(34.0, 62.0)
			br.append(Vector2(bx, by))
		_bolt_branches.append(br)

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
	_storm_blend = lerpf(_storm_blend, 1.0 if _storm_active else 0.0, minf(1.0, delta * 2.2))
	_lightning_flash = maxf(0.0, _lightning_flash - delta * 2.8)
	_screen_flash_spike = maxf(0.0, _screen_flash_spike - delta * 18.0)
	_cloud_cover = lerpf(_cloud_cover, maxf(shower_w * 0.72, _storm_blend * 0.96), minf(1.0, delta * 2.5))
	_rain_intensity = lerpf(_rain_intensity, maxf(shower_w * 0.75, _storm_blend * 0.98), minf(1.0, delta * 2.8))
	_sunset_intensity = lerpf(_sunset_intensity, chennai_w * 0.78, minf(1.0, delta * 2.5))

	# Evening clouds (Chennai) are preloaded and cross-faded cleanly by IndianRoadsControllerV2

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
	var cloud_tint := Color(1.0, 1.0, 1.0, 1.0)
	if _cloud_cover > 0.02:
		sky_tint = sky_tint.lerp(Color(0.84, 0.89, 0.96, 1.0), _cloud_cover * 0.45)
		land_tint = land_tint.lerp(Color(0.86, 0.90, 0.95, 1.0), _cloud_cover * 0.35)
		cloud_tint = cloud_tint.lerp(Color(0.90, 0.93, 0.98, 1.0), _cloud_cover * 0.30)
	if _golden_intensity > 0.02:
		sky_tint = sky_tint.lerp(Color(1.0, 0.96, 0.90, 1.0), _golden_intensity * 0.55)
		land_tint = land_tint.lerp(Color(1.0, 0.97, 0.92, 1.0), _golden_intensity * 0.45)
		cloud_tint = cloud_tint.lerp(Color(1.0, 0.97, 0.92, 1.0), _golden_intensity * 0.45)
	if _sunset_intensity > 0.02:
		sky_tint = sky_tint.lerp(Color(1.0, 0.90, 0.78, 1.0), _sunset_intensity * 0.55)
		land_tint = land_tint.lerp(Color(1.0, 0.93, 0.84, 1.0), _sunset_intensity * 0.40)
		cloud_tint = cloud_tint.lerp(Color(1.0, 0.92, 0.82, 1.0), _sunset_intensity * 0.40)
	if _storm_blend > 0.02:
		sky_tint = sky_tint.lerp(Color(0.46, 0.53, 0.65, 1.0), _storm_blend * 0.78)
		land_tint = land_tint.lerp(Color(0.58, 0.64, 0.74, 1.0), _storm_blend * 0.62)
		cloud_tint = cloud_tint.lerp(Color(0.72, 0.78, 0.86, 1.0), _storm_blend * 0.62)
	if _lightning_flash > 0.02:
		sky_tint = sky_tint.lerp(Color(0.92, 0.96, 1.0, 1.0), _lightning_flash * 0.65)
		cloud_tint = cloud_tint.lerp(Color(0.95, 0.98, 1.0, 1.0), _lightning_flash * 0.65)

	if is_instance_valid(sky_spr):
		sky_spr.modulate = sky_tint
	if is_instance_valid(cloud_spr):
		cloud_spr.modulate = Color(cloud_tint.r, cloud_tint.g, cloud_tint.b, 0.96)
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

	# Coastal/morning soft sun bloom (soft radial gradient texture, zero hard circles)
	var glow_tex := RendererScript.get_soft_glow_texture()
	if _sunlight_intensity > 0.04 and glow_tex:
		var sun_pos := Vector2(w * 0.78, h * 0.17)
		var pulse := 1.0 + sin(_time * 1.1) * 0.04
		var r1 := 145.0 * pulse
		var r2 := 64.0 * pulse
		_overlay.draw_texture_rect(glow_tex, Rect2(sun_pos - Vector2(r1, r1), Vector2(r1 * 2.0, r1 * 2.0)), false, Color(1.0, 0.97, 0.86, 0.14 * _sunlight_intensity))
		_overlay.draw_texture_rect(glow_tex, Rect2(sun_pos - Vector2(r2, r2), Vector2(r2 * 2.0, r2 * 2.0)), false, Color(1.0, 0.98, 0.90, 0.22 * _sunlight_intensity))

	# Coromandel coastal evening glow
	if _sunset_intensity > 0.03:
		var eve_sun := Vector2(w * 0.25, h * 0.22)
		if glow_tex:
			var r_e := 165.0
			_overlay.draw_texture_rect(glow_tex, Rect2(eve_sun - Vector2(r_e, r_e), Vector2(r_e * 2.0, r_e * 2.0)), false, Color(1.0, 0.76, 0.45, 0.18 * _sunset_intensity))
		_overlay.draw_rect(Rect2(0.0, h * 0.35, w, h * 0.65), Color(1.0, 0.68, 0.36, 0.05 * _sunset_intensity))

	# Storm sky darkening veil
	if _storm_blend > 0.02:
		_overlay.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.06, 0.09, 0.16, 0.30 * _storm_blend))

	# Passing light shower or storm rain streaks (skipped when world-space RainRoadFX renders ground-accurate rain)
	if _rain_intensity > 0.04 and not suppress_screen_rain_streaks:
		var rain_alpha := clampf(0.24 * _rain_intensity + 0.18 * _storm_blend, 0.0, 0.44)
		var rain_col := Color(0.84, 0.92, 1.0, rain_alpha)
		var rain_w := 1.2 + _storm_blend * 0.7
		var wind_k := 0.14 + _storm_blend * 0.10
		for d in _rain_drops:
			var dx := float(d["x"]) * (w / 1280.0)
			var dy := float(d["y"]) * (h / 720.0)
			var l := float(d["len"]) * (1.0 + _storm_blend * 0.45)
			_overlay.draw_line(Vector2(dx, dy), Vector2(dx - l * wind_k, dy + l), rain_col, rain_w, true)

	# Lightning strike flash (1-2 frame bright camera spike + jagged forked bolt + radial core glow)
	if _screen_flash_spike > 0.01:
		_overlay.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.92, 0.96, 1.0, 0.58 * _screen_flash_spike))
	if _lightning_flash > 0.02:
		_overlay.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.75, 0.86, 1.0, 0.24 * _lightning_flash))
		if _bolt_pts.size() >= 2:
			var sx := w / 1280.0
			var sy := h / 720.0
			var scaled_bolt := PackedVector2Array()
			for p in _bolt_pts:
				scaled_bolt.append(Vector2(p.x * sx, p.y * sy))
			var tip := Vector2(_bolt_tip.x * sx, _bolt_tip.y * sy)
			_overlay.draw_circle(tip, 52.0 * _lightning_flash, Color(0.65, 0.86, 1.0, 0.36 * _lightning_flash))
			_overlay.draw_circle(tip, 22.0 * _lightning_flash, Color(1.0, 1.0, 1.0, 0.72 * _lightning_flash))
			_overlay.draw_polyline(scaled_bolt, Color(0.50, 0.80, 1.0, 0.62 * _lightning_flash), 8.0, true)
			_overlay.draw_polyline(scaled_bolt, Color(1.0, 1.0, 1.0, 0.98 * _lightning_flash), 2.8, true)
			for br in _bolt_branches:
				if br.size() >= 2:
					var scaled_br := PackedVector2Array()
					for bp in br:
						scaled_br.append(Vector2(bp.x * sx, bp.y * sy))
					_overlay.draw_polyline(scaled_br, Color(0.55, 0.84, 1.0, 0.50 * _lightning_flash), 4.0, true)
					_overlay.draw_polyline(scaled_br, Color(0.95, 0.98, 1.0, 0.88 * _lightning_flash), 1.6, true)
