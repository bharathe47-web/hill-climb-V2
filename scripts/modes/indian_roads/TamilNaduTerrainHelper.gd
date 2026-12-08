class_name TamilNaduTerrainHelper
extends RefCounted

## TamilNaduTerrainHelper: Tamil Nadu coastal/heritage/urban road scenery planner
## delegating chunk rendering and culling to RhythmRoadRenderer.

const BRIDGE_MIN_X := 2500.0
const BRIDGE_MAX_X := 8500.0

const Renderer = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
const ProfileData = preload("res://scripts/modes/indian_roads/IndianRoadProfileData.gd")

static func plan_scenery_slots(
	terrain: IndianRoadTerrainV2,
	landmark_x_positions: Array[float],
	sections: Array[Dictionary],
	warnings: Array[Dictionary],
	obs_layout: Array[Dictionary]
) -> Array[Dictionary]:
	var tex := _load_tn_textures()
	var state := {"last_bldg": -1, "last_tree": -1}

	var slot_builder := func(cursor: float, win_end: float, is_slot_clear: Callable, rng: RandomNumberGenerator) -> Dictionary:
		var slots: Array[Dictionary] = []
		var pads: Array[Dictionary] = []
		var pools := _tn_pools_for_dist(tex, cursor * 0.01)
		var bldg_pool: Array[Texture2D] = pools["bldg"]
		var tree_pool: Array[Texture2D] = pools["tree"]
		var shop_pool: Array[Texture2D] = pools["shop"]
		var prop_pool: Array[Texture2D] = pools["prop"]

		var roll := rng.randf()
		var adv := 480.0
		if roll < 0.34 and not bldg_pool.is_empty():
			state["last_bldg"] = Renderer.pick_non_repeat(rng, bldg_pool.size(), int(state["last_bldg"]))
			var btex := bldg_pool[int(state["last_bldg"])]
			var th := 185.0 if btex == tex["p_turbine"] else (130.0 if btex == tex["p_mandapam"] else rng.randf_range(128.0, 158.0))
			slots.append({"x": snappedf(cursor, 1.0), "tex": btex, "h": th, "z": -3})
			pads.append({"x": snappedf(cursor, 1.0), "flat_half": 150.0, "ease": 100.0})
			if not tree_pool.is_empty() and rng.randf() < 0.55:
				state["last_tree"] = Renderer.pick_non_repeat(rng, tree_pool.size(), int(state["last_tree"]))
				var tt := tree_pool[int(state["last_tree"])]
				var tx := cursor + rng.randf_range(135.0, 185.0)
				if tx <= win_end + 120.0 and is_slot_clear.call(tx, 900.0):
					slots.append({"x": snappedf(tx, 1.0), "tex": tt, "h": _tree_height(tt, rng), "z": -2})
					pads.append({"x": snappedf(tx, 1.0), "flat_half": 110.0, "ease": 85.0})
			adv = rng.randf_range(700.0, 980.0)
		elif roll < 0.78 and not tree_pool.is_empty():
			state["last_tree"] = Renderer.pick_non_repeat(rng, tree_pool.size(), int(state["last_tree"]))
			var ttex := tree_pool[int(state["last_tree"])]
			slots.append({"x": snappedf(cursor, 1.0), "tex": ttex, "h": _tree_height(ttex, rng), "z": -2})
			pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 90.0})
			if rng.randf() < 0.40 and not prop_pool.is_empty():
				var pt := prop_pool[rng.randi() % prop_pool.size()]
				var p_h := 145.0 if pt == tex["p_signal"] else (56.0 if pt == tex["p_kolam"] else 78.0)
				var px := cursor + 120.0
				if px <= win_end + 100.0 and is_slot_clear.call(px, 900.0):
					slots.append({"x": snappedf(px, 1.0), "tex": pt, "h": p_h, "z": -1})
					pads.append({"x": snappedf(px, 1.0), "flat_half": 95.0, "ease": 75.0})
			adv = rng.randf_range(520.0, 740.0)
		elif not shop_pool.is_empty():
			var stex := shop_pool[rng.randi() % shop_pool.size()]
			slots.append({"x": snappedf(cursor, 1.0), "tex": stex, "h": rng.randf_range(88.0, 106.0), "z": -2})
			pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
			adv = rng.randf_range(580.0, 820.0)
		return {"slots": slots, "pads": pads, "advance": adv}

	return Renderer.plan_scenery_slots(
		terrain, BRIDGE_MIN_X, BRIDGE_MAX_X, landmark_x_positions, sections, warnings, obs_layout,
		20261129, "_tn_scenery_slots", slot_builder, {"end_margin_px": 1800.0}
	)

static func spawn_tamil_nadu_scenery(terrain: IndianRoadTerrainV2, landmark_x_positions: Array[float]) -> void:
	var ctx := Renderer.spawn_chunked_world(
		terrain, "tamil_nadu", "tn", landmark_x_positions, BRIDGE_MIN_X, BRIDGE_MAX_X,
		{
			"prop_chunk_prefix": "TamilNaduPropChunk",
			"rock_step": 350.0,
			"stone_dark_col": Color(0.32, 0.25, 0.20, 0.85),
			"stone_light_col": Color(0.54, 0.44, 0.36, 0.70),
		}
	)
	if ctx.is_empty():
		return
	var get_prop_chunk: Callable = ctx["get_prop_chunk"]
	for mote_m: float in [95.0, 275.0, 480.0, 725.0, 915.0, 1110.0]:
		var mx: float = mote_m * 100.0
		Renderer.spawn_ambient_motes(get_prop_chunk.call(mx), mx, terrain.get_height_at(mx) - 90.0)
	update_visible_chunks(terrain, 0.0)

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	Renderer.finalize_pickup_chunks(terrain, "tn")

