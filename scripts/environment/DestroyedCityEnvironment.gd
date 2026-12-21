class_name DestroyedCityEnvironment
extends ParallaxBackground

## DestroyedCityEnvironment: High-depth 2.5D parallax background for Survival Destroyed City.
## Matches Endless Map's multi-plane atmospheric crispness: smooth sunset gradient sky with
## solar corona, wispy dusk clouds, shader-lit distant & midground ruined skylines, broken
## highway overpasses, silhouetted foreground ruins, and drifting glowing ash embers.

const SHADER_RIDGE_DEPTH := preload("res://scripts/shaders/parallax_ridge_depth.gdshader")
const SHADER_FOLIAGE_WIND := preload("res://scripts/shaders/foliage_wind_depth.gdshader")
const TEX_CIRRUS_CLOUD := preload("res://assets/environment/clouds/cloud_cirrus_03.png")
const TEX_CUMULUS_CLOUD := preload("res://assets/environment/clouds/cloud_cumulus_01.png")

@export var cloud_drift_speed: float = 12.0
@export var enable_dust_drift: bool = true

@onready var sky_layer: ParallaxLayer = get_node_or_null("SkyLayer")
@onready var cloud_layer: ParallaxLayer = get_node_or_null("CloudLayer")
@onready var smoke_layer: ParallaxLayer = get_node_or_null("DistantSkylineLayer")
@onready var midground_layer: ParallaxLayer = get_node_or_null("MidgroundLayer")
@onready var foreground_layer: ParallaxLayer = get_node_or_null("ForegroundPropsLayer")
@onready var atmosphere_layer: CanvasLayer = get_node_or_null("AtmosphereOverlayLayer")

var _far_cloud_layer: ParallaxLayer = null
var _embers: Array[Dictionary] = []
var _ember_time: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 20261219
	_upgrade_sky_and_sun()
	_upgrade_clouds()
	_upgrade_distant_skyline()
	_upgrade_midground_ruins()
	_upgrade_foreground_silhouettes()
	_setup_atmospheric_embers()

func _process(delta: float) -> void:
	if is_instance_valid(cloud_layer):
		cloud_layer.motion_offset.x += cloud_drift_speed * delta
	if is_instance_valid(_far_cloud_layer):
		_far_cloud_layer.motion_offset.x += (cloud_drift_speed * 0.42) * delta
	_update_embers(delta)

func _upgrade_sky_and_sun() -> void:
	if not is_instance_valid(sky_layer):
		return
	var sky_tex_node := sky_layer.get_node_or_null("SkyTexture") as TextureRect
	if is_instance_valid(sky_tex_node):
		sky_tex_node.visible = false

	# Smooth anti-banded gradient sunset sky dome
	if sky_layer.get_node_or_null("SmoothSunsetDome") == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color(0.11, 0.08, 0.14, 1.0),
			Color(0.28, 0.13, 0.16, 1.0),
			Color(0.58, 0.24, 0.16, 1.0),
			Color(0.86, 0.46, 0.22, 1.0),
			Color(0.95, 0.68, 0.36, 1.0),
			Color(0.45, 0.25, 0.18, 1.0),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.22, 0.46, 0.68, 0.84, 1.0])
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.width = 4
		gtex.height = 512
		gtex.fill_from = Vector2(0.5, 0.0)
		gtex.fill_to = Vector2(0.5, 1.0)
		var rect := TextureRect.new()
		rect.name = "SmoothSunsetDome"
		rect.texture = gtex
		rect.offset_left = -2500.0
		rect.offset_top = -1200.0
		rect.offset_right = 6500.0
		rect.offset_bottom = 1400.0
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky_layer.add_child(rect)

	# Realistic sunset sun with smooth exponential atmospheric corona (zero stepped polygon discs)
	if sky_layer.get_node_or_null("RealisticSunSprite") == null:
		var sun_shader := load("res://scripts/shaders/realistic_sun.gdshader") as Shader
		var sun_spr := Sprite2D.new()
		sun_spr.name = "RealisticSunSprite"
		var qimg := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		qimg.fill(Color.WHITE)
		sun_spr.texture = ImageTexture.create_from_image(qimg)
		sun_spr.centered = true
		sun_spr.position = Vector2(960.0, 178.0)
		sun_spr.scale = Vector2(8.8, 8.8)
		if sun_shader != null:
			var smat := ShaderMaterial.new()
			smat.shader = sun_shader
			smat.set_shader_parameter("core_color", Color(1.0, 0.96, 0.82, 1.0))
			smat.set_shader_parameter("limb_color", Color(1.0, 0.72, 0.34, 1.0))
			smat.set_shader_parameter("glow_color", Color(0.98, 0.54, 0.20, 1.0))
			smat.set_shader_parameter("disc_radius", 0.072)
			smat.set_shader_parameter("glow_strength", 0.68)
			smat.set_shader_parameter("glow_falloff", 4.0)
			smat.set_shader_parameter("ignore_texture_alpha", false)
			sun_spr.material = smat
		sky_layer.add_child(sun_spr)

