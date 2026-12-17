@tool
class_name TerrainSegment
extends StaticBody2D

## TerrainSegment: Reusable terrain slice with synchronized visual and collision geometry.
## Provides multiple terrain shapes (flat, gentle hills, steep climb, valley dip, jump ramp)
## with smooth continuous transitions between consecutive segments.

enum SegmentType {
	FLAT,
	GENTLE_HILLS,
	STEEP_CLIMB,
	VALLEY_DIP,
	JUMP_RAMP,
	ROLLING_WAVES,
	PLATEAU_DROP,
	BUMPY_WASHBOARD,
	DOUBLE_CREST,
	CUSTOM,
	RAMP_NORMAL_TO_HEAVEN,
	RAMP_HEAVEN_TO_NORMAL,
	RAMP_NORMAL_TO_HELL,
	RAMP_HELL_TO_NORMAL,
	LANDSLIDE_COLLAPSE
}

enum TerrainTheme {
	COUNTRYSIDE,
	DESTROYED_CITY
}

@export var theme: TerrainTheme = TerrainTheme.COUNTRYSIDE:
	set(val):
		theme = val
		if Engine.is_editor_hint():
			rebuild_segment()

@export var segment_type: SegmentType = SegmentType.GENTLE_HILLS:
	set(val):
		segment_type = val
		if Engine.is_editor_hint():
			rebuild_segment()

@export var segment_length: float = 1200.0:
	set(val):
		segment_length = maxf(200.0, val)
		if Engine.is_editor_hint():
			rebuild_segment()

@export var start_height: float = 0.0:
	set(val):
		start_height = val
		if Engine.is_editor_hint():
			rebuild_segment()

@export var end_height: float = 0.0:
	set(val):
		end_height = val
		if Engine.is_editor_hint():
			rebuild_segment()

@export var start_slope: float = 0.0:
	set(val):
		start_slope = val
		if Engine.is_editor_hint():
			rebuild_segment()

@export var end_slope: float = 0.0:
	set(val):
		end_slope = val
		if Engine.is_editor_hint():
			rebuild_segment()

@export var amplitude: float = 80.0:
	set(val):
		amplitude = val
		if Engine.is_editor_hint():
			rebuild_segment()

@export var ground_depth: float = 900.0:
	set(val):
		ground_depth = maxf(400.0, val)
		if Engine.is_editor_hint():
			rebuild_segment()

@export var samples_count: int = 36:
	set(val):
		samples_count = clampi(val, 8, 120)
		if Engine.is_editor_hint():
			rebuild_segment()

@export_group("Visual Styling")
@export var terrain_profile: Resource = null:
	set(val):
		terrain_profile = val
		if val != null and "surface_friction" in val:
			surface_friction = val.get("surface_friction")
			_update_physics_material()
		if Engine.is_editor_hint():
			rebuild_segment()
@export var ground_color: Color = Color(0.28, 0.19, 0.13, 1.0)
@export var subsoil_color: Color = Color(0.18, 0.12, 0.08, 1.0)
@export var grass_color: Color = Color(0.30, 0.68, 0.22, 1.0)
@export var grass_highlight_color: Color = Color(0.46, 0.82, 0.30, 1.0)
@export var grass_thickness: float = 8.0
@export var add_decorations: bool = true
@export var is_foreboding_runway: bool = false

@export_group("Physics")
@export var surface_friction: float = 1.0:
	set(val):
		surface_friction = val
		_update_physics_material()

@export_group("Biome Identity")
@export var biome_type: int = 0: # WorldCycleSchedule.BiomeType.NORMAL_LAND
	set(val):
		biome_type = val
		_update_biome_group()
@export var start_world_x: float = 0.0
@export var end_world_x: float = 0.0
@export var start_distance_m: float = 0.0
@export var end_distance_m: float = 0.0
@export var decoration_profile: Resource = null
## World X of a Hell->Normal ReturnPortal boundary when this segment lies inside the
## visual seam-crossfade band (negative = no seam blending). Never affects collision.
@export var hell_exit_seam_x: float = -1.0

func _update_biome_group() -> void:
	remove_from_group("biome_normal_segment")
	remove_from_group("biome_heaven_segment")
	remove_from_group("biome_hell_segment")
	match biome_type:
		1: # HEAVEN
			add_to_group("biome_heaven_segment")
		2: # HELL
			add_to_group("biome_hell_segment")
		_: # NORMAL_LAND
			add_to_group("biome_normal_segment")
	if segment_type == SegmentType.RAMP_NORMAL_TO_HEAVEN:
		add_to_group("heaven_launch_ramp")
	else:
		remove_from_group("heaven_launch_ramp")
	if segment_type == SegmentType.LANDSLIDE_COLLAPSE:
		add_to_group("hell_landslide_collapse")
	else:
		remove_from_group("hell_landslide_collapse")

func set_decorations_visible(val: bool) -> void:
	if decorations_root and is_instance_valid(decorations_root):
		decorations_root.visible = val

@export_group("Platform Mode")
@export var is_floating_platform: bool = false:
	set(val):
		is_floating_platform = val
		if Engine.is_editor_hint():
			rebuild_segment()

@export var platform_thickness: float = 120.0:
	set(val):
		platform_thickness = maxf(20.0, val)
		if Engine.is_editor_hint():
			rebuild_segment()

var custom_surface_points: PackedVector2Array = PackedVector2Array()
var generated_surface_points: PackedVector2Array = PackedVector2Array()

## Runtime depth of the visible top crust; collision remains full-depth.
var visual_surface_band_depth: float = 0.0

@onready var collision_polygon: CollisionPolygon2D = $CollisionPolygon2D
@onready var ground_polygon: Polygon2D = $GroundPolygon
@onready var subsoil_polygon: Polygon2D = get_node_or_null("SubsoilPolygon")
@onready var grass_line: Line2D = $GrassLine
@onready var grass_highlight_line: Line2D = get_node_or_null("GrassHighlightLine")
@onready var decorations_root: Node2D = get_node_or_null("DecorationsRoot")
@onready var bridge_facade_root: Node2D = get_node_or_null("BridgeFacade")
var _seam_blend_ground: Polygon2D = null
var _seam_blend_subsoil: Polygon2D = null
var _hell_lava_seep_root: Node2D = null

func _get_or_create_seam_overlay(node_name: String, after_node: Node) -> Polygon2D:
	var poly := get_node_or_null(node_name) as Polygon2D
	if not poly:
		poly = Polygon2D.new()
		poly.name = node_name
		add_child(poly)
		if after_node and after_node.get_parent() == self:
			move_child(poly, after_node.get_index() + 1)
	poly.texture_scale = Vector2(1.0, 1.0)
	poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return poly

func _build_strip_quad_tris(n_rows: int, n_cols: int) -> Array:
	var tris: Array = []
	for r in range(n_rows - 1):
		var row_a := r * n_cols
		var row_b := (r + 1) * n_cols
		for i in range(n_cols - 1):
			var v00 := row_a + i
			var v01 := row_a + i + 1
			var v10 := row_b + i
			var v11 := row_b + i + 1
			tris.append(PackedInt32Array([v00, v01, v11]))
			tris.append(PackedInt32Array([v00, v11, v10]))
	return tris

func _sample_normal_subsoil_color(depth_px: float, wx: float, row_idx: int) -> Color:
	var n_r := NORMAL_SUBSOIL_ROW_DEPTHS.size()
	var col := NORMAL_SUBSOIL_COLORS[n_r - 1]
	for i in range(n_r - 1):
		var d0: float = NORMAL_SUBSOIL_ROW_DEPTHS[i]
		var d1: float = NORMAL_SUBSOIL_ROW_DEPTHS[i + 1]
		if depth_px <= d1:
			var t := clampf((depth_px - d0) / maxf(1.0, d1 - d0), 0.0, 1.0)
			col = NORMAL_SUBSOIL_COLORS[i].lerp(NORMAL_SUBSOIL_COLORS[i + 1], t)
			break
	var var_amp: float = NORMAL_SUBSOIL_STRATA_VAR[mini(row_idx, n_r - 1)]
	var strata_mod := 1.0 + (sin(wx * 0.0085 + float(row_idx) * 1.3) * 0.6 + cos(wx * 0.021 + float(row_idx) * 0.7) * 0.4) * var_amp
	return Color(clampf(col.r * strata_mod, 0.0, 1.2), clampf(col.g * strata_mod, 0.0, 1.2), clampf(col.b * strata_mod, 0.0, 1.2), 1.0)

func _get_or_create_bridge_facade() -> Node2D:
	if not bridge_facade_root or not is_instance_valid(bridge_facade_root):
		bridge_facade_root = get_node_or_null("BridgeFacade")
		if not bridge_facade_root:
			bridge_facade_root = Node2D.new()
			bridge_facade_root.name = "BridgeFacade"
			add_child(bridge_facade_root)
			if ground_polygon:
				move_child(bridge_facade_root, ground_polygon.get_index())
	return bridge_facade_root

func _get_or_create_hell_lava_seep_overlay() -> Node2D:
	if not _hell_lava_seep_root or not is_instance_valid(_hell_lava_seep_root):
		_hell_lava_seep_root = get_node_or_null("HellLavaSeepOverlay") as Node2D
		if not _hell_lava_seep_root:
			_hell_lava_seep_root = Node2D.new()
			_hell_lava_seep_root.name = "HellLavaSeepOverlay"
			add_child(_hell_lava_seep_root)
			if bridge_facade_root and bridge_facade_root.get_parent() == self:
				move_child(_hell_lava_seep_root, bridge_facade_root.get_index())
			elif ground_polygon and ground_polygon.get_parent() == self:
				move_child(_hell_lava_seep_root, ground_polygon.get_index())
	return _hell_lava_seep_root

func _ready() -> void:
	collision_layer = 1
	collision_mask = 2
	_update_physics_material()
	rebuild_segment()

func _update_physics_material() -> void:
	if physics_material_override:
		physics_material_override.friction = surface_friction
		physics_material_override.rough = true
	else:
		var phys_mat := PhysicsMaterial.new()
		phys_mat.friction = surface_friction
		phys_mat.rough = true
		physics_material_override = phys_mat

## Returns the starting surface point of this segment in local coordinates
func get_entry_point() -> Vector2:
	if generated_surface_points.is_empty():
		return Vector2(0.0, start_height)
	return generated_surface_points[0]

## Returns the exit surface point of this segment in local coordinates
func get_exit_point() -> Vector2:
	if generated_surface_points.is_empty():
		return Vector2(segment_length, end_height)
	return generated_surface_points[generated_surface_points.size() - 1]

## Returns the tangent slope (dy/dx) at the exit of this segment for seamless C1 joins
func get_exit_slope() -> float:
	if generated_surface_points.size() < 2:
		return end_slope
	var n := generated_surface_points.size()
	var p_last := generated_surface_points[n - 1]
	var p_prev := generated_surface_points[n - 2]
	var dx := p_last.x - p_prev.x
	if is_zero_approx(dx):
		return end_slope
	return (p_last.y - p_prev.y) / dx

## Returns the interpolated surface Y at local x coordinate (top ground contour)
func get_surface_y_at(local_x: float) -> float:
	if generated_surface_points.is_empty():
		return 0.0
	var first_pt := generated_surface_points[0]
	var last_pt := generated_surface_points[generated_surface_points.size() - 1]
	if local_x <= first_pt.x:
		return first_pt.y
	if local_x >= last_pt.x:
		return last_pt.y

	var idx := 0
	for i in range(generated_surface_points.size() - 1):
		if generated_surface_points[i + 1].x >= local_x:
			idx = i
			break

	var p1 := generated_surface_points[idx]
	var p2 := generated_surface_points[mini(idx + 1, generated_surface_points.size() - 1)]
	var span_x := p2.x - p1.x
	if is_zero_approx(span_x):
		return p1.y
	var alpha := (local_x - p1.x) / span_x
	return lerpf(p1.y, p2.y, alpha)

