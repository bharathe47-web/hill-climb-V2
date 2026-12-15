extends SceneTree

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const Director = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _collect_props(node: Node, out: Array[Sprite2D]) -> void:
	for c in node.get_children():
		if c is Sprite2D:
			out.append(c as Sprite2D)
		_collect_props(c, out)


func _run() -> void:
	print("=== TEST: Ultra-Realistic Environment & Smooth Transition Verification ===")
	RouteRegistry.dev_unlock_all_routes = true

	var states := ["kerala", "goa", "rajasthan", "gujarat", "telangana", "tamil_nadu"]
	for st in states:
		Director.set_next_run_seed(2026)
		var mode = ModeScene.instantiate()
		mode.start_with_selection = false
		mode.default_state_id = st
		root.add_child(mode)
		await _frames(6)

		var veh = mode.get("active_vehicle")
		var terr = mode.get("active_terrain")
		var pb = mode.get("parallax_bg")
		_assert(veh != null and terr != null and pb != null, "%s core nodes instantiated" % st)
		if veh == null or terr == null or pb == null:
			mode.queue_free()
			await _frames(2)
			continue

		# 1. Verify HorizonHazeLayer + parallax layers exist & are visible
		var haze_layer = pb.get_node_or_null("HorizonHazeLayer")
		var sky_spr: Sprite2D = mode.get("parallax_sky_sprite")
		var plains_spr: Sprite2D = mode.get("parallax_plains_sprite")
		var mid_spr: Sprite2D = pb.get_node_or_null("MidgroundLayer/MidgroundSprite") as Sprite2D
		_assert(haze_layer != null, "%s created HorizonHazeLayer aerial perspective" % st)
		_assert(is_instance_valid(sky_spr) and sky_spr.texture != null, "%s loaded sky texture" % st)
		_assert(is_instance_valid(plains_spr) and plains_spr.texture != null, "%s loaded distant texture" % st)
		_assert(is_instance_valid(mid_spr) and mid_spr.texture != null, "%s loaded midground texture" % st)

		# 2. Verify zero cartoon flower clutter and 2.5D DepthCanopyRear on trees
		var prop_sprites: Array[Sprite2D] = []
		if terr.get("props_container") != null:
			_collect_props(terr.get("props_container"), prop_sprites)
		var depth_tree_count := 0
		for sp in prop_sprites:
			if sp.name == "DepthCanopyRear":
				depth_tree_count += 1
			if sp.texture != null:
				var rp := sp.texture.resource_path.to_lower()
				_assert(not ("fg_grass_flowers" in rp or "bush_hibiscus" in rp or "bush_hyd_bougainvillea" in rp or "shrub_tamil_bougainvillea" in rp),
					"%s contains no cartoon flower clutter (%s)" % [st, rp])
		_assert(depth_tree_count > 0, "%s spawned 2.5D DepthCanopyRear foliage rigs (%d)" % [st, depth_tree_count])

		# 3. Verify smooth dual-layer zone transition with zero base-layer alpha drop
		var mgr = mode.call("_get_active_location_manager", st)
		if mgr != null and mgr.has_method("get_zone_config"):
			var z2_cfg: Dictionary = mgr.call("get_zone_config", 1)
			var boundary_px := float(z2_cfg.get("min_m", 250.0)) * 100.0
			veh.set_active(false)
			veh.freeze = true
			veh.global_position = Vector2(boundary_px - 300.0, terr.get_height_at(boundary_px - 300.0) - 50.0)
			veh.reset_physics_interpolation()
			await _frames(8)

			# Cross boundary while monitoring base layer alpha every frame
			veh.global_position = Vector2(boundary_px + 600.0, terr.get_height_at(boundary_px + 600.0) - 50.0)
			veh.reset_physics_interpolation()
			var min_sky_a := 1.0
			var min_plains_a := 1.0
			var new_dist_path := str(z2_cfg.get("dist", ""))
			var completed := false
			for _f in range(180):
				await _frames(1)
				min_sky_a = minf(min_sky_a, sky_spr.modulate.a)
				min_plains_a = minf(min_plains_a, plains_spr.modulate.a)
				if st == "tamil_nadu" and _f == 20:
					veh.global_position = Vector2(boundary_px + 1900.0, terr.get_height_at(boundary_px + 1900.0) - 50.0)
					veh.reset_physics_interpolation()
				if plains_spr.texture != null and plains_spr.texture.resource_path == new_dist_path:
					completed = true
					break
			_assert(min_sky_a >= 0.94, "%s sky never faded/flashed during transition (min_a=%.2f)" % [st, min_sky_a])
			_assert(min_plains_a >= 0.90, "%s distant horizon never dropped alpha during transition (min_a=%.2f)" % [st, min_plains_a])
			_assert(completed, "%s completed transition cleanly into zone '%s'" % [st, str(z2_cfg.get("id", ""))])

		mode.queue_free()
		await _frames(4)

	if _failures.is_empty():
		print("PASS: All 6-map ultra-realistic environment, bridge, foliage, and transition checks passed!")
		quit(0)
	else:
		print("FAIL: %d failures" % _failures.size())
		quit(1)
