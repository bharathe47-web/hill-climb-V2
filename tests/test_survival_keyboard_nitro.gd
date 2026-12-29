extends SceneTree

## Verifies PC keyboard Nitro control ('N' key) strictly for Survival Mode (Easy, Medium, Hard):
## - Survival Easy/Med/Hard: pressing N activates Nitro via existing button activation logic
## - Existing on-screen Nitro button continues working alongside N shortcut
## - Unavailable Nitro (< 200 coins): pressing N triggers existing warning toast and blocks activation
## - Already active Nitro: pressing N (including echo / duplicate press) does not duplicate purchase/activation
## - Releasing N deactivates boost cleanly; pausing releases held N cleanly
## - Non-Survival screens (Endless, Reach Your Destiny, Garage, Main Menu): N does NOT activate Nitro
## - PC vs Mobile gating preserves mobile touch behavior without UI or button changes
## Run: godot --headless --path . -s tests/test_survival_keyboard_nitro.gd

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  PASS: ", msg)
	else:
		failures += 1
		print("  FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _send_key_n(pressed: bool, echo: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_N
	ev.physical_keycode = KEY_N
	ev.pressed = pressed
	ev.echo = echo
	Input.parse_input_event(ev)

func _give_coins(sp: SurvivalCollectibleSpawner, amount: int) -> void:
	sp.coins_collected += amount
	sp.coins_changed.emit(sp.coins_collected)

func _suppress_world_pickups(sp: SurvivalCollectibleSpawner) -> void:
	sp.clear_all()
	sp._next_coin_x = 1e9
	sp._next_fuel_x = 1e9

func _step_frames(physics_count: int = 3) -> void:
	await process_frame
	for i in physics_count:
		await physics_frame

func _run() -> void:
	var main = load("res://scenes/main/Main.tscn").instantiate()
	root.add_child(main)
	await _step_frames(5)

	# =========================================================================
	# [1] Survival Easy: unavailable, purchase+activate, no-dup, release, reuse, pause, button
	# =========================================================================
	print("-> [1] Survival Easy: PC 'N' key full flow")
	main.load_survival(0)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)

	var surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	var sp: SurvivalCollectibleSpawner = surv.collectible_spawner
	_suppress_world_pickups(sp)
	var veh = surv.vehicle
	var hud = surv.hud
	var nitro_btn: TextureButton = hud.get_node_or_null("%NitroButton")

	check(hud._is_pc_platform(), "PC platform detected on Linux desktop")
	check(hud.current_mode == hud.HUDMode.SURVIVAL, "HUD is in SURVIVAL mode")
	check(hud._can_use_pc_survival_nitro_shortcut(), "PC Survival Nitro shortcut allowed during Easy gameplay")

	# 1a) Unavailable Nitro (< 200 coins)
	_give_coins(sp, 100)
	await process_frame
	_send_key_n(true)
	await _step_frames(3)
	check(not surv.has_survival_nitro, "Easy <200 coins: pressing N does not unlock Nitro")
	check(not veh.is_nitro_active, "Easy <200 coins: pressing N does not boost vehicle")
	check(sp.coins_collected == 100, "Easy <200 coins: coins unchanged at 100")
	check(is_instance_valid(hud._toast_panel) and hud._toast_panel.visible and "200" in hud._toast_title_label.text,
		"Easy <200 coins: pressing N shows unavailable warning toast")
	_send_key_n(false)
	await process_frame

	# 1b) Unlock & activate via N key with 440 coins (>= 200, enough for a second charge if bugged)
	_give_coins(sp, 340)
	await process_frame
	_send_key_n(true)
	await _step_frames(4)
	check(surv.has_survival_nitro, "Easy >=200 coins: pressing N unlocks Survival Nitro")
	check(surv.survival_nitro_charges == 1, "Easy >=200 coins: purchases exactly 1 charge")
	check(sp.coins_collected == 240, "Easy >=200 coins: deducts 200 coins cleanly (440 -> 240)")
	check(veh.is_nitro_active, "Easy: vehicle boost actively engaged while N is held")
	var nitro_after_press: float = float(veh.current_nitro)
	check(nitro_after_press < float(veh.max_nitro), "Easy: nitro fuel actively burning (%.2f < %.2f)" % [nitro_after_press, float(veh.max_nitro)])

	# 1c) Already active: echo & repeated press must NOT duplicate activation or purchase
	_send_key_n(true, true)
	await _step_frames(2)
	_send_key_n(true, false)
	await _step_frames(2)
	check(surv.survival_nitro_charges == 1 and sp.coins_collected == 240,
		"Easy: echo/repeated N press while active does not duplicate activation or purchase")
	check(veh.is_nitro_active, "Easy: vehicle continues single smooth Nitro boost")

	# 1d) Release N stops boost and preserves remaining tank
	_send_key_n(false)
	await _step_frames(3)
	check(not veh.is_nitro_active, "Easy: releasing N stops boost cleanly")
	check(not Input.is_action_pressed("nitro"), "Easy: Input 'nitro' action released after N release")
	check(surv.has_survival_nitro and float(veh.current_nitro) > 0.0, "Easy: unlocked tank preserved after N release")

	# 1e) Re-press N re-engages existing tank without buying again
	_send_key_n(true)
	await _step_frames(3)
	check(veh.is_nitro_active and surv.survival_nitro_charges == 1 and sp.coins_collected == 240,
		"Easy: pressing N again re-fires unlocked tank without duplicate deduction")

	# 1f) Pausing releases held N and ignores N while paused
	surv.pause_run(true)
	await _step_frames(2)
	check(not hud._keyboard_nitro_held and not Input.is_action_pressed("nitro"),
		"Easy pause: held N state and Input 'nitro' cleared when paused")
	_send_key_n(true)
	await _step_frames(2)
	check(not hud._keyboard_nitro_held, "Easy paused: pressing N does not trigger Nitro while paused")
	_send_key_n(false)
	surv.pause_run(false)
	await _step_frames(2)

	# 1g) Existing on-screen Nitro button still works alongside keyboard shortcut
	nitro_btn.button_down.emit()
	await _step_frames(3)
	check(veh.is_nitro_active, "Easy: on-screen Nitro button still activates boost on PC")
	nitro_btn.button_up.emit()
	await _step_frames(2)
	check(not veh.is_nitro_active, "Easy: releasing on-screen Nitro button stops boost")

	# =========================================================================
	# [2] Survival Medium: N activates Nitro
	# =========================================================================
	print("-> [2] Survival Medium: PC 'N' key activation")
	main.load_survival(1)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)
	surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	_suppress_world_pickups(surv.collectible_spawner)
	veh = surv.vehicle
	_give_coins(surv.collectible_spawner, 220)
	await process_frame
	_send_key_n(true)
	await _step_frames(4)
	check(surv.has_survival_nitro and veh.is_nitro_active and surv.collectible_spawner.coins_collected == 20,
		"Medium: pressing N purchases and activates Nitro (220 -> 20)")
	_send_key_n(false)
	await _step_frames(2)

	# =========================================================================
	# [3] Survival Hard: N activates Nitro
	# =========================================================================
	print("-> [3] Survival Hard: PC 'N' key activation")
	main.load_survival(2)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)
	surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	_suppress_world_pickups(surv.collectible_spawner)
	veh = surv.vehicle
	_give_coins(surv.collectible_spawner, 210)
	await process_frame
	_send_key_n(true)
	await _step_frames(4)
	check(surv.has_survival_nitro and veh.is_nitro_active and surv.collectible_spawner.coins_collected == 10,
		"Hard: pressing N purchases and activates Nitro (210 -> 10)")
	_send_key_n(false)
	await _step_frames(2)

	# =========================================================================
	# [4] Non-Survival Modes: N must NOT activate Nitro
	# =========================================================================
	print("-> [4] Non-Survival modes ignore N key")

	# 4a) Endless Mode
	main.load_game()
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)
	var endless = main.current_scene_node
	var endless_veh = endless.vehicle if "vehicle" in endless else null
	_send_key_n(true)
	await _step_frames(4)
	check(not Input.is_action_pressed("nitro"), "Endless Mode: pressing N does not press 'nitro' action")
	check(is_instance_valid(endless_veh) and not endless_veh.is_nitro_active,
		"Endless Mode: pressing N does not activate vehicle Nitro")
	_send_key_n(false)
	await _step_frames(2)

	# 4b) Reach Your Destiny (Indian Roads)
	main.load_indian_roads()
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(10)
	var roads = main.current_scene_node
	var roads_veh = roads.get("vehicle")
	var roads_hud = roads.get("hud")
	check(not is_instance_valid(roads_hud) or roads_hud.current_mode == roads_hud.HUDMode.INDIAN_ROADS,
		"Reach Your Destiny HUD mode is INDIAN_ROADS")
	_send_key_n(true)
	await _step_frames(4)
	check(not Input.is_action_pressed("nitro"), "Reach Your Destiny: pressing N does not press 'nitro' action")
	if is_instance_valid(roads_veh):
		check(not roads_veh.is_nitro_active, "Reach Your Destiny: pressing N does not activate Nitro")
	_send_key_n(false)
	await _step_frames(2)

	# 4c) Garage
	main.load_garage()
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(6)
	_send_key_n(true)
	await _step_frames(3)
	check(not Input.is_action_pressed("nitro"), "Garage: pressing N does not trigger 'nitro'")
	_send_key_n(false)
	await process_frame

	# 4d) Main Menu
	main.load_menu()
	await _step_frames(6)
	_send_key_n(true)
	await _step_frames(3)
	check(not Input.is_action_pressed("nitro"), "Main Menu: pressing N does not trigger 'nitro'")
	_send_key_n(false)
	await process_frame

	# 4e) GameHUD non-Survival mode explicitly blocks shortcut
	main.load_survival(0)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _step_frames(8)
	surv = main.current_scene_node
	hud = surv.hud
	hud.set_hud_mode(hud.HUDMode.ENDLESS)
	check(not hud._can_use_pc_survival_nitro_shortcut(), "GameHUD in HUDMode.ENDLESS blocks shortcut")
	hud.set_hud_mode(hud.HUDMode.INDIAN_ROADS)
	check(not hud._can_use_pc_survival_nitro_shortcut(), "GameHUD in HUDMode.INDIAN_ROADS blocks shortcut")
	hud.set_hud_mode(hud.HUDMode.SURVIVAL)

	# =========================================================================
	# [5] Mobile touch button preservation check
	# =========================================================================
	print("-> [5] Mobile touch Nitro button intact")
	nitro_btn = hud.get_node_or_null("%NitroButton")
	check(is_instance_valid(nitro_btn) and nitro_btn.visible, "Survival Nitro touch button visible and unchanged")
	check(nitro_btn.button_down.is_connected(hud._on_nitro_button_down), "Touch button down signal wired to _on_nitro_button_down")
	check(nitro_btn.button_up.is_connected(hud._on_nitro_button_up), "Touch button up signal wired to _on_nitro_button_up")

	main.queue_free()
	await process_frame

	print("")
	print("==========================================")
	print("Failures: ", failures)
	print("==========================================")
	quit(1 if failures > 0 else 0)
