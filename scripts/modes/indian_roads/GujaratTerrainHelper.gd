class_name GujaratTerrainHelper
extends RefCounted

## GujaratTerrainHelper: Zero-seam spatial-chunked Gujarat road renderer,
## rain sheen in Little Rann, and calm-pad Ahmedabad-to-Kutch scenery.

const Renderer = preload("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")

static func plan_scenery_slots(
	terrain: IndianRoadTerrainV2,
	landmark_x_positions: Array[float],
	sections: Array[Dictionary],
	warnings: Array[Dictionary],
	obs_layout: Array[Dictionary]
) -> Array[Dictionary]:
	var tex := _load_gujarat_textures()

	var slot_builder := func(cursor: float, _win_end: float, _is_slot_clear: Callable, rng: RandomNumberGenerator) -> Dictionary:
		var slots: Array[Dictionary] = []
		var pads: Array[Dictionary] = []
		var dist_m := cursor * 0.01
		var roll := rng.randf()
		var flip := rng.randf() < 0.5
		var adv := 860.0

		if dist_m < 220.0:
			if roll < 0.34 and tex["pol"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["pol"], "h": rng.randf_range(130.0, 160.0), "z": -3, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 145.0, "ease": 95.0})
				adv = rng.randf_range(820.0, 1140.0)
			elif roll < 0.62 and tex["dhaba"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["dhaba"], "h": rng.randf_range(96.0, 114.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(760.0, 1080.0)
			elif tex["neem"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["neem"], "h": rng.randf_range(165.0, 205.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(680.0, 980.0)
		elif dist_m < 480.0:
			if roll < 0.28 and tex["cottage"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["cottage"], "h": rng.randf_range(110.0, 138.0), "z": -3, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 135.0, "ease": 95.0})
				adv = rng.randf_range(840.0, 1160.0)
			elif roll < 0.48 and tex["dhaba"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["dhaba"], "h": 98.0, "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(800.0, 1100.0)
			elif roll < 0.78 and tex["neem"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["neem"], "h": rng.randf_range(155.0, 195.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 115.0, "ease": 85.0})
				adv = rng.randf_range(700.0, 1000.0)
			elif tex["babul"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["babul"], "h": rng.randf_range(135.0, 170.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 110.0, "ease": 85.0})
				adv = rng.randf_range(720.0, 1020.0)
		elif dist_m < 760.0:
			if roll < 0.48 and tex["babul"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["babul"], "h": rng.randf_range(125.0, 165.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 110.0, "ease": 85.0})
				adv = rng.randf_range(740.0, 1060.0)
			elif roll < 0.80 and tex["scrub"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["scrub"], "h": rng.randf_range(68.0, 96.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(680.0, 980.0)
			elif tex["dhaba"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["dhaba"], "h": 95.0, "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(860.0, 1180.0)
		elif dist_m < 940.0:
			if roll < 0.45 and tex["flamingos"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["flamingos"], "h": rng.randf_range(88.0, 110.0), "z": -3, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(860.0, 1180.0)
			elif roll < 0.80 and tex["scrub"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["scrub"], "h": rng.randf_range(60.0, 82.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 95.0, "ease": 75.0})
				adv = rng.randf_range(740.0, 1040.0)
			elif tex["salt"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["salt"], "h": rng.randf_range(58.0, 74.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 100.0, "ease": 80.0})
				adv = rng.randf_range(760.0, 1060.0)
		else:
			if roll < 0.36 and tex["bhunga"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["bhunga"], "h": rng.randf_range(120.0, 148.0), "z": -3, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 140.0, "ease": 95.0})
				adv = rng.randf_range(880.0, 1220.0)
			elif roll < 0.68 and tex["salt"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["salt"], "h": rng.randf_range(62.0, 86.0), "z": -2, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 105.0, "ease": 80.0})
				adv = rng.randf_range(740.0, 1040.0)
			elif tex["flamingos"]:
				slots.append({"x": snappedf(cursor, 1.0), "tex": tex["flamingos"], "h": rng.randf_range(85.0, 108.0), "z": -3, "flip_h": flip})
				pads.append({"x": snappedf(cursor, 1.0), "flat_half": 120.0, "ease": 90.0})
				adv = rng.randf_range(840.0, 1140.0)

		return {"slots": slots, "pads": pads, "advance": adv}

	return Renderer.plan_scenery_slots(
		terrain, 0.0, -1.0, landmark_x_positions, sections, warnings, obs_layout,
		20261124, "_gujarat_scenery_slots", slot_builder, {"end_margin_px": 1700.0}
	)

static func spawn_gujarat_scenery(terrain: IndianRoadTerrainV2, landmark_x_positions: Array[float]) -> void:
	var ctx := Renderer.spawn_chunked_world(
		terrain, "gujarat", "gujarat", landmark_x_positions, 0.0, -1.0,
		{
			"prop_chunk_prefix": "GujaratPropChunk",
			"rock_step": 330.0,
			"stone_dark_col": Color(0.45, 0.36, 0.27, 0.85),
			"stone_light_col": Color(0.68, 0.56, 0.42, 0.70),
			"rain_sheen_min_m": 760.0,
			"rain_sheen_max_m": 915.0,
		}
	)
	if ctx.is_empty():
		return
	update_visible_chunks(terrain, 0.0)

static func finalize_pickup_chunks(terrain: IndianRoadTerrainV2) -> void:
	Renderer.finalize_pickup_chunks(terrain, "gujarat")

static func update_visible_chunks(terrain: IndianRoadTerrainV2, cam_x: float) -> void:
	Renderer.update_visible_chunks(terrain, cam_x, "gujarat")

static func draw_gujarat_world(_terrain: IndianRoadTerrainV2) -> void:
	pass

static func _load_gujarat_textures() -> Dictionary:
	return {
		"pol": Renderer.load_tex("res://assets/backgrounds/gujarat/props/house_ahmedabad_pol.png"),
		"dhaba": Renderer.load_tex("res://assets/backgrounds/gujarat/props/shop_dhaba.png"),
		"neem": Renderer.load_tex("res://assets/backgrounds/gujarat/props/tree_neem.png"),
		"cottage": Renderer.load_tex("res://assets/backgrounds/gujarat/props/house_saurashtra_cottage.png"),
		"babul": Renderer.load_tex("res://assets/backgrounds/gujarat/props/tree_babul_acacia.png"),
		"scrub": Renderer.load_tex("res://assets/backgrounds/gujarat/props/bush_thorny_scrub.png"),
		"flamingos": Renderer.load_tex("res://assets/backgrounds/gujarat/props/prop_flamingos_group.png"),
		"bhunga": Renderer.load_tex("res://assets/backgrounds/gujarat/props/house_bhunga.png"),
		"salt": Renderer.load_tex("res://assets/backgrounds/gujarat/props/prop_salt_mound.png"),
	}