## Returns the interpolated surface position and upward-pointing surface normal at local x
func get_surface_point_and_normal_at(local_x: float) -> Dictionary:
	if generated_surface_points.is_empty():
		return {"point": Vector2(local_x, 0.0), "normal": Vector2.UP}

	var first_pt := generated_surface_points[0]
	var last_pt := generated_surface_points[generated_surface_points.size() - 1]
	var clamped_x := clampf(local_x, first_pt.x, last_pt.x)
	var idx := 0
	for i in range(generated_surface_points.size() - 1):
		if generated_surface_points[i + 1].x >= clamped_x:
			idx = i
			break

	var p1 := generated_surface_points[idx]
	var p2 := generated_surface_points[mini(idx + 1, generated_surface_points.size() - 1)]
	var span_x := p2.x - p1.x
	var alpha := 0.0 if is_zero_approx(span_x) else (clamped_x - p1.x) / span_x
	var pt := Vector2(clamped_x, lerpf(p1.y, p2.y, alpha))
	var dir := (p2 - p1).normalized() if p1.distance_squared_to(p2) > 0.0001 else Vector2.RIGHT
	var normal := Vector2(-dir.y, dir.x)
	if normal.y > 0.0:
		normal = -normal # Ensure pointing up into the air
	return {"point": pt, "normal": normal}

## Rebuilds the surface geometry and synchronizes collision + visual polygons
func rebuild_segment() -> void:
	if terrain_profile != null and "surface_friction" in terrain_profile:
		surface_friction = terrain_profile.get("surface_friction")
	_ensure_child_nodes()
	_update_biome_group()
	_update_physics_material()
	_generate_surface_points()
	_apply_geometry()

func set_custom_points(points: PackedVector2Array) -> void:
	segment_type = SegmentType.CUSTOM
	custom_surface_points = points.duplicate()
	rebuild_segment()

func _ensure_child_nodes() -> void:
	if not collision_polygon:
		collision_polygon = get_node_or_null("CollisionPolygon2D")
		if not collision_polygon:
			collision_polygon = CollisionPolygon2D.new()
			collision_polygon.name = "CollisionPolygon2D"
			add_child(collision_polygon)

	if not ground_polygon:
		ground_polygon = get_node_or_null("GroundPolygon")
		if not ground_polygon:
			ground_polygon = Polygon2D.new()
			ground_polygon.name = "GroundPolygon"
			add_child(ground_polygon)

	if not subsoil_polygon:
		subsoil_polygon = get_node_or_null("SubsoilPolygon")
		if not subsoil_polygon:
			subsoil_polygon = Polygon2D.new()
			subsoil_polygon.name = "SubsoilPolygon"
			add_child(subsoil_polygon)
			move_child(subsoil_polygon, 0) # Base under ground

	if not grass_line:
		grass_line = get_node_or_null("GrassLine")
		if not grass_line:
			grass_line = Line2D.new()
			grass_line.name = "GrassLine"
			grass_line.visible = false
			add_child(grass_line)
		else:
			grass_line.visible = false

	if not grass_highlight_line:
		grass_highlight_line = get_node_or_null("GrassHighlightLine")
		if not grass_highlight_line:
			grass_highlight_line = Line2D.new()
			grass_highlight_line.name = "GrassHighlightLine"
			grass_highlight_line.visible = false
			add_child(grass_highlight_line)
		else:
			grass_highlight_line.visible = false

	if not decorations_root:
		decorations_root = get_node_or_null("DecorationsRoot")
		if not decorations_root:
			decorations_root = Node2D.new()
			decorations_root.name = "DecorationsRoot"
			add_child(decorations_root)

func _generate_surface_points() -> void:
	generated_surface_points.clear()

	if segment_type == SegmentType.CUSTOM and not custom_surface_points.is_empty():
		generated_surface_points = custom_surface_points.duplicate()
		return

	var pts := PackedVector2Array()

	for i in range(samples_count + 1):
		var t := float(i) / float(samples_count) # 0.0 to 1.0
		var x := t * segment_length
		var y := 0.0

		# Hermite cubic spline baseline matching start_height, start_slope, end_height, end_slope
		var h00 := 2.0 * t * t * t - 3.0 * t * t + 1.0
		var h10 := t * t * t - 2.0 * t * t + t
		var h01 := -2.0 * t * t * t + 3.0 * t * t
		var h11 := t * t * t - t * t
		var base_y := h00 * start_height + h10 * segment_length * start_slope + h01 * end_height + h11 * segment_length * end_slope

		# Hann-squared window guarantees zero first-derivative at t=0 and t=1, preserving exact C1 slope joins
		var window_hann := sin(t * PI)
		var window_hann_sq := window_hann * window_hann

		match segment_type:
			SegmentType.FLAT:
				y = base_y

			SegmentType.GENTLE_HILLS:
				# Smooth sine wave hill with Hann-squared window
				var wave := sin(t * TAU) * window_hann_sq * amplitude
				y = base_y - wave

			SegmentType.STEEP_CLIMB:
				# Steeper climb with subtle natural terrain ripple
				var ripple := sin(t * TAU * 1.5) * window_hann_sq * (amplitude * 0.25)
				y = base_y - ripple

			SegmentType.VALLEY_DIP:
				# Smooth rounded dip in the middle
				var dip := window_hann_sq * amplitude
				y = base_y + dip

			SegmentType.JUMP_RAMP:
				# Smooth launch crest with continuous slope
				var crest := sin(t * PI) * window_hann_sq * (amplitude * 1.1)
				y = base_y - crest

			SegmentType.ROLLING_WAVES:
				# Multiple rolling hills with seamless boundary tangency
				var wave1 := sin(t * TAU * 1.5) * 0.65
				var wave2 := sin(t * TAU * 3.0) * 0.35
				var wave_val := (wave1 + wave2) * window_hann_sq * amplitude
				y = base_y - wave_val

			SegmentType.PLATEAU_DROP:
				# Natural rounded mesa / rolling ridge (never a rectangular box or sharp cliff)
				var ridge := sin(t * PI) * window_hann_sq * (amplitude * 0.8)
				y = base_y - ridge

			SegmentType.BUMPY_WASHBOARD:
				# Small rhythmic ripples to exercise suspension
				var bumps := sin(t * TAU * 4.0) * window_hann_sq * (amplitude * 0.22)
				y = base_y - bumps

			SegmentType.DOUBLE_CREST:
				# Two rounded peaks with smooth saddle dip in between
				var crests := sin(t * TAU * 2.0) * window_hann_sq * (amplitude * 0.6)
				y = base_y - crests

			SegmentType.RAMP_NORMAL_TO_HEAVEN:
				if end_slope < -0.1 and amplitude <= 0.01:
					# Dedicated Endless Mode launch ramp: Hermite cubic curve rising smoothly to a steep launch lip
					y = base_y
				else:
					# Legacy sequential/unit-test ascending curve with parabolic crest
					var launch_shape := (sin(t * PI * 0.5) * 0.75 + sin(t * PI) * 0.25) * window_hann_sq * (amplitude * 1.25)
					y = base_y - launch_shape

			SegmentType.RAMP_HEAVEN_TO_NORMAL:
				# Smooth return descent slide banking gently to base
				var slide_shape := (sin(t * PI) * 0.7 + sin(t * TAU) * 0.2) * window_hann_sq * (amplitude * 0.95)
				y = base_y - slide_shape

			SegmentType.RAMP_NORMAL_TO_HELL:
				# Dramatic volcanic chasm plunge trough with parabolic catch
				var plunge_depth := window_hann_sq * (amplitude * 1.4)
				y = base_y + plunge_depth

			SegmentType.RAMP_HELL_TO_NORMAL:
				# High-velocity magma geyser escape ramp
				var kick := sin(t * PI) * window_hann_sq * (amplitude * 1.3)
				y = base_y - kick

			SegmentType.LANDSLIDE_COLLAPSE:
				# Steep collapsing embankment pitching nose-down cleanly into LavaRiverHazard
				var drop_kick := sin(t * PI) * sin(t * PI * 2.5) * 14.0
				var edge_slump := sin(t * PI) * 28.0 * t
				y = base_y + edge_slump + drop_kick

		pts.append(Vector2(x, y))

	generated_surface_points = pts

# Preloaded ground and subsurface textures
const SegmentShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")
const HellLavaSeepBuilder = preload("res://scripts/terrain/HellLavaSeepBuilder.gd")
const TEX_SOIL_SUBSURFACE: Texture2D = preload("res://assets/terrain/surfaces/countryside_soil_strata_rich.png")
const TEX_GRASS_EDGE: Texture2D = preload("res://assets/terrain/surfaces/countryside_grass_top_rich.png")
const TEX_HELL_GROUND_DEFAULT: Texture2D = preload("res://assets/environments/hell/architecture/stone_terrain/hell_volcanic_basalt_road_v2.png")
const TEX_HELL_SUBSOIL_DEFAULT: Texture2D = preload("res://assets/environments/hell/architecture/hell_bridge/hell_volcanic_subsoil_v2.png")
const TEX_HELL_DECK: Texture2D = preload("res://assets/environments/hell/architecture/stone_terrain/hell_volcanic_brick_surface.png")
const TEX_HELL_SUBSOIL: Texture2D = preload("res://assets/environments/hell/architecture/hell_bridge/stone_bridge_masonry.png")

# Preloaded Destroyed City terrain textures
const TEX_SURVIVAL_GROUND: Texture2D = preload("res://assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_ground_seamless.png")
const TEX_SURVIVAL_SUBSOIL: Texture2D = preload("res://assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_subsoil_seamless.png")
const TEX_SURVIVAL_ROAD_RIBBON: Texture2D = preload("res://assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_road_ribbon.png")

# Preloaded countryside scenery textures
const TEX_BUSHES: Array = [
	preload("res://assets/environment/countryside/bushes/bush_cozy_green.png"),
	preload("res://assets/environment/countryside/bushes/bush_berry.png")
]
const TEX_FLOWERS: Array = [
	preload("res://assets/environment/countryside/plants/fern_wild.png"),
	preload("res://assets/environment/countryside/plants/grass_clump_dense.png"),
	preload("res://assets/environment/countryside/bushes/bush_cozy_green.png")
]
const TEX_HEAVEN_FLOWERS: Array = [
	preload("res://assets/environment/countryside/bushes/bush_cozy_green.png"),
	preload("res://assets/environment/countryside/plants/fern_wild.png"),
	preload("res://assets/environment/countryside/plants/grass_clump_dense.png")
]
const TEX_HEAVEN_GARDEN_BED: Texture2D = preload("res://assets/environments/heaven/decorations/celestial_garden_bed_v2.png")
const TEX_HEAVEN_PLANTER: Texture2D = preload("res://assets/environments/heaven/decorations/celestial_planter_urn_v2.png")
const TEX_HEAVEN_BRIDGE_ARCH: Texture2D = preload("res://assets/environments/heaven/architecture/heaven_viaduct_arch_v2.png")
var TEX_HELL_BRIDGE_ARCH: Texture2D = load("res://assets/environments/hell/architecture/hell_bridge/hell_volcanic_bridge_arch_v2.png")
var FRAMES_HELL_TORCH: SpriteFrames = load("res://assets/environments/hell/architecture/torches/torch_burn.tres")
const TEX_HEAVEN_BALUSTRADE: Texture2D = preload("res://assets/environments/heaven/architecture/heaven_marble_balustrade.png")
const TEX_HEAVEN_DECK: Texture2D = preload("res://assets/environments/heaven/architecture/heaven_marble_deck_v2.png")
const TEX_HEAVEN_RAMP_DECK: Texture2D = preload("res://assets/terrain/ramps/heaven_ramp_deck.png")
const TEX_HEAVEN_RAMP_SUPPORT: Texture2D = preload("res://assets/terrain/ramps/heaven_ramp_support_beam.png")
const TEX_HEAVEN_RAMP_SIGN: Texture2D = preload("res://assets/terrain/ramps/heaven_ramp_sign.png")
const TEX_HEAVEN_RAMP_POST: Texture2D = preload("res://assets/terrain/ramps/heaven_ramp_post.png")
const TEX_CRACKED_ASPHALT: Texture2D = preload("res://assets/terrain/landslide/cracked_asphalt_road.png")
const TEX_LANDSLIDE_SURFACE: Texture2D = preload("res://assets/terrain/landslide/landslide_collapse_surface.png")
const TEX_LANDSLIDE_ROCKS: Array = [
	preload("res://assets/terrain/landslide/falling_rock_01.png"),
	preload("res://assets/terrain/landslide/falling_rock_02.png")
]
const TEX_ROCKS: Array = [
	preload("res://assets/terrain/rocks/large_rock_boulder_01.png"),
	preload("res://assets/environment/countryside/props/stone_cluster_small.png")
]
const TEX_HELL_ROCKS: Array = [
	preload("res://assets/environments/hell/foreground/skulls/skulls_cluster_prop.png")
]
const TEX_HELL_OBSIDIAN_SPIKES: Texture2D = null
const TEX_HELL_MOLTEN_RIM: Texture2D = preload("res://assets/environments/hell/architecture/stone_terrain/hell_molten_edge_v2.png")
const TEX_PROPS: Array = [
	preload("res://assets/environment/countryside/signs/wooden_signpost.png"),
	preload("res://assets/terrain/rocks/large_rock_boulder_01.png"),
	preload("res://assets/environment/countryside/props/stone_cluster_small.png")
]

