extends Node

## AdMobService: Central persistent AdMob manager (Banner, Interstitial, Rewarded, UMP Consent).
## Survives all scene transitions. Uses godot-admob v7.1 API on Android only.
## Strictly gates rewarded payouts on genuine earned-reward callbacks + persistent claim IDs.

signal initialized(success: bool)
signal consent_updated(can_request: bool, privacy_options_required: bool)
signal banner_state_changed(visible_now: bool, placement_id: String)
signal rewarded_availability_changed(ready: bool)
signal interstitial_finished(context: String, shown: bool)

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const AdConfig = preload("res://scripts/core/AdConfig.gd")
const AdmobSceneScript = preload("res://addons/AdmobPlugin/Admob.gd")

enum RewardState { IDLE, LOADING, SHOWING }

## Configurable runtime policy (mirrors AdConfig defaults; tests may tune via helpers).
var min_interstitial_sessions: int = AdConfig.INTERSTITIAL_MIN_SESSIONS
var min_interstitial_interval_sec: int = AdConfig.INTERSTITIAL_MIN_INTERVAL_SEC

var _admob: Node = null
var _init_attempted: bool = false
var _sdk_initialized: bool = false
var _consent_info_checked: bool = false
var _can_request_ads: bool = false
var _privacy_options_required: bool = false
var _ads_enabled: bool = false

var _banner_loaded: bool = false
var _banner_loading: bool = false
var _banner_visible: bool = false
var _active_banner_placement: String = ""
var _pending_banner_placement: String = ""

var _interstitial_loaded: bool = false
var _interstitial_loading: bool = false
var _interstitial_showing: bool = false
var _pending_interstitial_context: String = ""
var _pending_interstitial_cb: Callable = Callable()

var _rewarded_loaded: bool = false
var _rewarded_loading: bool = false
var _reward_state: int = RewardState.IDLE
var _reward_earned_for_active: bool = false
var _active_claim_id: String = ""
var _active_reward_type: String = ""
var _active_reward_cb: Callable = Callable()

## Shared contextual reward eligibility (for Rewards Hub synchronization).
var active_context: Dictionary = {}

## Isolated test-only driver (strictly ignored outside debug/headless environments).
var _test_driver: RefCounted = null

## Clock override hook for deterministic headless unit tests.
var _test_unix_time_override: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ads_enabled = AdConfig.are_ads_enabled()
	initialize_once()

func initialize_once() -> void:
	if _init_attempted:
		return
	_init_attempted = true
	if not _ads_enabled:
		initialized.emit(false)
		return
	if not _is_android_plugin_available():
		# Safe offline / desktop / headless fallback: gameplay works without ads.
		_sdk_initialized = false
		initialized.emit(false)
		return
	_create_admob_node()
	_admob.initialize()

func _is_android_plugin_available() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton("AdmobPlugin")

