class_name ResultsScreenController
extends Control

## ResultsScreenController: End-of-run results screen displaying distance, records, rewards, and retry flow.
## Operates decoupled from gameplay via GameManager signals.

@onready var title_label: Label = %TitleLabel
@onready var reason_label: Label = %ReasonLabel
@onready var distance_value_label: Label = %DistanceValueLabel
@onready var best_value_label: Label = %BestValueLabel
@onready var coins_value_label: Label = %CoinsValueLabel
@onready var time_value_label: Label = %TimeValueLabel
@onready var new_record_badge: Label = %NewRecordBadge
@onready var retry_button: Button = %RetryButton
@onready var game_over_audio: AudioStreamPlayer = get_node_or_null("GameOverAudio")
@onready var click_audio: AudioStreamPlayer = get_node_or_null("ClickAudio")
@onready var card_panel: PanelContainer = get_node_or_null("%CardPanel")

var game_manager_ref: Node
var _entrance_tween: Tween = null

## Phones only: the Main Menu button next to Retry.
signal menu_requested
const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const SaveManager = preload("res://scripts/core/SaveManager.gd")
const RewardsFont: FontFile = preload("res://assets/garage/05_ui/fonts/Kenney_Future.ttf")

var _last_run_coins: int = 0
var _last_run_id: String = ""
var _double_coins_btn: Button = null
var _double_coins_status: Label = null
var _reward_busy: bool = false
var _exit_busy: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if is_instance_valid(retry_button):
		retry_button.pressed.connect(_on_retry_pressed)

func bind_game_manager(gm: Node) -> void:
	game_manager_ref = gm
	if not is_instance_valid(gm):
		return
	
	if gm.has_signal("run_finished") and not gm.run_finished.is_connected(_on_run_finished):
		gm.run_finished.connect(_on_run_finished)
	if gm.has_signal("run_started") and not gm.run_started.is_connected(_on_run_started):
		gm.run_started.connect(_on_run_started)
	if gm.has_signal("run_restarted") and not gm.run_restarted.is_connected(_on_run_started):
		gm.run_restarted.connect(_on_run_started)

func _on_run_started() -> void:
	visible = false
	_reward_busy = false
	_exit_busy = false
	_last_run_coins = 0
	_last_run_id = ""
	_clear_endless_context()
	if is_instance_valid(_double_coins_btn):
		_double_coins_btn.visible = false
	if is_instance_valid(_double_coins_status):
		_double_coins_status.visible = false

func _on_run_finished(final_distance: float, coins: int = 0, reason: String = "") -> void:
	visible = true
	_reward_busy = false
	_exit_busy = false
	_last_run_coins = maxi(0, coins)
	_last_run_id = ""
	if is_instance_valid(game_manager_ref) and "run_id" in game_manager_ref:
		_last_run_id = str(game_manager_ref.run_id)
	if _last_run_id.is_empty():
		_last_run_id = "endless_fallback_%d" % int(Time.get_unix_time_from_system())
	_play_entrance_animation()
	if is_instance_valid(game_over_audio):
		game_over_audio.play()
	
	# Determine title & styling based on finish reason
	match reason:
		"crashed":
			title_label.text = "DRIVER CRASHED!"
			title_label.modulate = Color(0.98, 0.28, 0.24)
			reason_label.text = "Vehicle sustained fatal impact"
		"out_of_fuel":
			title_label.text = "OUT OF FUEL!"
			title_label.modulate = Color(0.98, 0.65, 0.15)
			reason_label.text = "Fuel depleted while ascending"
		"caught_by_lava":
			title_label.text = "CAUGHT BY LAVA!"
			title_label.modulate = Color(1.0, 0.36, 0.10)
			reason_label.text = "Swallowed by the rising lava!"
		_:
			title_label.text = "RUN FINISHED"
			title_label.modulate = Color(0.35, 0.75, 1.0)
			reason_label.text = "Good driving effort!"
	if wooden_skin_applied:
		# On the wooden plank the title keeps the art's yellow instead of the colour tint.
		title_label.modulate = Color.WHITE
	
	var best_dist: float = final_distance
	var is_record: bool = false
	var run_time: float = 0.0
	
	if is_instance_valid(game_manager_ref):
		if "best_distance" in game_manager_ref:
			best_dist = game_manager_ref.best_distance
		if "is_new_record" in game_manager_ref:
			is_record = game_manager_ref.is_new_record
		if "run_time" in game_manager_ref:
			run_time = game_manager_ref.run_time

	# Stats count up from zero in a short, staggered sequence instead of appearing instantly,
	# so the results card reads as a small reveal rather than a static printout.
	_animate_stat_count_up(distance_value_label, final_distance, 0.5, 0.0, func(v: float) -> String: return "%d m" % int(round(v)))
	_animate_stat_count_up(best_value_label, best_dist, 0.5, 0.08, func(v: float) -> String: return "%d m" % int(round(v)))
	_animate_stat_count_up(coins_value_label, float(coins), 0.5, 0.16, func(v: float) -> String: return "+%d" % int(round(v)))
	_animate_stat_count_up(time_value_label, run_time, 0.5, 0.24, func(v: float) -> String: return "%.1f s" % v)
	
	if is_instance_valid(new_record_badge):
		new_record_badge.visible = is_record
	
	_setup_double_coins_offer()
	
	if is_instance_valid(retry_button):
		retry_button.grab_focus()

