class_name RouteCompleteScreen
extends Control

## RouteCompleteScreen: Victory screen shown when reaching destination in Indian Roads mode.
## Displays route metrics, bonus coins, and newly unlocked Indian states!

signal replay_pressed
signal next_state_pressed(next_state_id: String)
signal state_selection_pressed
signal return_to_main_menu_requested

@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var distance_value_label: Label = %DistanceValue
@onready var checkpoints_value_label: Label = %CheckpointsValue
@onready var time_value_label: Label = %TimeValue
@onready var coins_value_label: Label = %CoinsValue
@onready var replay_button: Button = %ReplayButton
@onready var state_sel_button: Button = %StateSelButton
@onready var menu_button: Button = %MenuButton

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const RewardsFont: FontFile = preload("res://assets/garage/05_ui/fonts/Kenney_Future.ttf")

var next_unlocked_id: String = ""
var route_run_id: String = ""
var _last_coins_earned: int = 0
var _double_coins_btn: Button = null
var _double_coins_status: Label = null
var _reward_busy: bool = false
var _exit_busy: bool = false

func _ready() -> void:
	if is_instance_valid(replay_button):
		replay_button.pressed.connect(func(): _emit_exit_with_interstitial(func(): replay_pressed.emit()))
	if is_instance_valid(state_sel_button):
		state_sel_button.pressed.connect(func(): _emit_exit_with_interstitial(func(): state_selection_pressed.emit()))
	if is_instance_valid(menu_button):
		menu_button.pressed.connect(func(): _emit_exit_with_interstitial(func(): return_to_main_menu_requested.emit()))

func set_route_run_id(id: String) -> void:
	route_run_id = id

func _route_claim_id() -> String:
	return "%s:indian_roads_double_coins" % route_run_id

func _clear_route_context() -> void:
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.clear_reward_context("indian_roads")

func _emit_exit_with_interstitial(action: Callable) -> void:
	if _exit_busy or _reward_busy:
		return
	_exit_busy = true
	_clear_route_context()
	var ad_svc := get_node_or_null("/root/AdMobService")
	var done_cb := func() -> void:
		_exit_busy = false
		action.call()
	if ad_svc != null:
		ad_svc.try_show_interstitial("indian_roads_exit", done_cb)
	else:
		done_cb.call()

func display_results(state_name: String, dest_city: String, distance_m: float, cp_cleared: int, total_cp: int, time_s: float, coins_earned: int, next_state_id: String = "") -> void:
	visible = true
	_reward_busy = false
	_exit_busy = false
	_last_coins_earned = maxi(0, coins_earned)
	if route_run_id.is_empty():
		route_run_id = "indian_fallback_%d" % int(Time.get_unix_time_from_system())
	next_unlocked_id = next_state_id

	if is_instance_valid(title_label):
		title_label.text = "%s DESTINATION REACHED!" % state_name.to_upper()

	if is_instance_valid(subtitle_label):
		if next_unlocked_id != "":
			var next_route := RouteRegistry.get_route(next_unlocked_id)
			subtitle_label.text = "Congratulations! You reached %s!\n🎉 UNLOCKED NEW HIGHWAY: %s!" % [dest_city, next_route.state_name.to_upper()]
		else:
			subtitle_label.text = "Congratulations! You successfully reached %s!" % dest_city

	if is_instance_valid(distance_value_label):
		distance_value_label.text = "%dm" % int(distance_m)
	if is_instance_valid(checkpoints_value_label):
		checkpoints_value_label.text = "%d / %d" % [cp_cleared, total_cp]
	if is_instance_valid(time_value_label):
		time_value_label.text = "%.1fs" % time_s
	if is_instance_valid(coins_value_label):
		coins_value_label.text = "+%d" % coins_earned
	_setup_double_coins_offer()

