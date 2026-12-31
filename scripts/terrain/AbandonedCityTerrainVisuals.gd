class_name AbandonedCityTerrainVisuals
extends RefCounted

## AbandonedCityTerrainVisuals: VISUAL-ONLY builder for Survival Mode's abandoned-city terrain
## (TerrainTheme.DESTROYED_CITY).
##
## Contract with TerrainSegment:
##  - Reads generated_surface_points / position / local_bottom_y. Never writes surface points,
##    CollisionPolygon2D, collision layers/masks, or the physics material.
##  - Creates only Polygon2D / Line2D / Sprite2D nodes (zero CollisionObject2D nodes).
##  - Every layer boundary is a continuous function of WORLD x and every UV is world-space planar,
##    so adjacent segments meet seamlessly while scrolling.

const ROOT := "res://assets/modes/survival/abandoned_city/"
const ROOT_V2 := "res://assets/modes/survival/abandoned_city_v2/"

# --- Road & Retaining Wall Seamless Layer Textures (extracted from g.png) ---
static var TEX_ROAD_CRUST: Texture2D:
	get: return ModeArt.tex(ROOT_V2 + "terrain/road_crust_tile.webp")
static var TEX_WALL_CONCRETE: Texture2D:
	get: return ModeArt.tex(ROOT_V2 + "terrain/wall_concrete_tile.webp")
static var TEX_WALL_BRICK: Texture2D:
	get: return ModeArt.tex(ROOT_V2 + "terrain/wall_brick_tile.webp")
static var TEX_WALL_MIXED: Texture2D:
	get: return ModeArt.tex(ROOT + "terrain/survival_city_wall_mixed_masonry.webp")
static var TEX_WALL_SOIL: Texture2D:
	get: return ModeArt.tex(ROOT + "terrain/survival_city_wall_soil_base.webp")
static var TEX_EDGE_CONC_BRICK: Texture2D:
	get: return ModeArt.tex(ROOT + "terrain/survival_city_wall_transition_concrete_brick.webp")
static var TEX_EDGE_BRICK_SOIL: Texture2D:
	get: return ModeArt.tex(ROOT + "terrain/survival_city_wall_transition_brick_soil.webp")

# --- Wall Patches, Cracks & Shadows ---
static var TEX_BRICK_PATCHES: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "terrain/survival_city_wall_brick_patch_01.webp"),
		ModeArt.tex(ROOT + "terrain/survival_city_wall_brick_patch_02.webp"),
	]
static var TEX_ROAD_CRACKS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "terrain/survival_city_road_crack_01.png"),
		ModeArt.tex(ROOT + "terrain/survival_city_road_crack_02.png"),
		ModeArt.tex(ROOT + "terrain/survival_city_road_crack_03.png"),
	]
static var TEX_WALL_CRACKS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "terrain/survival_city_wall_crack_01.webp"),
		ModeArt.tex(ROOT + "terrain/survival_city_wall_crack_02.webp"),
		ModeArt.tex(ROOT + "terrain/survival_city_wall_crack_03.webp"),
	]
static var TEX_SHADOWS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT + "terrain/survival_city_contact_shadow_01.png"),
		ModeArt.tex(ROOT + "terrain/survival_city_contact_shadow_02.webp"),
	]

# --- Roadside Fences, Walls, Poles, Vegetation, Rubble & Debris (p.png & q.png, zero colliders) ---
static var TEX_FENCES: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "fences/prop_07.webp"),
		ModeArt.tex(ROOT_V2 + "fences/prop_08.webp"),
		ModeArt.tex(ROOT_V2 + "fences/prop_09.webp"),
		ModeArt.tex(ROOT_V2 + "fences/prop_10.webp"),
	]
static var TEX_FENCE_POST: Texture2D:
	get: return ModeArt.tex(ROOT_V2 + "fences/prop_11.webp")
static var TEX_WALLS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "walls/prop_02.webp"),
		ModeArt.tex(ROOT_V2 + "walls/prop_03.webp"),
		ModeArt.tex(ROOT_V2 + "walls/prop_04.webp"),
		ModeArt.tex(ROOT_V2 + "walls/prop_00.webp"),
		ModeArt.tex(ROOT_V2 + "walls/prop_01.webp"),
	]
static var TEX_POLES: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "debris/prop_14.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_15.webp"),
	]
static var TEX_BARRIERS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "debris/prop_12.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_13.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_16.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_17.webp"),
	]