## Animates a stat label counting up from 0 to target_value over `duration` seconds, after an
## optional `delay` (used to stagger the four stats so they reveal one after another rather
## than all at once). `format_fn` turns the current interpolated float into the label's text,
## so each stat can keep its own formatting (whole meters, a "+" prefix, one decimal of time).
func _animate_stat_count_up(label: Label, target_value: float, duration: float, delay: float, format_fn: Callable) -> void:
	if not is_instance_valid(label):
		return
	label.text = format_fn.call(0.0)
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_method(func(v: float) -> void: label.text = format_fn.call(v), 0.0, target_value, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## Small scale+fade pop so the results card arrives with a bit of weight instead of snapping
## instantly to full size, mirroring the pause menu's entrance.
func _play_entrance_animation() -> void:
	if not is_instance_valid(card_panel):
		return
	if _entrance_tween and _entrance_tween.is_valid():
		_entrance_tween.kill()
	card_panel.pivot_offset = card_panel.size * 0.5
	card_panel.scale = Vector2(0.82, 0.82)
	card_panel.modulate.a = 0.0
	_entrance_tween = create_tween().set_parallel(true)
	_entrance_tween.tween_property(card_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_entrance_tween.tween_property(card_panel, "modulate:a", 1.0, 0.2)

func _on_menu_pressed() -> void:
	if _exit_busy or _reward_busy:
		return
	_exit_busy = true
	if is_instance_valid(click_audio):
		click_audio.play()
	_clear_endless_context()
	var ad_svc := get_node_or_null("/root/AdMobService")
	var finish_cb := func() -> void:
		visible = false
		_exit_busy = false
		menu_requested.emit()
	if ad_svc != null:
		ad_svc.try_show_interstitial("endless_exit", finish_cb)
	else:
		finish_cb.call()

func _on_retry_pressed() -> void:
	if _exit_busy or _reward_busy:
		return
	_exit_busy = true
	if is_instance_valid(click_audio):
		click_audio.play()
	_clear_endless_context()
	var ad_svc := get_node_or_null("/root/AdMobService")
	var finish_cb := func() -> void:
		visible = false
		_exit_busy = false
		if is_instance_valid(game_manager_ref) and game_manager_ref.has_method("restart_run"):
			game_manager_ref.restart_run()
	if ad_svc != null:
		ad_svc.try_show_interstitial("endless_exit", finish_cb)
	else:
		finish_cb.call()

func _endless_claim_id() -> String:
	return "%s:endless_double_coins" % _last_run_id

func _clear_endless_context() -> void:
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.clear_reward_context("endless")

func _ensure_double_coins_ui() -> void:
	if is_instance_valid(_double_coins_btn):
		return
	_double_coins_btn = Button.new()
	_double_coins_btn.name = "DoubleCoinsAdButton"
	_double_coins_btn.custom_minimum_size = Vector2(390.0, 48.0)
	_double_coins_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_double_coins_btn.offset_left = -195.0
	_double_coins_btn.offset_right = 195.0
	_double_coins_btn.offset_top = -76.0
	_double_coins_btn.offset_bottom = -28.0
	_double_coins_btn.add_theme_font_override("font", RewardsFont)
	_double_coins_btn.add_theme_font_size_override("font_size", 15)
	_double_coins_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.55, 0.34, 0.10, 0.98)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.98, 0.78, 0.25, 1.0)
	sb.set_corner_radius_all(12)
	_double_coins_btn.add_theme_stylebox_override("normal", sb)
	_double_coins_btn.pressed.connect(_on_double_coins_pressed)
	add_child(_double_coins_btn)

	_double_coins_status = Label.new()
	_double_coins_status.name = "DoubleCoinsStatus"
	_double_coins_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_double_coins_status.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_double_coins_status.offset_left = -220.0
	_double_coins_status.offset_right = 220.0
	_double_coins_status.offset_top = -26.0
	_double_coins_status.offset_bottom = -4.0
	_double_coins_status.add_theme_font_override("font", RewardsFont)
	_double_coins_status.add_theme_font_size_override("font_size", 12)
	_double_coins_status.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))
	_double_coins_status.visible = false
	add_child(_double_coins_status)

