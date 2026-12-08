class_name KeralaTerrainHelper
extends RefCounted

## KeralaTerrainHelper: Zero-seam spatial-chunked Kochi-to-Munnar road builder,
## playable Periyar 5-arch bridge, monsoon mist, and calm-pad scenery.

const BRIDGE_START_X := 66500.0
const BRIDGE_END_X := 74500.0
const BRIDGE_DECK_START_X := 67300.0
const BRIDGE_DECK_END_X := 73700.0

const Renderer = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")

class KeralaBridgeCanvas:
	extends Node2D
	var terrain_ref: IndianRoadTerrainV2 = null

	func _draw() -> void:
		if not is_instance_valid(terrain_ref):
			return
		var t := terrain_ref
		var bottom_y := t.base_y + t.bottom_depth + 400.0
		var stream_y := t.base_y + 22.0

		draw_colored_polygon(PackedVector2Array([
			Vector2(BRIDGE_START_X - 180.0, t.base_y - 60.0),
			Vector2(BRIDGE_END_X + 180.0, t.base_y - 60.0),
			Vector2(BRIDGE_END_X + 180.0, stream_y + 8.0),
			Vector2(BRIDGE_START_X - 180.0, stream_y + 8.0),
		]), Color(0.11, 0.30, 0.22, 1.0))

		draw_colored_polygon(PackedVector2Array([
			Vector2(BRIDGE_START_X - 140.0, stream_y),
			Vector2(BRIDGE_END_X + 140.0, stream_y),
			Vector2(BRIDGE_END_X + 140.0, bottom_y),
			Vector2(BRIDGE_START_X - 140.0, bottom_y),
		]), Color(0.10, 0.42, 0.52, 1.0))

		draw_colored_polygon(PackedVector2Array([
			Vector2(BRIDGE_START_X - 140.0, stream_y),
			Vector2(BRIDGE_END_X + 140.0, stream_y),
			Vector2(BRIDGE_END_X + 140.0, stream_y + 26.0),
			Vector2(BRIDGE_START_X - 140.0, stream_y + 26.0),
		]), Color(0.18, 0.60, 0.70, 0.92))

		for wx in range(int(BRIDGE_START_X) + 180, int(BRIDGE_END_X) - 180, 320):
			draw_line(Vector2(float(wx), stream_y + 11.0), Vector2(float(wx) + 125.0, stream_y + 11.0), Color(0.84, 0.96, 1.0, 0.65), 2.5, true)

		# 5 Iconic White-and-Terracotta Heritage Concrete/Stone Arches
		var col_masonry := Color(0.82, 0.79, 0.73, 1.0)
		var col_masonry_dark := Color(0.56, 0.53, 0.48, 1.0)
		var col_arch_ring := Color(0.94, 0.92, 0.87, 1.0)
		var col_parapet := Color(0.86, 0.82, 0.74, 1.0)
		var col_parapet_cap := Color(0.64, 0.34, 0.22, 1.0)

		var num_arches := 5
		var span_start := BRIDGE_START_X + 260.0
		var span_end := BRIDGE_END_X - 260.0
		var span_w := (span_end - span_start) / float(num_arches)

		for a_i in range(num_arches):
			var ax0 := span_start + float(a_i) * span_w + 40.0
			var ax1 := span_start + float(a_i + 1) * span_w - 40.0
			var arch_mid_x := (ax0 + ax1) * 0.5
			var half_w := (ax1 - ax0) * 0.5
			var crown_y := t.get_height_at(arch_mid_x) + 32.0
			var spring_y := stream_y - 8.0

			var spandrel := PackedVector2Array()
			var arc_pts := PackedVector2Array()
			var steps := 12
			for s in range(steps + 1):
				var sx := lerpf(ax0 - 6.0, ax1 + 6.0, float(s) / float(steps))
				spandrel.append(Vector2(sx, t.get_height_at(sx) + 18.0))
			for s in range(steps, -1, -1):
				var sx := lerpf(ax0, ax1, float(s) / float(steps))
				var nx := (sx - arch_mid_x) / maxf(half_w, 1.0)
				var curve := sqrt(maxf(0.0, 1.0 - nx * nx))
				var ay := lerpf(spring_y, crown_y, curve)
				spandrel.append(Vector2(sx, ay))
				arc_pts.append(Vector2(sx, ay))
			draw_colored_polygon(spandrel, col_masonry)
			if arc_pts.size() >= 2:
				draw_polyline(arc_pts, col_arch_ring, 9.0, true)

		for p_i in range(num_arches + 1):
			var px := span_start + float(p_i) * span_w
			var deck_y := t.get_height_at(px) + 18.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(px - 44.0, deck_y), Vector2(px + 44.0, deck_y),
				Vector2(px + 58.0, bottom_y), Vector2(px - 58.0, bottom_y),
			]), col_masonry_dark)
			draw_colored_polygon(PackedVector2Array([
				Vector2(px - 26.0, deck_y + 10.0), Vector2(px + 26.0, deck_y + 10.0),
				Vector2(px + 34.0, bottom_y), Vector2(px - 34.0, bottom_y),
			]), col_masonry)
			draw_rect(Rect2(px - 54.0, stream_y - 6.0, 108.0, 11.0), Color(0.76, 0.94, 0.96, 0.55))

		# Parapet + coping cornice
		var cornice := PackedVector2Array()
		var cx := BRIDGE_START_X - 40.0
		while cx <= BRIDGE_END_X + 40.0:
			cornice.append(Vector2(cx, t.get_height_at(cx) + 21.0))
			cx += 40.0
		if cornice.size() >= 2:
			draw_polyline(cornice, col_parapet_cap, 8.0, true)

		var top_rail := PackedVector2Array()
		var mid_rail := PackedVector2Array()
		var rx := BRIDGE_START_X + 60.0
		while rx <= BRIDGE_END_X - 60.0:
			var ry := t.get_height_at(rx)
			top_rail.append(Vector2(rx, ry - 24.0))
			mid_rail.append(Vector2(rx, ry - 12.0))
			var is_major := absf(fmod(rx - span_start, span_w)) < 110.0
			var pw := 16.0 if is_major else 10.0
			var ph := 32.0 if is_major else 26.0
			draw_rect(Rect2(rx - pw * 0.5, ry - ph, pw, ph), col_parapet)
			draw_rect(Rect2(rx - pw * 0.65, ry - ph - 4.0, pw * 1.3, 5.0), col_parapet_cap)
			rx += 190.0
		if top_rail.size() >= 2:
			draw_polyline(top_rail, col_parapet, 4.5, true)
			draw_polyline(mid_rail, col_parapet_cap, 3.0, true)

		# Seam-matched bridge deck asphalt ribbon
		var bridge_pts := PackedVector2Array()
		var dx := BRIDGE_START_X
		while dx <= BRIDGE_END_X + 0.5:
			bridge_pts.append(Vector2(dx, t.get_height_at(dx)))
			dx += 20.0
		if bridge_pts.size() >= 2:
			var r_dict := Renderer.build_ribbon_dict(t, "kerala", bridge_pts, PackedVector2Array(), {})
			draw_polygon(r_dict["curb_poly"], r_dict["curb_cols"])
			draw_polygon(r_dict["asphalt_poly"], r_dict["asphalt_cols"])
			draw_polygon(r_dict["sheen_poly"], r_dict["sheen_cols"])
			draw_colored_polygon(r_dict["edge_t_poly"], Color(0.96, 0.96, 0.94, 0.88))
			draw_colored_polygon(r_dict["edge_b_poly"], Color(0.92, 0.92, 0.90, 0.80))
			var d_quads: Array = r_dict["dash_quads"]
			var d_cols: Array = r_dict["dash_cols"]
			for di in range(d_quads.size()):
				draw_colored_polygon(d_quads[di], d_cols[di])

