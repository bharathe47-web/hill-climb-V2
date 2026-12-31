class_name WastelandTerrainVisuals
extends RefCounted

## WastelandTerrainVisuals: VISUAL-ONLY builder for the Survival (DESTROYED_CITY theme)
## post-apocalyptic wasteland terrain.
##
## Contract with TerrainSegment:
##  - Reads the segment's generated_surface_points / position / local bottom. Never writes
##    surface points, the CollisionPolygon2D, collision layers/masks or the physics material.
##  - Creates only Polygon2D / Line2D / Sprite2D nodes (no CollisionObject2D of any kind).
##  - Every layer boundary and tint is a continuous function of WORLD x, and every UV is
##    world-space planar, so adjacent segments meet with no seams while scrolling.

const ROOT := "res://assets/environment/survival/wasteland/terrain/"
const ENV_ROOT := "res://assets/environment/survival/wasteland/environment/"

# --- Layer textures (all seamless / horizontally tileable) ---
static var TEX_CRUST: Texture2D:
	get: return ModeArt.tex(ROOT + "layers/surface_crust.webp")
static var TEX_UPPER: Texture2D:
	get: return ModeArt.tex(ROOT + "layers/upper_compacted_soil.webp")
static var TEX_MIDDLE: Texture2D:
	get: return ModeArt.tex(ROOT + "layers/middle_reddish_earth.webp")
static var TEX_BEDROCK: Texture2D:
	get: return ModeArt.tex(ROOT + "layers/lower_dark_bedrock.webp")
static var TEX_EDGE_UPPER_MID: Texture2D:
	get: return ModeArt.tex(ROOT + "layers/layer_transition_upper_to_mid.png")
static var TEX_EDGE_MID_BED: Texture2D:
	get: return ModeArt.tex(ROOT + "layers/layer_transition_mid_to_bedrock.png")
static var TEX_EDGE_JAGGED: Texture2D:
	get: return ModeArt.tex(ROOT + "layers/foreground_rock_silhouette_strip.png")

# --- Surface decals (cracks / erosion / dust) ---
static var TEX_CRACKS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "cracks/fine_crack_01.png"),
		ModeArt.tex(ROOT + "cracks/fine_crack_02.png"),
		ModeArt.tex(ROOT + "cracks/large_crack_cluster_01.webp"),
		ModeArt.tex(ROOT + "cracks/crack_overlay_64.webp"),
	]
static var TEX_DUST: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "cracks/dusty_worn_patch_01.webp"),
		ModeArt.tex(ROOT + "cracks/dusty_worn_patch_02.webp"),
	]
static var TEX_SHADOWS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "shadows/contact_shadow_01.png"),
		ModeArt.tex(ROOT + "shadows/contact_shadow_02.png"),
		ModeArt.tex(ROOT + "shadows/contact_shadow_03.webp"),
	]

# --- Embedded underground details (hand-drawn warm-outlined stones, pipes, slabs, skulls) ---
static var TEX_UNDERGROUND: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "underground/embedded_stones_soil.webp"),
		ModeArt.tex(ROOT + "underground/pebble_01.png"),
		ModeArt.tex(ROOT + "underground/pebble_02.png"),
		ModeArt.tex(ROOT + "underground/pebble_03.png"),
		ModeArt.tex(ROOT + "underground/pebble_04.png"),
		ModeArt.tex(ROOT + "underground/pebble_cluster_01.png"),
		ModeArt.tex(ROOT + "rubble/broken_concrete_chunk_01.webp"),
	]
static var TEX_UNDERGROUND_DEBRIS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "rubble/pipe_debris_01.webp"),
		ModeArt.tex(ROOT + "rubble/pipe_debris_02.webp"),
		ModeArt.tex(ROOT + "rubble/broken_slab_01.webp"),
		ModeArt.tex(ROOT + "rubble/broken_slab_02.png"),
		ModeArt.tex(ROOT + "rubble/buried_skull_01.webp"),
		ModeArt.tex(ROOT + "rubble/broken_concrete_chunk_01.webp"),
		ModeArt.tex(ROOT + "rocks/slab_ledge_23.webp"),
		ModeArt.tex(ROOT + "rocks/slab_ledge_24.webp"),
	]