static var TEX_TREES: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "vegetation/veg_00.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_01.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_04.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_10.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_06.webp"),
	]
static var TEX_BUSHES: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "vegetation/veg_13.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_14.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_21.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_22.webp"),
	]
static var TEX_GRASS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "vegetation/veg_15.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_26.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_31.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_33.webp"),
	]
static var TEX_WEEDS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "vegetation/veg_16.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_17.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_24.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_34.webp"),
	]
static var TEX_MOSS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "vegetation/veg_27.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_30.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_32.webp"),
	]
static var TEX_WALL_IVY: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "vegetation/veg_05.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_12.webp"),
	]
static var TEX_HANGING_IVY: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "vegetation/veg_02.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_03.webp"),
		ModeArt.tex(ROOT_V2 + "vegetation/veg_05.webp"),
	]
static var TEX_SMALL_ROCKS: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "debris/prop_25.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_26.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_27.webp"),
	]
static var TEX_RUBBLE: Array[Texture2D]:
	get: return [
		ModeArt.tex(ROOT_V2 + "debris/prop_18.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_19.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_20.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_21.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_22.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_23.webp"),
		ModeArt.tex(ROOT_V2 + "debris/prop_28.webp"),
	]
static var TEX_BG_WRECK: Texture2D:
	get: return ModeArt.tex(ROOT + "foreground/survival_city_car_wreck_bg.webp")

# --- Palette (sunny weathered concrete, exposed brick, moss & dark outlines) ---
const OUTLINE_COLOR := Color(0.15, 0.11, 0.10, 1.0)
const CURB_BOT_OUTLINE := Color(0.13, 0.10, 0.09, 0.94)
const LIP_HIGHLIGHT := Color(0.92, 0.88, 0.80, 0.72)
const ROAD_TOP_TINT := Color(1.04, 1.02, 0.98, 1.0)
const ROAD_BOT_TINT := Color(0.84, 0.80, 0.76, 1.0)
const CONCRETE_TINT := Color(0.94, 0.91, 0.88, 1.0)
const BRICK_TINT := Color(0.98, 0.94, 0.90, 1.0)
const SOIL_ROWS: Array[Color] = [
	Color(0.96, 0.92, 0.88, 1.0),
	Color(0.86, 0.82, 0.78, 1.0),
	Color(0.72, 0.68, 0.64, 1.0),
	Color(0.56, 0.52, 0.50, 1.0),
]
const SOIL_ROW_OFFSETS: Array[float] = [0.0, 180.0, 520.0]

const NODE_LAYERS := "AbandonedCityLayers"
const NODE_SURFACE := "AbandonedCitySurfaceDetail"
const NODE_EDGE := "AbandonedCitySurfaceEdge"
const NODE_BACKGROUND_MOUND := "AbandonedCityBackGroundMound"

# ---------------------------------------------------------------------------------------
# Continuous world-x boundary functions (identical values at shared segment edges)
# ---------------------------------------------------------------------------------------
static func back_mound_height(wx: float) -> float:
	return 94.0 + sin(wx * 0.0085 + 0.4) * 18.0 + sin(wx * 0.024 + 1.7) * 10.0 + sin(wx * 0.058 + 0.9) * 5.0
static func crust_depth(wx: float) -> float:
	return 34.0 + sin(wx * 0.015) * 2.0 + sin(wx * 0.052 + 0.9) * 1.2

static func concrete_depth(wx: float) -> float:
	return 62.0 + sin(wx * 0.0046 + 0.7) * 32.0 + sin(wx * 0.019 + 1.8) * 11.0

static func brick_depth(wx: float) -> float:
	return 200.0 + sin(wx * 0.0034 + 2.1) * 36.0 + sin(wx * 0.013 + 0.5) * 12.0