func _create_admob_node() -> void:
	if is_instance_valid(_admob):
		return
	var node: Node = AdmobSceneScript.new()
	node.name = "AdmobV71"
	node.is_real = not AdConfig.use_test_ads()
	node.auto_configure_on_initialize = true
	node.banner_position = LoadAdRequest.AdPosition.BOTTOM
	node.banner_size = LoadAdRequest.RequestedAdSize.ADAPTIVE
	node.banner_anchor_to_safe_area = true
	node.android_debug_application_id = AdConfig.TEST_APP_ID
	node.android_debug_banner_id = AdConfig.TEST_ADAPTIVE_BANNER_ID
	node.android_debug_interstitial_id = AdConfig.TEST_INTERSTITIAL_ID
	node.android_debug_rewarded_id = AdConfig.TEST_REWARDED_ID
	node.android_real_application_id = AdConfig.PRODUCTION_APP_ID
	node.android_real_banner_id = AdConfig.PRODUCTION_BANNER_ID
	node.android_real_interstitial_id = AdConfig.PRODUCTION_INTERSTITIAL_ID
	node.android_real_rewarded_id = AdConfig.PRODUCTION_REWARDED_ID
	node.personalization_state = AdmobConfig.PersonalizationState.DEFAULT
	node.max_ad_content_rating = AdmobConfig.ContentRating.G
	node.initialization_completed.connect(_on_initialization_completed)
	node.consent_info_updated.connect(_on_consent_info_updated)
	node.consent_info_update_failed.connect(_on_consent_info_update_failed)
	node.consent_form_loaded.connect(_on_consent_form_loaded)
	node.consent_form_failed_to_load.connect(_on_consent_form_failed_to_load)
	node.consent_form_dismissed.connect(_on_consent_form_dismissed)
	node.privacy_options_form_dismissed.connect(_on_privacy_options_form_dismissed)
	node.banner_ad_loaded.connect(_on_banner_ad_loaded)
	node.banner_ad_failed_to_load.connect(_on_banner_ad_failed_to_load)
	node.interstitial_ad_loaded.connect(_on_interstitial_ad_loaded)
	node.interstitial_ad_failed_to_load.connect(_on_interstitial_ad_failed_to_load)
	node.interstitial_ad_showed_full_screen_content.connect(_on_interstitial_showed)
	node.interstitial_ad_failed_to_show_full_screen_content.connect(_on_interstitial_failed_to_show)
	node.interstitial_ad_dismissed_full_screen_content.connect(_on_interstitial_dismissed)
	node.rewarded_ad_loaded.connect(_on_rewarded_ad_loaded)
	node.rewarded_ad_failed_to_load.connect(_on_rewarded_ad_failed_to_load)
	node.rewarded_ad_showed_full_screen_content.connect(_on_rewarded_showed)
	node.rewarded_ad_failed_to_show_full_screen_content.connect(_on_rewarded_failed_to_show)
	node.rewarded_ad_dismissed_full_screen_content.connect(_on_rewarded_dismissed)
	node.rewarded_ad_user_earned_reward.connect(_on_rewarded_user_earned_reward)
	add_child(node)
	_admob = node

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and _banner_visible:
		_hide_banner_internal()
	elif what == NOTIFICATION_APPLICATION_RESUMED and not _active_banner_placement.is_empty():
		if _banner_loaded and is_banner_allowed(_active_banner_placement):
			_show_banner_internal()

# --- Status Getters ---

func is_initialized() -> bool:
	return _sdk_initialized

func can_request_ads() -> bool:
	return _can_request_ads and _ads_enabled

func is_privacy_options_required() -> bool:
	return _privacy_options_required

func is_banner_visible() -> bool:
	return _banner_visible

func get_active_banner_placement() -> String:
	return _active_banner_placement

func is_rewarded_ready() -> bool:
	if _test_driver != null and _is_test_env_allowed():
		return _can_request_ads and _ads_enabled and bool(_test_driver.call("is_rewarded_ready")) and _reward_state == RewardState.IDLE
	return _sdk_initialized and _can_request_ads and _rewarded_loaded and _reward_state == RewardState.IDLE

func is_interstitial_ready() -> bool:
	if _test_driver != null and _is_test_env_allowed():
		return _can_request_ads and _ads_enabled and bool(_test_driver.call("is_interstitial_ready")) and not _interstitial_showing
	return _sdk_initialized and _can_request_ads and _interstitial_loaded and not _interstitial_showing

func is_reward_busy() -> bool:
	return _reward_state != RewardState.IDLE

func _now_unix() -> int:
	if _test_unix_time_override >= 0 and _is_test_env_allowed():
		return _test_unix_time_override
	return int(Time.get_unix_time_from_system())

func _is_test_env_allowed() -> bool:
	return OS.is_debug_build() or DisplayServer.get_name() == "headless"

## Isolated test seam for automated headless verification only; refused in release builds.
func set_test_driver(driver: RefCounted) -> void:
	if not _is_test_env_allowed():
		push_warning("AdMobService: test driver refused in production build.")
		return
	_test_driver = driver
	if driver != null:
		_ads_enabled = true
		_sdk_initialized = true
		_can_request_ads = true
	else:
		_ads_enabled = AdConfig.are_ads_enabled()
		_sdk_initialized = false
		_can_request_ads = false

func set_test_consent_state(can_req: bool, privacy_req: bool) -> void:
	if not _is_test_env_allowed():
		return
	_can_request_ads = can_req
	_privacy_options_required = privacy_req
	consent_updated.emit(_can_request_ads, _privacy_options_required)

# --- Initialization & UMP Consent ---

func _on_initialization_completed(_status) -> void:
	_sdk_initialized = true
	initialized.emit(true)
	request_consent_update()

func request_consent_update() -> void:
	if not is_instance_valid(_admob):
		return
	var params := ConsentRequestParameters.new()
	params.tag_for_under_age_of_consent = false
	_admob.update_consent_info(params)

func _on_consent_info_updated() -> void:
	_consent_info_checked = true
	if not is_instance_valid(_admob):
		return
	_privacy_options_required = _admob.is_privacy_options_required()
	var consent_status: UserConsent = _admob.get_consent_status()
	if consent_status != null and consent_status.status == UserConsent.Status.REQUIRED and _admob.is_consent_form_available():
		_admob.load_consent_form()
		return
	_finalize_consent_gate(consent_status)