static func update_visible_chunks(terrain: IndianRoadTerrainV2, cam_x: float) -> void:
	Renderer.update_visible_chunks(terrain, cam_x, "tn")

static func draw_tamil_nadu_world(_terrain: IndianRoadTerrainV2) -> void:
	pass

static func _load_tn_textures() -> Dictionary:
	return {
		"h_cottage": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/house_tamil_tiled.png"),
		"h_thatched": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/buildings/house_tamil_thatched_hut.png"),
		"h_temple": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/buildings/house_tamil_temple_residence.png"),
		"h_chettinad": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/house_chettinad_mansion.png"),
		"h_agraharam": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/house_tamil_tiled.png"),
		"h_modern": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/buildings/house_tamil_modern_terrace.png"),
		"s_tea": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/shop_tea_kadai.png"),
		"s_potti": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/shops/shop_tamil_potti_kadai.png"),
		"s_flower": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/shops/shop_tamil_flower_poo_kadai.png"),
		"s_coconut": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/shop_tender_coconut.png"),
		"t_coconut": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/tree_coconut.png"),
		"t_palmyra": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/tree_palmyra.png"),
		"t_banana": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/v3/props/prop_tn_banana_clump.png"),
		"t_banyan": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/tree_banyan.png"),
		"t_neem": Renderer.load_tex("res://assets/backgrounds/tamil_nadu/props/tree_neem.png"),
		"shrub_pink": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/vegetation/shrub_tamil_bougainvillea_pink.png"),
		"p_boats": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/roadside_props/prop_tamil_boat_nets.png"),
		"p_cart": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/roadside_props/prop_tamil_bullock_cart.png"),
		"p_kolam": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/roadside_props/prop_tamil_kolam_welcome.png"),
		"p_turbine": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/v3/props/prop_tn_wind_turbine.png"),
		"p_mandapam": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/v3/props/prop_tn_mandapam.png"),
		"p_signal": Renderer.load_tex("res://assets/indian_locations/tamil_nadu/v3/props/prop_tn_traffic_signal.png"),
	}

static func _tn_pools_for_dist(tex: Dictionary, d_m: float) -> Dictionary:
	var bldg_pool: Array[Texture2D] = []
	var tree_pool: Array[Texture2D] = []
	var shop_pool: Array[Texture2D] = []
	var prop_pool: Array[Texture2D] = []
	if d_m < 160.0:
		bldg_pool = [tex["h_cottage"], tex["h_thatched"]]
		tree_pool = [tex["t_coconut"], tex["t_banana"], tex["shrub_pink"]]
		shop_pool = [tex["s_coconut"], tex["s_tea"]]
		prop_pool = [tex["p_boats"]]
	elif d_m < 420.0:
		bldg_pool = [tex["h_thatched"], tex["h_temple"], tex["p_turbine"]]
		tree_pool = [tex["t_palmyra"], tex["t_neem"], tex["shrub_pink"]]
		shop_pool = [tex["s_potti"], tex["s_tea"]]
		prop_pool = [tex["p_cart"]]
	elif d_m < 625.0:
		bldg_pool = [tex["h_chettinad"], tex["h_temple"], tex["p_mandapam"]]
		tree_pool = [tex["t_banyan"], tex["t_coconut"], tex["t_neem"]]
		shop_pool = [tex["s_flower"], tex["s_tea"]]
		prop_pool = [tex["p_kolam"]]
	elif d_m < 790.0:
		bldg_pool = [tex["h_temple"], tex["p_mandapam"], tex["h_agraharam"]]
		tree_pool = [tex["t_banyan"], tex["t_coconut"], tex["t_banana"]]
		shop_pool = [tex["s_flower"], tex["s_coconut"]]
		prop_pool = [tex["p_cart"], tex["p_kolam"]]
	elif d_m < 1035.0:
		bldg_pool = [tex["h_agraharam"], tex["h_chettinad"], tex["h_thatched"]]
		tree_pool = [tex["t_palmyra"], tex["t_banyan"], tex["t_neem"]]
		shop_pool = [tex["s_coconut"], tex["s_tea"]]
		prop_pool = [tex["p_cart"], tex["p_kolam"]]
	else:
		bldg_pool = [tex["h_modern"], tex["h_chettinad"]]
		tree_pool = [tex["t_coconut"], tex["shrub_pink"], tex["t_neem"]]
		shop_pool = [tex["s_tea"], tex["s_flower"]]
		prop_pool = [tex["p_signal"], tex["p_kolam"]]
	return {"bldg": bldg_pool, "tree": tree_pool, "shop": shop_pool, "prop": prop_pool}

static func _tree_height(tex: Texture2D, rng: RandomNumberGenerator) -> float:
	if not tex:
		return 135.0
	var p := tex.resource_path.to_lower()
	if "palmyra" in p:
		return rng.randf_range(175.0, 210.0)
	if "coconut" in p or "banyan" in p:
		return rng.randf_range(155.0, 188.0)
	if "shrub" in p:
		return rng.randf_range(62.0, 78.0)
	return rng.randf_range(115.0, 145.0)