func _upgrade_clouds() -> void:
	if not is_instance_valid(cloud_layer):
		return
	# Hide low-res blocky cloud sprites while leaving nodes intact
	for n in ["Clouds", "CloudsUpper"]:
		var sp := cloud_layer.get_node_or_null(n) as CanvasItem
		if is_instance_valid(sp):
			sp.visible = false
	cloud_layer.motion_scale = Vector2(0.055, 0.02)
	cloud_layer.motion_mirroring = Vector2(2200.0, 0.0)

	# Upper wispy dusk clouds
	if not is_instance_valid(_far_cloud_layer):
		_far_cloud_layer = ParallaxLayer.new()
		_far_cloud_layer.name = "FarDuskCloudsLayer"
		_far_cloud_layer.motion_scale = Vector2(0.025, 0.01)
		_far_cloud_layer.motion_mirroring = Vector2(2400.0, 0.0)
		add_child(_far_cloud_layer)
		move_child(_far_cloud_layer, cloud_layer.get_index())

	if _far_cloud_layer.get_child_count() == 0:
		for x0 in [240.0, 920.0, 1640.0, 2120.0]:
			var sp_far := Sprite2D.new()
			sp_far.texture = TEX_CIRRUS_CLOUD
			sp_far.position = Vector2(x0, 74.0 + _rng.randf_range(-16.0, 18.0))
			sp_far.scale = Vector2(1.25, 1.05)
			sp_far.modulate = Color(0.95, 0.62, 0.36, 0.42)
			_far_cloud_layer.add_child(sp_far)

	if cloud_layer.get_node_or_null("CrispDuskCloud_0") == null:
		for i in range(4):
			var sp_c := Sprite2D.new()
			sp_c.name = "CrispDuskCloud_%d" % i
			sp_c.texture = TEX_CUMULUS_CLOUD
			sp_c.position = Vector2(260.0 + float(i) * 520.0, 134.0 + float(i % 2) * 26.0)
			sp_c.scale = Vector2(1.38, 1.12)
			sp_c.flip_h = (i % 2 == 1)
			sp_c.modulate = Color(0.56, 0.28, 0.24, 0.58)
			cloud_layer.add_child(sp_c)