# --- Surface props (half-buried along crust edge, behind the vehicle) ---
static var TEX_SLABS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "rubble/broken_slab_01.webp"),
		ModeArt.tex(ROOT + "rubble/broken_slab_02.png"),
	]
static var TEX_RUBBLE: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "rubble/broken_concrete_chunk_01.webp"),
		ModeArt.tex(ROOT + "rubble/pipe_debris_01.webp"),
		ModeArt.tex(ROOT + "rubble/pipe_debris_02.webp"),
	]
static var TEX_SMALL_ROCKS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "underground/pebble_cluster_01.png"),
		ModeArt.tex(ROOT + "underground/pebble_01.png"),
		ModeArt.tex(ROOT + "underground/pebble_02.png"),
		ModeArt.tex(ROOT + "rubble/broken_concrete_chunk_01.webp"),
	]
static var TEX_LEDGES: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "rocks/slab_ledge_23.webp"),
		ModeArt.tex(ROOT + "rocks/slab_ledge_24.webp"),
		ModeArt.tex(ROOT + "rocks/slab_ledge_25.webp"),
		ModeArt.tex(ROOT + "rocks/slab_ledge_26.webp"),
	]
static var TEX_DEAD_TREES: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "vegetation/dead_tree_stump_01.webp"),
		ModeArt.tex(ENV_ROOT + "midground_totem_stump.webp"),
		ModeArt.tex(ROOT + "vegetation/dry_dead_branches_01.webp"),
		ModeArt.tex(ROOT + "vegetation/dry_dead_branches_02.webp"),
		ModeArt.tex(ROOT + "vegetation/dry_dead_branches_03.webp"),
	]
static var TEX_SHRUBS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "vegetation/dead_bush_01.webp"),
		ModeArt.tex(ROOT + "vegetation/dry_grass_tuft.webp"),
	]
static var TEX_BONES: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "rubble/buried_skull_01.webp"),
		ModeArt.tex(ROOT + "bones/desert_skull_rib_skeleton.webp"),
		ModeArt.tex(ROOT + "bones/bone_platform_01.webp"),
		ModeArt.tex(ROOT + "bones/bone_platform_02.webp"),
	]
static var TEX_LANDMARKS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "landmarks/half_buried_vehicle_wreck.webp"),
		ModeArt.tex(ROOT + "landmarks/caravan_wreck.webp"),
	]
const LANDMARK_HEIGHTS: Array[float] = [62.0, 96.0]

# --- Palette (warm hand-illustrated wasteland matching reference) ---
const OUTLINE_COLOR := Color(0.18, 0.09, 0.09, 1.0)     # #2d1618
const CRUST_BOT_OUTLINE := Color(0.24, 0.12, 0.09, 0.92)
const LIP_COLOR := Color(0.98, 0.93, 0.74, 0.85)
const CRUST_TOP := Color(1.03, 1.00, 0.94, 1.0)         # pale dusty cream-tan
const CRUST_BOTTOM := Color(0.90, 0.82, 0.68, 1.0)      # warm dusty ochre
const UPPER_TINT := Color(1.02, 0.96, 0.92, 1.0)        # warm rusty terracotta soil
const MIDDLE_TINT := Color(1.0, 0.95, 0.92, 1.0)        # deep reddish-maroon earth
const BEDROCK_ROWS: Array[Color] = [
	Color(0.95, 0.90, 0.88, 1.0),
	Color(0.84, 0.78, 0.78, 1.0),
	Color(0.68, 0.62, 0.62, 1.0),
	Color(0.45, 0.40, 0.40, 1.0),
]
const BEDROCK_ROW_OFFSETS: Array[float] = [0.0, 220.0, 650.0]

const NODE_LAYERS := "WastelandLayers"
const NODE_SURFACE := "WastelandSurfaceDetail"
const NODE_EDGE := "WastelandSurfaceEdge"