static func _road_variation(wx: float) -> float:
	return sin(wx * 0.0028 + 0.5) * 0.5 + sin(wx * 0.0083 + 1.9) * 0.35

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
	var back_mound := _ensure_container(seg, NODE_BACKGROUND_MOUND, null)
	back_mound.z_index = -8
	if back_mound.get_parent() == seg:
		seg.move_child(back_mound, 0)
	_clear(layers)
	_clear(surface_detail)
	_clear(edge)
	_clear(back_mound)

	var wxs := PackedFloat32Array()
	wxs.resize(n)
	for i in range(n):
		wxs[i] = origin_x + surface[i].x

	# 0. Terrain-following textured earthy back-ground embankment behind the road (z_index = -8)
	# Sits 65-125px above the road contour with natural dirt/grass/bushes/rubble so bridge
	# pillar bases and building bottoms are cleanly hidden across all hills, dips & water.
	var mound_rng := RandomNumberGenerator.new()
	mound_rng.seed = int(absf(origin_x) * 1.0) + 91417
	_build_back_ground_mound(back_mound, seg, surface, wxs, origin_x, origin_y, mound_rng)

	# 1. Lower rocky earth / dark retaining wall base (full body down to global bottom)
	if subsoil_polygon:
		var rows: Array = []
		var colors: Array = []
		rows.append(_offset_row(surface, wxs, func(wx: float) -> float: return crust_depth(wx) - 2.0))
		colors.append(SOIL_ROWS[0])
		for r in range(SOIL_ROW_OFFSETS.size()):
			var extra: float = SOIL_ROW_OFFSETS[r]
			rows.append(_offset_row(surface, wxs, func(wx: float) -> float: return brick_depth(wx) + extra, local_bottom_y))
			colors.append(SOIL_ROWS[mini(r, SOIL_ROWS.size() - 1)])
		var bottom_row := PackedVector2Array()
		bottom_row.resize(n)
		for i in range(n):
			bottom_row[i] = Vector2(surface[i].x, local_bottom_y)
		rows.append(bottom_row)
		colors.append(SOIL_ROWS[SOIL_ROWS.size() - 1])
		_fill_strip(subsoil_polygon, rows, colors, origin_x, origin_y, TEX_WALL_SOIL, 0.92)
		subsoil_polygon.color = Color.WHITE
		subsoil_polygon.visible = true
		subsoil_polygon.z_index = 0

	# 2. Exposed weathered red-brick masonry middle band
	var brick_poly := _new_poly(layers, "RetainingWallBrick")
	_fill_strip(brick_poly, [
		_offset_row(surface, wxs, func(wx: float) -> float: return concrete_depth(wx) - 6.0),
		_offset_row(surface, wxs, func(wx: float) -> float: return brick_depth(wx) + 8.0, local_bottom_y),
	], [BRICK_TINT, BRICK_TINT * Color(0.80, 0.76, 0.74, 1.0)], origin_x, origin_y, TEX_WALL_BRICK, 0.95)

	# 3. Upper cracked dark concrete retaining wall face (with mixed brick breaks)
	var conc_poly := _new_poly(layers, "RetainingWallConcrete")
	_fill_strip(conc_poly, [
		_offset_row(surface, wxs, func(wx: float) -> float: return crust_depth(wx) - 2.0),
		_offset_row(surface, wxs, func(wx: float) -> float: return concrete_depth(wx) + 4.0, local_bottom_y),
	], [CONCRETE_TINT * Color(0.82, 0.80, 0.78, 1.0), CONCRETE_TINT], origin_x, origin_y, TEX_WALL_CONCRETE, 0.95)

	# Subtle mixed-masonry blend overlay across concrete/brick interface
	var mix_poly := _new_poly(layers, "RetainingWallMixed")
	_fill_strip(mix_poly, [
		_offset_row(surface, wxs, func(wx: float) -> float: return concrete_depth(wx) - 20.0),
		_offset_row(surface, wxs, func(wx: float) -> float: return concrete_depth(wx) + 28.0, local_bottom_y),
	], [Color(1, 1, 1, 0.0), Color(0.95, 0.92, 0.90, 0.24)], origin_x, origin_y, TEX_WALL_MIXED, 0.95)

	# 4. Irregular chipped concrete & dark stone/rubble transition strips (keeps brick courses horizontal)
	_edge_strip(layers, "EdgeConcreteBrick", surface, wxs, concrete_depth, TEX_EDGE_CONC_BRICK,
		Color(0.96, 0.94, 0.92, 1.0), origin_x, local_bottom_y, 0.0, true)
	_edge_strip(layers, "EdgeBrickSoil", surface, wxs, brick_depth, TEX_EDGE_BRICK_SOIL,
		Color(0.94, 0.90, 0.88, 1.0), origin_x, local_bottom_y, 127.0, false)

	# 5. Embedded brick patches, wall cracks, moss & hanging ivy on the retaining wall
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(origin_x) * 1.0) + 60223
	_scatter_wall_details(layers, seg, surface, rng)

	# 6. Playable road crust (worn concrete/asphalt deck + curb lip) -> reuses GroundPolygon
	var bot := _offset_row(surface, wxs, func(wx: float) -> float: return crust_depth(wx) + 1.0)
	if ground_polygon:
		var top := PackedVector2Array(surface)
		ground_polygon.color = Color.WHITE
		ground_polygon.texture = TEX_ROAD_CRUST
		ground_polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ground_polygon.texture_scale = Vector2.ONE
		ground_polygon.z_index = 0
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var crust_h: float = float(TEX_ROAD_CRUST.get_height())
		for r in range(2):
			var row: PackedVector2Array = top if r == 0 else bot
			var v_uv: float = 0.0 if r == 0 else crust_h
			for i in range(n):
				var v := row[i]
				pts.append(v)
				uvs.append(Vector2((origin_x + v.x) * 0.85, v_uv))
				var k := _road_variation(wxs[i])
				var base := ROAD_TOP_TINT if r == 0 else ROAD_BOT_TINT
				cols.append(Color(base.r - k * 0.04, base.g - k * 0.04, base.b - k * 0.05, 1.0))
		ground_polygon.polygon = pts
		ground_polygon.polygons = _strip_tris(2, n)
		ground_polygon.uv = uvs
		ground_polygon.vertex_colors = cols
		ground_polygon.visible = true

	# 7. Road cracks, moss along curb lip & curb stone joints
	_scatter_road_decals(surface_detail, seg, surface, rng)
	_build_curb_seams(edge, surface, bot, rng)

	# 8. Cartoon outlines on the road deck (driving contour + curb highlight + curb underside)
	var outline_line := Line2D.new()
	outline_line.name = "RoadTopOutline"
	edge.add_child(outline_line)
	outline_line.visible = true
	outline_line.points = surface
	outline_line.width = 3.2
	outline_line.default_color = OUTLINE_COLOR
	outline_line.joint_mode = Line2D.LINE_JOINT_ROUND
	outline_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	outline_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	outline_line.antialiased = true

	var lip_line := Line2D.new()
	lip_line.name = "RoadCurbHighlight"
	edge.add_child(lip_line)
	var lip := PackedVector2Array()
	lip.resize(n)
	for i in range(n):
		lip[i] = surface[i] + Vector2(0.0, 3.0)
	lip_line.visible = true
	lip_line.points = lip
	lip_line.width = 2.0
	lip_line.default_color = LIP_HIGHLIGHT
	lip_line.joint_mode = Line2D.LINE_JOINT_ROUND
	lip_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	lip_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	lip_line.antialiased = true

	var curb_bottom_line := Line2D.new()
	curb_bottom_line.name = "RoadCurbBottomOutline"
	edge.add_child(curb_bottom_line)
	curb_bottom_line.visible = true
	curb_bottom_line.points = bot
	curb_bottom_line.width = 2.8
	curb_bottom_line.default_color = CURB_BOT_OUTLINE
	curb_bottom_line.joint_mode = Line2D.LINE_JOINT_ROUND
	curb_bottom_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	curb_bottom_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	curb_bottom_line.antialiased = true

