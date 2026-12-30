extends SceneTree

## Automated headless unit tests for HC-004 AdMob Integration.
## Covers initialization, duplicate guards, callbacks, dismiss-without-reward, load/show failure,
## duplicate callback prevention, claim-ID persistence, Endless/Indian Roads bonuses,
## Survival extra-life auth (and removal of mock-success default), Hub daily limits,
## global interstitial frequency & interval across modes, banner placement lifecycle,
## consent gating, and offline fallback.

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const AdConfig = preload("res://scripts/core/AdConfig.gd")
const SurvivalRewardProvider = preload("res://scripts/modes/survival/SurvivalRewardProvider.gd")
const RewardsHubScript = preload("res://scripts/ui/RewardsHub.gd")

var _failures := 0
var _passed := 0
var _backup_save: Dictionary = {}

class FakeAdDriver:
	extends RefCounted
	var rewarded_ready: bool = true
	var interstitial_ready: bool = true
	var rewarded_behavior: String = "earn_and_dismiss" # earn_and_dismiss | double_earn | dismiss_only | fail_show
	var interstitial_behavior: String = "show_ok" # show_ok | fail_show
	var rewarded_shows: int = 0
	var interstitial_shows: int = 0

	func is_rewarded_ready() -> bool:
		return rewarded_ready

	func is_interstitial_ready() -> bool:
		return interstitial_ready

	func show_rewarded(on_earned: Callable, on_dismissed: Callable, on_failed: Callable) -> void:
		rewarded_shows += 1
		match rewarded_behavior:
			"earn_and_dismiss":
				on_earned.call(null, null)
				on_dismissed.call(null)
			"double_earn":
				on_earned.call(null, null)
				on_earned.call(null, null)
				on_dismissed.call(null)
			"dismiss_only":
				on_dismissed.call(null)
			"fail_show":
				on_failed.call(null, null)

	func show_interstitial(_ctx: String, on_done: Callable) -> void:
		interstitial_shows += 1
		on_done.call(interstitial_behavior == "show_ok")

func _init() -> void:
	call_deferred("_run")

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: ", msg)
	else:
		_failures += 1
		printerr("  FAIL: ", msg)

func _reset_ad_state() -> void:
	SaveManager.update_ad_state({
		"sessions_since_interstitial": 0,
		"last_interstitial_unix": 0,
		"claimed_reward_ids": [],
		"hub_claims_date": "",
		"hub_claims_today": 0,
	})

