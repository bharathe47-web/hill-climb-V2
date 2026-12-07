class_name TamilNaduLandmarkEnv
extends Node2D

## TamilNaduLandmarkEnv: Multi-layered, animated 2D environmental compositions
## for Tamil Nadu hero natural landmarks (Tirparappu Waterfalls, Courtallam Waterfalls, Samanar Hills),
## replacing flat billboard cutouts with layered cliffs, vegetation, flowing water, and mist.

enum EnvKind {
	TIRPARAPPU,
	COURTALLAM,
	SAMANAR_HILLS
}

@export var env_kind: EnvKind = EnvKind.TIRPARAPPU

var _time: float = 0.0
var _water_layer: Node2D = null
var _backdrop_layer: Node2D = null
var _fg_layer: Node2D = null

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
	if is_instance_valid(_water_layer):
		_water_layer.queue_redraw()

func _build_layers() -> void:
	for c in get_children():
		c.queue_free()

	_backdrop_layer = Node2D.new()
	_backdrop_layer.z_index = -5
	_backdrop_layer.draw.connect(_draw_backdrop)
	add_child(_backdrop_layer)

	_water_layer = Node2D.new()
	_water_layer.z_index = -4
	_water_layer.draw.connect(_draw_water_and_cliffs)
	add_child(_water_layer)

	_fg_layer = Node2D.new()
	_fg_layer.z_index = -2
	_fg_layer.draw.connect(_draw_foreground_foliage)
	add_child(_fg_layer)

	if env_kind == EnvKind.TIRPARAPPU or env_kind == EnvKind.COURTALLAM:
		var mist := CPUParticles2D.new()
		mist.name = "WaterfallMist"
		mist.z_index = -3
		mist.position = Vector2(0.0, -24.0)
		mist.amount = 26 if env_kind == EnvKind.TIRPARAPPU else 32
		mist.lifetime = 1.6
		mist.preprocess = 0.8
		mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		mist.emission_rect_extents = Vector2(220.0 if env_kind == EnvKind.TIRPARAPPU else 260.0, 12.0)
		mist.direction = Vector2(0.15, -1.0)
		mist.spread = 45.0
		mist.gravity = Vector2(0.0, -14.0)
		mist.initial_velocity_min = 12.0
		mist.initial_velocity_max = 32.0
		mist.scale_amount_min = 6.0
		mist.scale_amount_max = 16.0
		mist.color = Color(0.88, 0.96, 1.0, 0.24)
		add_child(mist)

	_backdrop_layer.queue_redraw()
	_water_layer.queue_redraw()
	_fg_layer.queue_redraw()

func _draw_backdrop() -> void:
	match env_kind:
		EnvKind.TIRPARAPPU:
			# Distant tropical Kanyakumari forest hills behind waterfall
			var hill1 := PackedVector2Array([
				Vector2(-520, 10), Vector2(-430, -195), Vector2(-240, -245),
				Vector2(-40, -210), Vector2(180, -255), Vector2(390, -200), Vector2(520, 10)
			])
			_backdrop_layer.draw_colored_polygon(hill1, Color(0.14, 0.36, 0.26, 0.95))
			var hill2 := PackedVector2Array([
				Vector2(-480, 10), Vector2(-340, -150), Vector2(-120, -175),
				Vector2(110, -160), Vector2(330, -180), Vector2(490, 10)
			])
			_backdrop_layer.draw_colored_polygon(hill2, Color(0.18, 0.45, 0.30, 1.0))
			# Tropical tree silhouettes along ridge
			for tx in range(-400, 420, 75):
				var ty := -165.0 - absf(sin(float(tx) * 0.013)) * 38.0
				_backdrop_layer.draw_circle(Vector2(float(tx), ty), 28.0, Color(0.12, 0.33, 0.20, 0.95))
				_backdrop_layer.draw_circle(Vector2(float(tx) + 22.0, ty + 8.0), 22.0, Color(0.15, 0.38, 0.23, 0.95))
		EnvKind.COURTALLAM:
			_draw_courtallam_backdrop()
		EnvKind.SAMANAR_HILLS:
			_draw_samanar_backdrop()