# Preloaded Destroyed City decorations (Clean 2.5D rubble, barriers, stones — zero pixel slab boxes)
const TEX_CITY_RUBBLE: Array = [
	preload("res://assets/terrain/rocks/large_rock_boulder_01.png"),
	preload("res://assets/environment/survival/destroyed_city/terrain/rocks/small_stone_01.png")
]
const TEX_CITY_ROCKS: Array = [
	preload("res://assets/environment/survival/destroyed_city/terrain/rocks/small_stone_01.png"),
	preload("res://assets/environment/survival/destroyed_city/terrain/rocks/small_stone_02.png"),
	preload("res://assets/environment/survival/destroyed_city/terrain/rocks/small_stone_03.png")
]
const TEX_CITY_PROPS: Array = [
	preload("res://assets/environment/survival/destroyed_city/props/barriers_and_fences/concrete_road_barrier_single.png"),
	preload("res://assets/terrain/rocks/large_rock_boulder_01.png")
]
const TEX_CITY_ROADS: Array = []

func _apply_geometry() -> void:
	if generated_surface_points.size() < 2:
		return

	var first_pt := generated_surface_points[0]
	var last_pt := generated_surface_points[generated_surface_points.size() - 1]

	const GLOBAL_DEEP_BOTTOM_Y: float = 3500.0
	var local_bottom_y: float = GLOBAL_DEEP_BOTTOM_Y - global_position.y
	var max_surf_y: float = first_pt.y
	for pt in generated_surface_points:
		if pt.y > max_surf_y:
			max_surf_y = pt.y
	local_bottom_y = maxf(local_bottom_y, max_surf_y + ground_depth)

	# 1. Build ground polygon closed at constant global bottom (or finite platform thickness in platform mode)
	var poly_pts := PackedVector2Array()
	if is_floating_platform:
		for pt in generated_surface_points:
			poly_pts.append(pt)
		for i in range(generated_surface_points.size() - 1, -1, -1):
			var pt := generated_surface_points[i]
			poly_pts.append(Vector2(pt.x, pt.y + platform_thickness))
	else:
		for pt in generated_surface_points:
			poly_pts.append(pt)
		poly_pts.append(Vector2(last_pt.x, local_bottom_y))
		poly_pts.append(Vector2(first_pt.x, local_bottom_y))

	# Synchronize visual polygon and collision polygon exactly
	if collision_polygon:
		collision_polygon.polygon = poly_pts

	# Default colors (Normal Land countryside)
	var active_ground_col: Color = Color(1.0, 1.0, 1.0, 1.0) # Natural warm countryside meadow
	var active_subsoil_col: Color = Color(1.0, 1.0, 1.0, 1.0) # 3 distinct strata: loam, compacted earth, bedrock
	var active_grass_col: Color = Color(0.44, 0.78, 0.28, 0.95) # Natural fresh meadow grass
	var active_grass_hl: Color = Color(0.70, 0.92, 0.45, 0.65) # Subtle sunlit grass crest
	var active_ground_tex: Texture2D = TEX_GRASS_EDGE
	var active_subsoil_tex: Texture2D = TEX_SOIL_SUBSURFACE
	var active_ground_tex_scale: Vector2 = Vector2(0.5, 0.5)
	var active_grass_width: float = 3.2
	var active_grass_hl_width: float = 1.6

	var prof_name: String = str(terrain_profile.get("profile_name")) if terrain_profile else ""
	var is_heaven := (biome_type == 1) or prof_name.begins_with("Heaven")
	var is_hell := (biome_type == 2) or prof_name.begins_with("Hell")

	if is_heaven:
		# Pure polished veined ivory marble road with refined champagne gold edging
		is_floating_platform = true
		platform_thickness = 120.0
		active_ground_col = Color(1.0, 1.0, 1.0, 1.0)
		active_subsoil_col = Color(1.0, 1.0, 1.0, 1.0)
		active_grass_col = Color(0.88, 0.72, 0.30, 0.94) # Refined celestial champagne gold rim
		active_grass_hl = Color(1.0, 0.96, 0.74, 0.92)
		active_grass_width = 2.4
		active_grass_hl_width = 1.2
		active_ground_tex_scale = Vector2(1.0, 1.0)
		active_ground_tex = TEX_HEAVEN_DECK
		if terrain_profile and "subsoil_texture" in terrain_profile and terrain_profile.subsoil_texture:
			active_subsoil_tex = terrain_profile.subsoil_texture
		else:
			active_subsoil_tex = preload("res://assets/environments/heaven/architecture/heaven_cloud_underside.png")
	elif is_hell:
		# Dark fractured volcanic basalt road with organic magma fissures and subtle scorched edge bevel
		active_ground_col = Color(1.0, 1.0, 1.0, 1.0)
		active_subsoil_col = Color(0.92, 0.88, 0.86, 1.0)
		active_grass_col = Color(1.0, 0.52, 0.10, 1.0)
		active_grass_hl = Color(1.0, 0.75, 0.25, 0.95)
		active_grass_width = 3.0
		active_grass_hl_width = 1.5
		active_ground_tex_scale = Vector2(0.45, 0.75)
		if terrain_profile and "ground_texture" in terrain_profile and terrain_profile.ground_texture:
			active_ground_tex = terrain_profile.ground_texture
		else:
			active_ground_tex = TEX_HELL_DECK
		if terrain_profile and "subsoil_texture" in terrain_profile and terrain_profile.subsoil_texture:
			active_subsoil_tex = terrain_profile.subsoil_texture
		else:
			active_subsoil_tex = TEX_HELL_SUBSOIL
			active_subsoil_col = Color(0.24, 0.13, 0.11, 1.0)
	if segment_type == SegmentType.RAMP_NORMAL_TO_HEAVEN and not is_heaven:
		# Dedicated golden-edged stone & timber launch ramp deck
		active_ground_col = Color(1.0, 1.0, 1.0, 1.0)
		active_subsoil_col = Color(0.84, 0.78, 0.72, 1.0)
		active_grass_col = Color(1.0, 0.88, 0.35, 0.95)
		active_grass_hl = Color(1.0, 0.96, 0.72, 0.90)
		active_ground_tex = TEX_HEAVEN_RAMP_DECK
		active_subsoil_tex = TEX_SOIL_SUBSURFACE
		active_ground_tex_scale = Vector2(0.85, 1.0)
	elif segment_type == SegmentType.LANDSLIDE_COLLAPSE:
		is_floating_platform = false
		active_ground_col = Color(1.0, 1.0, 1.0, 1.0)
		active_subsoil_col = Color(0.78, 0.70, 0.64, 1.0)
		active_grass_col = Color(0.45, 0.33, 0.22, 0.96)
		active_grass_hl = Color(0.68, 0.44, 0.24, 0.72)
		active_ground_tex = TEX_LANDSLIDE_SURFACE
		active_subsoil_tex = TEX_SOIL_SUBSURFACE
		active_ground_tex_scale = Vector2(0.7, 0.85)
	elif is_foreboding_runway and not is_heaven and not is_hell:
		is_floating_platform = false
		active_ground_col = Color(0.92, 0.88, 0.84, 1.0)
		active_subsoil_col = Color(0.78, 0.70, 0.64, 1.0)
		active_grass_col = Color(0.56, 0.48, 0.26, 0.95)
		active_grass_hl = Color(0.76, 0.64, 0.34, 0.65)
		active_ground_tex = TEX_CRACKED_ASPHALT
		active_subsoil_tex = TEX_SOIL_SUBSURFACE
		active_ground_tex_scale = Vector2(0.65, 0.85)
	elif terrain_profile:
		if "ground_texture" in terrain_profile and terrain_profile.ground_texture:
			active_ground_tex = terrain_profile.ground_texture
		if "subsoil_texture" in terrain_profile and terrain_profile.subsoil_texture:
			active_subsoil_tex = terrain_profile.subsoil_texture
			if "ground_color" in terrain_profile and terrain_profile.ground_color != Color.WHITE:
				active_ground_col = terrain_profile.ground_color
			if "subsoil_color" in terrain_profile and terrain_profile.subsoil_color != Color(0.9, 0.9, 0.9, 1.0):
				active_subsoil_col = terrain_profile.subsoil_color

	# Keep the biome texture on a shallow, readable surface crust. The old code
	# assigned the full 900px-deep collision polygon to GroundPolygon and then
	# drew it after SubsoilPolygon, hiding almost the entire underground layer.
	# The Heaven/Hell 1920x99 strips were consequently repeated down the whole
	# world depth, creating the giant flat slab visible in the supplied captures.
	var texture_height := active_ground_tex.get_height() if active_ground_tex else 70
	var use_normal_warm_gradient := false
	if is_heaven:
		# Sleek royal ivory marble roadway deck (68px depth) with gold diamond inlays
		visual_surface_band_depth = 68.0
	elif segment_type == SegmentType.RAMP_NORMAL_TO_HEAVEN:
		# Structured launch ramp fascia deck (52px depth) with timber & bronze trim
		visual_surface_band_depth = 52.0
	elif segment_type == SegmentType.LANDSLIDE_COLLAPSE:
		visual_surface_band_depth = 56.0
	elif is_foreboding_runway and not is_heaven and not is_hell:
		visual_surface_band_depth = 56.0
	elif is_hell:
		visual_surface_band_depth = 56.0
	else:
		# Thicker countryside road crust (62px depth) with 4-stop warm gradient transitioning into soil
		visual_surface_band_depth = 62.0
		use_normal_warm_gradient = true
	if is_floating_platform and not is_heaven:
		visual_surface_band_depth = minf(visual_surface_band_depth, platform_thickness * 0.42)

	if theme == TerrainTheme.DESTROYED_CITY and not is_heaven and not is_hell:
		_apply_destroyed_city_geometry(poly_pts, first_pt, last_pt, local_bottom_y)
		return

	var hell_bot_pts := PackedVector2Array()
	if is_hell and generated_surface_points.size() >= 2:
		var n_h := generated_surface_points.size()
		hell_bot_pts.resize(n_h)
		for i in range(n_h):
			var tangent: Vector2
			if i == 0:
				tangent = Vector2(1.0, start_slope).normalized()
			elif i == n_h - 1:
				tangent = Vector2(1.0, get_exit_slope()).normalized()
			else:
				tangent = (generated_surface_points[i + 1] - generated_surface_points[i - 1]).normalized()
			var norm_down := Vector2(-tangent.y, tangent.x)
			var local_band_depth: float = visual_surface_band_depth
			if hell_exit_seam_x >= 0.0:
				var wx_h := position.x + generated_surface_points[i].x
				var u_h := clampf((wx_h - (hell_exit_seam_x - HELL_EXIT_BLEND_LEFT_PX)) / HELL_EXIT_BLEND_LEFT_PX, 0.0, 1.0)
				local_band_depth = lerpf(visual_surface_band_depth, HELL_EXIT_SEAM_DEPTH_PX, u_h * u_h * (3.0 - 2.0 * u_h))
			var bot_p := generated_surface_points[i] + norm_down * local_band_depth
			if i == 0:
				bot_p.x = generated_surface_points[0].x
			elif i == n_h - 1:
				bot_p.x = generated_surface_points[n_h - 1].x
			elif bot_p.x <= hell_bot_pts[i - 1].x + 0.5:
				bot_p.x = hell_bot_pts[i - 1].x + 0.5
			hell_bot_pts[i] = bot_p

	var has_seam_blend: bool = (
		hell_exit_seam_x >= 0.0
		and not is_heaven
		and theme != TerrainTheme.DESTROYED_CITY
		and not is_floating_platform
		and generated_surface_points.size() >= 2
	)
	var seam_normal_mix: Array[float] = []
	if has_seam_blend:
		seam_normal_mix.resize(generated_surface_points.size())
		for i in range(generated_surface_points.size()):
			var wx: float = position.x + generated_surface_points[i].x
			if is_hell:
				var u := clampf((wx - (hell_exit_seam_x - HELL_EXIT_BLEND_LEFT_PX)) / HELL_EXIT_BLEND_LEFT_PX, 0.0, 1.0)
				var s := u * u * (3.0 - 2.0 * u)
				seam_normal_mix[i] = s * 0.5 # 0.0 -> 0.50 right at the ReturnPortal seam
			else:
				var v := clampf((wx - hell_exit_seam_x) / HELL_EXIT_BLEND_RIGHT_PX, 0.0, 1.0)
				var s := v * v * (3.0 - 2.0 * v)
				seam_normal_mix[i] = 0.5 + s * 0.5 # 0.50 at seam -> 1.0 in Normal Land

	if ground_polygon:
		ground_polygon.color = active_ground_col
		ground_polygon.texture = active_ground_tex
		ground_polygon.texture_scale = Vector2(1.0, 1.0)
		ground_polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ground_polygon.z_index = -2 if segment_type == SegmentType.RAMP_NORMAL_TO_HEAVEN else 0

		var g_tex_h: float = float(active_ground_tex.get_height()) if active_ground_tex else 128.0
		var g_top_v: float = 12.0 if (active_ground_tex == TEX_CRACKED_ASPHALT or active_ground_tex == TEX_LANDSLIDE_SURFACE) else 0.0
		var ground_band_pts := PackedVector2Array()
		var ground_uv := PackedVector2Array()
		var ground_colors := PackedColorArray()

		if use_normal_warm_gradient and generated_surface_points.size() >= 2:
			# 4-row strip grid (0%, 33%, 66%, 100% of band depth) with explicit convex triangles
			# so the 4-stop warm gradient interpolates cleanly across slopes, crests, and dips.
			var n_surf := generated_surface_points.size()
			for r in range(4):
				var frac: float = NORMAL_GRADIENT_FRACS[r]
				var row_col: Color = NORMAL_GRADIENT_COLORS[r]
				var row_v: float = lerpf(g_top_v, g_tex_h, frac)
				for idx_pt in range(n_surf):
					var pt := generated_surface_points[idx_pt]
					var band_d: float = visual_surface_band_depth
					var tint_col := row_col
					if has_seam_blend:
						var mix_n: float = seam_normal_mix[idx_pt]
						var scorch_t: float = clampf((1.0 - mix_n) * 2.0, 0.0, 1.0) # 1.0 at seam -> 0.0 into meadow
						band_d = lerpf(HELL_EXIT_SEAM_DEPTH_PX, visual_surface_band_depth, 1.0 - scorch_t)
						var seam_ng := Color(0.76, 0.64, 0.54, 1.0).lerp(Color(0.45, 0.35, 0.30, 1.0), frac)
						tint_col = row_col.lerp(seam_ng, scorch_t)
					ground_band_pts.append(Vector2(pt.x, pt.y + band_d * frac))
					ground_uv.append(Vector2((position.x + pt.x) * active_ground_tex_scale.x, row_v))
					ground_colors.append(tint_col)
			ground_polygon.polygon = ground_band_pts
			ground_polygon.polygons = _build_strip_quad_tris(4, n_surf)
			ground_polygon.uv = ground_uv
			ground_polygon.vertex_colors = ground_colors
		elif is_hell and hell_bot_pts.size() == generated_surface_points.size():
			# Hell crust: offset along downward surface normal + explicit column-quad triangles
			# so sharp humps/dips never create long same-edge smeared triangles or thin out.
			var n_surf := generated_surface_points.size()
			for idx_pt in range(n_surf):
				var pt := generated_surface_points[idx_pt]
				var top_col := Color(1.1, 1.1, 1.02, 1.0)
				if has_seam_blend:
					var mix_n: float = seam_normal_mix[idx_pt]
					top_col = top_col.lerp(Color(0.86, 0.72, 0.62, 1.0), clampf(mix_n * 2.0, 0.0, 1.0))
				ground_band_pts.append(pt)
				ground_uv.append(Vector2((position.x + pt.x) * active_ground_tex_scale.x, g_top_v))
				ground_colors.append(top_col)
			for i in range(n_surf):
				var pt := generated_surface_points[i]
				var bot_col := Color(0.88, 0.88, 0.88, 1.0)
				if has_seam_blend:
					var mix_n: float = seam_normal_mix[i]
					bot_col = bot_col.lerp(Color(0.68, 0.56, 0.49, 1.0), clampf(mix_n * 2.0, 0.0, 1.0))
				ground_band_pts.append(hell_bot_pts[i])
				ground_uv.append(Vector2((position.x + pt.x) * active_ground_tex_scale.x, g_tex_h))
				ground_colors.append(bot_col)
			ground_polygon.polygon = ground_band_pts
			ground_polygon.polygons = _build_strip_quad_tris(2, n_surf)
			ground_polygon.uv = ground_uv
			ground_polygon.vertex_colors = ground_colors
		else:
			for pt in generated_surface_points:
				ground_band_pts.append(pt)
			for i in range(generated_surface_points.size() - 1, -1, -1):
				var pt := generated_surface_points[i]
				ground_band_pts.append(Vector2(pt.x, pt.y + visual_surface_band_depth))
			for pt in generated_surface_points:
				ground_uv.append(Vector2((position.x + pt.x) * active_ground_tex_scale.x, g_top_v))
			for i in range(generated_surface_points.size() - 1, -1, -1):
				var pt := generated_surface_points[i]
				ground_uv.append(Vector2((position.x + pt.x) * active_ground_tex_scale.x, g_tex_h))
			for pt in generated_surface_points:
				ground_colors.append(Color(1.1, 1.1, 1.02, 1.0))
			for i in range(generated_surface_points.size() - 1, -1, -1):
				ground_colors.append(Color(0.88, 0.88, 0.88, 1.0))
			ground_polygon.polygons = []
			ground_polygon.polygon = ground_band_pts
			ground_polygon.uv = ground_uv
			ground_polygon.vertex_colors = ground_colors

		# Visual-only ground crust cross-fade overlay straddling Hell -> Normal boundary
		_seam_blend_ground = _get_or_create_seam_overlay("SeamBlendGroundOverlay", ground_polygon)
		if has_seam_blend and (is_hell or use_normal_warm_gradient):
			var overlay_tex: Texture2D = TEX_GRASS_EDGE if is_hell else TEX_HELL_GROUND_DEFAULT
			var o_tex_h: float = float(overlay_tex.get_height()) if overlay_tex else 128.0
			var o_scale_x: float = 0.5
			var n_s := generated_surface_points.size()
			var ov_pts := PackedVector2Array()
			var ov_uv := PackedVector2Array()
			var ov_cols := PackedColorArray()
			for r in range(2):
				var frac := float(r)
				var row_v := lerpf(0.0, o_tex_h, frac)
				for idx_pt in range(n_s):
					var pt := generated_surface_points[idx_pt]
					var mix_n: float = seam_normal_mix[idx_pt]
					var overlay_alpha: float = mix_n if is_hell else (1.0 - mix_n)
					var pos_pt: Vector2
					if is_hell and hell_bot_pts.size() == n_s:
						pos_pt = pt if r == 0 else hell_bot_pts[idx_pt]
					else:
						var scorch_t: float = clampf((1.0 - mix_n) * 2.0, 0.0, 1.0)
						var d := lerpf(HELL_EXIT_SEAM_DEPTH_PX, visual_surface_band_depth, 1.0 - scorch_t)
						pos_pt = Vector2(pt.x, pt.y + d * frac)
					var base_tint: Color
					if is_hell:
						base_tint = Color(0.76, 0.64, 0.54, overlay_alpha) if r == 0 else Color(0.45, 0.35, 0.30, overlay_alpha)
					else:
						base_tint = Color(0.86, 0.72, 0.62, overlay_alpha) if r == 0 else Color(0.68, 0.56, 0.49, overlay_alpha)
					ov_pts.append(pos_pt)
					ov_uv.append(Vector2((position.x + pt.x) * o_scale_x, row_v))
					ov_cols.append(base_tint)
			_seam_blend_ground.texture = overlay_tex
			_seam_blend_ground.color = Color.WHITE
			_seam_blend_ground.polygon = ov_pts
			_seam_blend_ground.polygons = _build_strip_quad_tris(2, n_s)
			_seam_blend_ground.uv = ov_uv
			_seam_blend_ground.vertex_colors = ov_cols
			_seam_blend_ground.z_index = ground_polygon.z_index
			_seam_blend_ground.visible = true
		elif _seam_blend_ground:
			_seam_blend_ground.visible = false
			_seam_blend_ground.polygons = []

	# 2. Build the visible underground body below the top crust. Collision stays
	# on poly_pts above, so visual material changes cannot alter vehicle physics.
	if subsoil_polygon:
		subsoil_polygon.color = Color.WHITE if (is_hell or has_seam_blend) else active_subsoil_col
		subsoil_polygon.texture = active_subsoil_tex
		subsoil_polygon.texture_scale = Vector2(1.0, 1.0)
		subsoil_polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		subsoil_polygon.z_index = -4 if (is_hell or segment_type == SegmentType.RAMP_NORMAL_TO_HEAVEN) else 0
		subsoil_polygon.visible = not is_heaven # In Heaven, viaduct arches reveal the cloud ocean behind

		if (is_hell or (has_seam_blend and not is_floating_platform)) and generated_surface_points.size() >= 2:
			# Multi-stop vertical depth gradient + subtle horizontal strata modulation so Hell
			# masonry recedes into deep abyssal darkness, and Normal head matches seam rows 1:1.
			var n_sub := generated_surface_points.size()
			var n_rows := HELL_SUBSOIL_ROW_DEPTHS.size()
			var subsoil_pts := PackedVector2Array()
			var subsoil_uv := PackedVector2Array()
			var subsoil_colors := PackedColorArray()
			for r in range(n_rows):
				var target_depth: float = HELL_SUBSOIL_ROW_DEPTHS[r]
				var max_frac: float = HELL_SUBSOIL_ROW_MAX_FRACS[r]
				var row_col: Color = HELL_SUBSOIL_GRADIENT_COLORS[r]
				var var_amp: float = HELL_SUBSOIL_STRATA_VAR[r] if is_hell else 0.0
				for idx_c in range(n_sub):
					var top_p: Vector2
					if is_hell and hell_bot_pts.size() == n_sub:
						top_p = hell_bot_pts[idx_c]
					else:
						var pt_s := generated_surface_points[idx_c]
						var mix_t: float = clampf((seam_normal_mix[idx_c] - 0.5) * 2.0, 0.0, 1.0) if has_seam_blend else 1.0
						top_p = Vector2(pt_s.x, pt_s.y + lerpf(HELL_EXIT_SEAM_DEPTH_PX, visual_surface_band_depth, mix_t))
					var span_y := maxf(16.0, local_bottom_y - top_p.y)
					var vy: float = local_bottom_y if r == n_rows - 1 else (top_p.y + minf(target_depth, span_y * max_frac))
					var vx: float = top_p.x
					var wx: float = position.x + vx
					var wy: float = position.y + vy
					var mod_val: float = 1.0 + (sin(wx * 0.011 + float(r) * 1.15) * 0.65 + cos(wx * 0.027) * 0.35) * var_amp
					var col := Color(
						clampf(row_col.r * mod_val, 0.0, 1.2),
						clampf(row_col.g * mod_val, 0.0, 1.2),
						clampf(row_col.b * mod_val, 0.0, 1.2),
						1.0
					)
					if not is_hell and has_seam_blend:
						var mix_t: float = clampf((seam_normal_mix[idx_c] - 0.5) * 2.0, 0.0, 1.0)
						var target_norm := _sample_normal_subsoil_color(vy - top_p.y, wx, r)
						col = row_col.lerp(target_norm, mix_t)
					subsoil_pts.append(Vector2(vx, vy))
					subsoil_uv.append(Vector2(wx * 0.72, wy * 0.72) if is_hell else Vector2(wx * 0.85, wy * 0.85))
					subsoil_colors.append(col)
			subsoil_polygon.polygon = subsoil_pts
			subsoil_polygon.polygons = _build_strip_quad_tris(n_rows, n_sub)
			subsoil_polygon.uv = subsoil_uv
			subsoil_polygon.vertex_colors = subsoil_colors
		elif (
			not is_heaven
			and not is_hell
			and theme != TerrainTheme.DESTROYED_CITY
			and not is_floating_platform
			and segment_type != SegmentType.RAMP_NORMAL_TO_HEAVEN
			and segment_type != SegmentType.LANDSLIDE_COLLAPSE
			and generated_surface_points.size() >= 2
		):
			# Countryside geological cross-section: 7 contour-following strata rows with
			# world-X continuous organic undulations (zero horizontal lines or segment resets).
			var n_sub := generated_surface_points.size()
			var n_rows := NORMAL_SUBSOIL_ROW_DEPTHS.size()
			var subsoil_pts := PackedVector2Array()
			var subsoil_uv := PackedVector2Array()
			var subsoil_colors := PackedColorArray()
			for r in range(n_rows):
				var base_d: float = NORMAL_SUBSOIL_ROW_DEPTHS[r]
				var max_frac: float = NORMAL_SUBSOIL_ROW_MAX_FRACS[r]
				var row_col: Color = NORMAL_SUBSOIL_COLORS[r]
				var wave_amp: float = NORMAL_SUBSOIL_WAVE_AMPS[r]
				var var_amp: float = NORMAL_SUBSOIL_STRATA_VAR[r]
				for idx_c in range(n_sub):
					var pt := generated_surface_points[idx_c]
					var top_y: float = pt.y + visual_surface_band_depth
					var wx: float = position.x + pt.x
					var wave := (
						sin(wx * 0.0036 + float(r) * 1.15) * 0.62
						+ cos(wx * 0.0089 - float(r) * 0.85) * 0.28
						+ sin(wx * 0.021 + float(r) * 2.1) * 0.10
					) * wave_amp
					var span_y := maxf(24.0, local_bottom_y - top_y)
					var vy: float = local_bottom_y if r == n_rows - 1 else (top_y + minf(maxf(0.0, base_d + wave), span_y * max_frac))
					var strata_mod: float = 1.0 + (sin(wx * 0.0085 + float(r) * 1.3) * 0.6 + cos(wx * 0.021 + float(r) * 0.7) * 0.4) * var_amp
					var col := Color(
						clampf(row_col.r * strata_mod, 0.0, 1.2),
						clampf(row_col.g * strata_mod, 0.0, 1.2),
						clampf(row_col.b * strata_mod, 0.0, 1.2),
						1.0
					)
					subsoil_pts.append(Vector2(pt.x, vy))
					subsoil_uv.append(Vector2(wx * 0.85, (position.y + vy) * 0.85))
					subsoil_colors.append(col)
			subsoil_polygon.polygon = subsoil_pts
			subsoil_polygon.polygons = _build_strip_quad_tris(n_rows, n_sub)
			subsoil_polygon.uv = subsoil_uv
			subsoil_polygon.vertex_colors = subsoil_colors
		else:
			var subsoil_pts := PackedVector2Array()
			for pt in generated_surface_points:
				subsoil_pts.append(Vector2(pt.x, pt.y + visual_surface_band_depth))
			if is_floating_platform:
				for i in range(generated_surface_points.size() - 1, -1, -1):
					var pt := generated_surface_points[i]
					subsoil_pts.append(Vector2(pt.x, pt.y + platform_thickness))
			else:
				subsoil_pts.append(Vector2(last_pt.x, local_bottom_y))
				subsoil_pts.append(Vector2(first_pt.x, local_bottom_y))
			subsoil_polygon.polygons = []
			subsoil_polygon.polygon = subsoil_pts

			# Planar world-space UV mapping guarantees zero fan distortion, zero shearing,
			# and 100% continuous earth texture across all hills, valleys and segment seams.
			var subsoil_uv := PackedVector2Array()
			var subsoil_colors := PackedColorArray()
			for v in subsoil_pts:
				var world_x: float = position.x + v.x
				var world_y: float = position.y + v.y
				subsoil_uv.append(Vector2(world_x, world_y))
				var depth: float = clampf((v.y - visual_surface_band_depth) / 1600.0, 0.0, 1.0)
				var shade: float = lerpf(1.0, 0.68, depth)
				subsoil_colors.append(Color(shade, shade, shade, 1.0))
			subsoil_polygon.uv = subsoil_uv
			subsoil_polygon.vertex_colors = subsoil_colors

		# Visual-only underground cross-fade overlay across Hell -> Normal seam
		_seam_blend_subsoil = _get_or_create_seam_overlay("SeamBlendSubsoilOverlay", subsoil_polygon)
		if has_seam_blend and not is_floating_platform and generated_surface_points.size() >= 2:
			var n_s := generated_surface_points.size()
			var n_r := HELL_SUBSOIL_ROW_DEPTHS.size()
			var ov_sub_pts := PackedVector2Array()
			var ov_sub_uv := PackedVector2Array()
			var ov_sub_cols := PackedColorArray()
			for r in range(n_r):
				var target_d: float = HELL_SUBSOIL_ROW_DEPTHS[r]
				var max_f: float = HELL_SUBSOIL_ROW_MAX_FRACS[r]
				var row_shade: Color = HELL_SUBSOIL_GRADIENT_COLORS[r]
				for idx_c in range(n_s):
					var pt := generated_surface_points[idx_c]
					var mix_n: float = seam_normal_mix[idx_c]
					var ov_a: float = mix_n if is_hell else (1.0 - mix_n)
					var top_y: float = hell_bot_pts[idx_c].y if (is_hell and hell_bot_pts.size() == n_s) else (pt.y + lerpf(HELL_EXIT_SEAM_DEPTH_PX, visual_surface_band_depth, clampf((mix_n - 0.5) * 2.0, 0.0, 1.0)))
					var span_y := maxf(16.0, local_bottom_y - top_y)
					var vy: float = local_bottom_y if r == n_r - 1 else (top_y + minf(target_d, span_y * max_f))
					var wx: float = position.x + pt.x
					var wy: float = position.y + vy
					ov_sub_pts.append(Vector2(pt.x, vy))
					ov_sub_uv.append(Vector2(wx * 0.85, wy * 0.85) if is_hell else Vector2(wx * 0.72, wy * 0.72))
					ov_sub_cols.append(Color(row_shade.r, row_shade.g, row_shade.b, ov_a))
			_seam_blend_subsoil.texture = TEX_SOIL_SUBSURFACE if is_hell else TEX_HELL_SUBSOIL_DEFAULT
			_seam_blend_subsoil.color = Color.WHITE
			_seam_blend_subsoil.polygon = ov_sub_pts
			_seam_blend_subsoil.polygons = _build_strip_quad_tris(n_r, n_s)
			_seam_blend_subsoil.uv = ov_sub_uv
			_seam_blend_subsoil.vertex_colors = ov_sub_cols
			_seam_blend_subsoil.z_index = subsoil_polygon.z_index
			_seam_blend_subsoil.visible = true
		elif _seam_blend_subsoil:
			_seam_blend_subsoil.visible = false
			_seam_blend_subsoil.polygons = []

	# Modular Pale Stone Bridge Facade with Rounded Arches (P0 Heaven Requirement)
	var facade := _get_or_create_bridge_facade()
	if facade:
		for c in facade.get_children():
			c.queue_free()
		if (is_heaven or is_hell) and generated_surface_points.size() >= 2:
			facade.visible = true
			var total_len: float = last_pt.x - first_pt.x
			var nominal_w: float = 540.0
			var arch_count: int = maxi(1, int(round(total_len / nominal_w)))
			var arch_span_w: float = total_len / float(arch_count)

			# 1. Continuous Connecting Fascia & Contoured Marble Spandrel Apron
			if is_heaven:
				# Solid contoured marble spandrel apron sitting cleanly behind arch crown so
				# convex crests never expose sky gaps and concave dips never encroach into the arch cutout.
				var n_sp: int = generated_surface_points.size()
				var spandrel_pts := PackedVector2Array()
				var spandrel_cols := PackedColorArray()
				for pt in generated_surface_points:
					spandrel_pts.append(Vector2(pt.x, pt.y + visual_surface_band_depth - 6.0))
					spandrel_cols.append(Color(0.94, 0.91, 0.85, 1.0))
				for pt in generated_surface_points:
					spandrel_pts.append(Vector2(pt.x, pt.y + visual_surface_band_depth + 16.0))
					spandrel_cols.append(Color(0.91, 0.88, 0.81, 1.0))
				var spandrel_poly := Polygon2D.new()
				spandrel_poly.name = "SpandrelApron"
				spandrel_poly.polygon = spandrel_pts
				spandrel_poly.polygons = _build_strip_quad_tris(2, n_sp)
				spandrel_poly.vertex_colors = spandrel_cols
				spandrel_poly.z_index = -4
				facade.add_child(spandrel_poly)

			var fascia_line := Line2D.new()
			fascia_line.name = "ConnectingFascia"
			var fascia_pts := PackedVector2Array()
			for pt in generated_surface_points:
				fascia_pts.append(Vector2(pt.x, pt.y + visual_surface_band_depth - 2.0))
			fascia_line.points = fascia_pts
			fascia_line.width = 10.0 if is_heaven else 8.0
			fascia_line.default_color = Color(0.95, 0.92, 0.86, 1.0) if is_heaven else Color(0.08, 0.045, 0.055, 0.90)
			fascia_line.joint_mode = Line2D.LINE_JOINT_ROUND
			fascia_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
			fascia_line.end_cap_mode = Line2D.LINE_CAP_ROUND
			fascia_line.z_index = -2 if is_heaven else -3
			facade.add_child(fascia_line)

			if is_heaven:
				var fascia_gold := Line2D.new()
				fascia_gold.name = "FasciaGoldMolding"
				var gold_pts := PackedVector2Array()
				for pt in generated_surface_points:
					gold_pts.append(Vector2(pt.x, pt.y + visual_surface_band_depth + 4.0))
				fascia_gold.points = gold_pts
				fascia_gold.width = 2.6
				fascia_gold.default_color = Color(0.84, 0.66, 0.24, 0.92)
				fascia_gold.joint_mode = Line2D.LINE_JOINT_ROUND
				fascia_gold.begin_cap_mode = Line2D.LINE_CAP_ROUND
				fascia_gold.end_cap_mode = Line2D.LINE_CAP_ROUND
				fascia_gold.z_index = -2
				facade.add_child(fascia_gold)

			# 2. Seamless Viaduct Arch Modules & Vertical Pier Columns
			for ai in range(arch_count):
				var x0 := first_pt.x + float(ai) * arch_span_w
				var x1 := first_pt.x + float(ai + 1) * arch_span_w
				var y0 := get_surface_y_at(x0) + visual_surface_band_depth
				var y1 := get_surface_y_at(x1) + visual_surface_band_depth
				var dx := x1 - x0
				var dy := y1 - y0
				var chord_len := sqrt(dx * dx + dy * dy)
				var chord_angle := atan2(dy, dx)
				var mid_under := Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5)
				var norm_up := Vector2(sin(chord_angle), -cos(chord_angle))

				# Open Viaduct Cutout Arch seated behind contoured deck soffit/spandrel
				var arch_spr := Sprite2D.new()
				arch_spr.name = "ViaductArch_%d" % ai
				arch_spr.texture = TEX_HEAVEN_BRIDGE_ARCH if is_heaven else TEX_HELL_BRIDGE_ARCH
				arch_spr.offset = Vector2(0.0, 140.0) # Anchor top-center at local (0, 0)
				if is_heaven:
					# Tuck crown slightly deeper into spandrel apron so curved decks never open sky gaps
					var mid_surf_y := get_surface_y_at((x0 + x1) * 0.5) + visual_surface_band_depth
					var crown_dip := maxf(0.0, mid_under.y - mid_surf_y)
					arch_spr.position = Vector2(mid_under.x, minf(mid_under.y, mid_surf_y)) + norm_up * (6.0 + crown_dip * 0.25)
					arch_spr.rotation = clampf(chord_angle, -0.35, 0.35)
					arch_spr.scale = Vector2((chord_len + 8.0) / 640.0, 1.04)
					arch_spr.z_index = -3
				else:
					var mid_surf_y := get_surface_y_at((x0 + x1) * 0.5) + visual_surface_band_depth
					var crown_dip := maxf(0.0, mid_under.y - mid_surf_y)
					arch_spr.position = Vector2(mid_under.x, minf(mid_under.y, mid_surf_y)) + norm_up * (6.0 + crown_dip * 0.25)
					arch_spr.rotation = clampf(chord_angle, -0.32, 0.32)
					arch_spr.scale = Vector2((chord_len + 8.0) / 640.0, 1.0)
					arch_spr.modulate = Color(0.92, 0.86, 0.86, 0.88)
					arch_spr.z_index = -2
				facade.add_child(arch_spr)

				if is_heaven:
					# Continuous plumb vertical marble viaduct pier cleanly wrapping arch legs on all slopes
					var pier_half_w: float = clampf((chord_len + 8.0) * (38.0 / 640.0), 30.0, 42.0)
					var pier_top_y := y0 + 2.0
					var pier_mid_y := pier_top_y + 275.0
					var pier_bot_y := pier_top_y + 620.0
					var pier_poly := Polygon2D.new()
					pier_poly.name = "ViaductPier_%d" % ai
					pier_poly.polygon = PackedVector2Array([
						Vector2(x0 - pier_half_w, pier_top_y),
						Vector2(x0 + pier_half_w, pier_top_y),
						Vector2(x0 + pier_half_w, pier_mid_y),
						Vector2(x0 + pier_half_w - 2.0, pier_bot_y),
						Vector2(x0 - pier_half_w + 2.0, pier_bot_y),
						Vector2(x0 - pier_half_w, pier_mid_y),
					])
					pier_poly.vertex_colors = PackedColorArray([
						Color(0.94, 0.91, 0.85, 1.0),
						Color(0.88, 0.84, 0.77, 1.0),
						Color(0.89, 0.86, 0.80, 0.96),
						Color(0.88, 0.86, 0.82, 0.0),
						Color(0.88, 0.86, 0.82, 0.0),
						Color(0.93, 0.90, 0.84, 0.96),
					])
					pier_poly.z_index = -2
					facade.add_child(pier_poly)

				# 3. Decorative Stone & Gold Pier Cap at each support position
				var pier_cap := Line2D.new()
				pier_cap.name = "PierCap_%d" % ai
				var cap_dir := Vector2(1.0, 0.0) if is_heaven else Vector2(cos(chord_angle), sin(chord_angle))
				var cap_half := clampf((chord_len + 8.0) * (44.0 / 640.0) + 4.0, 36.0, 50.0) if is_heaven else 24.0
				pier_cap.points = PackedVector2Array([
					Vector2(x0, y0) - cap_dir * cap_half,
					Vector2(x0, y0) + cap_dir * cap_half
				])
				pier_cap.width = 9.0 if is_heaven else 7.0
				pier_cap.default_color = Color(0.86, 0.68, 0.26, 0.96) if is_heaven else Color(0.24, 0.14, 0.13, 0.94)
				pier_cap.joint_mode = Line2D.LINE_JOINT_ROUND
				pier_cap.begin_cap_mode = Line2D.LINE_CAP_BOX
				pier_cap.end_cap_mode = Line2D.LINE_CAP_BOX
				pier_cap.z_index = -1
				facade.add_child(pier_cap)

				# In Hell, place burning bridge torches standing visibly along pier shoulder
				if is_hell and FRAMES_HELL_TORCH:
					var torch_anim := AnimatedSprite2D.new()
					torch_anim.name = "BridgeTorch_%d" % ai
					torch_anim.sprite_frames = FRAMES_HELL_TORCH
					torch_anim.animation = &"burn"
					torch_anim.autoplay = "burn"
					torch_anim.position = Vector2(x0, y0 - visual_surface_band_depth - 19.0)
					torch_anim.scale = Vector2(0.24, 0.24)
					torch_anim.modulate = Color(0.96, 0.80, 0.65, 0.90)
					torch_anim.z_index = -1
					facade.add_child(torch_anim)

			# Last pier + cap at segment exit boundary (omit on Hell->Normal blend seam)
			if not (is_hell and has_seam_blend):
				var last_y := get_surface_y_at(last_pt.x) + visual_surface_band_depth
				var exit_half_w: float = clampf((arch_span_w + 8.0) * (44.0 / 640.0), 32.0, 46.0) if is_heaven else 28.0
				if is_heaven:
					var exit_pier := Polygon2D.new()
					exit_pier.name = "ViaductPier_Exit"
					exit_pier.polygon = PackedVector2Array([
						Vector2(last_pt.x - exit_half_w, last_y + 2.0),
						Vector2(last_pt.x + exit_half_w, last_y + 2.0),
						Vector2(last_pt.x + exit_half_w, last_y + 277.0),
						Vector2(last_pt.x + exit_half_w - 2.0, last_y + 622.0),
						Vector2(last_pt.x - exit_half_w + 2.0, last_y + 622.0),
						Vector2(last_pt.x - exit_half_w, last_y + 277.0),
					])
					exit_pier.vertex_colors = PackedColorArray([
						Color(0.94, 0.91, 0.85, 1.0),
						Color(0.88, 0.84, 0.77, 1.0),
						Color(0.89, 0.86, 0.80, 0.96),
						Color(0.88, 0.86, 0.82, 0.0),
						Color(0.88, 0.86, 0.82, 0.0),
						Color(0.93, 0.90, 0.84, 0.96),
					])
					exit_pier.z_index = -2
					facade.add_child(exit_pier)
				var exit_cap := Line2D.new()
				exit_cap.name = "PierCap_Exit"
				exit_cap.points = PackedVector2Array([
					Vector2(last_pt.x - (exit_half_w + 4.0 if is_heaven else 24.0), last_y),
					Vector2(last_pt.x + (exit_half_w + 4.0 if is_heaven else 24.0), last_y)
				])
				exit_cap.width = 9.0 if is_heaven else 7.0
				exit_cap.default_color = Color(0.86, 0.68, 0.26, 0.96) if is_heaven else Color(0.24, 0.14, 0.13, 0.94)
				exit_cap.joint_mode = Line2D.LINE_JOINT_ROUND
				exit_cap.begin_cap_mode = Line2D.LINE_CAP_BOX
				exit_cap.end_cap_mode = Line2D.LINE_CAP_BOX
				exit_cap.z_index = -1
				facade.add_child(exit_cap)

			# When Heaven viaduct ends cleanly onto Normal Land (600m + 1000*k), add a solid
			# marble abutment pier down past ground level so no vertical dirt cliff edge is exposed.
			var is_heaven_exit := is_heaven and end_distance_m >= 599.0 and absf(fposmod(end_distance_m - 300.0, 1000.0) - 300.0) < 0.25
			if is_heaven_exit:
				var abutment := Polygon2D.new()
				abutment.name = "HeavenExitAbutment"
				var ab_top_y: float = last_pt.y + visual_surface_band_depth - 6.0
				var ab_bot_y: float = maxf(local_bottom_y, ab_top_y + 900.0)
				abutment.polygon = PackedVector2Array([
					Vector2(last_pt.x - 42.0, ab_top_y),
					Vector2(last_pt.x + 8.0, ab_top_y),
					Vector2(last_pt.x + 8.0, ab_bot_y),
					Vector2(last_pt.x - 42.0, ab_bot_y),
				])
				abutment.color = Color(0.88, 0.85, 0.78, 1.0)
				abutment.z_index = -1
				facade.add_child(abutment)
		else:
			facade.visible = false

	# 3. Grass/crust contour line following collision surface cleanly above ground_polygon
	# while staying at z_index = 0 so it never draws across the vehicle body or wheels.
	if grass_line:
		grass_line.visible = true
		grass_line.points = generated_surface_points
		if is_hell:
			grass_line.width = 6.5
			grass_line.default_color = Color(1.0, 0.96, 0.92, 0.95)
			grass_line.texture = TEX_HELL_MOLTEN_RIM
			grass_line.texture_mode = Line2D.LINE_TEXTURE_TILE
			grass_line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		else:
			grass_line.width = 4.2 if is_heaven else 2.0
			grass_line.default_color = active_grass_col
			grass_line.texture = null
			grass_line.texture_mode = Line2D.LINE_TEXTURE_NONE
			grass_line.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		grass_line.joint_mode = Line2D.LINE_JOINT_ROUND
		grass_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		grass_line.end_cap_mode = Line2D.LINE_CAP_ROUND
		grass_line.antialiased = true
		grass_line.z_index = 0

	if grass_highlight_line:
		if is_heaven:
			var hl_pts := PackedVector2Array()
			hl_pts.resize(generated_surface_points.size())
			for idx in range(generated_surface_points.size()):
				hl_pts[idx] = generated_surface_points[idx] + Vector2(0.0, -0.8)
			grass_highlight_line.visible = true
			grass_highlight_line.points = hl_pts
			grass_highlight_line.width = 1.6
			grass_highlight_line.default_color = active_grass_hl
			grass_highlight_line.joint_mode = Line2D.LINE_JOINT_ROUND
			grass_highlight_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
			grass_highlight_line.end_cap_mode = Line2D.LINE_CAP_ROUND
			grass_highlight_line.antialiased = true
			grass_highlight_line.z_index = 0
		else:
			grass_highlight_line.visible = false

	# 3b. Dedicated Hell-only rock-face molten lava seep overlay (visual only, above SubsoilPolygon -4, behind BridgeFacade -2 / GroundPolygon 0)
	var seep_root := _get_or_create_hell_lava_seep_overlay()
	HellLavaSeepBuilder.rebuild_overlay(
		seep_root,
		self,
		generated_surface_points,
		visual_surface_band_depth,
		local_bottom_y,
		has_seam_blend,
		seam_normal_mix,
		is_hell and segment_type != SegmentType.LANDSLIDE_COLLAPSE
	)

	# 4. Optional procedural surface details (props, flora, rocks)
	if decorations_root:
		_build_decorations()