func _run() -> void:
	print("=== HC-004 AdMob Integration Tests ===")
	_backup_save = SaveManager.load_save().duplicate(true)
	await process_frame

	var ad_svc := root.get_node_or_null("AdMobService")
	_check(ad_svc != null, "AdMobService autoload exists on /root/AdMobService")
	if ad_svc == null:
		quit(1)
		return

	# 1. Offline / Desktop fallback & duplicate initialization prevention
	_check(not ad_svc.is_initialized(), "Offline/headless fallback: SDK not initialized without Android plugin")
	var init_signals := [0]
	ad_svc.initialized.connect(func(_ok: bool) -> void: init_signals[0] += 1)
	ad_svc.initialize_once()
	ad_svc.initialize_once()
	_check(init_signals[0] == 0, "Duplicate initialize_once() is a no-op")
	_check(not ad_svc.is_rewarded_ready(), "Rewarded unavailable offline")
	_check(not ad_svc.is_interstitial_ready(), "Interstitial unavailable offline")

	# 2. Config separation checks (test vs disabled production)
	_check(AdConfig.PRODUCTION_ENABLED == false, "Production ads disabled until owner supplies credentials")
	_check(AdConfig.PRODUCTION_APP_ID.is_empty(), "Production App ID is empty (no fake ID)")
	_check(not AdConfig.is_production_configured(), "is_production_configured() returns false")
	_check(AdConfig.TEST_APP_ID == "ca-app-pub-3940256099942544~3347511713", "Official Google test App ID configured")
	_check(AdConfig.TEST_ADAPTIVE_BANNER_ID == "ca-app-pub-3940256099942544/9214589741", "Official adaptive banner test ID configured")
	_check(AdConfig.TEST_INTERSTITIAL_ID == "ca-app-pub-3940256099942544/1033173712", "Official interstitial test ID configured")
	_check(AdConfig.TEST_REWARDED_ID == "ca-app-pub-3940256099942544/5224354917", "Official rewarded test ID configured")

	# 3. Survival mock-success path removed by default
	var provider := SurvivalRewardProvider.new()
	_check(provider.allow_test_mock == false, "SurvivalRewardProvider allow_test_mock defaults to false")
	_check(provider.mock_should_succeed == false, "SurvivalRewardProvider mock_should_succeed defaults to false")
	var surv_offline_res := [{}]
	provider.request_reward("extra_life", func(r: Dictionary) -> void: surv_offline_res[0] = r, "surv_offline:1")
	_check(not bool(surv_offline_res[0].get("success", true)), "Survival extra life NOT granted when AdMob offline")

	# 4. Attach isolated test driver and reset save state
	_reset_ad_state()
	var driver := FakeAdDriver.new()
	ad_svc.set_test_driver(driver)
	ad_svc._test_unix_time_override = 100000

	# 5. Consent gating
	ad_svc.set_test_consent_state(false, true)
	_check(not ad_svc.can_request_ads(), "Consent denied blocks ad requests")
	_check(ad_svc.is_privacy_options_required(), "Privacy options flag exposed when required")
	_check(not ad_svc.is_rewarded_ready(), "Rewarded blocked when consent not satisfied")
	_check(not ad_svc.is_interstitial_ready(), "Interstitial blocked when consent not satisfied")
	var blocked_res := [{}]
	ad_svc.request_rewarded_ad("consent_block:1", "test", func(r: Dictionary) -> void: blocked_res[0] = r)
	_check(not bool(blocked_res[0].get("success", true)) and str(blocked_res[0].get("reason", "")) == "ads_unavailable", "Rewarded request refused before consent")
	_check(driver.rewarded_shows == 0, "Fake driver never called when consent denied")
	ad_svc.set_test_consent_state(true, false)
	_check(ad_svc.can_request_ads(), "Consent obtained enables ad requests")
	_check(ad_svc.is_rewarded_ready(), "Rewarded ready after consent obtained")

	# 6. Banner placement lifecycle (main_menu allowed; excluded/gameplay blocked)
	ad_svc.show_banner("main_menu")
	_check(ad_svc.is_banner_visible() and ad_svc.get_active_banner_placement() == "main_menu", "Banner shown on approved main_menu")
	ad_svc.show_banner("garage")
	_check(not ad_svc.is_banner_visible(), "Banner excluded on garage (protects bottom ConsoleCard)")
	ad_svc.show_banner("main_menu")
	ad_svc.show_banner("indian_roads_selection")
	_check(not ad_svc.is_banner_visible(), "Banner excluded on indian_roads_selection (protects bottom RouteCardsContainer)")
	ad_svc.show_banner("main_menu")
	ad_svc.show_banner("endless_gameplay")
	_check(not ad_svc.is_banner_visible(), "Banner hidden on endless_gameplay")

	# 7. Rewarded: load unavailable, dismiss without reward, show failure
	driver.rewarded_ready = false
	var not_loaded_res := [{}]
	ad_svc.request_rewarded_ad("not_loaded:1", "test", func(r: Dictionary) -> void: not_loaded_res[0] = r)
	_check(not bool(not_loaded_res[0].get("success", true)) and str(not_loaded_res[0].get("reason", "")) == "not_loaded", "No reward on unloaded ad")
	_check(not SaveManager.is_reward_claimed("not_loaded:1"), "Unloaded ad does not mark claim ID")

	driver.rewarded_ready = true
	driver.rewarded_behavior = "dismiss_only"
	var dismiss_res := [{}]
	ad_svc.request_rewarded_ad("dismiss:1", "test", func(r: Dictionary) -> void: dismiss_res[0] = r)
	_check(not bool(dismiss_res[0].get("success", true)) and str(dismiss_res[0].get("reason", "")) == "dismissed_without_reward", "No reward when dismissed without earning")
	_check(not SaveManager.is_reward_claimed("dismiss:1"), "Early dismiss does not mark claim ID")

	driver.rewarded_behavior = "fail_show"
	var fail_res := [{}]
	ad_svc.request_rewarded_ad("fail:1", "test", func(r: Dictionary) -> void: fail_res[0] = r)
	_check(not bool(fail_res[0].get("success", true)) and str(fail_res[0].get("reason", "")) == "show_failed", "No reward when show fails")
	_check(not SaveManager.is_reward_claimed("fail:1"), "Show failure does not mark claim ID")

	# 8. Rewarded: earned callback + duplicate callback rejection + duplicate claim ID rejection
	driver.rewarded_behavior = "double_earn"
	var earn_calls := [0]
	var earn_res := [{}]
	ad_svc.request_rewarded_ad("run_42:endless_double_coins", "endless_double_coins", func(r: Dictionary) -> void:
		earn_calls[0] += 1
		earn_res[0] = r
	)
	_check(earn_calls[0] == 1, "Duplicate earned-reward callbacks resolve exactly once")
	_check(bool(earn_res[0].get("success", false)), "Earned reward succeeds")
	_check(SaveManager.is_reward_claimed("run_42:endless_double_coins"), "Claim ID persisted after earned reward")

	var dup_res := [{}]
	ad_svc.request_rewarded_ad("run_42:endless_double_coins", "endless_double_coins", func(r: Dictionary) -> void: dup_res[0] = r)
	_check(not bool(dup_res[0].get("success", true)) and str(dup_res[0].get("reason", "")) == "already_claimed", "Duplicate claim ID rejected")

	# 9. Survival extra-life authorization through real provider -> AdMobService
	driver.rewarded_behavior = "earn_and_dismiss"
	var surv_res := [{}]
	provider.request_reward("extra_life", func(r: Dictionary) -> void: surv_res[0] = r, "surv_7:survival_extra_life")
	_check(bool(surv_res[0].get("success", false)), "Survival extra life authorized via genuine earned-reward callback")
	var surv_dup := [{}]
	provider.request_reward("extra_life", func(r: Dictionary) -> void: surv_dup[0] = r, "surv_7:survival_extra_life")
	_check(not bool(surv_dup[0].get("success", true)) and str(surv_dup[0].get("reason", "")) == "already_claimed", "Survival extra life cannot be claimed twice for same run")

	# 10. Endless & Indian Roads bonus-only coin math (record_run never called twice)
	var before_runs: int = SaveManager.get_runs_played()
	var before_coins: int = SaveManager.get_total_coins()
	var results_scene := load("res://scenes/ui/ResultsScreen.tscn") as PackedScene
	if results_scene != null:
		var results_ui := results_scene.instantiate() as ResultsScreenController
		root.add_child(results_ui)
		await process_frame
		results_ui._last_run_id = "endless_bonus_test"
		results_ui._last_run_coins = 120
		results_ui._setup_double_coins_offer()
		results_ui._on_double_coins_pressed()
		_check(SaveManager.get_total_coins() == before_coins + 120, "Endless bonus grants exact +120 bonus coins")
		_check(SaveManager.get_runs_played() == before_runs, "Endless bonus does NOT call record_run() again")
		results_ui._on_double_coins_pressed()
		_check(SaveManager.get_total_coins() == before_coins + 120, "Endless bonus cannot be double-claimed")
		results_ui.queue_free()

	var route_scene := load("res://scenes/modes/indian_roads/RouteCompleteScreen.tscn") as PackedScene
	if route_scene != null:
		var coins_pre_route: int = SaveManager.get_total_coins()
		var route_ui := route_scene.instantiate() as RouteCompleteScreen
		root.add_child(route_ui)
		await process_frame
		route_ui.set_route_run_id("indian_bonus_test")
		route_ui.display_results("Tamil Nadu", "Chennai", 1800.0, 2, 2, 42.0, 500, "")
		route_ui._on_double_coins_pressed()
		_check(SaveManager.get_total_coins() == coins_pre_route + 500, "Indian Roads bonus grants exact +500 bonus coins")
		_check(SaveManager.get_runs_played() == before_runs, "Indian Roads bonus does NOT call record_run() again")
		route_ui._on_double_coins_pressed()
		_check(SaveManager.get_total_coins() == coins_pre_route + 500, "Indian Roads bonus cannot be double-claimed")
		route_ui.queue_free()

	# 11. Rewards Hub daily coin limit & UI banner suppression
	_reset_ad_state()
	var hub_coins_start: int = SaveManager.get_total_coins()
	var hub_granted := 0
	for i in range(AdConfig.HUB_DAILY_LIMIT):
		var hr := [{}]
		ad_svc.claim_hub_coins(func(r: Dictionary) -> void: hr[0] = r)
		if bool(hr[0].get("success", false)):
			hub_granted += 1
	_check(hub_granted == AdConfig.HUB_DAILY_LIMIT, "Rewards Hub allows exactly %d daily claims" % AdConfig.HUB_DAILY_LIMIT)
	_check(SaveManager.get_total_coins() == hub_coins_start + AdConfig.HUB_DAILY_LIMIT * AdConfig.HUB_COIN_REWARD, "Rewards Hub grants exact total daily coins")
	var over_limit := [{}]
	ad_svc.claim_hub_coins(func(r: Dictionary) -> void: over_limit[0] = r)
	_check(not bool(over_limit[0].get("success", true)) and str(over_limit[0].get("reason", "")) == "daily_limit_reached", "Rewards Hub blocks claims past daily limit")

	ad_svc.show_banner("main_menu")
	var hub := RewardsHubScript.new()
	root.add_child(hub)
	await process_frame
	hub.open_hub()
	_check(not ad_svc.is_banner_visible(), "Opening Rewards Hub hides banner")
	hub.close_hub()
	_check(ad_svc.is_banner_visible(), "Closing Rewards Hub restores main_menu banner")
	hub.queue_free()

	# 12. Global Interstitial Frequency (3 sessions AND 180s interval shared across modes)
	_reset_ad_state()
	ad_svc._test_unix_time_override = 200000
	driver.interstitial_shows = 0
	driver.interstitial_ready = true
	driver.interstitial_behavior = "show_ok"

	ad_svc.record_completed_session("endless")
	ad_svc.record_completed_session("survival")
	_check(not ad_svc.is_interstitial_eligible(), "2 sessions across modes is below 3-session threshold")
	var shown_early: bool = ad_svc.try_show_interstitial("survival_exit")
	_check(not shown_early and driver.interstitial_shows == 0, "Interstitial suppressed after 2 sessions")

	ad_svc.record_completed_session("indian_roads")
	_check(ad_svc.is_interstitial_eligible(), "3rd completed session across modes satisfies threshold")
	var shown_first: bool = ad_svc.try_show_interstitial("indian_roads_exit")
	_check(shown_first and driver.interstitial_shows == 1, "Interstitial shown on 3rd session exit")
	_check(not ad_svc.is_interstitial_eligible(), "Session counter resets after interstitial impression")

	# 3 more sessions immediately (only 60s later -> blocked by 180s interval!)
	ad_svc._test_unix_time_override = 200060
	ad_svc.record_completed_session("endless")
	ad_svc.record_completed_session("endless")
	ad_svc.record_completed_session("survival")
	_check(not ad_svc.is_interstitial_eligible(), "Blocked when <180s since last interstitial even with 3 sessions")

	# Advance past 180s interval -> eligible!
	ad_svc._test_unix_time_override = 200181
	_check(ad_svc.is_interstitial_eligible(), "Eligible after >=3 sessions AND >=180s interval")

	# Restore clean test state and original savegame
	ad_svc.set_test_driver(null)
	ad_svc._test_unix_time_override = -1
	SaveManager.save_game(_backup_save)

	print("=== RESULT: %d passed, %d failed ===" % [_passed, _failures])
	quit(1 if _failures > 0 else 0)