# ---------------------------------------------------------------------------------------
# Continuous world-x boundary functions (identical value at a shared segment edge)
# ---------------------------------------------------------------------------------------
static func crust_depth(wx: float) -> float:
	return 20.0 + sin(wx * 0.015) * 3.5 + sin(wx * 0.053 + 1.1) * 1.8

static func upper_depth(wx: float) -> float:
	return 112.0 + sin(wx * 0.0046 + 0.6) * 20.0 + sin(wx * 0.019 + 2.0) * 7.0

static func middle_depth(wx: float) -> float:
	return 235.0 + sin(wx * 0.0029 + 2.4) * 38.0 + sin(wx * 0.013 + 0.4) * 12.0

static func _crust_variation(wx: float) -> float:
	return sin(wx * 0.0024 + 0.8) * 0.6 + sin(wx * 0.0071 + 2.2) * 0.4

# ---------------------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------------------
static func build(seg: Node2D, surface: PackedVector2Array, local_bottom_y: float,
		ground_polygon: Polygon2D, subsoil_polygon: Polygon2D) -> void:
	var n := surface.size()
	if n < 2:
		return
	var origin_x: float = seg.position.x
	var origin_y: float = seg.position.y

	var layers := _ensure_container(seg, NODE_LAYERS, subsoil_polygon)
	var surface_detail := _ensure_container(seg, NODE_SURFACE, ground_polygon)
	var edge := _ensure_container(seg, NODE_EDGE, surface_detail)
	_clear(layers)
	_clear(surface_detail)
	_clear(edge)

	var wxs := PackedFloat32Array()
	wxs.resize(n)
	for i in range(n):
		wxs[i] = origin_x + surface[i].x

	# 1. Lower dark bedrock (full body down to global bottom so no gap ever shows)
	if subsoil_polygon:
		var rows: Array = []
		var colors: Array = []
		rows.append(_offset_row(surface, wxs, func(wx: float) -> float: return crust_depth(wx) - 2.0))
		colors.append(BEDROCK_ROWS[0])
		for r in range(BEDROCK_ROW_OFFSETS.size()):
			var extra: float = BEDROCK_ROW_OFFSETS[r]
			rows.append(_offset_row(surface, wxs, func(wx: float) -> float: return middle_depth(wx) + extra, local_bottom_y))
			colors.append(BEDROCK_ROWS[mini(r, BEDROCK_ROWS.size() - 1)])
		var bottom_row := PackedVector2Array()
		bottom_row.resize(n)
		for i in range(n):
			bottom_row[i] = Vector2(surface[i].x, local_bottom_y)
		rows.append(bottom_row)
		colors.append(BEDROCK_ROWS[BEDROCK_ROWS.size() - 1])
		_fill_strip(subsoil_polygon, rows, colors, origin_x, origin_y, TEX_BEDROCK, 0.9)
		subsoil_polygon.color = Color.WHITE
		subsoil_polygon.visible = true
		subsoil_polygon.z_index = 0

	# 2. Middle reddish-brown / maroon earth
	var mid_poly := _new_poly(layers, "MiddleEarth")
	_fill_strip(mid_poly, [
		_offset_row(surface, wxs, func(wx: float) -> float: return upper_depth(wx) - 4.0),
		_offset_row(surface, wxs, func(wx: float) -> float: return middle_depth(wx) + 6.0, local_bottom_y),
	], [MIDDLE_TINT, MIDDLE_TINT * Color(0.84, 0.80, 0.80, 1.0)], origin_x, origin_y, TEX_MIDDLE, 0.85)

	# 3. Upper warm rusty compacted soil
	var up_poly := _new_poly(layers, "UpperSoil")
	_fill_strip(up_poly, [
		_offset_row(surface, wxs, func(wx: float) -> float: return crust_depth(wx) - 2.0),
		_offset_row(surface, wxs, func(wx: float) -> float: return upper_depth(wx) + 2.0, local_bottom_y),
	], [UPPER_TINT, UPPER_TINT * Color(0.90, 0.86, 0.84, 1.0)], origin_x, origin_y, TEX_UPPER, 0.95)

	# 4. Irregular geological layer boundary strips
	_edge_strip(layers, "EdgeUpperMid", surface, wxs, upper_depth, TEX_EDGE_UPPER_MID,
		Color(1.0, 0.96, 0.94, 1.0), origin_x, local_bottom_y, 0.0)
	_edge_strip(layers, "EdgeMidBedrock", surface, wxs, middle_depth, TEX_EDGE_MID_BED,
		Color(1.0, 0.94, 0.92, 1.0), origin_x, local_bottom_y, 0.0)
	_edge_strip(layers, "EdgeDeepRock", surface, wxs, func(wx: float) -> float: return middle_depth(wx) + 125.0 + sin(wx * 0.006) * 26.0,
		TEX_EDGE_JAGGED, Color(0.88, 0.82, 0.80, 0.85), origin_x, local_bottom_y, 173.0)

	# 5. Embedded underground stones, pipes, slabs, skulls & concrete fragments
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(origin_x) * 1.0) + 50111
	_scatter_underground(layers, seg, surface, rng)
	_scatter_embedded_debris(layers, seg, surface, rng)

	# 6. Surface crust (pale dusty tan broken-road crust) - reuses existing GroundPolygon
	var bot := _offset_row(surface, wxs, func(wx: float) -> float: return crust_depth(wx) + 1.0)
	if ground_polygon:
		var top := PackedVector2Array(surface)
		ground_polygon.color = Color.WHITE
		ground_polygon.texture = TEX_CRUST
		ground_polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ground_polygon.texture_scale = Vector2.ONE
		ground_polygon.z_index = 0
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		for r in range(2):
			var row: PackedVector2Array = top if r == 0 else bot
			for i in range(n):
				var v := row[i]
				pts.append(v)
				uvs.append(Vector2(origin_x + v.x, origin_y + v.y))
				var k := _crust_variation(wxs[i])
				var base := CRUST_TOP if r == 0 else CRUST_BOTTOM
				cols.append(Color(base.r - k * 0.04, base.g - k * 0.05, base.b - k * 0.08, 1.0))
		ground_polygon.polygon = pts
		ground_polygon.polygons = _strip_tris(2, n)
		ground_polygon.uv = uvs
		ground_polygon.vertex_colors = cols
		ground_polygon.visible = true

	# 7. Cracks, erosion, slab seams and dusty patches inside the crust & upper soil
	_scatter_surface_decals(surface_detail, seg, surface, rng)
	_build_crust_slab_seams(edge, surface, bot, rng)

	# 8. Hand-drawn cel outlines on the crust (top driving contour + crust underside + inner highlight)
	var outline_line := Line2D.new()
	outline_line.name = "CrustOutline"
	edge.add_child(outline_line)
	outline_line.visible = true
	outline_line.points = surface
	outline_line.width = 3.4
	outline_line.default_color = OUTLINE_COLOR
	outline_line.joint_mode = Line2D.LINE_JOINT_ROUND
	outline_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	outline_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	outline_line.antialiased = true

	var lip_line := Line2D.new()
	lip_line.name = "CrustLip"
	edge.add_child(lip_line)
	var lip := PackedVector2Array()
	lip.resize(n)
	for i in range(n):
		lip[i] = surface[i] + Vector2(0.0, 3.0)
	lip_line.visible = true
	lip_line.points = lip
	lip_line.width = 2.0
	lip_line.default_color = LIP_COLOR
	lip_line.joint_mode = Line2D.LINE_JOINT_ROUND
	lip_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	lip_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	lip_line.antialiased = true

	var crust_bottom_line := Line2D.new()
	crust_bottom_line.name = "CrustBottomOutline"
	edge.add_child(crust_bottom_line)
	crust_bottom_line.visible = true
	crust_bottom_line.points = bot
	crust_bottom_line.width = 2.4
	crust_bottom_line.default_color = CRUST_BOT_OUTLINE
	crust_bottom_line.joint_mode = Line2D.LINE_JOINT_ROUND
	crust_bottom_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	crust_bottom_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	crust_bottom_line.antialiased = true

