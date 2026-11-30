class_name GujaratTerrainHelper
extends RefCounted

## GujaratTerrainHelper: High-performance spatial-chunked Gujarat terrain builder.
## Uses 4000px chunks with O(1) active-window culling — same proven pattern as
## KeralaTerrainHelper, RajasthanTerrainHelper, TelanganaTerrainHelper.
## Covers the full 1150m (115,000px) Ahmedabad → Rann of Kutch route.

const CHUNK_WIDTH := 4000.0
const MIN_WORLD_X := -1200.0

## ── Zone boundaries (px = metres × 100) ───────────────────────────────────
const ZONE_AHMEDABAD_END_PX   := 28000.0   # 0–280m
const ZONE_SAURASHTRA_END_PX  := 56000.0   # 280–560m
const ZONE_KUTCH_END_PX       := 82000.0   # 560–820m
const ZONE_FLAMINGO_END_PX    := 100000.0  # 820–1000m
# 1000m–1150m = White Desert

## ── Inner chunk class ──────────────────────────────────────────────────────
class GujaratRoadChunk:
	extends Node2D

	var poly_deep:   PackedVector2Array
	var poly_mid:    PackedVector2Array
	var poly_top:    PackedVector2Array
	var poly_soil:   PackedVector2Array
	var top_col:     Color
	var mid_col:     Color
	var deep_col:    Color
	var soil_col:    Color
	var curb_pts:    PackedVector2Array
	var asphalt_pts: PackedVector2Array
	var sheen_pts:   PackedVector2Array
	var edge_top_pts: PackedVector2Array
	var edge_bot_pts: PackedVector2Array
	var dash_segments: PackedVector2Array
	var salt_crystals: Array[PackedVector2Array] = []
	var speed_breakers: Array[float] = []
	var terrain_ref: IndianRoadTerrainV2 = null

	func _draw() -> void:
		if poly_deep.size() >= 3:
			draw_colored_polygon(poly_deep, deep_col)
		if poly_mid.size() >= 3:
			draw_colored_polygon(poly_mid, mid_col)
		if poly_top.size() >= 3:
			draw_colored_polygon(poly_top, top_col)
		if poly_soil.size() >= 3:
			draw_colored_polygon(poly_soil, soil_col)

		# Salt crystal surface texture (Rann zone)
		for sc in salt_crystals:
			if sc.size() >= 3:
				draw_colored_polygon(sc, Color(0.97, 0.97, 0.96, 0.75))

		if curb_pts.size() >= 2:
			draw_polyline(curb_pts, Color(0.76, 0.74, 0.70, 1.0), 24.0, true)
		if asphalt_pts.size() >= 2 and terrain_ref:
			draw_polyline(asphalt_pts, terrain_ref.road_surface_color, 20.0, true)
		if sheen_pts.size() >= 2 and terrain_ref:
			draw_polyline(sheen_pts, terrain_ref.road_surface_color.lightened(0.08), 4.0, true)
		if edge_top_pts.size() >= 2:
			draw_polyline(edge_top_pts, Color(0.95, 0.94, 0.90, 0.85), 2.0, true)
		if edge_bot_pts.size() >= 2:
			draw_polyline(edge_bot_pts, Color(0.90, 0.89, 0.85, 0.75), 2.0, true)
		if dash_segments.size() >= 2 and terrain_ref:
			draw_multiline(dash_segments, terrain_ref.stripe_color, 2.6, true)

		if terrain_ref:
			for sb_x in speed_breakers:
				for off: float in [-14.0, -7.0, 0.0, 7.0, 14.0]:
					var px := sb_x + off
					var py := terrain_ref.get_height_at(px)
					draw_line(Vector2(px, py + 1.0), Vector2(px, py + 18.0), Color(1.0, 0.86, 0.18, 0.95), 3.0)