func _draw_water_and_cliffs() -> void:
	match env_kind:
		EnvKind.TIRPARAPPU:
			# Broad rocky weir cliff face (Kodayar river basalt/granite)
			var cliff := PackedVector2Array([
				Vector2(-380, 4), Vector2(-355, -135), Vector2(-280, -168),
				Vector2(-120, -175), Vector2(80, -172), Vector2(260, -165),
				Vector2(350, -130), Vector2(385, 4)
			])
			_water_layer.draw_colored_polygon(cliff, Color(0.30, 0.26, 0.23, 1.0))
			# Cliff rock strata & shadow pockets
			_water_layer.draw_colored_polygon(PackedVector2Array([
				Vector2(-345, 4), Vector2(-315, -110), Vector2(-215, -135), Vector2(-190, 4)
			]), Color(0.22, 0.19, 0.17, 0.9))
			_water_layer.draw_colored_polygon(PackedVector2Array([
				Vector2(215, 4), Vector2(240, -135), Vector2(335, -105), Vector2(360, 4)
			]), Color(0.22, 0.19, 0.17, 0.9))

			# Broad stepped waterfall cascades across 5 natural rock chutes
			var chutes := [
				Vector2(-235.0, -152.0),
				Vector2(-135.0, -158.0),
				Vector2(-20.0, -162.0),
				Vector2(95.0, -158.0),
				Vector2(200.0, -150.0)
			]
			for idx in range(chutes.size()):
				var cx: float = chutes[idx].x
				var top_y: float = chutes[idx].y
				var w: float = 68.0 if idx in [1, 2, 3] else 52.0
				# Base cyan cascade
				var fall_rect := Rect2(cx - w * 0.5, top_y, w, -22.0 - top_y)
				_water_layer.draw_rect(fall_rect, Color(0.32, 0.78, 0.94, 0.88))
				# Animated vertical white water streaks
				for s in range(4):
					var sx: float = cx - w * 0.36 + float(s) * (w * 0.24)
					var phase: float = fmod(_time * 2.2 + float(idx) * 0.37 + float(s) * 0.23, 1.0)
					var sy1: float = lerpf(top_y + 4.0, -34.0, phase)
					var sy2: float = minf(-22.0, sy1 + 36.0)
					_water_layer.draw_line(Vector2(sx, sy1), Vector2(sx, sy2), Color(0.92, 0.98, 1.0, 0.85), 3.2, true)
				# Crest foam lip
				_water_layer.draw_line(Vector2(cx - w * 0.5, top_y), Vector2(cx + w * 0.5, top_y), Color(0.88, 0.97, 1.0, 0.92), 4.0)

			# Kodayar River plunge basin along the full width
			var pool := PackedVector2Array([
				Vector2(-460, -24), Vector2(460, -24), Vector2(480, 14), Vector2(-480, 14)
			])
			_water_layer.draw_colored_polygon(pool, Color(0.14, 0.56, 0.72, 0.95))
			# Animated basin surface ripples
			for r in range(-5, 6):
				var rx: float = float(r) * 72.0 + sin(_time * 1.8 + float(r)) * 12.0
				_water_layer.draw_line(Vector2(rx - 22.0, -14.0), Vector2(rx + 22.0, -14.0), Color(0.85, 0.97, 1.0, 0.55), 2.2)

			# Plunge foam clouds at waterfall bases
			for c in chutes:
				var pulse := 1.0 + sin(_time * 4.5 + c.x * 0.03) * 0.12
				_water_layer.draw_circle(Vector2(c.x, -22.0), 18.0 * pulse, Color(0.92, 0.98, 1.0, 0.72))
				_water_layer.draw_circle(Vector2(c.x - 16.0, -20.0), 12.0 * pulse, Color(0.88, 0.97, 1.0, 0.60))
				_water_layer.draw_circle(Vector2(c.x + 16.0, -20.0), 12.0 * pulse, Color(0.88, 0.97, 1.0, 0.60))
		EnvKind.COURTALLAM:
			_draw_courtallam_water()
		EnvKind.SAMANAR_HILLS:
			_draw_samanar_rocks()