func _setup_double_coins_offer() -> void:
	_ensure_double_coins_ui()
	var claim_id := _endless_claim_id()
	var ad_svc := get_node_or_null("/root/AdMobService")
	var already_claimed := SaveManager.is_reward_claimed(claim_id)
	if _last_run_coins <= 0 or already_claimed:
		_double_coins_btn.visible = false
		_double_coins_status.visible = already_claimed and _last_run_coins > 0
		if _double_coins_status.visible:
			_double_coins_status.text = "2X COIN BONUS CLAIMED!"
		_clear_endless_context()
		return
	_double_coins_btn.visible = true
	var ready: bool = ad_svc != null and ad_svc.is_rewarded_ready()
	_double_coins_btn.text = "WATCH AD — DOUBLE RUN COINS (+%d)" % _last_run_coins
	_double_coins_btn.disabled = _reward_busy or not ready
	_double_coins_status.visible = not ready
	_double_coins_status.text = "Optional ad unavailable right now."
	if ad_svc != null:
		ad_svc.set_reward_context({
			"mode": "endless",
			"claim_id": claim_id,
			"reward_type": "endless_double_coins",
			"bonus_coins": _last_run_coins,
			"label": "WATCH AD — DOUBLE RUN COINS (+%d)" % _last_run_coins,
			"on_claimed": Callable(self, "_on_endless_bonus_claimed"),
		})

func _on_double_coins_pressed() -> void:
	if _reward_busy or _exit_busy or _last_run_coins <= 0:
		return
	var claim_id := _endless_claim_id()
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
	ad_svc.request_rewarded_ad(claim_id, "endless_double_coins", func(res: Dictionary) -> void:
		_reward_busy = false
		if bool(res.get("success", false)):
			# Grant ONLY the bonus coins; never re-call SaveManager.record_run().
			SaveManager.add_coins(_last_run_coins)
			_on_endless_bonus_claimed(res)
		else:
			_double_coins_status.visible = true
			_double_coins_status.text = "Ad not completed — no bonus granted."
			_setup_double_coins_offer()
	)

func _on_endless_bonus_claimed(_res: Dictionary) -> void:
	_clear_endless_context()
	if is_instance_valid(coins_value_label):
		coins_value_label.text = "+%d (2x!)" % (_last_run_coins * 2)
	if is_instance_valid(_double_coins_btn):
		_double_coins_btn.visible = false
	if is_instance_valid(_double_coins_status):
		_double_coins_status.visible = true
		_double_coins_status.text = "Bonus +%d Coins added!" % _last_run_coins

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("restart") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_retry_pressed()

# =========================================================================
# WOODEN GAME OVER SKIN (opt-in, Endless only: called from Game.gd)
# ResultsScreen.tscn is unchanged; the existing labels/button are moved onto the wooden panel.
# =========================================================================

const WOOD_PANEL_WIDTH := 500.0
var wooden_skin_applied: bool = false

