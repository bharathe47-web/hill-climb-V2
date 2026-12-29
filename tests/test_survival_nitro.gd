extends SceneTree

## Verifies corrected Survival Mode manual Nitro purchase flow (200-coin eligibility, anytime purchase):
## - Nitro cost is 200 coins
## - At 100 coins (< 200), tapping Nitro blocks purchase, keeps coins unchanged, shows top notification
## - At 200 coins, unlocks Nitro purchase WITHOUT auto-purchasing, deducting coins, or pausing gameplay
## - Ignoring Nitro at 200 and collecting to 244 works smoothly
## - Tapping Nitro at 244 deducts 200 (leaving 44), updates coin UI immediately, and activates Nitro
## - Rapid tapping cannot cause duplicate deductions
## - Depleting Nitro with < 200 coins (44) blocks re-purchase with no negative balance; reaching 200 later allows buying again
## Run: godot --headless --path . -s tests/test_survival_nitro.gd

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _give_coins(sp: SurvivalCollectibleSpawner, amount: int) -> void:
	sp.coins_collected += amount
	sp.coins_changed.emit(sp.coins_collected)

func _suppress_world_pickups(sp: SurvivalCollectibleSpawner) -> void:
	sp.clear_all()
	sp._next_coin_x = 1e9
	sp._next_fuel_x = 1e9

