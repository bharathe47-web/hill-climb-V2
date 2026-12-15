class_name KeralaLandmarkEnv
extends Node2D

## KeralaLandmarkEnv: Painterly animated 2D waterfall cliff compositions for Valara & Cheeyappara.
## Combines illustrated Western Ghats wet-basalt cliff backdrops (feathered into valley mist)
## with animated falling cascade shimmer ribbons, misty emerald plunge pools, and rising spray.

enum EnvKind {
	VALARA_WATERFALLS,
	CHEEYAPPARA_WATERFALLS,
}

const VALARA_CLIFF_PATH := "res://assets/backgrounds/kerala/waterfalls/valara_cliff_backdrop.png"
const CHEEYAPPARA_CLIFF_PATH := "res://assets/backgrounds/kerala/waterfalls/cheeyappara_cliff_backdrop.png"
const FERN_PATH := "res://assets/backgrounds/kerala/props/fg_fern_tuft.png"
const BOULDER_PATH := "res://assets/backgrounds/kerala/props/fg_wet_boulders.png"
const KShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")

@export var env_kind: EnvKind = EnvKind.VALARA_WATERFALLS

var _time: float = 0.0
var _backdrop_layer: Node2D = null
var _mid_layer: Node2D = null
var _fg_layer: Node2D = null
var _world_cam_x: float = 0.0


func configure(p_kind: EnvKind) -> void:
	env_kind = p_kind
	if is_inside_tree():
		_build_layers()


func _ready() -> void:
	_build_layers()


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if is_instance_valid(cam):
		_world_cam_x = cam.get_screen_center_position().x
		var dx := global_position.x - _world_cam_x
		if is_instance_valid(_backdrop_layer):
			_backdrop_layer.position.x = -dx * 0.05
	if is_instance_valid(_mid_layer):
		_mid_layer.queue_redraw()


func _make_feathered_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// Organic mountain-ridge silhouette + deep horizontal mist feather (zero rectangular cutout corners)
	float ridge = 0.08 + 0.08 * sin(UV.x * 7.5 + 0.6) + 0.05 * cos(UV.x * 16.0);
	float side_taper = pow(clamp((UV.x - 0.5) * 2.0, -1.0, 1.0), 2.0) * 0.30;
	float fy_top = smoothstep(ridge + side_taper, ridge + side_taper + 0.24, UV.y);
	float fx = smoothstep(0.0, 0.34, UV.x) * smoothstep(1.0, 0.66, UV.x);
	float fy_bot = smoothstep(1.0, 0.86, UV.y);
	c.a *= fx * fy_top * fy_bot;
	COLOR = c;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func _build_layers() -> void:
	for c in get_children():
		c.queue_free()

	_backdrop_layer = Node2D.new()
	_backdrop_layer.name = "BackdropLayer"
	_backdrop_layer.z_index = -5
	_backdrop_layer.draw.connect(_draw_backdrop)
	add_child(_backdrop_layer)

	var cliff_path := VALARA_CLIFF_PATH if env_kind == EnvKind.VALARA_WATERFALLS else CHEEYAPPARA_CLIFF_PATH
	var cliff_tex: Texture2D = load(cliff_path) as Texture2D if ResourceLoader.exists(cliff_path) else null
	if cliff_tex:
		var spr := Sprite2D.new()
		spr.name = "CliffBackdropSprite"
		spr.texture = cliff_tex
		var target_h := 310.0 if env_kind == EnvKind.VALARA_WATERFALLS else 325.0
		var scale_f := target_h / maxf(1.0, float(cliff_tex.get_height()))
		spr.scale = Vector2(scale_f, scale_f)
		spr.centered = true
		spr.position = Vector2(0.0, 16.0 - target_h * 0.5)
		spr.material = _make_feathered_material()
		_backdrop_layer.add_child(spr)

	_mid_layer = Node2D.new()
	_mid_layer.name = "MidgroundLayer"
	_mid_layer.z_index = -3
	_mid_layer.draw.connect(_draw_midground)
	add_child(_mid_layer)

	var mist := CPUParticles2D.new()
	mist.name = "KeralaWaterfallMist"
	mist.z_index = -2
	mist.texture = _create_mist_texture()
	mist.position = Vector2(18.0 if env_kind == EnvKind.VALARA_WATERFALLS else 34.0, -18.0)
	mist.amount = 22
	mist.lifetime = 1.7
	mist.preprocess = 1.0
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(90.0, 26.0)
	mist.direction = Vector2(-0.18, -1.0)
	mist.spread = 54.0
	mist.initial_velocity_min = 18.0
	mist.initial_velocity_max = 42.0
	mist.gravity = Vector2(0.0, 10.0)
	mist.scale_amount_min = 0.7
	mist.scale_amount_max = 1.6
	mist.color = Color(0.92, 0.98, 1.0, 0.42)
	add_child(mist)

	_fg_layer = Node2D.new()
	_fg_layer.name = "ForegroundLayer"
	_fg_layer.z_index = -2
	_fg_layer.draw.connect(_draw_foreground)
	add_child(_fg_layer)

	var boulder_tex: Texture2D = load(BOULDER_PATH) as Texture2D if ResourceLoader.exists(BOULDER_PATH) else null
	var fern_tex: Texture2D = load(FERN_PATH) as Texture2D if ResourceLoader.exists(FERN_PATH) else null
	if boulder_tex:
		for cfg in [
			{"x": -125.0, "h": 42.0, "flip": false},
			{"x": 115.0, "h": 46.0, "flip": true},
		]:
			var bs := Sprite2D.new()
			bs.texture = boulder_tex
			var s: float = float(cfg["h"]) / maxf(1.0, float(boulder_tex.get_height()))
			bs.scale = Vector2(s, s)
			bs.flip_h = cfg["flip"]
			bs.position = Vector2(cfg["x"], 14.0 - float(cfg["h"]) * 0.42)
			bs.material = KShadowHelper.get_shared_prop_depth_material()
			KShadowHelper.attach_shadow(_fg_layer, Vector2(float(cfg["x"]) + 2.5, 16.0), 76.0, 14.0, 0.36, -1, false, false)
			_fg_layer.add_child(bs)
	if fern_tex:
		for cfg in [
			{"x": -168.0, "h": 40.0, "flip": false},
			{"x": -82.0, "h": 34.0, "flip": true},
			{"x": 85.0, "h": 36.0, "flip": false},
			{"x": 162.0, "h": 42.0, "flip": true},
		]:
			var fs := Sprite2D.new()
			fs.texture = fern_tex
			var s: float = float(cfg["h"]) / maxf(1.0, float(fern_tex.get_height()))
			fs.scale = Vector2(s, s)
			fs.flip_h = cfg["flip"]
			fs.position = Vector2(cfg["x"], 16.0 - float(cfg["h"]) * 0.45)
			fs.material = KShadowHelper.get_shared_foliage_wind_material()
			KShadowHelper.attach_shadow(_fg_layer, Vector2(float(cfg["x"]) + 2.0, 17.0), 58.0, 11.0, 0.28, -1, false, false)
			_fg_layer.add_child(fs)


