extends SceneTree

## Comprehensive Fuel Consumption, Collection, Refill & Depletion Verification Suite
## Covers all 10 scenarios across Survival Mode and Endless Mode without modifying car physics.
## Run: godot --headless --path /home/johnwick/cloneeeeee/hill-climb-V2 -s tests/test_fuel_consumption_and_collection.gd

const SurvivalScene: PackedScene = preload("res://scenes/modes/survival/Survival.tscn")
const GameScene: PackedScene = preload("res://scenes/game/Game.tscn")
const GameManagerScript = preload("res://scripts/core/GameManager.gd")

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run_all")

func _run_all() -> void:
	print("\n=================================================================")
	print("--- FUEL CONSUMPTION, COLLECTION, REFILL & DEPLETION TEST SUITE ---")
	print("=================================================================\n")

	await _test_survival_fuel_system()
	await _test_endless_fuel_system()

	print("\n=================================================================")
	if failures == 0:
		print("✓ ALL FUEL SYSTEM VERIFICATION CHECKS PASSED (0 failures)")
		print("=================================================================\n")
		quit(0)
	else:
		print("✗ FUEL SYSTEM CHECKS FAILED (%d failure(s))" % failures)
		print("=================================================================\n")
		quit(1)

func _test_survival_fuel_system() -> void:
	print("-> [PART 1] Testing Survival Mode Fuel Consumption, Refill & Depletion...")
	var surv = SurvivalScene.instantiate()
	assert(surv.get_script() != null, "SurvivalController script must parse cleanly")
	root.add_child(surv)
	for i in 12:
		await physics_frame
		await process_frame

	var veh = surv.vehicle
	var hud = surv.hud
	var sp = surv.collectible_spawner

	# 1. Start at 100%
	check(is_instance_valid(veh), "Survival vehicle present")
	check(is_equal_approx(float(veh.current_fuel), 100.0), "1. Run starts with 100% fuel")
	check(is_equal_approx(float(hud.fuel_bar.value), 100.0), "1b. Top-left fuel bar starts at 100%")
	check(hud.fuel_percentage_label.text == "100%", "1c. Fuel percentage label starts at 100%")

	# 2. Drive normally -> fuel decreases gradually, bar & label stay synced
	var fuel_before_drive: float = float(veh.current_fuel)
	Input.action_press("accelerate")
	for i in 60:
		await physics_frame
		await process_frame
	Input.action_release("accelerate")
	var fuel_after_accel: float = float(veh.current_fuel)
	check(fuel_after_accel < fuel_before_drive - 0.5, "2a. Fuel decreases gradually while driving (%.2f -> %.2f)" % [fuel_before_drive, fuel_after_accel])
	check(is_equal_approx(float(hud.fuel_bar.value), fuel_after_accel), "2b. Top-left fuel bar stays synced with fuel level")
	check(hud.fuel_percentage_label.text == "%d%%" % int(fuel_after_accel), "2c. Fuel label (%s) matches percentage" % hud.fuel_percentage_label.text)

	# 2d. Coasting while moving also drains at configurable idle driving rate
	var fuel_before_coast: float = float(veh.current_fuel)
	for i in 30:
		await physics_frame
		await process_frame
	check(float(veh.current_fuel) < fuel_before_coast, "2d. Fuel continues gradual drain while car coasts/moves (%.2f -> %.2f)" % [fuel_before_coast, float(veh.current_fuel)])

	# 3-5. Red fuel tank collection: immediate refill, disappears, no double-collect, clamped to 100%
	if veh is RigidBody2D:
		veh.linear_velocity = Vector2.ZERO
	await physics_frame
	veh.current_fuel = 40.0
	veh.fuel_changed.emit(veh.current_fuel, veh.max_fuel)
	await process_frame
	var fuel_scene: PackedScene = load("res://scenes/modes/survival/collectibles/survival_fuel_can.tscn")
	var can_pos: Vector2 = veh.global_position
	sp._make_pickup(fuel_scene, can_pos, sp.fuel_amount)
	var spawned_can = sp._active.back()
	check(is_instance_valid(spawned_can) and spawned_can.kind == SurvivalCollectible.Kind.FUEL, "3a. Red fuel can instantiated")
	for i in 5:
		if veh is RigidBody2D:
			veh.linear_velocity.x = 0.0
		await physics_frame
		await process_frame
	var expected_after_pickup: float = 40.0 + float(sp.fuel_amount)
	check(is_equal_approx(float(veh.current_fuel), expected_after_pickup), "3b. Fuel increases immediately on red fuel can collection (40 -> %.1f)" % float(veh.current_fuel))
	check(is_equal_approx(float(hud.fuel_bar.value), float(veh.current_fuel)), "3c. Top-left fuel bar updates immediately on refill")
	check(spawned_can.is_collected, "4a. Collected fuel can flagged collected")

	# Re-trigger body entered -> must not double collect
	var fuel_after_first_can: float = float(veh.current_fuel)
	spawned_can._on_body_entered(veh)
	await process_frame
	check(is_equal_approx(float(veh.current_fuel), fuel_after_first_can), "4b. Same fuel can cannot be collected twice")
	await create_timer(0.95).timeout
	check(not is_instance_valid(spawned_can), "4c. Collected fuel can disappears / is freed after pop animation")

	# Clamp to 100%
	veh.current_fuel = 90.0
	veh.fuel_changed.emit(veh.current_fuel, veh.max_fuel)
	await process_frame
	sp._make_pickup(fuel_scene, veh.global_position, sp.fuel_amount)
	for i in 4:
		if veh is RigidBody2D:
			veh.linear_velocity.x = 0.0
		await physics_frame
		await process_frame
	check(float(veh.current_fuel) <= float(veh.max_fuel) and is_equal_approx(float(veh.current_fuel), 100.0), "5. Fuel refill clamps strictly at 100%% (got %.2f)" % float(veh.current_fuel))

	# Low-fuel threshold check
	veh.consume_fuel(85.0)
	await process_frame
	check(float(veh.current_fuel) <= 20.0 and hud._is_low_fuel == true, "6. Low-fuel warning state activates <= 20%")

	# 7. Pause stops fuel drain
	surv.pause_run(true)
	await process_frame
	var fuel_while_paused: float = float(veh.current_fuel)
	Input.action_press("accelerate")
	for i in 25:
		await process_frame
	Input.action_release("accelerate")
	check(is_equal_approx(float(veh.current_fuel), fuel_while_paused), "7. Fuel stops decreasing while game is paused")
	surv.pause_run(false)
	await process_frame

	# 8. Fuel depletion triggers game over once & locks driving
	var finished_count: Array[int] = [0]
	var last_reason: Array[String] = [""]
	surv.run_finished.connect(func(_t, _d, reason):
		finished_count[0] += 1
		last_reason[0] = reason
	)
	veh.current_fuel = 0.0
	veh.fuel_changed.emit(0.0, veh.max_fuel)
	# Never negative even on extra consume_fuel calls
	veh.consume_fuel(10.0)
	check(float(veh.current_fuel) >= 0.0 and is_equal_approx(float(veh.current_fuel), 0.0), "8a. Fuel never becomes negative")

	# Wait for coasted stop grace period
	for i in 90:
		if veh is RigidBody2D:
			veh.linear_velocity = Vector2.ZERO
		await physics_frame
		await process_frame
		if surv.current_state == surv.RunState.FINISHED:
			break

	# Wait extra frames to verify game over never fires twice
	for i in 20:
		await process_frame
	surv.finish_run("DUPLICATE_CALL")
	await process_frame

	check(surv.current_state == surv.RunState.FINISHED, "8b. Survival run enters FINISHED state on fuel depletion")
	check(last_reason[0] == "OUT OF FUEL!", "8c. Finish reason reports 'OUT OF FUEL!' (got '%s')" % last_reason[0])
	check(finished_count[0] == 1, "8d. Game-over state triggered strictly ONCE (count=%d)" % finished_count[0])
	check(surv.game_over_panel.visible == true, "8e. GameOverPanel becomes visible on fuel depletion")
	check(veh.is_active == false, "8f. Player cannot continue driving after fuel-depletion game over")

	# 9. Restart resets fuel to 100%
	surv.restart_run()
	for i in 10:
		await physics_frame
		await process_frame
	check(surv.current_state == surv.RunState.PLAYING, "9a. Restart restores PLAYING state")
	check(is_equal_approx(float(veh.current_fuel), 100.0), "9b. Fuel resets to 100% on restart")
	check(is_equal_approx(float(hud.fuel_bar.value), 100.0), "9c. HUD fuel bar resets to 100% on restart")
	check(surv.game_over_panel.visible == false, "9d. GameOverPanel hides cleanly on restart")
	check(veh.is_active == true and hud._is_low_fuel == false, "9e. Vehicle active and low-fuel warning cleared on restart")

	surv.queue_free()
	await process_frame