func _surface_slope_angle_from_normal(normal: Vector2) -> float:
	# Surface normals point upward in Godot's +Y-down world coordinates.
	# This returns 0 radians for level terrain and the tangent angle on slopes.
	return atan2(normal.x, -normal.y)

## Survival (Destroyed City) theme keeps its own full-depth textured ground look.
func _apply_destroyed_city_geometry(poly_pts: PackedVector2Array, first_pt: Vector2, last_pt: Vector2, local_bottom_y: float) -> void:
	var facade := _get_or_create_bridge_facade()
	if facade:
		facade.visible = false
	if is_instance_valid(_hell_lava_seep_root):
		_hell_lava_seep_root.visible = false
	if ground_polygon:
		ground_polygon.polygons = []
		var ground_uv := PackedVector2Array()
		for v in poly_pts:
			ground_uv.append(Vector2(position.x + v.x, position.y + v.y))
		ground_polygon.uv = ground_uv
		ground_polygon.vertex_colors = PackedColorArray()
		ground_polygon.polygon = poly_pts
		ground_polygon.color = Color(0.70, 0.58, 0.46, 1.0)
		ground_polygon.texture = TEX_SURVIVAL_GROUND
		ground_polygon.texture_scale = Vector2(1.0, 1.0)
		ground_polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ground_polygon.z_index = 0
	
	# 2. Build subsoil polygon starting directly at the surface (pt.y) for 100% solid, gap-free bedrock
	if subsoil_polygon:
		var subsoil_pts := PackedVector2Array()
		for pt in generated_surface_points:
			subsoil_pts.append(pt)
		subsoil_pts.append(Vector2(last_pt.x, local_bottom_y))
		subsoil_pts.append(Vector2(first_pt.x, local_bottom_y))
		var subsoil_uv := PackedVector2Array()
		for v in subsoil_pts:
			subsoil_uv.append(Vector2(position.x + v.x, position.y + v.y))
		subsoil_polygon.polygon = subsoil_pts
		subsoil_polygon.uv = subsoil_uv
		subsoil_polygon.vertex_colors = PackedColorArray()
		subsoil_polygon.visible = true
		subsoil_polygon.color = Color(0.48, 0.38, 0.28, 1.0)
		subsoil_polygon.texture = TEX_SURVIVAL_SUBSOIL
		subsoil_polygon.texture_scale = Vector2(1.0, 1.0)
		subsoil_polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		subsoil_polygon.z_index = 0
	
	# 3. Surface Road Ribbon & Driving Boundary
	# Remove secondary winding road ribbons and duplicate light-colored outlines.
	# Keep strictly ONE main driving road rendered by ground_polygon and subsoil_polygon.
	if grass_line:
		grass_line.visible = false
		grass_line.points = PackedVector2Array()
	if grass_highlight_line:
		grass_highlight_line.visible = false
		grass_highlight_line.points = PackedVector2Array()
	
	# 4. Optional procedural surface details (rocks, boulders, fences, signs)
	if decorations_root:
		_build_decorations()