func _ensure_double_coins_ui() -> void:
	if is_instance_valid(_double_coins_btn):
		return
	var vbox := get_node_or_null("CenterContainer/PanelContainer/Margin/VBox") as VBoxContainer
	if vbox == null:
		return
	_double_coins_btn = Button.new()
	_double_coins_btn.name = "DoubleRouteCoinsAdButton"
	_double_coins_btn.custom_minimum_size = Vector2(0.0, 44.0)
	_double_coins_btn.add_theme_font_override("font", RewardsFont)
	_double_coins_btn.add_theme_font_size_override("font_size", 14)
	_double_coins_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.55, 0.34, 0.10, 1.0)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.98, 0.78, 0.25, 1.0)
	sb.set_corner_radius_all(8)
	_double_coins_btn.add_theme_stylebox_override("normal", sb)
	_double_coins_btn.pressed.connect(_on_double_coins_pressed)
	vbox.add_child(_double_coins_btn)
	vbox.move_child(_double_coins_btn, maxi(0, vbox.get_child_count() - 2))

	_double_coins_status = Label.new()
	_double_coins_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_double_coins_status.add_theme_font_override("font", RewardsFont)
	_double_coins_status.add_theme_font_size_override("font_size", 11)
	_double_coins_status.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))
	_double_coins_status.visible = false
	vbox.add_child(_double_coins_status)
	vbox.move_child(_double_coins_status, maxi(0, vbox.get_child_count() - 2))

func _setup_double_coins_offer() -> void:
	_ensure_double_coins_ui()
	if not is_instance_valid(_double_coins_btn):
		return
	var claim_id := _route_claim_id()
	var ad_svc := get_node_or_null("/root/AdMobService")
	var claimed := SaveManager.is_reward_claimed(claim_id)
	if _last_coins_earned <= 0 or claimed:
		_double_coins_btn.visible = false
		_double_coins_status.visible = claimed and _last_coins_earned > 0
		if _double_coins_status.visible:
			_double_coins_status.text = "2X ROUTE BONUS CLAIMED!"
		_clear_route_context()
		return
	var ready: bool = ad_svc != null and ad_svc.is_rewarded_ready()
	_double_coins_btn.visible = true
	_double_coins_btn.text = "WATCH AD — DOUBLE ROUTE COINS (+%d)" % _last_coins_earned
	_double_coins_btn.disabled = _reward_busy or not ready
	_double_coins_status.visible = not ready
	_double_coins_status.text = "Optional ad unavailable right now."
	if ad_svc != null:
		ad_svc.set_reward_context({
			"mode": "indian_roads",
			"claim_id": claim_id,
			"reward_type": "indian_roads_double_coins",
			"bonus_coins": _last_coins_earned,
			"label": "WATCH AD — DOUBLE ROUTE COINS (+%d)" % _last_coins_earned,
			"on_claimed": Callable(self, "_on_route_bonus_claimed"),
		})

func _on_double_coins_pressed() -> void:
	if _reward_busy or _exit_busy or _last_coins_earned <= 0:
		return
	var claim_id := _route_claim_id()
	if SaveManager.is_reward_claimed(claim_id):
		_setup_double_coins_offer()
		return
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc == null:
		return
	_reward_busy = true
	_double_coins_btn.disabled = true
	_double_coins_status.visible = true
	_double_coins_status.text = "Loading ad..."
	ad_svc.request_rewarded_ad(claim_id, "indian_roads_double_coins", func(res: Dictionary) -> void:
		_reward_busy = false
		if bool(res.get("success", false)):
			# Grant ONLY the additional route bonus; never re-call SaveManager.record_run().
			SaveManager.add_coins(_last_coins_earned)
			_on_route_bonus_claimed(res)
		else:
			_double_coins_status.visible = true
			_double_coins_status.text = "Ad not completed — no bonus granted."
			_setup_double_coins_offer()
	)

func _on_route_bonus_claimed(_res: Dictionary) -> void:
	_clear_route_context()
	if is_instance_valid(coins_value_label):
		coins_value_label.text = "+%d (2x!)" % (_last_coins_earned * 2)
	if is_instance_valid(_double_coins_btn):
		_double_coins_btn.visible = false
	if is_instance_valid(_double_coins_status):
		_double_coins_status.visible = true
		_double_coins_status.text = "Bonus +%d Coins added!" % _last_coins_earned

func show_medals(rec: Dictionary, run_time_s: float) -> void:
	if not is_instance_valid(subtitle_label):
		return
	var earned := int(rec.get("run_stars", 1))
	var stars_txt := ""
	for i in range(3):
		stars_txt += "★ " if i < earned else "☆ "
	var target_s := float(rec.get("target_time_s", 0.0))
	var integrity_pct := int(rec.get("integrity_pct", 100))
	var peak_streak := int(rec.get("max_streak", 1))
	var best_mark := "  (NEW BEST!)" if bool(rec.get("is_new_best_time", false)) else ""
	subtitle_label.text += "\n%s  |  Time %.1fs / %.0fs%s  |  Car Health %d%%  |  Best x%d" % [
		stars_txt.strip_edges(), run_time_s, target_s, best_mark, integrity_pct, peak_streak
	]
