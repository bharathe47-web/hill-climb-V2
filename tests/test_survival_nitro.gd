extends SceneTree

## Verifies 200-coin Survival Mode nitro flow, permanent shaded HUD controls, & multi-nitro (2x/3x):
## - Nitro cost is 200 coins
## - Wooden Nitro button & unified Fuel+Nitro board stay permanently visible, lightly black-shaded when unavailable
## - At 200 coins: pauses and offers BUY 1x (200) or KEEP WALLET
## - Declining stores coins in wallet; at 400 coins offers BUY 1x (200), BUY 2x (400), or KEEP WALLET
## - Buying 2x shows "2x" badge on Nitro button, restores normal brightness, and refills tank once before expiring
## - Depleting all charges returns Nitro button & Nitro row to lightly black-shaded unavailable state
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

func _run() -> void:
	var SaveManager = load("res://scripts/core/SaveManager.gd")
	var initial_wallet: int = SaveManager.get_total_coins()

	var main = load("res://scenes/main/Main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	main.load_survival(0)
	for i in 10:
		await physics_frame

	var surv = main.current_scene_node
	var sp: SurvivalCollectibleSpawner = surv.collectible_spawner
	var veh = surv.vehicle
	var hud = surv.hud
	var offer_modal: Control = hud.get_node_or_null("SurvivalNitroOfferModal")
	var buy_1x_btn: Button = offer_modal.find_child("BuyNitroButton", true, false) if offer_modal else null
	var buy_all_btn: Button = offer_modal.find_child("BuyAllNitroButton", true, false) if offer_modal else null
	var wallet_btn: Button = offer_modal.find_child("StoreWalletButton", true, false) if offer_modal else null
	var top_panel: Control = hud.get_node_or_null("%TopStatsPanel")
	var top_art: TextureRect = top_panel.get_node_or_null("SurvivalFuelPanel") if top_panel else null
	var nitro_shade: Control = top_art.get_node_or_null("SurvivalNitroRowShade") if top_art else null
	var nitro_bar: ProgressBar = hud.get_node_or_null("%NitroBar")
	var nitro_pct: Label = hud.get_node_or_null("%NitroPercentageLabel")
	var nitro_btn: TextureButton = hud.get_node_or_null("%NitroButton")
	var badge_lbl: Label = nitro_btn.get_node_or_null("SurvivalNitroBadge") if nitro_btn else null
	var coins_lbl: Label = hud.get_node_or_null("%CoinsLabel")

	print("-> [1] Initial Survival state: permanent shaded Nitro button & Nitro fuel row")
	check(surv.nitro_coin_cost == 200, "Survival nitro cost is 200 coins")
	check(not surv.has_survival_nitro and surv.survival_nitro_charges == 0, "0 nitro charges at run start")
	check(not veh.nitro_enabled and is_zero_approx(veh.current_nitro), "Vehicle nitro disabled & 0 at run start")
	check(is_instance_valid(top_art) and top_art.texture != null and top_art.texture.resource_path.ends_with("survival_hud_fuel_nitro_panel.png"), "Top-left board permanently uses unified Fuel+Nitro wooden board")
	check(is_instance_valid(nitro_bar) and nitro_bar.visible and is_instance_valid(nitro_pct) and nitro_pct.visible, "Nitro bar & % permanently visible")
	check(is_instance_valid(nitro_shade) and nitro_shade.visible, "Nitro row is lightly black-shaded when unavailable")
	check(is_instance_valid(nitro_btn) and nitro_btn.visible, "Nitro button permanently visible in Survival")
	check(nitro_btn.modulate.r < 0.5, "Nitro button is lightly black-shaded when unavailable")
	check(is_instance_valid(badge_lbl) and not badge_lbl.visible, "Charge badge hidden when 0 charges")

	print("-> [2] Below 200 coins (199): game stays running, no popup")
	_give_coins(sp, 199)
	await process_frame
	check(surv.current_state == surv.RunState.PLAYING and not paused, "Still PLAYING at 199 coins")
	check(not offer_modal.visible, "Nitro offer popup hidden at 199 coins")

	print("-> [3] Reaching 200 coins: pauses and offers BUY 1x (200) or KEEP WALLET")
	_give_coins(sp, 1)
	await process_frame
	check(sp.coins_collected == 200, "Coins at 200")
	check(paused and offer_modal.visible, "Game pauses and shows Nitro Offer popup at 200 coins")
	check(buy_1x_btn.visible and not buy_all_btn.visible, "At 200 coins, shows BUY 1x (200) and hides multi-buy")

	print("-> [4] User chooses KEEP WALLET: 200 coins stored in wallet, nitro stays shaded")
	wallet_btn.pressed.emit()
	await process_frame
	check(not paused and not offer_modal.visible, "Resumed after Keep Wallet")
	check(SaveManager.get_total_coins() == initial_wallet + 200, "200 coins stored in wallet")
	check(nitro_btn.modulate.r < 0.5 and nitro_shade.visible, "Nitro button & row stay shaded after Keep Wallet")

	print("-> [5] Collecting next 200 coins (400 total): offers BUY 2x (400), user buys 2x")
	_give_coins(sp, 200)
	await process_frame
	check(paused and offer_modal.visible, "Popup re-opens at 400 coins")
	check(buy_all_btn.visible and "2X" in buy_all_btn.text, "Multi-buy button offers BUY 2X (400)")
	buy_all_btn.pressed.emit()
	await process_frame
	check(not paused and not offer_modal.visible, "Resumed after buying 2x nitro")
	check(sp.coins_collected == 0 and coins_lbl.text == "0", "400 coins spent (400 -> 0)")
	check(SaveManager.get_total_coins() == initial_wallet, "Wallet balanced back to initial (%d)" % initial_wallet)
	check(surv.has_survival_nitro and surv.survival_nitro_charges == 2 and veh.nitro_enabled, "2 nitro charges active")
	check(is_equal_approx(veh.current_nitro, veh.max_nitro), "First tank full (100.0)")
	check(nitro_btn.modulate == Color.WHITE and not nitro_shade.visible, "Nitro button & row restored to normal brightness")
	check(badge_lbl.visible and badge_lbl.text == "2X", "Nitro button badge shows '2X'")

	print("-> [6] Nitro reduces ONLY while user uses it (no passive drain/recharge)")
	for i in 45:
		await physics_frame
	check(is_equal_approx(veh.current_nitro, veh.max_nitro), "Idle nitro does not drain")
	veh.set_nitro_active(true)
	for i in 30:
		await physics_frame
	var after_boost: float = veh.current_nitro
	check(after_boost < veh.max_nitro and after_boost > 0.0, "Nitro reduced during use (100.0 -> %.1f)" % after_boost)
	veh.set_nitro_active(false)
	for i in 45:
		await physics_frame
	check(is_equal_approx(veh.current_nitro, after_boost), "After release, nitro neither drains nor recharges")

	print("-> [7] Depleting tank #1 automatically loads tank #2 (2x -> 1x)")
	veh.set_nitro_active(true)
	for i in 300:
		await physics_frame
		if surv.survival_nitro_charges == 1:
			break
	veh.set_nitro_active(false)
	await process_frame
	check(surv.survival_nitro_charges == 1 and surv.has_survival_nitro, "Charge decremented to 1x and tank refilled")
	check(is_equal_approx(veh.current_nitro, veh.max_nitro), "Second tank is full (%.1f)" % veh.current_nitro)
	check(badge_lbl.visible and badge_lbl.text == "1X", "Nitro button badge updated to '1X'")

	print("-> [8] Depleting final tank returns UI to permanently visible shaded state")
	veh.set_nitro_active(true)
	for i in 300:
		await physics_frame
		if not surv.has_survival_nitro:
			break
	veh.set_nitro_active(false)
	await process_frame
	check(surv.survival_nitro_charges == 0 and not surv.has_survival_nitro and not veh.nitro_enabled, "0 charges left, nitro disabled")
	check(nitro_btn.visible and nitro_btn.modulate.r < 0.5, "Nitro button stays visible & shaded")
	check(nitro_bar.visible and nitro_shade.visible, "Nitro bar stays visible & shaded")
	check(not badge_lbl.visible, "Charge badge hidden at 0 charges")

	print("-> [9] Restart run resets coins and nitro state")
	surv.start_run()
	for i in 5:
		await physics_frame
	check(sp.coins_collected == 0 and surv.survival_nitro_charges == 0 and not surv.has_survival_nitro, "Restart resets coins and charges")
	check(nitro_btn.visible and nitro_btn.modulate.r < 0.5 and nitro_shade.visible, "Restart keeps nitro UI permanently visible & shaded")

	print("")
	if failures == 0:
		print("✓ ALL SURVIVAL NITRO TESTS PASSED")
	else:
		print("✗ %d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)