## Re-aligns the bottom to an absolute global depth once the segment has its final position,
## so all ground segments share the exact same bottom Y. Floating platforms keep their thickness.
func align_bottom_to_global_depth(_global_bottom: float = 3500.0) -> void:
	if generated_surface_points.size() < 2 or is_floating_platform:
		return
	_apply_geometry()

const NORMAL_GRADIENT_FRACS: Array[float] = [0.0, 1.0 / 3.0, 2.0 / 3.0, 1.0]
const NORMAL_GRADIENT_COLORS: Array[Color] = [
	Color(1.04, 1.04, 0.98, 1.0), # Sunlit lush meadow grass crest
	Color(0.96, 0.92, 0.86, 1.0), # Organic root & clover transition
	Color(0.86, 0.78, 0.70, 1.0), # Upper fertile brown loam
	Color(0.76, 0.66, 0.58, 1.0), # Seamless blend into Layer A fertile soil
]

const NORMAL_SUBSOIL_ROW_DEPTHS: Array[float] = [0.0, 72.0, 155.0, 275.0, 430.0, 680.0, 3500.0]
const NORMAL_SUBSOIL_ROW_MAX_FRACS: Array[float] = [0.0, 0.08, 0.18, 0.30, 0.46, 0.72, 1.0]
const NORMAL_SUBSOIL_COLORS: Array[Color] = [
	Color(0.60, 0.46, 0.36, 1.0), # Layer A top: rich dark fertile topsoil under roots
	Color(0.76, 0.58, 0.44, 1.0), # Layer A: organic fertile earth
	Color(0.98, 0.80, 0.62, 1.0), # Layer A->B: undulating organic transition
	Color(1.16, 0.96, 0.72, 1.0), # Layer B: warm golden-sienna compacted clay
	Color(1.18, 1.04, 0.84, 1.0), # Layer C upper: lighter sandy-earth mineral subsoil
	Color(0.84, 0.72, 0.58, 1.0), # Layer C lower: deeper mineral & stone strata
	Color(0.38, 0.32, 0.28, 1.0), # Deep earth shadow floor
]
const NORMAL_SUBSOIL_WAVE_AMPS: Array[float] = [0.0, 14.0, 26.0, 36.0, 48.0, 60.0, 0.0]
const NORMAL_SUBSOIL_STRATA_VAR: Array[float] = [0.05, 0.07, 0.09, 0.10, 0.09, 0.07, 0.0]