func apply_wooden_skin() -> void:
	if wooden_skin_applied or not is_instance_valid(card_panel):
		return
	wooden_skin_applied = true
	var s := WOOD_PANEL_WIDTH / WoodenGameOverSkin.PANEL_SRC.x
	var art := WoodenGameOverSkin.build_panel(card_panel, WOOD_PANEL_WIDTH)

	# Subtitle plank: the live result title ("DRIVER CRASHED!", "OUT OF FUEL!", ...).
	if is_instance_valid(title_label):
		WoodenGameOverSkin.place(title_label, art, WoodenGameOverSkin.SUBTITLE_RECT, s)
		WoodenGameOverSkin.style_label(title_label, int(round(62.0 * s)), WoodenGameOverSkin.YELLOW, int(round(22.0 * s)), HORIZONTAL_ALIGNMENT_CENTER)
	if is_instance_valid(reason_label):
		WoodenGameOverSkin.place(reason_label, art, WoodenGameOverSkin.REASON_RECT, s)
		WoodenGameOverSkin.style_label(reason_label, int(round(36.0 * s)), WoodenGameOverSkin.WHITE, int(round(14.0 * s)), HORIZONTAL_ALIGNMENT_CENTER)
	if is_instance_valid(new_record_badge):
		var was_visible := new_record_badge.visible
		WoodenGameOverSkin.place(new_record_badge, art, WoodenGameOverSkin.BADGE_RECT, s)
		WoodenGameOverSkin.style_label(new_record_badge, int(round(30.0 * s)), WoodenGameOverSkin.YELLOW, int(round(12.0 * s)), HORIZONTAL_ALIGNMENT_CENTER)
		new_record_badge.visible = was_visible

	# Four stat rows: tag on the left, live value on the right (same nodes, same count-up animation).
	var rows := [["DistTag", distance_value_label, WoodenGameOverSkin.WHITE],
		["BestTag", best_value_label, WoodenGameOverSkin.YELLOW],
		["CoinsTag", coins_value_label, WoodenGameOverSkin.YELLOW],
		["TimeTag", time_value_label, WoodenGameOverSkin.WHITE]]
	for i in rows.size():
		var tag := card_panel.find_child(rows[i][0], true, false) as Label
		var top: float = WoodenGameOverSkin.ROW_TOPS[i]
		if tag:
			WoodenGameOverSkin.place(tag, art, Rect2(WoodenGameOverSkin.LABEL_X.x, top, WoodenGameOverSkin.LABEL_X.y, WoodenGameOverSkin.ROW_H), s)
			WoodenGameOverSkin.style_label(tag, int(round(38.0 * s)), WoodenGameOverSkin.WHITE, int(round(15.0 * s)), HORIZONTAL_ALIGNMENT_LEFT)
		var value: Label = rows[i][1]
		if is_instance_valid(value):
			WoodenGameOverSkin.place(value, art, Rect2(WoodenGameOverSkin.VALUE_X.x, top, WoodenGameOverSkin.VALUE_X.y, WoodenGameOverSkin.ROW_H), s)
			WoodenGameOverSkin.style_label(value, int(round(46.0 * s)), rows[i][2], int(round(17.0 * s)), HORIZONTAL_ALIGNMENT_RIGHT)

	if is_instance_valid(retry_button):
		WoodenGameOverSkin.place(retry_button, art, WoodenGameOverSkin.BUTTON_SLOT, s)
		WoodenGameOverSkin.style_button(retry_button, s, int(round(64.0 * s)))
		retry_button.text = "RETRY AGAIN"
		if MobileSupport.is_mobile():
			_add_mobile_menu_button(art, s)

## Splits the plank slot in two: Retry on the left, Main Menu on the right.
func _add_mobile_menu_button(art: Control, s: float) -> void:
	var slot := WoodenGameOverSkin.BUTTON_SLOT
	var half := Vector2((slot.size.x - 24.0) * 0.5, slot.size.y)
	WoodenGameOverSkin.place(retry_button, art, Rect2(slot.position, half), s)
	WoodenGameOverSkin.style_button(retry_button, s, 19)
	retry_button.text = "RETRY"
	var menu_button := Button.new()
	menu_button.name = "MainMenuButton"
	menu_button.text = "MAIN MENU"
	art.add_child(menu_button)
	WoodenGameOverSkin.place(menu_button, art, Rect2(slot.position + Vector2(half.x + 24.0, 0.0), half), s)
	WoodenGameOverSkin.style_button(menu_button, s, 19)
	menu_button.pressed.connect(_on_menu_pressed)
