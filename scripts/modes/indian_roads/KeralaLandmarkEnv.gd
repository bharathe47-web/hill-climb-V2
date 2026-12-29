class_name KeralaLandmarkEnv
extends Node2D

## KeralaLandmarkEnv: Painterly animated 2D waterfall cliff compositions for Valara & Cheeyappara.
## Combines illustrated Western Ghats wet-basalt cliff backdrops (feathered into valley mist)
## with animated falling cascade shimmer ribbons, misty emerald plunge pools, and rising spray.

enum EnvKind {
	VALARA_WATERFALLS,
	CHEEYAPPARA_WATERFALLS,
}

const VALARA_CLIFF_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/waterfalls/valara_cliff_backdrop.png"
const CHEEYAPPARA_CLIFF_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/waterfalls/cheeyappara_cliff_backdrop.png"
const FERN_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/fg_fern_tuft.png"
const BOULDER_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/fg_wet_boulders.png"
const KShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")

@export var env_kind: EnvKind = EnvKind.VALARA_WATERFALLS

var _time: float = 0.0
var _redraw_accum: float = 0.0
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
	if not visible:
		return
	_time += delta
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if is_instance_valid(cam):
		_world_cam_x = cam.get_screen_center_position().x
		var dx := global_position.x - _world_cam_x
		if is_instance_valid(_backdrop_layer):
			_backdrop_layer.position.x = -dx * 0.05
	_redraw_accum += delta
	var qm := get_node_or_null("/root/QualityManager")
	var interval := 0.1 if (qm != null and qm.has_method("is_low") and qm.is_low()) else 0.066
	if _redraw_accum >= interval:
		_redraw_accum = 0.0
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

	# All waterfalls, falling cascade ribbons, and waterfall mist removed globally;
	# replaced with painterly 2.5D tropical banyan grove & grounded ferns behind the road.
	const JUNGLE_TREE_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/tree_tropical_jungle.png"
	if ResourceLoader.exists(JUNGLE_TREE_PATH):
		var jt_tex := load(JUNGLE_TREE_PATH) as Texture2D
		if jt_tex:
			for cfg in [
				{"x": -105.0, "h": 225.0, "flip": false},
				{"x": 92.0, "h": 205.0, "flip": true},
			]:
				var jt := Sprite2D.new()
				jt.texture = jt_tex
				var sc: float = float(cfg["h"]) / maxf(1.0, float(jt_tex.get_height()))
				jt.scale = Vector2(sc, sc)
				jt.flip_h = cfg["flip"]
				jt.position = Vector2(cfg["x"], 14.0 - float(cfg["h"]) * 0.47)
				jt.z_index = -3
				jt.material = KShadowHelper.get_shared_foliage_wind_material()
				KShadowHelper.attach_shadow(_backdrop_layer, Vector2(float(cfg["x"]), 14.0), 175.0, 20.0, 0.28, -3, false, false)
				_backdrop_layer.add_child(jt)

	_mid_layer = Node2D.new()
	_mid_layer.name = "MidgroundLayer"
	_mid_layer.z_index = -3
	_mid_layer.draw.connect(_draw_midground)
	add_child(_mid_layer)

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
	# Painterly banyan grove, boulders & ferns replace waterfall & flat polygon silhouettes cleanly
	pass


func _draw_foreground() -> void:
	# Painterly boulders & ferns are child Sprite2D nodes inside ForegroundLayer
	pass
