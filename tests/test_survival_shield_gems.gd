extends SceneTree

## Survival Gemstone + Shield regression tests.
## Run: godot --headless --path . -s tests/test_survival_shield_gems.gd

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _await_physics(frames: int = 2) -> void:
	for _i in frames:
		await physics_frame

func _setup() -> Dictionary:
	var scn: PackedScene = load("res://scenes/modes/survival/Survival.tscn")
	var survival: Node = scn.instantiate()
	get_root().add_child(survival)
	await create_timer(0.6).timeout
	var hud := survival.get_node_or_null("UILayer/SurvivalHUD")
	return {"survival": survival, "hud": hud}

func _teardown(ctx: Dictionary) -> void:
	var survival: Node = ctx.get("survival")
	if is_instance_valid(survival):
		survival.queue_free()
	await _await_physics(3)

func _run() -> void:
	print("\n=== SURVIVAL SHIELD + GEMS ===")
	await _test_gem_progress_and_charge()
	await _test_shield_activation_timer_and_deflection()
	await _test_recharge_rules()
	await _test_gem_spawning()
	await _test_obstacle_deflection()
	await _test_reset_clears_state()

	print("\n==============================")
	if failures == 0:
		print("ALL SHIELD/GEM TESTS PASSED")
	else:
		print("%d FAILURE(S)" % failures)
	print("==============================\n")
	quit(failures)

func _test_gem_progress_and_charge() -> void:
	print("\n-- Gem progress / charge --")
	var ctx := await _setup()
	var survival: Node = ctx["survival"]
	var hud: Node = ctx["hud"]
	var shield: Node = survival.get("shield")

	check(is_instance_valid(shield), "SurvivalShield created")
	check(shield.gems == 0, "Gems start at 0")
	check(shield.has_charge == false, "No charge initially")
	check(shield.is_active == false, "Shield inactive initially")

	var gem_btn: Control = hud.get("_survival_shield_button") if is_instance_valid(hud) else null
	var gem_label: Label = hud.get("_survival_gem_label") if is_instance_valid(hud) else null
	check(is_instance_valid(gem_btn), "HUD shield button exists")
	check(is_instance_valid(gem_btn) and gem_btn.disabled, "Shield button locked with 0 gems")
	check(is_instance_valid(gem_label) and gem_label.text == "0/5", "HUD gem counter shows 0/5")

	for i in 4:
		shield.collect_gem()
	check(shield.gems == 4, "4 gems collected => 4/5 progress")
	check(shield.has_charge == false, "No charge at 4 gems")

	var unlocked: bool = shield.collect_gem()
	check(unlocked, "5th gem unlocks charge")
	check(shield.has_charge == true, "Charge ready at 5 gems")
	check(shield.gems == 0, "Gem progress resets after charge unlock")

	# Extra gem while charge ready should not silently consume into a second charge
	shield.collect_gem()
	check(shield.has_charge == true, "Charge still ready")
	check(shield.gems == 1, "Extra gem stored as progress, not lost")

	if is_instance_valid(hud):
		check(hud.get("_survival_shield_ready") == true, "HUD sees shield ready")
		check(hud.get("_survival_gems_collected") == 1, "HUD gem counter updated")
		check(is_instance_valid(gem_btn) and not gem_btn.disabled, "HUD shield button unlocked when ready")
		check(is_instance_valid(gem_label) and gem_label.text == "1/5", "HUD gem counter shows 1/5")

	# Layout: shield button must not overlap the pedals, speedometer or coin panel.
	if is_instance_valid(gem_btn):
		var shield_rect: Rect2 = gem_btn.get_global_rect()
		var viewport_rect: Rect2 = hud.get_viewport_rect()
		check(viewport_rect.encloses(shield_rect), "Shield button is fully on screen")
		for path in ["TouchControls/BrakePedal", "TouchControls/GasPedal", "SpeedometerGauge"]:
			var other := hud.get_node_or_null(path) as Control
			if is_instance_valid(other) and other.visible:
				check(not shield_rect.intersects(other.get_global_rect()), "Shield button does not overlap %s" % path)
		if is_instance_valid(hud.get("coins_panel")):
			var coins_rect: Rect2 = (hud.get("coins_panel") as Control).get_global_rect()
			check(not shield_rect.intersects(coins_rect), "Shield button does not overlap coins panel")

	# Ready is never auto-activated; only an explicit button press activates it.
	check(shield.is_active == false, "Charge does not auto-activate")
	if is_instance_valid(gem_btn):
		gem_btn.emit_signal("pressed")
		check(shield.is_active == true, "HUD button press activates the shield")
		check(shield.has_charge == false, "Button press consumes the single charge")
	await _teardown(ctx)