## Adds short diagonal slab-crack lines across the crust so it looks like weathered broken slabs.
static func _build_crust_slab_seams(edge: Node2D, surface: PackedVector2Array, bot: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var n := surface.size()
	if n < 6:
		return
	var step := 6
	var i := rng.randi_range(2, 5)
	while i < n - 2:
		var seam := Line2D.new()
		seam.width = rng.randf_range(1.8, 2.5)
		seam.default_color = OUTLINE_COLOR
		seam.begin_cap_mode = Line2D.LINE_CAP_ROUND
		seam.end_cap_mode = Line2D.LINE_CAP_ROUND
		seam.antialiased = true
		var p_top := surface[i] + Vector2(0.0, 1.5)
		var p_bot := bot[i] + Vector2(rng.randf_range(-8.0, 8.0), -1.0)
		seam.points = PackedVector2Array([p_top, (p_top + p_bot) * 0.5 + Vector2(rng.randf_range(-2.5, 2.5), 0.0), p_bot])
		edge.add_child(seam)
		i += rng.randi_range(step, step + 5)

# ---------------------------------------------------------------------------------------
# Surface props (called from TerrainSegment._build_decorations for the Survival theme)
# ---------------------------------------------------------------------------------------
static func build_props(seg: Node2D, decorations_root: Node2D, surface: PackedVector2Array,
		segment_length: float, rng: RandomNumberGenerator) -> void:
	if decorations_root == null or surface.size() < 4 or segment_length < 260.0:
		return
	var surface_detail: Node2D = seg.get_node_or_null(NODE_SURFACE)

	# Rare distant-shoulder landmark behind the driving line (~1 in 3 segments)
	if rng.randf() < 0.34:
		var lx := rng.randf_range(0.25, 0.75) * segment_length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var ang := _slope_angle(info["normal"])
		if absf(ang) < deg_to_rad(16.0):
			var li: int = rng.randi() % TEX_LANDMARKS.size()
			var tex: Texture2D = TEX_LANDMARKS[li]
			var sc: float = LANDMARK_HEIGHTS[li] / float(tex.get_height()) * rng.randf_range(0.85, 1.05)
			var spr := _prop(decorations_root, tex, info["point"], sc, ang * 0.45, -4, 0.28, rng)
			spr.modulate = Color(0.88, 0.78, 0.68, 0.94)

	# Evenly spread wasteland dressing along the driving ridge (behind bike, zero colliders)
	var slot_count := maxi(5, int(segment_length / 135.0))
	for s in range(slot_count):
		var frac := (float(s) + rng.randf_range(0.22, 0.78)) / float(slot_count)
		var lx := frac * segment_length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var pt: Vector2 = info["point"]
		var ang := _slope_angle(info["normal"])
		var slope_deg := absf(rad_to_deg(ang))
		var roll := rng.randf()
		var spr: Sprite2D = null
		if roll < 0.22:
			# Tilted broken pale crust / concrete slabs half-sunk into the dirt edge
			var tex: Texture2D = TEX_SLABS[rng.randi() % TEX_SLABS.size()]
			var sc := rng.randf_range(0.28, 0.38)
			spr = _prop(decorations_root, tex, pt, sc, ang + rng.randf_range(-0.22, 0.22), -2, 0.48, rng)
			spr.modulate = Color(0.96, 0.91, 0.82, 1.0)
		elif roll < 0.38:
			# Rusty pipe / concrete rubble half-buried
			var tex: Texture2D = TEX_RUBBLE[rng.randi() % TEX_RUBBLE.size()]
			var sc := rng.randf_range(0.24, 0.34)
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.7 + rng.randf_range(-0.18, 0.18), -2, 0.42, rng)
			spr.modulate = Color(0.92, 0.84, 0.76, 1.0)
		elif roll < 0.54:
			var tex: Texture2D = TEX_SMALL_ROCKS[rng.randi() % TEX_SMALL_ROCKS.size()]
			var sc := rng.randf_range(0.85, 1.25) if tex.get_width() < 64 else rng.randf_range(0.45, 0.68)
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.7, -1, 0.30, rng)
			spr.modulate = Color(0.90, 0.80, 0.70, 1.0)
		elif roll < 0.64:
			var tex: Texture2D = TEX_SMALL_ROCKS[rng.randi() % TEX_SMALL_ROCKS.size()]
			var sc := rng.randf_range(0.50, 0.72) if tex.get_width() < 64 else rng.randf_range(0.32, 0.46)
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.7, -1, 0.36, rng)
			spr.modulate = Color(0.88, 0.78, 0.68, 1.0)
		elif roll < 0.78 and slope_deg < 24.0:
			# Gnarled dead tree stumps & branches behind the track
			var tex: Texture2D = TEX_DEAD_TREES[rng.randi() % TEX_DEAD_TREES.size()]
			var sc := rng.randf_range(68.0, 96.0) / float(tex.get_height())
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.22, -3, 0.06, rng)
			spr.modulate = Color(0.82, 0.72, 0.62, 0.96)
		elif roll < 0.90:
			var tex: Texture2D = TEX_SHRUBS[rng.randi() % TEX_SHRUBS.size()]
			var sc := rng.randf_range(28.0, 44.0) / float(tex.get_height())
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.4, -1, 0.14, rng)
			spr.modulate = Color(0.86, 0.74, 0.62, 0.95)
		else:
			var tex: Texture2D = TEX_BONES[rng.randi() % TEX_BONES.size()]
			var sc := rng.randf_range(0.28, 0.40) if tex.get_width() < 200 else rng.randf_range(0.16, 0.24)
			spr = _prop(decorations_root, tex, pt, sc, ang + rng.randf_range(-0.18, 0.18), -2, 0.38, rng)
			spr.modulate = Color(0.92, 0.84, 0.72, 1.0)
		if spr and surface_detail:
			_contact_shadow(surface_detail, spr, pt, ang, rng)

