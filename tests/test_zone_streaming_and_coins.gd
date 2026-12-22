extends SceneTree

## Regression test for lag fixes #3 (zone texture streaming) and #4 (coin GameManager lookup).
##   godot --path . --script tests/test_zone_streaming_and_coins.gd   (windowed: realistic GPU upload)
##   godot --headless --path . --script tests/test_zone_streaming_and_coins.gd   (also works)
##
## #3: Arrive at a zone boundary while that zone's textures are still loading on the background
##     thread (fast/nitro driving, slow device). The old code then did a second, synchronous
##     ResourceLoader.load() on the main thread (a frame stall). Now the swap waits for the thread.
##     Checks: no frame stall at the crossing, and the new zone's backgrounds still appear.
## #4: Coins must still credit GameManager, via the group lookup instead of a full-tree search.

const ModeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const CoinScene = preload("res://scenes/pickups/Coin.tscn")
const GameManagerScript = preload("res://scripts/core/GameManager.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	RouteRegistry.dev_unlock_all_routes = true
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("-> #3 zone streaming (boundary crossed while next zone is still loading)")
	for st in ["kerala", "rajasthan", "telangana", "tamil_nadu"]:
		await _check_zone_crossing(st)
	print("-> #4 coin -> GameManager lookup")
	await _check_coins()
	if _failures == 0:
		print("✓ ZONE STREAMING + COIN LOOKUP CHECKS PASSED")
	else:
		printerr("✗ %d CHECK(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)

func _mgr_for(mode, st: String):
	match st:
		"kerala": return mode._kerala_loc_mgr
		"rajasthan": return mode._rj_loc_mgr
		"telangana": return mode._tg_loc_mgr
		_: return mode._tn_loc_mgr

func _place(mode, x: float) -> void:
	var veh = mode.active_vehicle
	veh.global_position = Vector2(x, mode.active_terrain.get_height_at(x) - 45.0)
	veh.linear_velocity = Vector2.ZERO
	veh.angular_velocity = 0.0
	veh.reset_physics_interpolation()

## Worst wall-clock frame time over N frames (Performance monitors only refresh ~1/s, so time it).
func _max_process_ms(frames: int) -> float:
	var worst := 0.0
	var prev := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - prev) / 1000.0)
		prev = now
	return worst

var _failures := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)