static func _build_curb_seams(edge: Node2D, surface: PackedVector2Array, bot: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var n := surface.size()
	if n < 6:
		return
	var i := rng.randi_range(2, 5)
	while i < n - 2:
		var seam := Line2D.new()
		seam.width = rng.randf_range(1.6, 2.3)
		seam.default_color = OUTLINE_COLOR
		seam.begin_cap_mode = Line2D.LINE_CAP_ROUND
		seam.end_cap_mode = Line2D.LINE_CAP_ROUND
		seam.antialiased = true
		var p_top := surface[i] + Vector2(0.0, 2.0)
		var p_bot := bot[i] + Vector2(rng.randf_range(-6.0, 6.0), -1.0)
		seam.points = PackedVector2Array([p_top, (p_top + p_bot) * 0.5 + Vector2(rng.randf_range(-2.0, 2.0), 0.0), p_bot])
		edge.add_child(seam)
		i += rng.randi_range(5, 10)

# ---------------------------------------------------------------------------------------
# Surface props (called from TerrainSegment._build_decorations for Survival theme)
# Strictly visual Sprite2D nodes behind the vehicle (z_index < 0), zero colliders.
# ---------------------------------------------------------------------------------------
static func build_props(seg: Node2D, decorations_root: Node2D, surface: PackedVector2Array,
		segment_length: float, rng: RandomNumberGenerator) -> void:
	if decorations_root == null or surface.size() < 4 or segment_length < 260.0:
		return
	var surface_detail: Node2D = seg.get_node_or_null(NODE_SURFACE)

	# Roadside chain-link fence panels, broken walls, utility poles & background trees along gentle stretches
	var fence_count := maxi(1, int(segment_length / 420.0))
	for f in range(fence_count):
		var fx := (float(f) + rng.randf_range(0.18, 0.78)) / float(fence_count) * segment_length
		var info: Dictionary = seg.get_surface_point_and_normal_at(fx)
		var ang := _slope_angle(info["normal"])
		if absf(ang) < deg_to_rad(18.0):
			var roll_f := rng.randf()
			if roll_f < 0.56:
				var tex: Texture2D = TEX_FENCES[rng.randi() % TEX_FENCES.size()]
				var sc := rng.randf_range(78.0, 96.0) / float(tex.get_height())
				var spr := _prop(decorations_root, tex, info["point"], sc, ang * 0.5, -4, 0.08, rng)
				spr.modulate = Color(0.94, 0.92, 0.90, 0.96)
			elif roll_f < 0.76:
				var w_tex: Texture2D = TEX_WALLS[rng.randi() % TEX_WALLS.size()]
				var w_sc := rng.randf_range(64.0, 86.0) / float(w_tex.get_height())
				var w_spr := _prop(decorations_root, w_tex, info["point"], w_sc, ang * 0.35, -5, 0.10, rng)
				w_spr.modulate = Color(0.90, 0.88, 0.86, 0.96)
			elif roll_f < 0.90:
				var p_spr := _prop(decorations_root, TEX_FENCE_POST, info["point"], rng.randf_range(78.0, 92.0) / float(TEX_FENCE_POST.get_height()), ang * 0.35, -4, 0.08, rng)
				p_spr.modulate = Color(0.92, 0.90, 0.88, 0.96)
			else:
				var pole_tex: Texture2D = TEX_POLES[rng.randi() % TEX_POLES.size()]
				var pole_sc := rng.randf_range(170.0, 210.0) / float(pole_tex.get_height())
				var pole_spr := _prop(decorations_root, pole_tex, info["point"], pole_sc, ang * 0.2, -6, 0.06, rng)
				pole_spr.modulate = Color(0.88, 0.88, 0.90, 0.95)

	# Rare background rusty car wreck behind the fence (~1 in 4 segments, away from spawn)
	if seg.position.x > 600.0 and rng.randf() < 0.28:
		var wx := rng.randf_range(0.28, 0.72) * segment_length
		var info: Dictionary = seg.get_surface_point_and_normal_at(wx)
		var ang := _slope_angle(info["normal"])
		if absf(ang) < deg_to_rad(9.0):
			var sc_w := rng.randf_range(46.0, 56.0) / float(TEX_BG_WRECK.get_height())
			var spr := _prop(decorations_root, TEX_BG_WRECK, info["point"], sc_w, ang * 0.35, -5, 0.14, rng)
			spr.modulate = Color(0.76, 0.78, 0.82, 0.90)

	# Roadside grass tufts, weeds, bushes, small trees & rubble
	var slot_count := maxi(6, int(segment_length / 115.0))
	for s in range(slot_count):
		var frac := (float(s) + rng.randf_range(0.20, 0.80)) / float(slot_count)
		var lx := frac * segment_length
		var world_x := seg.position.x + lx
		var near_spawn := absf(world_x) < 130.0
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var pt: Vector2 = info["point"]
		var ang := _slope_angle(info["normal"])
		var slope_deg := absf(rad_to_deg(ang))
		var roll := rng.randf()
		var spr: Sprite2D = null

		if roll < 0.30 or near_spawn:
			# Grass tuft along road edge
			var tex: Texture2D = TEX_GRASS[rng.randi() % TEX_GRASS.size()]
			var sc := rng.randf_range(20.0, 30.0) / float(tex.get_height())
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.45, -1, 0.18, rng)
			spr.modulate = Color(0.95, 0.98, 0.90, 0.98)
		elif roll < 0.48:
			# Small weed clump
			var tex: Texture2D = TEX_WEEDS[rng.randi() % TEX_WEEDS.size()]
			var sc := rng.randf_range(18.0, 26.0) / float(tex.get_height())
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.45, -1, 0.16, rng)
			spr.modulate = Color(0.92, 0.95, 0.88, 0.96)
		elif roll < 0.64 and slope_deg < 24.0:
			# Bush behind road shoulder
			var tex: Texture2D = TEX_BUSHES[rng.randi() % TEX_BUSHES.size()]
			var sc := rng.randf_range(44.0, 68.0) / float(tex.get_height())
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.25, -3, 0.12, rng)
			spr.modulate = Color(0.94, 0.96, 0.90, 0.98)
		elif roll < 0.74 and slope_deg < 18.0:
			# Wild urban tree in shoulder background
			var tex: Texture2D = TEX_TREES[rng.randi() % TEX_TREES.size()]
			var sc := rng.randf_range(115.0, 155.0) / float(tex.get_height())
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.15, -5, 0.08, rng)
			spr.modulate = Color(0.90, 0.92, 0.88, 0.95)
		elif roll < 0.88:
			# Small roadside stone
			var tex: Texture2D = TEX_SMALL_ROCKS[rng.randi() % TEX_SMALL_ROCKS.size()]
			var sc := rng.randf_range(14.0, 22.0) / float(tex.get_height())
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.7, -1, 0.34, rng)
			spr.modulate = Color(0.94, 0.92, 0.90, 1.0)
		else:
			# Broken brick / concrete rubble along shoulder
			var tex: Texture2D = TEX_RUBBLE[rng.randi() % TEX_RUBBLE.size()]
			var sc := rng.randf_range(18.0, 28.0) / float(tex.get_height())
			spr = _prop(decorations_root, tex, pt, sc, ang * 0.65, -2, 0.34, rng)
			spr.modulate = Color(0.95, 0.92, 0.88, 1.0)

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

