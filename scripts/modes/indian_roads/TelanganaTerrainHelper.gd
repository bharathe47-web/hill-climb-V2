class_name TelanganaTerrainHelper
extends RefCounted

## TelanganaTerrainHelper: Zero-seam spatial-chunked Hyderabad road renderer,
## Deccan granite strata, calm-pad Old City/Necklace Road/Golconda props, and golden-hour motes.

const Renderer = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")

static func plan_scenery_slots(
	terrain: IndianRoadTerrainV2,
	landmark_x_positions: Array[float],
	sections: Array[Dictionary],
	warnings: Array[Dictionary],
	obs_layout: Array[Dictionary]
) -> Array[Dictionary]:
	var tex := _load_tg_textures()
	var st := {"last_bldg": -1}

	var slot_builder := func(cursor: float, win_end: float, is_slot_clear: Callable, rng: RandomNumberGenerator) -> Dictionary:
		var slots: Array[Dictionary] = []
		var pads: Array[Dictionary] = []
		var d_m := cursor * 0.01
		var roll := rng.randf()
		var adv := 760.0

		var bldg_pool: Array[Texture2D] = []
		if d_m < 225.0:
			bldg_pool = [tex["house_old"], tex["shop_chai"], tex["gate_old"]]
		elif d_m < 430.0:
			bldg_pool = [tex["house_heritage"], tex["shop_chai"], tex["house_old"]]
		elif d_m < 685.0:
			bldg_pool = [tex["shop_chai"], tex["house_heritage"]]
		else:
			bldg_pool = [tex["wall_golconda"], tex["boulder_tor"]]

		if roll < 0.36 and not bldg_pool.is_empty():
			st["last_bldg"] = Renderer.pick_non_repeat(rng, bldg_pool.size(), int(st["last_bldg"]))
			var btex := bldg_pool[int(st["last_bldg"])]
			if btex:
				var th := rng.randf_range(86.0, 118.0) if (btex == tex["wall_golconda"] or btex == tex["boulder_tor"]) else rng.randf_range(108.0, 142.0)
				slots.append({"x": snappedf(cursor, 1.0), "tex": btex, "h": th, "z": -4, "flip_h": (btex == tex["boulder_tor"] and rng.randf() < 0.45)})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 145.0, "ease": 95.0})
				if rng.randf() < 0.50 and tex["tree_gulmohar"] and tex["tree_neem"]:
					var tx := cursor + rng.randf_range(145.0, 210.0)
					if tx <= win_end + 110.0 and is_slot_clear.call(tx, 900.0):
						var tr: Texture2D = tex["tree_palm"] if (d_m >= 430.0 and d_m < 685.0 and tex["tree_palm"]) else (tex["tree_gulmohar"] if rng.randf() < 0.55 else tex["tree_neem"])
						slots.append({"x": snappedf(tx, 1.0), "tex": tr, "h": rng.randf_range(122.0, 152.0), "z": -3})
						pads.append({"x": snappedf(tx, 1.0), "flat_half": 110.0, "ease": 85.0})
			adv = rng.randf_range(840.0, 1180.0)
		elif roll < 0.72 and tex["tree_gulmohar"] and tex["tree_neem"]:
			var tr2: Texture2D = tex["tree_palm"] if (d_m >= 430.0 and d_m < 685.0 and tex["tree_palm"]) else (tex["tree_gulmohar"] if rng.randf() < 0.55 else tex["tree_neem"])
			slots.append({"x": snappedf(cursor, 1.0), "tex": tr2, "h": rng.randf_range(115.0, 152.0), "z": -3, "flip_h": rng.randf() < 0.5})
			pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
			if d_m >= 230.0 and d_m <= 680.0 and tex["lamp"] and rng.randf() < 0.45:
				var lx := cursor + 125.0
				if lx <= win_end + 80.0 and is_slot_clear.call(lx, 850.0):
					slots.append({"x": snappedf(lx, 1.0), "tex": tex["lamp"], "h": 128.0, "z": -2})
					pads.append({"x": snappedf(lx, 1.0), "flat_half": 90.0, "ease": 70.0})
			adv = rng.randf_range(640.0, 940.0)
		else:
			var bs: Texture2D = tex["boulder_tor"] if (d_m >= 685.0 and tex["boulder_tor"]) else tex["bush_bougain"]
			if bs:
				var bh := rng.randf_range(68.0, 92.0) if bs == tex["boulder_tor"] else rng.randf_range(44.0, 60.0)
				slots.append({"x": snappedf(cursor, 1.0), "tex": bs, "h": bh, "z": -2, "flip_h": rng.randf() < 0.5})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
			adv = rng.randf_range(680.0, 1020.0)

		return {"slots": slots, "pads": pads, "advance": adv}

	return Renderer.plan_scenery_slots(
		terrain, 0.0, -1.0, landmark_x_positions, sections, warnings, obs_layout,
		20261128, "_tg_scenery_slots", slot_builder, {"end_margin_px": 1700.0}
	)

static func spawn_telangana_scenery(terrain: IndianRoadTerrainV2, landmark_x_positions: Array[float]) -> void:
	var ctx := Renderer.spawn_chunked_world(
		terrain, "telangana", "tg", landmark_x_positions, 0.0, -1.0,
		{
			"prop_chunk_prefix": "HyderabadPropChunk",
			"rock_step": 310.0,
			"stone_dark_col": Color(0.32, 0.28, 0.25, 0.88),
			"stone_light_col": Color(0.52, 0.46, 0.42, 0.72),
		}
	)
	if ctx.is_empty():
		return
	var get_prop_chunk: Callable = ctx["get_prop_chunk"]

	for mote_m: float in [110.0, 360.0, 560.0, 770.0, 955.0]:
		var mx: float = mote_m * 100.0
		Renderer.spawn_ambient_motes(get_prop_chunk.call(mx), mx, terrain.get_height_at(mx) - 95.0, Color(1.0, 0.88, 0.62, 0.16))

	var fg := Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/fg_hyd_verge.png")
	if fg:
		Renderer.spawn_foreground_verge(terrain, get_prop_chunk, [fg], 20261128, 460.0, Vector2(540.0, 860.0), Vector2(34.0, 46.0))
	update_visible_chunks(terrain, 0.0)

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	Renderer.finalize_pickup_chunks(terrain, "tg")

static func update_visible_chunks(terrain: IndianRoadTerrainV2, cam_x: float) -> void:
	Renderer.update_visible_chunks(terrain, cam_x, "tg")

static func draw_telangana_world(_terrain: IndianRoadTerrainV2) -> void:
	pass

static func _load_tg_textures() -> Dictionary:
	return {
		"house_old": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/house_hyd_oldcity_haveli.png"),
		"house_heritage": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/house_hyd_heritage_mansion.png"),
		"shop_chai": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/shop_hyd_irani_chai.png"),
		"gate_old": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_oldcity_gate.png"),
		"wall_golconda": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_golconda_wall.png"),
		"boulder_tor": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_granite_tor.png"),
		"lamp": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_streetlight.png"),
		"tree_gulmohar": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/tree_hyd_gulmohar.png"),
		"tree_neem": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/tree_hyd_neem.png"),
		"tree_palm": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/tree_hyd_palm.png"),
		"bush_bougain": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/bush_hyd_bougainvillea.png"),
		"bush_scrub": Renderer.load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/bush_hyd_scrub.png"),
	}
