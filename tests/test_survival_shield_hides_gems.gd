extends SceneTree

## Verifies that activating the 10-second Survival Shield temporarily hides and disables
## all remaining and newly spawned purple Shield-gem pickups while keeping coins, fuel,
## Shield HUD, and Shield vehicle dome intact, then restores gems on expiration.
## Tested across Easy, Medium, and Hard difficulties.
## Run: godot --headless --path . -s tests/test_survival_shield_hides_gems.gd

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  PASS: ", msg)
	else:
		failures += 1
		print("  FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _step_frames(physics_count: int = 3) -> void:
	await process_frame
	for i in physics_count:
		await physics_frame

func _verify_difficulty(main: Node, diff: int, label: String) -> void:
	print("\n=== Difficulty: %s ===" % label)
	main.load_survival(diff)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)

	var surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	var sp: SurvivalCollectibleSpawner = surv.collectible_spawner
	var veh = surv.vehicle
	var hud = surv.hud
	var shield: SurvivalShield = surv.shield
	var dome_root := shield.get_node_or_null("DomeRoot") as Node2D
	var hud_gem_panel := hud.get("_survival_gem_panel") as Control
	var hud_shield_btn := hud.get("_survival_shield_button") as Control

	# Suppress random auto-spawning; place deterministic coins, fuel, and road gems
	sp.clear_all()
	sp._next_coin_x = 1e9
	sp._next_fuel_x = 1e9
	sp._next_gem_x = 1e9

	var vx: float = (veh as Node2D).global_position.x
	sp._spawn_gem(vx + 600.0)
	sp._spawn_gem(vx + 900.0)
	sp._make_pickup(sp.COIN_SCENE, Vector2(vx + 450.0, sp._surface_y(vx + 450.0) - 46.0), 1.0)
	sp._make_pickup(sp.FUEL_SCENE, Vector2(vx + 520.0, sp._surface_y(vx + 520.0) - 54.0), 35.0)
	await _step_frames(2)

	check(sp._active_gems.size() == 2, "%s: 2 road gems spawned" % label)
	var g1: SurvivalGem = sp._active_gems[0]
	var g2: SurvivalGem = sp._active_gems[1]
	check(g1.visible and g1.monitoring and g2.visible and g2.monitoring,
		"%s normal gameplay: purple gems visible and collectible" % label)

	var coin: SurvivalCollectible = sp._active[0]
	var fuel: SurvivalCollectible = sp._active[1]

	# Collect 5 gems to earn Shield readiness (gems stay on road untouched)
	for i in 5:
		shield.collect_gem()
	check(shield.has_charge and not shield.is_active, "%s: 5/5 gems unlock Shield charge" % label)

	# Activate Shield (10s)
	var did_activate: bool = surv.handle_survival_shield_button()
	await _step_frames(2)
	check(did_activate and shield.is_active and shield.time_remaining > 9.0,
		"%s: Shield activated cleanly (10s duration)" % label)
	check(is_instance_valid(dome_root) and dome_root.visible,
		"%s: Shield dome visuals remain visible on vehicle" % label)
	check(is_instance_valid(hud_gem_panel) and hud_gem_panel.visible and is_instance_valid(hud_shield_btn) and hud_shield_btn.visible,
		"%s: HUD gem counter and shield button remain visible" % label)

	# Remaining gems must immediately become invisible, uncollectible, and NOT freed
	check(is_instance_valid(g1) and not g1.is_queued_for_deletion(), "%s: hidden gem 1 not destroyed" % label)
	check(is_instance_valid(g2) and not g2.is_queued_for_deletion(), "%s: hidden gem 2 not destroyed" % label)
	check(not g1.visible and not g1.monitoring and g1.is_shield_suppressed,
		"%s: remaining gem 1 invisible and non-collectible while Shield active" % label)
	check(not g2.visible and not g2.monitoring and g2.is_shield_suppressed,
		"%s: remaining gem 2 invisible and non-collectible while Shield active" % label)

	# Attempt collection while hidden -> blocked!
	g1._on_body_entered(veh)
	await process_frame
	check(not g1.is_collected and shield.gems == 0,
		"%s: hidden gem cannot be collected while Shield active" % label)

	# Coins & fuel must remain visible and collectible during active Shield
	check(coin.visible and coin.monitoring, "%s: coins remain visible and collectible during Shield" % label)
	check(fuel.visible and fuel.monitoring, "%s: fuel remains visible and collectible during Shield" % label)
	veh.current_fuel = 50.0
	var coins_before: int = sp.coins_collected
	coin._on_body_entered(veh)
	fuel._on_body_entered(veh)
	await process_frame
	check(sp.coins_collected == coins_before + 1, "%s: coin pickup still works during Shield" % label)
	check(veh.current_fuel > 50.0, "%s: fuel pickup still works during Shield" % label)

	# New gem spawned mid-Shield must also stay hidden and uncollectible
	sp._spawn_gem(vx + 1200.0)
	await process_frame
	check(sp._active_gems.size() == 3, "%s: newly spawned gem tracked by spawner" % label)
	var g3: SurvivalGem = sp._active_gems[2]
	check(not g3.visible and not g3.monitoring and g3.is_shield_suppressed,
		"%s: newly spawned gem during active Shield stays invisible and uncollectible" % label)
	g3._on_body_entered(veh)
	check(not g3.is_collected and shield.gems == 0,
		"%s: newly spawned hidden gem cannot be collected during Shield" % label)

	# Expire the existing 10s Shield timer naturally via SurvivalShield._process
	shield.time_remaining = 0.04
	await _step_frames(6)
	check(not shield.is_active, "%s: Shield expired after 10s timer reached 0" % label)
	check(not sp.is_gems_suppressed(), "%s: spawner suppression cleared on expiration" % label)

	# All remaining gems must immediately become visible and collectible again
	check(g1.visible and g1.monitoring and not g1.is_shield_suppressed,
		"%s: gem 1 visibility and collision restored after expiration" % label)
	check(g2.visible and g2.monitoring and not g2.is_shield_suppressed,
		"%s: gem 2 visibility and collision restored after expiration" % label)
	check(g3.visible and g3.monitoring and not g3.is_shield_suppressed,
		"%s: mid-Shield spawned gem 3 visibility and collision restored after expiration" % label)

	# Collect restored gems again -> gem progress advances normally (0 -> 1 -> 2)
	g1._on_body_entered(veh)
	g3._on_body_entered(veh)
	await process_frame
	check(g1.is_collected and g3.is_collected and shield.gems == 2,
		"%s: restored gems collect normally and advance next Shield progress (2/5)" % label)

	# Verify restarting run while Shield active leaves spawner unsuppressed cleanly
	for i in 3:
		shield.collect_gem()
	surv.handle_survival_shield_button()
	await process_frame
	check(shield.is_active and sp.is_gems_suppressed(), "%s: second Shield activates and suppresses gems" % label)
	surv.start_run()
	await _step_frames(4)
	check(not sp.is_gems_suppressed(), "%s: start_run resets gem suppression cleanly" % label)
	sp._spawn_gem((veh as Node2D).global_position.x + 500.0)
	var g_fresh: SurvivalGem = sp._active_gems.back()
	check(g_fresh.visible and g_fresh.monitoring and not g_fresh.is_shield_suppressed,
		"%s: gem spawned after restart is visible and collectible" % label)

func _run() -> void:
	var main = load("res://scenes/main/Main.tscn").instantiate()
	root.add_child(main)
	await _step_frames(5)

	await _verify_difficulty(main, 0, "Easy")
	await _verify_difficulty(main, 1, "Medium")
	await _verify_difficulty(main, 2, "Hard")

	main.queue_free()
	await process_frame

	print("\n==========================================")
	print("Failures: ", failures)
	print("==========================================")
	quit(1 if failures > 0 else 0)
