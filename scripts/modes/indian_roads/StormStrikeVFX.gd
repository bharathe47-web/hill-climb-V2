class_name StormStrikeVFX
extends Node2D

## StormStrikeVFX: Precomputed world-space lightning bolt, radial impact flash,
## and zone-colored soil/asphalt debris burst hitting exact (strike_x, strike_y).
## Prebuilt in memory via prepare() so triggering at strike time costs <0.05ms.

const RendererScript = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")

var _bolt_pts: PackedVector2Array = PackedVector2Array()
var _branches: Array[PackedVector2Array] = []
var _debris: Array[Dictionary] = []
var _flash_sprite: Sprite2D = null
var _bolt_node: Node2D = null

var _elapsed: float = 0.0
var _active: bool = false
var _bolt_duration: float = 0.28
var _total_duration: float = 1.05

func _init() -> void:
	z_index = 8
	set_process(false)

func prepare(hole_cfg: Dictionary, surface_y: float, pal: Dictionary) -> void:
	var strike_x := float(hole_cfg.get("x", 0.0))
	var bolt_seed := int(hole_cfg.get("bolt_seed", 2026))
	var branch_count := clampi(int(hole_cfg.get("branch_count", 2)), 1, 3)
	var variant := int(hole_cfg.get("variant", 0))
	position = Vector2(strike_x, surface_y)

	var rng := RandomNumberGenerator.new()
	rng.seed = absi(bolt_seed)

	# 1. Additive bolt layer
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_bolt_node = Node2D.new()
	_bolt_node.material = add_mat
	_bolt_node.draw.connect(_draw_bolt)
	add_child(_bolt_node)

	_bolt_pts.clear()
	_branches.clear()
	var top_y := -1150.0
	var steps := 10
	var cx := rng.randf_range(-90.0, 90.0)
	_bolt_pts.append(Vector2(cx, top_y))
	for si in range(1, steps + 1):
		var u := float(si) / float(steps)
		var ny := lerpf(top_y, 0.0, u)
		# Pull final vertex cleanly onto exact impact point (0, 0)
		var nx := 0.0 if si == steps else lerpf(cx, 0.0, u * 0.4) + rng.randf_range(-46.0, 46.0)
		_bolt_pts.append(Vector2(nx, ny))
		cx = nx

	# Seeded fork branches (1-3 distinct forks)
	var fork_indices: Array[int] = [3, 5, 7]
	for bi in range(branch_count):
		var fi := fork_indices[bi % fork_indices.size()]
		var origin_pt := _bolt_pts[mini(fi, _bolt_pts.size() - 2)]
		var br := PackedVector2Array([origin_pt])
		var dir_x := -1.0 if ((bi + bolt_seed) % 2 == 0) else 1.0
		var bx := origin_pt.x
		var by := origin_pt.y
		for seg in range(3):
			bx += dir_x * rng.randf_range(28.0, 68.0)
			by += rng.randf_range(55.0, 105.0)
			br.append(Vector2(bx, by))
		_branches.append(br)

	# 2. Additive radial flash sprite at exact road surface strike point
	_flash_sprite = Sprite2D.new()
	_flash_sprite.texture = RendererScript.get_soft_glow_texture()
	_flash_sprite.material = add_mat
	_flash_sprite.modulate = Color(0.85, 0.94, 1.0, 1.0)
	_flash_sprite.scale = Vector2(5.2, 5.2)
	add_child(_flash_sprite)

	# 3. Zone-colored debris burst (varied count & spread per variant)
	_debris.clear()
	var shard_count := 16 + variant * 5
	var col_top: Color = pal.get("soil_top", Color(0.65, 0.44, 0.28))
	var col_mid: Color = pal.get("soil_mid", Color(0.45, 0.28, 0.16))
	var col_asp: Color = pal.get("asphalt", Color(0.18, 0.20, 0.23))
	var col_rim: Color = pal.get("stripe", Color(0.95, 0.85, 0.20))
	var palette_cols: Array[Color] = [col_top, col_mid, col_asp, col_asp.darkened(0.25), col_rim]

	for di in range(shard_count):
		var r := rng.randf_range(4.0, 8.5 + float(variant) * 1.2)
		var speed_spread := 320.0 + float(variant) * 70.0
		var vx := rng.randf_range(-speed_spread, speed_spread)
		var vy := rng.randf_range(-590.0, -230.0)
		var poly := PackedVector2Array([
			Vector2(-r, -r * 0.6),
			Vector2(r * 0.4, -r),
			Vector2(r, r * 0.3),
			Vector2(-r * 0.3, r * 0.8),
		])
		var col := palette_cols[di % 4] if (di % 9 != 0) else col_rim
		_debris.append({
			"pos": Vector2(rng.randf_range(-65.0, 65.0), rng.randf_range(-12.0, -2.0)),
			"vel": Vector2(vx, vy),
			"rot": rng.randf_range(0.0, TAU),
			"rot_spd": rng.randf_range(-9.0, 9.0),
			"poly": poly,
			"col": col,
		})