# ---------------------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------------------
static func _ensure_container(seg: Node2D, node_name: String, after: Node) -> Node2D:
	var c := seg.get_node_or_null(node_name) as Node2D
	if c == null:
		c = Node2D.new()
		c.name = node_name
		seg.add_child(c)
	c.visible = true
	c.z_index = 0
	if after and after.get_parent() == seg:
		seg.move_child(c, after.get_index() + 1)
	return c

static func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

## Hides the wasteland-only containers (used when the segment is not wasteland-themed).
static func hide_for(seg: Node) -> void:
	for nm in [NODE_LAYERS, NODE_SURFACE, NODE_EDGE]:
		var c := seg.get_node_or_null(nm)
		if c:
			_clear(c)
			c.visible = false

static func _new_poly(parent: Node2D, node_name: String) -> Polygon2D:
	var p := Polygon2D.new()
	p.name = node_name
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	parent.add_child(p)
	return p

static func _offset_row(surface: PackedVector2Array, wxs: PackedFloat32Array, depth_fn: Callable, max_y: float = INF) -> PackedVector2Array:
	var row := PackedVector2Array()
	row.resize(surface.size())
	for i in range(surface.size()):
		var y: float = surface[i].y + float(depth_fn.call(wxs[i]))
		row[i] = Vector2(surface[i].x, minf(y, max_y))
	return row

