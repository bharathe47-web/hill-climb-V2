class_name GoaLandmarkEnv
extends Node2D

## GoaLandmarkEnv: Layered organic painterly environmental compositions for natural Goa attractions.
## Uses feathered cliff/coastal artwork, multi-stream animated waterfalls, plunge pools,
## crescent turquoise bay waves, grounded boulders/ferns, and atmospheric mist — zero rectangular panels.

enum EnvKind {
	PALOLEM_BEACH,
	DUDHSAGAR_FALLS,
}

const CLIFF_BACKDROP_PATH := "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/waterfalls/dudhsagar_cliff_backdrop.png"
const BOULDERS_TEX_PATH := "res://assets/modes/indian_roadways/maps/optional/map_02/locations/v3/foreground/fg_coastal_rocks_3.png"
const FERN_TEX_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/fg_fern_tuft.png"
const PALM_TEX_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/tree_coconut_palm.png"
const GShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")

const CLIFF_FEATHER_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float ridge = 0.06 + 0.07 * sin(UV.x * 8.2) + 0.04 * cos(UV.x * 18.0);
	float side_taper = pow(clamp((UV.x - 0.5) * 2.0, -1.0, 1.0), 2.0) * 0.28;
	float edge_l = smoothstep(0.0, 0.30, UV.x);
	float edge_r = smoothstep(1.0, 0.70, UV.x);
	float edge_t = smoothstep(ridge + side_taper, ridge + side_taper + 0.22, UV.y);
	float edge_b = smoothstep(0.99, 0.78, UV.y);
	tex.a *= edge_l * edge_r * edge_t * edge_b;
	COLOR = tex;
}
"""

var env_kind: EnvKind = EnvKind.PALOLEM_BEACH
var _time: float = 0.0
var _redraw_accum: float = 0.0
var _water_node: Node2D = null
var _mist_particles: CPUParticles2D = null
var _cliff_sprite: Sprite2D = null

func configure(kind: EnvKind) -> void:
	env_kind = kind
	_rebuild()

func _ready() -> void:
	set_process(true)
	if _water_node == null:
		_rebuild()

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_redraw_accum += delta
	var qm := get_node_or_null("/root/QualityManager")
	var interval := 0.1 if (qm != null and qm.has_method("is_low") and qm.is_low()) else 0.066
	if _redraw_accum >= interval:
		_redraw_accum = 0.0
		if is_instance_valid(_water_node):
			_water_node.queue_redraw()

func _rebuild() -> void:
	for ch in get_children():
		ch.queue_free()

	_water_node = Node2D.new()
	_water_node.name = "EnvLayers"
	_water_node.z_index = 0
	_water_node.draw.connect(_on_draw_env)
	add_child(_water_node)

	if env_kind == EnvKind.DUDHSAGAR_FALLS:
		_build_dudhsagar_layers()
	elif env_kind == EnvKind.PALOLEM_BEACH:
		_build_palolem_layers()

func _build_dudhsagar_layers() -> void:
	# Waterfalls removed globally: replace with lush Mollem Western Ghats painterly banyan & palm grove strictly behind road & car (z <= -2)
	_water_node.z_index = -3
	const JUNGLE_TREE_PATH := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/tree_tropical_jungle.png"
	if ResourceLoader.exists(JUNGLE_TREE_PATH):
		var jt_tex := load(JUNGLE_TREE_PATH) as Texture2D
		if jt_tex:
			for cfg in [
				{"x": -92.0, "h": 215.0, "flip": false},
				{"x": 86.0, "h": 195.0, "flip": true},
			]:
				var jt := Sprite2D.new()
				jt.texture = jt_tex
				var sc: float = float(cfg["h"]) / maxf(1.0, float(jt_tex.get_height()))
				jt.scale = Vector2(sc, sc)
				jt.flip_h = cfg["flip"]
				jt.position = Vector2(cfg["x"], 8.0 - float(cfg["h"]) * 0.48)
				jt.z_index = -3
				jt.material = GShadowHelper.get_shared_foliage_wind_material()
				GShadowHelper.attach_shadow(self, Vector2(float(cfg["x"]), 6.0), 175.0, 20.0, 0.30, -3, false, false)
				add_child(jt)

	# Grounded rainforest ferns along hill base behind road (z_index = -2)
	if ResourceLoader.exists(FERN_TEX_PATH):
		var f_tex := load(FERN_TEX_PATH) as Texture2D
		if f_tex:
			for fx in [-185.0, -110.0, -35.0, 48.0, 128.0, 196.0]:
				var f := Sprite2D.new()
				f.texture = f_tex
				f.scale = Vector2(0.78, 0.78)
				f.flip_h = fx < 0.0
				f.position = Vector2(fx, -4.0)
				f.z_index = -2
				f.material = GShadowHelper.get_shared_foliage_wind_material()
				add_child(f)

	# Tropical Western Ghats palms framing grove behind road (z_index = -2)
	if ResourceLoader.exists(PALM_TEX_PATH):
		var p_tex := load(PALM_TEX_PATH) as Texture2D
		if p_tex:
			for cfg in [
				{"x": -165.0, "sx": 0.34, "sy": 0.34, "rot": -0.06, "flip": false},
				{"x": 152.0, "sx": 0.38, "sy": 0.38, "rot": 0.07, "flip": true},
			]:
				var spr := Sprite2D.new()
				spr.texture = p_tex
				spr.flip_h = cfg["flip"]
				spr.scale = Vector2(cfg["sx"], cfg["sy"])
				spr.rotation = cfg["rot"]
				var ph := float(p_tex.get_height()) * float(cfg["sy"])
				spr.position = Vector2(cfg["x"], 4.0 - ph * 0.5)
				spr.modulate = Color(0.92, 1.0, 0.92, 0.96)
				spr.z_index = -2
				add_child(spr)

func _create_soft_mist_texture() -> Texture2D:
	var size := 48
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	var radius := size * 0.48
	for y in range(size):
		for x in range(size):
			var d := Vector2(x, y).distance_to(center) / radius
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.8)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)

func _build_palolem_layers() -> void:
	# Painterly leaning coconut palms framing Palolem cove behind road & car (z = -2)
	_water_node.z_index = -3
	if ResourceLoader.exists(PALM_TEX_PATH):
		var p_tex := load(PALM_TEX_PATH) as Texture2D
		if p_tex:
			var configs := [
				{"x": -185.0, "sx": 0.42, "sy": 0.42, "rot": -0.08, "flip": false},
				{"x": -125.0, "sx": 0.34, "sy": 0.34, "rot": 0.06, "flip": true},
				{"x": 165.0, "sx": 0.40, "sy": 0.40, "rot": 0.09, "flip": true},
			]
			for cfg in configs:
				var spr := Sprite2D.new()
				spr.texture = p_tex
				spr.flip_h = cfg["flip"]
				spr.scale = Vector2(cfg["sx"], cfg["sy"])
				spr.rotation = cfg["rot"]
				var ph := float(p_tex.get_height()) * float(cfg["sy"])
				spr.position = Vector2(cfg["x"], 4.0 - ph * 0.5)
				spr.modulate = Color(1.04, 0.94, 0.85, 0.96)
				spr.z_index = -2
				add_child(spr)

func _on_draw_env() -> void:
	if env_kind == EnvKind.PALOLEM_BEACH:
		_draw_palolem_beach()
	elif env_kind == EnvKind.DUDHSAGAR_FALLS:
		_draw_dudhsagar_streams()

func _draw_dudhsagar_streams() -> void:
	# Painterly rainforest banyan grove, palms & ferns now replace waterfall & polygon hills cleanly
	pass

func _eval_fall_point(t: float, xt: float, xm: float, xb: float, yt: float, ym: float, yb: float) -> Vector2:
	if t < 0.38:
		var k := t / 0.38
		return Vector2(lerpf(xt, xm, k), lerpf(yt, ym, k))
	var k := (t - 0.38) / 0.62
	return Vector2(lerpf(xm, xb, k), lerpf(ym, yb, k))

func _draw_palolem_beach() -> void:
	# Soft feathered crescent lagoon + warm sunset golden sea shimmer fading smoothly to 0 alpha at +/-275px (NO box!)
	var steps := 18
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var x0 := lerpf(-275.0, 275.0, t0)
		var x1 := lerpf(-275.0, 275.0, t1)
		var edge_a0 := sin(t0 * PI)
		var edge_a1 := sin(t1 * PI)
		var sea_col0 := Color(0.14, 0.66, 0.72, 0.62 * edge_a0)
		var sea_col1 := Color(0.14, 0.66, 0.72, 0.62 * edge_a1)
		var y_top := -44.0 + cos((t0 - 0.5) * PI) * -8.0
		var y_top1 := -44.0 + cos((t1 - 0.5) * PI) * -8.0
		_water_node.draw_polygon(
			PackedVector2Array([Vector2(x0, y_top), Vector2(x1, y_top1), Vector2(x1, 6.0), Vector2(x0, 6.0)]),
			PackedColorArray([sea_col0, sea_col1, sea_col1, sea_col0])
		)

		var sand_col0 := Color(0.92, 0.78, 0.54, 0.78 * edge_a0)
		var sand_col1 := Color(0.92, 0.78, 0.54, 0.78 * edge_a1)
		_water_node.draw_polygon(
			PackedVector2Array([Vector2(x0, 2.0), Vector2(x1, 2.0), Vector2(x1, 34.0), Vector2(x0, 34.0)]),
			PackedColorArray([sand_col0, sand_col1, Color(0.76, 0.62, 0.39, 0.0), Color(0.76, 0.62, 0.39, 0.0)])
		)

	# Animated golden coastal sun reflections & curved crescent sea foam swash
	var foam_sway := sin(_time * 1.45) * 4.0
	var shimmer_x := -10.0 + sin(_time * 0.9) * 14.0
	for k in range(4):
		var wy := -30.0 + float(k) * 7.5
		var ww := 56.0 - float(k) * 8.0
		_water_node.draw_line(
			Vector2(shimmer_x - ww, wy),
			Vector2(shimmer_x + ww, wy),
			Color(1.0, 0.86, 0.56, 0.34 - float(k) * 0.06),
			2.6,
			true
		)

	for s in range(16):
		var u0 := float(s) / 16.0
		var u1 := float(s + 1) / 16.0
		var fx0 := lerpf(-240.0, 240.0, u0)
		var fx1 := lerpf(-240.0, 240.0, u1)
		var fy0 := 2.0 - sin(u0 * PI) * 8.0 + foam_sway
		var fy1 := 2.0 - sin(u1 * PI) * 8.0 + foam_sway
		var fa := minf(sin(u0 * PI), sin(u1 * PI)) * 0.75
		_water_node.draw_line(Vector2(fx0, fy0), Vector2(fx1, fy1), Color(0.96, 0.99, 1.0, fa), 3.2, true)