static func _build_back_ground_mound(back_mound: Node2D, seg: Node2D, surface: PackedVector2Array,
		wxs: PackedFloat32Array, origin_x: float, origin_y: float, rng: RandomNumberGenerator) -> void:
	var n := surface.size()
	var top_row := PackedVector2Array()
	var bot_row := PackedVector2Array()
	top_row.resize(n)
	bot_row.resize(n)
	for i in range(n):
		top_row[i] = Vector2(surface[i].x, surface[i].y - back_mound_height(wxs[i]))
		bot_row[i] = Vector2(surface[i].x, surface[i].y + 24.0)

	var mound_poly := _new_poly(back_mound, "BackGroundEarthPoly")
	_fill_strip(
		mound_poly,
		[top_row, bot_row],
		[Color(0.56, 0.54, 0.40, 1.0), Color(0.42, 0.37, 0.28, 1.0)],
		origin_x,
		origin_y,
		TEX_WALL_SOIL,
		0.75
	)

	var length: float = surface[n - 1].x - surface[0].x
	if length < 120.0:
		return
	var count := maxi(6, int(length / 78.0))
	for i in range(count):
		var lx := surface[0].x + (float(i) + rng.randf_range(0.15, 0.85)) / float(count) * length
		var wx := origin_x + lx
		var sy: float = seg.get_surface_y_at(lx)
		var ridge_y: float = sy - back_mound_height(wx)
		var roll := rng.randf()
		var spr := Sprite2D.new()
		var tex: Texture2D
		var target_h: float
		if roll < 0.40:
			tex = TEX_BUSHES[rng.randi() % TEX_BUSHES.size()]
			target_h = rng.randf_range(44.0, 74.0)
			spr.modulate = Color(0.84, 0.88, 0.78, 0.98)
		elif roll < 0.70:
			tex = TEX_GRASS[rng.randi() % TEX_GRASS.size()]
			target_h = rng.randf_range(34.0, 56.0)
			spr.modulate = Color(0.86, 0.90, 0.80, 0.98)
		elif roll < 0.86:
			tex = TEX_MOSS[rng.randi() % TEX_MOSS.size()]
			target_h = rng.randf_range(28.0, 44.0)
			spr.modulate = Color(0.82, 0.86, 0.76, 0.96)
		else:
			tex = TEX_RUBBLE[rng.randi() % TEX_RUBBLE.size()]
			target_h = rng.randf_range(26.0, 44.0)
			spr.modulate = Color(0.84, 0.82, 0.78, 0.98)
		spr.texture = tex
		var sc := target_h / float(tex.get_height())
		spr.scale = Vector2(sc, sc)
		spr.flip_h = rng.randf() < 0.5
		spr.position = Vector2(lx, ridge_y + rng.randf_range(-4.0, 14.0))
		spr.z_index = 1
		back_mound.add_child(spr)