func _upgrade_distant_skyline() -> void:
	if not is_instance_valid(smoke_layer):
		return
	smoke_layer.motion_scale = Vector2(0.08, 0.04)
	smoke_layer.motion_mirroring = Vector2(2560.0, 0.0)
	# Hide upscaled pixel-art sprite walls that caused stair-stepped blocks
	for n in ["DistantWideSkyline", "Skyline", "SmokePlumes", "AtmosphericHaze", "Towers"]:
		var node := smoke_layer.get_node_or_null(n) as CanvasItem
		if is_instance_valid(node):
			node.visible = false

	if smoke_layer.get_node_or_null("CrispDistantSkyline") == null:
		var pts := _build_ruined_skyline_polygon(2560.0, 445.0, 1280, [
			[0, 68, 175], [85, 145, 195], [160, 215, 255], [225, 310, 220], [340, 420, 310],
			[455, 535, 215], [560, 670, 285], [700, 770, 195], [810, 910, 330],
			[945, 1020, 235], [1070, 1185, 295], [1220, 1310, 205], [1345, 1455, 320],
			[1490, 1575, 240], [1615, 1730, 300], [1765, 1860, 210], [1900, 2020, 315],
			[2060, 2155, 225], [2195, 2320, 285], [2360, 2465, 215], [2490, 2560, 180],
		], true)
		var poly := Polygon2D.new()
		poly.name = "CrispDistantSkyline"
		poly.color = Color(0.28, 0.16, 0.16, 0.96)
		poly.polygon = pts
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_RIDGE_DEPTH
		mat.set_shader_parameter("top_y", 110.0)
		mat.set_shader_parameter("bottom_y", 490.0)
		mat.set_shader_parameter("ridge_light_tint", Vector3(1.0, 0.72, 0.42))
		mat.set_shader_parameter("valley_mist_tint", Vector3(0.76, 0.44, 0.28))
		mat.set_shader_parameter("ridge_highlight", 0.22)
		mat.set_shader_parameter("mist_strength", 0.44)
		poly.material = mat
		smoke_layer.add_child(poly)

		# Smooth atmospheric smoke plumes drifting up behind distant ruins
		for px in [380.0, 1080.0, 1660.0, 2240.0]:
			var plume := Polygon2D.new()
			plume.color = Color(0.22, 0.14, 0.15, 0.28)
			plume.polygon = PackedVector2Array([
				Vector2(px - 18.0, 250.0), Vector2(px + 22.0, 250.0),
				Vector2(px + 135.0, 65.0), Vector2(px + 18.0, 52.0),
			])
			smoke_layer.add_child(plume)

func _upgrade_midground_ruins() -> void:
	if not is_instance_valid(midground_layer):
		return
	midground_layer.motion_scale = Vector2(0.18, 0.08)
	midground_layer.motion_mirroring = Vector2(2560.0, 0.0)
	for child in midground_layer.get_children():
		if child is Sprite2D:
			child.visible = false

	if midground_layer.get_node_or_null("CrispMidgroundRuins") == null:
		var holder := Node2D.new()
		holder.name = "CrispMidgroundRuins"
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_RIDGE_DEPTH
		mat.set_shader_parameter("top_y", 170.0)
		mat.set_shader_parameter("bottom_y", 560.0)
		mat.set_shader_parameter("ridge_light_tint", Vector3(0.98, 0.68, 0.36))
		mat.set_shader_parameter("valley_mist_tint", Vector3(0.56, 0.34, 0.24))
		mat.set_shader_parameter("ridge_highlight", 0.24)
		mat.set_shader_parameter("mist_strength", 0.36)

		# Shattered high-rise concrete towers + broken highway overpass arches
		var mid_poly := Polygon2D.new()
		mid_poly.color = Color(0.18, 0.12, 0.13, 0.98)
		mid_poly.material = mat
		mid_poly.polygon = _build_ruined_skyline_polygon(2560.0, 520.0, 1280, [
			[90, 225, 290], [310, 445, 235], [560, 720, 325], [840, 965, 255],
			[1080, 1245, 310], [1370, 1510, 240], [1640, 1790, 330], [1930, 2070, 260],
			[2200, 2355, 295],
		], false)
		holder.add_child(mid_poly)

		# Warm sunset light glints inside broken concrete window bays + roof rebar spines
		for b_cfg in [
			[115.0, 210.0, 285.0], [585.0, 695.0, 240.0], [1105.0, 1220.0, 255.0], [1665.0, 1765.0, 235.0], [2225.0, 2330.0, 260.0]
		]:
			var x0: float = b_cfg[0]
			var x1: float = b_cfg[1]
			var top_y: float = b_cfg[2]
			var lit_rim := Line2D.new()
			lit_rim.points = PackedVector2Array([Vector2(x0, 470.0), Vector2(x0, top_y), Vector2(x1 * 0.35 + x0 * 0.65, top_y + 12.0)])
			lit_rim.width = 2.6
			lit_rim.default_color = Color(0.95, 0.62, 0.32, 0.34)
			holder.add_child(lit_rim)
			for row in range(3):
				var wy := top_y + 28.0 + float(row) * 34.0
				for col in range(3):
					var wx := x0 + 18.0 + float(col) * ((x1 - x0 - 36.0) * 0.45)
					var wrect := Polygon2D.new()
					wrect.color = Color(0.86, 0.46, 0.22, 0.30 if (row + col) % 2 == 0 else 0.14)
					wrect.polygon = PackedVector2Array([
						Vector2(wx, wy), Vector2(wx + 14.0, wy),
						Vector2(wx + 14.0, wy + 18.0), Vector2(wx, wy + 18.0),
					])
					holder.add_child(wrect)

		# Shattered highway overpass arch span across center of tile
		var overpass := Polygon2D.new()
		overpass.color = Color(0.16, 0.11, 0.11, 0.96)
		overpass.polygon = PackedVector2Array([
			Vector2(1820.0, 395.0), Vector2(2140.0, 372.0), Vector2(2152.0, 394.0),
			Vector2(2040.0, 405.0), Vector2(2048.0, 560.0), Vector2(2005.0, 560.0),
			Vector2(2000.0, 412.0), Vector2(1885.0, 422.0), Vector2(1892.0, 560.0),
			Vector2(1852.0, 560.0), Vector2(1848.0, 424.0), Vector2(1816.0, 418.0),
		])
		holder.add_child(overpass)
		midground_layer.add_child(holder)