func _draw_foreground_foliage() -> void:
	if env_kind == EnvKind.TIRPARAPPU or env_kind == EnvKind.COURTALLAM:
		# Mossy cliff-top foliage overhangs & riverside boulders
		var boulders := [
			Vector2(-390, -6), Vector2(-340, -10), Vector2(-285, -4),
			Vector2(290, -5), Vector2(345, -12), Vector2(405, -6)
		]
		for b in boulders:
			_fg_layer.draw_circle(b, 18.0, Color(0.28, 0.25, 0.22, 1.0))
			_fg_layer.draw_circle(b + Vector2(-4, -4), 12.0, Color(0.36, 0.33, 0.29, 1.0))
		# Lush riverside fern & shrub clusters
		for fx in [-420.0, -360.0, 355.0, 425.0]:
			_fg_layer.draw_circle(Vector2(fx, -22.0), 22.0, Color(0.14, 0.44, 0.22, 1.0))
			_fg_layer.draw_circle(Vector2(fx + 16.0, -14.0), 16.0, Color(0.18, 0.52, 0.26, 1.0))
	elif env_kind == EnvKind.SAMANAR_HILLS:
		_draw_samanar_foreground()

func _draw_courtallam_backdrop() -> void:
	# Towering Western Ghats misty mountain peaks behind Courtallam gorge
	var ghats_far := PackedVector2Array([
		Vector2(-560, 12), Vector2(-460, -250), Vector2(-280, -305),
		Vector2(-60, -265), Vector2(160, -315), Vector2(380, -270), Vector2(560, 12)
	])
	_backdrop_layer.draw_colored_polygon(ghats_far, Color(0.14, 0.32, 0.28, 0.90))

	# Mid-distance lush emerald Western Ghats ridges
	var ghats_mid := PackedVector2Array([
		Vector2(-540, 12), Vector2(-390, -210), Vector2(-170, -245),
		Vector2(40, -220), Vector2(260, -255), Vector2(460, -195), Vector2(540, 12)
	])
	_backdrop_layer.draw_colored_polygon(ghats_mid, Color(0.13, 0.40, 0.25, 0.98))

	# Subtle mountain mist band
	_backdrop_layer.draw_rect(Rect2(-540.0, -220.0, 1080.0, 46.0), Color(0.84, 0.93, 0.96, 0.14))

	# Dense Ghats forest canopy silhouettes
	for tx in range(-440, 460, 62):
		var ty := -190.0 - absf(cos(float(tx) * 0.011)) * 42.0
		_backdrop_layer.draw_circle(Vector2(float(tx), ty), 26.0, Color(0.10, 0.34, 0.19, 0.96))

