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
		var bottom_y := t.base_y + t.bottom_depth + 420.0
		var stream_y := t.base_y + 24.0
		var water_l := BRIDGE_START_X + 6.0
		var water_r := BRIDGE_END_X - 6.0

		# 1. Realistic Multi-Depth Periyar River (smooth surface -> emerald mid -> deep indigo-teal bed)
		var col_surf := Color(0.16, 0.56, 0.62, 1.0)
		var col_mid := Color(0.08, 0.34, 0.42, 1.0)
		var col_deep := Color(0.03, 0.14, 0.21, 1.0)
		draw_polygon(
			PackedVector2Array([
				Vector2(water_l, stream_y),
				Vector2(water_r, stream_y),
				Vector2(water_r, stream_y + 150.0),
				Vector2(water_l, stream_y + 150.0),
			]),
			PackedColorArray([col_surf, col_surf, col_mid, col_mid])
		)
		draw_polygon(
			PackedVector2Array([
				Vector2(water_l, stream_y + 149.0),
				Vector2(water_r, stream_y + 149.0),
				Vector2(water_r, bottom_y),
				Vector2(water_l, bottom_y),
			]),
			PackedColorArray([col_mid, col_mid, col_deep, col_deep])
		)
		# Soft sunlit current bands & subtle water surface sheen
		for band_i in range(3):
			var by0 := stream_y + 4.0 + float(band_i) * 16.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(water_l, by0), Vector2(water_r, by0),
				Vector2(water_r, by0 + 6.0), Vector2(water_l, by0 + 6.0),
			]), Color(0.62, 0.88, 0.90, 0.16 - float(band_i) * 0.04))

		# 2. Riverbank stone embankment & tapered bridge abutments (eliminates hard cliff cut at ends)
		for ab_side: float in [-1.0, 1.0]:
			var ab_x := BRIDGE_START_X + 40.0 if ab_side < 0.0 else BRIDGE_END_X - 40.0
			var ab_y := t.get_height_at(ab_x) + 12.0
			var out_x := ab_x + ab_side * 250.0
			draw_polygon(
				PackedVector2Array([
					Vector2(out_x, t.get_height_at(clampf(out_x, 0.0, t.total_length_px)) + 10.0),
					Vector2(ab_x, ab_y),
					Vector2(ab_x - ab_side * 95.0, bottom_y),
					Vector2(out_x, bottom_y),
				]),
				PackedColorArray([
					Color(0.28, 0.25, 0.21, 1.0),
					Color(0.36, 0.33, 0.29, 1.0),
					Color(0.14, 0.13, 0.12, 1.0),
					Color(0.18, 0.16, 0.14, 1.0),
				])
			)
			# Mossy shoreline granite boulders nestled at abutment waterline (faceted polygons)
			for b_i in range(4):
				var bx := ab_x - ab_side * float(b_i * 44)
				var by := stream_y + 6.0 + float(b_i) * 8.0
				var rx := 22.0 - float(b_i) * 2.5
				var ry := rx * 0.62
				draw_colored_polygon(PackedVector2Array([
					Vector2(bx - rx, by + 2.0), Vector2(bx - rx * 0.72, by - ry * 0.75),
					Vector2(bx - rx * 0.12, by - ry), Vector2(bx + rx * 0.68, by - ry * 0.68),
					Vector2(bx + rx, by + 2.0),
				]), Color(0.28, 0.30, 0.26, 0.94))
				draw_colored_polygon(PackedVector2Array([
					Vector2(bx - rx * 0.68, by - ry * 0.72), Vector2(bx - rx * 0.12, by - ry),
					Vector2(bx + rx * 0.36, by - ry * 0.52), Vector2(bx - rx * 0.22, by - ry * 0.24),
				]), Color(0.42, 0.48, 0.36, 0.88))

		# 3. 2.5D Realistic Periyar Timber Bridge (Seasoned Teak Piers, X-Bracing, Iron Gussets, Planked Deck & Wooden Railings)
		var col_wood_hi := Color(0.68, 0.45, 0.23, 1.0)
		var col_wood_lit := Color(0.56, 0.36, 0.17, 1.0)
		var col_wood_mid := Color(0.42, 0.26, 0.12, 1.0)
		var col_wood_dark := Color(0.25, 0.15, 0.07, 1.0)
		var col_wood_rear := Color(0.18, 0.11, 0.06, 0.96)
		var col_iron := Color(0.20, 0.22, 0.25, 0.98)
		var col_bolt := Color(0.58, 0.62, 0.68, 0.95)

		var num_bays := 8
		var span_start := BRIDGE_START_X + 180.0
		var span_end := BRIDGE_END_X - 180.0
		var span_w := (span_end - span_start) / float(num_bays)

		# Water surface reflections under each timber bay
		for b_i in range(num_bays):
			var bx0 := span_start + float(b_i) * span_w + 18.0
			var bx1 := span_start + float(b_i + 1) * span_w - 18.0
			var deck_y0 := t.get_height_at(bx0) + 18.0
			var deck_y1 := t.get_height_at(bx1) + 18.0
			var knee_y := stream_y - 26.0

			# Diagonal timber knee-braces supporting longitudinal stringer beam
			var mid_x := (bx0 + bx1) * 0.5
			var mid_y := t.get_height_at(mid_x) + 26.0
			draw_line(Vector2(bx0 + 6.0, deck_y0 + 28.0), Vector2(mid_x, mid_y), col_wood_dark, 11.0, true)
			draw_line(Vector2(bx0 + 6.0, deck_y0 + 26.0), Vector2(mid_x, mid_y - 2.0), col_wood_mid, 7.5, true)
			draw_line(Vector2(bx1 - 6.0, deck_y1 + 28.0), Vector2(mid_x, mid_y), col_wood_dark, 11.0, true)
			draw_line(Vector2(bx1 - 6.0, deck_y1 + 26.0), Vector2(mid_x, mid_y - 2.0), col_wood_mid, 7.5, true)
			# Center iron king-post tie bracket
			draw_rect(Rect2(mid_x - 8.0, mid_y - 10.0, 16.0, 18.0), col_iron)
			draw_circle(Vector2(mid_x, mid_y - 2.0), 2.5, col_bolt)

			# Soft reflection on river beneath bay
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx0, knee_y + 28.0), Vector2(bx1, knee_y + 28.0),
				Vector2(bx1 - 18.0, stream_y + 88.0), Vector2(bx0 + 18.0, stream_y + 88.0),
			]), Color(0.04, 0.12, 0.15, 0.22))

		# Timber Trestle Bents (Twin wooden pilings, X-brace timbers, iron straps & damp moss waterline)
		for p_i in range(num_bays + 1):
			var px := span_start + float(p_i) * span_w
			var deck_y := t.get_height_at(px) + 18.0

			# Submerged timber piling reflections in Periyar river
			for leg_off: float in [-18.0, 18.0]:
				var lx: float = px + leg_off
				draw_polygon(
					PackedVector2Array([
						Vector2(lx - 9.0, stream_y), Vector2(lx + 9.0, stream_y),
						Vector2(lx + 14.0, bottom_y), Vector2(lx - 14.0, bottom_y),
					]),
					PackedColorArray([
						Color(0.16, 0.14, 0.11, 0.90), Color(0.11, 0.10, 0.09, 0.90),
						Color(0.04, 0.08, 0.10, 0.95), Color(0.04, 0.08, 0.10, 0.95),
					])
				)

			# Rear shadowed timber pile for 2.5D thickness
			draw_rect(Rect2(px + 10.0, deck_y + 6.0, 17.0, maxf(24.0, stream_y - deck_y)), col_wood_rear)

			# X-bracing diagonal timbers connecting left & right bent piles
			var brace_top := deck_y + 22.0
			var brace_bot := stream_y - 12.0
			if brace_bot > brace_top + 18.0:
				draw_line(Vector2(px - 20.0, brace_top), Vector2(px + 20.0, brace_bot), col_wood_dark, 8.5, true)
				draw_line(Vector2(px - 20.0, brace_top - 1.5), Vector2(px + 20.0, brace_bot - 1.5), col_wood_mid, 5.0, true)
				draw_line(Vector2(px + 20.0, brace_top), Vector2(px - 20.0, brace_bot), col_wood_dark, 8.5, true)
				draw_line(Vector2(px + 20.0, brace_top - 1.5), Vector2(px - 20.0, brace_bot - 1.5), col_wood_lit, 5.0, true)

			# Front sunlit twin timber piles (lit left face, shaded right face + grain)
			for leg_off: float in [-19.0, 14.0]:
				var lx: float = px + leg_off
				var pile_h := maxf(24.0, stream_y - deck_y + 6.0)
				draw_rect(Rect2(lx - 9.0, deck_y + 4.0, 18.0, pile_h), col_wood_mid)
				draw_rect(Rect2(lx - 9.0, deck_y + 4.0, 7.0, pile_h), col_wood_lit)
				draw_rect(Rect2(lx + 4.0, deck_y + 4.0, 5.0, pile_h), col_wood_dark)
				draw_line(Vector2(lx - 3.0, deck_y + 12.0), Vector2(lx - 3.0, deck_y + pile_h - 14.0), Color(0.28, 0.17, 0.08, 0.45), 1.4)
				# Wet moss/algae collar near waterline
				draw_rect(Rect2(lx - 10.0, stream_y - 11.0, 20.0, 12.0), Color(0.18, 0.28, 0.16, 0.80))

			# Heavy horizontal timber cap beam & iron gusset bracket
			draw_rect(Rect2(px - 34.0, deck_y + 4.0, 68.0, 15.0), col_wood_dark)
			draw_rect(Rect2(px - 34.0, deck_y + 4.0, 68.0, 5.0), col_wood_hi)
			draw_rect(Rect2(px - 30.0, deck_y + 7.0, 10.0, 10.0), col_iron)
			draw_rect(Rect2(px + 20.0, deck_y + 7.0, 10.0, 10.0), col_iron)
			draw_circle(Vector2(px - 25.0, deck_y + 12.0), 1.8, col_bolt)
			draw_circle(Vector2(px + 25.0, deck_y + 12.0), 1.8, col_bolt)
			draw_rect(Rect2(px - 38.0, stream_y - 3.0, 76.0, 6.0), Color(0.84, 0.96, 0.98, 0.56))

		# Rippling surface sun glints across Periyar River
		for wx in range(int(water_l) + 90, int(water_r) - 90, 210):
			var wob := sin(float(wx) * 0.019) * 4.0
			draw_line(Vector2(float(wx), stream_y + 10.0 + wob), Vector2(float(wx) + 88.0, stream_y + 10.0 + wob), Color(0.88, 0.97, 1.0, 0.48), 2.2, true)
			draw_line(Vector2(float(wx) + 35.0, stream_y + 24.0 - wob * 0.5), Vector2(float(wx) + 102.0, stream_y + 24.0 - wob * 0.5), Color(0.75, 0.92, 0.95, 0.28), 1.6, true)

		# Heavy longitudinal timber girder & under-deck AO shadow line
		var girder_top := PackedVector2Array()
		var girder_hi := PackedVector2Array()
		var shadow_line := PackedVector2Array()
		var cx := BRIDGE_START_X - 30.0
		while cx <= BRIDGE_END_X + 30.0:
			var cy := t.get_height_at(cx)
			girder_hi.append(Vector2(cx, cy + 16.0))
			girder_top.append(Vector2(cx, cy + 22.0))
			shadow_line.append(Vector2(cx, cy + 31.0))
			cx += 40.0
		if girder_top.size() >= 2:
			draw_polyline(shadow_line, Color(0.08, 0.09, 0.11, 0.46), 7.5, true)
			draw_polyline(girder_top, col_wood_dark, 15.0, true)
			draw_polyline(girder_hi, col_wood_lit, 6.0, true)

		# 2.5D Wooden Safety Railings (Chamfered Timber Posts & Double Wood Rails)
		var top_rail_hi := PackedVector2Array()
		var top_rail := PackedVector2Array()
		var mid_rail := PackedVector2Array()
		var rx := BRIDGE_START_X + 35.0
		while rx <= BRIDGE_END_X - 35.0:
			var ry := t.get_height_at(rx)
			top_rail.append(Vector2(rx, ry - 27.0))
			top_rail_hi.append(Vector2(rx, ry - 29.0))
			mid_rail.append(Vector2(rx, ry - 13.0))
			var is_major := absf(fmod(rx - span_start, span_w)) < 110.0
			var pw := 14.0 if is_major else 9.0
			var ph := 34.0 if is_major else 29.0
			draw_rect(Rect2(rx - pw * 0.5, ry - ph, pw, ph), col_wood_mid)
			draw_rect(Rect2(rx - pw * 0.5, ry - ph, pw * 0.48, ph), col_wood_hi)
			draw_rect(Rect2(rx + pw * 0.15, ry - ph, pw * 0.35, ph), col_wood_dark)
			draw_rect(Rect2(rx - pw * 0.65, ry - ph - 4.0, pw * 1.3, 5.0), col_wood_hi)
			rx += 165.0
		if top_rail.size() >= 2:
			draw_polyline(top_rail, col_wood_dark, 7.0, true)
			draw_polyline(top_rail, col_wood_mid, 5.0, true)
			draw_polyline(top_rail_hi, col_wood_hi, 2.2, true)
			draw_polyline(mid_rail, col_wood_lit, 4.0, true)

		# Seamless Planked Timber Bridge Deck Surface matching t.get_height_at(x)
		var bridge_pts := PackedVector2Array()
		var dx := BRIDGE_START_X
		while dx <= BRIDGE_END_X + 0.5:
			bridge_pts.append(Vector2(dx, t.get_height_at(dx)))
			dx += 20.0
		if bridge_pts.size() >= 2:
			var r_dict := Renderer.build_ribbon_dict(t, "kerala", bridge_pts, PackedVector2Array(), {})
			draw_polygon(r_dict["curb_poly"], r_dict["curb_cols"])
			var deck_n := bridge_pts.size()
			var deck_poly := PackedVector2Array()
			var deck_cols := PackedColorArray()
			for i in range(deck_n):
				deck_poly.append(Vector2(bridge_pts[i].x, bridge_pts[i].y - 1.5))
				deck_cols.append(col_wood_hi)
			for i in range(deck_n - 1, -1, -1):
				deck_poly.append(Vector2(bridge_pts[i].x, bridge_pts[i].y + 15.0))
				deck_cols.append(col_wood_dark)
			draw_polygon(deck_poly, deck_cols)
			# Individual transverse deck plank seams, grain highlights & wheel-track sheen
			var pk_x := BRIDGE_START_X + 18.0
			var pk_i := 0
			while pk_x < BRIDGE_END_X - 18.0:
				var y0 := t.get_height_at(pk_x - 8.0)
				var y1 := t.get_height_at(pk_x + 8.0)
				var p_col := col_wood_lit if (pk_i % 3 == 0) else (col_wood_mid if (pk_i % 3 == 1) else col_wood_hi.darkened(0.12))
				draw_colored_polygon(PackedVector2Array([
					Vector2(pk_x - 7.5, y0 - 1.0), Vector2(pk_x + 7.5, y1 - 1.0),
					Vector2(pk_x + 7.5, y1 + 12.0), Vector2(pk_x - 7.5, y0 + 12.0),
				]), p_col)
				draw_line(Vector2(pk_x + 8.0, y1 - 1.0), Vector2(pk_x + 8.0, y1 + 13.0), Color(0.14, 0.08, 0.04, 0.85), 2.0)
				draw_line(Vector2(pk_x - 6.0, y0 + 0.5), Vector2(pk_x + 6.0, y1 + 0.5), Color(0.84, 0.64, 0.42, 0.50), 1.6)
				pk_x += 18.0
				pk_i += 1
			# Timber wheel-runway curb & edge guide planks
			var track_top := PackedVector2Array()
			var track_bot := PackedVector2Array()
			for pt in bridge_pts:
				track_top.append(Vector2(pt.x, pt.y + 3.5))
				track_bot.append(Vector2(pt.x, pt.y + 13.5))
			draw_polyline(track_top, Color(0.76, 0.56, 0.34, 0.72), 3.0, true)
			draw_polyline(track_bot, col_wood_dark, 3.5, true)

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
			elif fg_verge.size() > 0:
				slots.append({"x": snappedf(cursor, 1.0), "tex": fg_verge[0], "h": rng.randf_range(58.0, 82.0), "z": -2})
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

	# Waterfall mist emitters removed globally per environment upgrade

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
	const KERALA_PROPS := "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/"
	const KERALA_V3_PROPS := "res://assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/"
	return {
		"coconuts": Renderer.load_list([KERALA_PROPS + "tree_coconut_palm.png"]),
		"rubber": Renderer.load_tex(KERALA_PROPS + "tree_tropical_jungle.png"),
		"banana": Renderer.load_tex(KERALA_PROPS + "tree_banana_cluster.png"),
		"tea_bush": Renderer.load_tex(KERALA_PROPS + "bush_tea_row.png"),
		"house_tharavadu": Renderer.load_tex(KERALA_V3_PROPS + "house_kerala_tharavadu.png"),
		"house_cottage": Renderer.load_tex(KERALA_V3_PROPS + "house_tea_estate_cottage.png"),
		"fg_verge": Renderer.load_list([KERALA_PROPS + "fg_fern_tuft.png"]),
	}