func _on_consent_form_loaded() -> void:
	if is_instance_valid(_admob):
		_admob.show_consent_form()

func _on_consent_form_dismissed(_err) -> void:
	if not is_instance_valid(_admob):
		return
	_privacy_options_required = _admob.is_privacy_options_required()
	_finalize_consent_gate(_admob.get_consent_status())

func _on_consent_form_failed_to_load(_err) -> void:
	if is_instance_valid(_admob):
		_privacy_options_required = _admob.is_privacy_options_required()
		_finalize_consent_gate(_admob.get_consent_status())

func _on_consent_info_update_failed(_err) -> void:
	# Fail safely: do not crash, do not request personalized ads without valid consent.
	_consent_info_checked = true
	_can_request_ads = false
	_privacy_options_required = false
	consent_updated.emit(false, false)

func _finalize_consent_gate(consent_status: UserConsent) -> void:
	if consent_status == null:
		_can_request_ads = false
	else:
		_can_request_ads = consent_status.status in [
			UserConsent.Status.OBTAINED,
			UserConsent.Status.NOT_REQUIRED,
		]
	consent_updated.emit(_can_request_ads, _privacy_options_required)
	if _can_request_ads:
		preload_interstitial()
		preload_rewarded()
		if not _pending_banner_placement.is_empty():
			show_banner(_pending_banner_placement)

func show_privacy_options_form() -> void:
	if is_instance_valid(_admob) and _privacy_options_required:
		_admob.show_privacy_options_form()

func _on_privacy_options_form_dismissed(_err) -> void:
	if not is_instance_valid(_admob):
		return
	_privacy_options_required = _admob.is_privacy_options_required()
	_finalize_consent_gate(_admob.get_consent_status())

# --- Banner Management (Static Screens Only) ---

func is_banner_allowed(placement_id: String) -> bool:
	return placement_id in AdConfig.ALLOWED_BANNER_PLACEMENTS

func show_banner(placement_id: String) -> void:
	if not is_banner_allowed(placement_id):
		hide_banner()
		return
	_active_banner_placement = placement_id
	_pending_banner_placement = placement_id
	if _test_driver != null and _is_test_env_allowed():
		if can_request_ads():
			_banner_loaded = true
			_banner_visible = true
			banner_state_changed.emit(true, placement_id)
		return
	if not _sdk_initialized or not _can_request_ads or not is_instance_valid(_admob):
		return
	if _banner_loaded:
		_show_banner_internal()
	elif not _banner_loading:
		_banner_loading = true
		_admob.load_banner_ad()

func _show_banner_internal() -> void:
	if is_instance_valid(_admob) and _banner_loaded:
		_admob.show_banner_ad()
		_banner_visible = true
		banner_state_changed.emit(true, _active_banner_placement)

func _hide_banner_internal() -> void:
	if is_instance_valid(_admob) and _banner_loaded:
		_admob.hide_banner_ad()
	_banner_visible = false
	banner_state_changed.emit(false, _active_banner_placement)

func hide_banner() -> void:
	_pending_banner_placement = ""
	_active_banner_placement = ""
	_hide_banner_internal()

func remove_banner() -> void:
	_pending_banner_placement = ""
	_active_banner_placement = ""
	if is_instance_valid(_admob) and _banner_loaded:
		_admob.remove_banner_ad()
	_banner_loaded = false
	_banner_loading = false
	_banner_visible = false
	banner_state_changed.emit(false, "")

func _on_banner_ad_loaded(_ad_info, _resp_info) -> void:
	_banner_loading = false
	_banner_loaded = true
	if not _active_banner_placement.is_empty() and is_banner_allowed(_active_banner_placement):
		_show_banner_internal()
	else:
		_hide_banner_internal()

func _on_banner_ad_failed_to_load(_ad_info, _err) -> void:
	_banner_loading = false
	_banner_loaded = false
	_banner_visible = false
	banner_state_changed.emit(false, _active_banner_placement)

# --- Interstitial Management (Global Frequency Controller) ---

func preload_interstitial() -> void:
	if not _sdk_initialized or not _can_request_ads or _interstitial_loaded or _interstitial_loading:
		return
	if not is_instance_valid(_admob) or AdConfig.get_interstitial_unit_id().is_empty():
		return
	_interstitial_loading = true
	_admob.load_interstitial_ad()