## ── Public API: build all chunks ───────────────────────────────────────────
static func build_road_chunks(terrain: IndianRoadTerrainV2) -> void:
	if not is_instance_valid(terrain) or not is_instance_valid(terrain.road_canvas) or not is_instance_valid(terrain.props_container):
		return
	for rc in terrain.road_canvas.get_children():
		rc.queue_free()

	var total_px: float = terrain.total_length_px
	var bottom_y: float = terrain.base_y + terrain.bottom_depth
	var road_chunks: Array[GujaratRoadChunk] = []
	var prop_chunks: Array[Node2D] = []

	var chunk_x := MIN_WORLD_X
	var c_idx := 0
	while chunk_x < total_px + 1200.0:
		var end_x := minf(chunk_x + CHUNK_WIDTH, total_px + 1200.0)
		var chunk := _build_chunk(terrain, chunk_x, end_x, bottom_y)
		chunk.name = "GujaratRoadChunk_%02d" % c_idx
		terrain.road_canvas.add_child(chunk)
		road_chunks.append(chunk)

		var pc := Node2D.new()
		pc.name = "GujaratPropChunk_%02d" % c_idx
		terrain.props_container.add_child(pc)
		prop_chunks.append(pc)

		chunk_x += CHUNK_WIDTH
		c_idx += 1

	terrain.set_meta("_gj_road_chunks", road_chunks)
	terrain.set_meta("_gj_prop_chunks", prop_chunks)
	terrain.set_meta("_gj_last_chunk", -999)

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	if not terrain.has_meta("_gj_prop_chunks") or not is_instance_valid(terrain.props_container):
		return
	var prop_chunks: Array = terrain.get_meta("_gj_prop_chunks")
	if prop_chunks.is_empty():
		return

	var to_move: Array[Node2D] = []
	for child in terrain.props_container.get_children():
		if child is Coin or child is FuelPickup or child is Sprite2D:
			to_move.append(child)

	for item in to_move:
		var idx := clampi(int(floorf((item.global_position.x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, prop_chunks.size() - 1)
		var target_chunk: Node2D = prop_chunks[idx]
		var saved_pos := item.position
		terrain.props_container.remove_child(item)
		target_chunk.add_child(item)
		item.position = saved_pos

	terrain.set_meta("_gj_last_chunk", -999)
	update_visible_chunks(terrain, 0.0)

static func update_visible_chunks(terrain: IndianRoadTerrainV2, camera_x: float) -> void:
	if not is_instance_valid(terrain) or not terrain.has_meta("_gj_road_chunks"):
		return
	var road_chunks: Array = terrain.get_meta("_gj_road_chunks")
	var prop_chunks: Array = terrain.get_meta("_gj_prop_chunks")
	var num_chunks := road_chunks.size()
	if num_chunks == 0:
		return

	var center_chunk := clampi(int(floorf((camera_x - MIN_WORLD_X) / CHUNK_WIDTH)), 0, num_chunks - 1)
	var last_chunk := int(terrain.get_meta("_gj_last_chunk", -999))
	if center_chunk == last_chunk:
		return
	terrain.set_meta("_gj_last_chunk", center_chunk)

	var min_c := maxi(0, center_chunk - 1)
	var max_c := mini(num_chunks - 1, center_chunk + 1)

	for i in range(num_chunks):
		var active := (i >= min_c and i <= max_c)
		var rc: Node2D = road_chunks[i]
		if is_instance_valid(rc) and rc.visible != active:
			rc.visible = active
		var pc: Node2D = prop_chunks[i]
		if is_instance_valid(pc):
			if pc.visible != active:
				pc.visible = active
			var pmode := Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
			if pc.process_mode != pmode:
				pc.process_mode = pmode

static func draw_gujarat_world(_terrain: IndianRoadTerrainV2) -> void:
	# Batched geometry lives inside spatial GujaratRoadChunk nodes under RoadCanvas.
	pass

## ── Private: build a single chunk ─────────────────────────────────────────
static func _build_chunk(
		terrain: IndianRoadTerrainV2,
		start_x: float,
		end_x: float,
		bottom_y: float) -> GujaratRoadChunk:

	var chunk := GujaratRoadChunk.new()
	chunk.terrain_ref = terrain
	chunk.position = Vector2(start_x, 0.0)
	chunk.z_index = -4

	# Determine zone for colour tinting
	var mid_x := (start_x + end_x) * 0.5
	var is_rann := (mid_x >= ZONE_FLAMINGO_END_PX)
	var is_kutch := (mid_x >= ZONE_SAURASHTRA_END_PX and not is_rann)
	var is_saurashtra := (mid_x >= ZONE_AHMEDABAD_END_PX and not is_kutch and not is_rann)

	# Zone-tuned soil colours
	if is_rann:
		chunk.deep_col = Color(0.88, 0.86, 0.80, 1.0)  # White salt flat
		chunk.mid_col  = Color(0.82, 0.80, 0.74, 1.0)
		chunk.top_col  = Color(0.90, 0.88, 0.84, 1.0)
		chunk.soil_col = Color(0.85, 0.83, 0.78, 0.90)
	elif is_kutch:
		chunk.deep_col = Color(0.60, 0.50, 0.38, 1.0)  # Dry rocky clay
		chunk.mid_col  = Color(0.70, 0.59, 0.44, 1.0)
		chunk.top_col  = Color(0.75, 0.64, 0.48, 1.0)
		chunk.soil_col = Color(0.68, 0.57, 0.42, 0.90)
	elif is_saurashtra:
		chunk.deep_col = Color(0.55, 0.42, 0.28, 1.0)  # Earthy brown savanna
		chunk.mid_col  = Color(0.65, 0.51, 0.34, 1.0)
		chunk.top_col  = Color(0.72, 0.58, 0.40, 1.0)
		chunk.soil_col = Color(0.62, 0.49, 0.33, 0.90)
	else:
		chunk.deep_col = Color(0.48, 0.38, 0.26, 1.0)  # Ahmedabad warm urban earth
		chunk.mid_col  = Color(0.58, 0.46, 0.32, 1.0)
		chunk.top_col  = Color(0.65, 0.52, 0.37, 1.0)
		chunk.soil_col = Color(0.56, 0.44, 0.30, 0.90)

	# Sample road points inside this chunk's local coordinate space
	var local_pts: PackedVector2Array = PackedVector2Array()
	var step := 80.0
	var sx := start_x
	while sx <= end_x + step:
		var world_y := terrain.get_height_at(sx)
		local_pts.append(Vector2(sx - start_x, world_y))
		sx += step

	if local_pts.size() < 2:
		return chunk

	# Deep earth fill
	var poly_d := PackedVector2Array()
	poly_d.append_array(local_pts)
	poly_d.append(Vector2(local_pts[local_pts.size()-1].x, bottom_y))
	poly_d.append(Vector2(local_pts[0].x, bottom_y))
	chunk.poly_deep = poly_d

	# Mid earth layer (20px above deep)
	var poly_m := PackedVector2Array()
	for p in local_pts:
		poly_m.append(p)
	for i in range(local_pts.size() - 1, -1, -1):
		poly_m.append(Vector2(local_pts[i].x, minf(local_pts[i].y + 40.0, bottom_y)))
	chunk.poly_mid = poly_m

	# Surface soil shoulder
	var poly_t := PackedVector2Array()
	poly_t.append_array(local_pts)
	for i in range(local_pts.size() - 1, -1, -1):
		var wave := cos(local_pts[i].x * 0.007) * 7.0
		poly_t.append(Vector2(local_pts[i].x, minf(local_pts[i].y + 55.0 + wave, bottom_y)))
	chunk.poly_top = poly_t
	chunk.poly_soil = poly_t  # re-use same outline, painted with soil_col

	# Salt crystals for Rann zone (decorative surface texture)
	if is_rann:
		var rock_step := 220.0
		var rx := ceilf(start_x / rock_step) * rock_step
		while rx < end_x - 80.0:
			var base_ry := terrain.get_height_at(rx)
			var sv := absf(sin(rx * 0.0231))
			var sc_poly := PackedVector2Array([
				Vector2(rx - start_x + 6.0 * sv,       base_ry + 68.0 + sv * 18.0),
				Vector2(rx - start_x + 14.0 + sv*8.0,  base_ry + 60.0),
				Vector2(rx - start_x + 22.0 + sv*4.0,  base_ry + 68.0 + sv * 14.0),
				Vector2(rx - start_x + 14.0,            base_ry + 76.0 + sv * 10.0),
			])
			chunk.salt_crystals.append(sc_poly)
			rx += rock_step

	# Road surface layers
	var curb  := PackedVector2Array()
	var asph  := PackedVector2Array()
	var sheen := PackedVector2Array()
	var etop  := PackedVector2Array()
	var ebot  := PackedVector2Array()

	for p in local_pts:
		curb.append(p)
		asph.append(p)
		sheen.append(Vector2(p.x, p.y - 1.5))
		etop.append(Vector2(p.x, p.y - 10.0))
		ebot.append(Vector2(p.x, p.y + 10.0))

	chunk.curb_pts    = curb
	chunk.asphalt_pts = asph
	chunk.sheen_pts   = sheen
	chunk.edge_top_pts = etop
	chunk.edge_bot_pts = ebot

	# Centre-line dashes (every 220px, 90px long)
	var dash_arr := PackedVector2Array()
	var dx := ceilf((start_x) / 220.0) * 220.0
	while dx < end_x - 110.0:
		var dy := terrain.get_height_at(dx)
		dash_arr.append(Vector2(dx - start_x,        dy - 0.5))
		dash_arr.append(Vector2(dx - start_x + 90.0, dy - 0.5))
		dx += 220.0
	chunk.dash_segments = dash_arr

	# Speed breakers (positions are world-x; chunk draws in local space)
	for sb_x in terrain.speed_breaker_x_positions:
		if sb_x >= start_x and sb_x < end_x:
			chunk.speed_breakers.append(sb_x - start_x)

	return chunk
