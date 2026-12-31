class_name IndianRoadsAmbienceFX
extends Node2D

## IndianRoadsAmbienceFX: Lightweight pooled atmospheric drift particles for Indian Roads V2
## matching Endless Mode's LeafFallController design (purely visual/cosmetic, zero physics/collision).
## Adapts automatically per state:
## - kerala, goa, tamil_nadu: sunlit coastal/tropical leaves & blossoms (yields during storm rain)
## - rajasthan, gujarat: warm desert dust motes & sunlit sand shimmer
## - telangana: warm Deccan gulmohar blossom petals & golden dust motes

const POOL_COUNT := 26
static var LEAF_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/wind/leaves/leaf_01_oval.png")
static var PETAL_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/spring_leaf_fall/petal_02_white.png")

var _follow_camera: Camera2D = null
var _state_id: String = ""
var _intensity: float = 1.0
var _items: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _soft_dot_tex: ImageTexture = null
var _time: float = 0.0

func setup(state_id: String, cam: Camera2D) -> void:
	_state_id = state_id
	_follow_camera = cam
	_rng.seed = absi(state_id.hash()) + 4099
	z_index = 4
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_pool()

func set_weather_suppression(rain_strength: float) -> void:
	_intensity = clampf(1.0 - rain_strength * 1.15, 0.0, 1.0)
	visible = (_intensity > 0.04)

func _get_soft_dot() -> ImageTexture:
	if _soft_dot_tex != null:
		return _soft_dot_tex
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	for y in range(12):
		for x in range(12):
			var dx := (float(x) - 5.5) / 5.5
			var dy := (float(y) - 5.5) / 5.5
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	_soft_dot_tex = ImageTexture.create_from_image(img)
	return _soft_dot_tex

func _build_pool() -> void:
	for c in get_children():
		c.queue_free()
	_items.clear()

	var is_arid := (_state_id in ["rajasthan", "gujarat"])
	var is_deccan := (_state_id == "telangana")
	var dot_tex := _get_soft_dot()

	for i in range(POOL_COUNT):
		var spr := Sprite2D.new()
		var base_col: Color
		var sc: float
		if is_arid:
			spr.texture = dot_tex
			sc = _rng.randf_range(0.38, 0.92)
			base_col = Color(1.0, 0.88, 0.62, 0.28)
		elif is_deccan:
			spr.texture = dot_tex if (i % 3 != 0) else PETAL_TEX
			sc = _rng.randf_range(0.45, 0.95) if spr.texture == dot_tex else _rng.randf_range(0.12, 0.18)
			base_col = Color(1.0, 0.86, 0.62, 0.30) if spr.texture == dot_tex else Color(1.0, 0.56, 0.26, 0.52)
		else:
			spr.texture = LEAF_TEX if (i % 3 != 0) else PETAL_TEX
			sc = _rng.randf_range(0.12, 0.19)
			base_col = Color(0.56, 0.78, 0.40, 0.58) if spr.texture == LEAF_TEX else Color(1.0, 0.96, 0.86, 0.54)

		spr.scale = Vector2(sc, sc)
		spr.modulate = base_col
		add_child(spr)
		_items.append({
			"spr": spr,
			"base_col": base_col,
			"ox": _rng.randf_range(-780.0, 820.0),
			"oy": _rng.randf_range(-420.0, 220.0),
			"vx": _rng.randf_range(-62.0, -24.0) if not is_arid else _rng.randf_range(-88.0, -34.0),
			"vy": _rng.randf_range(10.0, 28.0) if not is_arid else _rng.randf_range(-8.0, 12.0),
			"phase": _rng.randf_range(0.0, TAU),
			"sway_hz": _rng.randf_range(1.2, 2.6),
			"rot_spd": _rng.randf_range(-1.8, 1.8),
		})

func _process(delta: float) -> void:
	if not visible or _items.is_empty():
		return
	_time += delta
	var cam_center := _follow_camera.get_screen_center_position() if is_instance_valid(_follow_camera) else Vector2.ZERO
	position = Vector2.ZERO
	var dt := minf(delta, 0.05)
	for item in _items:
		var spr: Sprite2D = item["spr"]
		if not is_instance_valid(spr):
			continue
		item["ox"] += float(item["vx"]) * dt
		item["oy"] += (float(item["vy"]) + sin(_time * float(item["sway_hz"]) + float(item["phase"])) * 14.0) * dt
		if float(item["ox"]) < -820.0:
			item["ox"] += 1640.0
			item["oy"] = _rng.randf_range(-410.0, 180.0)
		elif float(item["ox"]) > 820.0:
			item["ox"] -= 1640.0
		if float(item["oy"]) > 260.0:
			item["oy"] = -400.0
		elif float(item["oy"]) < -440.0:
			item["oy"] = 220.0
		spr.position = cam_center + Vector2(float(item["ox"]), float(item["oy"]))
		spr.rotation += float(item["rot_spd"]) * dt
		var bc: Color = item["base_col"]
		var shimmer := 0.78 + 0.22 * sin(_time * 2.1 + float(item["phase"]))
		spr.modulate = Color(bc.r, bc.g, bc.b, bc.a * _intensity * shimmer)

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [LEAF_TEX, PETAL_TEX]
