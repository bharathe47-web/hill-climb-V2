extends SceneTree

## Verifies that losing a life in Survival Mode (Easy, Medium, Hard) preserves gem collection progress
## and earned 5/5 shield readiness, while fresh run and game-over restarts reset cleanly.
## Run: godot --headless --path . -s tests/test_survival_gem_preservation.gd

const SurvivalGemClass = preload("res://scripts/modes/survival/collectibles/SurvivalGem.gd")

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

func _spawn_and_collect_gem(surv: Node) -> Node:
	var sp = surv.get("collectible_spawner")
	var veh = surv.get("vehicle")
	var gem := SurvivalGemClass.new()
	surv.obstacle_container.add_child(gem)
	gem.collected.connect(sp._on_gem_collected)
	gem._on_body_entered(veh)
	return gem

func _deal_obstacle_hit(surv: Node, obs_id: String = "test_obs") -> bool:
	surv.is_invulnerable = false
	surv._invulnerability_timer = 0.0
	var obs := Node2D.new()
	obs.set("can_damage_vehicle", true)
	obs.set("has_touched_ground", false)
	surv.add_child(obs)
	var hit: bool = surv.register_obstacle_hit(obs_id, obs)
	obs.queue_free()
	return hit

func _verify_difficulty(main: Node, diff: int, label: String) -> void:
	print("\n=== Difficulty: %s ===" % label)
	main.load_survival(diff)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)

	var surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	var sp = surv.collectible_spawner
	sp.clear_all()
	sp._next_coin_x = 1e9
	sp._next_fuel_x = 1e9
	sp._next_gem_x = 1e9

	var hud = surv.hud
	var shield = surv.shield
	var gem_label: Label = hud.get("_survival_gem_label")
	var shield_btn: TextureButton = hud.get("_survival_shield_button")

	check(surv.current_lives == 3 and shield.gems == 0, "%s: starts with 3 hearts and 0/5 gems" % label)
	check(gem_label.text == "0/5", "%s: HUD displays 0/5 initially" % label)

	# 1. Collect 3 gems through real gem pickup path (+ test duplicate body_entered guard on first gem)
	var g1 = _spawn_and_collect_gem(surv)
	g1._on_body_entered(surv.vehicle) # duplicate touch must not double count
	check(shield.gems == 1, "%s: single gem pickup counts once despite duplicate touch" % label)
	_spawn_and_collect_gem(surv)
	_spawn_and_collect_gem(surv)
	await _step_frames(2)
	check(surv.current_lives == 3, "%s: still 3 hearts after 3 gems" % label)
	check(shield.gems == 3 and gem_label.text == "3/5", "%s: 3/5 gems collected (HUD=%s)" % [label, gem_label.text])

	# 2. Lose 1st life -> 2 hearts, gems stay 3/5
	check(_deal_obstacle_hit(surv, "food_1"), "%s: 1st obstacle hit registers" % label)
	await _step_frames(2)
	check(surv.current_lives == 2, "%s: health decreases to 2 hearts" % label)
	check(shield.gems == 3 and gem_label.text == "3/5", "%s: 1st heart loss preserves 3/5 gems (HUD=%s)" % [label, gem_label.text])

	# 3. Lose 2nd life -> 1 heart, gems stay 3/5
	check(_deal_obstacle_hit(surv, "food_2"), "%s: 2nd obstacle hit registers" % label)
	await _step_frames(2)
	check(surv.current_lives == 1, "%s: health decreases to 1 heart" % label)
	check(shield.gems == 3 and gem_label.text == "3/5", "%s: 2nd heart loss preserves 3/5 gems (HUD=%s)" % [label, gem_label.text])

	# 4. Collect 4th gem -> 4/5
	_spawn_and_collect_gem(surv)
	await _step_frames(2)
	check(shield.gems == 4 and gem_label.text == "4/5", "%s: 4th gem increments 3/5 -> 4/5 (HUD=%s)" % [label, gem_label.text])

	# 5. Collect 5th gem -> shield charge unlocked
	_spawn_and_collect_gem(surv)
	await _step_frames(2)
	check(shield.has_charge == true and shield.gems == 0, "%s: 5th gem unlocks shield charge" % label)
	check(not shield_btn.disabled, "%s: shield button unlocked at 5/5" % label)

	# 6. Collect 1 extra gem (1/5) + fresh run test for 5/5 preservation under damage
	surv.start_run()
	await _step_frames(4)
	check(surv.current_lives == 3 and shield.gems == 0 and not shield.has_charge and gem_label.text == "0/5",
		"%s: start_run() resets lives=3 and gems=0/5" % label)

	for i in 5:
		_spawn_and_collect_gem(surv)
	_spawn_and_collect_gem(surv) # banked 1/5 while 5/5 charge ready
	await _step_frames(2)
	check(shield.has_charge == true and shield.gems == 1 and gem_label.text == "1/5",
		"%s: completed 5/5 charge + 1/5 banked ready before hit" % label)

	check(_deal_obstacle_hit(surv, "hit_after_ready"), "%s: damage after 5/5 ready succeeds" % label)
	await _step_frames(2)
	check(surv.current_lives == 2, "%s: life dropped 3 -> 2 after ready hit" % label)
	check(shield.has_charge == true and not shield_btn.disabled, "%s: completed 5/5 shield readiness preserved after life loss" % label)
	check(shield.gems == 1 and gem_label.text == "1/5", "%s: banked 1/5 progress preserved after life loss" % label)
	check(surv.handle_survival_shield_button() and shield.is_protecting(),
		"%s: preserved shield charge can still be activated cleanly" % label)

	# 7. Rollover recovery also preserves gem progress when lives remain
	surv.start_run()
	await _step_frames(4)
	_spawn_and_collect_gem(surv)
	_spawn_and_collect_gem(surv)
	await _step_frames(2)
	surv._lose_life_and_recover("rollover")
	await _step_frames(2)
	check(surv.current_lives == 2 and shield.gems == 2 and gem_label.text == "2/5",
		"%s: rollover life loss preserves 2/5 gems" % label)

	# 8. Game over & retry restart clear gem progress and shield state cleanly
	surv.extra_life_used = true
	_deal_obstacle_hit(surv, "fatal_1")
	_deal_obstacle_hit(surv, "fatal_2")
	await _step_frames(3)
	check(surv.current_state == surv.RunState.FINISHED, "%s: exhausted lives enters FINISHED state" % label)
	check(not shield.has_charge and not shield.is_active and shield.gems == 0 and gem_label.text == "0/5",
		"%s: game over clears gem progress and shield state" % label)

	surv._on_retry_pressed()
	await _step_frames(4)
	check(surv.current_state == surv.RunState.PLAYING and surv.current_lives == 3, "%s: retry starts clean active run" % label)
	check(shield.gems == 0 and not shield.has_charge and gem_label.text == "0/5",
		"%s: retry after game over initializes 0/5 gems" % label)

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
