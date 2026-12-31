class_name RajasthanTerrainHelper
extends RefCounted

## RajasthanTerrainHelper: Zero-seam spatial-chunked Rajasthan desert road renderer,
## golden sandstone strata, calm-pad heritage/desert props, and warm dust haze.

const Renderer = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")

static func plan_scenery_slots(
	terrain: IndianRoadTerrainV2,
	landmark_x_positions: Array[float],
	sections: Array[Dictionary],
	warnings: Array[Dictionary],
	obs_layout: Array[Dictionary]
) -> Array[Dictionary]:
	var tex := _load_rj_textures()

	var slot_builder := func(cursor: float, win_end: float, is_slot_clear: Callable, rng: RandomNumberGenerator) -> Dictionary:
		var slots: Array[Dictionary] = []
		var pads: Array[Dictionary] = []
		var dist_m := cursor * 0.01
		var roll := rng.randf()
		var adv := 780.0

		if dist_m < 200.0:
			if roll < 0.38 and tex["haveli_pink"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["haveli_pink"], "h": rng.randf_range(155.0, 185.0), "z": -3})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				if tex["wall_sandstone"]:
					var wx := cursor + 145.0
					if wx <= win_end + 100.0 and is_slot_clear.call(wx, 900.0):
						slots.append({"x": snappedf(wx, 1.0), "tex": tex["wall_sandstone"], "h": 54.0, "z": -1})
						pads.append({"x": snappedf(wx, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(860.0, 1180.0)
			elif roll < 0.72 and tex["tree_khejri"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["tree_khejri"], "h": rng.randf_range(165.0, 205.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 90.0})
				if tex["bush_thorn"]:
					var bx := cursor + 90.0
					if bx <= win_end + 80.0 and is_slot_clear.call(bx, 850.0):
						slots.append({"x": snappedf(bx, 1.0), "tex": tex["bush_thorn"], "h": 50.0, "z": -1})
						pads.append({"x": snappedf(bx, 1.0), "flat_half": 80.0, "ease": 65.0})
				adv = rng.randf_range(700.0, 980.0)
			elif tex["shop_chai"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["shop_chai"], "h": 96.0, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(760.0, 1060.0)
		elif dist_m < 400.0:
			if roll < 0.34 and tex["bhunga_hut"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["bhunga_hut"], "h": rng.randf_range(135.0, 165.0), "z": -3})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 145.0, "ease": 95.0})
				if tex["tree_khejri"]:
					var kx := cursor + 135.0
					if kx <= win_end + 100.0 and is_slot_clear.call(kx, 900.0):
						slots.append({"x": snappedf(kx, 1.0), "tex": tex["tree_khejri"], "h": 175.0, "z": -2})
						pads.append({"x": snappedf(kx, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(840.0, 1140.0)
			elif roll < 0.68 and tex["tree_acacia"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["tree_acacia"], "h": rng.randf_range(155.0, 195.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 90.0})
				adv = rng.randf_range(700.0, 980.0)
			elif tex["shop_chai"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["shop_chai"], "h": 96.0, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(760.0, 1040.0)
		elif dist_m < 600.0:
			if roll < 0.36 and tex["wall_sandstone"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["wall_sandstone"], "h": rng.randf_range(62.0, 74.0), "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 100.0, "ease": 80.0})
				if tex["house_jodhpur"]:
					var jx := cursor + 145.0
					if jx <= win_end + 100.0 and is_slot_clear.call(jx, 900.0):
						slots.append({"x": snappedf(jx, 1.0), "tex": tex["house_jodhpur"], "h": 158.0, "z": -3})
						pads.append({"x": snappedf(jx, 1.0), "flat_half": 145.0, "ease": 95.0})
				adv = rng.randf_range(860.0, 1180.0)
			elif tex["tree_acacia"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["tree_acacia"], "h": rng.randf_range(150.0, 185.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 90.0})
				adv = rng.randf_range(740.0, 1020.0)
		elif dist_m < 800.0:
			if roll < 0.38 and tex["bush_thorn"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["bush_thorn"], "h": rng.randf_range(50.0, 62.0), "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(720.0, 1020.0)
			elif roll < 0.70 and tex["wall_sandstone"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["wall_sandstone"], "h": 52.0, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(780.0, 1080.0)
			elif tex["bush_grass"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["bush_grass"], "h": 50.0, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(760.0, 1060.0)
		elif dist_m < 1000.0:
			if roll < 0.44 and tex["tree_palm"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["tree_palm"], "h": rng.randf_range(180.0, 218.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(780.0, 1100.0)
			elif tex["bush_thorn"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["bush_thorn"], "h": 52.0, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(760.0, 1040.0)
		else:
			if roll < 0.38 and tex["house_golden"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["house_golden"], "h": rng.randf_range(155.0, 185.0), "z": -3})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
				adv = rng.randf_range(840.0, 1140.0)
			elif roll < 0.72 and tex["tree_palm"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["tree_palm"], "h": rng.randf_range(185.0, 222.0), "z": -2})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(720.0, 1020.0)
			elif tex["wall_sandstone"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["wall_sandstone"], "h": 54.0, "z": -1})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(780.0, 1080.0)

		return {"slots": slots, "pads": pads, "advance": adv}

	var pads_out := Renderer.plan_scenery_slots(
		terrain, 0.0, -1.0, landmark_x_positions, sections, warnings, obs_layout,
		20261128, "_rj_scenery_slots", slot_builder, {"end_margin_px": 1700.0}
	)
	# Osian Sandstone Temple Pillar in open Zone 3 stretch (~585-645 m), strictly clear of potholes & obstacles
	var osian_tex: Texture2D = tex["osian_pillar"]
	if osian_tex:
		var ox_ok := -1.0
		var holes_rj: Array = terrain.get("_terrain_potholes")
		for cand in [60500.0, 61200.0, 59800.0, 62000.0, 59000.0, 63000.0, 58400.0, 64200.0]:
			var blocked := false
			for h_raw in holes_rj:
				var hd: Dictionary = h_raw
				if cand + 180.0 >= float(hd.get("x_start", 0.0)) and cand - 180.0 <= float(hd.get("x_end", 0.0)):
					blocked = true
					break
			if not blocked:
				for o_raw in obs_layout:
					if absf(cand - float((o_raw as Dictionary).get("x", -9999.0))) < 320.0:
						blocked = true
						break
			if not blocked:
				ox_ok = cand
				break
		if ox_ok > 0.0:
			var slots_cur: Array = terrain.get_meta("_rj_scenery_slots", [])
			slots_cur.append({"x": ox_ok, "tex": osian_tex, "h": 195.0, "z": -2})
			terrain.set_meta("_rj_scenery_slots", slots_cur)
			pads_out.append({"x": ox_ok, "flat_half": 150.0, "ease": 120.0})
	return pads_out

static func spawn_rajasthan_scenery(terrain: IndianRoadTerrainV2, landmark_x_positions: Array[float]) -> void:
	var ctx := Renderer.spawn_chunked_world(
		terrain, "rajasthan", "rj", landmark_x_positions, 0.0, -1.0,
		{
			"prop_chunk_prefix": "RajasthanPropChunk",
			"rock_step": 330.0,
			"stone_dark_col": Color(0.50, 0.35, 0.21, 0.85),
			"stone_light_col": Color(0.76, 0.58, 0.34, 0.72),
		}
	)
	if ctx.is_empty():
		return
	var get_prop_chunk: Callable = ctx["get_prop_chunk"]

	for dx in range(61500, 118000, 5800):
		var dxf := float(dx)
		Renderer.spawn_ambient_motes(get_prop_chunk.call(dxf), dxf, terrain.get_height_at(dxf) - 55.0, Color(0.98, 0.86, 0.62, 0.18))

	var fg_verge := Renderer.load_list([
		"res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/foreground/fg_rj_dry_scrub_1.png",
		"res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/foreground/fg_rj_sandstone_rocks_2.png",
	])
	Renderer.spawn_foreground_verge(terrain, get_prop_chunk, fg_verge, 20261128, 420.0, Vector2(500.0, 820.0), Vector2(36.0, 50.0))
	update_visible_chunks(terrain, 0.0)

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	Renderer.finalize_pickup_chunks(terrain, "rj")

static func update_visible_chunks(terrain: IndianRoadTerrainV2, cam_x: float) -> void:
	Renderer.update_visible_chunks(terrain, cam_x, "rj")

static func draw_rajasthan_world(_terrain: IndianRoadTerrainV2) -> void:
	pass

static func _load_rj_textures() -> Dictionary:
	return {
		"haveli_pink": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/house_rj_pink_haveli.png"),
		"bhunga_hut": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/props/house_bhunga.png"),
		"house_jodhpur": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/house_rj_jodhpur_blue.png"),
		"house_golden": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/house_rj_golden_haveli.png"),
		"shop_chai": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/props/shop_dhaba.png"),
		"tree_khejri": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/props/tree_neem.png"),
		"tree_acacia": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/props/tree_babul.png"),
		"tree_palm": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/tree_rj_date_palm.png"),
		"bush_thorn": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/bush_rj_thorn_scrub.png"),
		"bush_grass": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/bush_rj_dry_grass.png"),
		"wall_sandstone": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/prop_rj_sandstone_wall.png"),
		"osian_pillar": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/osian_temple_pillar.png"),
	}
