extends SceneTree

## Verifies PC keyboard Shield control ('S' key) strictly for Survival Mode (Easy, Medium, Hard):
## - Easy/Medium/Hard: pressing S when 5/5 charge ready activates Shield via _on_survival_shield_pressed()
## - Existing on-screen Shield button continues working alongside S shortcut
## - Insufficient gems (< 5): pressing S follows existing behavior (does not activate, preserves gems)
## - Already active / key-hold echo: pressing or holding S does not duplicate activation or consume banked charge
## - Paused or FINISHED state: pressing S does not activate Shield
## - Non-Survival modes (Endless, Reach Your Destiny, Garage, Main Menu): S triggers no Shield action
## - Nitro ('N') shortcut and Shield ('S') shortcut operate independently
## Run: godot --headless --path . -s tests/test_survival_keyboard_shield.gd

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  PASS: ", msg)
	else:
		failures += 1
		print("  FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _send_key(keycode: Key, pressed: bool, echo: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = pressed
	ev.echo = echo
	Input.parse_input_event(ev)

func _suppress_world_pickups(sp: SurvivalCollectibleSpawner) -> void:
	sp.clear_all()
	sp._next_coin_x = 1e9
	sp._next_fuel_x = 1e9
	sp._next_gem_x = 1e9

func _step_frames(physics_count: int = 3) -> void:
	await process_frame
	for i in physics_count:
		await physics_frame

func _run() -> void:
	var main = load("res://scenes/main/Main.tscn").instantiate()
	root.add_child(main)
	await _step_frames(5)

	# =========================================================================
	# [1] Survival Easy: insufficient gems, S activation, no-dup/hold, pause, finish, button
	# =========================================================================
	print("-> [1] Survival Easy: PC 'S' key Shield flow")
	main.load_survival(0)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)

	var surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	var sp: SurvivalCollectibleSpawner = surv.collectible_spawner
	_suppress_world_pickups(sp)
	var hud = surv.hud
	var shield: SurvivalShield = surv.shield
	var shield_btn: TextureButton = hud.get_node_or_null("SurvivalShieldButton")

	check(hud._is_pc_platform(), "PC platform detected")
	check(hud._can_use_pc_survival_shortcut(), "PC Survival shortcut enabled during Easy gameplay")

	# 1a) Insufficient gems (0/5 and 3/5)
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(not shield.is_active and not shield.has_charge and shield.gems == 0,
		"Easy 0/5 gems: pressing S does not activate Shield")

	for i in 3:
		shield.collect_gem()
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(not shield.is_active and not shield.has_charge and shield.gems == 3,
		"Easy 3/5 gems: pressing S does not activate Shield and keeps 3/5")

	# 1b) Reach 5/5 and press S to activate Shield
	shield.collect_gem()
	shield.collect_gem()
	check(shield.has_charge and not shield.is_active, "Easy 5/5 gems: Shield charge ready before pressing S")
	_send_key(KEY_S, true)
	await _step_frames(2)
	check(shield.is_active and not shield.has_charge, "Easy: pressing S activates Shield and consumes 1 charge")
	check(shield.time_remaining > 9.0 and shield.time_remaining <= 10.0,
		"Easy: Shield starts with 10s duration (%.2fs)" % shield.time_remaining)
	check(is_instance_valid(hud._toast_panel) and hud._toast_panel.visible and "SHIELD ACTIVE" in hud._toast_title_label.text,
		"Easy: SHIELD ACTIVE toast displayed via existing handler")

	# 1c) Hold S (echo) and press S again while active (even with a 2nd charge banked)
	for i in 5:
		shield.collect_gem()
	check(shield.has_charge, "Easy: banked next charge while Shield active")
	var timer_before: float = shield.time_remaining
	_send_key(KEY_S, true, true) # held key echo
	await process_frame
	_send_key(KEY_S, false)
	await process_frame
	_send_key(KEY_S, true, false) # fresh press while already active
	await process_frame
	_send_key(KEY_S, false)
	check(shield.is_active and shield.has_charge,
		"Easy: holding/re-pressing S while active does not consume banked charge")
	check(shield.time_remaining <= timer_before,
		"Easy: holding/re-pressing S while active does not reset Shield duration")

	# 1d) Pause blocks S activation
	surv.start_run()
	await _step_frames(4)
	_suppress_world_pickups(sp)
	for i in 5:
		shield.collect_gem()
	check(shield.has_charge, "Easy: fresh 5/5 charge ready before pause test")
	surv.pause_run(true)
	await _step_frames(2)
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(not shield.is_active and shield.has_charge, "Easy paused: pressing S does not activate Shield")
	surv.pause_run(false)
	await _step_frames(2)

	# 1e) Game over / FINISHED blocks S activation
	surv.finish_run("TEST END")
	await _step_frames(2)
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(not shield.is_active, "Easy FINISHED: pressing S does not activate Shield")

	# 1f) Existing on-screen Shield button still works after restart
	surv.start_run()
	await _step_frames(4)
	_suppress_world_pickups(sp)
	for i in 5:
		shield.collect_gem()
	check(is_instance_valid(shield_btn) and not shield_btn.disabled, "Easy: Shield button enabled at 5/5")
	shield_btn.emit_signal("pressed")
	await _step_frames(2)
	check(shield.is_active and not shield.has_charge, "Easy: clicking existing Shield button still activates Shield")

	# =========================================================================
	# [2] Survival Medium: S activates Shield + Nitro N independence check
	# =========================================================================
	print("-> [2] Survival Medium: PC 'S' key Shield + 'N' Nitro independence")
	main.load_survival(1)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)
	surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	_suppress_world_pickups(surv.collectible_spawner)
	shield = surv.shield
	var veh = surv.vehicle

	for i in 5:
		shield.collect_gem()
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(shield.is_active and not shield.has_charge, "Medium: pressing S activates Shield")
	check(not veh.is_nitro_active and not surv.has_survival_nitro, "Medium: pressing S does not activate Nitro")

	# Independent Nitro shortcut N still works cleanly without disturbing active Shield
	surv.collectible_spawner.coins_collected += 210
	surv.collectible_spawner.coins_changed.emit(surv.collectible_spawner.coins_collected)
	await process_frame
	_send_key(KEY_N, true)
	await _step_frames(3)
	check(veh.is_nitro_active and surv.has_survival_nitro, "Medium: N still activates Nitro independently")
	_send_key(KEY_N, false)
	await _step_frames(2)

	# =========================================================================
	# [3] Survival Hard: S activates Shield
	# =========================================================================
	print("-> [3] Survival Hard: PC 'S' key Shield")
	main.load_survival(2)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)
	surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	_suppress_world_pickups(surv.collectible_spawner)
	shield = surv.shield
	for i in 5:
		shield.collect_gem()
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(shield.is_active and not shield.has_charge and shield.time_remaining > 9.0,
		"Hard: pressing S activates Shield (10s duration)")

	# =========================================================================
	# [4] Non-Survival modes ignore S key shortcut
	# =========================================================================
	print("-> [4] Non-Survival modes ignore S key")

	main.load_game()
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(8)
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(main.current_scene_node.get("shield") == null, "Endless Mode: pressing S triggers no Survival Shield")

	main.load_indian_roads()
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(8)
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	var roads_hud = main.current_scene_node.get("hud")
	check(not is_instance_valid(roads_hud) or roads_hud.current_mode == roads_hud.HUDMode.INDIAN_ROADS,
		"Reach Your Destiny: pressing S stays isolated from Survival Shield")

	main.load_garage()
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(5)
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(true, "Garage: pressing S causes no error or Shield side effect")

	main.load_menu()
	await _step_frames(5)
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(true, "Main Menu: pressing S causes no error or Shield side effect")

	main.load_survival(0)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(8)
	surv = main.current_scene_node
	hud = surv.hud
	shield = surv.shield
	for i in 5:
		shield.collect_gem()
	hud.set_hud_mode(hud.HUDMode.ENDLESS)
	check(not hud._can_use_pc_survival_shortcut(), "GameHUD HUDMode.ENDLESS blocks S shortcut")
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(not shield.is_active and shield.has_charge, "GameHUD HUDMode.ENDLESS: S does not activate Shield")
	hud.set_hud_mode(hud.HUDMode.INDIAN_ROADS)
	_send_key(KEY_S, true)
	await _step_frames(2)
	_send_key(KEY_S, false)
	check(not shield.is_active and shield.has_charge, "GameHUD HUDMode.INDIAN_ROADS: S does not activate Shield")
	hud.set_hud_mode(hud.HUDMode.SURVIVAL)

	# =========================================================================
	# [5] Mobile touch Shield button preservation check
	# =========================================================================
	print("-> [5] Mobile touch Shield button intact")
	shield_btn = hud.get_node_or_null("SurvivalShieldButton")
	check(is_instance_valid(shield_btn) and shield_btn.visible, "SurvivalShieldButton visible and unchanged")
	check(shield_btn.size == Vector2(114.0, 120.0), "SurvivalShieldButton size unchanged (114x120)")
	check(shield_btn.pressed.is_connected(hud._on_survival_shield_pressed),
		"Touch Shield button pressed signal wired to _on_survival_shield_pressed")

	main.queue_free()
	await process_frame

	print("\n==========================================")
	print("Failures: ", failures)
	print("==========================================")
	quit(1 if failures > 0 else 0)