static func hide_for(seg: Node) -> void:
	for nm in [NODE_LAYERS, NODE_SURFACE, NODE_EDGE, NODE_BACKGROUND_MOUND]:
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
		depth_fn: Callable, tex: Texture2D, tint: Color, origin_x: float, max_y: float, u_offset: float, fade_bottom: bool = true) -> void:
	var poly := _new_poly(parent, node_name)
	var n := surface.size()
	var tex_h := float(tex.get_height())
	const ABOVE := 26.0
	const BELOW := 34.0
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var v_rows: Array[float] = [0.0, 48.0, tex_h]
	var y_offs: Array[float] = [-ABOVE, 48.0 - ABOVE, BELOW]
	var alphas: Array[float] = [1.0, 1.0, 0.0]
	if not fade_bottom:
		alphas = [0.0, 1.0, 1.0]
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

static func _scatter_wall_details(layers: Node2D, seg: Node2D, surface: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var length: float = surface[surface.size() - 1].x - surface[0].x

	# Exposed broken-plaster red-brick patches on upper concrete wall
	var patch_count := maxi(1, int(length / 360.0))
	for _p in range(patch_count):
		var lx := surface[0].x + rng.randf_range(0.08, 0.92) * length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var pt: Vector2 = info["point"]
		var wx: float = seg.position.x + lx
		var tex: Texture2D = TEX_BRICK_PATCHES[rng.randi() % TEX_BRICK_PATCHES.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		var sc := rng.randf_range(0.28, 0.40)
		spr.scale = Vector2(sc, sc)
		spr.flip_h = rng.randf() < 0.5
		spr.rotation = _slope_angle(info["normal"]) * 0.45 + rng.randf_range(-0.12, 0.12)
		spr.position = Vector2(lx, pt.y + rng.randf_range(crust_depth(wx) + 36.0, brick_depth(wx) + 20.0))
		spr.modulate = Color(0.95, 0.92, 0.88, 0.94)
		layers.add_child(spr)

	# Vertical/diagonal cracks across the retaining wall
	var crack_count := maxi(2, int(length / 220.0))
	for _c in range(crack_count):
		var lx := surface[0].x + rng.randf_range(0.05, 0.95) * length
		var sy: float = seg.get_surface_y_at(lx)
		var wx: float = seg.position.x + lx
		var tex: Texture2D = TEX_WALL_CRACKS[rng.randi() % TEX_WALL_CRACKS.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		var sc := rng.randf_range(0.32, 0.52)
		spr.scale = Vector2(sc, sc)
		spr.flip_h = rng.randf() < 0.5
		spr.position = Vector2(lx, sy + rng.randf_range(crust_depth(wx) + 40.0, brick_depth(wx) + 60.0))
		spr.modulate = Color(1.0, 0.96, 0.92, rng.randf_range(0.55, 0.80))
		layers.add_child(spr)

	# Hanging ivy vines & moss patches hugging the underside of the road curb
	var vine_count := maxi(2, int(length / 210.0))
	for _v in range(vine_count):
		var lx := surface[0].x + rng.randf_range(0.04, 0.96) * length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var pt: Vector2 = info["point"]
		var wx: float = seg.position.x + lx
		var tex: Texture2D = TEX_HANGING_IVY[rng.randi() % TEX_HANGING_IVY.size()] if rng.randf() < 0.65 else TEX_WALL_IVY[rng.randi() % TEX_WALL_IVY.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		var target_h := rng.randf_range(58.0, 108.0)
		var sc := target_h / float(tex.get_height())
		spr.scale = Vector2(sc, sc)
		spr.flip_h = rng.randf() < 0.5
		spr.centered = true
		spr.offset = Vector2(0.0, float(tex.get_height()) * 0.42)
		spr.position = Vector2(lx, pt.y + crust_depth(wx) - 4.0)
		spr.modulate = Color(0.92, 0.96, 0.88, 0.96)
		layers.add_child(spr)

	# Moss patches along retaining wall masonry
	var moss_count := maxi(2, int(length / 260.0))
	for _m in range(moss_count):
		var lx := surface[0].x + rng.randf_range(0.05, 0.95) * length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var pt: Vector2 = info["point"]
		var wx: float = seg.position.x + lx
		var tex: Texture2D = TEX_MOSS[rng.randi() % TEX_MOSS.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		var sc := rng.randf_range(0.35, 0.58)
		spr.scale = Vector2(sc, sc)
		spr.flip_h = rng.randf() < 0.5
		spr.rotation = _slope_angle(info["normal"]) * 0.6
		spr.position = Vector2(lx, pt.y + rng.randf_range(crust_depth(wx) + 10.0, concrete_depth(wx) + 60.0))
		spr.modulate = Color(0.88, 0.94, 0.84, 0.88)
		layers.add_child(spr)

	# Retaining-wall lower embankment bushes & rubble rocks along brick-soil base
	var emb_count := maxi(2, int(length / 290.0))
	for _e in range(emb_count):
		var lx := surface[0].x + rng.randf_range(0.06, 0.94) * length
		var sy: float = seg.get_surface_y_at(lx)
		var wx: float = seg.position.x + lx
		var base_y := sy + brick_depth(wx) + rng.randf_range(-10.0, 38.0)
		var spr := Sprite2D.new()
		if rng.randf() < 0.55:
			var tex: Texture2D = TEX_BUSHES[rng.randi() % TEX_BUSHES.size()]
			var sc := rng.randf_range(44.0, 74.0) / float(tex.get_height())
			spr.texture = tex
			spr.scale = Vector2(sc, sc)
			spr.modulate = Color(0.88, 0.92, 0.84, 0.95)
		else:
			var tex: Texture2D = TEX_RUBBLE[rng.randi() % TEX_RUBBLE.size()]
			var sc := rng.randf_range(34.0, 56.0) / float(tex.get_height())
			spr.texture = tex
			spr.scale = Vector2(sc, sc)
			spr.modulate = Color(0.86, 0.82, 0.78, 0.96)
		spr.flip_h = rng.randf() < 0.5
		spr.position = Vector2(lx, base_y)
		layers.add_child(spr)

static func _scatter_road_decals(parent: Node2D, seg: Node2D, surface: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var length: float = surface[surface.size() - 1].x - surface[0].x
	var crack_count := maxi(1, int(length / 210.0))
	for _k in range(crack_count):
		var lx := surface[0].x + rng.randf_range(0.05, 0.95) * length
		var info: Dictionary = seg.get_surface_point_and_normal_at(lx)
		var pt: Vector2 = info["point"]
		var tex: Texture2D = TEX_ROAD_CRACKS[rng.randi() % TEX_ROAD_CRACKS.size()]
		var spr := Sprite2D.new()
		spr.texture = tex
		var target_w := rng.randf_range(40.0, 68.0)
		var sc := target_w / float(tex.get_width())
		spr.scale = Vector2(sc, sc * rng.randf_range(0.35, 0.55))
		spr.position = pt + Vector2(0.0, rng.randf_range(12.0, 22.0))
		spr.rotation = _slope_angle(info["normal"]) + rng.randf_range(-0.12, 0.12)
		spr.flip_h = rng.randf() < 0.5
		spr.modulate = Color(0.22, 0.18, 0.16, rng.randf_range(0.45, 0.68))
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
	spr.rotation = clampf(rot, -0.55, 0.55)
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
	sh.scale = Vector2(sc, sc * 0.45)
	sh.position = pt + Vector2(0.0, 3.0)
	sh.rotation = ang
	sh.modulate = Color(0.14, 0.11, 0.09, 0.34)
	parent.add_child(sh)

static func _slope_angle(normal: Vector2) -> float:
	return atan2(normal.x, -normal.y)

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [TEX_ROAD_CRUST, TEX_WALL_CONCRETE, TEX_WALL_BRICK, TEX_WALL_MIXED, TEX_WALL_SOIL,
		TEX_EDGE_CONC_BRICK, TEX_EDGE_BRICK_SOIL, TEX_BRICK_PATCHES, TEX_ROAD_CRACKS, TEX_WALL_CRACKS,
		TEX_SHADOWS, TEX_FENCES, TEX_FENCE_POST, TEX_WALLS, TEX_POLES, TEX_BARRIERS, TEX_TREES, TEX_BUSHES,
		TEX_GRASS, TEX_WEEDS, TEX_MOSS, TEX_WALL_IVY, TEX_HANGING_IVY, TEX_SMALL_ROCKS, TEX_RUBBLE,
		TEX_BG_WRECK]