func _upgrade_foreground_silhouettes() -> void:
	if not is_instance_valid(foreground_layer):
		return
	foreground_layer.motion_scale = Vector2(0.28, 0.12)
	foreground_layer.motion_mirroring = Vector2(2400.0, 0.0)

	# Keep required test nodes grounded (bottom >= 410.0) and seated into a dark wasteland mound ridge
	var dead_tree := foreground_layer.get_node_or_null("DeadTree") as Sprite2D
	if is_instance_valid(dead_tree):
		dead_tree.visible = true
		dead_tree.modulate = Color(0.14, 0.09, 0.09, 0.94)
		dead_tree.scale = Vector2(0.72, 0.72)
		dead_tree.position = Vector2(650.0, 475.0)
		var wind_mat := ShaderMaterial.new()
		wind_mat.shader = SHADER_FOLIAGE_WIND
		dead_tree.material = wind_mat

	for hidden_name in ["Streetlight", "ElectricPole", "FallenBranch"]:
		var node := foreground_layer.get_node_or_null(hidden_name) as CanvasItem
		if is_instance_valid(node):
			node.visible = false

	if foreground_layer.get_node_or_null("CrispForegroundRuins") == null:
		var fg_holder := Node2D.new()
		fg_holder.name = "CrispForegroundRuins"
		# Continuous dark foreground wasteland ridge grounding dead trees & pylons cleanly
		var ridge_pts := PackedVector2Array([Vector2(0.0, 1280.0)])
		for ri in range(49):
			var rx := (float(ri) / 48.0) * 2400.0
			var ry := 535.0 - sin((float(ri) / 48.0) * TAU * 3.0) * 18.0 - cos((float(ri) / 48.0) * TAU * 7.0) * 7.0
			ridge_pts.append(Vector2(rx, ry))
		ridge_pts.append(Vector2(2400.0, 1280.0))
		var fg_ridge := Polygon2D.new()
		fg_ridge.color = Color(0.15, 0.10, 0.10, 0.96)
		fg_ridge.polygon = ridge_pts
		fg_holder.add_child(fg_ridge)
		# Tilted weathered transmission lattice pylons + snapped power lines
		for px in [290.0, 1180.0, 1980.0]:
			var tilt := -0.08 if px < 1000.0 else 0.06
			var pylon := Node2D.new()
			pylon.position = Vector2(px, 470.0)
			pylon.rotation = tilt
			var col_py := Color(0.14, 0.09, 0.09, 0.90)
			for seg in [
				[Vector2(-24.0, 220.0), Vector2(-6.0, -180.0), 3.6],
				[Vector2(24.0, 220.0), Vector2(6.0, -180.0), 3.6],
				[Vector2(-36.0, -125.0), Vector2(36.0, -125.0), 3.2],
				[Vector2(-28.0, -72.0), Vector2(28.0, -72.0), 2.8],
				[Vector2(-16.0, 110.0), Vector2(14.0, 25.0), 2.2],
				[Vector2(16.0, 110.0), Vector2(-12.0, 25.0), 2.2],
				[Vector2(-10.0, -15.0), Vector2(8.0, -110.0), 2.0],
			]:
				var line := Line2D.new()
				line.points = PackedVector2Array([seg[0], seg[1]])
				line.width = float(seg[2])
				line.default_color = col_py
				pylon.add_child(line)
			fg_holder.add_child(pylon)
		foreground_layer.add_child(fg_holder)