const HELL_EXIT_BLEND_LEFT_PX: float = 360.0
const HELL_EXIT_BLEND_RIGHT_PX: float = 420.0
const HELL_EXIT_SEAM_DEPTH_PX: float = 59.0
const HELL_SUBSOIL_ROW_DEPTHS: Array[float] = [0.0, 90.0, 220.0, 420.0, 750.0, 3500.0]
const HELL_SUBSOIL_ROW_MAX_FRACS: Array[float] = [0.0, 0.12, 0.28, 0.50, 0.78, 1.0]
const HELL_SUBSOIL_GRADIENT_COLORS: Array[Color] = [
	Color(0.88, 0.76, 0.72, 1.0), # Fractured dark volcanic basalt under road crust
	Color(0.62, 0.49, 0.46, 1.0), # Cooled basalt strata
	Color(0.32, 0.24, 0.24, 1.0), # Deep volcanic bedrock strata
	Color(0.14, 0.10, 0.11, 1.0), # Cavern shadow
	Color(0.05, 0.035, 0.04, 1.0), # Near-black abyssal rock
	Color(0.02, 0.015, 0.02, 1.0), # Deep abyssal floor
]
const HELL_SUBSOIL_STRATA_VAR: Array[float] = [0.05, 0.08, 0.09, 0.07, 0.04, 0.0]