func _run() -> void:
	var main = load("res://scenes/main/Main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	main.load_survival(0)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	for i in 10:
		await physics_frame

	var surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	var sp: SurvivalCollectibleSpawner = surv.collectible_spawner
	_suppress_world_pickups(sp)
	var veh = surv.vehicle
	var hud = surv.hud
	var offer_modal: Control = hud.get_node_or_null("SurvivalNitroOfferModal")
	var top_panel: Control = hud.get_node_or_null("%TopStatsPanel")
	var top_art: TextureRect = top_panel.get_node_or_null("SurvivalFuelPanel") if top_panel else null
	var nitro_shade: Control = top_art.get_node_or_null("SurvivalNitroRowShade") if top_art else null
	var nitro_bar: ProgressBar = hud.get_node_or_null("%NitroBar")
	var nitro_pct: Label = hud.get_node_or_null("%NitroPercentageLabel")
	var nitro_btn: TextureButton = hud.get_node_or_null("%NitroButton")
	var badge_lbl: Label = nitro_btn.get_node_or_null("SurvivalNitroBadge") if nitro_btn else null
	var coins_lbl: Label = hud.get_node_or_null("%CoinsLabel")

	print("-> [1] Initial Survival state: Nitro locked & shaded at 0 coins")
	check(surv.nitro_coin_cost == 200, "Survival nitro cost is 200 coins")
	check(not surv.has_survival_nitro and surv.survival_nitro_charges == 0, "0 nitro charges at run start")
	check(not veh.nitro_enabled and is_zero_approx(veh.current_nitro), "Vehicle nitro disabled & 0 at run start")
	check(is_instance_valid(nitro_btn) and nitro_btn.visible, "Nitro button permanently visible in Survival")
	check(nitro_btn.modulate.r < 0.5, "Nitro button shaded when coins < 200")
	check(is_instance_valid(badge_lbl) and not badge_lbl.visible, "Badge hidden when coins < 200")

	print("-> [2] Player has 100 coins and taps Nitro: blocked, no deduction, top toast shown")
	_give_coins(sp, 100)
	await process_frame
	nitro_btn.button_down.emit()
	await process_frame
	nitro_btn.button_up.emit()
	check(sp.coins_collected == 100 and coins_lbl.text == "100", "Coins untouched at 100 after blocked tap")
	check(not surv.has_survival_nitro and not veh.nitro_enabled, "Nitro remains disabled at 100 coins")
	check(is_instance_valid(hud._toast_panel) and hud._toast_panel.visible, "Insufficient coins toast shown at top")
	check("200" in hud._toast_title_label.text, "Toast tells player to collect 200 coins (%s)" % hud._toast_title_label.text)

	print("-> [3] Player reaches 200 coins: unlocked to buy, NO auto-purchase, NO pause popup")
	_give_coins(sp, 100)
	await process_frame
	check(sp.coins_collected == 200 and coins_lbl.text == "200", "Coins remain 200 (not auto-deducted)")
	check(not surv.has_survival_nitro and not veh.nitro_enabled, "Nitro NOT auto-purchased at 200 coins")
	check(surv.current_state == surv.RunState.PLAYING and not paused, "Race continues unpaused at 200 coins")
	check(not is_instance_valid(offer_modal) or not offer_modal.visible, "Blocking offer popup does not interrupt race")
	check(surv.can_buy_survival_nitro(1), "Purchase option unlocked at 200 coins")
	check(nitro_btn.modulate.r > 0.9, "Nitro button brightens when purchase is available")
	check(badge_lbl.visible and badge_lbl.text == "200", "Badge shows 200 coin cost")

	print("-> [4] Player ignores Nitro and collects more coins to 244: race continues normally")
	_give_coins(sp, 44)
	for i in 10:
		await physics_frame
	check(surv.current_state == surv.RunState.PLAYING and not paused, "Race running smoothly at 244 coins")
	check(sp.coins_collected == 244 and coins_lbl.text == "244", "Coins reached 244")
	check(not surv.has_survival_nitro, "Nitro still unpurchased while ignored")

	print("-> [5] Player taps Nitro at 244 coins later: deducts 200 -> 44 and activates Nitro")
	nitro_btn.button_down.emit()
	await physics_frame
	check(sp.coins_collected == 44 and coins_lbl.text == "44", "Coins immediately deducted 244 -> 44")
	check(surv.has_survival_nitro and surv.survival_nitro_charges == 1 and veh.nitro_enabled, "Nitro purchased & enabled")
	check(not nitro_shade.visible and nitro_bar.visible, "Nitro bar row unshaded")
	check(badge_lbl.visible and badge_lbl.text == "1X", "Badge updated to '1X'")
	for i in 25:
		await physics_frame
	check(veh.is_nitro_active and veh.current_nitro < veh.max_nitro, "Nitro actively boosting and consuming tank (%.1f)" % veh.current_nitro)
	nitro_btn.button_up.emit()
	await physics_frame

	print("-> [6] Rapid button tapping never causes duplicate coin deduction")
	_give_coins(sp, 400) # now 444 coins
	for tap in range(5):
		nitro_btn.button_down.emit()
		nitro_btn.button_up.emit()
	await process_frame
	check(sp.coins_collected == 444, "Rapid taps while active did not deduct coins (%d)" % sp.coins_collected)

	# Keep vehicle upright while draining tank, then test rapid double-tap at 444 -> 244
	veh.reset_vehicle(veh.global_position)
	surv._configure_vehicle_for_survival(veh, true)
	nitro_btn.button_down.emit()
	for i in 300:
		await physics_frame
		if not surv.has_survival_nitro:
			break
	nitro_btn.button_up.emit()
	await process_frame
	check(not surv.has_survival_nitro and surv.survival_nitro_charges == 0, "Tank depleted cleanly")
	nitro_btn.button_down.emit()
	nitro_btn.button_up.emit()
	nitro_btn.button_down.emit()
	nitro_btn.button_up.emit()
	await process_frame
	check(sp.coins_collected == 244, "Double-tap only deducted 1x (444 -> 244), got %d" % sp.coins_collected)

	print("-> [7] Spend down to 44 (< 200) and deplete: blocked again, never negative")
	veh.reset_vehicle(veh.global_position)
	surv._configure_vehicle_for_survival(veh, true)
	nitro_btn.button_down.emit()
	for i in 300:
		await physics_frame
		if not surv.has_survival_nitro:
			break
	nitro_btn.button_up.emit()
	await process_frame
	for i in 25:
		await physics_frame
	nitro_btn.button_down.emit() # buys final 200 -> 44
	for i in 300:
		await physics_frame
		if not surv.has_survival_nitro:
			break
	nitro_btn.button_up.emit()
	await process_frame
	check(sp.coins_collected == 44 and coins_lbl.text == "44", "44 coins left after final purchase (got %d)" % sp.coins_collected)
	check(not surv.has_survival_nitro and not veh.nitro_enabled, "Nitro disabled again at 44 coins")
	nitro_btn.button_down.emit()
	await process_frame
	nitro_btn.button_up.emit()
	check(sp.coins_collected == 44 and sp.coins_collected >= 0, "Insufficient purchase at 44 blocked without negative balance")
	check(not surv.has_survival_nitro, "Nitro remains unpurchased at 44 coins")

	print("-> [8] Collecting to 200 later in same race unlocks purchase again")
	_give_coins(sp, 156) # 44 + 156 = 200
	for i in 25:
		await physics_frame
	nitro_btn.button_down.emit()
	await process_frame
	nitro_btn.button_up.emit()
	check(sp.coins_collected == 0 and surv.has_survival_nitro, "Later purchase at 200 succeeded (200 -> 0)")

	print("-> [9] Restart run resets coins and nitro state")
	surv.start_run()
	for i in 5:
		await physics_frame
	check(sp.coins_collected == 0 and surv.survival_nitro_charges == 0 and not surv.has_survival_nitro, "Restart resets coins and charges")
	check(nitro_btn.visible and nitro_btn.modulate.r < 0.5 and nitro_shade.visible, "Restart keeps nitro UI shaded")
	check(nitro_pct.text == "0%", "Nitro percentage reads 0%% on restart")

	print("")
	if failures == 0:
		print("✓ ALL SURVIVAL NITRO TESTS PASSED")
	else:
		print("✗ %d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)