func _test_shield_activation_timer_and_deflection() -> void:
	print("\n-- Activation / timer / deflection --")
	var ctx := await _setup()
	var survival: Node = ctx["survival"]
	var hud: Node = ctx["hud"]
	var shield: Node = survival.get("shield")

	for i in 5:
		shield.collect_gem()
	check(shield.has_charge == true, "Charge ready")

	var activated: bool = shield.activate()
	check(activated, "Manual activation succeeds")
	check(shield.is_active == true, "Shield active")
	check(shield.has_charge == false, "Charge consumed on activation")
	check(shield.time_remaining > 9.0, "Timer starts near 10s")

	# Obstacle hit should be absorbed, not deduct life.
	var lives_before: int = int(survival.current_lives)
	var obs := Node2D.new()
	obs.set("can_damage_vehicle", true)
	obs.set("has_touched_ground", false)
	survival.add_child(obs)
	var damaged: bool = survival.register_obstacle_hit("test_food", obs)
	check(damaged == false, "register_obstacle_hit returns false while shield active")
	check(int(survival.current_lives) == lives_before, "No life lost while shield active")
	obs.queue_free()

	# Simulate timer expiry
	shield.time_remaining = 0.05
	await _await_physics(10)
	check(shield.is_active == false, "Shield expires at 0")
	check(shield.has_charge == false, "No charge after expiry")

	# After expiry, obstacle should damage again
	var obs2 := Node2D.new()
	obs2.set("can_damage_vehicle", true)
	obs2.set("has_touched_ground", false)
	survival.add_child(obs2)
	survival.is_invulnerable = false
	survival._invulnerability_timer = 0.0
	var damaged2: bool = survival.register_obstacle_hit("test_food", obs2)
	check(damaged2 == true, "Obstacle damages after shield expires")
	check(int(survival.current_lives) == lives_before - 1, "Life deducted after expiry")
	obs2.queue_free()

	if is_instance_valid(hud):
		check(hud.get("_survival_shield_active") == false, "HUD reflects inactive shield")
	await _teardown(ctx)

func _test_recharge_rules() -> void:
	print("\n-- Recharge during / after active shield --")
	var ctx := await _setup()
	var survival: Node = ctx["survival"]
	var shield: Node = survival.get("shield")

	# Collect a fresh 5 gems while the shield is active: a new single charge is stored.
	for i in 5:
		shield.collect_gem()
	shield.activate()
	for i in 5:
		shield.collect_gem()
	check(shield.has_charge == true, "Gems collected during active shield earn the next charge")
	check(shield.gems == 0, "Gem progress resets when that charge unlocks")
	shield.time_remaining = 0.05
	await _await_physics(10)
	check(shield.is_active == false, "Active shield ends normally")
	check(shield.has_charge == true, "Next charge survives shield expiry")
	check(shield.gems == 0, "No extra gems consumed on expiry")

	# Gems banked while a charge is already ready must not be silently consumed.
	shield.reset_run(false)
	for i in 5:
		shield.collect_gem()
	check(shield.has_charge == true, "First charge ready")
	for i in 5:
		shield.collect_gem()
	check(shield.has_charge == true, "Charge still just one")
	check(shield.gems == 5, "Five extra gems are banked, not consumed")
	shield.activate()
	check(shield.is_active == true, "Shield activates after banking gems")
	check(shield.gems == 5, "Banked gems stay while shield is active")
	shield.time_remaining = 0.05
	await _await_physics(10)
	check(shield.has_charge == true, "Banked gems become the next charge after expiry")
	check(shield.gems == 0, "Banked gems converted once, not duplicated")
	await _teardown(ctx)