func _attach_prop_25d_grounding(spr: Sprite2D, ground_pt: Vector2, is_foliage: bool, shadow_alpha: float = 0.34) -> void:
	if not is_instance_valid(spr) or spr.texture == null:
		return
	spr.material = SegmentShadowHelper.get_shared_foliage_wind_material() if is_foliage else SegmentShadowHelper.get_shared_prop_depth_material()
	if not is_instance_valid(decorations_root):
		return
	var visual_w := float(spr.texture.get_width()) * absf(spr.scale.x)
	var shadow_w := clampf(visual_w * 0.68, 22.0, 140.0)
	var shadow_h := clampf(shadow_w * 0.22, 6.0, 26.0)
	var sh := SegmentShadowHelper.attach_shadow(
		decorations_root,
		ground_pt + Vector2(2.5, 2.0),
		shadow_w,
		shadow_h,
		shadow_alpha,
		spr.z_index - 1,
		false,
		false
	)
	if sh and not spr.get_groups().is_empty():
		sh.add_to_group(spr.get_groups()[0])

func _build_decorations() -> void:
	if not decorations_root:
		return
	for c in decorations_root.get_children():
		decorations_root.remove_child(c)
		c.queue_free()

	if not add_decorations or generated_surface_points.size() < 4:
		return

	# Transition Ramp specific iconic gateway scenery
	if segment_type == SegmentType.RAMP_NORMAL_TO_HEAVEN:
		var arch_idx := int(generated_surface_points.size() * 0.5)
		var arch_pt := generated_surface_points[arch_idx]
		var arch := Sprite2D.new()
		arch.name = "TransitionGoldenGateway"
		arch.texture = load("res://assets/environments/heaven/architecture/heaven_golden_archway.png")
		arch.scale = Vector2(0.55, 0.55)
		arch.offset = Vector2(0, -arch.texture.get_height() * 0.5)
		arch.position = arch_pt + Vector2(0, 10)
		arch.z_index = -3
		# Hide the old flat archway visual on the active steep launch ramp while keeping node compatibility
		arch.visible = (end_slope >= -0.1)
		decorations_root.add_child(arch)

		# Foreground / roadside ramp construction prop set (zero colliders)
		if end_slope < -0.1:
			# 1. Roadside launch warning sign near ramp entry
			var sign_pt := get_surface_point_and_normal_at(segment_length * 0.08)["point"] as Vector2
			var sign_spr := Sprite2D.new()
			sign_spr.name = "RampWarningSign"
			sign_spr.add_to_group("biome_normal_visual")
			sign_spr.texture = TEX_HEAVEN_RAMP_SIGN
			sign_spr.scale = Vector2(0.55, 0.55)
			sign_spr.offset = Vector2(0, -TEX_HEAVEN_RAMP_SIGN.get_height() * 0.5 + 4.0)
			sign_spr.position = sign_pt
			sign_spr.z_index = -1
			decorations_root.add_child(sign_spr)
			_attach_prop_25d_grounding(sign_spr, sign_pt, false, 0.34)

			# 2. Timber & bronze support beams supporting the rising ramp deck
			var beam_fracs: Array[float] = [0.42, 0.68, 0.92]
			for bi in range(beam_fracs.size()):
				var frac: float = beam_fracs[bi]
				var b_info := get_surface_point_and_normal_at(segment_length * frac)
				var b_pt := b_info["point"] as Vector2
				var rise_px := maxf(120.0, (generated_surface_points[0].y - b_pt.y) + 80.0)
				var beam := Sprite2D.new()
				beam.name = "RampSupportBeam_%d" % bi
				beam.add_to_group("biome_normal_visual")
				beam.texture = TEX_HEAVEN_RAMP_SUPPORT
				var tex_h := float(TEX_HEAVEN_RAMP_SUPPORT.get_height())
				var sc_y := clampf(rise_px / maxf(1.0, tex_h), 0.45, 2.2)
				beam.scale = Vector2(0.68, sc_y)
				beam.offset = Vector2(0, tex_h * 0.5)
				beam.position = b_pt + Vector2(0, visual_surface_band_depth - 6.0)
				beam.z_index = -3
				decorations_root.add_child(beam)

			# 3. Decorative chain/rope posts along the rising ramp edge
			var post_fracs: Array[float] = [0.24, 0.54, 0.84]
			for pi in range(post_fracs.size()):
				var frac: float = post_fracs[pi]
				var p_info := get_surface_point_and_normal_at(segment_length * frac)
				var p_pt := p_info["point"] as Vector2
				var p_norm := p_info["normal"] as Vector2
				var p_ang := _surface_slope_angle_from_normal(p_norm)
				var post := Sprite2D.new()
				post.name = "RampChainPost_%d" % pi
				post.add_to_group("biome_normal_visual")
				post.texture = TEX_HEAVEN_RAMP_POST
				post.scale = Vector2(0.55, 0.55)
				post.offset = Vector2(0, -TEX_HEAVEN_RAMP_POST.get_height() * 0.5 + 6.0)
				post.position = p_pt
				post.rotation = clampf(p_ang * 0.65, -0.55, 0.25)
				post.z_index = -1
				decorations_root.add_child(post)
				_attach_prop_25d_grounding(post, p_pt, false, 0.30)
		return

	if segment_type == SegmentType.RAMP_NORMAL_TO_HELL:
		var skull := Sprite2D.new()
		skull.name = "TransitionDragonSkullPortal"
		skull.visible = false
		skull.z_index = -3
		decorations_root.add_child(skull)
		return

	if segment_type == SegmentType.RAMP_HEAVEN_TO_NORMAL:
		var col_idx := int(generated_surface_points.size() * 0.3)
		var col_pt := generated_surface_points[col_idx]
		var col := Sprite2D.new()
		col.name = "ReturnPalaceColumn"
		col.texture = load("res://assets/environments/heaven/architecture/heaven_palace_column.png")
		col.scale = Vector2(0.4, 0.4)
		col.offset = Vector2(0, -col.texture.get_height() * 0.5)
		col.position = col_pt + Vector2(0, 10)
		col.z_index = -3
		decorations_root.add_child(col)

		# Visible Return Portal Gateway Arch (Phase 2.1 P0)
		var exit_arch_idx := int(generated_surface_points.size() * 0.5)
		var exit_pt := generated_surface_points[exit_arch_idx]
		var exit_arch := Sprite2D.new()
		exit_arch.name = "ReturnGoldenGateway"
		exit_arch.texture = load("res://assets/environments/heaven/architecture/heaven_golden_archway.png")
		exit_arch.scale = Vector2(0.55, 0.55)
		exit_arch.offset = Vector2(0, -exit_arch.texture.get_height() * 0.5)
		exit_arch.position = exit_pt + Vector2(0, 10)
		exit_arch.z_index = -3
		decorations_root.add_child(exit_arch)
		return

	if segment_type == SegmentType.RAMP_HELL_TO_NORMAL:
		return

	if segment_type == SegmentType.LANDSLIDE_COLLAPSE:
		_build_landslide_decorations()
		return

	if is_foreboding_runway:
		_build_foreboding_runway_decorations()
		return

	if terrain_profile and "decorations_enabled" in terrain_profile and not terrain_profile.decorations_enabled:
		return

	# Deterministic seeded placement anchored to segment position
	var seed_val := int(absf(global_position.x) + 7919)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	if theme == TerrainTheme.DESTROYED_CITY:
		_build_destroyed_city_decorations(rng)
		return

	var prof_name: String = str(terrain_profile.get("profile_name")) if terrain_profile else ""
	var is_heaven := (biome_type == 1) or prof_name.begins_with("Heaven")
	var is_hell := (biome_type == 2) or prof_name.begins_with("Hell")
	var vis_group := "biome_heaven_visual" if is_heaven else ("biome_hell_visual" if is_hell else "biome_normal_visual")

	# Five widely spaced dressing zones make the long route feel inhabited
	# without turning the driving line into a cluttered obstacle course.
	var slot_fractions: Array[float] = [
		rng.randf_range(0.12, 0.19),
		rng.randf_range(0.30, 0.38),
		rng.randf_range(0.48, 0.56),
		rng.randf_range(0.68, 0.76),
		rng.randf_range(0.86, 0.94)
	]

	for frac in slot_fractions:
		var local_x := frac * segment_length
		var pt_info := get_surface_point_and_normal_at(local_x)
		var pt: Vector2 = pt_info["point"]
		var normal: Vector2 = pt_info["normal"]
		var slope_angle := _surface_slope_angle_from_normal(normal)
		var slope_deg := absf(rad_to_deg(slope_angle))

		var is_heaven_flora := false
		if is_heaven:
			# Heaven celestial gardens, planters & flowering beds
			if slope_deg < 18.0 and rng.randf() < 0.72:
				var spr := Sprite2D.new()
				spr.z_index = -1
				spr.add_to_group(vis_group)
				var pick := rng.randf()
				if pick < 0.36:
					spr.texture = TEX_HEAVEN_PLANTER
					var sc := rng.randf_range(0.21, 0.25)
					spr.scale = Vector2(sc, sc)
					spr.offset = Vector2(0, -spr.texture.get_height() * 0.5 + 4)
				elif pick < 0.66:
					spr.texture = TEX_HEAVEN_GARDEN_BED
					var sc := rng.randf_range(0.22, 0.27)
					spr.scale = Vector2(sc, sc)
					spr.offset = Vector2(0, -spr.texture.get_height() * 0.5 + 4)
				else:
					is_heaven_flora = true
					var flower_tex: Texture2D = TEX_HEAVEN_FLOWERS[rng.randi() % TEX_HEAVEN_FLOWERS.size()]
					spr.texture = flower_tex
					spr.flip_h = rng.randf() < 0.5
					spr.modulate = Color(1.06, 1.04, 0.96, 1.0)
					var sc := rng.randf_range(0.22, 0.30) if flower_tex.get_height() > 160 else rng.randf_range(0.34, 0.44)
					spr.scale = Vector2(sc, sc)
					spr.offset = Vector2(0, -flower_tex.get_height() * 0.5 + 3)
				spr.position = pt
				spr.rotation = clampf(slope_angle * 0.25, -0.2, 0.2)
				decorations_root.add_child(spr)
				_attach_prop_25d_grounding(spr, pt, is_heaven_flora, 0.26)
		elif is_hell:
			# Dark-fantasy volcanic dressing: 2.5D volcanic obsidian/bone clusters (zero pixel art)
			var hell_choice := rng.randf()
			if hell_choice < 0.65:
				var pick_idx: int = rng.randi() % TEX_HELL_ROCKS.size()
				var rock_tex: Texture2D = TEX_HELL_ROCKS[pick_idx]
				var spr := Sprite2D.new()
				spr.add_to_group(vis_group)
				spr.texture = rock_tex
				spr.flip_h = rng.randf() < 0.5
				spr.modulate = Color(0.96, 0.91, 0.86, 1.0)
				spr.z_index = -1 # Background decorative placement, not on top of driving road
				var sc := rng.randf_range(0.24, 0.34)
				spr.scale = Vector2(sc, sc)
				spr.offset = Vector2(0, -rock_tex.get_height() * 0.5 + 3)
				spr.position = pt
				spr.rotation = clampf(slope_angle * 0.25, -0.22, 0.22)
				decorations_root.add_child(spr)
				_attach_prop_25d_grounding(spr, pt, false, 0.40)
		else:
			# Normal Land Countryside: balanced blend of flora, props, and bushes
			var choice := rng.randf()
			if slope_deg < 24.0 and choice < 0.35:
				# Countryside 2.5D signpost, mossy granite boulder, or stone cluster
				var prop_tex: Texture2D = TEX_PROPS[rng.randi() % TEX_PROPS.size()]
				var spr := Sprite2D.new()
				spr.add_to_group(vis_group)
				spr.texture = prop_tex
				spr.flip_h = rng.randf() < 0.5
				spr.z_index = -2 # Behind car and flora
				var sc := rng.randf_range(0.32, 0.44)
				spr.scale = Vector2(sc, sc)
				spr.offset = Vector2(0, -prop_tex.get_height() * 0.5 + 2)
				spr.position = pt
				# Keep upright with gentle terrain tilt
				spr.rotation = clampf(slope_angle * 0.22, -0.18, 0.18)
				decorations_root.add_child(spr)
				_attach_prop_25d_grounding(spr, pt, false, 0.36)
			elif choice < 0.70:
				# Rounded flowering bush or berry shrub
				var bush_tex: Texture2D = TEX_BUSHES[rng.randi() % TEX_BUSHES.size()]
				var spr := Sprite2D.new()
				spr.add_to_group(vis_group)
				spr.texture = bush_tex
				spr.flip_h = rng.randf() < 0.5
				spr.z_index = -1
				var sc := rng.randf_range(0.28, 0.38) if bush_tex.get_height() > 160 else rng.randf_range(0.45, 0.60)
				spr.scale = Vector2(sc, sc)
				spr.offset = Vector2(0, -bush_tex.get_height() * 0.5 + 2)
				spr.position = pt
				spr.rotation = clampf(slope_angle * 0.30, -0.25, 0.25)
				decorations_root.add_child(spr)
				_attach_prop_25d_grounding(spr, pt, true, 0.32)
			else:
				# Wild ferns, dense grass clumps, or flowering rosebushes
				var flora_tex: Texture2D = TEX_FLOWERS[rng.randi() % TEX_FLOWERS.size()]
				var spr := Sprite2D.new()
				spr.add_to_group(vis_group)
				spr.texture = flora_tex
				spr.flip_h = rng.randf() < 0.5
				spr.z_index = -1
				var sc := rng.randf_range(0.24, 0.34) if flora_tex.get_height() > 160 else rng.randf_range(0.40, 0.54)
				spr.scale = Vector2(sc, sc)
				spr.offset = Vector2(0, -flora_tex.get_height() * 0.5 + 2)
				spr.position = pt
				spr.rotation = clampf(slope_angle * 0.30, -0.25, 0.25)
				decorations_root.add_child(spr)
				_attach_prop_25d_grounding(spr, pt, true, 0.28)