func _build_ruined_skyline_polygon(total_w: float, base_y: float, bottom_y: float, specs: Array, distant: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(Vector2(0.0, bottom_y))
	pts.append(Vector2(0.0, base_y - 120.0))
	for s in specs:
		var x0 := clampf(float(s[0]), 0.0, total_w)
		var x1 := clampf(float(s[1]), 0.0, total_w)
		var h := float(s[2])
		var roof_y := base_y - h
		var mid_x := lerpf(x0, x1, 0.56)
		if x0 > 2.0:
			pts.append(Vector2(x0 - 8.0, base_y - 4.0))
		pts.append(Vector2(x0, roof_y))
		pts.append(Vector2(mid_x - 14.0, roof_y + (10.0 if distant else 16.0)))
		pts.append(Vector2(mid_x, roof_y + (34.0 if distant else 48.0)))
		pts.append(Vector2(x1, roof_y + (22.0 if distant else 28.0)))
		if x1 < total_w - 2.0:
			pts.append(Vector2(x1 + 10.0, base_y - 2.0))
	pts.append(Vector2(total_w, base_y - 120.0))
	pts.append(Vector2(total_w, bottom_y))
	return pts

func _make_disc(node_name: String, pos: Vector2, radius: float, col: Color, segs: int) -> Polygon2D:
	var p := _make_ellipse(pos, radius, radius, col, segs)
	p.name = node_name
	return p

func _make_ellipse(pos: Vector2, rx: float, ry: float, col: Color, segs: int) -> Polygon2D:
	var p := Polygon2D.new()
	p.position = pos
	p.color = col
	var pts := PackedVector2Array()
	for i in range(segs):
		var a := (float(i) / float(segs)) * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	p.polygon = pts
	return p

func _setup_atmospheric_embers() -> void:
	if not is_instance_valid(atmosphere_layer):
		return
	var host := atmosphere_layer.get_node_or_null("EmberParticlesHost") as Node2D
	if not is_instance_valid(host):
		host = Node2D.new()
		host.name = "EmberParticlesHost"
		atmosphere_layer.add_child(host)
	_embers.clear()
	for i in range(28):
		var dot := _make_disc("Ember_%d" % i, Vector2.ZERO, _rng.randf_range(1.6, 3.2),
			Color(1.0, _rng.randf_range(0.45, 0.78), 0.18, _rng.randf_range(0.28, 0.65)), 8)
		host.add_child(dot)
		_embers.append({
			"node": dot,
			"x": _rng.randf_range(0.0, 1400.0),
			"y": _rng.randf_range(80.0, 760.0),
			"vx": _rng.randf_range(-42.0, -14.0),
			"vy": _rng.randf_range(-28.0, -8.0),
			"phase": _rng.randf_range(0.0, TAU),
		})

func _update_embers(delta: float) -> void:
	if _embers.is_empty():
		return
	_ember_time += delta
	var vp := get_viewport()
	var vw := vp.get_visible_rect().size.x if vp != null else 1280.0
	var vh := vp.get_visible_rect().size.y if vp != null else 720.0
	var dt := minf(delta, 0.05)
	for e in _embers:
		var node: Polygon2D = e["node"]
		if not is_instance_valid(node):
			continue
		e["x"] += (float(e["vx"]) + sin(_ember_time * 1.4 + float(e["phase"])) * 12.0) * dt
		e["y"] += float(e["vy"]) * dt
		if float(e["x"]) < -20.0:
			e["x"] += vw + 40.0
		if float(e["y"]) < -20.0:
			e["y"] += vh + 30.0
		node.position = Vector2(float(e["x"]), float(e["y"]))
		node.modulate.a = 0.55 + 0.45 * sin(_ember_time * 3.1 + float(e["phase"]))
