class_name HellLavaSeepBuilder
extends RefCounted

## HellLavaSeepBuilder: Deterministically builds organic candle-wax-like molten lava
## seeps dripping down the exposed dark volcanic basalt rock face beneath Hell roads.
## Purely visual: zero collision, physics, hazard, or terrain surface impact.

const SHADER_SEEP: Shader = preload("res://scripts/shaders/hell_lava_seep.gdshader")

static var _shared_seep_material: ShaderMaterial = null

static func _get_shared_material() -> ShaderMaterial:
	if not is_instance_valid(_shared_seep_material):
		_shared_seep_material = ShaderMaterial.new()
		_shared_seep_material.shader = SHADER_SEEP
		_shared_seep_material.set_shader_parameter("flow_speed", 0.22)
		_shared_seep_material.set_shader_parameter("shimmer_amount", 0.15)
	return _shared_seep_material

## Rebuilds all seep geometry inside overlay_root for a Hell TerrainSegment.
static func rebuild_overlay(
	overlay_root: Node2D,
	seg: Node2D,
	surface_pts: PackedVector2Array,
	band_depth: float,
	local_bottom_y: float,
	has_seam_blend: bool,
	seam_normal_mix: Array[float],
	is_hell: bool
) -> void:
	if not is_instance_valid(overlay_root):
		return
	for c in overlay_root.get_children():
		overlay_root.remove_child(c)
		c.queue_free()

	if not is_hell or surface_pts.size() < 4:
		overlay_root.visible = false
		return

	var first_x: float = surface_pts[0].x
	var last_x: float = surface_pts[surface_pts.size() - 1].x
	var seg_len: float = last_x - first_x
	if seg_len < 120.0:
		overlay_root.visible = false
		return

	overlay_root.visible = true
	# Layer above SubsoilPolygon (-4) and strictly behind ViaductArch (-2) and GroundPolygon (0).
	overlay_root.z_index = -3

	# Deterministic seed anchored to world position so segment rebuilds stay 100% stable
	var rng := RandomNumberGenerator.new()
	var world_anchor_x: float = seg.position.x + first_x
	rng.seed = int(absf(world_anchor_x) * 37.0 + 9173.0)

	# Compute viaduct arch spans cleanly so we bias sources toward exposed rock arches & deep face
	var arch_count: int = maxi(1, int(round(seg_len / 540.0)))
	var arch_span_w: float = seg_len / float(arch_count)

	# Place varied seep clusters across the segment while leaving dry basalt areas cleanly dark
	var x_cursor: float = first_x + rng.randf_range(55.0, 125.0)
	var seep_idx: int = 0
	var shared_mat := _get_shared_material()

	while x_cursor < last_x - 55.0 and seep_idx < 11:
		# Determine Hell->Normal seam fade so zero leaks spill toward Normal meadow
		var seam_fade: float = 1.0
		if has_seam_blend and seam_normal_mix.size() == surface_pts.size():
			var t_seg := clampf((x_cursor - first_x) / maxf(1.0, seg_len), 0.0, 1.0)
			var sample_idx: int = mini(seam_normal_mix.size() - 1, maxi(0, int(round(t_seg * float(seam_normal_mix.size() - 1)))))
			var mix_n: float = seam_normal_mix[sample_idx]
			if mix_n >= 0.30:
				x_cursor += rng.randf_range(120.0, 190.0)
				continue
			seam_fade = clampf(1.0 - mix_n * 3.0, 0.0, 1.0)

		var surf_y := _sample_surface_y(surface_pts, x_cursor)
		var rock_top_y := surf_y + band_depth + 4.0
		var rock_avail := local_bottom_y - rock_top_y - 24.0
		if rock_avail < 55.0:
			x_cursor += rng.randf_range(120.0, 185.0)
			continue

		# Check radial offset relative to nearest viaduct arch center so fractures nest cleanly inside exposed open rock
		var arch_local_u := fmod(x_cursor - first_x, arch_span_w) / maxf(1.0, arch_span_w)
		var dist_from_arch_mid := absf(arch_local_u - 0.5) * 2.0 # 0 at arch crown center, 1 at pier leg
		var y_offset: float
		if dist_from_arch_mid < 0.34:
			# Open upper-central arch rock window: pure dark basalt face just below arch crown
			y_offset = rng.randf_range(34.0, minf(88.0, rock_avail * 0.42))
		elif dist_from_arch_mid < 0.62:
			# Mid-arch open rock wall cleanly below the beveled stone arch ring
			y_offset = rng.randf_range(58.0, minf(122.0, rock_avail * 0.50))
		else:
			# Below arch springline / pier flank in deep dark bedrock
			y_offset = rng.randf_range(95.0, minf(155.0, rock_avail * 0.56))

		var origin := Vector2(x_cursor, rock_top_y + y_offset)
		var max_drop := maxf(24.0, minf(195.0, local_bottom_y - origin.y - 28.0))
		if max_drop >= 24.0:
			var roll := rng.randf()
			var stream_len: float
			var base_width: float
			var make_fork: bool = false
			if roll < 0.45:
				# Short candle-wax leak with rounded hanging bead
				stream_len = minf(max_drop, rng.randf_range(26.0, 56.0))
				base_width = rng.randf_range(4.0, 6.6)
			elif roll < 0.82:
				# Medium irregular drip (occasional thin fork)
				stream_len = minf(max_drop, rng.randf_range(62.0, 118.0))
				base_width = rng.randf_range(4.8, 8.0)
				make_fork = rng.randf() < 0.42
			else:
				# Longer creeping molten stream
				stream_len = minf(max_drop, rng.randf_range(122.0, 185.0))
				base_width = rng.randf_range(5.6, 9.2)
				make_fork = rng.randf() < 0.55

			var phase_off: float = rng.randf_range(0.0, 18.0)
			_add_single_seep(overlay_root, rng, origin, stream_len, base_width, make_fork, seam_fade, phase_off, shared_mat, seep_idx)
			seep_idx += 1

		# Varied organic spacing: occasional paired nearby leaks mixed with dry basalt rock spans
		if rng.randf() < 0.28:
			x_cursor += rng.randf_range(46.0, 78.0)
		else:
			x_cursor += rng.randf_range(105.0, 185.0)