func _create_mist_texture() -> Texture2D:
	var size := 28
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size - 1) * 0.5
	for y in range(size):
		for x in range(size):
			var d := Vector2((float(x) - half) / half, (float(y) - half) / half).length()
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _draw_backdrop() -> void:
	# Soft mountain valley haze behind cliff edges so cliffs blend naturally into gorge parallax
	if not is_instance_valid(_backdrop_layer):
		return
	var haze := Color(0.54, 0.66, 0.68, 0.22)
	var zero := Color(0.54, 0.66, 0.68, 0.0)
	_backdrop_layer.draw_polygon(
		PackedVector2Array([Vector2(-280, -305), Vector2(280, -305), Vector2(280, 18), Vector2(-280, 18)]),
		PackedColorArray([zero, zero, haze, haze])
	)


func _draw_midground() -> void:
	if not is_instance_valid(_mid_layer):
		return

	if env_kind == EnvKind.VALARA_WATERFALLS:
		# Emerald plunge basin connected directly beneath Valara rock cascade
		_mid_layer.draw_colored_polygon(
			PackedVector2Array([Vector2(-150, 14), Vector2(-95, -4), Vector2(115, -4), Vector2(165, 14)]),
			Color(0.08, 0.28, 0.24, 0.88)
		)
		_mid_layer.draw_colored_polygon(
			PackedVector2Array([Vector2(-95, 2), Vector2(110, 2), Vector2(96, 12), Vector2(-80, 12)]),
			Color(0.44, 0.72, 0.72, 0.55)
		)

		# Animated translucent water ribbons following exact painted cascades on valara_cliff_backdrop.png
		var streams := [
			{"x0": -120.0, "y0": -228.0, "x1": -110.0, "y1": -108.0, "cnt": 3, "w": 6.0},
			{"x0": -76.0, "y0": -274.0, "x1": -58.0, "y1": -162.0, "cnt": 4, "w": 11.0},
			{"x0": -34.0, "y0": -148.0, "x1": -16.0, "y1": -68.0, "cnt": 3, "w": 8.0},
			{"x0": 38.0, "y0": -62.0, "x1": 48.0, "y1": -6.0, "cnt": 4, "w": 9.0},
		]
		for st in streams:
			var cnt: int = st["cnt"]
			for s in range(cnt):
				var u: float = (float(s) / float(maxi(1, cnt - 1)) - 0.5) if cnt > 1 else 0.0
				var phase := fmod(_time * 2.4 + float(s) * 0.27 + float(st["x0"]) * 0.01, 1.0)
				var sx0: float = float(st["x0"]) + u * float(st["w"])
				var sx1: float = float(st["x1"]) + u * float(st["w"])
				var x_a := lerpf(sx0, sx1, phase)
				var y_a := lerpf(float(st["y0"]), float(st["y1"]), phase)
				var phase2 := minf(1.0, phase + 0.28)
				var x_b := lerpf(sx0, sx1, phase2)
				var y_b := lerpf(float(st["y0"]), float(st["y1"]), phase2)
				_mid_layer.draw_line(Vector2(x_a, y_a), Vector2(x_b, y_b), Color(0.90, 0.98, 1.0, 0.58), 2.4, true)

		# Plunge splash ripple
		for r_idx in range(3):
			var cx_f := 15.0 + float(r_idx - 1) * 42.0
			var pulse := 1.0 + sin(_time * 4.2 + float(r_idx)) * 0.14
			_mid_layer.draw_colored_polygon(
				PackedVector2Array([
					Vector2(cx_f - 28.0 * pulse, -2.0),
					Vector2(cx_f, -11.0 * pulse),
					Vector2(cx_f + 28.0 * pulse, -2.0),
					Vector2(cx_f, 4.0)
				]),
				Color(0.88, 0.97, 1.0, 0.52)
			)
	else:
		# Cheeyappara stepped basin + high rock-wall shimmer cascades
		_mid_layer.draw_colored_polygon(
			PackedVector2Array([Vector2(-135, 16), Vector2(-60, -6), Vector2(138, -6), Vector2(180, 16)]),
			Color(0.08, 0.27, 0.24, 0.90)
		)
		_mid_layer.draw_colored_polygon(
			PackedVector2Array([Vector2(-48, 2), Vector2(130, 2), Vector2(115, 12), Vector2(-36, 12)]),
			Color(0.46, 0.74, 0.74, 0.56)
		)

		var streams := [
			{"x0": 98.0, "y0": -288.0, "x1": 74.0, "y1": -148.0, "cnt": 5, "w": 16.0},
			{"x0": 52.0, "y0": -136.0, "x1": 24.0, "y1": -6.0, "cnt": 6, "w": 22.0},
			{"x0": 146.0, "y0": -250.0, "x1": 124.0, "y1": -125.0, "cnt": 3, "w": 8.0},
		]
		for st in streams:
			var cnt: int = st["cnt"]
			for s in range(cnt):
				var u: float = (float(s) / float(maxi(1, cnt - 1)) - 0.5) if cnt > 1 else 0.0
				var phase := fmod(_time * 2.7 + float(s) * 0.21 + float(st["y0"]) * 0.01, 1.0)
				var sx0: float = float(st["x0"]) + u * float(st["w"])
				var sx1: float = float(st["x1"]) + u * float(st["w"])
				var x_a := lerpf(sx0, sx1, phase)
				var y_a := lerpf(float(st["y0"]), float(st["y1"]), phase)
				var phase2 := minf(1.0, phase + 0.26)
				var x_b := lerpf(sx0, sx1, phase2)
				var y_b := lerpf(float(st["y0"]), float(st["y1"]), phase2)
				_mid_layer.draw_line(Vector2(x_a, y_a), Vector2(x_b, y_b), Color(0.92, 0.99, 1.0, 0.62), 2.6, true)

		for r_idx in range(4):
			var cx_f := -18.0 + float(r_idx) * 34.0
			var pulse := 1.0 + sin(_time * 4.8 + float(r_idx) * 1.1) * 0.14
			_mid_layer.draw_colored_polygon(
				PackedVector2Array([
					Vector2(cx_f - 24.0 * pulse, -2.0),
					Vector2(cx_f, -12.0 * pulse),
					Vector2(cx_f + 24.0 * pulse, -2.0),
					Vector2(cx_f, 4.0)
				]),
				Color(0.90, 0.98, 1.0, 0.56)
			)


func _draw_foreground() -> void:
	# Painterly boulders & ferns are child Sprite2D nodes inside ForegroundLayer
	pass