func trigger() -> void:
	_elapsed = 0.0
	_active = true
	set_process(true)
	if is_instance_valid(_bolt_node):
		_bolt_node.queue_redraw()
	queue_redraw()

func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _elapsed >= _total_duration:
		_active = false
		set_process(false)
		queue_free()
		return

	if is_instance_valid(_flash_sprite):
		var ft := clampf(1.0 - _elapsed / 0.22, 0.0, 1.0)
		_flash_sprite.visible = ft > 0.01
		_flash_sprite.modulate.a = ft
		var s := 2.4 + 4.4 * ft
		_flash_sprite.scale = Vector2(s, s)

	if is_instance_valid(_bolt_node):
		_bolt_node.visible = _elapsed <= _bolt_duration
		_bolt_node.queue_redraw()

	for d in _debris:
		var vel: Vector2 = d["vel"]
		vel.y += 920.0 * delta
		d["vel"] = vel
		var pos: Vector2 = d["pos"] + vel * delta
		if pos.y > 42.0 and vel.y > 0.0:
			pos.y = 42.0
			vel.y *= -0.25
			vel.x *= 0.65
			d["vel"] = vel
		d["pos"] = pos
		d["rot"] = float(d["rot"]) + float(d["rot_spd"]) * delta

	queue_redraw()

func _draw_bolt() -> void:
	if not _active or _elapsed > _bolt_duration or _bolt_pts.size() < 2:
		return
	var alpha := clampf(1.0 - (_elapsed / _bolt_duration) * 0.85, 0.0, 1.0)
	_bolt_node.draw_polyline(_bolt_pts, Color(0.48, 0.78, 1.0, 0.65 * alpha), 11.0, true)
	_bolt_node.draw_polyline(_bolt_pts, Color(0.80, 0.93, 1.0, 0.88 * alpha), 5.5, true)
	_bolt_node.draw_polyline(_bolt_pts, Color(1.0, 1.0, 1.0, alpha), 2.6, true)
	for br in _branches:
		if br.size() >= 2:
			_bolt_node.draw_polyline(br, Color(0.55, 0.84, 1.0, 0.55 * alpha), 5.0, true)
			_bolt_node.draw_polyline(br, Color(0.95, 0.99, 1.0, 0.90 * alpha), 1.8, true)

func _draw() -> void:
	if not _active:
		return
	var debris_alpha := clampf(1.0 - maxf(0.0, _elapsed - 0.65) / 0.40, 0.0, 1.0)
	if debris_alpha <= 0.01:
		return
	for d in _debris:
		var p: Vector2 = d["pos"]
		var r: float = float(d["rot"])
		var c: Color = d["col"]
		c.a *= debris_alpha
		var src_poly: PackedVector2Array = d["poly"]
		var xformed := PackedVector2Array()
		xformed.resize(src_poly.size())
		var cos_r := cos(r)
		var sin_r := sin(r)
		for vi in range(src_poly.size()):
			var v := src_poly[vi]
			xformed[vi] = p + Vector2(v.x * cos_r - v.y * sin_r, v.x * sin_r + v.y * cos_r)
		draw_colored_polygon(xformed, c)