static func _sample_surface_y(pts: PackedVector2Array, target_x: float) -> float:
	if pts.is_empty():
		return 0.0
	if target_x <= pts[0].x:
		return pts[0].y
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		if target_x <= b.x:
			var denom := b.x - a.x
			var t := clampf((target_x - a.x) / maxf(0.001, denom), 0.0, 1.0)
			return lerpf(a.y, b.y, t)
	return pts[pts.size() - 1].y

static func _add_single_seep(
	parent: Node2D,
	rng: RandomNumberGenerator,
	origin: Vector2,
	stream_len: float,
	base_w: float,
	make_fork: bool,
	seam_fade: float,
	phase_off: float,
	shared_mat: ShaderMaterial,
	seep_idx: int
) -> void:
	# 1. Build irregular meandering downward spine points
	var steps: int = clampi(int(round(stream_len / 11.0)), 4, 18)
	var spine: PackedVector2Array = PackedVector2Array()
	var widths: Array[float] = []
	var drift_bias: float = rng.randf_range(-0.18, 0.18)
	var cur := origin
	var wobble_phase: float = rng.randf_range(0.0, TAU)
	var has_bead: bool = (rng.randf() < 0.82)

	for s in range(steps + 1):
		var t: float = float(s) / float(steps)
		spine.append(cur)

		# Candle-wax thickness profile: wider puddle at crack opening, uneven neck, gathered bulb bead at tip
		var w_t: float
		if t < 0.14:
			w_t = lerpf(base_w * 1.35, base_w * 0.92, t / 0.14)
		elif t < 0.78:
			var pinch := 0.82 + 0.30 * sin(t * 11.5 + wobble_phase)
			w_t = base_w * pinch * lerpf(1.0, 0.68, (t - 0.14) / 0.64)
		else:
			var tail_u: float = (t - 0.78) / 0.22
			if has_bead:
				# Rounded hanging droplet swell followed by rounded drop bottom
				w_t = base_w * (0.68 + 0.56 * sin(tail_u * PI * 0.85)) * (1.0 - pow(tail_u, 2.2) * 0.62)
			else:
				w_t = base_w * 0.68 * (1.0 - tail_u * 0.85)
		widths.append(maxf(1.2, w_t))

		if s < steps:
			var step_dy: float = stream_len / float(steps)
			var step_dx: float = (sin(t * 7.2 + wobble_phase) * 3.4 + drift_bias * step_dy + rng.randf_range(-2.2, 2.2))
			cur = cur + Vector2(step_dx, step_dy)

	# 2. Subtle tight warm rock halo along the fissure & stream path (behind crack & magma)
	_build_strip_ribbon(
		parent,
		"SeepGlow_%d" % seep_idx,
		spine,
		widths,
		1.0,
		9.5,
		Color(0.86, 0.20, 0.03, 0.22 * seam_fade),
		Color(0.60, 0.08, 0.01, 0.0),
		phase_off,
		null
	)

	# 3. Irregular dark rock fracture slit at origin (embeds lava cleanly inside the rock)
	var crack := Polygon2D.new()
	crack.name = "SeepCrack_%d" % seep_idx
	var cw: float = base_w * rng.randf_range(2.2, 3.6)
	var tilt: float = rng.randf_range(-0.35, 0.35)
	var ct := Vector2(cos(tilt), sin(tilt))
	var cn := Vector2(-ct.y, ct.x)
	crack.polygon = PackedVector2Array([
		origin - ct * cw - cn * 2.5,
		origin - ct * (cw * 0.35) - cn * rng.randf_range(4.0, 7.5),
		origin + ct * (cw * 0.25) - cn * rng.randf_range(3.5, 6.5),
		origin + ct * cw - cn * 1.5,
		origin + ct * (cw * 0.55) + cn * rng.randf_range(4.0, 7.0),
		origin + Vector2(0.0, 4.5),
		origin - ct * (cw * 0.45) + cn * rng.randf_range(3.5, 6.5),
	])
	crack.color = Color(0.04, 0.018, 0.022, 0.94 * seam_fade)
	parent.add_child(crack)

	# Inner dark-red hot crack lip connecting fracture into stream throat
	var throat := Polygon2D.new()
	throat.name = "SeepThroat_%d" % seep_idx
	throat.polygon = PackedVector2Array([
		origin - ct * (cw * 0.62) - cn * 1.6,
		origin - cn * 3.0,
		origin + ct * (cw * 0.62) - cn * 1.4,
		origin + ct * (base_w * 0.72) + Vector2(0.0, 4.0),
		origin - ct * (base_w * 0.72) + Vector2(0.0, 4.0),
	])
	throat.color = Color(0.62, 0.08, 0.02, 0.95 * seam_fade)
	parent.add_child(throat)

	# 4. Main candle-wax molten lava stream (cooled dark-red crust edge -> orange/red flow -> warm core)
	var edge_col := Color(0.46, 0.055, 0.02, 0.97 * seam_fade)
	var center_col := Color(0.98, 0.38, 0.05, 0.99 * seam_fade)
	_build_strip_ribbon(
		parent,
		"SeepStream_%d" % seep_idx,
		spine,
		widths,
		1.0,
		0.0,
		center_col,
		edge_col,
		phase_off,
		shared_mat
	)

	# 5. Selected yellow-orange hot cores ONLY at orifice & lower bead/thick swellings
	var core_widths: Array[float] = []
	for i in range(widths.size()):
		var t: float = float(i) / float(maxi(1, widths.size() - 1))
		var hot_gate: float = 1.0 if (t < 0.28 or (has_bead and t > 0.70 and t < 0.95)) else 0.38
		core_widths.append(widths[i] * 0.50 * hot_gate)
	_build_strip_ribbon(
		parent,
		"SeepCore_%d" % seep_idx,
		spine,
		core_widths,
		1.0,
		0.0,
		Color(1.0, 0.80, 0.24, 0.92 * seam_fade),
		Color(1.0, 0.42, 0.05, 0.0),
		phase_off + 2.7,
		shared_mat
	)

	# Optional small side fork branching cleanly mid-way down medium/long streams
	if make_fork and spine.size() >= 6:
		var branch_idx: int = clampi(int(round(float(spine.size()) * rng.randf_range(0.28, 0.55))), 1, spine.size() - 2)
		var b_origin: Vector2 = spine[branch_idx]
		var b_dir: float = -1.0 if rng.randf() < 0.5 else 1.0
		var b_len: float = rng.randf_range(18.0, minf(48.0, stream_len * 0.42))
		var b_steps: int = 5
		var b_spine := PackedVector2Array()
		var b_widths: Array[float] = []
		var b_cur := b_origin
		var b_w0 := widths[branch_idx] * 0.58
		for bi in range(b_steps + 1):
			var bt := float(bi) / float(b_steps)
			b_spine.append(b_cur)
			b_widths.append(maxf(0.9, b_w0 * lerpf(1.0, 0.38, bt)))
			b_cur += Vector2(b_dir * rng.randf_range(2.0, 4.5), b_len / float(b_steps))
		_build_strip_ribbon(
			parent,
			"SeepFork_%d" % seep_idx,
			b_spine,
			b_widths,
			1.0,
			0.0,
			Color(0.92, 0.28, 0.04, 0.94 * seam_fade),
			Color(0.38, 0.04, 0.015, 0.92 * seam_fade),
			phase_off + 5.1,
			shared_mat
		)