func _check_zone_crossing(st: String) -> void:
	var mode = ModeScene.instantiate()
	mode.start_with_selection = false
	mode.default_state_id = st
	root.add_child(mode)
	for i in 20:
		await process_frame
	var veh = mode.active_vehicle
	veh.set_active(false)
	veh.freeze = true
	var mgr = _mgr_for(mode, st)
	var k := 2
	var cfg: Dictionary = mgr.get_zone_config(k)
	var boundary_px: float = float(cfg["min_m"]) * 100.0

	# Cost the old code paid on the main thread: a synchronous load of one zone texture
	var t0 := Time.get_ticks_usec()
	var _tmp = ResourceLoader.load(cfg["dist"], "Texture2D", ResourceLoader.CACHE_MODE_IGNORE)
	var sync_ms := (Time.get_ticks_usec() - t0) / 1000.0

	# Baseline: same kind of small move, but inside a zone (no boundary)
	_place(mode, boundary_px - 3000.0)
	await _max_process_ms(60)
	_place(mode, boundary_px - 2300.0)
	var base_ms: float = await _max_process_ms(90)

	# Ensure zone k textures are NOT already cached, then arrive 2m before the boundary: the
	# lookahead starts the threaded load, and the very next frame we cross while it's in flight.
	for key in ["sky", "dist", "mid"]:
		mgr._tex_cache.erase(cfg[key])
	_place(mode, boundary_px - 200.0)
	await process_frame
	_place(mode, boundary_px + 500.0)
	var cross_ms: float = await _max_process_ms(90)

	# All upgraded states use a distance-driven 16m staggered multi-plane crossfade (HUD badge at +8m, full promote at +16m).
	var dist_tex: Texture2D = mgr.get_texture(cfg["dist"])
	var swapped := false
	var fade_seen := false
	var badge_before_mid := false
	for i in 180:
		await process_frame
		var pf := mode.parallax_bg.get_node_or_null("PlainsLayer/PlainsFadeSprite") as Sprite2D
		if is_instance_valid(pf) and pf.visible and pf.texture == dist_tex and pf.modulate.a > 0.05 and pf.modulate.a < 0.9:
			fade_seen = true
			badge_before_mid = bool(mode._tn_blend_badge_shown) if st == "tamil_nadu" else bool(mode._multi_blend_badge_shown)
			break
	_check(fade_seen, "%s: expected smooth cross-fade sprite active mid-blend at +5m" % st)
	_check(not badge_before_mid, "%s: zone badge must wait until ~50%% through blend (~+8m)" % st)
	_place(mode, boundary_px + 900.0) # ~56% through 16m blend -> badge should trigger cleanly
	await process_frame
	await process_frame
	var badge_after_mid := bool(mode._tn_blend_badge_shown) if st == "tamil_nadu" else bool(mode._multi_blend_badge_shown)
	_check(badge_after_mid, "%s: zone badge must trigger partway through blend (~50%%)" % st)
	_place(mode, boundary_px + 1800.0) # Complete 16m distance crossfade
	for i in 30:
		await process_frame
		if mode.parallax_plains_sprite.texture == dist_tex:
			swapped = true
			break
	print("  %-11s zone '%s': old sync load cost=%.1fms | worst frame: normal=%.1fms crossing=%.1fms | visuals swapped=%s" % [
		st, cfg["id"], sync_ms, base_ms, cross_ms, swapped])
	_check(swapped, "%s: zone %s background never swapped in" % [st, cfg["id"]])
	_check(cross_ms < base_ms + 15.0, "%s: frame stall at zone crossing (%.1fms vs normal %.1fms)" % [st, cross_ms, base_ms])
	mode.queue_free()
	await process_frame
	await process_frame

func _check_coins() -> void:
	# Big tree like Indian Roads (thousands of nodes) + a GameManager
	var world := Node2D.new()
	root.add_child(world)
	for i in 4000:
		world.add_child(Node2D.new())
	var gm = GameManagerScript.new()
	gm.name = "GameManager"
	world.add_child(gm)
	await process_frame
	_check(get_first_node_in_group(&"game_manager") == gm, "GameManager must register in group 'game_manager'")

	var coin = CoinScene.instantiate()
	world.add_child(coin)
	await process_frame
	var before: int = gm.coins_collected
	coin._collect()
	_check(gm.coins_collected == before + coin.coin_value, "Coin must still credit GameManager (%d -> %d)" % [before, gm.coins_collected])

	var n := 200
	var t0 := Time.get_ticks_usec()
	for i in n:
		var _a = root.find_child("GameManager", true, false)
	var old_us := float(Time.get_ticks_usec() - t0) / n
	t0 = Time.get_ticks_usec()
	for i in n:
		var _b = get_first_node_in_group(&"game_manager")
	var new_us := float(Time.get_ticks_usec() - t0) / n
	print("  coin credited GameManager OK | lookup per coin: old find_child=%.1fus  new group=%.2fus  (%.0fx faster)" % [old_us, new_us, old_us / maxf(0.01, new_us)])
	_check(new_us < old_us, "group lookup should be cheaper than full-tree find_child")

	# Indian Roads has no GameManager: collecting must still work (no crash, no credit target)
	gm.queue_free()
	await process_frame
	var coin2 = CoinScene.instantiate()
	world.add_child(coin2)
	await process_frame
	coin2._collect()
	_check(coin2.is_collected, "Coin must still collect when no GameManager exists (Indian Roads)")
	world.queue_free()
	await process_frame