func record_completed_session(_mode_id: String) -> void:
	var st := SaveManager.get_ad_state()
	st["sessions_since_interstitial"] = int(st.get("sessions_since_interstitial", 0)) + 1
	SaveManager.update_ad_state(st)

func is_interstitial_eligible() -> bool:
	var st := SaveManager.get_ad_state()
	var sessions := int(st.get("sessions_since_interstitial", 0))
	var last_unix := int(st.get("last_interstitial_unix", 0))
	if sessions < min_interstitial_sessions:
		return false
	var now := _now_unix()
	if last_unix > 0 and (now - last_unix) < min_interstitial_interval_sec:
		return false
	return true

func try_show_interstitial(context: String, on_done: Callable = Callable()) -> bool:
	if _interstitial_showing or _reward_state != RewardState.IDLE:
		_invoke_done(on_done, context, false)
		return false
	if not can_request_ads() or not is_interstitial_eligible() or not is_interstitial_ready():
		_invoke_done(on_done, context, false)
		return false

	_interstitial_showing = true
	_pending_interstitial_context = context
	_pending_interstitial_cb = on_done
	hide_banner()

	if _test_driver != null and _is_test_env_allowed():
		_test_driver.call("show_interstitial", context, _on_test_interstitial_done)
		return true

	_admob.show_interstitial_ad()
	return true

func _on_test_interstitial_done(shown: bool) -> void:
	if shown:
		_mark_interstitial_shown()
	_complete_interstitial(shown)

func _mark_interstitial_shown() -> void:
	var st := SaveManager.get_ad_state()
	st["sessions_since_interstitial"] = 0
	st["last_interstitial_unix"] = _now_unix()
	SaveManager.update_ad_state(st)

func _complete_interstitial(shown: bool) -> void:
	var ctx := _pending_interstitial_context
	var cb := _pending_interstitial_cb
	_interstitial_showing = false
	_interstitial_loaded = false
	_pending_interstitial_context = ""
	_pending_interstitial_cb = Callable()
	# v7.1 requirement: explicitly reload after dismissal.
	preload_interstitial()
	_invoke_done(cb, ctx, shown)

func _invoke_done(cb: Callable, context: String, shown: bool) -> void:
	interstitial_finished.emit(context, shown)
	if cb.is_valid():
		cb.call()

func _on_interstitial_ad_loaded(_ad_info, _resp_info) -> void:
	_interstitial_loading = false
	_interstitial_loaded = true

func _on_interstitial_ad_failed_to_load(_ad_info, _err) -> void:
	_interstitial_loading = false
	_interstitial_loaded = false

func _on_interstitial_showed(_ad_info) -> void:
	_mark_interstitial_shown()

func _on_interstitial_failed_to_show(_ad_info, _err) -> void:
	_complete_interstitial(false)

func _on_interstitial_dismissed(_ad_info) -> void:
	_complete_interstitial(true)

# --- Rewarded Ad Management (Earned-Reward Gated + Duplicate-Protected) ---

func preload_rewarded() -> void:
	if not _sdk_initialized or not _can_request_ads or _rewarded_loaded or _rewarded_loading:
		return
	if not is_instance_valid(_admob) or AdConfig.get_rewarded_unit_id().is_empty():
		return
	_rewarded_loading = true
	_admob.load_rewarded_ad()

## Requests a rewarded ad for a unique `claim_id`.
## `on_result` receives {"success": bool, "reward_type": String, "claim_id": String, "reason": String}.
func request_rewarded_ad(claim_id: String, reward_type: String, on_result: Callable) -> void:
	if not on_result.is_valid():
		push_error("AdMobService: invalid rewarded callback.")
		return
	if claim_id.is_empty():
		on_result.call({"success": false, "reward_type": reward_type, "claim_id": claim_id, "reason": "missing_claim_id"})
		return
	if SaveManager.is_reward_claimed(claim_id):
		on_result.call({"success": false, "reward_type": reward_type, "claim_id": claim_id, "reason": "already_claimed"})
		return
	if _reward_state != RewardState.IDLE:
		on_result.call({"success": false, "reward_type": reward_type, "claim_id": claim_id, "reason": "busy"})
		return
	if not can_request_ads():
		on_result.call({"success": false, "reward_type": reward_type, "claim_id": claim_id, "reason": "ads_unavailable"})
		return

	if _test_driver != null and _is_test_env_allowed():
		if not bool(_test_driver.call("is_rewarded_ready")):
			on_result.call({"success": false, "reward_type": reward_type, "claim_id": claim_id, "reason": "not_loaded"})
			return
		_begin_active_reward(claim_id, reward_type, on_result)
		_test_driver.call("show_rewarded", _on_rewarded_user_earned_reward, _on_rewarded_dismissed, _on_rewarded_failed_to_show)
		return

	if not _sdk_initialized or not _rewarded_loaded or not is_instance_valid(_admob):
		preload_rewarded()
		on_result.call({"success": false, "reward_type": reward_type, "claim_id": claim_id, "reason": "not_loaded"})
		return

	_begin_active_reward(claim_id, reward_type, on_result)
	hide_banner()
	_admob.show_rewarded_ad()