static func plan_scenery_slots(
	terrain: IndianRoadTerrainV2,
	landmark_x_positions: Array[float],
	sections: Array[Dictionary],
	warnings: Array[Dictionary],
	obs_layout: Array[Dictionary]
) -> Array[Dictionary]:
	var tex := _load_kerala_textures()
	var coconuts: Array[Texture2D] = tex["coconuts"]
	var fg_verge: Array[Texture2D] = tex["fg_verge"]
	var st := {"last_palm": -1}

	var slot_builder := func(cursor: float, win_end: float, is_slot_clear: Callable, rng: RandomNumberGenerator) -> Dictionary:
		var slots: Array[Dictionary] = []
		var pads: Array[Dictionary] = []
		var dist_m := cursor * 0.01
		var roll := rng.randf()
		var adv := 760.0

		if dist_m < 200.0:
			if roll < 0.78 and not coconuts.is_empty():
				st["last_palm"] = Renderer.pick_non_repeat(rng, coconuts.size(), int(st["last_palm"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": coconuts[int(st["last_palm"])], "h": rng.randf_range(215.0, 275.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				if tex["banana"] and rng.randf() < 0.55:
					var bx := cursor + 92.0
					if bx <= win_end + 80.0 and is_slot_clear.call(bx, 900.0):
						slots.append({"x": snappedf(bx, 1.0), "tex": tex["banana"], "h": rng.randf_range(100.0, 128.0), "z": -1})
						pads.append({"x": snappedf(bx, 1.0), "flat_half": 90.0, "ease": 75.0})
				adv = rng.randf_range(700.0, 1020.0)
			elif tex["banana"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["banana"], "h": rng.randf_range(110.0, 138.0), "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 100.0, "ease": 80.0})
				adv = rng.randf_range(680.0, 960.0)
		elif dist_m < 400.0:
			if roll < 0.38 and tex["rubber"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["rubber"], "h": rng.randf_range(200.0, 245.0), "z": -2, "flip_h": rng.randf() < 0.5})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(720.0, 1040.0)
			elif roll < 0.60 and tex["house_tharavadu"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["house_tharavadu"], "h": rng.randf_range(155.0, 185.0), "z": -3})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				adv = rng.randf_range(840.0, 1180.0)
			elif not coconuts.is_empty():
				st["last_palm"] = Renderer.pick_non_repeat(rng, coconuts.size(), int(st["last_palm"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": coconuts[int(st["last_palm"])], "h": rng.randf_range(205.0, 255.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(700.0, 1000.0)
		elif dist_m < 800.0:
			if roll < 0.72 and tex["rubber"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["rubber"], "h": rng.randf_range(195.0, 250.0), "z": -2, "flip_h": rng.randf() < 0.5})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(680.0, 960.0)
			elif dist_m < 620.0 and tex["house_tharavadu"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["house_tharavadu"], "h": 162.0, "z": -3})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				adv = rng.randf_range(840.0, 1140.0)
			elif not coconuts.is_empty():
				st["last_palm"] = Renderer.pick_non_repeat(rng, coconuts.size(), int(st["last_palm"]))
				slots.append({"x": snappedf(cursor, 1.0), "tex": coconuts[int(st["last_palm"])], "h": rng.randf_range(205.0, 248.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(700.0, 980.0)
		elif dist_m < 1200.0:
			if roll < 0.80 and tex["rubber"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["rubber"], "h": rng.randf_range(195.0, 255.0), "z": -2, "flip_h": rng.randf() < 0.5})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(640.0, 940.0)
			elif fg_verge.size() > 1:
				slots.append({"x": snappedf(cursor, 1.0), "tex": fg_verge[1], "h": rng.randf_range(65.0, 88.0), "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(620.0, 900.0)
		elif dist_m < 1400.0:
			if roll < 0.38 and tex["rubber"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["rubber"], "h": rng.randf_range(195.0, 235.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(720.0, 1020.0)
			elif roll < 0.66 and tex["banana"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["banana"], "h": rng.randf_range(108.0, 134.0), "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 100.0, "ease": 80.0})
				adv = rng.randf_range(680.0, 960.0)
			elif tex["house_cottage"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["house_cottage"], "h": rng.randf_range(148.0, 178.0), "z": -3})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				adv = rng.randf_range(840.0, 1140.0)
		else:
			if roll < 0.56 and tex["tea_bush"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["tea_bush"], "h": rng.randf_range(74.0, 96.0), "z": -1, "flip_h": rng.randf() < 0.5})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 105.0, "ease": 85.0})
				if tex["rubber"] and rng.randf() < 0.45:
					var ex := cursor + 115.0
					if ex <= win_end + 90.0 and is_slot_clear.call(ex, 900.0):
						slots.append({"x": snappedf(ex, 1.0), "tex": tex["rubber"], "h": rng.randf_range(215.0, 265.0), "z": -3})
						pads.append({"x": snappedf(ex, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(600.0, 880.0)
			elif roll < 0.84 and tex["rubber"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["rubber"], "h": rng.randf_range(220.0, 275.0), "z": -2, "flip_h": rng.randf() < 0.5})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(680.0, 980.0)
			elif tex["house_cottage"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["house_cottage"], "h": rng.randf_range(150.0, 180.0), "z": -3})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				adv = rng.randf_range(840.0, 1140.0)

		return {"slots": slots, "pads": pads, "advance": adv}

	return Renderer.plan_scenery_slots(
		terrain, BRIDGE_START_X, BRIDGE_END_X, landmark_x_positions, sections, warnings, obs_layout,
		20261129, "_kerala_scenery_slots", slot_builder, {"end_margin_px": 1700.0}
	)

static func spawn_kerala_scenery(terrain: IndianRoadTerrainV2, landmark_x_positions: Array[float]) -> void:
	var ctx := Renderer.spawn_chunked_world(
		terrain, "kerala", "kerala", landmark_x_positions, BRIDGE_START_X, BRIDGE_END_X,
		{
			"prop_chunk_prefix": "KeralaPropChunk",
			"rock_step": 310.0,
			"stone_dark_col": Color(0.28, 0.17, 0.10, 0.88),
			"stone_light_col": Color(0.46, 0.30, 0.19, 0.72),
			"rain_sheen_min_m": 1400.0,
			"rain_sheen_max_m": 1800.0,
		}
	)
	if ctx.is_empty():
		return
	var get_prop_chunk: Callable = ctx["get_prop_chunk"]

	var bridge_canvas := KeralaBridgeCanvas.new()
	bridge_canvas.name = "NeriamangalamBridgeCanvas"
	bridge_canvas.terrain_ref = terrain
	terrain.road_canvas.add_child(bridge_canvas)
	terrain.set_meta("_kerala_bridge_canvas", bridge_canvas)

	_spawn_waterfall_mist(get_prop_chunk.call(89500.0), 89500.0, terrain.get_height_at(89500.0) - 55.0, 1.0)
	_spawn_waterfall_mist(get_prop_chunk.call(109500.0), 109500.0, terrain.get_height_at(109500.0) - 65.0, 1.25)

	for mx in range(143500, 177500, 4200):
		var mxf := float(mx)
		_spawn_mountain_mist_patch(get_prop_chunk.call(mxf), mxf, terrain.get_height_at(mxf) - 105.0)

	var tex := _load_kerala_textures()
	Renderer.spawn_foreground_verge(terrain, get_prop_chunk, tex["fg_verge"], 20261129, 360.0, Vector2(460.0, 760.0), Vector2(38.0, 52.0), BRIDGE_START_X, BRIDGE_END_X)
	update_visible_chunks(terrain, 0.0)

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	Renderer.finalize_pickup_chunks(terrain, "kerala")

static func update_visible_chunks(terrain: IndianRoadTerrainV2, cam_x: float) -> void:
	Renderer.update_visible_chunks(terrain, cam_x, "kerala", "_kerala_bridge_canvas", BRIDGE_START_X, BRIDGE_END_X)

static func draw_kerala_world(_terrain: IndianRoadTerrainV2) -> void:
	pass

static func _load_kerala_textures() -> Dictionary:
	const KERALA_PROPS := "res://assets/backgrounds/kerala/props/"
	return {
		"coconuts": Renderer.load_list([KERALA_PROPS + "tree_coconut_palm.png"]),
		"rubber": Renderer.load_tex(KERALA_PROPS + "tree_tropical_jungle.png"),
		"banana": Renderer.load_tex(KERALA_PROPS + "tree_banana_cluster.png"),
		"tea_bush": Renderer.load_tex(KERALA_PROPS + "bush_tea_row.png"),
		"house_tharavadu": Renderer.load_tex(KERALA_PROPS + "house_kerala_tharavadu.png"),
		"house_cottage": Renderer.load_tex(KERALA_PROPS + "house_coastal_kerala.png"),
		"fg_verge": Renderer.load_list([KERALA_PROPS + "fg_fern_tuft.png", KERALA_PROPS + "fg_wet_boulders.png"]),
	}

static func _spawn_waterfall_mist(parent: Node2D, pos_x: float, pos_y: float, scale_mult: float) -> void:
	var mist := CPUParticles2D.new()
	mist.texture = Renderer.get_soft_glow_texture()
	mist.position = Vector2(pos_x, pos_y)
	mist.z_index = -1
	mist.amount = int(round(18.0 * scale_mult))
	mist.lifetime = 1.65
	mist.preprocess = 1.0
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(95.0 * scale_mult, 40.0 * scale_mult)
	mist.direction = Vector2(-0.15, -1.0)
	mist.spread = 58.0
	mist.initial_velocity_min = 18.0
	mist.initial_velocity_max = 46.0
	mist.gravity = Vector2(0.0, 12.0)
	mist.scale_amount_min = 0.7 * scale_mult
	mist.scale_amount_max = 1.5 * scale_mult
	mist.color = Color(0.94, 0.99, 1.0, 0.42)
	parent.add_child(mist)

static func _spawn_mountain_mist_patch(parent: Node2D, pos_x: float, pos_y: float) -> void:
	var fog := CPUParticles2D.new()
	fog.texture = Renderer.get_soft_glow_texture()
	fog.position = Vector2(pos_x, pos_y)
	fog.z_index = -1
	fog.amount = 10
	fog.lifetime = 3.2
	fog.preprocess = 1.5
	fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fog.emission_rect_extents = Vector2(280.0, 48.0)
	fog.direction = Vector2(-1.0, -0.08)
	fog.spread = 22.0
	fog.initial_velocity_min = 14.0
	fog.initial_velocity_max = 28.0
	fog.gravity = Vector2.ZERO
	fog.scale_amount_min = 1.4
	fog.scale_amount_max = 2.6
	fog.color = Color(0.96, 0.99, 1.0, 0.20)
	parent.add_child(fog)