func _draw_courtallam_water() -> void:
	# Tall tiered Western Ghats granite gorge cliff
	var cliff := PackedVector2Array([
		Vector2(-390, 6), Vector2(-340, -190), Vector2(-210, -245),
		Vector2(-40, -260), Vector2(140, -252), Vector2(275, -225),
		Vector2(365, -165), Vector2(410, 6)
	])
	_water_layer.draw_colored_polygon(cliff, Color(0.28, 0.25, 0.22, 1.0))

	# Dark rocky clefts and mossy ledges
	_water_layer.draw_colored_polygon(PackedVector2Array([
		Vector2(-340, 6), Vector2(-290, -175), Vector2(-150, -210), Vector2(-130, 6)
	]), Color(0.20, 0.18, 0.16, 0.92))
	_water_layer.draw_colored_polygon(PackedVector2Array([
		Vector2(160, 6), Vector2(185, -205), Vector2(315, -175), Vector2(370, 6)
	]), Color(0.20, 0.18, 0.16, 0.92))

	# Mossy green ledges atop the cliff
	for lx in [-200.0, -90.0, 40.0, 175.0]:
		_water_layer.draw_circle(Vector2(lx, -242.0), 22.0, Color(0.14, 0.44, 0.22, 1.0))

	# High two-tier main cascade + flanking mountain streams
	var falls := [
		{"x": -110.0, "top": -228.0, "w": 36.0},
		{"x": -10.0,  "top": -248.0, "w": 78.0},
		{"x": 92.0,   "top": -236.0, "w": 56.0},
		{"x": 185.0,  "top": -212.0, "w": 32.0}
	]
	for idx in range(falls.size()):
		var f: Dictionary = falls[idx]
		var fx: float = f["x"]
		var fy: float = f["top"]
		var fw: float = f["w"]
		# Upper & lower cascade curtains
		_water_layer.draw_rect(Rect2(fx - fw * 0.5, fy, fw, -22.0 - fy), Color(0.38, 0.82, 0.96, 0.90))
		# Animated vertical white water torrents
		for s in range(4):
			var sx: float = fx - fw * 0.34 + float(s) * (fw * 0.22)
			var phase: float = fmod(_time * 2.6 + float(idx) * 0.41 + float(s) * 0.21, 1.0)
			var sy1: float = lerpf(fy + 6.0, -38.0, phase)
			var sy2: float = minf(-22.0, sy1 + 48.0)
			_water_layer.draw_line(Vector2(sx, sy1), Vector2(sx, sy2), Color(0.95, 0.99, 1.0, 0.88), 3.4, true)
		_water_layer.draw_line(Vector2(fx - fw * 0.5, fy), Vector2(fx + fw * 0.5, fy), Color(0.92, 0.98, 1.0, 0.95), 4.5)

	# Rocky mountain stream basin at base
	var stream := PackedVector2Array([
		Vector2(-520, -24), Vector2(520, -24), Vector2(540, 14), Vector2(-540, 14)
	])
	_water_layer.draw_colored_polygon(stream, Color(0.12, 0.54, 0.70, 0.96))
	for r in range(-6, 7):
		var rx: float = float(r) * 76.0 + sin(_time * 2.0 + float(r)) * 14.0
		_water_layer.draw_line(Vector2(rx - 24.0, -14.0), Vector2(rx + 24.0, -14.0), Color(0.88, 0.98, 1.0, 0.6), 2.4)
	for f in falls:
		var pulse := 1.0 + sin(_time * 5.0 + float(f["x"]) * 0.04) * 0.14
		_water_layer.draw_circle(Vector2(float(f["x"]), -22.0), 20.0 * pulse, Color(0.94, 0.99, 1.0, 0.76))

func _draw_samanar_backdrop() -> void:
	# Distant Madurai plains & hazy granite ridges
	var far_ridge := PackedVector2Array([
		Vector2(-560, 10), Vector2(-430, -145), Vector2(-240, -195),
		Vector2(-20, -160), Vector2(210, -210), Vector2(410, -140), Vector2(560, 10)
	])
	_backdrop_layer.draw_colored_polygon(far_ridge, Color(0.48, 0.45, 0.40, 0.85))
	# Dry Madurai countryside scrub belt
	var plains := PackedVector2Array([
		Vector2(-540, 10), Vector2(-360, -72), Vector2(-120, -64),
		Vector2(150, -78), Vector2(390, -68), Vector2(540, 10)
	])
	_backdrop_layer.draw_colored_polygon(plains, Color(0.36, 0.44, 0.24, 0.96))