func _test_endless_fuel_system() -> void:
	print("\n-> [PART 2] Testing Endless Mode (Game.tscn) Fuel & Physics Isolation...")
	var game = GameScene.instantiate()
	root.add_child(game)
	for i in 15:
		await physics_frame
		await process_frame

	var gm = game.game_manager
	var veh = game.vehicle
	var hud = game.hud

	check(is_equal_approx(float(veh.current_fuel), 100.0) and gm.current_state == GameManagerScript.RunState.PLAYING, "Endless run starts PLAYING at 100% fuel")
	check(is_equal_approx(float(hud.fuel_bar.value), 100.0), "Endless HUD fuel bar starts at 100%")

	# Drive forward -> physics movement + gradual fuel drain
	var start_x: float = veh.global_position.x
	Input.action_press("accelerate")
	for i in 45:
		await physics_frame
		await process_frame
	Input.action_release("accelerate")
	check(veh.global_position.x > start_x + 40.0, "10a. Car physics drives forward smoothly")
	check(float(veh.current_fuel) < 100.0 and float(gm.current_fuel) == float(veh.current_fuel), "10b. Endless fuel drains and stays synced with GameManager")

	# Pause check
	gm.pause_run(true)
	await process_frame
	var paused_fuel: float = float(veh.current_fuel)
	Input.action_press("accelerate")
	for i in 20:
		await process_frame
	Input.action_release("accelerate")
	check(is_equal_approx(float(veh.current_fuel), paused_fuel), "Endless fuel stops draining while paused")
	gm.pause_run(false)
	await process_frame

	game.queue_free()
	await process_frame