func _begin_active_reward(claim_id: String, reward_type: String, on_result: Callable) -> void:
	_reward_state = RewardState.SHOWING
	_reward_earned_for_active = false
	_active_claim_id = claim_id
	_active_reward_type = reward_type
	_active_reward_cb = on_result

func _finish_active_reward(success: bool, reason: String) -> void:
	if _reward_state == RewardState.IDLE:
		return
	var claim_id := _active_claim_id
	var reward_type := _active_reward_type
	var cb := _active_reward_cb
	_reward_state = RewardState.IDLE
	_reward_earned_for_active = false
	_active_claim_id = ""
	_active_reward_type = ""
	_active_reward_cb = Callable()
	_rewarded_loaded = false
	rewarded_availability_changed.emit(false)
	# Explicitly reload after dismissal/failure.
	preload_rewarded()
	if cb.is_valid():
		cb.call({
			"success": success,
			"reward_type": reward_type,
			"claim_id": claim_id,
			"reason": reason,
		})

func _on_rewarded_ad_loaded(_ad_info, _resp_info) -> void:
	_rewarded_loading = false
	_rewarded_loaded = true
	rewarded_availability_changed.emit(true)

func _on_rewarded_ad_failed_to_load(_ad_info, _err) -> void:
	_rewarded_loading = false
	_rewarded_loaded = false
	rewarded_availability_changed.emit(false)

func _on_rewarded_showed(_ad_info) -> void:
	pass

func _on_rewarded_user_earned_reward(_ad_info, _reward_data) -> void:
	if _reward_state != RewardState.SHOWING or _reward_earned_for_active:
		return # Reject duplicate earned-reward signals or stray callbacks.
	if SaveManager.is_reward_claimed(_active_claim_id):
		return
	_reward_earned_for_active = true
	SaveManager.mark_reward_claimed(_active_claim_id)

func _on_rewarded_failed_to_show(_ad_info, _err) -> void:
	_finish_active_reward(false, "show_failed")

func _on_rewarded_dismissed(_ad_info) -> void:
	if _reward_earned_for_active:
		_finish_active_reward(true, "earned")
	else:
		_finish_active_reward(false, "dismissed_without_reward")

# --- Shared Contextual Offer Helpers (Rewards Hub <-> Result Screens) ---

func set_reward_context(ctx: Dictionary) -> void:
	active_context = ctx.duplicate(true)

func clear_reward_context(mode_id: String = "") -> void:
	if mode_id.is_empty() or str(active_context.get("mode", "")) == mode_id:
		active_context.clear()

func claim_hub_coins(on_result: Callable) -> void:
	var remaining := SaveManager.get_hub_claims_remaining(AdConfig.HUB_DAILY_LIMIT)
	if remaining <= 0:
		if on_result.is_valid():
			on_result.call({"success": false, "reward_type": "menu_coin_reward", "claim_id": "", "reason": "daily_limit_reached"})
		return
	var slot_index := AdConfig.HUB_DAILY_LIMIT - remaining + 1
	var claim_id := "menu_coin_reward_%s_slot%d" % [SaveManager._today_utc_key(), slot_index]
	if SaveManager.is_reward_claimed(claim_id):
		if on_result.is_valid():
			on_result.call({"success": false, "reward_type": "menu_coin_reward", "claim_id": claim_id, "reason": "already_claimed"})
		return
	request_rewarded_ad(claim_id, "menu_coin_reward", func(res: Dictionary) -> void:
		if bool(res.get("success", false)):
			if SaveManager.record_hub_claim(AdConfig.HUB_DAILY_LIMIT):
				SaveManager.add_coins(AdConfig.HUB_COIN_REWARD)
				res["coins_granted"] = AdConfig.HUB_COIN_REWARD
			else:
				res["success"] = false
				res["reason"] = "daily_limit_reached"
		if on_result.is_valid():
			on_result.call(res)
	)