func _build_destroyed_city_decorations(rng: RandomNumberGenerator) -> void:
	# 1. Ground cracks along the road surface (subtle, aligned, never a separate road)
	if rng.randf() < 0.60 and not TEX_CITY_ROADS.is_empty():
		var r_idx := rng.randi_range(2, generated_surface_points.size() - 3)
		var r_pt := generated_surface_points[r_idx]
		var r_next := generated_surface_points[r_idx + 1]
		var r_dir := (r_next - r_pt).normalized()
		var road_tex: Texture2D = TEX_CITY_ROADS[rng.randi() % TEX_CITY_ROADS.size()]
		var road_sprite := Sprite2D.new()
		road_sprite.texture = road_tex
		road_sprite.z_index = -3
		var r_scale := rng.randf_range(0.25, 0.35)
		road_sprite.scale = Vector2(r_scale, r_scale)
		road_sprite.offset = Vector2(0, -road_tex.get_height() * 0.5)
		road_sprite.position = r_pt + Vector2(0, 8)
		road_sprite.rotation = clampf(r_dir.angle() * 0.35, -0.3, 0.3)
		decorations_root.add_child(road_sprite)

	# 2. Concrete debris / boulders (crisp 2.5D stones only)
	var num_rubble := rng.randi_range(2, 3)
	for i in range(num_rubble):
		var rub_idx := rng.randi_range(2, generated_surface_points.size() - 3)
		var rub_pt := generated_surface_points[rub_idx]
		var rub_next := generated_surface_points[rub_idx + 1]
		var rub_dir := (rub_next - rub_pt).normalized()
		var rub_tex: Texture2D = TEX_CITY_RUBBLE[rng.randi() % TEX_CITY_RUBBLE.size()]
		var rub_sprite := Sprite2D.new()
		rub_sprite.texture = rub_tex
		rub_sprite.flip_h = rng.randf() < 0.5
		rub_sprite.modulate = Color(0.84, 0.78, 0.72, 1.0)
		rub_sprite.z_index = -2
		var rub_scale := rng.randf_range(0.28, 0.38)
		rub_sprite.scale = Vector2(rub_scale, rub_scale)
		rub_sprite.offset = Vector2(0, -rub_tex.get_height() * 0.45)
		rub_sprite.position = rub_pt + Vector2(0, 8)
		rub_sprite.rotation = clampf(rub_dir.angle() * 0.35, -0.3, 0.3)
		decorations_root.add_child(rub_sprite)
		_attach_prop_25d_grounding(rub_sprite, rub_pt + Vector2(0, 6), false, 0.36)

	# 3. Destroyed city props (weathered Jersey barrier & cracked granite boulders)
	if rng.randf() < 0.65 and not TEX_CITY_PROPS.is_empty():
		var p_idx := rng.randi_range(2, generated_surface_points.size() - 3)
		var p_pt := generated_surface_points[p_idx]
		var p_next := generated_surface_points[p_idx + 1]
		var p_dir := (p_next - p_pt).normalized()
		var prop_tex: Texture2D = TEX_CITY_PROPS[rng.randi() % TEX_CITY_PROPS.size()]
		var prop_sprite := Sprite2D.new()
		prop_sprite.texture = prop_tex
		prop_sprite.flip_h = rng.randf() < 0.5
		prop_sprite.z_index = -2
		var p_scale := rng.randf_range(0.32, 0.42)
		prop_sprite.scale = Vector2(p_scale, p_scale)
		prop_sprite.offset = Vector2(0, -prop_tex.get_height() * 0.5 + 2)
		prop_sprite.position = p_pt + Vector2(0, 4)
		prop_sprite.rotation = clampf(p_dir.angle() * 0.35, -0.3, 0.3)
		decorations_root.add_child(prop_sprite)
		_attach_prop_25d_grounding(prop_sprite, p_pt + Vector2(0, 4), false, 0.38)

	# 4. Small rocks & stones scattered along surface edge (compact pebbles only)
	var num_rocks := rng.randi_range(2, 4)
	for s in range(num_rocks):
		var s_idx := rng.randi_range(2, generated_surface_points.size() - 3)
		var s_pt := generated_surface_points[s_idx]
		var s_next := generated_surface_points[s_idx + 1]
		var s_dir := (s_next - s_pt).normalized()
		var rock_tex: Texture2D = TEX_CITY_ROCKS[rng.randi() % TEX_CITY_ROCKS.size()]
		var rock_sprite := Sprite2D.new()
		rock_sprite.texture = rock_tex
		rock_sprite.z_index = -1
		var s_scale := rng.randf_range(0.18, 0.28)
		rock_sprite.scale = Vector2(s_scale, s_scale)
		rock_sprite.offset = Vector2(0, -rock_tex.get_height() * 0.5)
		rock_sprite.position = s_pt + Vector2(0, 4)
		rock_sprite.rotation = clampf(s_dir.angle() * 0.4, -0.35, 0.35)
		decorations_root.add_child(rock_sprite)
		_attach_prop_25d_grounding(rock_sprite, s_pt + Vector2(0, 3), false, 0.34)

func _build_foreboding_runway_decorations() -> void:
	if generated_surface_points.size() < 4:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x) + 3313)
	for i in range(4):
		var frac: float = 0.16 + float(i) * 0.21
		var idx: int = clampi(int(float(generated_surface_points.size() - 1) * frac), 1, generated_surface_points.size() - 2)
		var pt := generated_surface_points[idx]
		var next_pt := generated_surface_points[idx + 1]
		var rock_tex: Texture2D = TEX_LANDSLIDE_ROCKS[i % TEX_LANDSLIDE_ROCKS.size()]
		var rock := Sprite2D.new()
		rock.texture = rock_tex
		rock.z_index = -1
		var sc: float = rng.randf_range(0.32, 0.54)
		rock.scale = Vector2(sc, sc)
		rock.position = pt + Vector2(0, -6.0 * sc)
		rock.rotation = (next_pt - pt).angle()
		rock.add_to_group("biome_normal_visual")
		decorations_root.add_child(rock)
		_attach_prop_25d_grounding(rock, pt, false, 0.35)

func _build_landslide_decorations() -> void:
	if generated_surface_points.size() < 4:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x) + 9011)
	for i in range(8):
		var frac: float = 0.16 + float(i) * 0.095
		var idx: int = clampi(int(float(generated_surface_points.size() - 1) * frac), 1, generated_surface_points.size() - 2)
		var pt := generated_surface_points[idx]
		var next_pt := generated_surface_points[idx + 1]
		var rock_tex: Texture2D = TEX_LANDSLIDE_ROCKS[i % TEX_LANDSLIDE_ROCKS.size()]
		var rock := Sprite2D.new()
		rock.texture = rock_tex
		rock.z_index = 2
		var sc: float = rng.randf_range(0.45, 0.85)
		rock.scale = Vector2(sc, sc)
		rock.position = pt + Vector2(rng.randf_range(-18.0, 18.0), -10.0)
		rock.rotation = (next_pt - pt).angle() + rng.randf_range(-0.4, 0.4)
		rock.add_to_group("biome_normal_visual")
		decorations_root.add_child(rock)
		_attach_prop_25d_grounding(rock, pt, false, 0.35)

	# Tumbling gravel & dust emitter along the collapsing face
	var mid_pt := generated_surface_points[int(generated_surface_points.size() * 0.42)]
	var rubble_fx := CPUParticles2D.new()
	rubble_fx.name = "LandslideRubbleParticles"
	rubble_fx.z_index = 12
	rubble_fx.position = mid_pt + Vector2(0, -40.0)
	rubble_fx.amount = 30
	rubble_fx.lifetime = 1.6
	rubble_fx.emitting = true
	rubble_fx.texture = TEX_LANDSLIDE_ROCKS[0]
	rubble_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rubble_fx.emission_rect_extents = Vector2(segment_length * 0.35, 24.0)
	rubble_fx.direction = Vector2(0.85, 0.55)
	rubble_fx.spread = 22.0
	rubble_fx.initial_velocity_min = 90.0
	rubble_fx.initial_velocity_max = 260.0
	rubble_fx.gravity = Vector2(0.0, 480.0)
	rubble_fx.angular_velocity_min = -180.0
	rubble_fx.angular_velocity_max = 180.0
	rubble_fx.scale_amount_min = 0.16
	rubble_fx.scale_amount_max = 0.44
	decorations_root.add_child(rubble_fx)