func _draw_samanar_rocks() -> void:
	# Secondary craggy granite outcrop behind main massif
	var sec_rock := PackedVector2Array([
		Vector2(-410, 6), Vector2(-365, -120), Vector2(-295, -185),
		Vector2(-215, -205), Vector2(-135, -155), Vector2(-90, 6)
	])
	_water_layer.draw_colored_polygon(sec_rock, Color(0.46, 0.39, 0.33, 1.0))

	# Main Samanar Malai exposed granite massif (irregular stepped rock contours)
	var main_rock := PackedVector2Array([
		Vector2(-250, 6), Vector2(-215, -110), Vector2(-165, -188),
		Vector2(-95, -242), Vector2(-25, -258), Vector2(48, -244),
		Vector2(125, -212), Vector2(195, -172), Vector2(265, -122),
		Vector2(335, -75), Vector2(385, 6)
	])
	_water_layer.draw_colored_polygon(main_rock, Color(0.58, 0.48, 0.38, 1.0))

	# Sunlit warm granite face planes
	_water_layer.draw_colored_polygon(PackedVector2Array([
		Vector2(-95, -242), Vector2(-25, -258), Vector2(48, -244),
		Vector2(28, -140), Vector2(-75, -135)
	]), Color(0.68, 0.57, 0.46, 0.92))

	# Deep weathered rock-face shadows & geological fractures
	_water_layer.draw_colored_polygon(PackedVector2Array([
		Vector2(95, 6), Vector2(125, -212), Vector2(195, -172),
		Vector2(265, -122), Vector2(335, -75), Vector2(385, 6)
	]), Color(0.42, 0.35, 0.29, 0.92))

	# Natural granite strata cracks
	var cracks := [
		[Vector2(-155, -170), Vector2(-65, -148), Vector2(20, -158)],
		[Vector2(45, -225), Vector2(108, -162), Vector2(165, -110)],
		[Vector2(-205, -95), Vector2(-115, -82), Vector2(-55, -96)]
	]
	for cr in cracks:
		_water_layer.draw_polyline(PackedVector2Array(cr), Color(0.30, 0.24, 0.19, 0.85), 2.5, true)

	# Ancient Jain Rock-Cut Cave Overhang & Carved Relief Niche (Samanar Malai heritage)
	var cave_arch := PackedVector2Array([
		Vector2(-75, -14), Vector2(-70, -82), Vector2(-38, -104),
		Vector2(15, -102), Vector2(42, -80), Vector2(48, -14)
	])
	_water_layer.draw_colored_polygon(cave_arch, Color(0.18, 0.14, 0.12, 0.96))
	# Carved granite brow overhang above cave
	_water_layer.draw_polyline(PackedVector2Array([
		Vector2(-78, -80), Vector2(-38, -108), Vector2(18, -106), Vector2(48, -78)
	]), Color(0.36, 0.29, 0.23, 1.0), 6.0, true)
	# Subtle rock-cut pillar & recessed relief stele inside cave
	_water_layer.draw_rect(Rect2(-46.0, -76.0, 10.0, 62.0), Color(0.38, 0.32, 0.27, 1.0))
	_water_layer.draw_rect(Rect2(14.0, -74.0, 10.0, 60.0), Color(0.38, 0.32, 0.27, 1.0))
	# Weathered carved stone relief silhouette inside niche
	_water_layer.draw_rect(Rect2(-22.0, -68.0, 22.0, 36.0), Color(0.46, 0.39, 0.33, 0.95))
	_water_layer.draw_circle(Vector2(-11.0, -58.0), 5.5, Color(0.62, 0.52, 0.42, 0.95))
	# Rock-cut stone steps leading up to cave
	for st in range(3):
		var sw := 96.0 - float(st) * 14.0
		_water_layer.draw_rect(Rect2(-14.0 - sw * 0.5, -6.0 - float(st) * 6.0, sw, 6.0), Color(0.48, 0.41, 0.34, 1.0))

func _draw_samanar_foreground() -> void:
	# Foreground dry-region granite boulders & sparse Madurai scrub
	var boulders := [
		{"pos": Vector2(-330, -8), "r": 22.0},
		{"pos": Vector2(-270, -14), "r": 28.0},
		{"pos": Vector2(-180, -6), "r": 16.0},
		{"pos": Vector2(210, -10), "r": 24.0},
		{"pos": Vector2(290, -14), "r": 30.0},
		{"pos": Vector2(360, -6), "r": 18.0}
	]
	for b in boulders:
		var p: Vector2 = b["pos"]
		var r: float = b["r"]
		_fg_layer.draw_circle(p, r, Color(0.42, 0.36, 0.30, 1.0))
		_fg_layer.draw_circle(p + Vector2(-r * 0.2, -r * 0.2), r * 0.65, Color(0.55, 0.47, 0.39, 1.0))

	# Sparse dry-region scrub bushes
	for sx in [-390.0, -230.0, 145.0, 320.0, 415.0]:
		_fg_layer.draw_circle(Vector2(sx, -14.0), 14.0, Color(0.28, 0.42, 0.18, 0.95))
		_fg_layer.draw_circle(Vector2(sx + 12.0, -10.0), 11.0, Color(0.34, 0.48, 0.21, 0.95))