static func _spawn_waterfall_mist(parent: Node2D, pos_x: float, pos_y: float, scale_mult: float) -> void:
	var mist := CPUParticles2D.new()
	mist.texture = Renderer.get_soft_glow_texture()
	mist.position = Vector2(pos_x, pos_y)
	mist.z_index = -1
	mist.amount = int(round(14.0 * scale_mult))
	mist.lifetime = 1.65
	mist.preprocess = 1.0
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(85.0 * scale_mult, 28.0 * scale_mult)
	mist.direction = Vector2(-0.15, -1.0)
	mist.spread = 48.0
	mist.initial_velocity_min = 14.0
	mist.initial_velocity_max = 32.0
	mist.gravity = Vector2(0.0, 10.0)
	mist.scale_amount_min = 0.45 * scale_mult
	mist.scale_amount_max = 0.95 * scale_mult
	mist.color = Color(0.94, 0.99, 1.0, 0.22)
	parent.add_child(mist)

static func _spawn_mountain_mist_patch(parent: Node2D, pos_x: float, pos_y: float) -> void:
	var fog := CPUParticles2D.new()
	fog.texture = Renderer.get_soft_glow_texture()
	fog.position = Vector2(pos_x, pos_y - 35.0)
	fog.z_index = -2
	fog.amount = 6
	fog.lifetime = 3.4
	fog.preprocess = 1.5
	fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fog.emission_rect_extents = Vector2(240.0, 32.0)
	fog.direction = Vector2(-1.0, -0.05)
	fog.spread = 14.0
	fog.initial_velocity_min = 12.0
	fog.initial_velocity_max = 22.0
	fog.gravity = Vector2.ZERO
	fog.scale_amount_min = 0.65
	fog.scale_amount_max = 1.15
	fog.color = Color(0.96, 0.99, 1.0, 0.10)
	parent.add_child(fog)