func _test_gem_spawning() -> void:
	print("\n-- Gem spawning / signal wiring --")
	var ctx := await _setup()
	var survival: Node = ctx["survival"]
	var sp: Node = survival.get("collectible_spawner")
	var vehicle: Node = survival.get("vehicle")
	var shield: Node = survival.get("shield")
	check(is_instance_valid(sp), "Collectible spawner exists")
	check(is_instance_valid(vehicle), "Vehicle exists")
	var before: int = (sp.get("_active_gems") as Array).size()
	vehicle.global_position = Vector2(vehicle.global_position.x + 2200.0, vehicle.global_position.y)
	sp.tick(0.016)
	var active_gems: Array = sp.get("_active_gems")
	check(active_gems.size() > before, "Spawner creates gemstones along the route")
	if active_gems.size() > 0:
		var gem: Node = active_gems[0]
		gem.collected.emit(gem)
		check(shield.gems == 1, "Gem pickup signal feeds shield progress")
	await _teardown(ctx)

func _test_obstacle_deflection() -> void:
	print("\n-- Real obstacle deflection --")
	var ctx := await _setup()
	var survival: Node = ctx["survival"]
	var shield: Node = survival.get("shield")
	var vehicle: Node = survival.get("vehicle")
	for i in 5:
		shield.collect_gem()
	shield.activate()
	var lives_before: int = int(survival.current_lives)

	var scn: PackedScene = load("res://scenes/modes/survival/obstacles/samosa_obstacle.tscn")
	var obs: Node = scn.instantiate()
	survival.add_child(obs)
	obs.global_position = vehicle.global_position + Vector2(10.0, -20.0)
	obs._check_vehicle_collision(vehicle)
	check(obs.get("_deflected") == true, "Food obstacle flagged as deflected")
	check(obs.get("_has_hit") == false, "Food obstacle did not register a damaging hit")
	check(not obs.is_queued_for_deletion(), "Deflected food obstacle is not destroyed")
	var vel: Vector2 = obs.get("_current_velocity")
	check(vel.y < 0.0, "Deflected food obstacle bounces upward")
	check(int(survival.current_lives) == lives_before, "Deflection costs no life")

	# Repeated contact while protected must not re-trigger damage/deflection callbacks.
	obs._check_vehicle_collision(vehicle)
	check(int(survival.current_lives) == lives_before, "Repeated contact still costs no life")
	obs.queue_free()
	await _teardown(ctx)

func _test_reset_clears_state() -> void:
	print("\n-- Reset clears shield/gems --")
	var ctx := await _setup()
	var survival: Node = ctx["survival"]
	var shield: Node = survival.get("shield")
	for i in 5:
		shield.collect_gem()
	shield.activate()
	check(shield.is_active == true, "Active before reset")

	survival.start_run()
	await _await_physics(3)
	check(shield.is_active == false, "Reset clears active shield")
	check(shield.has_charge == false, "Reset clears charge")
	check(shield.gems == 0, "Reset clears gem progress")
	check(shield.time_remaining == 0.0, "Reset clears timer")

	# game over also clears
	for i in 5:
		shield.collect_gem()
	survival.finish_run("TEST")
	await _await_physics(2)
	check(shield.is_active == false, "Game over clears shield active")
	check(shield.has_charge == false, "Game over clears charge")
	check(shield.gems == 0, "Game over clears gems")
	await _teardown(ctx)