static func _strip_tris(n_rows: int, n_cols: int) -> Array:
	var tris: Array = []
	for r in range(n_rows - 1):
		var a := r * n_cols
		var b := (r + 1) * n_cols
		for i in range(n_cols - 1):
			tris.append(PackedInt32Array([a + i, a + i + 1, b + i + 1]))
			tris.append(PackedInt32Array([a + i, b + i + 1, b + i]))
	return tris

static func _fill_strip(poly: Polygon2D, rows: Array, colors: Array, origin_x: float, origin_y: float, tex: Texture2D, uv_scale: float) -> void:
	var n_cols: int = (rows[0] as PackedVector2Array).size()
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for r in range(rows.size()):
		var row: PackedVector2Array = rows[r]
		for i in range(n_cols):
			var v := row[i]
			pts.append(v)
			uvs.append(Vector2(origin_x + v.x, origin_y + v.y) * uv_scale)
			cols.append(colors[r])
	poly.texture = tex
	poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poly.texture_scale = Vector2.ONE
	poly.polygon = pts
	poly.polygons = _strip_tris(rows.size(), n_cols)
	poly.uv = uvs
	poly.vertex_colors = cols

static func _edge_strip(parent: Node2D, node_name: String, surface: PackedVector2Array, wxs: PackedFloat32Array,
		depth_fn: Callable, tex: Texture2D, tint: Color, origin_x: float, max_y: float, u_offset: float) -> void:
	var poly := _new_poly(parent, node_name)
	var n := surface.size()
	var tex_h := float(tex.get_height())
	const ABOVE := 34.0
	const BELOW := 58.0
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var v_rows: Array[float] = [0.0, 48.0, tex_h]
	var y_offs: Array[float] = [-ABOVE, 48.0 - ABOVE, BELOW]
	var alphas: Array[float] = [1.0, 1.0, 0.0]
	for r in range(3):
		for i in range(n):
			var by: float = surface[i].y + float(depth_fn.call(wxs[i]))
			pts.append(Vector2(surface[i].x, minf(by + y_offs[r], max_y)))
			uvs.append(Vector2(wxs[i] + u_offset, v_rows[r]))
			cols.append(Color(tint.r, tint.g, tint.b, tint.a * alphas[r]))
	poly.texture = tex
	poly.polygon = pts
	poly.polygons = _strip_tris(3, n)
	poly.uv = uvs
	poly.vertex_colors = cols

