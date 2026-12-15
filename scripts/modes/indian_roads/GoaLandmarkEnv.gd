class_name GoaLandmarkEnv
extends Node2D

## GoaLandmarkEnv: Layered organic painterly environmental compositions for natural Goa attractions.
## Uses feathered cliff/coastal artwork, multi-stream animated waterfalls, plunge pools,
## crescent turquoise bay waves, grounded boulders/ferns, and atmospheric mist — zero rectangular panels.

enum EnvKind {
	PALOLEM_BEACH,
	DUDHSAGAR_FALLS,
}

const CLIFF_BACKDROP_PATH := "res://assets/backgrounds/goa/waterfalls/dudhsagar_cliff_backdrop.png"
const BOULDERS_TEX_PATH := "res://assets/backgrounds/kerala/props/fg_wet_boulders.png"
const FERN_TEX_PATH := "res://assets/backgrounds/kerala/props/fg_fern_tuft.png"
const PALM_TEX_PATH := "res://assets/backgrounds/kerala/props/tree_coconut_palm.png"
const GShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")

const CLIFF_FEATHER_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float ridge = 0.06 + 0.07 * sin(UV.x * 8.2) + 0.04 * cos(UV.x * 18.0);
	float side_taper = pow(clamp((UV.x - 0.5) * 2.0, -1.0, 1.0), 2.0) * 0.28;
	float edge_l = smoothstep(0.0, 0.32, UV.x);
	float edge_r = smoothstep(1.0, 0.68, UV.x);
	float edge_t = smoothstep(ridge + side_taper, ridge + side_taper + 0.22, UV.y);
	float edge_b = smoothstep(1.0, 0.86, UV.y);
	tex.a *= edge_l * edge_r * edge_t * edge_b;
	COLOR = tex;
}
"""

var env_kind: EnvKind = EnvKind.PALOLEM_BEACH
var _time: float = 0.0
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
	_time += delta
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
	# 1. Painterly Western Ghats stepped granite cliff + multi-tier waterfall backdrop (no rectangular edge)
	if ResourceLoader.exists(CLIFF_BACKDROP_PATH):
		var c_tex := load(CLIFF_BACKDROP_PATH) as Texture2D
		if c_tex:
			_cliff_sprite = Sprite2D.new()
			_cliff_sprite.name = "DudhsagarCliffBackdrop"
			_cliff_sprite.texture = c_tex
			var cw := float(c_tex.get_width())
			var ch := float(c_tex.get_height())
			var s := 0.86
			_cliff_sprite.scale = Vector2(s, s)
			# Ground plunge pool slightly below road horizon so boulder base sinks seamlessly behind shoulder
			_cliff_sprite.position = Vector2(0.0, 28.0 - (ch * s * 0.5))
			_cliff_sprite.z_index = -1
			var sh := Shader.new()
			sh.code = CLIFF_FEATHER_SHADER
			var mat := ShaderMaterial.new()
			mat.shader = sh
			_cliff_sprite.material = mat
			add_child(_cliff_sprite)

	# 2. Animated water & pool shimmer overlay sits at z_index = 0 in front of cliff rock face
	_water_node.z_index = 0

	# 3. Foreground wet river boulders + lush Ghats ferns grounding bottom lip (z_index = 1)
	if ResourceLoader.exists(BOULDERS_TEX_PATH):
		var b_tex := load(BOULDERS_TEX_PATH) as Texture2D
		if b_tex:
			for bx in [-175.0, -45.0, 145.0]:
				var b := Sprite2D.new()
				b.texture = b_tex
				b.scale = Vector2(1.05, 1.0)
				b.flip_h = bx > 0.0
				b.position = Vector2(bx, 12.0)
				b.z_index = 1
				b.material = GShadowHelper.get_shared_prop_depth_material()
				GShadowHelper.attach_shadow(self, Vector2(bx + 2.5, 22.0), 82.0, 14.0, 0.34, 0, false, false)
				add_child(b)

	if ResourceLoader.exists(FERN_TEX_PATH):
		var f_tex := load(FERN_TEX_PATH) as Texture2D
		if f_tex:
			for fx in [-215.0, -110.0, 95.0, 205.0]:
				var f := Sprite2D.new()
				f.texture = f_tex
				f.scale = Vector2(0.95, 0.95)
				f.flip_h = fx < 0.0
				f.position = Vector2(fx, 10.0)
				f.z_index = 1
				f.material = GShadowHelper.get_shared_foliage_wind_material()
				add_child(f)

	# 4. Waterfall mist plume over emerald plunge pool (preserves DudhsagarMist node name!)
	_mist_particles = CPUParticles2D.new()
	_mist_particles.name = "DudhsagarMist"
	_mist_particles.position = Vector2(12.0, -24.0)
	_mist_particles.z_index = 2
	_mist_particles.texture = _create_soft_mist_texture()
	_mist_particles.amount = 34
	_mist_particles.lifetime = 2.0
	_mist_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_mist_particles.emission_rect_extents = Vector2(105.0, 18.0)
	_mist_particles.direction = Vector2(0.0, -1.0)
	_mist_particles.spread = 48.0
	_mist_particles.gravity = Vector2(0.0, -14.0)
	_mist_particles.initial_velocity_min = 12.0
	_mist_particles.initial_velocity_max = 36.0
	_mist_particles.scale_amount_min = 0.65
	_mist_particles.scale_amount_max = 1.45
	_mist_particles.color = Color(0.94, 0.99, 1.0, 0.34)
	add_child(_mist_particles)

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
	# Painterly leaning coconut palms framing Palolem cove organically behind road shoulder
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
				spr.position = Vector2(cfg["x"], 14.0 - ph * 0.5)
				spr.modulate = Color(1.04, 0.94, 0.85, 0.96)
				spr.z_index = -1
				add_child(spr)

	if ResourceLoader.exists(BOULDERS_TEX_PATH):
		var b_tex := load(BOULDERS_TEX_PATH) as Texture2D
		if b_tex:
			for bx in [-210.0, 195.0]:
				var b := Sprite2D.new()
				b.texture = b_tex
				b.scale = Vector2(0.95, 0.90)
				b.flip_h = bx > 0.0
				b.position = Vector2(bx, 10.0)
				b.modulate = Color(0.86, 0.78, 0.72, 1.0)
				b.z_index = 1
				add_child(b)

func _on_draw_env() -> void:
	if env_kind == EnvKind.PALOLEM_BEACH:
		_draw_palolem_beach()
	elif env_kind == EnvKind.DUDHSAGAR_FALLS:
		_draw_dudhsagar_streams()

func _draw_dudhsagar_streams() -> void:
	# Animate frothy white water streams originating directly at cliff gorge (+68, -285)
	# cascading across the lower ledges down into the plunge pool (-110..+95, -24..+6)
	var upper_x := 66.0
	var top_y := -278.0
	var mid_y := -170.0
	var base_y := -20.0

	for lane in range(5):
		var frac := float(lane) / 4.0
		var phase := fposmod(_time * (1.25 + frac * 0.18) + frac * 0.37, 1.0)
		# Upper vertical gorge stream -> lower diagonal wide fan
		var x_top := upper_x - 10.0 + frac * 22.0
		var x_mid := 42.0 - frac * 26.0
		var x_bot := -65.0 + frac * 145.0
		for seg in range(5):
			var t0 := fposmod(phase + float(seg) * 0.20, 1.0)
			var t1 := minf(1.0, t0 + 0.13)
			var p0 := _eval_fall_point(t0, x_top, x_mid, x_bot, top_y, mid_y, base_y)
			var p1 := _eval_fall_point(t1, x_top, x_mid, x_bot, top_y, mid_y, base_y)
			var alpha := sin(clampf(t0, 0.0, 1.0) * PI) * 0.65
			_water_node.draw_line(p0, p1, Color(0.95, 0.99, 1.0, alpha), 3.6 - frac * 0.4, true)

	# Plunge pool gentle emerald ripples & white foam spray at bottom of rock steps
	for r in range(3):
		var rp := fposmod(_time * 0.55 + float(r) * 0.33, 1.0)
		var rx := -12.0 + float(r - 1) * 44.0
		var rw := lerpf(16.0, 56.0, rp)
		var ra := (1.0 - rp) * 0.42
		_water_node.draw_line(
			Vector2(rx - rw, -12.0 + float(r) * 5.0),
			Vector2(rx + rw, -12.0 + float(r) * 5.0),
			Color(0.90, 0.99, 1.0, ra),
			2.4,
			true
		)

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