## Builds a 3-column contoured strip Polygon2D (left_edge, center_spine, right_edge) + rounded cap
## so each lava drip renders smooth outer dark-crimson crust edges and warm orange center without flat boxy lines.
static func _build_strip_ribbon(
	parent: Node2D,
	node_name: String,
	spine: PackedVector2Array,
	widths: Array[float],
	width_mul: float,
	pad_px: float,
	center_col: Color,
	edge_col: Color,
	phase_off: float,
	mat: ShaderMaterial
) -> void:
	var n: int = spine.size()
	if n < 2 or widths.size() != n:
		return

	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var polys: Array = []

	var dist_accum: float = 0.0
	for i in range(n):
		var p := spine[i]
		if i > 0:
			dist_accum += p.distance_to(spine[i - 1])
		var tangent: Vector2
		if i == 0:
			tangent = (spine[1] - spine[0]).normalized()
		elif i == n - 1:
			tangent = (spine[n - 1] - spine[n - 2]).normalized()
		else:
			tangent = (spine[i + 1] - spine[i - 1]).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector2.DOWN
		var normal := Vector2(-tangent.y, tangent.x)
		var hw: float = widths[i] * width_mul + pad_px

		# 3 vertices per row: left(3*i), center(3*i+1), right(3*i+2)
		pts.append(p - normal * hw)
		pts.append(p)
		pts.append(p + normal * hw)

		cols.append(edge_col)
		cols.append(center_col)
		cols.append(edge_col)

		var uv_y: float = dist_accum * 0.04 + phase_off
		uvs.append(Vector2(0.0, uv_y))
		uvs.append(Vector2(0.5, uv_y))
		uvs.append(Vector2(1.0, uv_y))

	for i in range(n - 1):
		var r0 := i * 3
		var r1 := (i + 1) * 3
		# Left half quad
		polys.append(PackedInt32Array([r0, r0 + 1, r1 + 1]))
		polys.append(PackedInt32Array([r0, r1 + 1, r1]))
		# Right half quad
		polys.append(PackedInt32Array([r0 + 1, r0 + 2, r1 + 2]))
		polys.append(PackedInt32Array([r0 + 1, r1 + 2, r1 + 1]))

	# Rounded hanging bead cap at bottom tip of stream
	var tip_p := spine[n - 1]
	var tip_tan := (spine[n - 1] - spine[n - 2]).normalized()
	if tip_tan.length_squared() < 0.0001:
		tip_tan = Vector2.DOWN
	var tip_n := Vector2(-tip_tan.y, tip_tan.x)
	var tip_hw: float = widths[n - 1] * width_mul + pad_px
	var cap_c_idx := pts.size()
	pts.append(tip_p)
	cols.append(center_col)
	uvs.append(Vector2(0.5, dist_accum * 0.04 + phase_off))

	var arc_segs: int = 6
	var first_arc_idx := pts.size()
	for a in range(arc_segs + 1):
		var ang := lerpf(PI, 0.0, float(a) / float(arc_segs))
		var rim_dir := tip_n * cos(ang) + tip_tan * sin(ang) * 1.15
		pts.append(tip_p + rim_dir * tip_hw)
		cols.append(edge_col)
		uvs.append(Vector2(0.0 if a < arc_segs / 2 else 1.0, (dist_accum + tip_hw) * 0.04 + phase_off))
	for a in range(arc_segs):
		polys.append(PackedInt32Array([cap_c_idx, first_arc_idx + a, first_arc_idx + a + 1]))

	var poly := Polygon2D.new()
	poly.name = node_name
	poly.polygon = pts
	poly.polygons = polys
	poly.vertex_colors = cols
	poly.uv = uvs
	if mat:
		poly.material = mat
	parent.add_child(poly)