static func _scatter_underground(parent: Node2D, seg: Node2D, surface: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var length: float = surface[surface.size() - 1].x - surface[0].x
	var count := int(length / 72.0)
	for k in range(count):
		var lx := surface[0].x + rng.randf_range(0.02, 0.98) * length
		var sy: float = seg.get_surface_y_at(lx)
		var wx: float = seg.position.x + lx
		var depth := rng.randf_range(crust_depth(wx) + 20.0, middle_depth(wx) + 140.0)
		var tex: Texture2D = TEX_UNDERGROUND[rng.randi() % TEX_UNDERGROUND.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.position = Vector2(lx, sy + depth)
		var target := rng.randf_range(16.0, 32.0) if tex.get_width() > 60 else rng.randf_range(11.0, 22.0)
		var sc := target / float(maxi(tex.get_width(), tex.get_height())) * (2.0 if tex.get_width() > 60 else 1.0)
		spr.scale = Vector2(sc, sc)
		spr.rotation = rng.randf_range(-PI, PI) if tex.get_width() < 60 else rng.randf_range(-0.35, 0.35)
		spr.flip_h = rng.randf() < 0.5
		var shade := clampf(1.0 - (depth - 35.0) / 480.0, 0.42, 0.95)
		spr.modulate = Color(shade, shade * 0.88, shade * 0.82, 1.0)
		parent.add_child(spr)

## Half-buried pipes, broken slabs, rocks & skulls packed into the illustrated brown earth
## cross-section, strictly below the riding crust.
static func _scatter_embedded_debris(parent: Node2D, seg: Node2D, surface: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var length: float = surface[surface.size() - 1].x - surface[0].x
	var count := int(length / 68.0)
	for k in range(count):
		var lx := surface[0].x + rng.randf_range(0.03, 0.97) * length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var pt: Vector2 = info["point"]
		var wx: float = seg.position.x + lx
		var tex: Texture2D = TEX_UNDERGROUND_DEBRIS[rng.randi() % TEX_UNDERGROUND_DEBRIS.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		var target_w := rng.randf_range(42.0, 74.0)
		var sc := target_w / float(tex.get_width())
		spr.scale = Vector2(sc, sc)
		var half_h := float(tex.get_height()) * sc * 0.5
		var depth := rng.randf_range(crust_depth(wx) + half_h + 6.0, upper_depth(wx) + 55.0)
		spr.position = Vector2(lx, pt.y + depth)
		spr.rotation = _slope_angle(info["normal"]) + rng.randf_range(-0.45, 0.45)
		spr.flip_h = rng.randf() < 0.5
		var shade := clampf(0.92 - (depth - 30.0) / 420.0, 0.48, 0.92)
		spr.modulate = Color(shade, shade * 0.88, shade * 0.80, 1.0)
		parent.add_child(spr)

static func _scatter_surface_decals(parent: Node2D, seg: Node2D, surface: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var length: float = surface[surface.size() - 1].x - surface[0].x
	var crack_count := maxi(1, int(length / 190.0))
	for k in range(crack_count):
		var lx := surface[0].x + rng.randf_range(0.05, 0.95) * length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var pt: Vector2 = info["point"]
		var tex: Texture2D = TEX_CRACKS[rng.randi() % TEX_CRACKS.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		var target_w := rng.randf_range(38.0, 68.0)
		var sc := target_w / float(tex.get_width())
		spr.scale = Vector2(sc, sc * rng.randf_range(0.45, 0.70))
		var half_h := float(tex.get_height()) * spr.scale.y * 0.5
		spr.position = pt + Vector2(0.0, maxf(half_h + 6.0, rng.randf_range(15.0, 38.0)))
		spr.rotation = _slope_angle(info["normal"]) + rng.randf_range(-0.15, 0.15)
		spr.flip_h = rng.randf() < 0.5
		spr.modulate = Color(0.20, 0.10, 0.08, rng.randf_range(0.38, 0.58))
		parent.add_child(spr)

	var dust_count := maxi(1, int(length / 320.0))
	for k in range(dust_count):
		var lx := surface[0].x + rng.randf_range(0.05, 0.95) * length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var tex: Texture2D = TEX_DUST[rng.randi() % TEX_DUST.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		var sc := rng.randf_range(0.55, 0.85)
		spr.scale = Vector2(sc, sc * 0.42)
		spr.position = (info["point"] as Vector2) + Vector2(0.0, 12.0)
		spr.rotation = _slope_angle(info["normal"])
		spr.modulate = Color(1.0, 0.92, 0.78, rng.randf_range(0.22, 0.36))
		parent.add_child(spr)

static func _prop(root: Node2D, tex: Texture2D, ground_pt: Vector2, sc: float, rot: float, z: int, bury_frac: float, rng: RandomNumberGenerator) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.scale = Vector2(sc, sc)
	spr.flip_h = rng.randf() < 0.5
	spr.centered = true
	var h := float(tex.get_height())
	spr.offset = Vector2(0.0, -h * 0.5 + h * bury_frac)
	spr.position = ground_pt
	spr.rotation = clampf(rot, -0.6, 0.6)
	spr.z_index = z
	spr.add_to_group("biome_normal_visual")
	root.add_child(spr)
	return spr

static func _contact_shadow(parent: Node2D, spr: Sprite2D, pt: Vector2, ang: float, rng: RandomNumberGenerator) -> void:
	var tex: Texture2D = TEX_SHADOWS[rng.randi() % TEX_SHADOWS.size()]
	var w := clampf(float(spr.texture.get_width()) * absf(spr.scale.x) * 0.72, 18.0, 110.0)
	var sh := Sprite2D.new()
	sh.texture = tex
	var sc := w / float(tex.get_width())
	sh.scale = Vector2(sc, sc * 0.50)
	sh.position = pt + Vector2(0.0, 3.0)
	sh.rotation = ang
	sh.modulate = Color(0.22, 0.11, 0.06, 0.36)
	parent.add_child(sh)

static func _slope_angle(normal: Vector2) -> float:
	return atan2(normal.x, -normal.y)

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [TEX_CRUST, TEX_UPPER, TEX_MIDDLE, TEX_BEDROCK, TEX_EDGE_UPPER_MID, TEX_EDGE_MID_BED,
		TEX_EDGE_JAGGED, TEX_CRACKS, TEX_DUST, TEX_SHADOWS, TEX_UNDERGROUND, TEX_UNDERGROUND_DEBRIS,
		TEX_SLABS, TEX_RUBBLE, TEX_SMALL_ROCKS, TEX_LEDGES, TEX_DEAD_TREES, TEX_SHRUBS, TEX_BONES,
		TEX_LANDMARKS]
